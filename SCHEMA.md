# Foodie Supabase Schema & Order State Machine Specification (v3.0)

**Target:** MVP Launch in Nigeria (Launch city confirmed with owner prior to seeding).  
**Currency:** Nigerian Naira (NGN), stored strictly as integer **kobo** (1 NGN = 100 kobo).  
**Timestamps:** All stored in **UTC** (`timestamptz`).  
**Spatial Extensions:** PostGIS enabled (`postgis`).  
**Cron Extension:** `pg_cron` enabled for automated sweeps and alerts.  
**Crypto Extension:** `pgcrypto` enabled for PIN encryption (`pgp_sym_encrypt`).  
**Security Model:** 100% Row-Level Security (RLS) on all tables. Role is **never read from user metadata**. Zero client direct `UPDATE` on orders; zero client `INSERT` on audit events. All transitions go through `SECURITY DEFINER` stored procedures. Status events and refunds are triggered automatically. Realtime subscribes directly to tables or private authorized broadcast channels. All views use `security_invoker = true`.

---

## 1. Authentication, Roles & Account Lifecycle

### 1.1 Role System (`user_role` Enum)
- `customer`: End consumer placing orders, managing addresses, tracking orders, reviewing.
- `restaurant_staff`: Kitchen staff and managers handling menus, opening hours, and accepting tickets.
- `rider`: Couriers claiming deliveries, transmitting location, collecting COD, entering delivery PIN.
- `admin`: Platform owner; approves accounts, vets rider documents, manages config, inspects ledgers and alerts.

### 1.2 Role Verification & Approval Defaults
- **Never read role from user metadata:** `auth.jwt() -> public.profiles.role` or explicit server lookups are used. Roles cannot be forged via `raw_user_meta_data`.
- **Approval status default:**
  - For `role = 'customer'`: `approval_status` is automatically `'approved'`.
  - For `role = 'restaurant_staff'` or `role = 'rider'`: `approval_status` strictly defaults to `'pending'`.
- `profiles.role` and `profiles.approval_status` are **strictly non-writable by clients**. Enforced by column grant revocations and `BEFORE UPDATE` trigger checks.

### 1.3 Account Deletion (GDPR / Store Compliance Without Data Loss)
- When a user deletes their account, personal data is anonymized:
  ```sql
  UPDATE profiles
  SET full_name = 'Deleted User',
      phone = NULL,
      avatar_url = NULL,
      is_active = false,
      updated_at = now()
  WHERE id = auth.uid();
  ```
- All foreign keys on `orders`, `order_delivery_details`, `order_status_events`, `payments`, `refunds`, `payouts`, `rider_cash_ledger`, and `rider_earnings` use `ON DELETE RESTRICT` (or `ON DELETE SET NULL` where historical attribution allows).
- Historical financial data, audit trails, and tax records are strictly preserved; cascade deletion on transactional tables is prohibited.

---

## 2. Complete Database Schema

```
auth.users (Supabase Auth)
  └── 1:1 ── profiles (own-only read; role, approval_status)
              ├── 1:N ── addresses (own-only CRUD)
              ├── 1:N ── favorites (own-only CRUD)
              ├── 1:N ── reviews
              ├── 1:N ── device_tokens
              └── 1:N ── notifications

riders (1:1 with profiles)
  ├── 1:N ── rider_documents (admin vetting)
  ├── 1:1 ── rider_locations (periodic persistence ~30s)
  ├── 1:N ── rider_earnings (per-order breakdown)
  └── 1:N ── rider_cash_ledger (COD tracking & remittance)

restaurant_staff (N:1 profiles, N:1 restaurants)
  └── restaurants (PostGIS location, cuisine_tags, ratings, accepts_cod, opening_hours)
        ├── 1:N ── menu_categories
        │             └── 1:N ── menu_items (base_price_kobo)
        │                           └── 1:N ── option_groups
        │                                         └── 1:N ── options
        └── 1:N ── orders
              ├── 1:1 ── order_delivery_details (isolated customer address & phone)
              ├── 1:1 ── order_delivery_secrets (pgp_sym_encrypted PIN + lock counter)
              ├── 1:N ── order_items (name & price snapshot)
              ├── 1:N ── order_status_events (trigger-only audit log)
              ├── 1:1 ── payments (Paystack / COD)
              ├── 0..1:1 ── refunds (trigger-generated on cancellation/rejection)
              └── 1:1 ── rider_earnings (written on delivered)

app_config (platform fees, rider earnings formula, COD limits)
promo_codes ── 1:N ── promo_redemptions
promotions / banners
payouts (settlement ledger)
```

---

### 2.1 Enums & Extensions
```sql
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_cron";

CREATE TYPE user_role AS ENUM ('customer', 'restaurant_staff', 'rider', 'admin');
CREATE TYPE actor_role AS ENUM ('customer', 'restaurant_staff', 'rider', 'admin', 'system');
CREATE TYPE approval_status AS ENUM ('pending', 'approved', 'rejected', 'suspended');

-- Note: rider_assigned is intentionally removed; rider assignment is decoupled via orders.rider_id
CREATE TYPE order_status AS ENUM (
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

CREATE TYPE payment_method AS ENUM ('paystack', 'cod');
CREATE TYPE payment_status AS ENUM ('unpaid', 'paid', 'refunded', 'partially_refunded', 'failed');
CREATE TYPE discount_type AS ENUM ('fixed_kobo', 'percentage');
CREATE TYPE ledger_entry_type AS ENUM ('cod_collected', 'cash_remitted', 'remittance_adjustment');
```

