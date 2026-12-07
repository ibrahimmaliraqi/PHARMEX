-- ============================================================================
-- PHARMEX Migration 003: RLS Policies, Multi-Tenant Helpers, Stock Guards & Storage
-- ============================================================================

SET search_path TO public, extensions;

-- ----------------------------------------------------------------------------
-- 1. Security Helper Functions (SECURITY DEFINER with locked search_path)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_platform_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT COALESCE(
    (SELECT p.is_platform_admin FROM public.profiles p WHERE p.id = auth.uid()),
    false
  );
$$;

CREATE OR REPLACE FUNCTION public.current_auth_session_id()
RETURNS uuid
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_raw text;
BEGIN
  v_raw := NULLIF(btrim(COALESCE(auth.jwt() ->> 'session_id', '')), '');
  IF v_raw IS NULL THEN
    RETURN NULL;
  END IF;
  IF v_raw ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
    RETURN v_raw::uuid;
  END IF;
  RETURN NULL;
END;
$$;

-- Enforces One-Account-One-Device on ALL database reads & writes
CREATE OR REPLACE FUNCTION public.is_verified_device_session()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT CASE
    WHEN COALESCE(auth.role(), '') = 'service_role' OR current_setting('role', true) = 'service_role' THEN true
    WHEN auth.uid() IS NULL THEN false
    WHEN public.current_auth_session_id() IS NULL THEN false
    ELSE EXISTS (
      SELECT 1
      FROM public.verified_device_sessions vds
      JOIN public.pharmacy_devices pd ON pd.id = vds.device_record_id
      WHERE vds.user_id = auth.uid()
        AND vds.auth_session_id = public.current_auth_session_id()
        AND vds.revoked_at IS NULL
        AND pd.user_id = auth.uid()
        AND pd.status = 'active'
    )
  END;
$$;

CREATE OR REPLACE FUNCTION public.is_pharmacy_member(p_pharmacy_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT CASE
    WHEN auth.uid() IS NULL OR p_pharmacy_id IS NULL THEN false
    ELSE EXISTS (
      SELECT 1
      FROM public.pharmacy_members pm
      WHERE pm.pharmacy_id = p_pharmacy_id
        AND pm.user_id = auth.uid()
        AND pm.is_active = true
    )
  END;
$$;

CREATE OR REPLACE FUNCTION public.is_pharmacy_owner(p_pharmacy_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT CASE
    WHEN auth.uid() IS NULL OR p_pharmacy_id IS NULL THEN false
    ELSE EXISTS (
      SELECT 1
      FROM public.pharmacy_members pm
      WHERE pm.pharmacy_id = p_pharmacy_id
        AND pm.user_id = auth.uid()
        AND pm.role = 'owner'
        AND pm.is_active = true
    )
  END;
$$;

CREATE OR REPLACE FUNCTION public.is_subscription_active(p_pharmacy_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT CASE
    WHEN p_pharmacy_id IS NULL THEN false
    ELSE EXISTS (
      SELECT 1
      FROM public.subscriptions s
      WHERE s.pharmacy_id = p_pharmacy_id
        AND s.status = 'active'
        AND s.starts_at <= now()
        AND s.expires_at > now()
    )
  END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Untracked Stock Mutation Prevention Triggers
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.guard_batch_stock_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_trusted boolean;
BEGIN
  v_trusted := (
    current_setting('pharmex.stock_rpc_active', true) = 'true'
    OR current_setting('role', true) = 'service_role'
    OR COALESCE(auth.role(), '') = 'service_role'
  );

  IF TG_OP = 'INSERT' THEN
    IF NEW.quantity <> 0 AND NOT v_trusted THEN
      RAISE EXCEPTION 'DIRECT_STOCK_INSERT_FORBIDDEN';
    END IF;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.quantity IS DISTINCT FROM OLD.quantity AND NOT v_trusted THEN
      RAISE EXCEPTION 'DIRECT_STOCK_UPDATE_FORBIDDEN';
    END IF;
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    IF OLD.quantity > 0 AND NOT v_trusted THEN
      -- Allow cascade deletion only if parent medicine is being deleted
      IF EXISTS (SELECT 1 FROM public.medicines m WHERE m.id = OLD.medicine_id) THEN
        RAISE EXCEPTION 'CANNOT_DELETE_NONEMPTY_BATCH';
      END IF;
    END IF;
    RETURN OLD;
  END IF;
  RETURN NULL;
END;
$$;

CREATE TRIGGER trg_medicine_batches_stock_guard
  BEFORE INSERT OR UPDATE OR DELETE ON public.medicine_batches
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_batch_stock_mutation();

CREATE OR REPLACE FUNCTION public.guard_inventory_movement_write()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_trusted boolean;
BEGIN
  v_trusted := (
    current_setting('pharmex.stock_rpc_active', true) = 'true'
    OR current_setting('role', true) = 'service_role'
    OR COALESCE(auth.role(), '') = 'service_role'
  );

  IF NOT v_trusted THEN
    RAISE EXCEPTION 'DIRECT_MOVEMENT_WRITE_FORBIDDEN';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_inventory_movements_write_guard
  BEFORE INSERT ON public.inventory_movements
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_inventory_movement_write();

-- ----------------------------------------------------------------------------
-- 3. Enable RLS on Every Table
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pharmacies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pharmacy_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pharmacy_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.verified_device_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_recovery_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.security_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medicines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medicine_batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.inventory_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pharmacy_invoice_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sale_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_webhook_events ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- 4. RLS Policies
-- ----------------------------------------------------------------------------

-- profiles
CREATE POLICY profiles_select_own ON public.profiles
  FOR SELECT TO authenticated
  USING (id = auth.uid());

CREATE POLICY profiles_update_own ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- pharmacies (created via setup_pharmacy RPC)
CREATE POLICY pharmacies_select_member ON public.pharmacies
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(id)
  );

CREATE POLICY pharmacies_update_owner ON public.pharmacies
  FOR UPDATE TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_owner(id)
  )
  WITH CHECK (
    public.is_verified_device_session()
    AND public.is_pharmacy_owner(id)
  );

-- pharmacy_members
CREATE POLICY pharmacy_members_select_member ON public.pharmacy_members
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

-- pharmacy_devices, verified_device_sessions, device_recovery_requests (read own only; writes via Edge Functions)
CREATE POLICY pharmacy_devices_select_own ON public.pharmacy_devices
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY verified_device_sessions_select_own ON public.verified_device_sessions
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY device_recovery_requests_select_own ON public.device_recovery_requests
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

-- security_audit_logs (owner can read audit trail for their pharmacy)
CREATE POLICY security_audit_logs_select_owner ON public.security_audit_logs
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND pharmacy_id IS NOT NULL
    AND public.is_pharmacy_owner(pharmacy_id)
  );

