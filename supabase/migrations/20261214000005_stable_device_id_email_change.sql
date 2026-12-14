-- ============================================================================
-- PHARMEX Migration 005: Stable Device ID & Self-Service Email OTP Device Change
-- ============================================================================

SET search_path TO public, extensions;

-- ----------------------------------------------------------------------------
-- 1. Update pharmacy_devices for Stable Device ID (remove token/challenge/key deps)
-- ----------------------------------------------------------------------------
ALTER TABLE public.pharmacy_devices
  ALTER COLUMN device_public_key DROP NOT NULL,
  ALTER COLUMN device_fingerprint_hash DROP NOT NULL,
  ALTER COLUMN device_token_hash DROP NOT NULL;

ALTER TABLE public.pharmacy_devices
  DROP COLUMN IF EXISTS pending_challenge,
  DROP COLUMN IF EXISTS pending_challenge_expires_at;

-- Allow Stable Device IDs of 4+ chars (e.g. Android ID / Keychain UUID / Desktop ID)
ALTER TABLE public.pharmacy_devices
  DROP CONSTRAINT IF EXISTS pharmacy_devices_device_id_check;

ALTER TABLE public.pharmacy_devices
  ADD CONSTRAINT pharmacy_devices_device_id_check
  CHECK (char_length(btrim(device_id)) >= 4);

-- ----------------------------------------------------------------------------
-- 2. Self-Service Email OTP Device Change Requests (replaces admin recovery)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.device_change_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  pharmacy_id uuid REFERENCES public.pharmacies(id) ON DELETE SET NULL,
  email text NOT NULL,
  old_device_id text,
  new_device_id text NOT NULL CHECK (char_length(btrim(new_device_id)) >= 4),
  new_device_name text NOT NULL DEFAULT 'Unknown Device',
  new_platform text NOT NULL DEFAULT 'unknown',
  new_os_version text,
  new_app_version text,
  otp_sent_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'completed', 'expired', 'cancelled')),
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- At most one active pending device change request per user
CREATE UNIQUE INDEX IF NOT EXISTS uq_device_change_requests_pending_user
  ON public.device_change_requests (user_id)
  WHERE status = 'pending';

CREATE INDEX IF NOT EXISTS idx_device_change_requests_user_created
  ON public.device_change_requests (user_id, created_at DESC);

DROP TRIGGER IF EXISTS trg_device_change_requests_updated_at ON public.device_change_requests;
CREATE TRIGGER trg_device_change_requests_updated_at
  BEFORE UPDATE ON public.device_change_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.device_change_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS device_change_requests_select_own ON public.device_change_requests;
CREATE POLICY device_change_requests_select_own ON public.device_change_requests
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

-- ----------------------------------------------------------------------------
-- 3. Replace auth_session_id check with Stable Device ID (x-device-id header)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.current_request_device_id()
RETURNS text
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_headers_raw text;
  v_headers jsonb;
  v_device_id text;
BEGIN
  v_headers_raw := NULLIF(btrim(COALESCE(current_setting('request.headers', true), '')), '');
  IF v_headers_raw IS NULL THEN
    RETURN NULL;
  END IF;

  v_headers := v_headers_raw::jsonb;
  v_device_id := NULLIF(btrim(COALESCE(v_headers ->> 'x-device-id', '')), '');
  RETURN v_device_id;
EXCEPTION
  WHEN others THEN
    RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.is_authorized_device()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT CASE
    WHEN COALESCE(auth.role(), '') = 'service_role'
      OR current_setting('role', true) = 'service_role' THEN true
    WHEN auth.uid() IS NULL THEN false
    WHEN public.current_request_device_id() IS NULL THEN false
    ELSE EXISTS (
      SELECT 1
      FROM public.pharmacy_devices pd
      WHERE pd.user_id = auth.uid()
        AND pd.device_id = public.current_request_device_id()
        AND pd.status = 'active'
    )
  END;
$$;

-- Preserve is_verified_device_session() signature so all existing RLS policies
-- and RPC functions automatically enforce Stable Device ID without auth_session_id
CREATE OR REPLACE FUNCTION public.is_verified_device_session()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT public.is_authorized_device();
$$;

