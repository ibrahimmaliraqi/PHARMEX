# PHARMEX Technical Architecture & Deployment Guide

## 1. System Overview

**PHARMEX** is a multi-tenant SaaS Pharmacy Management System built with **Flutter** (Android, Tablet, Web/Desktop) and **Supabase** (Auth, PostgreSQL + RLS, Storage, Edge Functions, RPC Functions), with **Wayl.io** as the Iraqi Dinar (`IQD`) subscription payment gateway.

### Clean Architecture Layers (`lib/`)
- **`lib/core/`**: Configuration (`AppConfig`), GetIt DI (`injection_container.dart`), GoRouter navigation (`app_router.dart`), Material 3 medical design system (`app_colors.dart`, `app_typography.dart`, `app_theme.dart`), Arabic/English localization (`LocaleCubit`, `l10n_extensions.dart`), Stable Device ID service (`device_identity_service.dart` powered by `stable_device_id`), centralized validation/formatting/error mapping, and reusable SaaS widgets (`AppShellScaffold`, `AppCard`, `AppButton`, `AppTextField`, `AppStatusBadge`, `AppEmptyState`, `AppLoadingSkeleton`).
- **`lib/domain/`**: Pure immutable entities (`Equatable`) and abstract repository contracts with zero backend SDK coupling.
- **`lib/data/`**: Supabase PostgREST, RPC, Storage, and Edge Function repository implementations (`AuthRepositoryImpl`, `PharmacyRepositoryImpl`, `MedicineRepositoryImpl`, `InventoryRepositoryImpl`, `PosRepositoryImpl`, `DashboardRepositoryImpl`, `SubscriptionRepositoryImpl`).
- **`lib/presentation/`**: Feature modules organized by domain (`auth`, `dashboard`, `medicines`, `inventory`, `pos`, `reports`, `subscriptions`, `profile`), each using `Cubit` / `Bloc` for state management.

---

## 2. Database Schema & Security Model (`supabase/migrations/`)

### Core Tables
1. `profiles`: Linked 1-to-1 with `auth.users` via trigger `on_auth_user_created`. Stores `preferred_locale` (`ar` default, `en`), `default_pharmacy_id`, and trigger-protected `is_platform_admin`.
2. `pharmacies`: Independent tenant workspaces (`currency_code = 'IQD'`, configurable `near_expiry_days`).
3. `pharmacy_members`: Maps users to pharmacies (`owner`, `pharmacist`, `cashier`) for future multi-staff expansion.
4. `pharmacy_devices`: Enforces **One Account – One Device** using partial unique index `uq_pharmacy_devices_active_user` (`WHERE status = 'active'`) bound to the device's `Stable Device ID` (`device_id`) without relying on `auth_session_id`.
5. `device_change_requests` & `security_audit_logs`: Self-service email OTP device transfer requests (single-use, 10-minute TTL, max 5 OTP attempts, bound to `user_id` and `new_device_id`) and immutable audit events.
6. `medicines`: Stores commercial name, active ingredient, company, dosage, 11 dosage forms, purchase/sale prices, barcode (unique per pharmacy), private image path, and `pg_trgm` GIN indexes for fast Arabic & English search. Expiry dates are **not** stored here.
7. `medicine_batches`: Multi-batch tracking (`batch_number`, `quantity`, `purchase_price`, `sale_price`, `expiry_date`) with composite tenant foreign keys `(medicine_id, pharmacy_id)` and FEFO index `(pharmacy_id, medicine_id, expiry_date ASC)`.
8. `inventory_movements`: Immutable stock ledger (`receive`, `sale`, `outgoing`, `damaged`, `expired`, `adjustment_in`, `adjustment_out`) enforced by triggers (`guard_batch_stock_mutation`, `guard_inventory_movement_write`) blocking any untracked stock updates outside PostgreSQL RPCs.
9. `pharmacy_invoice_counters`, `sales`, `sale_items`: Sequential per-pharmacy invoice numbering (`INV-YYYY-00001`), atomic POS sale headers, and FEFO batch-level invoice line items.
10. `subscription_plans`, `subscriptions`, `payments`, `payment_webhook_events`: DB-configurable plans (`monthly`: 15,000 IQD / 30 days; `yearly`: 150,000 IQD / 365 days), Wayl payment tracking, 1-to-1 `payment_id` uniqueness, and webhook idempotency logs.