---

### 2.2 Table Definitions

#### Profiles & Addresses
| Table | Primary Key | Key Columns & Types | Foreign Keys & Constraints |
| :--- | :--- | :--- | :--- |
| **`profiles`** | `id uuid` | `role user_role NOT NULL DEFAULT 'customer'`, `approval_status approval_status NOT NULL DEFAULT 'pending'`, `full_name text NOT NULL`, `phone text`, `avatar_url text`, `is_active boolean NOT NULL DEFAULT true`, `created_at timestamptz DEFAULT now()`, `updated_at timestamptz DEFAULT now()` | FK `id` → `auth.users(id)` ON DELETE RESTRICT. Trigger sets `approval_status = 'approved'` if `role = 'customer'`. |
| **`addresses`** | `id uuid` | `user_id uuid NOT NULL`, `label text NOT NULL`, `street text NOT NULL`, `city text NOT NULL`, `state text NOT NULL`, `location geography(Point, 4326) NOT NULL`, `delivery_instructions text`, `is_default boolean DEFAULT false`, `created_at timestamptz DEFAULT now()` | FK `user_id` → `profiles(id)` ON DELETE CASCADE |

#### Restaurants & Menu Management
| Table | Primary Key | Key Columns & Types | Foreign Keys & Constraints |
| :--- | :--- | :--- | :--- |
| **`restaurants`** | `id uuid` | `name text NOT NULL`, `slug text UNIQUE NOT NULL`, `description text`, `logo_url text`, `banner_url text`, `phone text NOT NULL`, `email text NOT NULL`, `address text NOT NULL`, `location geography(Point, 4326) NOT NULL`, `delivery_radius_km numeric(4,2) NOT NULL DEFAULT 10.00`, `cuisine_tags text[] NOT NULL DEFAULT '{}'`, `avg_rating numeric(3,2) NOT NULL DEFAULT 0.00`, `rating_count integer NOT NULL DEFAULT 0`, `order_count integer NOT NULL DEFAULT 0`, `avg_prep_time_min integer NOT NULL DEFAULT 25`, `price_tier text NOT NULL DEFAULT '₦₦'`, `is_active boolean DEFAULT true`, `is_open boolean DEFAULT true`, `is_busy boolean DEFAULT false`, `accepts_cod boolean NOT NULL DEFAULT true`, `opening_hours jsonb NOT NULL`, `minimum_order_kobo integer NOT NULL DEFAULT 0`, `commission_rate numeric(4,2) NOT NULL DEFAULT 15.00`, `created_at timestamptz DEFAULT now()` | None |
| **`restaurant_staff`** | `id uuid` | `restaurant_id uuid NOT NULL`, `user_id uuid NOT NULL`, `staff_role text NOT NULL DEFAULT 'manager'`, `created_at timestamptz DEFAULT now()`, `UNIQUE(restaurant_id, user_id)` | FK `restaurant_id` → `restaurants(id)` ON DELETE RESTRICT, FK `user_id` → `profiles(id)` ON DELETE RESTRICT |
| **`menu_categories`** | `id uuid` | `restaurant_id uuid NOT NULL`, `name text NOT NULL`, `sort_order integer NOT NULL DEFAULT 0`, `is_active boolean DEFAULT true` | FK `restaurant_id` → `restaurants(id)` ON DELETE RESTRICT |
| **`menu_items`** | `id uuid` | `restaurant_id uuid NOT NULL`, `category_id uuid NOT NULL`, `name text NOT NULL`, `description text`, `image_url text`, `base_price_kobo integer NOT NULL CHECK (base_price_kobo >= 0)`, `is_available boolean DEFAULT true`, `sort_order integer NOT NULL DEFAULT 0` | FK `restaurant_id` → `restaurants(id)` ON DELETE RESTRICT, FK `category_id` → `menu_categories(id)` ON DELETE RESTRICT |
| **`option_groups`** | `id uuid` | `menu_item_id uuid NOT NULL`, `name text NOT NULL`, `min_selectable integer NOT NULL DEFAULT 0`, `max_selectable integer NOT NULL DEFAULT 1`, `is_required boolean NOT NULL DEFAULT false` | FK `menu_item_id` → `menu_items(id)` ON DELETE RESTRICT |
| **`options`** | `id uuid` | `option_group_id uuid NOT NULL`, `name text NOT NULL`, `price_kobo integer NOT NULL DEFAULT 0 CHECK (price_kobo >= 0)`, `is_available boolean DEFAULT true` | FK `option_group_id` → `option_groups(id)` ON DELETE RESTRICT |

