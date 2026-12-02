# BillX Engineering & Product Decisions

This file records product and architectural defaults chosen during the BillX audit and feature work on branch `feature/audit-fixes-and-barcode`.

---

## Phase 1 Decisions — Local Persistence Architecture

### 1. Test Compatibility via `InjectionContainer.initProduction` vs `@visibleForTesting InjectionContainer.init`
- **Decision:** Introduce `InjectionContainer.initProduction(...)` (called exclusively in `lib/main.dart`) wired only to Drift SQLite (`AppDatabase`) and `SharedPreferences`-backed `*LocalDataSource` implementations, with zero `*MockDataSource` instantiations in production. Keep `InjectionContainer.init(...)` annotated `@visibleForTesting` for the existing test suites while allowing test overrides (`db`, `preferencesDataSource`, `*DataSourceParam`).
- **Rationale:** Analyzer's `@visibleForTesting` guarantees production code in `lib/` cannot call the mock initializer, while preserving fast, isolated in-memory test runs across existing widget and BLoC tests without touching unrelated test files.

### 2. Supplemental Phase 1 Entity Fields Prior to Schema v2 Migration
- **Decision:** Keep Drift `AppDatabase` at `schemaVersion = 1` during Phase 1 (`Products`, `Parties`, `Invoices` tables). Store core rows in SQLite tables (`ProductsLocalDataSource`, `PartiesLocalDataSource`, `BillingLocalDataSource`, `DashboardLocalDataSource`, `QuickBillLocalDataSource`) and store supplemental Phase 1 fields/snapshots (`ProductItem` extras like `mrp`/`itemCode`/`isService`, `PartyItem.businessName`, active `QuickBillDraft`, `lastCompletedSale`, and `InvoiceDetail` snapshots for `InvoicePreviewLocalDataSource`) in `SharedPreferences` JSON maps until Phase 2 normalizes them into Schema v2 SQLite tables.
- **Rationale:** Strict separation between Phase 1 (wiring real persistence cleanly without breaking Schema v1) and Phase 2 (Schema v2 + migrations). Zero user data is dropped across restarts even during Phase 1.

### 3. Account Profile, Bank & UPI Local Persistence in Phase 1
- **Decision:** Persist `UserProfile` (`AccountLocalDataSource`), all `OnboardingPreferences` fields (including location, tax ID, and invoice print switches), Bank details (`BankAccountPage`), UPI details (`UpiDetailsPage`), and accepted payment method toggles (`PaymentDetailsPage`) via `SharedPreferences` now in Phase 1. Moving sensitive values (PIN hash, bank account secrets) into encrypted storage (`flutter_secure_storage` / SQLCipher) is deferred to Phases 3 and 4 as scheduled.

### 4. Debug-Only Guard for Demo Data & `enableDemo*` Flags
- **Decision:** Gate all `enableDemo*` getters/setters and demo fallback branches (`DashboardMockDataSource`, `BillingMockDataSource`, `PartiesMockDataSource`, `ProductsMockDataSource`, `QuickBillMockDataSource`, and `CategoryProductsPage`) with `kDebugMode`.
- **Rationale:** Allows tests and debug builds (`flutter test` runs with `kDebugMode == true`) to exercise fixtures while ensuring release builds (`kDebugMode == false`) compile away demo data branches cleanly.

---

## Phase 2 Decisions — Schema v2, Minor-Unit Money & Atomic Transactions

### 5. Integer Minor-Unit `Money` Representation & Precision Rounding
- **Decision:** Store all persisted SQLite monetary amounts as integer minor units (`IntColumn`, e.g., paise for INR, cents for USD) and perform billing subtotal/discount/GST/total calculations via `Money` (`lib/core/utils/money.dart`) using half-up integer rounding. Keep UI/domain entity getters compatible (`double majorUnits`) at the presentation boundary until a later UI cleanup needs minor-unit formatting.
- **Rationale:** Eliminates floating-point drift in storage, financial aggregations, and v1->v2 SQL migration (`CAST(ROUND(amount * 100.0) AS INTEGER)`) without disrupting existing widget contracts.

### 6. India Financial Year & GST Rule 46(b) Invoice Number Format
- **Decision:** Format sequential invoice numbers using `InvoiceNumberFormatter.formatInvoiceNumber` as `<SERIES>-<YY-YY>-<0001>` (e.g. `INV-26-27-0001`, 14 characters) backed atomically by `DocumentSeries` per `(series, financialYear)` using India's Apr–Mar financial year, falling back to compact FY / series clamping so numbers never exceed 16 characters.
- **Rationale:** Complies with India CGST Rules Rule 46(b) (max 16 alphanumeric/hyphen/slash characters, consecutive, never reused within an FY).

### 7. Derived Party & Overdue Invoice Statuses
- **Decision:** Do not store `Parties.initials` or `Parties.status` in SQLite; compute `initials` from `name` (`UserProfile.computeInitials`) and `PartyStatus` (`settled` / `owesYou` / `overdue`) from transactionally-maintained `Parties.balanceMinor` + unpaid past-due invoices. Store only `PENDING`, `PARTIALLY_PAID`, and `PAID` on `Invoices.status`, computing `OVERDUE` from `dueDate` at query time.
- **Rationale:** Prevents stale status flags across date rollovers while keeping fast indexed party balance queries updated inside the same billing/payment SQLite transaction.

### 8. Double-Tap Idempotency on `SaveAndShareBillEvent`
- **Decision:** Apply a custom droppable `EventTransformer` on `SaveAndShareBillEvent` combined with `isSaving || isSavedSuccessfully` guards in both `QuickBillBloc` and `QuickCounterBillPage`, resetting `isSavedSuccessfully` whenever the merchant edits or starts a new bill draft.
- **Rationale:** Blocks duplicate invoice creation on both concurrent taps and rapid sequential re-dispatches without adding external dependencies.
