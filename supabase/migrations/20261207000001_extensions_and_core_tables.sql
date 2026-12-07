-- ============================================================================
-- PHARMEX Migration 001: Extensions, Core Identity, Multi-Tenancy, Device Lock
-- ============================================================================

SET search_path TO public, extensions;

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- ----------------------------------------------------------------------------
-- Generic updated_at trigger function
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 1. User Profiles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT '',
  email text NOT NULL,
  phone text,
  preferred_locale text NOT NULL DEFAULT 'ar' CHECK (preferred_locale IN ('ar', 'en')),
  default_pharmacy_id uuid,
  is_platform_admin boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Prevent privilege escalation: non-service roles cannot mutate is_platform_admin
CREATE OR REPLACE FUNCTION public.protect_profile_admin_flag()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.is_platform_admin IS DISTINCT FROM OLD.is_platform_admin THEN
    IF current_setting('role', true) <> 'service_role'
       AND COALESCE(auth.role(), '') <> 'service_role' THEN
      RAISE EXCEPTION 'FORBIDDEN_ADMIN_FLAG_MUTATION';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_protect_admin_flag
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_profile_admin_flag();

-- ----------------------------------------------------------------------------
-- 2. Pharmacies (Multi-Tenant Root)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.pharmacies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  name text NOT NULL CHECK (char_length(btrim(name)) >= 2),
  license_number text,
  phone text,
  address text,
  city text,
  logo_url text,
  currency_code text NOT NULL DEFAULT 'IQD' CHECK (currency_code = 'IQD'),
  near_expiry_days integer NOT NULL DEFAULT 90 CHECK (near_expiry_days BETWEEN 7 AND 365),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_pharmacies_owner_user_id ON public.pharmacies (owner_user_id);

CREATE TRIGGER trg_pharmacies_updated_at
  BEFORE UPDATE ON public.pharmacies
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Wire deferred FK from profiles.default_pharmacy_id -> pharmacies.id
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'fk_profiles_default_pharmacy'
  ) THEN
    ALTER TABLE public.profiles
      ADD CONSTRAINT fk_profiles_default_pharmacy
      FOREIGN KEY (default_pharmacy_id)
      REFERENCES public.pharmacies(id)
      ON DELETE SET NULL;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 3. Pharmacy Members (Extensible Multi-Staff Architecture)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.pharmacy_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid NOT NULL REFERENCES public.pharmacies(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'owner' CHECK (role IN ('owner', 'pharmacist', 'cashier')),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (pharmacy_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_pharmacy_members_user_id
  ON public.pharmacy_members (user_id, is_active);

CREATE TRIGGER trg_pharmacy_members_updated_at
  BEFORE UPDATE ON public.pharmacy_members
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4. One-Account-One-Device Registry & Session Binding
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.pharmacy_devices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  pharmacy_id uuid REFERENCES public.pharmacies(id) ON DELETE SET NULL,
  device_id text NOT NULL CHECK (char_length(btrim(device_id)) >= 8),
  device_public_key text NOT NULL,
  device_fingerprint_hash text NOT NULL,
  device_token_hash text NOT NULL,
  device_name text NOT NULL DEFAULT 'Unknown Device',
  platform text NOT NULL DEFAULT 'unknown',
  os_version text,
  app_version text,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked')),
  pending_challenge text,
  pending_challenge_expires_at timestamptz,
  last_verified_at timestamptz,
  revoked_at timestamptz,
  revoked_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Enforce strictly ONE active device per user account at the database level
CREATE UNIQUE INDEX IF NOT EXISTS uq_pharmacy_devices_active_user
  ON public.pharmacy_devices (user_id)
  WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_pharmacy_devices_user_device
  ON public.pharmacy_devices (user_id, device_id, status);

CREATE TRIGGER trg_pharmacy_devices_updated_at
  BEFORE UPDATE ON public.pharmacy_devices
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE IF NOT EXISTS public.verified_device_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  device_record_id uuid NOT NULL REFERENCES public.pharmacy_devices(id) ON DELETE CASCADE,
  auth_session_id uuid NOT NULL UNIQUE,
  verified_at timestamptz NOT NULL DEFAULT now(),
  last_seen_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz
);

CREATE INDEX IF NOT EXISTS idx_verified_device_sessions_lookup
  ON public.verified_device_sessions (user_id, auth_session_id)
  WHERE revoked_at IS NULL;

-- ----------------------------------------------------------------------------
-- 5. Controlled Device Recovery Requests
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.device_recovery_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  pharmacy_id uuid REFERENCES public.pharmacies(id) ON DELETE SET NULL,
  requested_device_id text NOT NULL,
  requested_device_name text,
  requested_platform text,
  requested_fingerprint_hash text,
  reason text NOT NULL CHECK (char_length(btrim(reason)) >= 3),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
  admin_notes text,
  reviewed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_device_recovery_user_status
  ON public.device_recovery_requests (user_id, status, created_at DESC);

CREATE TRIGGER trg_device_recovery_requests_updated_at
  BEFORE UPDATE ON public.device_recovery_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 6. Security Audit Logs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.security_audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id uuid REFERENCES public.pharmacies(id) ON DELETE SET NULL,
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  action text NOT NULL,
  entity_type text,
  entity_id text,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_security_audit_logs_pharmacy_created
  ON public.security_audit_logs (pharmacy_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_security_audit_logs_user_created
  ON public.security_audit_logs (user_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 7. Auto-create profile on auth.users signup
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_locale text;
  v_full_name text;
BEGIN
  v_locale := COALESCE(NULLIF(NEW.raw_user_meta_data ->> 'preferred_locale', ''), 'ar');
  IF v_locale NOT IN ('ar', 'en') THEN
    v_locale := 'ar';
  END IF;

  v_full_name := COALESCE(
    NULLIF(btrim(NEW.raw_user_meta_data ->> 'full_name'), ''),
    split_part(COALESCE(NEW.email, ''), '@', 1)
  );

  INSERT INTO public.profiles (id, full_name, email, phone, preferred_locale)
  VALUES (
    NEW.id,
    v_full_name,
    COALESCE(NEW.email, ''),
    NULLIF(btrim(COALESCE(NEW.raw_user_meta_data ->> 'phone', '')), ''),
    v_locale
  )
  ON CONFLICT (id) DO UPDATE
    SET email = EXCLUDED.email,
        full_name = CASE WHEN btrim(public.profiles.full_name) = '' THEN EXCLUDED.full_name ELSE public.profiles.full_name END;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_auth_user();
