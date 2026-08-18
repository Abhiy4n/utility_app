# Finance Tracker — Database Schema & Implementation Plan

> **Status:** Static UI demo complete · No persistence yet  
> **Last updated:** August 18, 2026

This document maps every screen in the Flutter static demo to a PostgreSQL-style schema and outlines a phased path from mock in-memory state to real data.

---

## Table of contents

1. [Current state](#current-state)
2. [Architecture overview](#architecture-overview)
3. [Entity relationship diagram](#entity-relationship-diagram)
4. [Table definitions](#table-definitions)
5. [Screen → table mapping](#screen--table-mapping)
6. [Computed views](#computed-views-no-extra-tables)
7. [Premium feature gating](#premium-feature-gating)
8. [Known gaps in static demo](#known-gaps-in-static-demo)
9. [Implementation phases](#implementation-phases)
10. [Recommended tech stack](#recommended-tech-stack)

---

## Current state

| Area | Status |
| --- | --- |
| Home dashboard | UI only — balance + recent activity from hardcoded `_Transaction` list |
| Wallet | UI + local state — `WalletTransaction` list, editable budget |
| Todos | UI + local state — `TodoItem` list with Today / Upcoming / Completed tabs |
| Reports | UI only — mock chart data and top expenses |
| Settings | UI + partial app state — `userName`, `userEmail`, `darkMode` flow from `FinanceTrackerApp` |
| Subscription | UI only — ProFin Plus paywall with demo QR `PROFIN-DEMO-QR-2026` |
| Tests | 7 widget tests passing |
| Persistence | None |
| Auth | None |
| Premium enforcement | UI gate only — `SubscriptionPage.open()` on tap, no `is_premium` check |

---

## Architecture overview

```
┌─────────────────────────────────────────────────────────┐
│                    FinanceTrackerApp                      │
│  (theme, userName, userEmail, darkMode)                 │
└────────────────────────┬────────────────────────────────┘
                         │
     ┌───────────────────┼───────────────────┐
     ▼                   ▼                   ▼
 DashboardScreen    WalletPage          SettingsPage
 (mock activity)   (WalletTransaction)  (local toggles)
     │                   │                   │
     ▼                   ▼                   ▼
 TodoPage           ReportPage         SubscriptionPage
 (TodoItem)         (mock aggregates)  (demo QR)
```

**Target architecture (post Phase 3):**

```
Flutter UI
    ↓
Repository layer (transactions, todos, settings, reports)
    ↓
Local DB (Drift/SQLite)  ←→  Remote API (optional, Phase 4+)
    ↓
PostgreSQL (12 tables below)
```

---

## Entity relationship diagram

```mermaid
erDiagram
    users ||--|| user_settings : has
    users ||--|| user_security : has
    users ||--|| subscriptions : has
    users ||--o{ budgets : owns
    users ||--o{ categories : owns
    users ||--o{ transactions : records
    users ||--o{ todos : tracks
    users ||--o{ notification_preferences : configures
    users ||--o{ exports : requests
    users ||--o{ backups : syncs
    users ||--o{ report_snapshots : caches
    categories ||--o{ transactions : tags
    budgets ||--o{ transactions : limits
    budgets ||--o{ todos : links
    categories ||--o{ todos : links
```

**12 tables · `users` is the root entity**

---

## Table definitions

### `users`

Core identity — one row per person using the app.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | Primary key |
| `email` | VARCHAR(255) | UNIQUE, NOT NULL | Login email |
| `display_name` | VARCHAR(120) | NOT NULL | Shown on home + settings |
| `avatar_url` | TEXT | NULL | Profile picture URL |
| `password_hash` | TEXT | NULL | Null if OAuth-only |
| `created_at` | TIMESTAMPTZ | NOT NULL | Account created |
| `updated_at` | TIMESTAMPTZ | NOT NULL | Last profile change |

**Indexes:** `UNIQUE (email)`, `INDEX (created_at)`

---

### `user_settings`

All toggles and preferences from the Settings screen.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `user_id` | UUID | PK, FK → users.id | One row per user |
| `dark_mode` | BOOLEAN | DEFAULT false | Theme preference |
| `budget_alerts` | BOOLEAN | DEFAULT true | Warn near budget limit |
| `transaction_reminders` | BOOLEAN | DEFAULT true | Daily log nudges |
| `weekly_report` | BOOLEAN | DEFAULT false | Premium — email summary |
| `currency_code` | CHAR(3) | DEFAULT 'USD' | ISO 4217: USD, EUR, GBP, NPR |
| `locale` | VARCHAR(10) | DEFAULT 'en' | Formatting locale |
| `timezone` | VARCHAR(64) | DEFAULT 'UTC' | Due dates + reports |
| `updated_at` | TIMESTAMPTZ | NOT NULL | Last settings save |

**Relations:** FK `user_id → users.id ON DELETE CASCADE`

---

### `user_security`

PIN and biometric lock from the Security section.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `user_id` | UUID | PK, FK → users.id | One row per user |
| `pin_hash` | TEXT | NULL | Hashed 4–6 digit PIN |
| `pin_salt` | TEXT | NULL | Salt for PIN hash |
| `biometric_lock` | BOOLEAN | DEFAULT false | Require Face ID / fingerprint |
| `failed_attempts` | SMALLINT | DEFAULT 0 | Brute-force counter |
| `locked_until` | TIMESTAMPTZ | NULL | Temporary lockout expiry |
| `updated_at` | TIMESTAMPTZ | NOT NULL | Last security change |

**Relations:** FK `user_id → users.id ON DELETE CASCADE`

---

### `subscriptions`

ProFin Plus premium status and billing cycle.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `user_id` | UUID | PK, FK → users.id | One active sub per user |
| `is_premium` | BOOLEAN | DEFAULT false | Gates premium features |
| `plan_name` | VARCHAR(64) | DEFAULT 'ProFin Plus' | Plan label |
| `status` | VARCHAR(20) | NOT NULL | trial \| active \| expired \| cancelled |
| `trial_ends_at` | TIMESTAMPTZ | NULL | 7-day trial end |
| `current_period_end` | TIMESTAMPTZ | NULL | Renewal date |
| `external_ref` | VARCHAR(128) | NULL | Stripe / store receipt id |
| `updated_at` | TIMESTAMPTZ | NOT NULL | Last billing sync |

**Indexes:** `PK (user_id)`, `INDEX (status)`, `INDEX (current_period_end)`

---

### `budgets`

Monthly budget card on Wallet — total spend cap.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | Budget id |
| `user_id` | UUID | FK → users.id | Owner |
| `name` | VARCHAR(80) | NOT NULL | e.g. Monthly, Housing |
| `amount` | DECIMAL(14,2) | NOT NULL | Cap amount |
| `currency_code` | CHAR(3) | NOT NULL | Matches user_settings |
| `period` | VARCHAR(20) | DEFAULT 'monthly' | monthly \| weekly \| yearly |
| `starts_on` | DATE | NOT NULL | Period start |
| `ends_on` | DATE | NULL | Null = recurring |
| `is_active` | BOOLEAN | DEFAULT true | Current budget flag |
| `created_at` | TIMESTAMPTZ | NOT NULL | |

**Indexes:** `INDEX (user_id, is_active)`, `INDEX (user_id, starts_on)`

---

### `categories`

Expense / income / balance categories (Food, Home bills, Fun, etc.).

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | Category id |
| `user_id` | UUID | FK → users.id, NULL | Null = system default |
| `name` | VARCHAR(80) | NOT NULL | Display label |
| `slug` | VARCHAR(80) | NOT NULL | food, home_bills, fun |
| `type` | VARCHAR(20) | NOT NULL | expense \| income \| balance |
| `icon_key` | VARCHAR(40) | NOT NULL | Material icon name |
| `color_hex` | CHAR(7) | NOT NULL | UI accent color |
| `is_system` | BOOLEAN | DEFAULT false | Shipped defaults |
| `is_active` | BOOLEAN | DEFAULT true | Soft delete |
| `sort_order` | SMALLINT | DEFAULT 0 | Dropdown order |

**Indexes:** `UNIQUE (user_id, slug)`, `INDEX (user_id, type)`

**Seed data:** Map from `WalletCategory` enum in `lib/staticdemo/wallet.dart` (12 categories across expense, income, balance types).

---

### `transactions`

Real wallet records — replaces static `WalletTransaction` and home `_Transaction`.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | Transaction id |
| `user_id` | UUID | FK → users.id | Owner |
| `category_id` | UUID | FK → categories.id | Food, Salary, etc. |
| `budget_id` | UUID | FK → budgets.id, NULL | Optional budget link |
| `type` | VARCHAR(20) | NOT NULL | expense \| income \| balance |
| `title` | VARCHAR(120) | NOT NULL | Starbucks, Salary… |
| `amount` | DECIMAL(14,2) | NOT NULL, CHECK > 0 | Always positive |
| `currency_code` | CHAR(3) | NOT NULL | ISO currency |
| `note` | TEXT | NULL | Optional memo |
| `occurred_at` | TIMESTAMPTZ | NOT NULL | When it happened |
| `created_at` | TIMESTAMPTZ | NOT NULL | When logged |
| `updated_at` | TIMESTAMPTZ | NOT NULL | Last edit |

**Indexes:**
- `INDEX (user_id, occurred_at DESC)`
- `INDEX (user_id, type, occurred_at)`
- `INDEX (user_id, category_id)`

---

### `todos`

Task list — Today / Upcoming / Completed tabs.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | Task id |
| `user_id` | UUID | FK → users.id | Owner |
| `title` | VARCHAR(200) | NOT NULL | Task title |
| `description` | TEXT | NULL | Long text, expandable |
| `priority` | VARCHAR(10) | NOT NULL | high \| med \| low |
| `due_at` | TIMESTAMPTZ | NULL | Null = any time |
| `is_completed` | BOOLEAN | DEFAULT false | Checkbox state |
| `completed_at` | TIMESTAMPTZ | NULL | When marked done |
| `budget_id` | UUID | FK → budgets.id, NULL | Linked budget |
| `category_id` | UUID | FK → categories.id, NULL | Linked category |
| `icon_key` | VARCHAR(40) | NULL | Leading icon |
| `created_at` | TIMESTAMPTZ | NOT NULL | |
| `updated_at` | TIMESTAMPTZ | NOT NULL | |

**Indexes:** `INDEX (user_id, is_completed, due_at)`, `INDEX (user_id, priority)`

**Tab queries:**
- **Today:** `due_at::date = CURRENT_DATE AND is_completed = false`
- **Upcoming:** `due_at > CURRENT_DATE AND is_completed = false`
- **Completed:** `is_completed = true ORDER BY completed_at DESC`

---

### `notification_preferences`

Granular notification channels (extends Settings toggles).

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | |
| `user_id` | UUID | FK → users.id | |
| `kind` | VARCHAR(40) | NOT NULL | budget_alert \| txn_reminder \| weekly_report |
| `channel` | VARCHAR(20) | NOT NULL | push \| email |
| `is_enabled` | BOOLEAN | DEFAULT true | |
| `schedule` | VARCHAR(64) | NULL | Cron or day/time |

**Indexes:** `UNIQUE (user_id, kind, channel)`

---

### `exports`

Premium export data (CSV) job history.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | |
| `user_id` | UUID | FK → users.id | |
| `format` | VARCHAR(10) | NOT NULL | csv \| json |
| `status` | VARCHAR(20) | NOT NULL | pending \| done \| failed |
| `file_url` | TEXT | NULL | Download link |
| `requested_at` | TIMESTAMPTZ | NOT NULL | |
| `completed_at` | TIMESTAMPTZ | NULL | |

**Indexes:** `INDEX (user_id, requested_at DESC)`

---

### `backups`

Premium backup and sync metadata per device.

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | |
| `user_id` | UUID | FK → users.id | |
| `device_id` | VARCHAR(128) | NOT NULL | Client device uuid |
| `last_synced_at` | TIMESTAMPTZ | NULL | Last successful sync |
| `snapshot_url` | TEXT | NULL | Encrypted backup blob |
| `created_at` | TIMESTAMPTZ | NOT NULL | |

**Indexes:** `UNIQUE (user_id, device_id)`

---

### `report_snapshots`

Cached Reports aggregates (optional — can compute live from `transactions`).

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | UUID | PK | |
| `user_id` | UUID | FK → users.id | |
| `period` | VARCHAR(20) | NOT NULL | this_month \| last_month \| last_3_months |
| `period_start` | DATE | NOT NULL | |
| `period_end` | DATE | NOT NULL | |
| `total_income` | DECIMAL(14,2) | NOT NULL | |
| `total_spent` | DECIMAL(14,2) | NOT NULL | |
| `net_savings` | DECIMAL(14,2) | NOT NULL | income − spent |
| `top_expenses_json` | JSONB | NOT NULL | Ranked categories |
| `cashflow_json` | JSONB | NOT NULL | Monthly bars |
| `generated_at` | TIMESTAMPTZ | NOT NULL | |

**Indexes:** `UNIQUE (user_id, period, period_start)`, `INDEX (user_id, generated_at DESC)`

---

## Screen → table mapping

| UI screen / control | Table(s) | Key fields |
| --- | --- | --- |
| Home → Welcome header | `users` | `display_name` |
| Home → Balance card | `transactions` (aggregate) | SUM by `type` |
| Home → Recent activity | `transactions` | Latest rows by `occurred_at` |
| Wallet → Balance summary | `transactions` (aggregate) | income, spent, balance |
| Wallet → Budget ring | `budgets` + `transactions` | `amount` vs SUM(expense) |
| Wallet → Transaction list | `transactions` + `categories` | Full row + category join |
| Wallet → Add transaction | `transactions` + `categories` | INSERT |
| Todos → Task cards | `todos` | title, description, priority, due_at |
| Todos → Add task | `todos` | INSERT |
| Reports → Summary metrics | `transactions` or `report_snapshots` | Aggregates |
| Reports → Cash flow chart | `report_snapshots` or SQL | Monthly income vs spent |
| Reports → Top expenses | `transactions` GROUP BY category | Category totals |
| Settings → Profile | `users` | display_name, email, avatar_url |
| Settings → Dark mode | `user_settings` | dark_mode |
| Settings → Budget alerts | `user_settings` | budget_alerts |
| Settings → Transaction reminders | `user_settings` | transaction_reminders |
| Settings → Weekly report | `user_settings` + `subscriptions` | weekly_report, is_premium |
| Settings → Currency | `user_settings` | currency_code |
| Settings → Manage categories | `categories` | Premium — custom CRUD |
| Settings → Biometric lock | `user_security` | biometric_lock |
| Settings → Change PIN | `user_security` | pin_hash, pin_salt |
| Settings → Export data | `exports` | Premium job |
| Settings → Backup & sync | `backups` | Premium job |
| Subscription page | `subscriptions` | is_premium, plan_name, status |

---

## Computed views (no extra tables)

### `wallet_summary`

```
balance     = SUM(income + balance_adjustments) − SUM(expenses)
income_total = SUM(type = 'income')
spent_total  = SUM(type = 'expense')
```

Powers Home balance card and Wallet balance summary.

### `budget_progress`

```
remaining    = budgets.amount − SUM(expenses in period)
progress_pct = spent / budgets.amount
```

Powers Wallet budget ring (currently hardcoded at 68% / $1,350 remaining).

### `top_expenses`

```sql
SELECT category_id, SUM(amount) AS total
FROM transactions
WHERE user_id = ? AND type = 'expense'
  AND occurred_at >= period_start
GROUP BY category_id
ORDER BY total DESC
LIMIT 5
```

Powers Reports "Top expenses" without duplicating data if `report_snapshots` is omitted.

---

## Premium feature gating

| Feature | Gate | Table |
| --- | --- | --- |
| Manage categories | `subscriptions.is_premium = true` | `categories` (custom CRUD) |
| Weekly report toggle | `subscriptions.is_premium = true` | `user_settings.weekly_report` |
| Export data | `subscriptions.is_premium = true` | `exports` |
| Backup & sync | `subscriptions.is_premium = true` | `backups` |

**Current demo:** Tapping any gated setting opens `SubscriptionPage` (ProFin Plus, $4.99/mo, demo QR `PROFIN-DEMO-QR-2026`). No actual premium state is stored or checked.

**Target:** Add `PremiumService` that reads `subscriptions.is_premium` and blocks writes / toggles server-side and in the repository layer.

---

## Known gaps in static demo

| Gap | Location | Fix in phase |
| --- | --- | --- |
| Duplicate transaction models | `main.dart` `_Transaction` vs `wallet.dart` `WalletTransaction` | Phase 1 — unify to single `Transaction` model |
| No shared state | Each screen owns its own list | Phase 1 — repository + provider/riverpod |
| Settings toggles not persisted | `settings.dart` local `_budgetAlerts`, etc. | Phase 1 — `user_settings` table |
| Premium not enforced | `settings.dart` opens paywall on tap only | Phase 2 — wire `is_premium` |
| Reports use mock data | `report.dart` hardcoded bars | Phase 2 — query `transactions` |
| Todo `timing` is display string | `todo.dart` `TodoItem.timing` | Phase 1 — replace with `due_at` TIMESTAMPTZ |
| No auth / multi-user | Single hardcoded Jessica | Phase 3 — auth + `users` table |
| No offline sync | N/A | Phase 4 — local SQLite + sync |

---

## Implementation phases

### Phase 0 — Foundation (current)

- [x] Static UI for all 5 tabs + subscription paywall
- [x] Widget tests (7 passing)
- [x] Database schema design (this document)
- [ ] Add `docs/` reference in README

### Phase 1 — Local persistence

**Goal:** Replace in-memory mock state with on-device SQLite via Drift.

| Task | Files affected |
| --- | --- |
| Add Drift + build_runner | `pubspec.yaml` |
| Define Dart models matching schema | `lib/models/` |
| Create Drift tables + DAOs | `lib/database/` |
| Seed default categories from `WalletCategory` | `lib/database/seeds.dart` |
| Unify `_Transaction` + `WalletTransaction` | `lib/models/transaction.dart` |
| Repository: `TransactionRepository` | `lib/repositories/` |
| Repository: `TodoRepository` | `lib/repositories/` |
| Repository: `SettingsRepository` | `lib/repositories/` |
| Repository: `BudgetRepository` | `lib/repositories/` |
| Wire Wallet page to repository | `lib/staticdemo/wallet.dart` |
| Wire Todos page to repository | `lib/staticdemo/todo.dart` |
| Wire Home recent activity to same transaction repo | `lib/main.dart` |
| Persist settings toggles + currency | `lib/staticdemo/settings.dart` |

**Exit criteria:** App survives restart; wallet and todos survive restart; settings persist.

### Phase 2 — Reports + premium state

**Goal:** Live aggregates and real premium gating.

| Task | Details |
| --- | --- |
| `ReportRepository` | Compute cash flow, top expenses, summary from transactions |
| Wire Reports page | Replace mock `_CashFlowPoint` / `_ExpenseData` |
| `SubscriptionRepository` | Local `subscriptions` row; demo "purchase" sets `is_premium = true` |
| `PremiumService` | Central check before gated actions |
| Wire Settings premium toggles | Block enable unless premium; allow disable always |

**Exit criteria:** Reports reflect real wallet data; premium unlock persists locally.

### Phase 3 — Auth + user profile

**Goal:** Multi-user support with secure sign-in.

| Task | Details |
| --- | --- |
| Auth provider | Supabase Auth, Firebase Auth, or custom JWT |
| Login / sign-up screens | Email + password minimum |
| `users`, `user_security` tables | Profile CRUD, PIN hash storage |
| Scope all queries by `user_id` | Repository layer enforcement |
| Biometric lock | `local_auth` package + `user_security.biometric_lock` |

**Exit criteria:** Two users on same device see isolated data after login.

### Phase 4 — Cloud sync + premium billing

**Goal:** Backup, export, and real payments.

| Task | Details |
| --- | --- |
| Remote PostgreSQL (Supabase / Neon) | Deploy schema from this doc |
| Sync engine | Push/pull transactions, todos, settings |
| `exports` job worker | Generate CSV, store in object storage |
| `backups` encrypted snapshots | Premium feature |
| Payment integration | Stripe / App Store / Play Billing → `subscriptions.external_ref` |
| Weekly report email | Background job reading `notification_preferences` |

**Exit criteria:** Data syncs across devices; real subscription activates premium.

---

## Recommended tech stack

| Layer | Recommendation | Alternative |
| --- | --- | --- |
| Local DB | [Drift](https://drift.simonbinder.eu/) (SQLite) | Isar, Hive |
| State management | [Riverpod](https://riverpod.dev/) | Provider, Bloc |
| Remote DB | [Supabase](https://supabase.com/) (PostgreSQL) | Neon + custom API |
| Auth | Supabase Auth | Firebase Auth |
| Payments | RevenueCat + store billing | Stripe (web) |
| Export storage | Supabase Storage / S3 | Local file share only (Phase 2) |

---

## File structure (target)

```
lib/
├── main.dart
├── models/
│   ├── transaction.dart
│   ├── todo.dart
│   ├── category.dart
│   ├── budget.dart
│   ├── user_settings.dart
│   └── subscription.dart
├── database/
│   ├── app_database.dart
│   ├── tables/
│   └── seeds.dart
├── repositories/
│   ├── transaction_repository.dart
│   ├── todo_repository.dart
│   ├── settings_repository.dart
│   ├── budget_repository.dart
│   └── report_repository.dart
├── services/
│   └── premium_service.dart
└── staticdemo/          ← rename to features/ when wired
    ├── wallet.dart
    ├── todo.dart
    ├── report.dart
    ├── settings.dart
    └── subscription.dart
```

---

## Related artifacts

- Interactive ER diagram canvas: `.cursor/projects/d-finance-tracker/canvases/finance-tracker-db-schema.canvas.tsx`
- Widget tests: `test/widget_test.dart`
- Design tokens: primary `#2036BD`, background `#F8F9FA`, Inter via `google_fonts`
