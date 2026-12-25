# Foodie — Three-Sided Nigerian Food Delivery Marketplace

Foodie is a production-ready MVP food delivery marketplace built with **Flutter** (Dart Pub Workspace monorepo) and **Supabase** (PostgreSQL + PostGIS, Row-Level Security, Edge Functions, Realtime, Auth, Storage), launching across **Onitsha (Anambra)**, **Lagos**, and **Abuja**.

---

## Monorepo Architecture

```text
foodie/
├── apps/
│   ├── customer/              # Customer ordering & live tracking app
│   ├── restaurant/            # Kitchen live orders board, menu & payouts app
│   └── rider/                 # Courier delivery offers, PIN confirm & earnings app
├── packages/
│   └── foodie_core/           # Shared Material 3 design tokens, MoneyFormatter, LSEE widgets & Supabase client
├── supabase/
│   ├── migrations/            # Numbered SQL schema, RLS, views, triggers, RPCs & pg_cron jobs
│   ├── functions/             # Edge Functions (place_order, payment_init, payment_webhook, refund_worker, send_push_notification)
│   ├── tests/                 # RLS isolation & security verification SQL tests
│   └── seed.sql               # Launch city restaurants, menus & promos (Onitsha, Lagos, Abuja)
├── docs/screenshots/          # Product UI screenshots
├── .github/workflows/ci.yml   # GitHub Actions CI (analyze & test all 4 packages)
├── .env.example               # Environment variable template (never commit real secrets)
├── SCHEMA.md                  # Database schema & order state machine specification (v3.0)
└── PLAN.md                    # 6-phase implementation checklist
```

---

## Key Engineering Guarantees

- **Integer Kobo Everywhere:** All monetary values are stored and computed strictly as `int` kobo (`1 NGN = 100 kobo`), formatted only at UI boundaries via `MoneyFormatter`.
- **Server-Side Authority:** Totals, delivery fees, commissions, promo discounts, and payment verification run exclusively in Supabase Edge Functions and `SECURITY DEFINER` stored procedures.
- **Strict RLS & Privacy:** Zero direct client `UPDATE` on `orders` and zero client `INSERT` on `order_status_events`. Customer street address and phone are isolated in `order_delivery_details` (revealed to riders only after `claim_order`). Delivery PINs are encrypted via `pgp_sym_encrypt` and locked after 5 failed attempts.
- **LSEE Pattern:** Every data screen implements Loading (skeleton), Success, Empty, and Error (with retry).
- **UTC Storage, Local Display:** All Postgres timestamps use `timestamptz` in UTC and render in local time via `DateFormatter`.

---

## Local Setup & Running

### 1. Environment Configuration
Copy `.env.example` or pass values via `--dart-define` (recommended for dev/staging/prod flavors):

```bash
cp .env.example .env
```

### 2. Install Monorepo Dependencies
```bash
flutter pub get
```

### 3. Run Any of the Three Apps
```bash
# Customer App
cd apps/customer
flutter run --dart-define=APP_ENV=dev --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...

# Restaurant Kitchen App
cd apps/restaurant
flutter run --dart-define=APP_ENV=dev --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...

# Rider Courier App
cd apps/rider
flutter run --dart-define=APP_ENV=dev --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

### 4. Supabase Migrations & Seed
Apply migrations in order from `supabase/migrations/` (`0001` through `202612250001_admin_operations.sql`), deploy the 5 Edge Functions in `supabase/functions/`, set `PAYSTACK_SECRET_KEY` and `FCM_SERVER_KEY` in Supabase Secrets, and run `supabase/seed.sql`.

---

## Verification & Release Notes
- Run `flutter analyze` inside `packages/foodie_core`, `apps/customer`, `apps/restaurant`, and `apps/rider`.
- Run `flutter test` inside `packages/foodie_core` (and all 3 apps in CI on Linux/macOS or Windows with Visual Studio C++ Desktop tools installed for `hive_ce_flutter`).
- For Android Play Store release: configure per-app signing keystores outside version control (`key.properties` git-ignored), distinct `applicationId`s (`com.foodie.customer`, `com.foodie.restaurant`, `com.foodie.rider`), and staged rollout.
