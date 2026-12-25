-- ============================================================================
-- Migration 0002: Core Tables, Constraints, Indexes & Column Grants (v3.0)
-- ============================================================================

-- 1. Profiles & Addresses
CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE RESTRICT,
  role public.user_role NOT NULL DEFAULT 'customer',
  approval_status public.approval_status NOT NULL DEFAULT 'pending',
  full_name text NOT NULL DEFAULT '',
  phone text,
  avatar_url text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Prevent clients from directly modifying role or approval_status
REVOKE UPDATE (role, approval_status) ON public.profiles FROM authenticated, anon;

CREATE TABLE public.addresses (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  label text NOT NULL,
  street text NOT NULL,
  city text NOT NULL,
  state text NOT NULL,
  location geography(Point, 4326) NOT NULL,
  delivery_instructions text,
  is_default boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_addresses_user_id ON public.addresses(user_id);

-- 2. Restaurants & Menus
CREATE TABLE public.restaurants (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  name text NOT NULL,
  slug text UNIQUE NOT NULL,
  description text,
  logo_url text,
  banner_url text,
  phone text NOT NULL,
  email text NOT NULL,
  address text NOT NULL,
  city text NOT NULL DEFAULT 'Lagos',
  state text NOT NULL DEFAULT 'Lagos',
  location geography(Point, 4326) NOT NULL,
  delivery_radius_km numeric(4,2) NOT NULL DEFAULT 10.00,
  cuisine_tags text[] NOT NULL DEFAULT '{}',
  avg_rating numeric(3,2) NOT NULL DEFAULT 0.00,
  rating_count integer NOT NULL DEFAULT 0,
  order_count integer NOT NULL DEFAULT 0,
  avg_prep_time_min integer NOT NULL DEFAULT 25,
  price_tier text NOT NULL DEFAULT '₦₦',
  is_active boolean NOT NULL DEFAULT true,
  is_open boolean NOT NULL DEFAULT true,
  is_busy boolean NOT NULL DEFAULT false,
  accepts_cod boolean NOT NULL DEFAULT true,
  opening_hours jsonb NOT NULL DEFAULT '{}'::jsonb,
  minimum_order_kobo integer NOT NULL DEFAULT 0 CHECK (minimum_order_kobo >= 0),
  commission_rate numeric(4,2) NOT NULL DEFAULT 15.00,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_restaurants_location ON public.restaurants USING GIST (location);
CREATE INDEX idx_restaurants_active_city ON public.restaurants(is_active, city);

CREATE TABLE public.restaurant_staff (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  restaurant_id uuid NOT NULL REFERENCES public.restaurants(id) ON DELETE RESTRICT,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  staff_role text NOT NULL DEFAULT 'manager',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (restaurant_id, user_id)
);

CREATE INDEX idx_restaurant_staff_user_id ON public.restaurant_staff(user_id);

CREATE TABLE public.menu_categories (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  restaurant_id uuid NOT NULL REFERENCES public.restaurants(id) ON DELETE RESTRICT,
  name text NOT NULL,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true
);

CREATE INDEX idx_menu_categories_restaurant ON public.menu_categories(restaurant_id, sort_order);

CREATE TABLE public.menu_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  restaurant_id uuid NOT NULL REFERENCES public.restaurants(id) ON DELETE RESTRICT,
  category_id uuid NOT NULL REFERENCES public.menu_categories(id) ON DELETE RESTRICT,
  name text NOT NULL,
  description text,
  image_url text,
  base_price_kobo integer NOT NULL CHECK (base_price_kobo >= 0),
  is_available boolean NOT NULL DEFAULT true,
  sort_order integer NOT NULL DEFAULT 0
);

CREATE INDEX idx_menu_items_restaurant_cat ON public.menu_items(restaurant_id, category_id, sort_order);

CREATE TABLE public.option_groups (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  menu_item_id uuid NOT NULL REFERENCES public.menu_items(id) ON DELETE RESTRICT,
  name text NOT NULL,
  min_selectable integer NOT NULL DEFAULT 0,
  max_selectable integer NOT NULL DEFAULT 1,
  is_required boolean NOT NULL DEFAULT false
);

CREATE INDEX idx_option_groups_menu_item ON public.option_groups(menu_item_id);

CREATE TABLE public.options (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  option_group_id uuid NOT NULL REFERENCES public.option_groups(id) ON DELETE RESTRICT,
  name text NOT NULL,
  price_kobo integer NOT NULL DEFAULT 0 CHECK (price_kobo >= 0),
  is_available boolean NOT NULL DEFAULT true
);

CREATE INDEX idx_options_group ON public.options(option_group_id);

-- 3. Couriers (Riders) & Vetting
CREATE TABLE public.riders (
  id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE RESTRICT,
  vehicle_type text NOT NULL,
  vehicle_plate text NOT NULL,
  is_online boolean NOT NULL DEFAULT false,
  is_active boolean NOT NULL DEFAULT true,
  current_order_id uuid NULL,
  rating numeric(3,2) NOT NULL DEFAULT 5.00,
  cod_balance_kobo integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.rider_documents (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  rider_id uuid NOT NULL REFERENCES public.riders(id) ON DELETE RESTRICT,
  document_type text NOT NULL CHECK (document_type IN ('driver_license', 'nin_slip', 'vehicle_insurance')),
  document_url text NOT NULL,
  verified_by uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  verified_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.rider_locations (
  rider_id uuid PRIMARY KEY REFERENCES public.riders(id) ON DELETE CASCADE,
  location geography(Point, 4326) NOT NULL,
  heading double precision NOT NULL DEFAULT 0,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_rider_locations_geo ON public.rider_locations USING GIST (location);

-- 4. Orders, Decoupled Delivery Details, Encrypted Secrets & Audit Trail
CREATE TABLE public.orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_number text UNIQUE NOT NULL,
  customer_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  restaurant_id uuid NOT NULL REFERENCES public.restaurants(id) ON DELETE RESTRICT,
  rider_id uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  status public.order_status NOT NULL DEFAULT 'pending_payment',
  subtotal_kobo integer NOT NULL CHECK (subtotal_kobo >= 0),
  delivery_fee_kobo integer NOT NULL CHECK (delivery_fee_kobo >= 0),
  platform_fee_kobo integer NOT NULL DEFAULT 0 CHECK (platform_fee_kobo >= 0),
  tax_kobo integer NOT NULL DEFAULT 0 CHECK (tax_kobo >= 0),
  discount_kobo integer NOT NULL DEFAULT 0 CHECK (discount_kobo >= 0),
  total_kobo integer NOT NULL CHECK (total_kobo >= 0),
  commission_kobo integer NOT NULL DEFAULT 0 CHECK (commission_kobo >= 0),
  restaurant_net_kobo integer NOT NULL CHECK (restaurant_net_kobo >= 0),
  rider_earning_kobo integer NOT NULL DEFAULT 0 CHECK (rider_earning_kobo >= 0),
  payment_method public.payment_method NOT NULL,
  payment_status public.payment_status NOT NULL DEFAULT 'unpaid',
  restaurant_prep_time_min integer NULL,
  cancellation_reason text NULL,
  placed_at timestamptz NULL,
  accepted_at timestamptz NULL,
  ready_at timestamptz NULL,
  picked_up_at timestamptz NULL,
  delivered_at timestamptz NULL,
  cancelled_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_orders_total_balance CHECK (
    total_kobo = subtotal_kobo + delivery_fee_kobo + platform_fee_kobo + tax_kobo - discount_kobo
  )
);

CREATE INDEX idx_orders_customer ON public.orders(customer_id, created_at DESC);
CREATE INDEX idx_orders_restaurant_status ON public.orders(restaurant_id, status, created_at DESC);
CREATE INDEX idx_orders_rider_status ON public.orders(rider_id, status);
CREATE INDEX idx_orders_offer_pool ON public.orders(status) WHERE rider_id IS NULL;

CREATE TABLE public.order_delivery_details (
  order_id uuid PRIMARY KEY REFERENCES public.orders(id) ON DELETE CASCADE,
  recipient_name text NOT NULL,
  recipient_phone text NOT NULL,
  street text NOT NULL,
  city text NOT NULL,
  state text NOT NULL,
  location geography(Point, 4326) NOT NULL,
  delivery_instructions text,
  estimated_distance_km numeric(4,2) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.order_delivery_secrets (
  order_id uuid PRIMARY KEY REFERENCES public.orders(id) ON DELETE CASCADE,
  encrypted_pin bytea NOT NULL,
  failed_attempts integer NOT NULL DEFAULT 0,
  max_attempts integer NOT NULL DEFAULT 5,
  is_locked boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.order_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  menu_item_id uuid NOT NULL REFERENCES public.menu_items(id) ON DELETE RESTRICT,
  name_snapshot text NOT NULL,
  quantity integer NOT NULL CHECK (quantity > 0),
  unit_price_kobo integer NOT NULL CHECK (unit_price_kobo >= 0),
  total_price_kobo integer NOT NULL CHECK (total_price_kobo >= 0),
  selected_options_snapshot jsonb NOT NULL DEFAULT '[]'::jsonb
);

CREATE INDEX idx_order_items_order ON public.order_items(order_id);

CREATE TABLE public.order_status_events (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  previous_status public.order_status NULL,
  new_status public.order_status NOT NULL,
  actor_id uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  actor_role public.actor_role NOT NULL,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_order_status_events_order ON public.order_status_events(order_id, created_at ASC);

-- 5. Rider Earnings & Cash Ledger (after orders exists)
CREATE TABLE public.rider_earnings (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  rider_id uuid NOT NULL REFERENCES public.riders(id) ON DELETE RESTRICT,
  order_id uuid UNIQUE NOT NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  delivery_fee_cut_kobo integer NOT NULL,
  bonus_kobo integer NOT NULL DEFAULT 0,
  total_earned_kobo integer NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.rider_cash_ledger (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  rider_id uuid NOT NULL REFERENCES public.riders(id) ON DELETE RESTRICT,
  order_id uuid NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  amount_collected_kobo integer NOT NULL DEFAULT 0,
  amount_remitted_kobo integer NOT NULL DEFAULT 0,
  balance_after_kobo integer NOT NULL,
  entry_type public.ledger_entry_type NOT NULL,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_rider_cash_ledger_rider ON public.rider_cash_ledger(rider_id, created_at DESC);

-- 6. Financial Management, Promos, Payments, Refunds, Payouts
CREATE TABLE public.app_config (
  key text PRIMARY KEY,
  value jsonb NOT NULL,
  description text,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.promo_codes (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  code text UNIQUE NOT NULL,
  discount_type public.discount_type NOT NULL,
  discount_value integer NOT NULL CHECK (discount_value > 0),
  min_order_kobo integer NOT NULL DEFAULT 0,
  max_discount_kobo integer NULL,
  start_at timestamptz NOT NULL,
  expires_at timestamptz NOT NULL,
  max_uses integer NULL,
  current_uses integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.promo_redemptions (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  promo_id uuid NOT NULL REFERENCES public.promo_codes(id) ON DELETE RESTRICT,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  discount_applied_kobo integer NOT NULL,
  redeemed_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (promo_id, user_id, order_id)
);

CREATE TABLE public.payments (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid UNIQUE NOT NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  reference text UNIQUE NOT NULL,
  amount_kobo integer NOT NULL,
  currency text NOT NULL DEFAULT 'NGN',
  channel text,
  gateway_status text NOT NULL,
  paid_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.refunds (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  payment_id uuid NULL REFERENCES public.payments(id) ON DELETE SET NULL,
  amount_kobo integer NOT NULL,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'failed')),
  gateway_refund_id text NULL,
  retry_count integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_refunds_pending ON public.refunds(status, created_at) WHERE status = 'pending';

CREATE TABLE public.payouts (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  recipient_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  recipient_role public.user_role NOT NULL,
  amount_kobo integer NOT NULL,
  period_start timestamptz NOT NULL,
  period_end timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'paid', 'failed')),
  reference text UNIQUE NOT NULL,
  paid_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 7. Discovery, Reviews, Banners, Push & Notifications
CREATE TABLE public.favorites (
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  restaurant_id uuid NOT NULL REFERENCES public.restaurants(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, restaurant_id)
);

CREATE TABLE public.reviews (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid UNIQUE NOT NULL REFERENCES public.orders(id) ON DELETE RESTRICT,
  customer_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  restaurant_id uuid NOT NULL REFERENCES public.restaurants(id) ON DELETE RESTRICT,
  rider_id uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  restaurant_rating integer CHECK (restaurant_rating BETWEEN 1 AND 5),
  rider_rating integer CHECK (rider_rating BETWEEN 1 AND 5),
  comment text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_reviews_restaurant ON public.reviews(restaurant_id, created_at DESC);

CREATE TABLE public.promotions (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  title text NOT NULL,
  subtitle text,
  image_url text NOT NULL,
  action_type text NOT NULL,
  action_value text NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  sort_order integer NOT NULL DEFAULT 0,
  expires_at timestamptz NULL
);

CREATE TABLE public.device_tokens (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  fcm_token text UNIQUE NOT NULL,
  platform text NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_device_tokens_user ON public.device_tokens(user_id);

CREATE TABLE public.notifications (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  body text NOT NULL,
  data jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_notifications_user_unread ON public.notifications(user_id, is_read, created_at DESC);
