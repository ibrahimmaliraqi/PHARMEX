-- ============================================================================
-- PHARMEX Migration 002: Medicines, Batches, Inventory, POS, Subscriptions, Payments
-- ============================================================================

SET search_path TO public, extensions;

-- ----------------------------------------------------------------------------
-- 1. Medicines (NO single expiry date here; batches hold expiry dates)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.medicines (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  barcode text,
  name text NOT NULL CHECK (char_length(btrim(name)) >= 1),
  active_ingredient text NOT NULL DEFAULT '',
  company_name text NOT NULL DEFAULT '',
  dosage text NOT NULL DEFAULT '',
  dosage_form text NOT NULL CHECK (
    dosage_form IN (
      'tablet',
      'capsule',
      'syrup',
      'suspension',
      'solution',
      'spray',
      'cream',
      'ointment',
      'drops',
      'injection',
      'other'
    )
  ),
  purchase_price numeric(14,2) NOT NULL DEFAULT 0 CHECK (purchase_price >= 0),
  sale_price numeric(14,2) NOT NULL DEFAULT 0 CHECK (sale_price >= 0),
  image_url text,
  low_stock_threshold integer NOT NULL DEFAULT 10 CHECK (low_stock_threshold >= 0),
  notes text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id, pharmacy_id)
);

-- Unique barcode per pharmacy when provided
CREATE UNIQUE INDEX IF NOT EXISTS uq_medicines_pharmacy_barcode
  ON public.medicines (pharmacy_id, btrim(barcode))
  WHERE barcode IS NOT NULL AND btrim(barcode) <> '';

CREATE INDEX IF NOT EXISTS idx_medicines_pharmacy_name
  ON public.medicines (pharmacy_id, name);