#### Courier Ecosystem & Vetting
| Table | Primary Key | Key Columns & Types | Foreign Keys & Constraints |
| :--- | :--- | :--- | :--- |
| **`riders`** | `id uuid` | `vehicle_type text NOT NULL`, `vehicle_plate text NOT NULL`, `is_online boolean NOT NULL DEFAULT false`, `is_active boolean NOT NULL DEFAULT true`, `current_order_id uuid NULL`, `rating numeric(3,2) DEFAULT 5.00`, `cod_balance_kobo integer NOT NULL DEFAULT 0`, `created_at timestamptz DEFAULT now()` | FK `id` → `profiles(id)` ON DELETE RESTRICT |
| **`rider_documents`** | `id uuid` | `rider_id uuid NOT NULL`, `document_type text NOT NULL` ('driver_license', 'nin_slip', 'vehicle_insurance'), `document_url text NOT NULL`, `verified_by uuid NULL`, `verified_at timestamptz NULL`, `created_at timestamptz DEFAULT now()` | FK `rider_id` → `riders(id)` ON DELETE RESTRICT, FK `verified_by` → `profiles(id)` ON DELETE SET NULL |
| **`rider_locations`** | `rider_id uuid` | `location geography(Point, 4326) NOT NULL`, `heading double precision DEFAULT 0`, `updated_at timestamptz NOT NULL DEFAULT now()` | FK `rider_id` → `riders(id)` ON DELETE CASCADE |
| **`rider_earnings`** | `id uuid` | `rider_id uuid NOT NULL`, `order_id uuid UNIQUE NOT NULL`, `delivery_fee_cut_kobo integer NOT NULL`, `bonus_kobo integer NOT NULL DEFAULT 0`, `total_earned_kobo integer NOT NULL`, `created_at timestamptz DEFAULT now()` | FK `rider_id` → `riders(id)` ON DELETE RESTRICT, FK `order_id` → `orders(id)` ON DELETE RESTRICT |
| **`rider_cash_ledger`** | `id uuid` | `rider_id uuid NOT NULL`, `order_id uuid NULL`, `amount_collected_kobo integer NOT NULL DEFAULT 0`, `amount_remitted_kobo integer NOT NULL DEFAULT 0`, `balance_after_kobo integer NOT NULL`, `entry_type ledger_entry_type NOT NULL`, `notes text`, `created_at timestamptz DEFAULT now()` | FK `rider_id` → `riders(id)` ON DELETE RESTRICT, FK `order_id` → `orders(id)` ON DELETE RESTRICT |

#### Orders, Decoupled Delivery Details & Hashed Secrets
| Table | Primary Key | Key Columns & Types | Foreign Keys & Constraints |
| :--- | :--- | :--- | :--- |
| **`orders`** | `id uuid` | `order_number text UNIQUE NOT NULL`, `customer_id uuid NOT NULL`, `restaurant_id uuid NOT NULL`, `rider_id uuid NULL`, `status order_status NOT NULL DEFAULT 'pending_payment'`, `subtotal_kobo integer NOT NULL CHECK (subtotal_kobo >= 0)`, `delivery_fee_kobo integer NOT NULL CHECK (delivery_fee_kobo >= 0)`, `platform_fee_kobo integer NOT NULL DEFAULT 0 CHECK (platform_fee_kobo >= 0)`, `tax_kobo integer NOT NULL DEFAULT 0 CHECK (tax_kobo >= 0)`, `discount_kobo integer NOT NULL DEFAULT 0 CHECK (discount_kobo >= 0)`, `total_kobo integer NOT NULL CHECK (total_kobo >= 0)`, `commission_kobo integer NOT NULL DEFAULT 0 CHECK (commission_kobo >= 0)`, `restaurant_net_kobo integer NOT NULL CHECK (restaurant_net_kobo >= 0)`, `rider_earning_kobo integer NOT NULL DEFAULT 0 CHECK (rider_earning_kobo >= 0)`, `payment_method payment_method NOT NULL`, `payment_status payment_status NOT NULL DEFAULT 'unpaid'`, `restaurant_prep_time_min integer NULL`, `cancellation_reason text NULL`, `placed_at timestamptz NULL`, `accepted_at timestamptz NULL`, `ready_at timestamptz NULL`, `picked_up_at timestamptz NULL`, `delivered_at timestamptz NULL`, `cancelled_at timestamptz NULL`, `created_at timestamptz DEFAULT now()`, `CHECK (total_kobo = subtotal_kobo + delivery_fee_kobo + platform_fee_kobo + tax_kobo - discount_kobo)` | FK `customer_id` → `profiles(id)` ON DELETE RESTRICT, FK `restaurant_id` → `restaurants(id)` ON DELETE RESTRICT, FK `rider_id` → `profiles(id)` ON DELETE SET NULL |
| **`order_delivery_details`** | `order_id uuid` | `recipient_name text NOT NULL`, `recipient_phone text NOT NULL`, `street text NOT NULL`, `city text NOT NULL`, `state text NOT NULL`, `location geography(Point, 4326) NOT NULL`, `delivery_instructions text`, `estimated_distance_km numeric(4,2) NOT NULL`, `created_at timestamptz DEFAULT now()` | FK `order_id` → `orders(id)` ON DELETE CASCADE. **RLS limits exact street/phone to customer always, and rider ONLY after claiming.** |
| **`order_delivery_secrets`** | `order_id uuid` | `encrypted_pin bytea NOT NULL` (encrypted via `pgp_sym_encrypt`), `failed_attempts integer NOT NULL DEFAULT 0`, `max_attempts integer NOT NULL DEFAULT 5`, `is_locked boolean NOT NULL DEFAULT false`, `created_at timestamptz DEFAULT now()` | FK `order_id` → `orders(id)` ON DELETE CASCADE. **Riders have zero read access.** |
| **`order_items`** | `id uuid` | `order_id uuid NOT NULL`, `menu_item_id uuid NOT NULL`, `name_snapshot text NOT NULL`, `quantity integer NOT NULL CHECK (quantity > 0)`, `unit_price_kobo integer NOT NULL CHECK (unit_price_kobo >= 0)`, `total_price_kobo integer NOT NULL CHECK (total_price_kobo >= 0)`, `selected_options_snapshot jsonb NOT NULL DEFAULT '[]'` | FK `order_id` → `orders(id)` ON DELETE RESTRICT, FK `menu_item_id` → `menu_items(id)` ON DELETE RESTRICT |
| **`order_status_events`** | `id uuid` | `order_id uuid NOT NULL`, `previous_status order_status NULL`, `new_status order_status NOT NULL`, `actor_id uuid NULL`, `actor_role actor_role NOT NULL`, `notes text`, `created_at timestamptz DEFAULT now()` | FK `order_id` → `orders(id)` ON DELETE CASCADE, FK `actor_id` → `profiles(id)` ON DELETE SET NULL. `actor_id` is NULL for `system` cron/webhook jobs. |

