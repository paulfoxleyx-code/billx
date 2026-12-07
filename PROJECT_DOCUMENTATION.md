# BillX — Project Technical Documentation

> **Application ID:** `com.salesmarker.in`  
> **App Version:** `1.0.0+4`  
> **Framework / SDK:** Flutter `3.47.1` (Dart SDK `^3.13.1`)  
> **Architecture:** Clean Architecture (`data`, `domain`, `presentation`) + BLoC (`flutter_bloc`)  
> **Local Persistence:** Drift SQLite (`schemaVersion => 2`, Application Support) + `SharedPreferences` + `FlutterSecureStorage`  
> **Primary Branch Documented:** `feature/excel-backup-restore` (superseding `feature/audit-fixes-and-barcode`)

---

## Documentation Scope, Branch Map & Relation to `PROJECT_CONTEXT.md`

### Branch Applicability by Section

| Documentation Scope | Branch / Location | Applicability |
|---|---|---|
| Architecture, local DB, tax engine, barcode labels, security, **Excel (`.xlsx`) backups & restore**, storage plugin, triggers, cloud upload contract, feature gates, mobile permissions, CI, known limitations, release checklist (Sections 1–12, 14–16) | `feature/excel-backup-restore` (`billx frontend/`) | **Current working codebase** described here |
| Security, Drift v2 migration, tax & barcode audit baseline | `feature/audit-fixes-and-barcode` (`billx frontend/`) | Merged base prior to Excel backup work |
| Baseline mock-backed UI snapshot prior to persistence, security, and tax/barcode audit fixes | `dev` (`billx frontend/`) | Baseline reference only |
| Remote HTTP onboarding / REST API integration and companion Node.js server (Section 13) | `feature/onboarding-api-integration` + sibling `billx backend/` | Isolated remote integration track; not wired here |

### Relationship to `PROJECT_CONTEXT.md` and `docs/`