-- ----------------------------------------------------------------------------
-- 4. Safely remove obsolete session-based and admin-reset database objects
-- ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.admin_unlink_user_device(uuid, text, uuid, uuid);
DROP FUNCTION IF EXISTS public.current_auth_session_id();

DROP POLICY IF EXISTS verified_device_sessions_select_own ON public.verified_device_sessions;
DROP TABLE IF EXISTS public.verified_device_sessions;

DROP POLICY IF EXISTS device_recovery_requests_select_own ON public.device_recovery_requests;
DROP TABLE IF EXISTS public.device_recovery_requests;

-- ----------------------------------------------------------------------------
-- 5. Atomic Server-Only Device Change Completion RPC
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.complete_device_change(
  p_user_id uuid,
  p_request_id uuid,
  p_new_device_id text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_req public.device_change_requests;
  v_old_device public.pharmacy_devices;
  v_new_device public.pharmacy_devices;
  v_pharmacy_id uuid;
  v_clean_new_id text := btrim(COALESCE(p_new_device_id, ''));
BEGIN
  IF p_user_id IS NULL OR p_request_id IS NULL OR char_length(v_clean_new_id) < 4 THEN
    RAISE EXCEPTION 'INVALID_DEVICE_CHANGE_INPUT';
  END IF;

  SELECT * INTO v_req
  FROM public.device_change_requests
  WHERE id = p_request_id
    AND user_id = p_user_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'DEVICE_CHANGE_REQUEST_NOT_FOUND';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'DEVICE_CHANGE_REQUEST_ALREADY_USED';
  END IF;

  IF v_req.expires_at <= now() THEN
    UPDATE public.device_change_requests
    SET status = 'expired'
    WHERE id = v_req.id;
    RAISE EXCEPTION 'DEVICE_CHANGE_REQUEST_EXPIRED';
  END IF;

  IF v_req.new_device_id <> v_clean_new_id THEN
    RAISE EXCEPTION 'DEVICE_ID_MISMATCH';
  END IF;

  SELECT default_pharmacy_id INTO v_pharmacy_id
  FROM public.profiles
  WHERE id = p_user_id;

  SELECT * INTO v_old_device
  FROM public.pharmacy_devices
  WHERE user_id = p_user_id
    AND status = 'active'
  LIMIT 1
  FOR UPDATE;

  -- Revoke old active device(s)
  UPDATE public.pharmacy_devices
  SET status = 'revoked',
      revoked_at = now(),
      revoked_reason = 'Self-service email OTP device change'
  WHERE user_id = p_user_id
    AND status = 'active';

  -- Activate new Stable Device ID as the single bound device
  INSERT INTO public.pharmacy_devices (
    user_id,
    pharmacy_id,
    device_id,
    device_name,
    platform,
    os_version,
    app_version,
    status,
    last_verified_at
  )
  VALUES (
    p_user_id,
    COALESCE(v_req.pharmacy_id, v_pharmacy_id),
    v_req.new_device_id,
    v_req.new_device_name,
    v_req.new_platform,
    v_req.new_os_version,
    v_req.new_app_version,
    'active',
    now()
  )
  RETURNING * INTO v_new_device;

  UPDATE public.device_change_requests
  SET status = 'completed',
      completed_at = now()
  WHERE id = v_req.id;

  INSERT INTO public.security_audit_logs (
    pharmacy_id,
    user_id,
    action,
    entity_type,
    entity_id,
    details
  )
  VALUES (
    COALESCE(v_req.pharmacy_id, v_pharmacy_id),
    p_user_id,
    'device_changed_via_email_otp',
    'pharmacy_device',
    v_new_device.id::text,
    jsonb_build_object(
      'old_device_id', v_old_device.device_id,
      'new_device_id', v_new_device.device_id,
      'request_id', v_req.id
    )
  );

  RETURN to_jsonb(v_new_device);
END;
$$;

REVOKE ALL ON FUNCTION public.complete_device_change(uuid, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.complete_device_change(uuid, uuid, text) TO service_role;