#### Financial Management, Payments & Config
| Table | Primary Key | Key Columns & Types | Foreign Keys & Constraints |
| :--- | :--- | :--- | :--- |
| **`app_config`** | `key text` | `value jsonb NOT NULL`, `description text`, `updated_at timestamptz DEFAULT now()` | Contains `delivery_base_fee_kobo`, `delivery_per_km_fee_kobo`, `delivery_min_fee_kobo`, `platform_service_fee_kobo`, `rider_formula` (`base_kobo`, `per_km_kobo`), and `cod_new_customer_max_kobo` (`1,000,000` = ₦10,000). |
| **`promo_codes`** | `id uuid` | `code text UNIQUE NOT NULL`, `discount_type discount_type NOT NULL`, `discount_value integer NOT NULL`, `min_order_kobo integer NOT NULL DEFAULT 0`, `max_discount_kobo integer NULL`, `start_at timestamptz NOT NULL`, `expires_at timestamptz NOT NULL`, `max_uses integer NULL`, `current_uses integer NOT NULL DEFAULT 0`, `is_active boolean NOT NULL DEFAULT true`, `created_at timestamptz DEFAULT now()` | None |
| **`promo_redemptions`** | `id uuid` | `promo_id uuid NOT NULL`, `user_id uuid NOT NULL`, `order_id uuid NOT NULL`, `discount_applied_kobo integer NOT NULL`, `redeemed_at timestamptz DEFAULT now()`, `UNIQUE(promo_id, user_id, order_id)` | FK `promo_id` → `promo_codes(id)` ON DELETE RESTRICT, FK `user_id` → `profiles(id)` ON DELETE RESTRICT, FK `order_id` → `orders(id)` ON DELETE RESTRICT |
| **`payments`** | `id uuid` | `order_id uuid UNIQUE NOT NULL`, `reference text UNIQUE NOT NULL`, `amount_kobo integer NOT NULL`, `currency text NOT NULL DEFAULT 'NGN'`, `channel text`, `gateway_status text NOT NULL`, `paid_at timestamptz NULL`, `created_at timestamptz DEFAULT now()` | FK `order_id` → `orders(id)` ON DELETE RESTRICT |
| **`refunds`** | `id uuid` | `order_id uuid NOT NULL`, `payment_id uuid NULL`, `amount_kobo integer NOT NULL`, `reason text NOT NULL`, `status text NOT NULL DEFAULT 'pending'`, `gateway_refund_id text NULL`, `retry_count integer NOT NULL DEFAULT 0`, `created_at timestamptz DEFAULT now()`, `updated_at timestamptz DEFAULT now()` | FK `order_id` → `orders(id)` ON DELETE RESTRICT, FK `payment_id` → `payments(id)` ON DELETE SET NULL. **Auto-inserted by trigger.** |
| **`payouts`** | `id uuid` | `recipient_id uuid NOT NULL`, `recipient_role user_role NOT NULL`, `amount_kobo integer NOT NULL`, `period_start timestamptz NOT NULL`, `period_end timestamptz NOT NULL`, `status text NOT NULL DEFAULT 'pending'`, `reference text UNIQUE NOT NULL`, `paid_at timestamptz NULL`, `created_at timestamptz DEFAULT now()` | FK `recipient_id` → `profiles(id)` ON DELETE RESTRICT |

