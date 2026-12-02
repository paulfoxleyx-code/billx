# BillX Engineering & Product Decisions

This file records product and architectural defaults chosen during the BillX audit and feature work on branch `feature/audit-fixes-and-barcode`.

---

## Phase 1 Decisions — Local Persistence Architecture

### 1. Test Compatibility via `InjectionContainer.initProduction` vs `@visibleForTesting InjectionContainer.init`
- **Decision:** Introduce `InjectionContainer.initProduction(...)` (called exclusively in `lib/main.dart`) wired only to Drift SQLite (`AppDatabase`) and `SharedPreferences`-backed `*LocalDataSource` implementations, with zero `*MockDataSource` instantiations in production. Keep `InjectionContainer.init(...)` annotated `@visibleForTesting` for the existing 75+ test suites while allowing test overrides (`useLocalPersistence`, `db`, `preferencesDataSource`).
- **Rationale:** Analyzer's `@visibleForTesting` guarantees production code in `lib/` cannot call the mock initializer, while preserving fast, isolated in-memory test runs across existing widget and BLoC tests without touching unrelated test files.

### 2. Supplemental Phase 1 Entity Fields Prior to Schema v2 Migration
- **Decision:** Keep Drift `AppDatabase` at `schemaVersion = 1` during Phase 1 (`Products`, `Parties`, `Invoices` tables). Store core rows in SQLite tables (`ProductsLocalDataSource`, `PartiesLocalDataSource`, `BillingLocalDataSource`, `DashboardLocalDataSource`, `QuickBillLocalDataSource`) and store supplemental Phase 1 fields/snapshots (`ProductItem` extras like `mrp`/`itemCode`/`isService`, `PartyItem.businessName`, active `QuickBillDraft`, `lastCompletedSale`, and `InvoiceDetail` snapshots for `InvoicePreviewLocalDataSource`) in `SharedPreferences` JSON maps until Phase 2 normalizes them into Schema v2 SQLite tables.
- **Rationale:** Strict separation between Phase 1 (wiring real persistence cleanly without breaking Schema v1) and Phase 2 (Schema v2 + migrations). Zero user data is dropped across restarts even during Phase 1.

### 3. Account Profile, Bank & UPI Local Persistence in Phase 1
- **Decision:** Persist `UserProfile` (`AccountLocalDataSource`), all `OnboardingPreferences` fields (including location, tax ID, and invoice print switches), Bank details (`BankAccountPage`), UPI details (`UpiDetailsPage`), and accepted payment method toggles (`PaymentDetailsPage`) via `SharedPreferences` now in Phase 1. Moving sensitive values (PIN hash, bank account secrets) into encrypted storage (`flutter_secure_storage` / SQLCipher) is deferred to Phases 3 and 4 as scheduled.

### 4. Debug-Only Guard for Demo Data & `enableDemo*` Flags
- **Decision:** Gate all `enableDemo*` getters/setters and demo fallback branches (`DashboardMockDataSource`, `BillingMockDataSource`, `PartiesMockDataSource`, `ProductsMockDataSource`, `QuickBillMockDataSource`, and `CategoryProductsPage`) with `kDebugMode`.
- **Rationale:** Allows tests and debug builds (`flutter test` runs with `kDebugMode == true`) to exercise fixtures while ensuring release builds (`kDebugMode == false`) compile away demo data branches cleanly.
