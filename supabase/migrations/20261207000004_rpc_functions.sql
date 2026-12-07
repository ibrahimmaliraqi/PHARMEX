-- ============================================================================
-- PHARMEX Migration 004: Secure Atomic PostgreSQL RPC Functions
-- ============================================================================

SET search_path TO public, extensions;

-- ----------------------------------------------------------------------------
-- 1. Setup Pharmacy Profile (Atomic Multi-Tenant Provisioning)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.setup_pharmacy(
  p_name text,
  p_license_number text DEFAULT NULL,
  p_phone text DEFAULT NULL,
  p_address text DEFAULT NULL,
  p_city text DEFAULT NULL,
  p_near_expiry_days integer DEFAULT 90
)
RETURNS public.pharmacies
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_existing_pharmacy_id uuid;
  v_pharmacy public.pharmacies;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF char_length(btrim(COALESCE(p_name, ''))) < 2 THEN
    RAISE EXCEPTION 'INVALID_PHARMACY_NAME';
  END IF;

  SELECT p.default_pharmacy_id INTO v_existing_pharmacy_id
  FROM public.profiles p
  WHERE p.id = v_user_id;

  IF v_existing_pharmacy_id IS NOT NULL THEN
    SELECT * INTO v_pharmacy FROM public.pharmacies WHERE id = v_existing_pharmacy_id;
    IF FOUND THEN
      RETURN v_pharmacy;
    END IF;
  END IF;

  INSERT INTO public.pharmacies (
    owner_user_id,
    name,
    license_number,
    phone,
    address,
    city,
    near_expiry_days
  )
  VALUES (
    v_user_id,
    btrim(p_name),
    NULLIF(btrim(COALESCE(p_license_number, '')), ''),
    NULLIF(btrim(COALESCE(p_phone, '')), ''),
    NULLIF(btrim(COALESCE(p_address, '')), ''),
    NULLIF(btrim(COALESCE(p_city, '')), ''),
    LEAST(GREATEST(COALESCE(p_near_expiry_days, 90), 7), 365)
  )
  RETURNING * INTO v_pharmacy;

  INSERT INTO public.pharmacy_members (pharmacy_id, user_id, role, is_active)
  VALUES (v_pharmacy.id, v_user_id, 'owner', true);

  INSERT INTO public.pharmacy_invoice_counters (pharmacy_id, last_sequence)
  VALUES (v_pharmacy.id, 0)
  ON CONFLICT (pharmacy_id) DO NOTHING;

  UPDATE public.profiles
  SET default_pharmacy_id = v_pharmacy.id
  WHERE id = v_user_id;

  UPDATE public.pharmacy_devices
  SET pharmacy_id = v_pharmacy.id
  WHERE user_id = v_user_id
    AND status = 'active'
    AND pharmacy_id IS NULL;

  INSERT INTO public.security_audit_logs (
    pharmacy_id,
    user_id,
    action,
    entity_type,
    entity_id,
    details
  )
  VALUES (
    v_pharmacy.id,
    v_user_id,
    'pharmacy_created',
    'pharmacy',
    v_pharmacy.id::text,
    jsonb_build_object('name', v_pharmacy.name)
  );

  RETURN v_pharmacy;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Receive New Stock / Add or Restock Medicine Batch (Tracked Movement)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.receive_medicine_batch(
  p_pharmacy_id uuid,
  p_medicine_id uuid,
  p_batch_number text,
  p_quantity integer,
  p_purchase_price numeric,
  p_sale_price numeric,
  p_expiry_date date,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_clean_batch text := btrim(COALESCE(p_batch_number, ''));
  v_batch public.medicine_batches;
  v_movement public.inventory_movements;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  IF NOT public.is_subscription_active(p_pharmacy_id) THEN
    RAISE EXCEPTION 'SUBSCRIPTION_REQUIRED';
  END IF;

  IF char_length(v_clean_batch) < 1 THEN
    RAISE EXCEPTION 'INVALID_BATCH_NUMBER';
  END IF;

  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    RAISE EXCEPTION 'INVALID_QUANTITY';
  END IF;

  IF p_purchase_price < 0 OR p_sale_price < 0 THEN
    RAISE EXCEPTION 'INVALID_PRICE';
  END IF;

  IF p_expiry_date IS NULL THEN
    RAISE EXCEPTION 'INVALID_EXPIRY_DATE';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.medicines m
    WHERE m.id = p_medicine_id AND m.pharmacy_id = p_pharmacy_id
  ) THEN
    RAISE EXCEPTION 'MEDICINE_NOT_FOUND';
  END IF;

  PERFORM set_config('pharmex.stock_rpc_active', 'true', true);

  SELECT * INTO v_batch
  FROM public.medicine_batches mb
  WHERE mb.pharmacy_id = p_pharmacy_id
    AND mb.medicine_id = p_medicine_id
    AND mb.batch_number = v_clean_batch
  FOR UPDATE;

  IF FOUND THEN
    UPDATE public.medicine_batches
    SET quantity = v_batch.quantity + p_quantity,
        purchase_price = p_purchase_price,
        sale_price = p_sale_price,
        expiry_date = p_expiry_date
    WHERE id = v_batch.id
    RETURNING * INTO v_batch;
  ELSE
    INSERT INTO public.medicine_batches (
      pharmacy_id,
      medicine_id,
      batch_number,
      quantity,
      purchase_price,
      sale_price,
      expiry_date
    )
    VALUES (
      p_pharmacy_id,
      p_medicine_id,
      v_clean_batch,
      p_quantity,
      p_purchase_price,
      p_sale_price,
      p_expiry_date
    )
    RETURNING * INTO v_batch;
  END IF;

  INSERT INTO public.inventory_movements (
    pharmacy_id,
    medicine_id,
    batch_id,
    movement_type,
    quantity,
    quantity_delta,
    balance_after,
    notes,
    created_by
  )
  VALUES (
    p_pharmacy_id,
    p_medicine_id,
    v_batch.id,
    'receive',
    p_quantity,
    p_quantity,
    v_batch.quantity,
    NULLIF(btrim(COALESCE(p_notes, '')), ''),
    v_user_id
  )
  RETURNING * INTO v_movement;

  RETURN jsonb_build_object(
    'batch', to_jsonb(v_batch),
    'movement', to_jsonb(v_movement)
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 3. Record Inventory Movement (Outgoing, Damaged, Expired, Adjustments)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.record_inventory_movement(
  p_pharmacy_id uuid,
  p_batch_id uuid,
  p_movement_type text,
  p_quantity integer,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_batch public.medicine_batches;
  v_delta integer;
  v_new_qty integer;
  v_movement public.inventory_movements;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  IF NOT public.is_subscription_active(p_pharmacy_id) THEN
    RAISE EXCEPTION 'SUBSCRIPTION_REQUIRED';
  END IF;

  IF p_movement_type NOT IN ('receive', 'outgoing', 'damaged', 'expired', 'adjustment_in', 'adjustment_out') THEN
    RAISE EXCEPTION 'INVALID_MOVEMENT_TYPE';
  END IF;

  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    RAISE EXCEPTION 'INVALID_QUANTITY';
  END IF;

  SELECT * INTO v_batch
  FROM public.medicine_batches mb
  WHERE mb.id = p_batch_id
    AND mb.pharmacy_id = p_pharmacy_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BATCH_NOT_FOUND';
  END IF;

  v_delta := CASE
    WHEN p_movement_type IN ('receive', 'adjustment_in') THEN p_quantity
    ELSE -p_quantity
  END;

  v_new_qty := v_batch.quantity + v_delta;
  IF v_new_qty < 0 THEN
    RAISE EXCEPTION 'INSUFFICIENT_BATCH_STOCK:%', v_batch.quantity;
  END IF;

  PERFORM set_config('pharmex.stock_rpc_active', 'true', true);

  UPDATE public.medicine_batches
  SET quantity = v_new_qty
  WHERE id = v_batch.id
  RETURNING * INTO v_batch;

  INSERT INTO public.inventory_movements (
    pharmacy_id,
    medicine_id,
    batch_id,
    movement_type,
    quantity,
    quantity_delta,
    balance_after,
    notes,
    created_by
  )
  VALUES (
    p_pharmacy_id,
    v_batch.medicine_id,
    v_batch.id,
    p_movement_type,
    p_quantity,
    v_delta,
    v_new_qty,
    NULLIF(btrim(COALESCE(p_notes, '')), ''),
    v_user_id
  )
  RETURNING * INTO v_movement;

  RETURN jsonb_build_object(
    'batch', to_jsonb(v_batch),
    'movement', to_jsonb(v_movement)
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 4. Atomic POS Sale with FEFO Allocation & Concurrency Locking
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_pos_sale(
  p_pharmacy_id uuid,
  p_items jsonb,
  p_discount_amount numeric DEFAULT 0,
  p_payment_method text DEFAULT 'cash',
  p_customer_name text DEFAULT NULL,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_discount numeric(14,2) := ROUND(COALESCE(p_discount_amount, 0), 2);
  v_subtotal numeric(14,2) := 0;
  v_total numeric(14,2) := 0;
  v_seq bigint;
  v_invoice_number text;
  v_sale_id uuid;
  v_sale public.sales;
  v_req record;
  v_med record;
  v_batch record;
  v_total_available integer;
  v_remaining integer;
  v_take integer;
  v_line_total numeric(14,2);
  v_items_json jsonb;
  v_today date := (now() AT TIME ZONE 'Asia/Baghdad')::date;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  IF NOT public.is_subscription_active(p_pharmacy_id) THEN
    RAISE EXCEPTION 'SUBSCRIPTION_REQUIRED';
  END IF;

  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
    RAISE EXCEPTION 'EMPTY_CART';
  END IF;

  IF v_discount < 0 THEN
    RAISE EXCEPTION 'INVALID_DISCOUNT';
  END IF;

  IF p_payment_method NOT IN ('cash', 'card', 'transfer') THEN
    RAISE EXCEPTION 'INVALID_PAYMENT_METHOD';
  END IF;

  -- Validate every line item before mutating anything
  IF EXISTS (
    SELECT 1
    FROM jsonb_to_recordset(p_items) AS x(medicine_id uuid, quantity integer)
    WHERE x.medicine_id IS NULL OR x.quantity IS NULL OR x.quantity <= 0
  ) THEN
    RAISE EXCEPTION 'INVALID_CART_ITEM';
  END IF;

  -- Atomically increment per-pharmacy invoice sequence
  INSERT INTO public.pharmacy_invoice_counters (pharmacy_id, last_sequence)
  VALUES (p_pharmacy_id, 1)
  ON CONFLICT (pharmacy_id) DO UPDATE
    SET last_sequence = public.pharmacy_invoice_counters.last_sequence + 1,
        updated_at = now()
  RETURNING last_sequence INTO v_seq;

  v_invoice_number := format(
    'INV-%s-%s',
    to_char(v_today, 'YYYY'),
    lpad(v_seq::text, 5, '0')
  );

  INSERT INTO public.sales (
    pharmacy_id,
    invoice_number,
    cashier_user_id,
    customer_name,
    subtotal,
    discount_amount,
    total_amount,
    payment_method,
    notes,
    status
  )
  VALUES (
    p_pharmacy_id,
    v_invoice_number,
    v_user_id,
    NULLIF(btrim(COALESCE(p_customer_name, '')), ''),
    0,
    0,
    0,
    p_payment_method,
    NULLIF(btrim(COALESCE(p_notes, '')), ''),
    'completed'
  )
  RETURNING id INTO v_sale_id;

  PERFORM set_config('pharmex.stock_rpc_active', 'true', true);

  -- Process medicines in deterministic ID order to avoid deadlocks under concurrency
  FOR v_req IN
    SELECT
      x.medicine_id,
      SUM(x.quantity)::integer AS requested_qty
    FROM jsonb_to_recordset(p_items) AS x(medicine_id uuid, quantity integer)
    GROUP BY x.medicine_id
    ORDER BY x.medicine_id ASC
  LOOP
    SELECT m.id, m.name
    INTO v_med
    FROM public.medicines m
    WHERE m.id = v_req.medicine_id
      AND m.pharmacy_id = p_pharmacy_id
      AND m.is_active = true;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'MEDICINE_NOT_FOUND:%', v_req.medicine_id;
    END IF;

    -- Lock eligible non-expired batches in strict FEFO order
    PERFORM 1
    FROM public.medicine_batches
    WHERE pharmacy_id = p_pharmacy_id
      AND medicine_id = v_req.medicine_id
      AND expiry_date >= v_today
      AND quantity > 0
    ORDER BY expiry_date ASC, created_at ASC, id ASC
    FOR UPDATE;

    SELECT COALESCE(SUM(quantity), 0)::integer
    INTO v_total_available
    FROM public.medicine_batches
    WHERE pharmacy_id = p_pharmacy_id
      AND medicine_id = v_req.medicine_id
      AND expiry_date >= v_today
      AND quantity > 0;

    IF v_total_available < v_req.requested_qty THEN
      RAISE EXCEPTION 'INSUFFICIENT_STOCK:%:%', v_med.name, v_total_available;
    END IF;

    v_remaining := v_req.requested_qty;

    FOR v_batch IN
      SELECT id, batch_number, quantity, purchase_price, sale_price, expiry_date
      FROM public.medicine_batches
      WHERE pharmacy_id = p_pharmacy_id
        AND medicine_id = v_req.medicine_id
        AND expiry_date >= v_today
        AND quantity > 0
      ORDER BY expiry_date ASC, created_at ASC
    LOOP
      EXIT WHEN v_remaining <= 0;

      v_take := LEAST(v_remaining, v_batch.quantity);
      v_line_total := ROUND(v_batch.sale_price * v_take, 2);

      UPDATE public.medicine_batches
      SET quantity = v_batch.quantity - v_take
      WHERE id = v_batch.id;

      INSERT INTO public.sale_items (
        pharmacy_id,
        sale_id,
        medicine_id,
        batch_id,
        medicine_name,
        batch_number,
        expiry_date,
        quantity,
        unit_price,
        cost_price,
        line_total
      )
      VALUES (
        p_pharmacy_id,
        v_sale_id,
        v_req.medicine_id,
        v_batch.id,
        v_med.name,
        v_batch.batch_number,
        v_batch.expiry_date,
        v_take,
        v_batch.sale_price,
        v_batch.purchase_price,
        v_line_total
      );

      INSERT INTO public.inventory_movements (
        pharmacy_id,
        medicine_id,
        batch_id,
        movement_type,
        quantity,
        quantity_delta,
        balance_after,
        reference_id,
        notes,
        created_by
      )
      VALUES (
        p_pharmacy_id,
        v_req.medicine_id,
        v_batch.id,
        'sale',
        v_take,
        -v_take,
        v_batch.quantity - v_take,
        v_sale_id,
        v_invoice_number,
        v_user_id
      );

      v_subtotal := v_subtotal + v_line_total;
      v_remaining := v_remaining - v_take;
    END LOOP;
  END LOOP;

  IF v_discount > v_subtotal THEN
    RAISE EXCEPTION 'DISCOUNT_EXCEEDS_SUBTOTAL';
  END IF;

  v_total := v_subtotal - v_discount;

  UPDATE public.sales
  SET subtotal = v_subtotal,
      discount_amount = v_discount,
      total_amount = v_total
  WHERE id = v_sale_id
  RETURNING * INTO v_sale;

  SELECT COALESCE(jsonb_agg(to_jsonb(si) ORDER BY si.created_at ASC, si.id ASC), '[]'::jsonb)
  INTO v_items_json
  FROM public.sale_items si
  WHERE si.sale_id = v_sale_id;

  RETURN jsonb_build_object(
    'sale', to_jsonb(v_sale),
    'items', v_items_json
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 5. Expiry Management RPC (Supports Cross-Year Start/End Month-Year Filter)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_expiry_batches(
  p_pharmacy_id uuid,
  p_mode text DEFAULT 'near_expiry',
  p_start_year integer DEFAULT NULL,
  p_start_month integer DEFAULT NULL,
  p_end_year integer DEFAULT NULL,
  p_end_month integer DEFAULT NULL
)
RETURNS TABLE (
  batch_id uuid,
  medicine_id uuid,
  medicine_name text,
  active_ingredient text,
  company_name text,
  barcode text,
  dosage text,
  dosage_form text,
  batch_number text,
  quantity integer,
  purchase_price numeric,
  sale_price numeric,
  expiry_date date,
  days_until_expiry integer,
  expiry_status text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_today date := (now() AT TIME ZONE 'Asia/Baghdad')::date;
  v_near_days integer := 90;
  v_start_date date;
  v_end_date date;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  SELECT COALESCE(p.near_expiry_days, 90) INTO v_near_days
  FROM public.pharmacies p
  WHERE p.id = p_pharmacy_id;

  IF p_mode = 'range' THEN
    IF p_start_year IS NULL OR p_start_month IS NULL OR p_end_year IS NULL OR p_end_month IS NULL THEN
      RAISE EXCEPTION 'INVALID_EXPIRY_RANGE';
    END IF;
    IF p_start_month NOT BETWEEN 1 AND 12 OR p_end_month NOT BETWEEN 1 AND 12 THEN
      RAISE EXCEPTION 'INVALID_MONTH';
    END IF;

    v_start_date := make_date(p_start_year, p_start_month, 1);
    v_end_date := (make_date(p_end_year, p_end_month, 1) + interval '1 month - 1 day')::date;

    IF v_start_date > v_end_date THEN
      RAISE EXCEPTION 'START_DATE_AFTER_END_DATE';
    END IF;
  END IF;

  RETURN QUERY
  SELECT
    mb.id AS batch_id,
    m.id AS medicine_id,
    m.name AS medicine_name,
    m.active_ingredient,
    m.company_name,
    m.barcode,
    m.dosage,
    m.dosage_form,
    mb.batch_number,
    mb.quantity,
    mb.purchase_price,
    mb.sale_price,
    mb.expiry_date,
    (mb.expiry_date - v_today)::integer AS days_until_expiry,
    CASE
      WHEN mb.expiry_date < v_today THEN 'expired'
      WHEN mb.expiry_date <= (v_today + v_near_days) THEN 'near_expiry'
      ELSE 'valid'
    END AS expiry_status
  FROM public.medicine_batches mb
  JOIN public.medicines m ON m.id = mb.medicine_id AND m.pharmacy_id = mb.pharmacy_id
  WHERE mb.pharmacy_id = p_pharmacy_id
    AND mb.quantity > 0
    AND (
      (p_mode = 'expired' AND mb.expiry_date < v_today)
      OR (p_mode = 'near_expiry' AND mb.expiry_date >= v_today AND mb.expiry_date <= (v_today + v_near_days))
      OR (p_mode = 'range' AND mb.expiry_date BETWEEN v_start_date AND v_end_date)
      OR (p_mode = 'all')
    )
  ORDER BY mb.expiry_date ASC, m.name ASC;
END;
$$;

-- ----------------------------------------------------------------------------
-- 6. Real-Time Dashboard & Reports Analytics RPC
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_dashboard_metrics(
  p_pharmacy_id uuid,
  p_start_date date DEFAULT NULL,
  p_end_date date DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_today date := (now() AT TIME ZONE 'Asia/Baghdad')::date;
  v_start date := COALESCE(p_start_date, ((now() AT TIME ZONE 'Asia/Baghdad')::date - 29));
  v_end date := COALESCE(p_end_date, (now() AT TIME ZONE 'Asia/Baghdad')::date);
  v_near_days integer := 90;
  v_total_medicines bigint;
  v_total_available_stock bigint;
  v_expired_batches_count bigint;
  v_expired_medicines_count bigint;
  v_expired_units bigint;
  v_near_expiry_batches_count bigint;
  v_near_expiry_medicines_count bigint;
  v_near_expiry_units bigint;
  v_today_sales numeric(14,2);
  v_weekly_sales numeric(14,2);
  v_monthly_sales numeric(14,2);
  v_range_sales numeric(14,2);
  v_total_invoices bigint;
  v_range_invoices bigint;
  v_range_cost numeric(14,2);
  v_range_discount numeric(14,2);
  v_best_selling jsonb;
  v_sales_series jsonb;
  v_recent_sales jsonb;
  v_low_stock jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  IF v_start > v_end THEN
    RAISE EXCEPTION 'START_DATE_AFTER_END_DATE';
  END IF;

  SELECT COALESCE(near_expiry_days, 90) INTO v_near_days
  FROM public.pharmacies WHERE id = p_pharmacy_id;

  SELECT COUNT(*) INTO v_total_medicines
  FROM public.medicines
  WHERE pharmacy_id = p_pharmacy_id AND is_active = true;

  SELECT
    COALESCE(SUM(CASE WHEN expiry_date >= v_today THEN quantity ELSE 0 END), 0),
    COUNT(*) FILTER (WHERE expiry_date < v_today AND quantity > 0),
    COUNT(DISTINCT medicine_id) FILTER (WHERE expiry_date < v_today AND quantity > 0),
    COALESCE(SUM(quantity) FILTER (WHERE expiry_date < v_today AND quantity > 0), 0),
    COUNT(*) FILTER (WHERE expiry_date >= v_today AND expiry_date <= (v_today + v_near_days) AND quantity > 0),
    COUNT(DISTINCT medicine_id) FILTER (WHERE expiry_date >= v_today AND expiry_date <= (v_today + v_near_days) AND quantity > 0),
    COALESCE(SUM(quantity) FILTER (WHERE expiry_date >= v_today AND expiry_date <= (v_today + v_near_days) AND quantity > 0), 0)
  INTO
    v_total_available_stock,
    v_expired_batches_count,
    v_expired_medicines_count,
    v_expired_units,
    v_near_expiry_batches_count,
    v_near_expiry_medicines_count,
    v_near_expiry_units
  FROM public.medicine_batches
  WHERE pharmacy_id = p_pharmacy_id;

  SELECT
    COALESCE(SUM(total_amount) FILTER (WHERE (created_at AT TIME ZONE 'Asia/Baghdad')::date = v_today), 0),
    COALESCE(SUM(total_amount) FILTER (WHERE (created_at AT TIME ZONE 'Asia/Baghdad')::date >= (v_today - 6)), 0),
    COALESCE(SUM(total_amount) FILTER (WHERE date_trunc('month', created_at AT TIME ZONE 'Asia/Baghdad')::date = date_trunc('month', v_today::timestamp)::date), 0),
    COALESCE(SUM(total_amount) FILTER (WHERE (created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN v_start AND v_end), 0),
    COALESCE(SUM(discount_amount) FILTER (WHERE (created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN v_start AND v_end), 0),
    COUNT(*),
    COUNT(*) FILTER (WHERE (created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN v_start AND v_end)
  INTO
    v_today_sales,
    v_weekly_sales,
    v_monthly_sales,
    v_range_sales,
    v_range_discount,
    v_total_invoices,
    v_range_invoices
  FROM public.sales
  WHERE pharmacy_id = p_pharmacy_id
    AND status = 'completed';

  SELECT COALESCE(SUM(si.cost_price * si.quantity), 0)
  INTO v_range_cost
  FROM public.sale_items si
  JOIN public.sales s ON s.id = si.sale_id
  WHERE s.pharmacy_id = p_pharmacy_id
    AND s.status = 'completed'
    AND (s.created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN v_start AND v_end;

  SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb)
  INTO v_best_selling
  FROM (
    SELECT
      si.medicine_id,
      MAX(si.medicine_name) AS medicine_name,
      SUM(si.quantity)::bigint AS total_units_sold,
      SUM(si.line_total)::numeric(14,2) AS total_revenue
    FROM public.sale_items si
    JOIN public.sales s ON s.id = si.sale_id
    WHERE s.pharmacy_id = p_pharmacy_id
      AND s.status = 'completed'
      AND (s.created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN v_start AND v_end
    GROUP BY si.medicine_id
    ORDER BY total_units_sold DESC, total_revenue DESC
    LIMIT 8
  ) t;

  SELECT COALESCE(jsonb_agg(row_to_json(d) ORDER BY d.day), '[]'::jsonb)
  INTO v_sales_series
  FROM (
    SELECT
      gs::date AS day,
      COALESCE(SUM(s.total_amount), 0)::numeric(14,2) AS total_sales,
      COUNT(s.id)::bigint AS invoice_count
    FROM generate_series(v_start, v_end, interval '1 day') gs
    LEFT JOIN public.sales s
      ON s.pharmacy_id = p_pharmacy_id
      AND s.status = 'completed'
      AND (s.created_at AT TIME ZONE 'Asia/Baghdad')::date = gs::date
    GROUP BY gs::date
    ORDER BY gs::date ASC
  ) d;

  SELECT COALESCE(jsonb_agg(to_jsonb(rs)), '[]'::jsonb)
  INTO v_recent_sales
  FROM (
    SELECT
      id,
      invoice_number,
      customer_name,
      subtotal,
      discount_amount,
      total_amount,
      payment_method,
      status,
      created_at
    FROM public.sales
    WHERE pharmacy_id = p_pharmacy_id
    ORDER BY created_at DESC
    LIMIT 8
  ) rs;

  SELECT COALESCE(jsonb_agg(row_to_json(ls)), '[]'::jsonb)
  INTO v_low_stock
  FROM (
    SELECT
      m.id AS medicine_id,
      m.name AS medicine_name,
      m.low_stock_threshold,
      COALESCE(SUM(CASE WHEN mb.expiry_date >= v_today THEN mb.quantity ELSE 0 END), 0)::bigint AS available_stock
    FROM public.medicines m
    LEFT JOIN public.medicine_batches mb
      ON mb.medicine_id = m.id AND mb.pharmacy_id = m.pharmacy_id
    WHERE m.pharmacy_id = p_pharmacy_id
      AND m.is_active = true
    GROUP BY m.id, m.name, m.low_stock_threshold
    HAVING COALESCE(SUM(CASE WHEN mb.expiry_date >= v_today THEN mb.quantity ELSE 0 END), 0) <= m.low_stock_threshold
    ORDER BY available_stock ASC, m.name ASC
    LIMIT 10
  ) ls;

  RETURN jsonb_build_object(
    'total_medicines', v_total_medicines,
    'total_available_stock', v_total_available_stock,
    'expired_batches_count', v_expired_batches_count,
    'expired_medicines_count', v_expired_medicines_count,
    'expired_units', v_expired_units,
    'near_expiry_batches_count', v_near_expiry_batches_count,
    'near_expiry_medicines_count', v_near_expiry_medicines_count,
    'near_expiry_units', v_near_expiry_units,
    'today_sales', v_today_sales,
    'weekly_sales', v_weekly_sales,
    'monthly_sales', v_monthly_sales,
    'range_sales', v_range_sales,
    'total_invoices', v_total_invoices,
    'range_invoices', v_range_invoices,
    'range_estimated_profit', ROUND(v_range_sales - v_range_cost, 2),
    'range_discount', v_range_discount,
    'near_expiry_days', v_near_days,
    'best_selling_medicines', v_best_selling,
    'sales_series', v_sales_series,
    'recent_sales', v_recent_sales,
    'low_stock_medicines', v_low_stock
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 7. Subscription Status Lookup RPC
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_pharmacy_subscription_status(p_pharmacy_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_sub record;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  -- Expire stale subscriptions cleanly
  UPDATE public.subscriptions
  SET status = 'expired'
  WHERE pharmacy_id = p_pharmacy_id
    AND status = 'active'
    AND expires_at <= now();

  SELECT
    s.id,
    s.pharmacy_id,
    s.plan_id,
    s.payment_id,
    s.starts_at,
    s.expires_at,
    s.status,
    sp.code AS plan_code,
    sp.name_ar AS plan_name_ar,
    sp.name_en AS plan_name_en,
    sp.price_iqd,
    sp.duration_days
  INTO v_sub
  FROM public.subscriptions s
  JOIN public.subscription_plans sp ON sp.id = s.plan_id
  WHERE s.pharmacy_id = p_pharmacy_id
  ORDER BY
    CASE WHEN s.status = 'active' THEN 0 ELSE 1 END ASC,
    s.expires_at DESC
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'has_subscription', false,
      'is_active', false,
      'status', 'none',
      'remaining_days', 0
    );
  END IF;

  RETURN jsonb_build_object(
    'has_subscription', true,
    'is_active', (v_sub.status = 'active' AND v_sub.expires_at > now()),
    'id', v_sub.id,
    'plan_id', v_sub.plan_id,
    'plan_code', v_sub.plan_code,
    'plan_name_ar', v_sub.plan_name_ar,
    'plan_name_en', v_sub.plan_name_en,
    'price_iqd', v_sub.price_iqd,
    'duration_days', v_sub.duration_days,
    'payment_id', v_sub.payment_id,
    'starts_at', v_sub.starts_at,
    'expires_at', v_sub.expires_at,
    'status', v_sub.status,
    'remaining_days', CASE
      WHEN v_sub.status = 'active' AND v_sub.expires_at > now()
      THEN GREATEST(CEIL(EXTRACT(EPOCH FROM (v_sub.expires_at - now())) / 86400.0)::integer, 1)
      ELSE 0
    END
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 8. Server-Only Idempotent Subscription Activation from Verified Payment
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.activate_subscription_from_payment(
  p_reference_id text,
  p_wayl_transaction_id text,
  p_wayl_raw_status text,
  p_amount numeric,
  p_currency text,
  p_paid_at timestamptz DEFAULT now()
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_payment public.payments;
  v_plan public.subscription_plans;
  v_existing_sub public.subscriptions;
  v_new_sub public.subscriptions;
  v_starts_at timestamptz := now();
  v_base_expiry timestamptz;
  v_expires_at timestamptz;
BEGIN
  SELECT * INTO v_payment
  FROM public.payments
  WHERE reference_id = p_reference_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'PAYMENT_REFERENCE_NOT_FOUND';
  END IF;

  IF p_currency <> v_payment.currency THEN
    RAISE EXCEPTION 'CURRENCY_MISMATCH';
  END IF;

  IF ROUND(p_amount, 2) <> ROUND(v_payment.amount, 2) THEN
    RAISE EXCEPTION 'AMOUNT_MISMATCH';
  END IF;

  -- Idempotent check: if already activated for this payment, return existing subscription
  SELECT * INTO v_existing_sub
  FROM public.subscriptions
  WHERE payment_id = v_payment.id;

  IF FOUND THEN
    UPDATE public.payments
    SET status = 'paid',
        wayl_transaction_id = COALESCE(NULLIF(p_wayl_transaction_id, ''), wayl_transaction_id),
        wayl_raw_status = COALESCE(NULLIF(p_wayl_raw_status, ''), wayl_raw_status),
        paid_at = COALESCE(paid_at, p_paid_at)
    WHERE id = v_payment.id;

    RETURN jsonb_build_object(
      'idempotent', true,
      'payment_id', v_payment.id,
      'subscription_id', v_existing_sub.id,
      'starts_at', v_existing_sub.starts_at,
      'expires_at', v_existing_sub.expires_at
    );
  END IF;

  SELECT * INTO v_plan
  FROM public.subscription_plans
  WHERE id = v_payment.subscription_plan_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SUBSCRIPTION_PLAN_NOT_FOUND';
  END IF;

  -- Check if pharmacy currently has an active unexpired subscription to extend seamlessly
  SELECT * INTO v_existing_sub
  FROM public.subscriptions
  WHERE pharmacy_id = v_payment.pharmacy_id
    AND status = 'active'
    AND expires_at > now()
  ORDER BY expires_at DESC
  LIMIT 1
  FOR UPDATE;

  IF FOUND THEN
    v_base_expiry := v_existing_sub.expires_at;
    UPDATE public.subscriptions
    SET status = 'superseded'
    WHERE id = v_existing_sub.id;
  ELSE
    v_base_expiry := v_starts_at;
  END IF;

  v_expires_at := v_base_expiry + make_interval(days => v_plan.duration_days);

  UPDATE public.payments
  SET status = 'paid',
      wayl_transaction_id = COALESCE(NULLIF(p_wayl_transaction_id, ''), wayl_transaction_id),
      wayl_raw_status = COALESCE(NULLIF(p_wayl_raw_status, ''), wayl_raw_status),
      paid_at = COALESCE(paid_at, p_paid_at)
  WHERE id = v_payment.id;

  INSERT INTO public.subscriptions (
    pharmacy_id,
    plan_id,
    payment_id,
    starts_at,
    expires_at,
    status
  )
  VALUES (
    v_payment.pharmacy_id,
    v_plan.id,
    v_payment.id,
    v_starts_at,
    v_expires_at,
    'active'
  )
  RETURNING * INTO v_new_sub;

  INSERT INTO public.security_audit_logs (
    pharmacy_id,
    user_id,
    action,
    entity_type,
    entity_id,
    details
  )
  VALUES (
    v_payment.pharmacy_id,
    v_payment.user_id,
    'subscription_activated',
    'subscription',
    v_new_sub.id::text,
    jsonb_build_object(
      'payment_id', v_payment.id,
      'reference_id', v_payment.reference_id,
      'plan_code', v_plan.code,
      'amount', v_payment.amount,
      'expires_at', v_new_sub.expires_at
    )
  );

  RETURN jsonb_build_object(
    'idempotent', false,
    'payment_id', v_payment.id,
    'subscription_id', v_new_sub.id,
    'starts_at', v_new_sub.starts_at,
    'expires_at', v_new_sub.expires_at
  );
END;
$$;

REVOKE ALL ON FUNCTION public.activate_subscription_from_payment(text, text, text, numeric, text, timestamptz) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.activate_subscription_from_payment(text, text, text, numeric, text, timestamptz) TO service_role;

-- ----------------------------------------------------------------------------
-- 9. Server-Only Administrative Device Unlink / Reset
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_unlink_user_device(
  p_target_user_id uuid,
  p_reason text DEFAULT 'Administrative device unlink',
  p_recovery_request_id uuid DEFAULT NULL,
  p_reviewer_user_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_revoked_count integer := 0;
  v_pharmacy_id uuid;
BEGIN
  SELECT default_pharmacy_id INTO v_pharmacy_id
  FROM public.profiles
  WHERE id = p_target_user_id;

  UPDATE public.pharmacy_devices
  SET status = 'revoked',
      revoked_at = now(),
      revoked_reason = p_reason
  WHERE user_id = p_target_user_id
    AND status = 'active';
  GET DIAGNOSTICS v_revoked_count = ROW_COUNT;

  UPDATE public.verified_device_sessions
  SET revoked_at = now()
  WHERE user_id = p_target_user_id
    AND revoked_at IS NULL;

  IF p_recovery_request_id IS NOT NULL THEN
    UPDATE public.device_recovery_requests
    SET status = 'approved',
        admin_notes = p_reason,
        reviewed_by = p_reviewer_user_id,
        reviewed_at = now()
    WHERE id = p_recovery_request_id
      AND user_id = p_target_user_id;
  END IF;

  INSERT INTO public.security_audit_logs (
    pharmacy_id,
    user_id,
    action,
    entity_type,
    entity_id,
    details
  )
  VALUES (
    v_pharmacy_id,
    p_target_user_id,
    'device_unlinked',
    'pharmacy_device',
    p_target_user_id::text,
    jsonb_build_object(
      'revoked_devices', v_revoked_count,
      'reason', p_reason,
      'recovery_request_id', p_recovery_request_id,
      'reviewed_by', p_reviewer_user_id
    )
  );

  RETURN jsonb_build_object(
    'success', true,
    'revoked_devices', v_revoked_count
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_unlink_user_device(uuid, text, uuid, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_unlink_user_device(uuid, text, uuid, uuid) TO service_role;

-- ----------------------------------------------------------------------------
-- 10. Safe Medicine Delete / Archive (Preserves Invoice History)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.delete_medicine_safe(
  p_pharmacy_id uuid,
  p_medicine_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_has_sales boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  IF NOT public.is_subscription_active(p_pharmacy_id) THEN
    RAISE EXCEPTION 'SUBSCRIPTION_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.medicines
    WHERE id = p_medicine_id AND pharmacy_id = p_pharmacy_id
  ) THEN
    RAISE EXCEPTION 'MEDICINE_NOT_FOUND';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.sale_items
    WHERE pharmacy_id = p_pharmacy_id AND medicine_id = p_medicine_id
  ) INTO v_has_sales;

  IF v_has_sales THEN
    UPDATE public.medicines
    SET is_active = false
    WHERE id = p_medicine_id AND pharmacy_id = p_pharmacy_id;

    RETURN jsonb_build_object(
      'deleted', false,
      'archived', true
    );
  END IF;

  PERFORM set_config('pharmex.stock_rpc_active', 'true', true);
  DELETE FROM public.medicines
  WHERE id = p_medicine_id AND pharmacy_id = p_pharmacy_id;

  RETURN jsonb_build_object(
    'deleted', true,
    'archived', false
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 11. Detailed Reports Summary RPC (Subscription Protected)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_reports_summary(
  p_pharmacy_id uuid,
  p_start_date date,
  p_end_date date
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_today date := (now() AT TIME ZONE 'Asia/Baghdad')::date;
  v_dashboard jsonb;
  v_payment_breakdown jsonb;
  v_inventory_valuation jsonb;
  v_movement_summary jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;

  IF NOT public.is_verified_device_session() THEN
    RAISE EXCEPTION 'DEVICE_NOT_VERIFIED';
  END IF;

  IF NOT public.is_pharmacy_member(p_pharmacy_id) THEN
    RAISE EXCEPTION 'FORBIDDEN_PHARMACY_ACCESS';
  END IF;

  IF NOT public.is_subscription_active(p_pharmacy_id) THEN
    RAISE EXCEPTION 'SUBSCRIPTION_REQUIRED';
  END IF;

  v_dashboard := public.get_dashboard_metrics(p_pharmacy_id, p_start_date, p_end_date);

  SELECT COALESCE(jsonb_agg(row_to_json(pm)), '[]'::jsonb)
  INTO v_payment_breakdown
  FROM (
    SELECT
      payment_method,
      COUNT(*)::bigint AS invoice_count,
      COALESCE(SUM(total_amount), 0)::numeric(14,2) AS total_amount
    FROM public.sales
    WHERE pharmacy_id = p_pharmacy_id
      AND status = 'completed'
      AND (created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN p_start_date AND p_end_date
    GROUP BY payment_method
    ORDER BY total_amount DESC
  ) pm;

  SELECT jsonb_build_object(
    'active_cost_value', COALESCE(SUM(CASE WHEN expiry_date >= v_today THEN quantity * purchase_price ELSE 0 END), 0)::numeric(14,2),
    'active_retail_value', COALESCE(SUM(CASE WHEN expiry_date >= v_today THEN quantity * sale_price ELSE 0 END), 0)::numeric(14,2),
    'expired_cost_value', COALESCE(SUM(CASE WHEN expiry_date < v_today THEN quantity * purchase_price ELSE 0 END), 0)::numeric(14,2)
  )
  INTO v_inventory_valuation
  FROM public.medicine_batches
  WHERE pharmacy_id = p_pharmacy_id
    AND quantity > 0;

  SELECT COALESCE(jsonb_agg(row_to_json(ms)), '[]'::jsonb)
  INTO v_movement_summary
  FROM (
    SELECT
      movement_type,
      COUNT(*)::bigint AS event_count,
      COALESCE(SUM(quantity), 0)::bigint AS total_units
    FROM public.inventory_movements
    WHERE pharmacy_id = p_pharmacy_id
      AND (created_at AT TIME ZONE 'Asia/Baghdad')::date BETWEEN p_start_date AND p_end_date
    GROUP BY movement_type
    ORDER BY total_units DESC
  ) ms;

  RETURN v_dashboard || jsonb_build_object(
    'payment_breakdown', v_payment_breakdown,
    'inventory_valuation', v_inventory_valuation,
    'movement_summary', v_movement_summary
  );
END;
$$;