#### Discovery, Customer Feedback & Devices
| Table | Primary Key | Key Columns & Types | Foreign Keys & Constraints |
| :--- | :--- | :--- | :--- |
| **`favorites`** | `(user_id, restaurant_id)` | `user_id uuid NOT NULL`, `restaurant_id uuid NOT NULL`, `created_at timestamptz DEFAULT now()` | FK `user_id` → `profiles(id)` ON DELETE CASCADE, FK `restaurant_id` → `restaurants(id)` ON DELETE CASCADE |
| **`reviews`** | `id uuid` | `order_id uuid UNIQUE NOT NULL`, `customer_id uuid NOT NULL`, `restaurant_id uuid NOT NULL`, `rider_id uuid NULL`, `restaurant_rating integer CHECK (restaurant_rating BETWEEN 1 AND 5)`, `rider_rating integer CHECK (rider_rating BETWEEN 1 AND 5)`, `comment text`, `created_at timestamptz DEFAULT now()` | FK `order_id` → `orders(id)` ON DELETE RESTRICT, FK `customer_id` → `profiles(id)` ON DELETE RESTRICT, FK `restaurant_id` → `restaurants(id)` ON DELETE RESTRICT, FK `rider_id` → `profiles(id)` ON DELETE SET NULL |
| **`promotions`** | `id uuid` | `title text NOT NULL`, `subtitle text`, `image_url text NOT NULL`, `action_type text NOT NULL`, `action_value text NOT NULL`, `is_active boolean DEFAULT true`, `sort_order integer DEFAULT 0`, `expires_at timestamptz` | None |
| **`device_tokens`** | `id uuid` | `user_id uuid NOT NULL`, `fcm_token text UNIQUE NOT NULL`, `platform text NOT NULL`, `updated_at timestamptz DEFAULT now()` | FK `user_id` → `profiles(id)` ON DELETE CASCADE |
| **`notifications`** | `id uuid` | `user_id uuid NOT NULL`, `title text NOT NULL`, `body text NOT NULL`, `data jsonb DEFAULT '{}'`, `is_read boolean DEFAULT false`, `created_at timestamptz DEFAULT now()` | FK `user_id` → `profiles(id)` ON DELETE CASCADE |

---

## 3. Comprehensive Per-Table RLS Matrix

Every table has `ALTER TABLE <table_name> ENABLE ROW LEVEL SECURITY;`.  
**Apps subscribe directly to tables**, with realtime streams filtered by RLS.

| Table | Customer Policy | Restaurant Staff Policy | Courier (Rider) Policy | Public / Anon |
| :--- | :--- | :--- | :--- | :--- |
| **`profiles`** | Select own (`id = auth.uid()`), Update own (non-role fields) | Select own, Update own | Select own, Update own | None |
| **`addresses`** | CRUD own (`user_id = auth.uid()`) | None | None | None |
| **`restaurants`** | Select where `is_active = true` | Select & Update assigned restaurant (`id IN (SELECT restaurant_id FROM restaurant_staff WHERE user_id = auth.uid())`) | Select active | Select active |
| **`restaurant_staff`**| None | Select own assignments (`user_id = auth.uid()`) | None | None |
| **`menu_categories`** | Select where `is_active = true` | CRUD for assigned restaurant | Select where `is_active = true` | Select active |
| **`menu_items`** | Select where `is_available = true` | CRUD for assigned restaurant | Select where `is_available = true` | Select active |
| **`option_groups`** | Select active | CRUD for assigned restaurant | Select active | Select active |
| **`options`** | Select active | CRUD for assigned restaurant | Select active | Select active |
| **`favorites`** | CRUD own (`user_id = auth.uid()`) | None | None | None |
| **`orders`** | Select own (`customer_id = auth.uid()`). **Zero direct UPDATE.** | Select assigned restaurant orders. **Zero direct UPDATE.** | Select active unassigned tickets OR tickets assigned to caller (`rider_id = auth.uid()`). **Zero direct UPDATE.** | None |
| **`order_delivery_details`**| Select own order delivery details (`order_id IN (SELECT id FROM orders WHERE customer_id = auth.uid())`) | Select area/distance only (`city`, `state`, `estimated_distance_km`); phone & street are NULL | Select full address ONLY if order is claimed by caller (`order_id IN (SELECT id FROM orders WHERE rider_id = auth.uid())`) | None |
| **`order_delivery_secrets`**| **Zero direct select.** PIN is decrypted strictly via function `get_customer_order_pin(order_id)`. | None | **Zero select, zero access.** | None |
| **`order_items`** | Select for own orders | Select for assigned restaurant orders | Select for claimed orders | None |
| **`order_status_events`**| Select for own orders. **Zero INSERT.** | Select for assigned restaurant orders. **Zero INSERT.** | Select for claimed orders. **Zero INSERT.** | None |
| **`app_config`** | Select public pricing keys (`base_fee`, etc.) | Select public pricing keys | Select rider earnings formula & COD limits | Select public pricing |
| **`promo_codes`** | Select where `is_active = true` AND `now() BETWEEN start_at AND expires_at` | None | None | Select active |
| **`promo_redemptions`**| Select own redemptions (`user_id = auth.uid()`) | None | None | None |
| **`payments`** | Select own order payment status | Select payment status of restaurant orders | None | None |
| **`refunds`** | Select for own orders | Select for assigned restaurant orders | None | None |
| **`payouts`** | None | Select own restaurant payouts | Select own rider payouts | None |
| **`riders`** | Select assigned rider info (`id = (SELECT rider_id FROM orders WHERE customer_id = auth.uid() AND status IN ('ready_for_pickup','picked_up'))`) | Select assigned rider info | Select & Update own courier record (`id = auth.uid()`) | None |
| **`rider_documents`**| None | None | Select & Insert own documents (`rider_id = auth.uid()`) | None |
| **`rider_locations`** | Select location of courier assigned to active order | None | Insert/Update own location (`rider_id = auth.uid()`) | None |
| **`rider_earnings`** | None | None | Select own earnings (`rider_id = auth.uid()`) | None |
| **`rider_cash_ledger`**| None | None | Select own ledger entries (`rider_id = auth.uid()`) | None |
| **`reviews`** | Select all; Insert own review for delivered orders | Select reviews for own restaurant | Select reviews for self | Select all |
| **`promotions`** | Select where `is_active = true` | Select active | Select active | Select active |
| **`device_tokens`** | CRUD own tokens (`user_id = auth.uid()`) | CRUD own tokens | CRUD own tokens | None |
| **`notifications`** | Select/Update own (`user_id = auth.uid()`) | Select/Update own | Select/Update own | None |

