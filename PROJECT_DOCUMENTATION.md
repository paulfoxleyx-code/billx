# BillX — Full Project Documentation

> **Application ID:** `com.salesmarker.in`  
> **App Version:** `1.0.0+4`  
> **Framework / SDK:** Flutter (Dart SDK `^3.13.1`)  
> **Architecture:** Clean Architecture (`Data`, `Domain`, `Presentation`) + BLoC (`flutter_bloc`)  
> **Local Persistence:** SQLite via **Drift ORM** + `SharedPreferences`  
> **Push & Local Notifications:** Firebase Core / Messaging (`billx-82daa`) + `flutter_local_notifications`  
> **Repository Branch Model:**
> - `dev`: Standalone Offline-First / Mock-backed UI & Local State branch  
> - `feature/onboarding-api-integration`: Remote Dio HTTP integration branch (`billx backend`)  

---

## Table of Contents

1. [Executive Overview](#1-executive-overview)
2. [Codebase Inventory & Project Structure](#2-codebase-inventory--project-structure)
3. [Architecture & Dependency Injection](#3-architecture--dependency-injection)
4. [Authentication & Onboarding Flow (Resumption State Machine)](#4-authentication--onboarding-flow-resumption-state-machine)
5. [Feature Modules Deep Dive (`lib/features`)](#5-feature-modules-deep-dive-libfeatures)
6. [State Management (All 10 BLoCs)](#6-state-management-all-10-blocs)
7. [Core Infrastructure (`lib/core`)](#7-core-infrastructure-libcore)
8. [Dynamic Catalog & Multi-Country Tax Engine](#8-dynamic-catalog--multi-country-tax-engine)
9. [Companion Backend Service (`billx backend`)](#9-companion-backend-service-billx-backend)
10. [Platform & Firebase Configuration](#10-platform--firebase-configuration)
11. [Dependencies (`pubspec.yaml` & `package.json`)](#11-dependencies-pubspecyaml--packagejson)
12. [Testing, Analysis & Developer Commands](#12-testing-analysis--developer-commands)
13. [Barcode Generation & Label Printing](#13-barcode-generation--label-printing)

---

## 1. Executive Overview

**BillX** (a product of `Salesmarker.in`) is a cross-platform Point-of-Sale (POS), inventory, party ledger, quotation, and GST/VAT invoicing application engineered in Flutter for retail stores, wholesalers, and service businesses.

### Key Characteristics
- **Clean-Slate Live Defaults:** All mock data sources default demo flags (`enableDemoRecentBills`, `enableDemoInvoices`, `enableDemoParties`, `enableDemoProducts`, `enableDemoLastSale`) to `false`, so new users start cleanly at `₹0` with empty directories and see only data they create.
- **Dual-Output Billing:** Supports **Standard Invoices** (PDF / Canvas PNG in `Classic`, `Compact`, and `Modern Branded` templates), **Thermal POS Printing** (58mm / 80mm ESC/POS over Bluetooth RFCOMM), or **Both (Hybrid)**.
- **Step-by-Step Resumable Onboarding:** Tracks onboarding progress locally via `PreferencesLocalDataSource`. Closing and reopening the app mid-onboarding resumes at the exact in-progress screen; only tapping **Open Home** on `SetupCompletePage` sets `isOnboardingCompleted: true` and unlocks `MainNavigationShell`.
- **Responsive Multi-Device UI:** Adaptive breakpoints (`Mobile < 600px`, `Tablet 600–1024px`, `Desktop > 1024px`) switch dynamically between a mobile 5-item bottom navigation dock and tablet/desktop `NavigationRail` + constrained multi-column layouts.

---

## 2. Codebase Inventory & Project Structure

- **Frontend Dart Source Files (`lib/`):** `312` files (`lib/main.dart`, `lib/firebase_options.dart`, `23` files in `lib/core/`, and feature modules totaling `287` files)
- **Automated Test Files (`test/`):** `98` files (`494` passing tests on `dev`)
- **Static Assets (`assets/`):**
  - `assets/data/business_catalog_templates.json`
  - `assets/designs/README.md`

### Feature File Counts (`lib/features/`)

| Feature Module | Dart Files | Primary Responsibility |
|---|---:|---|
| `account` | 82 | Auth (OTP), 5-screen onboarding, profile, logo, quotes, backup/export, settings |
| `invoice_preview` | 41 | Invoice detail views, PDF/PNG generation, payment recording, WhatsApp/Email sharing |
| `quick_bill` | 36 | POS checkout, item/category grids, cart state, discounts, payment collection |
| `products` | 33 | Catalog items/services, JSON category patterns, stock adjustments, valuation |
| `dashboard` | 31 | Navigation shell, sales analytics, sparkline metrics, sync card, dues/reports |
| `parties` | 29 | Customers & suppliers directory, receivables/payables balance ledger |
| `billing` | 22 | Historical invoice log, status/date/amount filters, search, sorting |
| `ai_assistant` | 12 | AI Vision photo upload/camera capture, preset prompts, insights workflow |
| `search` | 1 | Global cross-module search UI (`SearchPage`) |

### Top-Level Directory Layout

```text
billx frontend/
├── android/                        # Android Gradle (Kotlin DSL), namespace com.salesmarker.in
├── assets/
│   ├── data/
│   │   └── business_catalog_templates.json
│   └── designs/README.md
├── ios/                            # iOS Runner project & Info.plist permissions/schemes
├── lib/
│   ├── main.dart                   # SharedPreferences + Firebase bootstrap & MultiBlocProvider
│   ├── firebase_options.dart       # Generated FlutterFire config (project: billx-82daa)
│   ├── core/
│   │   ├── constants/              # AppColors, AppDimensions, AppTextStyles
│   │   ├── database/               # Drift AppDatabase & generated app_database.g.dart
│   │   ├── di/                     # InjectionContainer service locator
│   │   ├── responsive/             # ResponsiveLayout, ResponsiveScaler, ScreenSize
│   │   ├── services/               # ThermalPrinterService, Permissions, ImagePicker, Notifications
│   │   ├── theme/                  # AppTheme
│   │   ├── utils/                  # CurrencyFormatter
│   │   └── widgets/                # CommonAppBar, ResponsiveBottomBar, TabletConstrainedBody, UnsavedChangesDialog
│   └── features/
│       ├── account/
│       ├── ai_assistant/
│       ├── billing/
│       ├── dashboard/
│       ├── invoice_preview/
│       ├── parties/
│       ├── products/
│       ├── quick_bill/
│       └── search/
├── test/                           # 98 unit, BLoC, database, service, and widget test files
├── firebase.json                   # FlutterFire platform configuration
├── analysis_options.yaml
├── PROJECT_CONTEXT.md
├── PROJECT_DOCUMENTATION.md        # This comprehensive documentation
└── pubspec.yaml
```

---

## 3. Architecture & Dependency Injection

Every feature follows strict 3-layer **Clean Architecture**:

```text
Presentation Layer (Pages, Widgets, BLoC / Events / States)
        │
        ▼  calls Use Cases
Domain Layer (Pure Equatable Entities, Abstract Repositories, Single-Action Use Cases)
        │
        ▲  implemented by
Data Layer (Models with toJson/fromJson, Repository Implementations, Data Sources / Drift DB)
```

### Dependency Wiring (`InjectionContainer`)
- File: `lib/core/di/injection_container.dart`
- Initializes and provides:
  - `AiVisionRepositoryImpl`
  - `LocalNotificationService`, `FirebaseNotificationService`, `AppNotificationManager`
  - `DashboardDataSource` (`DashboardMockDataSource`), `BillingDataSource` (`BillingMockDataSource`), `QuickBillDataSource` (`QuickBillMockDataSource`), `InvoicePreviewDataSource` (`InvoicePreviewMockDataSource`), `ProductsDataSource` (`ProductsMockDataSource`), `PartiesDataSource` (`PartiesMockDataSource`)
  - `PreferencesLocalDataSource` (`PreferencesLocalDataSourceImpl` in production `main.dart`; `PreferencesMockDataSource(null, isAuthenticated)` in unit/widget tests)
  - `AccountDataSource` (`AccountMockDataSource(isAuthenticated: isAuthenticated)`)
  - Factory methods (`createDashboardBloc`, `createBillingBloc`, `createQuickBillBloc`, `createInvoicePreviewBloc`, `createProductsBloc`, `createPartiesBloc`, `createAccountBloc`, `createSignInBloc`, `createVerifyOtpBloc`, `createAiVisionBloc`) injected globally into `MultiBlocProvider` in `lib/main.dart`.

---

## 4. Authentication & Onboarding Flow (Resumption State Machine)

Controlled by `AppStartupGate` (`lib/features/account/presentation/widgets/app_startup_gate.dart`) and `PreferencesLocalDataSource`.

```mermaid
flowchart TD
    A[App Launch -> AppStartupGate] --> B{CheckAuthStatusEvent}
    B -->|Unauthenticated / Logged Out / Error| C[WelcomePage]
    C --> D[SignInPage - Mobile & Country Code]
    D --> E[VerifyOtpPage - 6-digit OTP]
    E -->|OTP Valid: setAuthenticated=true, step='business_type'| F[SelectBusinessTypePage]
    B -->|AccountLoadedState| G{preferences.isOnboardingCompleted?}
    G -->|true| H[MainNavigationShell - Home]
    G -->|false| I{_resolveOnboardingStep}
    I -->|step == 'business_type'| F
    F -->|Save prefs + step='printing_mode'| J[SelectPrintingModePage]
    I -->|step == 'printing_mode'| J
    J -->|Save prefs + step='business_setup'| K[BusinessSetupPage]
    I -->|step == 'business_setup'| K
    K -->|Save profile/prefs + step='location_tax'| L[BusinessTaxLocationPage]
    I -->|step == 'location_tax'| L
    L -->|isOnboardingCompleted=false, step='setup_complete'| M[SetupCompletePage]
    I -->|step == 'setup_complete'| M
    M -->|Tap 'Open Home': step='completed', isOnboardingCompleted=true| H
```

### Onboarding Screen Sequence & Local Behavior
1. **`WelcomePage`**: Keyboard shortcuts (`Enter` / `Space`) + `Get Started` button -> pushes `SignInPage`.
2. **`SignInPage`**: Uses `SignInBloc` & `ValidatePhoneNumberUseCase` + `intl_phone_field`; resolves `CountryTaxConfig` from country ISO / dial code and saves country to `AccountBloc` preferences before navigating to `VerifyOtpPage(phoneNumber, initialCode: '123456')`.
3. **`VerifyOtpPage`**: Uses `VerifyOtpBloc` + `ValidateOtpUseCase` / `VerifyOtpUseCase`; displays a `'Demo OTP pre-filled: 123456'` pill, 30-second resend countdown (`Resend OTP`), green `"Login successful"` snackbar or red error snackbar. On success, sets local auth flag `setAuthenticated(true)` and saves onboarding step `'business_type'`.
4. **`SelectBusinessTypePage`** (Step 1): Keyboard-navigable (`ArrowUp`/`ArrowDown`/`ArrowLeft`/`ArrowRight`/`Enter`) selection of Business Model (`Vendor / Retail / Wholesale` or `Services`) + curated category chips + `Other` custom category validation. Saves step `'printing_mode'`.
5. **`SelectPrintingModePage`** (Step 2): Selects billing output (`Standard Invoice`, `Thermal Printing (POS)`, `Both (Hybrid)`), thermal paper width (`58mm` / `80mm`), interface (`bluetooth` / `usb`), GST breakdown toggle, QR code toggle, copy count, receipt footer, and invoice layout (`Classic` / `Compact` / `Modern Branded`) with `InvoiceLayoutPreviewModal`. Saves step `'business_setup'`.
6. **`BusinessSetupPage`** (Step 3): Captures Store Name, Owner Name, and category-specific metadata; persists profile & preferences to `AccountBloc`. Saves step `'location_tax'`.
7. **`BusinessTaxLocationPage`** (Step 4): Uses `CountryTaxConfig`, `CountryRegionsCatalog`, and `RegionPickerBottomSheet` to select Country, State, City, Tax Registration status, and Tax ID (GSTIN/TRN/EIN/VAT/ABN). Keeps `isOnboardingCompleted: false` and saves step `'setup_complete'`.
8. **`SetupCompletePage`**: Displays optional quick-start shortcuts (**1. Add your products/services**, **2. Add a client**, **3. Create your first bill**) and the primary **Open Home** button (the **Finish account settings** button was removed). Tapping **Open Home** marks step `'completed'`, persists `isOnboardingCompleted: true` via `AccountBloc`, and navigates to `MainNavigationShell(showFormatSetupPopup: true)`.

---

## 5. Feature Modules Deep Dive (`lib/features`)

### 1. `account` (82 files)
- **Onboarding & Auth Pages:** `WelcomePage`, `SignInPage`, `VerifyOtpPage`, `SelectBusinessTypePage`, `SelectPrintingModePage`, `BusinessSetupPage`, `BusinessTaxLocationPage`, `SetupCompletePage`.
- **Settings & Management:** `AccountPage`, `EditProfilePage`, `ChooseImagePage`, `MyLogoPage`, `LogoPreviewPage`, `RemoveLogoPage`, `LogoRemovedPage`, `MyDetailsPage`, `MyContactDetailsPage`.
- **Financial & Printer Settings:** `PaymentDetailsPage`, `BankAccountPage`, `UpiDetailsPage`, `InvoiceSettingsPage`, `SelectInvoiceLayoutPage`, `InvoiceLayoutPage`, `CustomizeDesignPage`, `ThermalPrinterSettingsPage`, `BarcodeSettingsPage`.
- **Quotations, Security, Data & Support:** `CreateQuotePage`, `QuoteGenerationPage`, `QuotePreviewPage`, `BackupAndExportPage`, `ExportDataPage`, `ExportPreparedPage`, `SecurityPage`, `ChangePinPage`, `LanguageRegionPage`, `NotificationsPage`, `HelpSupportPage`, `HelpArticlePage`, `SupportRequestPage`, `SupportRequestSubmittedPage`, `ConfirmLogoutPage`.

### 2. `dashboard` (31 files)
- **Navigation Shell (`MainNavigationShell`):** Hosts bottom bar (mobile) / `NavigationRail` (tablet & desktop) switching between Dashboard, Billing, Quick Bill CTA, Products, and Parties; displays `ConfiguredFormatSetupPopup` on initial entry after onboarding.
- **Pages:** `DashboardPage`, `SalesReportPage`, `PendingDuesPage`, `ReceivedPaymentsPage`.
- **Widgets:** `DashboardHeader`, `TotalSalesCard` (with `CustomSparklinePainter`), `SyncStatusCard`, `DeviceStatusCard`, `RecentBillingSection`, `QuickActionButtons`, `ActiveInvoiceLayoutCard`, `AiAssistantBannerCard`, `LanguageCard`.

### 3. `quick_bill` (36 files)
- **Pages:** `AddProductsPage` (product/service grid + category chips + live cart bar), `CategoryProductsPage`, `QuickCounterBillPage` (full checkout view), `BillDiscountPage`, `DiscountedBillPage`, `PaymentCollectedPage`, `ChangesNotSavedPage`, `OfflinePage`.
- **Payments Supported:** `PaymentMethodType` (Cash, UPI, Card, Net Banking, Credit / Pay Later), one-tap `RepeatLastSaleEvent`, customer attachment, and `QuickBillPreviewDialog`.

### 4. `billing` (22 files)
- **Pages:** `BillingPage` (date-grouped invoice history with `PAID` / `PENDING` / `OVERDUE` status badges), `BillFiltersPage`, `FilteredBillingPage`, `EmptyBillingPage`.
- **Capabilities:** Search by client or invoice number, status filtering, sort (`newest`, `oldest`, `amount`).

### 5. `invoice_preview` (41 files)
- **PDF & Canvas Engine:** `InvoicePdfService` generates multi-template vector PDFs (`pdf`) as well as direct Flutter `Canvas`-rendered PNG image bytes.
- **Dispatch & Settlements:** `InvoicePreviewPage`, `InvoiceDetailsPage`, `DiscountedInvoicePreviewPage`, `PendingInvoicePreviewPage`, `OverdueInvoiceDetailsPage`, `PartiallyPaidInvoiceDetailsPage`, `RecordPaymentPage`, `RemainingPaymentPage`, `OverduePaymentPage`, `PaymentReceivedPage`, `InvoicePaidPage`, `SettledPaymentReceivedPage`, `SendReminderPage`, `OverdueReminderPage`, `ShareDocumentPage`, `DownloadDocumentPage` (WhatsApp via `whatsapp_share_plus` / `wa.me`, Email via `flutter_email_sender` / `mailto:`, system share via `share_plus`).

### 6. `products` (33 files)
- **Pages:** `ProductsPage`, `EmptyProductsPage`, `AddProductPage`, `EditProductPage`, `ProductDetailsPage`, `BarcodeLabelsPage`, `ItemDetailsPage`, `AdjustStockPage`, `StockUpdatedPage`, `DeleteProductPage`.
- **Capabilities:** Supports both physical stock items (`mrp`, `stockQuantity`, `itemCode`, `barcode`, `barcodeType`) and service items (`isService`, `durationMinutes`, `specialist`) dynamically driven by `CatalogJsonLoader`, plus in-house barcode validation/generation and PDF/thermal label printing.

### 7. `parties` (29 files)
- **Pages:** `PartiesPage`, `EmptyPartiesPage`, `AddPartyPage`, `EditPartyPage`, `PartyDetailsPage`, `SelectPartyPage`, `DeletePartyPage`.
- **Capabilities:** Client & supplier balance tracking (`settled`, `owesYou`, `overdue`), country-aware phone + tax identifier validation (`GSTIN`, `TRN`, `EIN`, `VRN`, `BN`, `ABN`), and payment terms.

### 8. `ai_assistant` (12 files)
- **Page & Widgets:** `AiVisionPromptPage`, `AiUploadCard`, `AiSelectedPhotoCard`, `AiPromptCard`, `AiGeneratedInsightsCard`, `AiBottomActionBar`.
- **Flow:** Upload or snap a photo via `AiVisionRepository`, select preset prompts or enter a custom prompt, and process insights via `AiVisionBloc`.

### 9. `search` (1 file)
- **`SearchPage`:** Search UI with query filtering, clear search action, and empty-match state.

---

## 6. State Management (All 10 BLoCs)

All BLoCs extend `Bloc<Event, State>` with `Equatable` states:

| BLoC | Key Events | States / Status Enum |
|---|---|---|
| `AccountBloc` | `LoadAccountEvent`, `UpdateProfileEvent`, `SavePreferencesEvent`, `LogoutEvent`, `CheckAuthStatusEvent`, `SetAuthStatusEvent` | `AccountInitialState`, `AccountLoadingState`, `AccountLoadedState`, `AccountLoggedOutState`, `AccountUnauthenticatedState`, `AccountErrorState` |
| `SignInBloc` | `SignInPhoneNumberChanged`, `SignInCountryChanged`, `SignInSubmitted`, `SignInClearError` | `SignInState` (`SignInStatus`: `initial`, `loading`, `success`, `failure`) |
| `VerifyOtpBloc` | `VerifyOtpCodeChanged`, `VerifyOtpSubmitted`, `VerifyOtpClearError`, `VerifyOtpResendRequested` | `VerifyOtpState` (`VerifyOtpStatus`: `initial`, `loading`, `success`, `failure`; includes `successMessage`) |
| `AiVisionBloc` | `SelectPhotoEvent`, `PickOrSnapPhotoEvent`, `RemovePhotoEvent`, `UpdatePromptEvent`, `ApplyPresetPromptEvent`, `ProcessAiVisionEvent`, `ResetSessionEvent` | `AiVisionState` (`AiVisionStatus`: `initial`, `imageLoaded`, `processing`, `success`, `error`) |
| `DashboardBloc` | `LoadDashboardDataEvent`, `ChangeMonthFilterEvent`, `TriggerSyncEvent`, `AddRecentBillEvent` | `DashboardInitialState`, `DashboardLoadingState`, `DashboardLoadedState`, `DashboardErrorState` |
| `BillingBloc` | `LoadBillingDataEvent`, `SearchInvoicesEvent`, `FilterByStatusEvent`, `ChangeSortOptionEvent` | `BillingInitialState`, `BillingLoadingState`, `BillingLoadedState`, `BillingErrorState` |
| `QuickBillBloc` | `LoadQuickBillEvent`, `SelectPaymentMethodEvent`, `SelectCustomerEvent`, `UpdateBillDiscountEvent`, `ChangeProductQuantityEvent`, `SaveAndShareBillEvent`, `RepeatLastSaleEvent`, `SetBillDraftEvent`, `ResetQuickBillEvent` | `QuickBillInitialState`, `QuickBillLoadingState`, `QuickBillLoadedState`, `QuickBillErrorState` |
| `InvoicePreviewBloc` | `LoadInvoicePreviewEvent`, `DownloadInvoicePdfEvent`, `ShareInvoicePreviewEvent` | `InvoicePreviewInitialState`, `InvoicePreviewLoadingState`, `InvoicePreviewLoadedState`, `InvoicePreviewErrorState` |
| `ProductsBloc` | `LoadProductsEvent`, `SearchProductsEvent`, `FilterCategoryEvent`, `FilterSubCategoryEvent`, `DeleteProductEvent`, `AddProductEvent`, `UpdateProductEvent`, `GenerateProductBarcodeEvent` | `ProductsInitialState`, `ProductsLoadingState`, `ProductsLoadedState`, `ProductsErrorState` |
| `BarcodeLabelsBloc` *(route-scoped)* | `LoadBarcodeLabelsEvent`, `SearchBarcodeLabelsEvent`, `FilterBarcodeLabelsCategoryEvent`, `ToggleBarcodeLabelSelectionEvent`, `SelectAllBarcodeLabelsEvent`, `UpdateBarcodeLabelCopiesEvent`, `GenerateMissingBarcodesEvent`, `PrintBarcodeLabelsEvent`, `ShareBarcodeLabelsPdfEvent` | `BarcodeLabelsInitialState`, `BarcodeLabelsLoadingState`, `BarcodeLabelsLoadedState`, `BarcodeLabelsErrorState` |
| `PartiesBloc` | `LoadPartiesEvent`, `SearchPartiesEvent`, `FilterPartiesByStatusEvent`, `AddPartyEvent`, `UpdatePartyEvent`, `DeletePartyEvent` | `PartiesInitialState`, `PartiesLoadingState`, `PartiesLoadedState`, `PartiesErrorState` |

---

## 7. Core Infrastructure (`lib/core`)

### Drift SQLite Database (`lib/core/database/app_database.dart`)
- Database Name: `billx_database` (`schemaVersion => 1`, generated DAO code in `app_database.g.dart`)
- **Tables:**
  1. `Products` (`ProductEntry`): `id` (PK), `name`, `price`, `unit`, `stockQuantity`, `category`, `gstRate`
  2. `Parties` (`PartyEntry`): `id` (PK), `name`, `phoneNumber`, `initials`, `balance`, `status`, nullable `businessAddress`, `gstin`, `email`, `pinCode`, `paymentTerms`
  3. `Invoices` (`InvoiceEntry`): `id` (PK), `clientName`, `invoiceNumber`, `invoiceDate`, `amount`, `status`

### Core Services (`lib/core/services/`)
- `ThermalPrinterService`: Bluetooth POS scanning, connection management, 58mm (32-col) and 80mm (48-col) ESC/POS receipts (`print_bluetooth_thermal` + `esc_pos_utils_plus`), background watchdog reconnect, and `WidgetsBindingObserver` lifecycle resume handling.
- `AppNotificationManager`: Facade combining `LocalNotificationService` (`notifyProductAdded`, `notifyLowStock`, `notifyBillCreated`, `notifyPaymentCollected`) and `FirebaseNotificationService` (`adminFcmToken`, `subscribeToAdminTopic`, `unsubscribeFromAdminTopic`), backed by `notification_channels.dart` (`billx_admin_channel`).
- `AppPermissionService`: Runtime permission prompts + settings redirect for Camera, Photos / `READ_MEDIA_IMAGES`, Storage, and Bluetooth.
- `ImagePickerService`: Gallery & camera picker wrapper (`image_picker`).
- `AppInfoService`: Package/app metadata wrapper (`package_info_plus`).

### UI Constants, Responsive Engine & Shared Widgets
- `AppColors`, `AppDimensions`, `AppTextStyles`, `AppTheme`
- `ScreenSize`, `ResponsiveLayout`, `ResponsiveScaler`, `TabletConstrainedBody`
- `CommonAppBar`, `ResponsiveBottomBar`, `UnsavedChangesDialog`, `CurrencyFormatter`

---

## 8. Dynamic Catalog & Multi-Country Tax Engine

### Business Catalog Templates (`assets/data/business_catalog_templates.json` & `CatalogJsonLoader`)
Drives industry-tailored product/service creation forms (`nameLabel`, `hasMrp`, `hasStock`, `hasItemCode`, `hasDuration`, `hasSpecialist`, units, subcategories, and emoji icons):
- **Vendor / Retail / Wholesale (9 categories):** `Grocery & Supermarket`, `Mobile, Electronics & Computers`, `Clothing, Apparel & Footwear`, `Hardware, Electrical & Sanitary`, `Pharmacy & Medical Store`, `Restaurant, Bakery & Cafe`, `Wholesale Distributor & FMCG`, `Books & Stationery Store`, `Other`
- **Services (9 categories):** `Salon, Spa & Personal Care`, `Repair & Maintenance (Auto/Home)`, `IT, Creative, Freelance & Web`, `Accounting, Legal & Consulting`, `Education, Tuition & Coaching`, `Healthcare, Clinic & Diagnostics`, `Logistics, Transport & Delivery`, `Cleaning & Facility Services`, `Other`

### Country Tax & Region Catalog (`CountryTaxConfig` & `CountryRegionsCatalog`)
Supports preconfigured tax labels, registration options, tax ID hints, and region pickers for:
- **India (`IN`)** — GST / GSTIN
- **United Arab Emirates (`AE`)** — VAT (5%) / TRN
- **Saudi Arabia (`SA`)** — ZATCA VAT (15%) / VAT Account Number
- **United States (`US`)** — Sales Tax & EIN
- **United Kingdom (`GB`)** — HMRC VAT (20%) / VRN
- **Canada (`CA`)** — GST / HST / Business Number
- **Australia (`AU`)** — Australian GST (10%) / ABN
- Dynamic ISO fallbacks for European VAT countries (`DE`, `FR`, `IT`, `ES`, `NL`, `BE`, `AT`, `SE`, `PL`, `CH`, `IE`, `PT`, `GR`, `CZ`, `RO`, `DK`, `FI`, `NO`), GST countries (`SG`, `NZ`), and `Other Country` (`OTHER`).

---

## 9. Companion Backend Service (`billx backend`)

Located in sibling directory `billx backend/`, paired with the frontend's **`feature/onboarding-api-integration`** branch (intentionally excluded from `dev`).

- **Stack:** Node.js + Express `4.21.0`, `jsonwebtoken`, `bcryptjs`, `cors`, `helmet`, `express-rate-limit`, `dotenv`
- **Architecture:** Routes (`*.routes.js`) -> Controllers -> Services -> Repositories -> In-Memory Store (`src/data/db.js`), protected by JWT middleware (`src/middlewares/auth.middleware.js`)

### Mounted API Endpoints (`src/app.js`)

| Module | Method & Path | Auth | Purpose |
|---|---|---|---|
| Health | `GET /api/health` | Public | Backend health & timestamp check |
| Auth | `POST /api/v1/auth/send-otp` | Public | Request 6-digit login OTP |
| Auth | `POST /api/v1/auth/verify-otp` | Public | Verify OTP and issue JWT access/refresh tokens |
| Auth | `POST /api/v1/auth/login` | Public | Alternate login endpoint |
| Auth | `GET /api/v1/auth/me` | JWT | Fetch authenticated user profile |
| Account | `PUT`/`PATCH /api/v1/account/business-type` | JWT | Save business model, category, custom flag |
| Account | `PUT`/`PATCH /api/v1/account/printing-billing` | JWT | Save billing output mode & thermal/invoice setup |
| Account | `PUT`/`PATCH /api/v1/account/business-setup` | JWT | Save store & owner details |
| Account | `PUT`/`PATCH /api/v1/account/location-tax` | JWT | Save country, state, city, tax ID, address |
| Products | `POST`/`GET /api/v1/products`, `DELETE /api/v1/products/:id` | JWT | Create, list/summarize, and delete products |
| Parties | `POST`/`GET /api/v1/parties`, `DELETE /api/v1/parties/:id` | JWT | Create, list/summarize, and delete clients/parties |
| Billing | `POST`/`GET /api/v1/billing/invoices` | JWT | Create and list invoices + sales summary |

- **API Collection:** `billx backend/BillX_Postman_Collection.json`

---

## 10. Platform & Firebase Configuration

### Android (`android/app/build.gradle.kts` & `AndroidManifest.xml`)
- `applicationId` & `namespace`: `com.salesmarker.in`
- `compileSdk`: `37`, Java `17` (`isCoreLibraryDesugaringEnabled = true` with `desugar_jdk_libs:2.1.4`)
- Declared Permissions: `CAMERA`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` (max SDK 32), `WRITE_EXTERNAL_STORAGE` (max SDK 29), `BLUETOOTH`, `BLUETOOTH_ADMIN`, `BLUETOOTH_SCAN` (`neverForLocation`), `BLUETOOTH_CONNECT`, `ACCESS_FINE_LOCATION` (max SDK 30), `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED`
- Default FCM channel metadata: `com.google.firebase.messaging.default_notification_channel_id = billx_admin_channel`

### iOS (`ios/Runner/Info.plist`)
- Display Name: `Billx`
- Bluetooth: `NSBluetoothAlwaysUsageDescription`, `NSBluetoothPeripheralUsageDescription`
- Media/Camera: `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`
- Documents/Files: `UIFileSharingEnabled = true`, `LSSupportsOpeningDocumentsInPlace = true`
- Query Schemes (`LSApplicationQueriesSchemes`): `whatsapp`, `mailto`

### Firebase (`firebase.json` & `lib/firebase_options.dart`)
- Firebase Project ID: `billx-82daa` (configured for Android, iOS, macOS, Web, and Windows)

---

## 11. Dependencies (`pubspec.yaml` & `package.json`)

### Flutter Dependencies (`billx frontend/pubspec.yaml`)
- **State & Equality:** `flutter_bloc: ^9.1.1`, `equatable: ^3.0.0`
- **Database & Storage:** `drift: ^2.35.0`, `drift_flutter: ^0.3.1`, `sqlite3_flutter_libs: ^0.6.0+eol`, `shared_preferences: ^2.5.5`, `path_provider: ^2.1.6`
- **Codegen & Linting (Dev):** `drift_dev: ^2.35.0`, `build_runner: ^2.16.1`, `flutter_lints: ^6.0.0`
- **Printing & PDF/Sharing:** `print_bluetooth_thermal: ^1.2.1`, `esc_pos_utils_plus: ^2.0.4`, `pdf: ^3.13.1`, `barcode_widget: ^2.0.4`, `share_plus: ^13.3.0`, `whatsapp_share_plus: ^2.0.0`, `flutter_email_sender: ^10.0.1`, `url_launcher: ^6.3.2`
- **Firebase & Notifications:** `firebase_core: ^4.15.0`, `firebase_messaging: ^16.7.0`, `flutter_local_notifications: ^22.3.1`
- **UI, Media & Utilities:** `google_fonts: ^8.2.1`, `intl: ^0.20.3`, `intl_phone_field: ^3.2.0`, `image_picker: ^1.1.2`, `flutter_colorpicker: ^1.1.0`, `permission_handler: ^13.0.2`, `package_info_plus: ^10.2.2`, `cupertino_icons: ^1.0.8`

*(Note: `dio: ^5.7.0` is used only on the `feature/onboarding-api-integration` branch.)*

---

## 12. Testing, Analysis & Developer Commands

### Flutter Frontend (`billx frontend/`)
```powershell
# Install Flutter packages
flutter pub get

# Regenerate Drift ORM bindings after schema changes
dart run build_runner build --delete-conflicting-outputs

# Run static analyzer
dart analyze

# Run full test suite (494 tests across 98 test files)
flutter test

# Launch app
flutter run
```

### Companion Backend (`billx backend/`)
```powershell
# Install Node dependencies
npm install

# Run development server (nodemon) on port 5000
npm run dev

# Run production server
npm start
```

---

## 13. Barcode Generation & Label Printing

BillX includes opt-in barcode assignment and label output scoped strictly to non-service product catalogues whose category template sets `has_item_code: true` (`BarcodeVisibilityHelper.shouldShowBarcodeUi`). Invoices keep their existing payment QR setting untouched.

### Settings & Persistence (`BarcodeSettings`)
- Configured under **Account -> Settings -> Barcode & Labels** (`BarcodeSettingsPage`) and surfaced on `AccountPage` and `AppSettingsPage` only for product/hybrid businesses (`BusinessType.vendor`, `BusinessType.both`). Never shown during onboarding; defaults to `enabled: false` for all installs.
- Stored inside `OnboardingPreferences` via `PreferencesLocalDataSourceImpl` (`SharedPreferences`), covering `defaultType` (`code128` | `ean13` | `qr`), `autoGenerateOnNewProduct`, `code128Prefix` (1–4 chars `A-Z0-9`, default `'BX'`), `labelSize` (`50x30`, `40x30`, `38x25`, `A4 3x8 sheet`, `custom`), field visibility toggles (`showName`, `showPrice`, `showCodeText`, `showBusinessName`), and `defaultCopies` (`1..99`).

### Symbology Detection, Validation & Counter Generation
- **`BarcodeValidator` (`lib/features/products/domain/services/barcode_validator.dart`):**
  - `detectType(value)`: 13 digits -> `EAN-13`, 12 digits -> `UPC-A`, 8 digits -> `EAN-8`, otherwise `Code 128`.
  - Validates GS1 modulo-10 check digits (EAN-13, UPC-A, EAN-8), printable ASCII length bounds for Code 128, and length/control bounds for QR codes.
  - Typed manufacturer barcodes on packaged goods are validated and preserved with their detected symbology rather than overwritten.
- **Transactional Counters (`GenerateBarcodeUseCase` / `GenerateMissingBarcodesUseCase`):**
  - Allocates sequential numbers inside an atomic SQLite transaction from `DocumentSeries(series: 'barcode', financialYear: '')` with **no financial-year reset**.
  - **Code 128:** `<prefix><6-digit counter>` capped at `12` characters so codes fit cleanly on 58 mm rolls.
  - **EAN-13:** `"2" + 11-digit counter + GS1 check digit` inside the GS1 `20-29` in-house range (manufacturer GS1 ranges are never generated).
  - Automatically skips any candidate already assigned to an active product (`idx_products_barcode_active` partial unique index excludes soft-deleted and archived rows), surfacing `"Already used by <product name>"` (`DuplicateBarcodeException`) on manual duplicates.
  - **Multi-device sync note:** When multi-device cloud sync is implemented, the single-device `DocumentSeries` `"barcode"` counter will need a per-device prefix or centralized server-assigned counter block to prevent collisions across offline devices.

### Product UI & Label Output
- **Product Forms & Details:** `AddProductPage` and `EditProductPage` render the shared `ProductBarcodeFieldSection` (value field, detected type badge, **Generate** / **Clear**, inline validation & duplicate checks, and optional auto-generation on save for new products). `ProductDetailsPage` displays `barcode_widget` with an `errorBuilder` fallback plus **Print label** and **Share PDF** actions.
- **Batch Label Sheet (`BarcodeLabelsPage`):** Opened from the **Products** menu (`"Print barcode labels"`), backed by route-scoped `BarcodeLabelsBloc` (`InjectionContainer.createBarcodeLabelsBloc`). Supports search, category filtering, per-item copy steppers, **Select all**, single-transaction **Generate missing barcodes** (behind confirmation), thermal printing, and PDF export/sharing.
- **PDF & Thermal Output:**
  - `BarcodeLabelPdfService` renders sticker and A4 `3x8` grid PDFs using `pw.BarcodeWidget` and bundled Unicode fonts (`assets/fonts/NotoSans-Regular.ttf`, `assets/fonts/NotoSans-Bold.ttf` via `PdfFontLoader`) so the `₹` symbol renders reliably before sharing via `share_plus`.
  - `ThermalPrinterService.printBarcodeLabels` generates ESC/POS `58mm`/`80mm` jobs using `esc_pos_utils_plus` (`GS k` with `{B` Code-Set B prefix for Code 128, plus `qrcode`) and falls back to monochrome bitmap rasterization (`generator.imageRaster`, `GS v 0`) if a printer ignores native barcode commands.
  - **Future Work:** Dedicated TSPL/ZPL drivers for specialized industrial label printers (and camera/HID barcode scanning workflows) are deferred to a later release.