- **[PROJECT_CONTEXT.md](PROJECT_CONTEXT.md):** Pre-audit architectural overview documenting the initial baseline. Retained for historical orientation; defer to `PROJECT_DOCUMENTATION.md` for `feature/excel-backup-restore`.
- **`PROJECT_DOCUMENTATION.md` (this file):** Authoritative system documentation synchronized with `feature/excel-backup-restore`.
- **[docs/DECISIONS.md](docs/DECISIONS.md):** Architecture Decision Records (#1–#39) explaining tradeoffs, defaults, schema rules, tax dates, security choices, storage spike, scheduling, and deferred items.
- **[docs/BACKUP_FORMAT.md](docs/BACKUP_FORMAT.md):** Canonical `.xlsx` sheets, columns, data types, versioning policy, and end-user `"After reinstalling"` restore guide.
- **[docs/BACKUP_TESTING.md](docs/BACKUP_TESTING.md):** Physical Android (API 28, 29, 33+) & iOS manual QA verification checklist.
- **[docs/CLOUD_BACKUP_API.md](docs/CLOUD_BACKUP_API.md):** REST contract for future backend cloud backup endpoints (`/api/v1/backups`).

---

## Table of Contents

1. [Executive Overview](#1-executive-overview)
2. [Codebase Structure & Reproducible Inventory Commands](#2-codebase-structure--reproducible-inventory-commands)
3. [Architecture & Dependency Injection](#3-architecture--dependency-injection)
4. [Authentication, Onboarding & Local Security](#4-authentication-onboarding--local-security)
5. [Feature Modules (`lib/features`)](#5-feature-modules-libfeatures)
6. [State Management (BLoCs)](#6-state-management-blocs)
7. [Drift v2 Database, Backup/Restore & Core Services](#7-drift-v2-database-backuprestore--core-services)
8. [Dynamic Catalog, Versioned Tax Engine & Invoice Rendering](#8-dynamic-catalog-versioned-tax-engine--invoice-rendering)
9. [Barcode Generation & Label Output](#9-barcode-generation--label-output)
10. [Compile-Time Feature Gates (`FeatureFlags` & `AuthConfig`)](#10-compile-time-feature-gates-featureflags--authconfig)
11. [Platform Configuration, Firebase & CI Workflow](#11-platform-configuration-firebase--ci-workflow)
12. [Dependencies (`pubspec.yaml`)](#12-dependencies-pubspecyaml)
13. [Companion Backend Service (`feature/onboarding-api-integration` / `billx backend/`)](#13-companion-backend-service-featureonboarding-api-integration--billx-backend)
14. [Developer Commands](#14-developer-commands)
15. [Known Limitations](#15-known-limitations)
16. [Release Checklist](#16-release-checklist)

---

## 1. Executive Overview

*Applies to branch: `feature/audit-fixes-and-barcode`.*

**BillX** (Salesmarker) is an offline-first Point-of-Sale (POS), inventory, party ledger, quotation, barcode label, and tax invoicing application engineered in Flutter for retail stores, wholesalers, and service businesses.

### Core System Behavior
- **Real Local Persistence:** Production initialization (`InjectionContainer.initProduction`) wires `*LocalDataSource` implementations backed by a single `AppDatabase` (Drift SQLite), `SharedPreferences`, and `FlutterSecureStorage`. `*MockDataSource` classes exist for unit/widget tests, with synthetic demo seed flags forced `false` in release builds via `FeatureFlags`.
- **Transactional Integrity & Minor-Unit Math:** Monetary fields are stored and calculated in integer minor units (`Money`) and persisted atomically inside `AppDatabase.createBillTransaction` (invoice header, line items, stock deduction, `StockMovements`, `Payments`, party receivable balance, and atomic financial-year `DocumentSeries`).
- **Dual-Mode Document Output:** Generates vector A4 PDFs and Canvas PNG receipts (`Classic`, `Compact`, `Modern Branded`) from one canonical `InvoiceRenderModel` using bundled offline Unicode fonts (`NotoSans`, `NotoSansArabic`, `Inter`), plus 58 mm / 80 mm Bluetooth ESC/POS thermal receipts and barcode labels.
- **Responsive Multi-Device Layout:** Adapts between mobile bottom navigation and tablet/desktop `NavigationRail` (`ScreenSize` / `ResponsiveLayout` / `TabletConstrainedBody`).

---

## 2. Codebase Structure & Reproducible Inventory Commands

*Applies to branch: `feature/audit-fixes-and-barcode`.*

Rather than tracking static file counts in documentation, generate live counts directly from the repository:

```powershell
# PowerShell (run inside "billx frontend/")
(Get-ChildItem lib -Recurse -Filter *.dart).Count
Get-ChildItem lib/features -Directory | ForEach-Object {
  "{0,-18} {1}" -f $_.Name, (Get-ChildItem $_.FullName -Recurse -Filter *.dart).Count
}
(Get-ChildItem lib/core -Recurse -Filter *.dart).Count
(Get-ChildItem test -Recurse -Filter *_test.dart).Count
dart analyze
flutter test --reporter expanded
```

```bash
# Bash / Linux CI
find lib -name '*.dart' | wc -l
for d in lib/features/*; do echo "$d: $(find "$d" -name '*.dart' | wc -l)"; done
find test -name '*_test.dart' | wc -l
```

### Directory Layout

```text
billx frontend/
├── .github/workflows/ci.yml          # GitHub Actions CI checks (format, analyze, build_runner, tests, debug APK)
├── android/                          # Android Gradle Kotlin DSL (`com.salesmarker.in`, compileSdk 37)
├── assets/
│   ├── data/
│   │   ├── business_catalog_templates.json
│   │   └── tax_rates_catalog.json
│   ├── designs/README.md
│   └── fonts/                        # Bundled static TTFs: Inter (Light..ExtraBold), NotoSans, NotoSansArabic
├── docs/
│   └── DECISIONS.md                  # Architecture Decision Records
├── ios/                              # iOS Runner, Info.plist privacy/file-sharing settings
├── lib/
│   ├── main.dart                     # GoogleFonts offline toggle, DI init, gated Firebase/notifications boot, BillXApp
│   ├── firebase_options.dart         # FlutterFire options for Android and iOS targets
│   ├── core/
│   │   ├── backup/                   # BackupService (self-contained .zip snapshot & verified restore)
│   │   ├── config/                   # AuthConfig & FeatureFlags (--dart-define gates)
│   │   ├── constants/                # AppColors, AppDimensions, AppTextStyles
│   │   ├── database/                 # AppDatabase, app_database_models, app_database_steps, DatabaseStorageMigrator
│   │   ├── di/                       # InjectionContainer
│   │   ├── responsive/               # ResponsiveLayout, ResponsiveScaler, ScreenSize
│   │   ├── security/                 # PinHasher, PinStorageService, BiometricAuthService
│   │   ├── services/                 # ThermalPrinterService, AppPermissionService, ImagePickerService, PdfFontLoader, ZipArchive, Notifications
│   │   ├── tax/                      # TaxRulesCatalog & TaxCalculator
│   │   ├── theme/                    # AppTheme
│   │   ├── utils/                    # Money, CurrencyFormatter, InvoiceNumberFormatter, UuidGenerator
│   │   └── widgets/                  # CommonAppBar, ResponsiveBottomBar, TabletConstrainedBody, UnsavedChangesDialog
│   └── features/
│       ├── account/                  # Auth, OTP, onboarding wizard, profile, security, quotes, backup, printer & barcode settings
│       ├── add_products/             # Empty placeholder directory (unused by runtime code)
│       ├── ai_assistant/             # AI Vision UI & repository (gated by FeatureFlags.enableAiAssistant)
│       ├── billing/                  # Invoice list, search, filters, runtime OVERDUE computation
│       ├── dashboard/                # MainNavigationShell, analytics, reports, dues, sync placeholder card (gated)
│       ├── invoice_preview/          # Unified InvoiceRenderModel, PDF/Canvas PNG renderer, WhatsApp/email/share, payments
│       ├── parties/                  # Customers/suppliers ledger & tax IDs
│       ├── products/                 # Product/service catalog, HSN/SAC, barcodes, batch barcode labels
│       ├── quick_bill/               # POS cart, category grids, tax/discount calculation, transactional billing
│       └── search/                   # SearchPage
├── test/                             # Unit, BLoC, Drift DB/migration, service, golden, and widget test suites
├── firebase.json                     # FlutterFire config targeting android & ios only
├── analysis_options.yaml
├── PROJECT_CONTEXT.md
├── PROJECT_DOCUMENTATION.md
└── pubspec.yaml
```

---

## 3. Architecture & Dependency Injection

*Applies to branch: `feature/audit-fixes-and-barcode`.*

Each feature uses 3 Clean Architecture layers (`data`, `domain`, `presentation`). Cross-layer rules:
- `domain/` contains entities (`Equatable`), repository interfaces, pure domain services (such as `BarcodeValidator`), and use cases with no direct Flutter UI or Drift dependencies.
- `data/` implements repositories via `*LocalDataSource` (Drift SQLite, `SharedPreferences`, filesystem/PDF) and maps database/JSON records to models.
- `presentation/` binds UI widgets to `flutter_bloc` states and events.

### Production Wiring (`InjectionContainer.initProduction` in `lib/core/di/injection_container.dart`)

| Module | Production Implementation | Backing Store |
|---|---|---|
| Database | `AppDatabase` (single instance) | Drift SQLite (`billx_database.sqlite` in Application Support) |
| Preferences | `PreferencesLocalDataSourceImpl` | `SharedPreferences` |
| Account | `AccountLocalDataSource` | `SharedPreferences` + `PreferencesLocalDataSource` |
| Products | `ProductsLocalDataSource` | `AppDatabase` (`Products`, `StockMovements`, `DocumentSeries`) |
| Parties | `PartiesLocalDataSource` | `AppDatabase` (`Parties`, `Invoices`) |
| Quick Bill | `QuickBillLocalDataSource` | `AppDatabase` (`createBillTransaction`) + `SharedPreferences` draft/last-sale cache |
| Billing | `BillingLocalDataSource` | `AppDatabase` (`Invoices`) |
| Invoice Preview | `InvoicePreviewLocalDataSource` | `AppDatabase` (`Invoices`, `InvoiceItems`, `Parties`) + `InvoicePdfService` |
| Dashboard | `DashboardLocalDataSource` | `AppDatabase` (live aggregates) |
| Security & Backup | `PinStorageService`, `BiometricAuthService`, `BackupService` | `FlutterSecureStorage`, `local_auth`, `AppDatabase` |

`InjectionContainer.init()` initializes mock/test wiring (`*MockDataSource`) for isolated widget and BLoC tests without touching real disk storage. Route-scoped `BarcodeLabelsBloc` is instantiated on demand via `InjectionContainer.createBarcodeLabelsBloc` rather than held globally in `MultiBlocProvider`.

---

## 4. Authentication, Onboarding & Local Security

*Applies to branch: `feature/audit-fixes-and-barcode`.*

### Authentication & Resumption State Machine

Controlled by `AppStartupGate` (`lib/features/account/presentation/widgets/app_startup_gate.dart`) and `OnboardingStep` (`businessType`, `printingMode`, `businessSetup`, `locationTax`, `setupComplete`, `completed`):

```mermaid
flowchart TD
    A["App Launch -> AppStartupGate"] --> B{"CheckAuthStatusEvent"}
    B -->|"Unauthenticated / Logged Out"| C["WelcomePage"]
    C --> D["SignInPage (Country + Phone)"]
    D --> E{"AuthConfig mode"}
    E -->|"Demo OTP / Backend OTP"| F["VerifyOtpPage -> setAuthenticated(true), step=businessType"]
    E -->|"Offline release without backend"| G["Direct local session setup -> step=businessType"]
    B -->|"Authenticated"| H{"preferences.isOnboardingCompleted?"}
    H -->|"true"| I["MainNavigationShell"]
    H -->|"false"| J{"Resume saved OnboardingStep"}
    J -->|"businessType"| K["SelectBusinessTypePage"]
    J -->|"printingMode"| L["SelectPrintingModePage"]
    J -->|"businessSetup"| M["BusinessSetupPage"]
    J -->|"locationTax"| N["BusinessTaxLocationPage"]
    J -->|"setupComplete"| O["SetupCompletePage"]
    O -->|"Tap Open Home: step=completed, isOnboardingCompleted=true"| I
```

### Account Switch Protection
When a user signs in with a phone number different from the persisted `lastAuthenticatedPhone` (`PreferencesLocalDataSource`), the auth flow clears local SQLite business records (`InjectionContainer.clearBusinessDataForAccountSwitch`), clears `FlutterSecureStorage` PIN credentials (`PinStorageService`), and resets onboarding state before starting onboarding for the new merchant.

### App PIN Lock & Biometrics
- **`PinStorageService` (`lib/core/security/pin_storage_service.dart`) & `PinHasher` (`lib/core/security/pin_hasher.dart`):** Stores a salted PBKDF2-HMAC-SHA256 hash (`Random.secure()` 16-byte salt, 50,000 iterations, constant-time digest comparison) inside `flutter_secure_storage` (Android Keystore / iOS Keychain). Never stores plaintext PINs in `SharedPreferences`.
- **Brute-Force Lockout:** 5 failed attempts trigger an exponential cooldown (`30s` -> `60s` -> `120s` -> `240s` -> capped at `300s`), persisted across app restarts.
- **Biometrics & UI (`BiometricAuthService`, `PinLockPage`, `ChangePinPage`, `SecurityPage`):** Supports optional OS biometric authentication (`local_auth`) when enabled in `SecurityPage`. Resetting a forgotten PIN explains local PIN reset mechanics (sign out / re-verify to clear local lock) rather than claiming SMS PIN delivery.

---

## 5. Feature Modules (`lib/features`)

*Applies to branch: `feature/audit-fixes-and-barcode`.*

- **`account`:** Onboarding pages (`WelcomePage`, `SignInPage`, `VerifyOtpPage`, `SelectBusinessTypePage`, `SelectPrintingModePage`, `BusinessSetupPage`, `BusinessTaxLocationPage`, `SetupCompletePage`), merchant profile/logo/payment settings (`AccountPage`, `EditProfilePage`, `MyDetailsPage`, `MyContactDetailsPage`, `MyLogoPage`, `ChooseImagePage`, `LogoPreviewPage`, `RemoveLogoPage`, `LogoRemovedPage`, `PaymentDetailsPage`, `BankAccountPage`, `UpiDetailsPage`), invoice/printer/barcode configuration (`InvoiceSettingsPage`, `InvoiceLayoutPage`, `SelectInvoiceLayoutPage`, `CustomizeDesignPage`, `ThermalPrinterSettingsPage`, `BarcodeSettingsPage`), security (`SecurityPage`, `ChangePinPage`, `PinLockPage`), quotes (`CreateQuotePage`, `QuoteGenerationPage`, `QuotePreviewPage`), backups (`BackupAndExportPage`, `ExportDataPage`, `ExportPreparedPage`), language/notifications/support, and logout.
- **`dashboard`:** `MainNavigationShell` (bottom bar on `< 600px`, `NavigationRail` on larger screens), `DashboardPage`, `SalesReportPage`, `PendingDuesPage`, `ReceivedPaymentsPage`, live Drift metrics/sparkline, and gated `SyncStatusCard` / `AiAssistantBannerCard`.
- **`quick_bill`:** `AddProductsPage`, `CategoryProductsPage`, `QuickCounterBillPage`, `BillDiscountPage`, `DiscountedBillPage`, `PaymentCollectedPage`, `ChangesNotSavedPage`, `OfflinePage`, `BillCalculationSummary`, `QuickBillPreviewDialog`.
- **`billing`:** `BillingPage`, `BillFiltersPage`, `FilteredBillingPage`, `EmptyBillingPage`. Stored statuses are `PENDING`, `PARTIALLY_PAID`, and `PAID`; `OVERDUE` is derived dynamically at query time from `dueDate` when unpaid/partially paid.
- **`invoice_preview`:** `InvoicePreviewPage`, `InvoiceDetailsPage`, `DiscountedInvoicePreviewPage`, `PendingInvoicePreviewPage`, `OverdueInvoiceDetailsPage`, `PartiallyPaidInvoiceDetailsPage`, `RecordPaymentPage`, `RemainingPaymentPage`, `OverduePaymentPage`, `PaymentReceivedPage`, `InvoicePaidPage`, `SettledPaymentReceivedPage`, `SendReminderPage`, `OverdueReminderPage`, `ShareDocumentPage`, `DownloadDocumentPage`, and `InvoicePdfService` + `InvoiceRenderModel`.
- **`products`:** `ProductsPage`, `EmptyProductsPage`, `AddProductPage`, `EditProductPage`, `ProductDetailsPage`, `BarcodeLabelsPage`, `ItemDetailsPage`, `AdjustStockPage`, `StockUpdatedPage`, `DeleteProductPage`. Manages goods (`mrp`, `stockQuantity`, `lowStockThreshold`, `itemCode`, `hsnSac`, `barcode`, `barcodeType`) and services (`isService`, `durationMinutes`, `specialist`).
- **`parties`:** `PartiesPage`, `EmptyPartiesPage`, `AddPartyPage`, `EditPartyPage`, `PartyDetailsPage`, `SelectPartyPage`, `DeletePartyPage`. Tracks `taxId`, `taxIdType`, `countryCode`, `stateCode`, and transactionally maintained `balanceMinor`; computes `initials` and `status` at query time.
- **`ai_assistant`:** `AiVisionPromptPage` + prompt/image widgets (`AiVisionRepositoryImpl` throws `UnsupportedError` and UI hides/disables entry points unless `FeatureFlags.enableAiAssistant` is enabled in non-release builds).
- **`search`:** `SearchPage`.
- **`add_products`:** Empty directory retained in tree (no Dart files).

---

## 6. State Management (BLoCs)

*Applies to branch: `feature/audit-fixes-and-barcode`.*

Run `Get-ChildItem lib -Recurse -Filter *_bloc.dart` to list every active BLoC:

| BLoC | Scope | Primary Events |
|---|---|---|
| `AccountBloc` | Global (`MultiBlocProvider`) | `LoadAccountEvent`, `UpdateProfileEvent`, `SavePreferencesEvent`, `LogoutEvent`, `CheckAuthStatusEvent`, `SetAuthStatusEvent` |
| `SignInBloc` | Route-level | `SignInPhoneNumberChanged`, `SignInCountryChanged`, `SignInSubmitted`, `SignInClearError` |
| `VerifyOtpBloc` | Route-level | `VerifyOtpCodeChanged`, `VerifyOtpSubmitted`, `VerifyOtpClearError`, `VerifyOtpResendRequested` |
| `DashboardBloc` | Global (`MultiBlocProvider`) | `LoadDashboardDataEvent`, `ChangeMonthFilterEvent`, `TriggerSyncEvent`, `AddRecentBillEvent` |
| `BillingBloc` | Global (`MultiBlocProvider`) | `LoadBillingDataEvent`, `SearchInvoicesEvent`, `FilterByStatusEvent`, `ChangeSortOptionEvent` |
| `QuickBillBloc` | Global (`MultiBlocProvider`) | `LoadQuickBillEvent`, `SelectPaymentMethodEvent`, `SelectCustomerEvent`, `UpdateBillDiscountEvent`, `ChangeProductQuantityEvent`, `SaveAndShareBillEvent`, `RepeatLastSaleEvent`, `SetBillDraftEvent`, `ResetQuickBillEvent` |
| `InvoicePreviewBloc` | Global (`MultiBlocProvider`) | `LoadInvoicePreviewEvent`, `DownloadInvoicePdfEvent`, `ShareInvoicePreviewEvent` |
| `ProductsBloc` | Global (`MultiBlocProvider`) | `LoadProductsEvent`, `SearchProductsEvent`, `FilterCategoryEvent`, `FilterSubCategoryEvent`, `DeleteProductEvent`, `AddProductEvent`, `UpdateProductEvent`, `GenerateProductBarcodeEvent` |
| `BarcodeLabelsBloc` | Route-scoped (`BarcodeLabelsPage`) | `LoadBarcodeLabelsEvent`, `SearchBarcodeLabelsEvent`, `FilterBarcodeLabelsCategoryEvent`, `ToggleBarcodeLabelSelectionEvent`, `SelectAllBarcodeLabelsEvent`, `UpdateBarcodeLabelCopiesEvent`, `GenerateMissingBarcodesEvent`, `PrintBarcodeLabelsEvent`, `ShareBarcodeLabelsPdfEvent` |
| `PartiesBloc` | Global (`MultiBlocProvider`) | `LoadPartiesEvent`, `SearchPartiesEvent`, `FilterPartiesByStatusEvent`, `AddPartyEvent`, `UpdatePartyEvent`, `DeletePartyEvent` |
| `AiVisionBloc` | Global (`MultiBlocProvider`) | `SelectPhotoEvent`, `PickOrSnapPhotoEvent`, `RemovePhotoEvent`, `UpdatePromptEvent`, `ApplyPresetPromptEvent`, `ProcessAiVisionEvent`, `ResetSessionEvent` |

`QuickBillBloc` includes an idempotency guard preventing duplicate invoice creation from double-tapping `SaveAndShareBillEvent`.

---

## 7. Drift v2 Database, Backup/Restore & Core Services

*Applies to branch: `feature/audit-fixes-and-barcode`.*

### Drift SQLite Schema (`lib/core/database/app_database.dart`, `schemaVersion => 2`)

- **Storage Location:** `billx_database.sqlite` inside `getApplicationSupportDirectory()` via `DatabaseStorageMigrator.prepareDefaultDirectory` (performs a one-time staged move from legacy `Documents` directory if present).
- **Migrations:** Structured `MigrationStrategy` `v1 -> v2` via `drift_dev schema steps` (`app_database_steps.dart`) with migration tests starting from real `v1` SQLite databases (`test/schema_v1_to_v2_migration_test.dart`).
- **Sync & Money Conventions:** Every table includes unique `uuid`, `createdAt`, `updatedAt`, and soft-delete `deletedAt`. All money columns use integer minor units (`*Minor`) paired with `Money`. Foreign keys use `ON DELETE RESTRICT`.

#### Schema v2 Tables (`@DriftDatabase`)

| Table (`@DataClassName`) | Purpose & Key Columns / Constraints |
|---|---|
| `Products` (`ProductEntry`) | `id` (PK), `name`, `priceMinor`, `mrpMinor`, `unit`, `stockQuantity`, `category`, `subCategory`, `gstRate`, `itemCode`, `hsnSac`, `isService`, `durationMinutes`, `specialist`, `lowStockThreshold`, `archivedAt`, `barcode`, `barcodeType`; partial unique index `idx_products_barcode_active` on `barcode WHERE barcode IS NOT NULL AND deleted_at IS NULL AND archived_at IS NULL` |
| `Parties` (`PartyEntry`) | `id` (PK), `name`, `businessName`, `phoneNumber`, `balanceMinor`, `businessAddress`, `taxId`, `taxIdType`, `countryCode`, `stateCode`, `email`, `pinCode`, `paymentTerms` |
| `Invoices` (`InvoiceEntry`) | `id` (PK), `series`, `financialYear`, `invoiceNumber`, `partyId` (FK `Parties`), `clientName`, `invoiceDate`, `dueDate`, `subtotalMinor`, `discountTotalMinor`, `taxTotalMinor`, `totalMinor`, `amountPaidMinor`, `currency`, `paymentMethod`, `status` (`PENDING`, `PARTIALLY_PAID`, `PAID`), immutable business/customer snapshots; unique `(series, invoiceNumber)` and indexes on `invoiceDate`, `partyId`, `status` |
| `InvoiceItems` (`InvoiceItemEntry`) | `invoiceId` (FK `Invoices`), `productId` (FK `Products`), `descriptionSnapshot`, `unitSnapshot`, `hsnSacSnapshot`, `quantity`, `isService`, `unitPriceMinor`, `discountMinor`, `gstRate`, `taxAmountMinor`, `lineTotalMinor` |
| `Payments` (`PaymentEntry`) | `invoiceId` (FK `Invoices`), `partyId` (FK `Parties`), `amountMinor`, `currency`, `method`, `paidAt`, `reference`, `notes` |
| `StockMovements` (`StockMovementEntry`) | `productId` (FK `Products`), `invoiceId` (FK `Invoices`), `delta`, `reason`, `balanceAfter` |
| `Quotes` (`QuoteEntry`) | `series`, `financialYear`, `quoteNumber`, `partyId` (FK `Parties`), `clientName`, `quoteDate`, `validUntil`, `subtotalMinor`, `discountTotalMinor`, `taxTotalMinor`, `totalMinor`, `currency`, `status`, `convertedInvoiceId`; unique `(series, quoteNumber)` |
| `QuoteItems` (`QuoteItemEntry`) | `quoteId` (FK `Quotes`), `productId` (FK `Products`), `descriptionSnapshot`, `unitSnapshot`, `quantity`, `unitPriceMinor`, `gstRate`, `lineTotalMinor` |
| `DocumentSeries` (`DocumentSeriesEntry`) | `(series, financialYear)` unique counter table. Invoices increment atomically per `(series, FY)` using India Apr–Mar FY (`InvoiceNumberFormatter`, <= 16 chars max). Barcodes reuse `series: 'barcode', financialYear: ''` without FY reset. |

### Backup & Restore (`lib/core/backup/` & `packages/billx_storage/`)
- **Excel Full-Snapshot Pipeline (Primary — Uninstall/Reinstall Survival):**
  - **Format & Codecs (`lib/core/backup/excel/`):** Pure-Dart OOXML `.xlsx` writer/reader (`OoxmlWorkbookWriter` / `OoxmlWorkbookReader` using `archive` + `xml`) verified against `AppDatabase.allTables`. Produces `Info`, `Business`, chunked base64 `_Assets` logo (`<= 512 px`, 30,000-char chunks), and all 9 SQLite table sheets referenced strictly by `uuid` / `*Uuid` (soft-deletes included). See [docs/BACKUP_FORMAT.md](docs/BACKUP_FORMAT.md).
  - **Consistent Export & Safe Replace Restore:** `ExcelBackupExporter` snapshots all tables inside one read transaction (1,000-row paging), builds `.xlsx` in `Isolate.run`, and verifies sheet row counts in memory before write. `ExcelBackupImporter` validates format/schema bounds, headers, types, UUID uniqueness, and foreign keys in `Isolate.run`, tolerates spreadsheet edits/re-saves cleanly, saves an automatic pre-restore safety snapshot when local data exists, restores atomically in one transaction with regenerated local IDs and advancing `DocumentSeries` counters, and sets onboarding completed when a complete profile exists. Excludes PINs, auth tokens/flags, Bluetooth printer MACs, and local backup status/schedule settings.
  - **Storage & Retention (`BackupStorage` + `packages/billx_storage`):** Manual `"Save to..."` uses `file_picker` (`BackupManualSaver`). Auto-saves write via the Kotlin `FlutterPlugin` `packages/billx_storage` (`MediaStore.Files` -> `Documents/BillX/` without runtime permission on Android 10+; public `Documents/BillX/` with `WRITE_EXTERNAL_STORAGE` `maxSdkVersion="28"` on Android 7–9; `<AppDocuments>/BillX Backups` on iOS), replacing same-day files and pruning owned auto-saves to 14 newest files while persisting `BackupStatus`.
  - **Triggers & Scheduling (`BackupScheduler`, `BackupExecutionMutex`):** Pre-logout blocking export on `ConfirmLogoutPage` (`"Backup failed. Log out anyway?"` fallback; logout never deletes business data); app-start & `AppLifecycleState.resumed` non-blocking catch-up; daily Android scheduling policy (`AutoBackupSettingsStore`, default ON at `5:00 PM`) with `@pragma('vm:entry-point')` headless worker isolate (failure notifications only on `billx_backup_channel`) behind `BackupTaskScheduler` (`WorkmanagerStubTaskScheduler` while `workmanager` `pub.dev` resolution is TLS-blocked per Decision #37). Cross-isolate atomic lock (`BackupExecutionMutex`) serializes interactive runs and drops duplicate background triggers.
  - **Unified Backup UI & Cloud Upload Pipeline:** Reusable `BackupActions` widget (`compact` in Dashboard `SyncStatusCard` opening `SyncPage`; `full` in `SyncPage` and `BackupAndExportPage`; `"Restore from backup"` text button alone on `WelcomePage`). `UploadBackupToCloudUseCase` + `CloudBackupRepository` (`NotConfiguredCloudBackupRepository` default, debug `FakeCloudBackupRepository`) expose `"Upload to cloud"` only when `FeatureFlags.enableCloudUpload && AccountPlanProvider.current == AccountPlan.pro`.
- **Legacy Local `.zip` Snapshots (`BackupService`):** Pure-Dart PKZIP/deflate bundle retained alongside Excel backup inside `BackupAndExportPage`.

### Core Platform Services (`lib/core/services/`)
- **`ThermalPrinterService`:** Bluetooth thermal printing via `print_bluetooth_thermal` (`58mm` / `80mm` ESC/POS via `esc_pos_utils_plus`), background watchdog reconnect, and receipt + barcode label printing. Guarded for Android and iOS only; exposes `isIosBleOnly` and BLE-only guidance because `print_bluetooth_thermal` on iOS uses CoreBluetooth (`CBCentralManager`), supporting BLE peripherals only and not generic Bluetooth Classic (`SPP`/`RFCOMM`) printers.
- **`AppPermissionService` & `ImagePickerService`:** Requests `Permission.camera` for live camera capture. Gallery picking relies directly on the OS Photo Picker (`image_picker`) without requesting `Permission.photos`, `READ_MEDIA_IMAGES`, or `Permission.storage`.
- **`AppNotificationManager` (`LocalNotificationService` & `FirebaseNotificationService`):** Guards notification initialization, topic subscriptions, and local notification dispatch strictly to Android and iOS. No background/scheduled alarms (`zonedSchedule` / `periodicallyShow`) are registered.
- **`PdfFontLoader`:** Loads bundled `NotoSans` and `NotoSansArabic` TTF fonts with `fontFallback` for `package:pdf` and registers them for offscreen Canvas rendering.

---

## 8. Dynamic Catalog, Versioned Tax Engine & Invoice Rendering

*Applies to branch: `feature/audit-fixes-and-barcode`.*

### Business Catalog Templates (`assets/data/business_catalog_templates.json`)
`CatalogJsonLoader` dynamically drives `AddProductPage` and `EditProductPage` form fields (`nameLabel`, `hasMrp`, `hasStock`, `hasItemCode`, `hasDuration`, `hasSpecialist`, units, subcategories, and icon defaults) across both `Vendor / Retail / Wholesale` and `Services` business models.

### Versioned Tax Catalog & Calculator (`lib/core/tax/`)
- **`TaxRulesCatalog` + `assets/data/tax_rates_catalog.json`:**
  - **India (`IN`, currency `INR`):** Enforces India's GST 2.0 reform effective **22 September 2025** (`indiaGstReformDate`), offering `[0%, 5%, 18%, 40%]` slabs for new invoices/products. Legacy pre-reform GST 1.0 slabs (`[0%, 5%, 12%, 18%, 28%]`) remain available only for invoice dates prior to `2025-09-22` or when editing an existing item/invoice carrying a retired `12%` or `28%` rate.
  - **UAE (`AE`, `AED`), Saudi Arabia (`SA`, `SAR`), UK (`GB`, `GBP`), Australia (`AU`, `AUD`):** Fixed/slab VAT or GST rates driven by `tax_rates_catalog.json`. Saudi copy uses generic `"VAT invoice (15%)"` labels.
  - **US (`US`, `USD`) & Canada (`CA`, `CAD`):** Configured with `allowsCustomBusinessRate: true`, persisting per-business custom sales/HST/GST+PST tax percentages on `OnboardingPreferences.customTaxRate` via `BusinessTaxLocationPage` and `InvoiceSettingsPage`.
- **`TaxCalculator`:**
  - **Rounding Rule:** Computes all taxable values, proportional bill-level discounts (last line absorbs rounding remainder), inclusive tax extraction, and exclusive tax additions in integer minor units using symmetric **Half-Up** rounding (`roundHalfUp(numerator, denominator) = (numerator + denominator ~/ 2) ~/ denominator`).
  - **Intra-State vs. Inter-State India Supply:** Resolves seller state (`OnboardingPreferences.state` / GSTIN 2-digit state code) vs. buyer place of supply (`Party.stateCode` / GSTIN 2-digit prefix / address; defaults walk-in counter sales to intra-state). Intra-state splits tax into `CGST` (`tax ~/ 2`) and `SGST` (`tax - cgst`) so `CGST + SGST == taxTotal` holds to the exact minor unit; inter-state assigns 100% to `IGST`.
  - **Tax Modes & HSN/SAC:** Supports `TaxPricingMode.exclusive` and `TaxPricingMode.inclusive` (persisted on `OnboardingPreferences.taxPricingMode`), zero tax when unregistered/exempt, and optional `HSN / SAC` per item copied into `InvoiceItems.hsnSacSnapshot`.

### Bundled Fonts & Unified Invoice Renderer
- **Offline Fonts:** `lib/main.dart` sets `GoogleFonts.config.allowRuntimeFetching = false;` and `pubspec.yaml` bundles static `Inter` (`Light`, `Regular`, `Medium`, `SemiBold`, `Bold`, `ExtraBold`), `NotoSans` (`Regular`, `Bold`), and `NotoSansArabic` (`Regular`, `Bold`) TTFs under `assets/fonts/`. `AppTextStyles` resolves bundled `Inter` synchronously with `['NotoSans', 'NotoSansArabic']` fallbacks.
- **Unified `InvoiceRenderModel` (`lib/features/invoice_preview/domain/entities/invoice_render_model.dart`):** Converts `InvoiceDetail` once into formatted currency symbols (`Money.symbolFor` for `₹`, `AED `, `SAR `, `$`, `£`), itemized lines with `HSN/SAC`, `CGST+SGST` vs. `IGST` vs. `VAT`/`Sales Tax` rows, discount rows, and pricing-mode notes. Both the PDF generator and the Canvas PNG image generator in `InvoicePdfService` (as well as WhatsApp/email text bodies) consume this single model.

---

## 9. Barcode Generation & Label Output

*Applies to branch: `feature/audit-fixes-and-barcode`.*

Opt-in barcode support applies strictly to non-service products whose category template has `has_item_code: true` (`BarcodeVisibilityHelper.shouldShowBarcodeUi`). Invoices retain their existing payment QR preference.

- **Settings (`BarcodeSettings`, `BarcodeSettingsPage`):** Under **Account -> Settings -> Barcode & Labels** (product/hybrid businesses only, omitted from onboarding, default `enabled: false`). Persists `defaultType` (`code128`, `ean13`, `qr`), `autoGenerateOnNewProduct`, `code128Prefix` (1–4 chars `A-Z0-9`, default `'BX'`), `labelSize` (`50x30`, `40x30`, `38x25`, `A4 3x8 sheet`, `custom`), `showName`, `showPrice`, `showCodeText`, `showBusinessName`, and `defaultCopies` (`1..99`) inside `OnboardingPreferences` (`PreferencesLocalDataSourceImpl`).
- **Validation & Counter Generation (`BarcodeValidator`, `GenerateBarcodeUseCase`, `GenerateMissingBarcodesUseCase`):**
  - `detectType`: 13 digits -> `EAN-13`, 12 digits -> `UPC-A`, 8 digits -> `EAN-8`, otherwise `Code 128`. Manufacturer barcodes are validated and preserved with their detected type.
  - Sequential generation increments `DocumentSeries(series: 'barcode', financialYear: '')` inside a SQLite transaction without FY reset, generating `prefix + 6 digits` (`<= 12` chars) for Code 128 or in-house GS1 `20-29` prefix `"2" + 11 digits + check digit` for EAN-13, skipping codes active in `Products` and rejecting manual duplicates with `"Already used by <product name>"`. Soft-deleted or archived products never block reuse.
- **UI & Output (`BarcodeLabelsPage`, `BarcodeLabelsBloc`, `BarcodeLabelPdfService`, `ThermalPrinterService.printBarcodeLabels`):**
  - `AddProductPage` / `EditProductPage` include inline validation and optional auto-generation; `ProductDetailsPage` previews the code (`barcode_widget`) with PDF/print actions.
  - `BarcodeLabelsPage` offers multi-select, category filters, copy steppers, confirmation-guarded batch missing-code generation, PDF export (`pw.BarcodeWidget` stickers + A4 `3x8` grids via bundled Unicode fonts + `share_plus`), and thermal ESC/POS printing (`GS k` with `{B` Code-Set B prefix + automatic `GS v 0` monochrome bitmap fallback).

---

## 10. Compile-Time Feature Gates (`FeatureFlags` & `AuthConfig`)

*Applies to branch: `feature/audit-fixes-and-barcode`.*

- **`FeatureFlags` (`lib/core/config/feature_flags.dart`):** Reads `--dart-define` switches `ENABLE_SYNC`, `ENABLE_AI_ASSISTANT`, `ENABLE_USB_PRINTING`, `ENABLE_DEMO_DATA`, and `ENABLE_CLOUD_UPLOAD`. All default to `false` and evaluate strictly to `false` whenever `!kDebugMode` (`isReleaseBuild == true`).
  - `ENABLE_SYNC`: `DashboardPage` always renders real local Excel `SyncStatusCard` (compact `BackupActions` opening `SyncPage`) with zero fake sync copy; legacy `DashboardBloc._onTriggerSync` remains gated on `enableSync`.
  - `!enableCloudUpload` / Free `AccountPlan` (`AccountPlanProvider`): hides `"Upload to cloud"` across `BackupActions` (shown only when `enableCloudUpload == true && AccountPlan == AccountPlan.pro`; server enforces `403` in production).
  - `!enableAiAssistant`: hides AI assistant entry points and causes `AiVisionRepositoryImpl` to throw `UnsupportedError`.
  - `!enableUsbPrinting`: hides USB/network POS options and coerces stored `'usb'` printer preferences safely to `'bluetooth'`.
  - `!enableDemoData`: disables demo fallback rows in `*MockDataSource` classes and `CategoryProductsPage`.
- **`AuthConfig` (`lib/core/config/auth_config.dart`):** Reads `DEMO_AUTH` (default `true` for debug/dev builds) and `HAS_BACKEND_AUTH` (default `false`). `isDemoAuthEnabled` is automatically `false` in release builds or whenever `HAS_BACKEND_AUTH=true`. In offline release builds without `HAS_BACKEND_AUTH=true`, sign-in never simulates fake SMS OTP acceptance.

---

## 11. Platform Configuration, Firebase & CI Workflow

*Applies to branch: `feature/audit-fixes-and-barcode`.*

### Android (`android/app/build.gradle.kts` & `AndroidManifest.xml`)
- `applicationId` / `namespace`: `com.salesmarker.in`, Java `17` with core library desugaring (`desugar_jdk_libs:2.1.4`), `compileSdk = 37`, `targetSdk = flutter.targetSdkVersion` (`36`).
- Security & Backup: `android:allowBackup="false"`, `android:fullBackupContent="@xml/backup_rules"`, `android:dataExtractionRules="@xml/data_extraction_rules"`.
- Manifest Permissions: `CAMERA`, `BLUETOOTH` (`maxSdkVersion="30"`), `BLUETOOTH_ADMIN` (`maxSdkVersion="30"`), `BLUETOOTH_SCAN` (`usesPermissionFlags="neverForLocation"`), `BLUETOOTH_CONNECT`, `ACCESS_FINE_LOCATION` (`maxSdkVersion="30"`), `POST_NOTIFICATIONS`, `VIBRATE`, and legacy `WRITE_EXTERNAL_STORAGE` (`android:maxSdkVersion="28"` for Android 7–9 auto-backup compatibility). `READ_MEDIA_IMAGES` and `RECEIVE_BOOT_COMPLETED` permissions are absent (`All files access` / `MANAGE_EXTERNAL_STORAGE` is never used).

### iOS (`ios/Runner/Info.plist`)
- Display name: `Billx`.
- File Sharing Scoped to Backups: `UIFileSharingEnabled = true`, `LSSupportsOpeningDocumentsInPlace = true` specifically to surface `<AppDocuments>/BillX Backups` in the Files app while `billx_database.sqlite` and internal snapshots stay isolated in `Application Support`. Background task modes (`UIBackgroundModes`) remain disabled.
- Permissions & Schemes: Bluetooth (`NSBluetoothAlwaysUsageDescription`, `NSBluetoothPeripheralUsageDescription`), Camera/Photo Library usage strings (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`), and `LSApplicationQueriesSchemes` (`whatsapp`, `mailto`).

### Firebase (`firebase.json` & `lib/firebase_options.dart`)
- Project `billx-82daa` configured strictly for `android` and `ios` (`web`, `windows`, and `macos` targets excluded; `DefaultFirebaseOptions.currentPlatform` throws `UnsupportedError` on other platforms; `main.dart` guards initialization to Android/iOS).

### Continuous Integration (`.github/workflows/ci.yml`)
Triggered on `push` (`main`, `dev`, `feature/**`) and `pull_request` (`main`, `dev`) with `contents: read` on `ubuntu-latest` (Java 17 + Flutter `3.47.1`):
1. `flutter pub get`
2. `dart format --output=none --set-exit-if-changed lib test`
3. `dart analyze`
4. `dart run build_runner build` + `git diff --exit-code`
5. `flutter test`
6. `flutter build apk --debug`

---

## 12. Dependencies (`pubspec.yaml`)

*Applies to branch: `feature/audit-fixes-and-barcode`.*

- **State & Value Types:** `flutter_bloc: ^9.1.1`, `equatable: ^3.0.0`
- **Database & Storage:** `drift: ^2.35.0`, `drift_flutter: ^0.3.1` (`sqlite3` resolves transitively via `drift_flutter`), `shared_preferences: ^2.5.5`, `flutter_secure_storage: ^11.2.0`, `path_provider: ^2.1.6`
- **Security & Auth:** `local_auth: ^3.0.2`
- **Codegen & Linting (dev):** `drift_dev: ^2.35.0`, `build_runner: ^2.16.1`, `flutter_lints: ^6.0.0`
- **Printing, Barcodes, PDF & Sharing:** `print_bluetooth_thermal: ^1.2.1`, `esc_pos_utils_plus: ^2.0.4`, `pdf: ^3.13.1`, `barcode_widget: ^2.0.4`, `share_plus: ^13.3.0`, `whatsapp_share_plus: ^2.0.0`, `flutter_email_sender: ^10.0.1`, `url_launcher: ^6.3.2`
- **Firebase & Notifications:** `firebase_core: ^4.15.0`, `firebase_messaging: ^16.7.0`, `flutter_local_notifications: ^22.3.1`
- **UI, Media & Utilities:** `google_fonts: ^8.2.1`, `intl: ^0.20.3`, `intl_phone_field: ^3.2.0`, `image_picker: ^1.1.2`, `flutter_colorpicker: ^1.1.0`, `permission_handler: ^13.0.2`, `package_info_plus: ^10.2.2`, `cupertino_icons: ^1.0.8`
- **Excel Backup, Storage & Workbooks:** `archive: ^4.3.0`, `xml: ^7.0.1`, `image: ^4.10.1`, `file_picker: ^12.2.0`, local path plugin `billx_storage` (`packages/billx_storage`) (`dio` intentionally omitted)

---

## 13. Companion Backend Service (`feature/onboarding-api-integration` / `billx backend/`)

*Applies exclusively to sibling branch `feature/onboarding-api-integration` and `billx backend/` (outside `feature/audit-fixes-and-barcode`).*

- **Stack:** Node.js + Express `4.21.0`, `jsonwebtoken`, `bcryptjs`, `cors`, `helmet`, `express-rate-limit`, `dotenv`
- **Structure:** `*.routes.js` -> Controllers -> Services -> Repositories -> In-Memory Store (`src/data/db.js`), JWT middleware (`src/middlewares/auth.middleware.js`)
- **API Endpoints (`src/app.js`):**
  - Public: `GET /api/health`, `POST /api/v1/auth/send-otp`, `POST /api/v1/auth/verify-otp`, `POST /api/v1/auth/login`
  - Authenticated (JWT): `GET /api/v1/auth/me`, `PUT`/`PATCH /api/v1/account/{business-type,printing-billing,business-setup,location-tax}`, `POST`/`GET /api/v1/products`, `DELETE /api/v1/products/:id`, `POST`/`GET /api/v1/parties`, `DELETE /api/v1/parties/:id`, `POST`/`GET /api/v1/billing/invoices`
- **API Collection:** `billx backend/BillX_Postman_Collection.json`

---

## 14. Developer Commands

```powershell
# Inside "billx frontend/" on feature/audit-fixes-and-barcode
flutter pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test
dart analyze
flutter test
flutter build apk --debug

# Debug run with extra local dev demo data (DEMO_AUTH=true by default in debug; never active in release builds)
flutter run --dart-define=ENABLE_DEMO_DATA=true
```

---

## 15. Known Limitations

1. **Offline-Only / Server Cloud Upload Contract Pending Deployment:** Local Excel (`.xlsx`) backup, restore, pre-logout export, start/resume catch-up, and `UploadBackupToCloudUseCase` are wired client-side with `NotConfiguredCloudBackupRepository` as default; backend `/api/v1/backups` storage (`docs/CLOUD_BACKUP_API.md`) and `billx backend/` integration come in the server rollout track. Also, `workmanager` OS scheduling is behind `WorkmanagerStubTaskScheduler` until `flutter pub add workmanager` is executed on a network without `pub.dev` TLS errors (see [docs/DECISIONS.md](docs/DECISIONS.md) Decision #37).
2. **Single-Device Document & Barcode Counters:** `DocumentSeries` (`INV` / `QT` / `barcode`) generates sequential counters locally on one device. Supporting multiple concurrent offline POS terminals will require adding a per-device prefix/range or server-allocated counter blocks.
3. **iOS Bluetooth Classic Printers Unsupported:** On iOS, `print_bluetooth_thermal` uses `CoreBluetooth` (`CBCentralManager`), supporting **BLE thermal printers only**. Generic Bluetooth Classic (`SPP` / `RFCOMM`) printers do not work on iPhone or iPad.
4. **USB/Network POS & Label Printer Drivers Deferred:** USB/LAN printing (`ENABLE_USB_PRINTING`) and dedicated `TSPL` / `ZPL` barcode-label printer protocols (plus camera/HID live barcode scanning workflows) are not yet implemented.
5. **No Local AI Vision Execution:** Client-side AI Vision is gated off (`ENABLE_AI_ASSISTANT=false`); production AI Vision requires a backend proxy or authenticated Firebase AI Logic setup rather than embedding API keys in the client.
6. **Saudi Tax Compliance Copy Only:** Invoices label Saudi `15%` tax generically as `VAT invoice`; full ZATCA Phase 2 UBL XML signing, CSID onboarding, and TLV QR encoding are not implemented.
7. **SQLite Encryption Deferred:** While app-level DB files reside in Application Support with `allowBackup=false`, optional native SQLCipher at-rest encryption (`sqlcipher_flutter_libs`) was deferred outside this branch's dependency allow-list.
8. **CI `dart format` Baseline:** Pre-existing files in `lib/` and `test/` have untouched formatting deltas under Dart 3.13's formatter (`dart format --output=none --set-exit-if-changed lib test` identifies them); `.github/workflows/ci.yml` will fail at the formatting step until a dedicated `dart format lib test` sweep is applied or formatting enforcement is scoped.
9. **Hardware & iOS Runner Coverage:** Automated tests verify ESC/POS bytes, platform guards, and Windows-rendered Canvas goldens (`<= 2%` tolerance configured for Linux CI); physical Bluetooth/BLE thermal printing and Xcode/iOS builds require real macOS/device verification.

---

## 16. Release Checklist

### Code, Toolchain & CI Gates
- [ ] Run `flutter pub get` and confirm dependencies match `pubspec.yaml` (`sqlite3_flutter_libs` omitted from direct dependencies).
- [ ] Run `dart run build_runner build` and verify `git diff --exit-code` is empty.
- [ ] Confirm formatting status (`dart format --output=none --set-exit-if-changed lib test`; run dedicated `dart format lib test` sweep if branch protection requires zero format diffs).
- [ ] Run `dart analyze` and verify `No issues found!`.
- [ ] Run full `flutter test` suite on clean working tree (and confirm golden tests on Linux CI if `ubuntu-latest` is used).
- [ ] Confirm `flutter build apk --debug` and release `flutter build appbundle` / `flutter build ipa` succeed cleanly.

### Security, Feature Gates & Data Safety
- [ ] Verify release build omits dev `--dart-define` overrides (`ENABLE_DEMO_DATA`, `ENABLE_SYNC`, `ENABLE_CLOUD_UPLOAD`, `ENABLE_AI_ASSISTANT`, `ENABLE_USB_PRINTING` default `false`, and along with `DEMO_AUTH` / debug `AccountPlanProvider` overrides, stay forced `false`/`free` in `!kDebugMode`).
- [ ] If releasing with live authentication, wire remote auth endpoints and build with `--dart-define=HAS_BACKEND_AUTH=true`.
- [ ] Confirm PIN lock (`PinStorageService` via `flutter_secure_storage`) and biometric fallback (`local_auth`) operate cleanly on physical Android Keystore and iOS Keychain hardware.
- [ ] Verify Android signing keystore (`signingConfigs.release` in `android/app/build.gradle.kts` currently points to debug keys—replace with production upload keystore before Play Console upload).
- [ ] Complete [docs/BACKUP_TESTING.md](docs/BACKUP_TESTING.md) physical-device QA (`Save to...`, uninstall/reinstall `.xlsx` restore, `workmanager` daily 5 PM run after online linking, storage-full, battery saver, airplane mode).

### Store Compliance & Hardware Smoke Tests
- [ ] Confirm Google Play Console **Photo and Video Permissions** declaration matches OS Photo Picker usage (`WRITE_EXTERNAL_STORAGE` strictly capped at `android:maxSdkVersion="28"`; zero `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE`, or `MANAGE_EXTERNAL_STORAGE` in `AndroidManifest.xml`), and verify `targetSdk` meets current Play requirement.
- [ ] Confirm Firebase push/config credentials (`lib/firebase_options.dart` plus native `android/app/google-services.json` / `ios/Runner/GoogleService-Info.plist` when enabled for release builds) target the production `billx-82daa` project.
- [ ] Verify iOS `Info.plist` keeps `UIFileSharingEnabled = true` and `LSSupportsOpeningDocumentsInPlace = true` strictly for `Documents/BillX Backups` while `billx_database.sqlite` resides in `Application Support` (no `UIBackgroundModes`).
- [ ] Smoke-test PDF and Canvas PNG invoice rendering (`₹`, `AED`, `SAR`/Arabic), gallery logo upload, Android Bluetooth thermal receipt/barcode printing, and iOS BLE thermal discovery/error messaging on real devices.