*Admin role bypasses RLS across all tables via custom service role / admin policies.*

### 3.3 Views (Strictly `security_invoker = true`)
All views are defined with `WITH (security_invoker = true)`, granted to `authenticated` only, and inherit table-level RLS:
- `available_delivery_offers_view`:
  ```sql
  CREATE VIEW available_delivery_offers_view WITH (security_invoker = true) AS
  SELECT 
    o.id AS order_id,
    o.order_number,
    o.status,
    o.ready_at,
    r.id AS restaurant_id,
    r.name AS restaurant_name,
    r.address AS restaurant_address,
    r.location AS restaurant_location,
    d.estimated_distance_km,
    d.city AS delivery_area,
    o.rider_earning_kobo
  FROM orders o
  JOIN restaurants r ON o.restaurant_id = r.id
  JOIN order_delivery_details d ON o.id = d.order_id
  WHERE o.status IN ('accepted', 'preparing', 'ready_for_pickup')
    AND o.rider_id IS NULL;
  ```

---

## 4. Order State Machine & Stored Functions

### 4.1 State Machine (Decoupled from Rider Assignment)
- **`pending_payment`**: Order initialized at checkout.
- **`placed`**: Payment verified (Paystack webhook) or COD approved.
- **`accepted`**: Restaurant confirmed and provided `restaurant_prep_time_min`. (Rider can claim).
- **`preparing`**: Kitchen actively cooking. (Rider can claim).
- **`ready_for_pickup`**: Food is packaged and sitting at the counter. (Rider can claim).
- **`picked_up`**: Assigned rider picked up food. (`confirm_pickup` requires `status = 'ready_for_pickup'` AND `rider_id = auth.uid()`).
- **`delivered`**: Verified via decrypted 4-digit PIN in `complete_delivery(order_id, pin)`.
- **Terminal exception states:**
  - `rejected`: Restaurant declined ticket with reason -> Trigger creates `refunds` row.
  - `cancelled`: Cancelled by customer (before prep), restaurant (stock issue), or cron -> Trigger creates `refunds` row.
  - `no_rider_found`: Dispatch timeout -> Trigger creates `refunds` row.
  - `delivery_failed`: Courier unable to complete delivery -> Flagged for Admin review.

```mermaid
stateDiagram-v2
    [*] --> pending_payment: place_order
    pending_payment --> placed: payment verified / COD approved
    pending_payment --> cancelled: customer abort / payment timeout (15m pg_cron)
    
    placed --> accepted: restaurant_accept_order (sets prep time)
    placed --> rejected: restaurant_reject_order -> trigger refunds
    placed --> cancelled: customer cancels or timeout (10m pg_cron on placed_at) -> trigger refunds
    
    accepted --> preparing: restaurant_mark_preparing
    accepted --> cancelled: restaurant cancels (out of stock) -> trigger refunds
    
    preparing --> ready_for_pickup: restaurant_mark_ready
    preparing --> cancelled: restaurant cancels -> trigger refunds
    
    ready_for_pickup --> picked_up: confirm_pickup (requires status=ready_for_pickup & rider_id=caller)
    ready_for_pickup --> cancelled: restaurant cancels -> trigger refunds
    ready_for_pickup --> no_rider_found: dispatch timeout (15m pg_cron) -> trigger refunds
    
    picked_up --> delivered: complete_delivery (verifies PIN)
    picked_up --> delivery_failed: report_delivery_failed -> admin alert
```

*Rider Assignment Flow (Decoupled):*
- At any time during `accepted`, `preparing`, or `ready_for_pickup`, an online courier can call `claim_order(order_id)`. This sets `orders.rider_id = auth.uid()` without altering `orders.status`.
- If a courier needs to release the delivery, `unassign_rider(order_id, reason)` simply sets `orders.rider_id = NULL`.
- If food is ready for > 15 minutes and the assigned rider has not arrived, `pg_cron` automatically unassigns the rider (`orders.rider_id = NULL`) so another rider can claim.

---

### 4.2 Security Definer Stored Procedures

1. **`claim_order(p_order_id uuid)`**
   - Validates caller is an approved, online courier (`approval_status = 'approved'`, `is_online = true`) with `current_order_id IS NULL`.
   - Validates `orders.status IN ('accepted', 'preparing', 'ready_for_pickup')` AND `orders.rider_id IS NULL`.
   - Executes `SELECT id FROM orders WHERE id = p_order_id FOR UPDATE NOWAIT;`.
   - Updates `orders.rider_id = auth.uid()` and `riders.current_order_id = p_order_id`.
   - **Does NOT change `orders.status`.**

2. **`unassign_rider(p_order_id uuid, p_reason text)`**
   - Validates caller is assigned rider or admin.
   - Validates `orders.status IN ('accepted', 'preparing', 'ready_for_pickup')` (cannot unassign after pickup).
   - Sets `orders.rider_id = NULL` and `riders.current_order_id = NULL`.

