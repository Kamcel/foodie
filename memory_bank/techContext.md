# Tech Context — Foodie Multi-App System

## Technologies & Frameworks
- **Framework:** Flutter (stable channel, Dart 3.0+ with sound null safety)
- **Monorepo:** Dart workspace / Melos
- **State Management:** Riverpod 3 with code generation (`riverpod_annotation`, `riverpod_generator`)
- **Immutability & Serialization:** Freezed 3 (`freezed_annotation`, `freezed`) with `json_serializable`
- **Navigation:** GoRouter 17 (`go_router`) with auth redirect guards
- **Local Cache & Storage:** Hive CE (`hive_ce`, `hive_ce_flutter`, `hive_ce_generator`) for session tokens, user profile, cart persistence, and app preferences. No Drift needed.
- **Backend & Database:** Supabase (PostgreSQL 15+, PostgREST, Supabase Auth, Supabase Storage, Supabase Realtime, Supabase Edge Functions / Deno)
- **Payment Gateway:** Paystack (Nigeria NGN card, bank transfer, USSD) verified via Edge Functions and HMAC webhook signatures
- **Maps & Location:** Google Maps Flutter (`google_maps_flutter`), `geolocator`, `geocoding`. Background tracking via Android Foreground Service for riders.

## Development & Build Environment
- **Platform Targets:** Android (API 21+), iOS (iOS 13+)
- **Code Generation Command:** `flutter pub run build_runner build --delete-conflicting-outputs`
- **Linting & Analysis:** `flutter_lints`, `riverpod_lint`, zero warnings policy.
- **Flavors:** `dev`, `staging`, `prod` configured via `--dart-define` and git-ignored `.env` files.
