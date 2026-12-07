# PHARMEX — SaaS Pharmacy Management System

**PHARMEX** is a multi-tenant commercial SaaS Pharmacy Management System built with **Flutter** and **Supabase**, featuring full **Arabic (RTL, default)** and **English (LTR)** localization, **One-Account-One-Device** cryptographic protection, **FEFO** batch allocation, atomic PostgreSQL POS transactions, and **Wayl.io (IQD)** subscription billing.

## Architecture & Modules

- **Clean Architecture (`lib/`)**:
  - `core/`: Design system (`#117A65` medical palette, `Cairo` & `Inter` typography, light/dark themes), `go_router` navigation, `GetIt` DI, Ed25519 device identity, Arabic/English `LocaleCubit`, centralized error mapping & validators, reusable responsive shell.
  - `domain/`: Immutable entities and repository interfaces.
  - `data/`: Supabase Auth, PostgREST, RPC, Storage, and Edge Function repository implementations.
  - `presentation/`: Cubit/BLoC state management and 25 responsive screens for Android, Tablet, and Web.
- **Supabase Backend (`supabase/`)**:
  - `migrations/`: 4 ordered PostgreSQL migrations (`profiles`, `pharmacies`, `pharmacy_members`, `pharmacy_devices`, `verified_device_sessions`, `device_recovery_requests`, `medicines`, `medicine_batches`, `inventory_movements`, `sales`, `sale_items`, `subscription_plans`, `subscriptions`, `payments`, `payment_webhook_events`, `security_audit_logs`), strict RLS, stock mutation guard triggers, and atomic RPCs (`create_pos_sale`, `receive_medicine_batch`, `record_inventory_movement`, `get_expiry_batches`, `get_dashboard_metrics`, `get_reports_summary`, `activate_subscription_from_payment`).
  - `functions/`: Deno Edge Functions (`device-guard`, `admin-device-reset`, `create-wayl-payment`, `verify-wayl-payment`, `wayl-webhook`).

## Documentation & Setup

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the complete schema overview, security model, Wayl.io webhook verification details, required secrets (`WAYL_API_KEY`, `WAYL_WEBHOOK_SECRET`, `WAYL_ENV`, `ADMIN_API_SECRET`), and deployment steps.

## Verification Commands

```powershell
# Flutter tests (unit, widget RTL/LTR & mobile/desktop layout, integration flow)
flutter test

# Supabase Edge Function tests & TypeScript checks
deno test --config supabase/functions/deno.json supabase/functions/_shared/crypto_test.ts
deno check --config supabase/functions/deno.json supabase/functions/device-guard/index.ts supabase/functions/admin-device-reset/index.ts supabase/functions/create-wayl-payment/index.ts supabase/functions/verify-wayl-payment/index.ts supabase/functions/wayl-webhook/index.ts
```