3. **`confirm_pickup(p_order_id uuid)`**
   - Validates caller is assigned rider (`orders.rider_id = auth.uid()`).
   - Validates `orders.status = 'ready_for_pickup'`.
   - Updates `orders.status = 'picked_up'`, `orders.picked_up_at = now()`.

4. **`complete_delivery(p_order_id uuid, p_pin text)`**
   - Validates caller is assigned rider (`orders.rider_id = auth.uid()`).
   - Validates `orders.status = 'picked_up'`.
   - Checks `order_delivery_secrets`:
     - If `is_locked = true`: raises exception `'Delivery PIN is locked. Contact Admin.'`.
     - Compares `p_pin` with decrypted PIN: `pgp_sym_decrypt(encrypted_pin, vault_key)`.
     - If PIN does not match:
       - Increments `failed_attempts = failed_attempts + 1`.
       - If `failed_attempts >= 5`: sets `is_locked = true` and raises exception `'PIN locked after 5 failed attempts. Admin notified.'`.
       - Else raises exception `'Invalid PIN. Attempts remaining: X'`.
   - If PIN matches:
     - Sets `orders.status = 'delivered'`, `orders.delivered_at = now()`.
     - Clears `riders.current_order_id = NULL`.
     - Writes `rider_earnings` row (formula: `delivery_fee_cut_kobo` from `orders.rider_earning_kobo`).
     - If `payment_method = 'cod'`: updates `riders.cod_balance_kobo += orders.total_kobo` and inserts record into `rider_cash_ledger`.

5. **`restaurant_accept_order(p_order_id uuid, p_prep_time_min integer)`**
   - Validates caller is verified staff for `orders.restaurant_id`.
   - Requires previous status `'placed'`. Sets `orders.status = 'accepted'`, `orders.accepted_at = now()`, `orders.restaurant_prep_time_min = p_prep_time_min`.

6. **`restaurant_mark_preparing(p_order_id uuid)`**
   - Validates caller is staff. Requires status `'accepted'`. Sets `orders.status = 'preparing'`.

7. **`restaurant_mark_ready(p_order_id uuid)`**
   - Validates caller is staff. Requires status `'accepted'` or `'preparing'`. Sets `orders.status = 'ready_for_pickup'`, `orders.ready_at = now()`.

8. **`restaurant_reject_order(p_order_id uuid, p_reason text)`**
   - Validates caller is staff. Requires status `'placed'`. Sets `orders.status = 'rejected'`, `orders.cancellation_reason = p_reason`.

9. **`cancel_order(p_order_id uuid, p_reason text)`**
   - Customer allowed only while status `'placed'`.
   - Staff allowed from `'accepted'`, `'preparing'`, or `'ready_for_pickup'`.
   - Admin allowed from any non-delivered state.
   - Sets `orders.status = 'cancelled'`, `orders.cancelled_at = now()`, `orders.cancellation_reason = p_reason`.

10. **`report_delivery_failed(p_order_id uuid, p_reason text)`**
    - Assigned courier only. Requires status `'picked_up'`. Sets `orders.status = 'delivery_failed'`, stores reason, and triggers admin alert.

---

## 5. Automated Background Jobs (pg_cron) & Triggers

### 5.1 Refund Generation Trigger
```sql
CREATE OR REPLACE FUNCTION trigger_auto_create_refund()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status IN ('rejected', 'cancelled', 'no_rider_found') 
     AND OLD.status NOT IN ('rejected', 'cancelled', 'no_rider_found')
     AND NEW.payment_status = 'paid' THEN
     
    INSERT INTO refunds (order_id, payment_id, amount_kobo, reason, status)
    VALUES (
      NEW.id,
      (SELECT id FROM payments WHERE order_id = NEW.id LIMIT 1),
      NEW.total_kobo,
      COALESCE(NEW.cancellation_reason, 'Order rejected/cancelled by system'),
      'pending'
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_auto_create_refund
AFTER UPDATE OF status ON orders
FOR EACH ROW EXECUTE FUNCTION trigger_auto_create_refund();
```
*(Refund worker Edge Function polls `refunds WHERE status = 'pending'`, calls Paystack refund API idempotently with exponential backoff, and marks status `'completed'` or `'failed'` with alerts.)*

### 5.2 Order Status Audit Trigger
```sql
CREATE OR REPLACE FUNCTION trigger_log_order_status_event()
RETURNS TRIGGER AS $$
DECLARE
  v_role actor_role;
  v_actor_id uuid;
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    v_actor_id := auth.uid();
    IF v_actor_id IS NULL THEN
      v_role := 'system'::actor_role;
    ELSE
      SELECT role::text::actor_role INTO v_role FROM profiles WHERE id = v_actor_id;
      IF v_role IS NULL THEN v_role := 'system'::actor_role; END IF;
    END IF;

    INSERT INTO order_status_events (order_id, previous_status, new_status, actor_id, actor_role, notes)
    VALUES (NEW.id, OLD.status, NEW.status, v_actor_id, v_role, NEW.cancellation_reason);
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_log_order_status_event
AFTER UPDATE OF status ON orders
FOR EACH ROW EXECUTE FUNCTION trigger_log_order_status_event();
```