-- Fast Arabic + English trigram search indexes
CREATE INDEX IF NOT EXISTS idx_medicines_name_trgm
  ON public.medicines USING gin (name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_medicines_active_ingredient_trgm
  ON public.medicines USING gin (active_ingredient gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_medicines_company_name_trgm
  ON public.medicines USING gin (company_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_medicines_barcode_trgm
  ON public.medicines USING gin (barcode gin_trgm_ops)
  WHERE barcode IS NOT NULL;

CREATE TRIGGER trg_medicines_updated_at
  BEFORE UPDATE ON public.medicines
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 2. Medicine Batches (Multi-batch + Expiry Date + Independent Prices/Qty)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.medicine_batches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  medicine_id uuid NOT NULL,
  batch_number text NOT NULL CHECK (char_length(btrim(batch_number)) >= 1),
  quantity integer NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  purchase_price numeric(14,2) NOT NULL CHECK (purchase_price >= 0),
  sale_price numeric(14,2) NOT NULL CHECK (sale_price >= 0),
  expiry_date date NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id, pharmacy_id),
  UNIQUE (pharmacy_id, medicine_id, batch_number),
  CONSTRAINT fk_medicine_batches_medicine_tenant
    FOREIGN KEY (medicine_id, pharmacy_id)
    REFERENCES public.medicines(id, pharmacy_id)
    ON DELETE CASCADE
);

-- FEFO & custom expiry range index
CREATE INDEX IF NOT EXISTS idx_medicine_batches_fefo
  ON public.medicine_batches (pharmacy_id, medicine_id, expiry_date ASC, created_at ASC)
  WHERE quantity > 0;

CREATE INDEX IF NOT EXISTS idx_medicine_batches_expiry
  ON public.medicine_batches (pharmacy_id, expiry_date ASC);

CREATE TRIGGER trg_medicine_batches_updated_at
  BEFORE UPDATE ON public.medicine_batches
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 3. Inventory Movements (Immutable Audit Ledger for Every Stock Change)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.inventory_movements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  medicine_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  movement_type text NOT NULL CHECK (
    movement_type IN (
      'receive',
      'sale',
      'outgoing',
      'damaged',
      'expired',
      'adjustment_in',
      'adjustment_out'
    )
  ),
  quantity integer NOT NULL CHECK (quantity > 0),
  quantity_delta integer NOT NULL CHECK (
    (movement_type IN ('receive', 'adjustment_in') AND quantity_delta = quantity)
    OR
    (movement_type IN ('sale', 'outgoing', 'damaged', 'expired', 'adjustment_out') AND quantity_delta = -quantity)
  ),
  balance_after integer NOT NULL CHECK (balance_after >= 0),
  reference_id uuid,
  notes text,
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fk_inventory_movements_medicine_tenant
    FOREIGN KEY (medicine_id, pharmacy_id)
    REFERENCES public.medicines(id, pharmacy_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_inventory_movements_batch_tenant
    FOREIGN KEY (batch_id, pharmacy_id)
    REFERENCES public.medicine_batches(id, pharmacy_id)
    ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_inventory_movements_pharmacy_created
  ON public.inventory_movements (pharmacy_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_inventory_movements_medicine
  ON public.inventory_movements (pharmacy_id, medicine_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_inventory_movements_batch
  ON public.inventory_movements (batch_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 4. POS Sales & Invoices
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.pharmacy_invoice_counters (
  pharmacy_id uuid PRIMARY KEY REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  last_sequence bigint NOT NULL DEFAULT 0 CHECK (last_sequence >= 0),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.sales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  invoice_number text NOT NULL,
  cashier_user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  customer_name text,
  subtotal numeric(14,2) NOT NULL CHECK (subtotal >= 0),
  discount_amount numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
  total_amount numeric(14,2) NOT NULL CHECK (total_amount >= 0),
  payment_method text NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash', 'card', 'transfer')),
  notes text,
  status text NOT NULL DEFAULT 'completed' CHECK (status IN ('completed', 'voided')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id, pharmacy_id),
  UNIQUE (pharmacy_id, invoice_number),
  CHECK (discount_amount <= subtotal),
  CHECK (total_amount = subtotal - discount_amount)
);

CREATE INDEX IF NOT EXISTS idx_sales_pharmacy_created
  ON public.sales (pharmacy_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.sale_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  sale_id uuid NOT NULL,
  medicine_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  medicine_name text NOT NULL,
  batch_number text NOT NULL,
  expiry_date date NOT NULL,
  quantity integer NOT NULL CHECK (quantity > 0),
  unit_price numeric(14,2) NOT NULL CHECK (unit_price >= 0),
  cost_price numeric(14,2) NOT NULL CHECK (cost_price >= 0),
  line_total numeric(14,2) NOT NULL CHECK (line_total >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fk_sale_items_sale_tenant
    FOREIGN KEY (sale_id, pharmacy_id)
    REFERENCES public.sales(id, pharmacy_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_sale_items_medicine_tenant
    FOREIGN KEY (medicine_id, pharmacy_id)
    REFERENCES public.medicines(id, pharmacy_id)
    ON DELETE RESTRICT,
  CONSTRAINT fk_sale_items_batch_tenant
    FOREIGN KEY (batch_id, pharmacy_id)
    REFERENCES public.medicine_batches(id, pharmacy_id)
    ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS idx_sale_items_sale_id
  ON public.sale_items (sale_id);
CREATE INDEX IF NOT EXISTS idx_sale_items_pharmacy_medicine
  ON public.sale_items (pharmacy_id, medicine_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 5. SaaS Subscription Plans, Payments (Wayl), Subscriptions, Webhooks
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  name_ar text NOT NULL,
  name_en text NOT NULL,
  description_ar text NOT NULL,
  description_en text NOT NULL,
  price_iqd numeric(14,2) NOT NULL CHECK (price_iqd > 0),
  duration_days integer NOT NULL CHECK (duration_days > 0),
  currency text NOT NULL DEFAULT 'IQD' CHECK (currency = 'IQD'),
  features_ar jsonb NOT NULL DEFAULT '[]'::jsonb,
  features_en jsonb NOT NULL DEFAULT '[]'::jsonb,
  is_popular boolean NOT NULL DEFAULT false,
  is_active boolean NOT NULL DEFAULT true,
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_subscription_plans_updated_at
  BEFORE UPDATE ON public.subscription_plans
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Seed configurable initial plans (Monthly 15,000 IQD / 30 days, Yearly 150,000 IQD / 365 days)
INSERT INTO public.subscription_plans (
  code,
  name_ar,
  name_en,
  description_ar,
  description_en,
  price_iqd,
  duration_days,
  currency,
  features_ar,
  features_en,
  is_popular,
  is_active,
  sort_order
)
VALUES
  (
    'monthly',
    'الخطة الشهرية',
    'Monthly Plan',
    'وصول كامل لجميع ميزات إدارة الصيدلية ونقطة البيع لمدة 30 يوماً.',
    'Full access to pharmacy management, inventory, FEFO batches, and POS for 30 days.',
    15000.00,
    30,
    'IQD',
    '["إدارة غير محدودة للأدوية والوجبات","نقطة بيع سريعة مع FEFO التلقائي","تتبع الصلاحية والمخزون والتقارير","حماية جهاز واحد وعزل كامل للبيانات"]'::jsonb,
    '["Unlimited medicines and batches","Fast POS with automatic FEFO","Expiry alerts, stock ledger & analytics","One-device lock & isolated cloud data"]'::jsonb,
    false,
    true,
    1
  ),
  (
    'yearly',
    'الخطة السنوية',
    'Yearly Plan',
    'وفر شهرين مع اشتراك سنوي متكامل لمدة 365 يوماً.',
    'Save two months with full annual access for 365 days.',
    150000.00,
    365,
    'IQD',
    '["كل ميزات الخطة الشهرية لمدة سنة كاملة","توفير 30,000 د.ع سنوياً","أولوية الدعم الفني والتقارير المتقدمة","نسخ احتياطي سحابي آمن ومستمر"]'::jsonb,
    '["Everything in Monthly Plan for a full year","Save 30,000 IQD annually","Priority support & advanced reports","Continuous secure cloud backups"]'::jsonb,
    true,
    true,
    2
  )
ON CONFLICT (code) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  subscription_plan_id uuid NOT NULL REFERENCES public.subscription_plans(id) ON DELETE RESTRICT,
  reference_id text NOT NULL UNIQUE,
  wayl_transaction_id text,
  amount numeric(14,2) NOT NULL CHECK (amount > 0),
  currency text NOT NULL DEFAULT 'IQD' CHECK (currency = 'IQD'),
  status text NOT NULL DEFAULT 'pending' CHECK (
    status IN ('pending', 'processing', 'paid', 'failed', 'cancelled', 'rejected', 'refunded')
  ),
  wayl_raw_status text,
  payment_url text,
  wayl_env text NOT NULL DEFAULT 'test' CHECK (wayl_env IN ('test', 'live')),
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  paid_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payments_pharmacy_created
  ON public.payments (pharmacy_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_reference_id
  ON public.payments (reference_id);

CREATE TRIGGER trg_payments_updated_at
  BEFORE UPDATE ON public.payments
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE IF NOT EXISTS public.subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  plan_id uuid NOT NULL REFERENCES public.subscription_plans(id) ON DELETE RESTRICT,
  payment_id uuid UNIQUE REFERENCES public.payments(id) ON DELETE RESTRICT,
  starts_at timestamptz NOT NULL,
  expires_at timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'expired', 'cancelled', 'superseded')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (expires_at > starts_at)
);

CREATE INDEX IF NOT EXISTS idx_subscriptions_pharmacy_expires
  ON public.subscriptions (pharmacy_id, status, expires_at DESC);

CREATE TRIGGER trg_subscriptions_updated_at
  BEFORE UPDATE ON public.subscriptions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE IF NOT EXISTS public.payment_webhook_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference_id text NOT NULL,
  event_key text NOT NULL UNIQUE,
  wayl_status text,
  wayl_payment_status text,
  signature_valid boolean NOT NULL,
  payload jsonb NOT NULL,
  processed boolean NOT NULL DEFAULT false,
  processing_error text,
  received_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz
);

CREATE INDEX IF NOT EXISTS idx_payment_webhook_events_ref
  ON public.payment_webhook_events (reference_id, received_at DESC);
