-- ============================================================================
-- Migration 0001: Extensions & Enums (SCHEMA.md v3.0)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_cron";

-- User & Audit Actor Roles
CREATE TYPE public.user_role AS ENUM (
  'customer',
  'restaurant_staff',
  'rider',
  'admin'
);

CREATE TYPE public.actor_role AS ENUM (
  'customer',
  'restaurant_staff',
  'rider',
  'admin',
  'system'
);

CREATE TYPE public.approval_status AS ENUM (
  'pending',
  'approved',
  'rejected',
  'suspended'
);

-- Order lifecycle (rider assignment is decoupled via orders.rider_id)
CREATE TYPE public.order_status AS ENUM (
  'pending_payment',
  'placed',
  'accepted',
  'preparing',
  'ready_for_pickup',
  'picked_up',
  'delivered',
  'rejected',
  'cancelled',
  'no_rider_found',
  'delivery_failed'
);

CREATE TYPE public.payment_method AS ENUM (
  'paystack',
  'cod'
);

CREATE TYPE public.payment_status AS ENUM (
  'unpaid',
  'paid',
  'refunded',
  'partially_refunded',
  'failed'
);

CREATE TYPE public.discount_type AS ENUM (
  'fixed_kobo',
  'percentage'
);

CREATE TYPE public.ledger_entry_type AS ENUM (
  'cod_collected',
  'cash_remitted',
  'remittance_adjustment'
);