### Server-Side Enforcement & RPCs
- **Multi-Tenant + Device + Subscription RLS**: Operational tables enforce `is_authorized_device() AND is_pharmacy_member(pharmacy_id)` (where `is_authorized_device()` verifies the `x-device-id` request header against `pharmacy_devices.status = 'active'` for `auth.uid()`), with operational mutations additionally requiring `is_subscription_active(pharmacy_id)`. Read access (`SELECT`) and subscription renewal remain accessible if a subscription expires so pharmacy data is preserved.
- **`create_pos_sale`**: Runs inside a single PostgreSQL transaction, locks unexpired batches in deterministic `medicine_id` and `expiry_date ASC` order (`FOR UPDATE`), validates total available stock, allocates batches using **FEFO**, uses server-side DB prices, deducts batch quantities, inserts `sale_items` and `inventory_movements`, and rolls back completely if any step fails.
- **`get_expiry_batches`**: Supports `near_expiry`, `expired`, `all`, and cross-year `range` filters (`Start Month/Year` to `End Month/Year`, e.g., Dec 2026 through Mar 2027).
- **`activate_subscription_from_payment`**: `service_role`-only idempotent RPC locked via `FOR UPDATE` on `payments` that carries forward remaining days on early renewals and creates `subscriptions` records only after server-verified payment.

---

## 3. One Account – One Device Architecture (Stable Device ID + Email OTP)

1. The Flutter client retrieves the platform **Stable Device ID** via `stable_device_id` (`Settings.Secure.ANDROID_ID` on Android; Keychain UUID on iOS) and attaches it as the `x-device-id` header on all Supabase requests.
2. On first login, `device-guard` (`action: 'verify_or_register'`) binds that Stable Device ID to the user in `pharmacy_devices` (`status = 'active'`).
3. Subsequent logins or logout/login cycles from the same device (including reinstalls when the OS preserves the Stable Device ID) match `pharmacy_devices.device_id` directly without extra verification.
4. Any direct API call without a matching `x-device-id` header is rejected by PostgreSQL RLS (`is_authorized_device() = false`) and Edge Functions (`verifyActiveDevice`).
5. If a user signs in from a different device, the app routes to `DeviceBlockedPage` for self-service **Email OTP Device Change**:
   - `device-guard` (`action: 'request_device_change'`) creates a `device_change_requests` row (`user_id`, `new_device_id`, 10-min expiry) and sends a 6-digit OTP via Supabase Auth (`signInWithOtp`).
   - `device-guard` (`action: 'verify_device_change'`) verifies the OTP server-side via `verifyOtp`, checks request ownership, expiry, and attempt limits (max 5), and atomically executes `complete_device_change` RPC to revoke the old device and activate the new device without admin intervention.

---

## 4. Wayl.io Payment Integration (`supabase/functions/`)

- `create-wayl-payment`: Authenticates user + verified device + pharmacy membership, reads plan price/duration directly from `subscription_plans` (never from client), inserts `Pending` row in `payments`, calls `POST https://api.thewayl.com/api/v1/links` with `X-WAYL-AUTHENTICATION`, and returns the checkout URL.
- `wayl-webhook`: Reads exact raw body bytes (`req.arrayBuffer()`), validates `x-wayl-signature-256` HMAC-SHA256 using constant-time byte comparison (`WAYL_WEBHOOK_SECRET`), cross-verifies against `GET https://api.thewayl.com/api/v1/links/{referenceId}`, validates `amount` and `currency == 'IQD'`, prevents duplicate activation via `payment_webhook_events` + `activate_subscription_from_payment`, and maps official Wayl statuses (`Created`, `Pending`, `Processing`, `Complete`, `Delivered`, `Cancelled`, `Rejected`, `Returned`, `Paid`, `Failed`).
- `verify-wayl-payment`: Lets the Flutter app poll/verify payment status server-side after user redirection from Wayl checkout.

---

## 5. Required External Secrets & Deployment Steps

### Secrets to Configure in Supabase (`supabase secrets set`)
```powershell
supabase secrets set --project-ref zoykiygbdcxlveepppex `
  WAYL_API_KEY="your_wayl_merchant_secret_token" `
  WAYL_WEBHOOK_SECRET="your_strong_webhook_secret_min_10_chars" `
  WAYL_ENV="test"
```
*(Switch `WAYL_ENV="live"` and replace `WAYL_API_KEY` with your live Wayl token only after completing sandbox testing.)*

### Database Migrations & Edge Functions Deployment
```powershell
supabase link --project-ref zoykiygbdcxlveepppex
supabase db push --remote=zoykiygbdcxlveepppex
supabase functions deploy --remote=zoykiygbdcxlveepppex --use-api
```