-- medicines (reads preserved even on expired subscription; writes require active subscription)
CREATE POLICY medicines_select_member ON public.medicines
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

CREATE POLICY medicines_insert_active ON public.medicines
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  );

CREATE POLICY medicines_update_active ON public.medicines
  FOR UPDATE TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  )
  WITH CHECK (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  );

CREATE POLICY medicines_delete_active ON public.medicines
  FOR DELETE TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  );

-- medicine_batches (reads preserved; quantity changes guarded by trigger & active subscription)
CREATE POLICY medicine_batches_select_member ON public.medicine_batches
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

CREATE POLICY medicine_batches_update_active ON public.medicine_batches
  FOR UPDATE TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  )
  WITH CHECK (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  );

CREATE POLICY medicine_batches_delete_active ON public.medicine_batches
  FOR DELETE TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
    AND public.is_subscription_active(pharmacy_id)
  );

-- inventory_movements (read-only for verified pharmacy members; inserts strictly via RPCs)
CREATE POLICY inventory_movements_select_member ON public.inventory_movements
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

-- sales & sale_items (read-only for verified pharmacy members; writes strictly via create_pos_sale RPC)
CREATE POLICY sales_select_member ON public.sales
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

CREATE POLICY sale_items_select_member ON public.sale_items
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

-- subscription_plans (readable by authenticated users)
CREATE POLICY subscription_plans_select_active ON public.subscription_plans
  FOR SELECT TO authenticated
  USING (is_active = true);

-- payments & subscriptions (readable by pharmacy members even when subscription expired)
CREATE POLICY payments_select_member ON public.payments
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

CREATE POLICY subscriptions_select_member ON public.subscriptions
  FOR SELECT TO authenticated
  USING (
    public.is_verified_device_session()
    AND public.is_pharmacy_member(pharmacy_id)
  );

-- ----------------------------------------------------------------------------
-- 5. Storage Bucket & Multi-Tenant Storage RLS (medicine-images)
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'medicine-images',
  'medicine-images',
  false,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.storage_path_pharmacy_id(p_name text)
RETURNS uuid
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, storage, pg_temp
AS $$
DECLARE
  v_folder text;
BEGIN
  v_folder := (storage.foldername(p_name))[1];
  IF v_folder ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
    RETURN v_folder::uuid;
  END IF;
  RETURN NULL;
END;
$$;

CREATE POLICY storage_medicine_images_select ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'medicine-images'
    AND public.is_verified_device_session()
    AND public.is_pharmacy_member(public.storage_path_pharmacy_id(name))
  );

CREATE POLICY storage_medicine_images_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'medicine-images'
    AND public.is_verified_device_session()
    AND public.is_pharmacy_member(public.storage_path_pharmacy_id(name))
    AND (
      (storage.foldername(name))[2] = 'logo'
      OR public.is_subscription_active(public.storage_path_pharmacy_id(name))
    )
  );

CREATE POLICY storage_medicine_images_update ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'medicine-images'
    AND public.is_verified_device_session()
    AND public.is_pharmacy_member(public.storage_path_pharmacy_id(name))
  )
  WITH CHECK (
    bucket_id = 'medicine-images'
    AND public.is_verified_device_session()
    AND public.is_pharmacy_member(public.storage_path_pharmacy_id(name))
  );

CREATE POLICY storage_medicine_images_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'medicine-images'
    AND public.is_verified_device_session()
    AND public.is_pharmacy_member(public.storage_path_pharmacy_id(name))
  );
