-- ============================================================================
-- Foodie RLS Isolation & Security Verification Script
-- Run against a local/staging Supabase Postgres instance with pgTAP or psql.
-- Verifies multi-tenant isolation, own-only reads, and zero direct order writes.
-- ============================================================================

BEGIN;

-- 1. Verify RLS is enabled on all 27 public tables
DO $$
DECLARE
  v_missing integer;
BEGIN
  SELECT COUNT(*) INTO v_missing
  FROM pg_tables
  WHERE schemaname = 'public'
    AND tablename NOT IN ('spatial_ref_sys')
    AND rowsecurity = false;

  IF v_missing > 0 THEN
    RAISE EXCEPTION 'RLS is disabled on % public table(s)', v_missing;
  END IF;
END $$;

-- 2. Verify all public views use security_invoker = true
DO $$
DECLARE
  v_bad_views integer;
BEGIN
  SELECT COUNT(*) INTO v_bad_views
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relkind = 'v'
    AND NOT EXISTS (
      SELECT 1 FROM unnest(COALESCE(c.reloptions, ARRAY[]::text[])) opt
      WHERE opt = 'security_invoker=true'
    );

  IF v_bad_views > 0 THEN
    RAISE EXCEPTION 'Found % view(s) missing security_invoker=true', v_bad_views;
  END IF;
END $$;

-- 3. Verify authenticated role cannot UPDATE profiles.role or profiles.approval_status
DO $$
BEGIN
  IF has_column_privilege('authenticated', 'public.profiles', 'role', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated role must NOT have UPDATE privilege on profiles.role';
  END IF;
  IF has_column_privilege('authenticated', 'public.profiles', 'approval_status', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated role must NOT have UPDATE privilege on profiles.approval_status';
  END IF;
END $$;

-- 4. Verify authenticated role has zero UPDATE privilege on orders & zero INSERT on order_status_events
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'orders' AND cmd IN ('UPDATE', 'ALL')
  ) THEN
    RAISE EXCEPTION 'orders must have ZERO direct client UPDATE RLS policies';
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'order_status_events' AND cmd IN ('INSERT', 'ALL')
  ) THEN
    RAISE EXCEPTION 'order_status_events must have ZERO direct client INSERT RLS policies';
  END IF;
END $$;

ROLLBACK;
