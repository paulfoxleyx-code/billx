# BillX — Complete Project Context & Architecture Guide

> **Application Identifier:** `com.salesmarker.in`  
> **Framework:** Flutter 3 (Dart 3, SDK ^3.13.1)  
> **Architecture:** Clean Architecture (Data, Domain, Presentation) with BLoC Pattern  
> **Database:** Local SQLite via Drift ORM (Offline-First)  
> **Platform Support:** Android, iOS, Web, Windows, macOS, Linux  
> **Last Updated:** October 2026  

---

## Table of Contents
1. [Executive Summary](#1-executive-summary)
2. [Key Capabilities & Business Workflows](#2-key-capabilities--business-workflows)
3. [Architectural Overview & Design Principles](#3-architectural-overview--design-principles)
4. [Project Directory & File Structure](#4-project-directory--file-structure)
5. [Core Layer (`lib/core`)](#5-core-layer-libcore)
   - [Database & Storage (Drift SQLite)](#database--storage-drift-sqlite)
   - [Dependency Injection (`InjectionContainer`)](#dependency-injection-injectioncontainer)
   - [Services & Hardware Integrations](#services--hardware-integrations)
   - [Responsive Engine & Design System](#responsive-engine--design-system)
6. [Features Deep Dive (`lib/features`)](#6-features-deep-dive-libfeatures)
   - [Dashboard & Analytics (`dashboard`)](#1-dashboard--analytics-featuresdashboard)
   - [Quick Counter Billing (`quick_bill`)](#2-quick-counter-billing-featuresquick_bill)
   - [Billing History & Records (`billing`)](#3-billing-history--records-featuresbilling)
   - [Invoice Preview, PDF & Sharing (`invoice_preview`)](#4-invoice-preview-pdf--sharing-featuresinvoice_preview)
   - [Products & Inventory Management (`products`)](#5-products--inventory-management-featuresproducts)
   - [Parties & Customer Ledger (`parties`)](#6-parties--customer-ledger-featuresparties)
   - [Account, Authentication & Settings (`account`)](#7-account-authentication--settings-featuresaccount)
   - [Search Module (`search`)](#8-search-module-featuressearch)
7. [State Management (BLoC Matrix)](#7-state-management-bloc-matrix)
8. [Hardware & Platform Integrations](#8-hardware--platform-integrations)
   - [ESC/POS Thermal Printing](#escpos-thermal-printing)
   - [PDF Generation & Canvas Image Export](#pdf-generation--canvas-image-export)
   - [Direct WhatsApp & Email Dispatch](#direct-whatsapp--email-dispatch)
   - [Permission Handling & Device APIs](#permission-handling--device-apis)
9. [Platform Configurations](#9-platform-configurations)
   - [Android Setup (`AndroidManifest.xml` & `build.gradle.kts`)](#android-setup)
   - [iOS Setup (`Info.plist`)](#ios-setup)
10. [Testing Suite & Quality Assurance](#10-testing-suite--quality-assurance)
11. [Developer Guide & Common Workflows](#11-developer-guide--common-workflows)

---

## 1. Executive Summary

**BillX** is an enterprise-grade, offline-first Point-of-Sale (POS) and invoicing mobile/desktop solution built with Flutter. It is designed specifically for small-to-medium retail shops, supermarkets, wholesale distributors, and service providers. 

BillX bridges the gap between ultra-fast checkout counter billing (designed for physical 58mm/80mm Bluetooth thermal printers) and formal GST tax invoicing (A4 PDF reports, instant WhatsApp dispatch, and email generation).

### Core Pillars
- **Zero-Latency Offline First:** All core catalog data, party ledgers, and transaction records reside locally in SQLite using the Drift ORM with reactive Dart streams.
- **Dual-Mode Output:** Merchants can configure standard PDF invoices (Classic, Compact, Modern Branded), fast thermal receipts (Standard, Compact, Detailed Tax), or a hybrid of both.
- **Enterprise Clean Architecture:** Complete decoupling between UI presentation, business domain use cases, and underlying data sources.
- **Adaptive Screen Responsiveness:** Single codebase rendering a mobile bottom navigation dock on phones and an adaptive `NavigationRail` with multi-pane layout on tablets and desktops.

---

## 2. Key Capabilities & Business Workflows

### 1. Counter POS & Quick Billing
- Fast product selection by grid categories (Grocery, Snacks, Beverages, Household, etc.).
- Real-time cart calculations with item-level quantities, rates, and line totals.
- Instant item discounts and order-level discount calculations.
- Tax calculation (configurable GST rates: 0%, 5%, 12%, 18%, 28%).
- Multi-payment support: Cash, UPI, Card, Net Banking, and Credit / Pay Later.
- One-tap "Repeat Last Sale" workflow.

### 2. Formal Invoicing & Multi-Format Documents
- Standard GST tax invoices with original recipient headers, buyer/seller GSTINs, and HSN/SAC codes.
- Three merchant-selectable PDF invoice layouts:
  1. **Classic (Recommended):** Traditional single-column tax invoice layout.
  2. **Compact:** Eco-friendly dense layout optimizing paper and ink usage.
  3. **Modern Branded:** High-contrast corporate styling with primary blue header banners and digital verification stamps.
- Instant document sharing:
  - **Direct WhatsApp Sharing:** Automated dispatch via `whatsapp_share_plus` with direct fallback to `whatsapp://send` and `wa.me`.
  - **Direct Email Dispatch:** Composed email templates with attached PDF invoices using `flutter_email_sender` and `mailto:`.
  - **Direct Image Rendering:** Rendered directly via Skia / Flutter `Canvas` to high-resolution PNG images.

### 3. Hardware Thermal Printing (POS)
- Full Bluetooth discovery, pairing, and connection management via `print_bluetooth_thermal`.
- ESC/POS protocol generation using `esc_pos_utils_plus` for both 58mm (2-inch) and 80mm (3-inch) paper widths.
- Background watchdog timer with app lifecycle awareness for automatic background re-connection to paired printers.
- Hardware self-test receipts and printable UPI QR codes for scan-to-pay counters.

### 4. Inventory & Stock Valuation
- Real-time stock tracking with item-level unit types (`piece`, `kg`, `litre`, `box`, `meter`).
- Low-stock warnings and inventory valuation metrics (`Total Products`, `Total Stock Quantity`, `Estimated Value`).
- Inline stock adjustments with audit trail views.

### 5. Party Ledger & Balance Management
- Customer and vendor contact book with GSTIN, phone, address, and credit terms.
- Real-time balance status (`settled`, `pending`, `advance`).
- Overdue tracking, payment reminders, and partial payment recording.

---

## 3. Architectural Overview & Design Principles

The BillX codebase adheres to Uncle Bob's **Clean Architecture** combined with the **BLoC (Business Logic Component)** pattern:

```
┌────────────────────────────────────────────────────────┐
│                   PRESENTATION LAYER                   │
│   • Pages (Widgets)                                    │
│   • Reusable Components (Widgets)                      │
│   • BLoC (Events & States via flutter_bloc)            │
└───────────────────────────▲────────────────────────────┘
                            │
┌───────────────────────────┴────────────────────────────┐
│                      DOMAIN LAYER                      │
│   • Entities (Pure Dart classes extending Equatable)   │
│   • Repositories (Abstract Contracts / Interfaces)     │
│   • Use Cases (Single responsibility business actions) │
└───────────────────────────▲────────────────────────────┘
                            │
┌───────────────────────────┴────────────────────────────┐
│                       DATA LAYER                       │
│   • Models (Entities + JSON/Drift data mapping)        │
│   • Data Sources (Drift SQLite DB, SharedPreferences)  │
│   • Repository Implementations (Contract realization)  │
└────────────────────────────────────────────────────────┘
```

### Dependency Inversion & Composition Root
- High-level domain logic does not know about databases, Bluetooth APIs, or UI frameworks.
- Dependencies are wired in [lib/core/di/injection_container.dart](file:///d:/Flutter/billx/lib/core/di/injection_container.dart).
- Mock data sources can be toggled with local database storage seamlessly for testing.

---

## 4. Project Directory & File Structure

```
billx/
├── android/                        # Android native project & Gradle config
│   ├── app/
│   │   ├── build.gradle.kts        # Android build, compileSdk 37, package: com.salesmarker.in
│   │   └── src/main/
│   │       └── AndroidManifest.xml # Permissions (Bluetooth, Camera, Photos, Storage)
├── assets/                         # Static assets, fonts, icons (if added)
├── ios/                            # iOS native project & CocoaPods config
│   └── Runner/
│       └── Info.plist              # iOS usage descriptions, URL schemes, document sharing
├── lib/                            # Main application source code
│   ├── main.dart                   # Application bootstrap, MultiBlocProvider, entry point
│   ├── core/                       # Shared infrastructure & utilities
│   │   ├── constants/              # AppColors, AppDimensions, AppTextStyles
│   │   ├── database/               # Drift ORM schema (AppDatabase, tables, DAOs)
│   │   ├── di/                     # Dependency Injection Container (Service Locator)
│   │   ├── responsive/             # ResponsiveLayout, ResponsiveScaler, ScreenSize
│   │   ├── services/               # ThermalPrinterService, AppPermissionService, ImagePickerService
│   │   ├── theme/                  # AppTheme light theme definition
│   │   ├── utils/                  # CurrencyFormatter and helper methods
│   │   └── widgets/                # CommonAppBar and shared UI components
│   └── features/                   # Clean Architecture feature modules
│       ├── account/                # Profile, business setup, onboarding, settings, layouts
│       ├── billing/                # Invoice history, status filtering, sort & search
│       ├── dashboard/              # Metrics, charts, navigation shell, dues
│       ├── invoice_preview/        # Invoice view, PDF generator, WhatsApp & image sharing
│       ├── parties/                # Customers & vendors, balance ledgers, party details
│       ├── products/               # Product catalog, stock adjustments, inventory valuation
│       ├── quick_bill/             # Counter POS, category grid, cart management, discounts
│       └── search/                 # Global cross-catalog search page
├── test/                           # 69 unit, widget, and integration test suites
├── pubspec.yaml                    # Flutter dependencies & project specifications
└── PROJECT_CONTEXT.md              # Complete project context documentation
```

---

## 5. Core Layer (`lib/core`)

### Database & Storage (Drift SQLite)
**File:** [lib/core/database/app_database.dart](file:///d:/Flutter/billx/lib/core/database/app_database.dart)

BillX uses **Drift** (formerly Moor) to provide a type-safe, reactive SQLite database stored locally on the client (`billx_database`).

#### Defined Tables:
1. **`Products` (`ProductEntry`)**:
   - `id` (Text, Primary Key)
   - `name` (Text)
   - `price` (Real)
   - `unit` (Text, default `'piece'`)
   - `stockQuantity` (Integer, default `0`)
   - `category` (Text, default `'General'`)
   - `gstRate` (Real, default `18.0`)

2. **`Parties` (`PartyEntry`)**:
   - `id` (Text, Primary Key)
   - `name` (Text)
   - `phoneNumber` (Text)
   - `initials` (Text)
   - `balance` (Real, default `0.0`)
   - `status` (Text, default `'settled'`)
   - `businessAddress`, `gstin`, `email`, `pinCode`, `paymentTerms` (Nullable Text)

3. **`Invoices` (`InvoiceEntry`)**:
   - `id` (Text, Primary Key)
   - `clientName` (Text)
   - `invoiceNumber` (Text)
   - `invoiceDate` (DateTime)
   - `amount` (Real)
   - `status` (Text, default `'paid'`)

Each table exposes both one-shot `Future` query operations and live Dart `Stream` watchers (e.g., `watchAllProducts()`).

---

### Dependency Injection (`InjectionContainer`)
**File:** [lib/core/di/injection_container.dart](file:///d:/Flutter/billx/lib/core/di/injection_container.dart)

Acts as the dependency composition root for the application. It creates and wires all:
- Data sources (Mock and SQLite-backed).
- Repositories (`DashboardRepository`, `BillingRepository`, `QuickBillRepository`, `InvoicePreviewRepository`, `ProductsRepository`, `PartiesRepository`, `AccountRepository`).
- Domain Use Cases (e.g., `GetDashboardDataUseCase`, `DownloadInvoicePdfUseCase`, `UpdateProductQuantityUseCase`, etc.).
- BLoC factory instantiations with automatic lifecycle event triggers.

---

### Services & Hardware Integrations

#### 1. Thermal Printer Service
**File:** [lib/core/services/thermal_printer_service.dart](file:///d:/Flutter/billx/lib/core/services/thermal_printer_service.dart)
- Manages connection lifecycle with Bluetooth POS printers.
- Background watchdog timer runs every 6 seconds to automatically attempt reconnection when in range.
- Implements `WidgetsBindingObserver` to auto-reconnect on `AppLifecycleState.resumed` and pause while app is in background.
- Converts cart and invoice entities into standard ESC/POS command byte sequences for 58mm and 80mm printers.

#### 2. App Permission Service
**File:** [lib/core/services/app_permission_service.dart](file:///d:/Flutter/billx/lib/core/services/app_permission_service.dart)
- Centralized permission manager for Camera, Photo Library, and Storage.
- Features a first-launch modal dialog informing users why permissions are needed before OS prompts are triggered.
- Handles Android 13+ granular media permissions (`READ_MEDIA_IMAGES`) as well as Android 12 and below storage permissions.
- Direct redirection to app system settings for permanently denied permissions.

#### 3. Image Picker Service
**File:** [lib/core/services/image_picker_service.dart](file:///d:/Flutter/billx/lib/core/services/image_picker_service.dart)
- Wraps `image_picker` to capture store logos and user avatars via camera or gallery.

---

### Responsive Engine & Design System

#### Responsive Layout & Breakpoints
- **Breakpoints** ([lib/core/responsive/screen_size.dart](file:///d:/Flutter/billx/lib/core/responsive/screen_size.dart)):
  - **Mobile:** `< 600px`
  - **Tablet:** `600px - 1024px`
  - **Desktop:** `> 1024px`
- **`ResponsiveLayout` Widget** ([lib/core/responsive/responsive_layout.dart](file:///d:/Flutter/billx/lib/core/responsive/responsive_layout.dart)): Declarative builder that dynamically swaps between `mobile`, `tablet`, and `desktop` widget trees based on layout constraints.
- **`ResponsiveScaler`**: Dynamic typography and padding scaler providing proportional sizing across screen densities.

#### Design Tokens & Theme
- **`AppColors`** ([lib/core/constants/app_colors.dart](file:///d:/Flutter/billx/lib/core/constants/app_colors.dart)):
  - Primary Blue: `#0F3E99`
  - Primary Blue Light: `#EEF4FF`
  - Action Amber: `#FFB703`
  - Background: `#FFFFFF`
  - Scaffold Background: `#F8FAFC`
  - Success Green: `#16A34A`
  - Danger Red: `#DC2626`
  - Neutral Borders: `#E2E8F0`
- **`AppTheme`** ([lib/core/theme/app_theme.dart](file:///d:/Flutter/billx/lib/core/theme/app_theme.dart)): Pre-configured light theme integrating Google Fonts (Inter), custom button shapes, card borders, and input decorations.

---

## 6. Features Deep Dive (`lib/features`)

### 1. Dashboard & Analytics (`dashboard`)
- **Shell Navigation:** [lib/features/dashboard/presentation/pages/main_navigation_shell.dart](file:///d:/Flutter/billx/lib/features/dashboard/presentation/pages/main_navigation_shell.dart) hosts the primary navigation dock. On mobile devices, it displays a 5-item bottom dock with an elevated amber "Create Bill" action button. On tablets and desktops, it displays a collapsible `NavigationRail`.
- **Pages:**
  - `DashboardPage`: Daily/weekly sales totals, invoice count, average ticket size, recent transaction feed, and sync status pill.
  - `SalesReportPage`: In-depth breakdown of revenue trends, tax liability, and payment method distribution.
  - `PendingDuesPage`: Quick summary of all unpaid receivables.
  - `ReceivedPaymentsPage`: Ledger of recently settled invoices.
- **BLoC:** `DashboardBloc` handles `LoadDashboardDataEvent` and `TriggerSyncEvent`.

### 2. Quick Counter Billing (`quick_bill`)
- **Pages:**
  - `AddProductsPage`: Product selector categorized with chips (All, Grocery, Snacks, Beverages, Household).
  - `QuickCounterBillPage`: Full POS checkout screen with real-time cart modification, customer tagger, and payment method toggles.
  - `BillDiscountPage` & `DiscountedBillPage`: Modal and view for applying flat or percentage discounts.
  - `PaymentCollectedPage`: Success screen showing change due, transaction ID, and instant print/share actions.
  - `OfflinePage`: Offline mode indicator.
  - `ChangesNotSavedPage`: Unsaved cart discard guard dialog.
- **BLoC:** `QuickBillBloc` manages `QuickBillDraft` state, quantity increments, discount recalculations, customer attachment, and draft caching.

### 3. Billing History & Records (`billing`)
- **Pages:**
  - `BillingPage`: Main billing log displaying list of recent invoices grouped by date with status indicators (`PAID`, `PENDING`, `OVERDUE`).
  - `BillFiltersPage` & `FilteredBillingPage`: Advanced filtering by date range, payment status, amount range, and payment method.
  - `EmptyBillingPage`: Zero-state illustration and prompt when no invoices match criteria.
- **BLoC:** `BillingBloc` provides search, filtering, and sorting capabilities across the invoice repository.

### 4. Invoice Preview, PDF & Sharing (`invoice_preview`)
- **Service:** [lib/features/invoice_preview/data/services/invoice_pdf_service.dart](file:///d:/Flutter/billx/lib/features/invoice_preview/data/services/invoice_pdf_service.dart) provides over 1,500 lines of document creation and sharing logic:
  - Genuine PDF generation using `pdf` & `pdf/widgets`.
  - Classic, Compact, and Modern Branded layout support.
  - Image rendering using Flutter's native `Canvas` API for direct PNG generation without browser or HTML dependencies.
  - Multi-channel sharing: WhatsApp, Email, and System Share Sheet.
  - Direct file saving to device Downloads / Documents folders.
- **Pages:**
  - `InvoicePreviewPage`: Primary preview screen with toggleable template switchers.
  - `InvoiceDetailsPage`: Full detail view of line items, taxes, notes, and payment status.
  - `RecordPaymentPage`, `RemainingPaymentPage`, `OverduePaymentPage`: Payment entry workflows for settling pending or partially paid invoices.
  - `SendReminderPage` & `OverdueReminderPage`: Quick payment reminder generator with pre-formatted WhatsApp and SMS templates.
  - `ShareDocumentPage` & `DownloadDocumentPage`: Modal sheets for selecting output formats (PDF vs Image) and share targets.

### 5. Products & Inventory Management (`products`)
- **Pages:**
  - `ProductsPage`: Product inventory listing with search, category filtering, stock count badges, and valuation metrics.
  - `ProductDetailsPage` & `ItemDetailsPage`: Detailed view of product specifications, pricing, stock levels, and transaction history.
  - `AddProductPage` & `EditProductPage`: Creation and editing forms for product information, GST rate, unit type, and opening stock.
  - `AdjustStockPage` & `StockUpdatedPage`: Quick stock adjustments (increase / decrease stock with reason logging).
  - `DeleteProductPage`: Confirmation modal for product removal.
  - `EmptyProductsPage`: Initial state for catalogs without items.
- **BLoC:** `ProductsBloc` handles catalog queries, item additions, updates, stock adjustments, and inventory deletions.

### 6. Parties & Customer Ledger (`parties`)
- **Pages:**
  - `PartiesPage`: Customer and vendor directory displaying net receivables, net payables, and contact cards.
  - `PartyDetailsPage`: Comprehensive profile of a party including total transactions, pending balance, contact info, and transaction list.
  - `AddPartyPage` & `EditPartyPage`: Contact creation and editing forms.
  - `DeletePartyPage`: Party deletion confirmation.
  - `SelectPartyPage`: Bottom sheet / modal to select a party during billing.
  - `EmptyPartiesPage`: Zero-state placeholder for empty party lists.
- **BLoC:** `PartiesBloc` manages customer/vendor state, balance calculations, additions, and deletions.

### 7. Account, Authentication & Settings (`account`)
- **App Startup Flow:** [lib/features/account/presentation/widgets/app_startup_gate.dart](file:///d:/Flutter/billx/lib/features/account/presentation/widgets/app_startup_gate.dart) controls the initial entry point. If the user is unauthenticated, they are routed to `WelcomePage`; otherwise, they enter `MainNavigationShell`.
- **Onboarding & Auth Pages:**
  - `WelcomePage`, `SignInPage`, `VerifyOtpPage`: Mobile number OTP verification flow.
  - `BusinessSetupPage`, `SelectBusinessTypePage`, `BusinessTaxLocationPage`: Business categorization and tax onboarding.
  - `SelectPrintingModePage`: Initial selection between standard invoice, thermal printing, or hybrid mode.
  - `SetupCompletePage`: Confirmation screen transitioning the merchant into the app.
- **Settings & Preferences Pages:**
  - `AccountPage`: Profile dashboard and settings menu hub.
  - `EditProfilePage`, `ChooseImagePage`, `MyLogoPage`, `RemoveLogoPage`, `LogoRemovedPage`: Merchant store logo and personal avatar management.
  - `PaymentDetailsPage`, `UpiDetailsPage`, `BankAccountPage`: Merchant payment methods, UPI ID, and bank account details for invoice footers.
  - `InvoiceSettingsPage`, `SelectInvoiceLayoutPage`, `CustomizeDesignPage`: Invoice layout customization (Classic, Compact, Modern Branded).
  - `ThermalPrinterSettingsPage`: Bluetooth pairing, discovery, paper width selection (58mm vs 80mm), auto-reconnect toggle, and test receipt printing.
  - `BackupAndExportPage`, `ExportDataPage`, `ExportPreparedPage`: CSV / JSON export of catalog, transactions, and customers.
  - `SecurityPage`, `ChangePinPage`: App lock and security PIN settings.
  - `LanguageRegionPage`, `NotificationsPage`: Regional preferences.
  - `HelpSupportPage`, `HelpArticlePage`, `SupportRequestPage`, `SupportRequestSubmittedPage`: Integrated customer support system.
  - `CreateQuotePage`, `QuoteGenerationPage`, `QuotePreviewPage`: Quotation and estimate creation workflows.
  - `ConfirmLogoutPage`: Logout confirmation sheet.
- **BLoC:** `AccountBloc` manages authentication state, profile updates, and persistent onboarding preferences.

### 8. Search Module (`search`)
- **Page:** [lib/features/search/presentation/pages/search_page.dart](file:///d:/Flutter/billx/lib/features/search/presentation/pages/search_page.dart)
- Unified search index allowing immediate filtering across products, customers, and invoice numbers.

---

## 7. State Management (BLoC Matrix)

All state management is implemented using `flutter_bloc` with `Equatable` states:

| BLoC Class | Primary Events | State Hierarchy |
|---|---|---|
| **`AccountBloc`** | `CheckAuthStatusEvent`, `SetAuthStatusEvent`, `UpdateUserProfileEvent`, `LogoutEvent`, `SaveOnboardingPreferencesEvent` | `AccountInitialState`, `AccountLoadingState`, `AccountLoadedState`, `AccountUnauthenticatedState`, `AccountLoggedOutState`, `AccountErrorState` |
| **`DashboardBloc`** | `LoadDashboardDataEvent`, `TriggerSyncEvent` | `DashboardInitialState`, `DashboardLoadingState`, `DashboardLoadedState`, `DashboardErrorState` |
| **`BillingBloc`** | `LoadBillingDataEvent`, `SearchInvoicesEvent`, `FilterInvoicesByStatusEvent`, `SortInvoicesEvent` | `BillingInitialState`, `BillingLoadingState`, `BillingLoadedState`, `BillingErrorState` |
| **`QuickBillBloc`** | `LoadQuickBillEvent`, `UpdatePaymentMethodEvent`, `UpdateProductQuantityEvent`, `SaveBillDraftEvent`, `RepeatLastSaleEvent` | `QuickBillInitialState`, `QuickBillLoadingState`, `QuickBillLoadedState`, `QuickBillErrorState` |
| **`InvoicePreviewBloc`** | `LoadInvoicePreviewEvent`, `DownloadInvoicePdfEvent`, `ShareInvoiceEvent` | `InvoicePreviewInitialState`, `InvoicePreviewLoadingState`, `InvoicePreviewLoadedState`, `InvoicePreviewErrorState` |
| **`ProductsBloc`** | `LoadProductsEvent`, `UpdateProductEvent`, `DeleteProductEvent` | `ProductsInitialState`, `ProductsLoadingState`, `ProductsLoadedState`, `ProductsErrorState` |
| **`PartiesBloc`** | `LoadPartiesEvent`, `AddPartyEvent`, `DeletePartyEvent` | `PartiesInitialState`, `PartiesLoadingState`, `PartiesLoadedState`, `PartiesErrorState` |

---

## 8. Hardware & Platform Integrations

### ESC/POS Thermal Printing
- **Supported Connection Types:** Bluetooth RFCOMM / SPP.
- **Protocols Supported:** ESC/POS standard text, double-width/double-height headers, bold emphasis, horizontal alignment, line dividers, and paper cut (`GS V 66 0`).
- **Paper Sizes:**
  - `PaperSize.mm58`: 32 columns character width.
  - `PaperSize.mm80`: 48 columns character width.
- **Hardware Auto-Recovery:** The `ThermalPrinterService` detects connection drops and automatically retries connection when the printer is back in Bluetooth range without requiring app restarts.

### PDF Generation & Canvas Image Export
- Built-in PDF renderer (`InvoicePdfService`) compiles genuine vector PDFs with Helvetica font embedding.
- To handle cases where recipients cannot open PDF files, BillX implements an in-memory `Canvas` painter that renders the exact invoice layout directly to a high-density PNG file (`generateInvoiceImageBytes`).

### Direct WhatsApp & Email Dispatch
- **WhatsApp Integration:** Uses `whatsapp_share_plus` to send PDF or PNG files directly to a customer's WhatsApp contact number. If the app is not installed, it falls back gracefully to `https://wa.me/{phone}?text={message}`.
- **Email Integration:** Uses `flutter_email_sender` to construct an email with attachments. If the native mail client lacks support, it falls back to a formatted `mailto:` URL.

### Permission Handling & Device APIs
- Camera (`Permission.camera`): Photo captures of paper bills, merchant logos, and profile images.
- Photos / Gallery (`Permission.photos` & `READ_MEDIA_IMAGES`): Document image imports and saved PDF exports.
- Bluetooth (`BLUETOOTH_CONNECT`, `BLUETOOTH_SCAN`): POS printer discovery and communication.
- Storage: Saved file output to `/storage/emulated/0/Download` on Android and iOS Files app sharing (`UIFileSharingEnabled`).

---

## 9. Platform Configurations

### Android Setup
- **App Package / Namespace:** `com.salesmarker.in`
- **Build Tooling:** Kotlin DSL (`android/app/build.gradle.kts`), Java 17, `compileSdk = 37`, target SDK 34+.
- **Firebase:** Integrated via Firebase BoM `34.19.0` with `firebase-analytics`.
- **Permissions Declared in `AndroidManifest.xml`:**
  - `android.permission.CAMERA`
  - `android.permission.READ_MEDIA_IMAGES`
  - `android.permission.READ_EXTERNAL_STORAGE` (maxSdkVersion 32)
  - `android.permission.WRITE_EXTERNAL_STORAGE` (maxSdkVersion 29)
  - `android.permission.BLUETOOTH`, `BLUETOOTH_ADMIN`
  - `android.permission.BLUETOOTH_SCAN` (with `usesPermissionFlags="neverForLocation"`)
  - `android.permission.BLUETOOTH_CONNECT`
  - `android.permission.ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` (maxSdkVersion 30)

### iOS Setup
- **Configured in `ios/Runner/Info.plist`:**
  - `CFBundleDisplayName`: BillX
  - `NSBluetoothAlwaysUsageDescription` & `NSBluetoothPeripheralUsageDescription`: For Bluetooth thermal POS printing.
  - `NSCameraUsageDescription`: For capturing store logos and receipt photos.
  - `NSPhotoLibraryUsageDescription` & `NSPhotoLibraryAddUsageDescription`: For photo gallery access and invoice image exports.
  - `UIFileSharingEnabled`: `true` (enables files saved by BillX to be accessible in the iOS Files app).
  - `LSSupportsOpeningDocumentsInPlace`: `true`
  - `LSApplicationQueriesSchemes`: Includes `whatsapp` and `mailto`.

---

## 10. Testing Suite & Quality Assurance

BillX includes a robust suite of **69 test files** located in the `test/` directory.

### Key Test Categories:
1. **BLoC Unit Tests:**
   - `account_bloc_test.dart`, `billing_bloc_test.dart`, `dashboard_bloc_test.dart`, `quick_bill_bloc_test.dart`, `invoice_preview_bloc_test.dart`, `products_bloc_test.dart`, `parties_bloc_test.dart`.
2. **Database & Storage Tests:**
   - `app_database_test.dart`: In-memory SQLite CRUD tests covering product entries, party records, and invoice creation.
   - `onboarding_preferences_test.dart`: SharedPreferences serialization and default configuration integrity.
3. **Hardware & Service Tests:**
   - `thermal_printer_auto_reconnect_test.dart`: Lifecycle observer triggers and auto-reconnection timing.
   - `share_document_whatsapp_test.dart`: WhatsApp formatting and fallback mechanisms.
4. **Widget & Flow Tests:**
   - `app_startup_gate_test.dart`: Authentication gating and splash screen transitions.
   - `quick_bill_categories_flow_test.dart`: Counter POS product filtering and cart calculations.
   - `invoice_layout_selection_flow_test.dart`: Classic, Compact, and Modern Branded switching.
   - `responsive_layout_test.dart`: Tablet and desktop breakpoint verifications.
   - Individual page tests for all major feature views.

---

## 11. Developer Guide & Common Workflows

### 1. Running the Project
```bash
# Get dependencies
flutter pub get

# Generate Drift database code (if modifying app_database.dart)
dart run build_runner build --delete-conflicting-outputs

# Run on connected device or emulator
flutter run

# Run full test suite
flutter test
```

### 2. Adding a New Feature
1. **Domain Layer:** Define the entity in `lib/features/<feature>/domain/entities/`, declare the repository interface in `domain/repositories/`, and create specific use cases in `domain/usecases/`.
2. **Data Layer:** Create data models extending entities in `data/models/`, implement data sources in `data/datasources/`, and fulfill repository contracts in `data/repositories/`.
3. **Presentation Layer:** Create the feature's BLoC (`bloc/`, `event.dart`, `state.dart`), pages in `presentation/pages/`, and widgets in `presentation/widgets/`.
4. **Dependency Injection:** Register the data sources, repository implementations, use cases, and BLoC factory inside [lib/core/di/injection_container.dart](file:///d:/Flutter/billx/lib/core/di/injection_container.dart).
5. **App Injection:** Add the new BLoC provider to `MultiBlocProvider` in [lib/main.dart](file:///d:/Flutter/billx/lib/main.dart).
6. **Tests:** Write unit tests for the BLoC and widget tests for the new pages in `test/`.

### 3. Modifying the Local Database Schema
1. Open [lib/core/database/app_database.dart](file:///d:/Flutter/billx/lib/core/database/app_database.dart).
2. Add new columns or tables using Drift table definitions.
3. Increment `schemaVersion` if modifying an existing schema.
4. Run `dart run build_runner build --delete-conflicting-outputs` to regenerate `app_database.g.dart`.