### 5.3 Scheduled Cron Sweeps (`pg_cron`)
```sql
-- 1. Auto-cancel placed orders unaccepted after 10m from placed_at
SELECT cron.schedule('auto_cancel_unaccepted_orders', '*/1 * * * *', $$
  UPDATE orders
  SET status = 'cancelled',
      cancellation_reason = 'Restaurant did not accept within 10 minutes',
      cancelled_at = now()
  WHERE status = 'placed'
    AND placed_at < now() - INTERVAL '10 minutes';
$$);

-- 2. Timeout unpaid checkout sessions after 15m
SELECT cron.schedule('timeout_stale_pending_payments', '*/2 * * * *', $$
  UPDATE orders
  SET status = 'cancelled',
      cancellation_reason = 'Payment session expired',
      cancelled_at = now()
  WHERE status = 'pending_payment'
    AND created_at < now() - INTERVAL '15 minutes';
$$);

-- 3. Timeout unassigned ready orders after 15m
SELECT cron.schedule('timeout_unassigned_ready_orders', '*/2 * * * *', $$
  UPDATE orders
  SET status = 'no_rider_found',
      cancellation_reason = 'No delivery courier available in area',
      cancelled_at = now()
  WHERE status = 'ready_for_pickup'
    AND rider_id IS NULL
    AND ready_at < now() - INTERVAL '15 minutes';
$$);

-- 4. Auto-unassign rider if claimed but not picked up 15m after food is ready
SELECT cron.schedule('auto_unassign_late_rider', '*/2 * * * *', $$
  UPDATE orders
  SET rider_id = NULL
  WHERE status = 'ready_for_pickup'
    AND rider_id IS NOT NULL
    AND ready_at < now() - INTERVAL '15 minutes';
$$);

-- 5. Alert admin: Restaurant prep time overrun (prep time + 15m buffer exceeded)
SELECT cron.schedule('alert_kitchen_prep_delay', '*/3 * * * *', $$
  INSERT INTO notifications (user_id, title, body, data)
  SELECT 
    p.id,
    'Kitchen Delay Alert: ' || o.order_number,
    'Order has exceeded estimated prep time by >15 minutes.',
    jsonb_build_object('order_id', o.id, 'alert', 'prep_overrun')
  FROM orders o
  JOIN profiles p ON p.role = 'admin'
  WHERE o.status IN ('accepted', 'preparing')
    AND o.accepted_at + (o.restaurant_prep_time_min + 15) * INTERVAL '1 minute' < now()
    AND NOT EXISTS (
      SELECT 1 FROM notifications 
      WHERE data->>'order_id' = o.id::text AND data->>'alert' = 'prep_overrun'
    );
$$);

-- 6. Alert admin: Delivery transit delay (picked_up > 45 minutes)
SELECT cron.schedule('alert_rider_transit_delay', '*/3 * * * *', $$
  INSERT INTO notifications (user_id, title, body, data)
  SELECT 
    p.id,
    'Transit Delay Alert: ' || o.order_number,
    'Courier has been in transit for >45 minutes.',
    jsonb_build_object('order_id', o.id, 'alert', 'transit_overrun')
  FROM orders o
  JOIN profiles p ON p.role = 'admin'
  WHERE o.status = 'picked_up'
    AND o.picked_up_at < now() - INTERVAL '45 minutes'
    AND NOT EXISTS (
      SELECT 1 FROM notifications 
      WHERE data->>'order_id' = o.id::text AND data->>'alert' = 'transit_overrun'
    );
$$);
```

---

## 6. Spatial Discovery: `nearby_restaurants`

```sql
CREATE OR REPLACE FUNCTION nearby_restaurants(
  p_lat double precision,
  p_lng double precision,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  name text,
  slug text,
  logo_url text,
  banner_url text,
  cuisine_tags text[],
  avg_rating numeric,
  rating_count integer,
  order_count integer,
  avg_prep_time_min integer,
  price_tier text,
  is_open boolean,
  is_busy boolean,
  accepts_cod boolean,
  distance_km numeric
)
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
  SELECT 
    r.id,
    r.name,
    r.slug,
    r.logo_url,
    r.banner_url,
    r.cuisine_tags,
    r.avg_rating,
    r.rating_count,
    r.order_count,
    r.avg_prep_time_min,
    r.price_tier,
    r.is_open,
    r.is_busy,
    r.accepts_cod,
    ROUND((ST_Distance(r.location, ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography) / 1000)::numeric, 2) AS distance_km
  FROM restaurants r
  WHERE r.is_active = true
    AND ST_DWithin(r.location, ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography, r.delivery_radius_km * 1000)
  ORDER BY 
    r.is_open DESC,
    r.is_busy ASC,
    distance_km ASC
  LIMIT p_limit
  OFFSET p_offset;
$$;
```

---

## 7. Realtime Broadcast Authorization Policy

Realtime coordinate broadcasts use **private channels** (`tracking:<order_id>`) with explicit authorization:
- A user can only listen to or broadcast on `tracking:<order_id>` if:
  1. `auth.uid() = (SELECT customer_id FROM orders WHERE id = <order_id>)`, OR
  2. `auth.uid() = (SELECT rider_id FROM orders WHERE id = <order_id>)`, OR
  3. `EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')`.
- All other users receive WebSocket connection rejection for that topic.
