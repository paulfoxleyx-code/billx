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

---

## Phase B Decisions — Barcode Generation & Label Printing

### 9. In-House Counter Generation (`DocumentSeries`) & Manufacturer Range Isolation
- **Decision:** Allocate in-house product barcodes inside a single SQLite transaction from `DocumentSeries(series: 'barcode', financialYear: '')` (no annual financial-year reset), formatting Code 128 as `<prefix><6-digit counter>` (clamped to `<= 12` characters for 58 mm paper) and EAN-13 strictly inside the GS1 `20-29` in-house range (`"2" + 11-digit counter + GS1 check digit`), skipping any code already held by an active non-archived, non-deleted product. Typed manufacturer barcodes (EAN-13, UPC-A, EAN-8, Code 128) are validated and stored with their detected symbology rather than regenerated.
- **Sync Caveat:** Single-device local counters do not coordinate across multiple offline devices. When multi-device sync is introduced, `barcode` allocation must switch to a device prefix or server-assigned counter range.

### 10. Thermal Printer Label Commands & Future Label Printer Drivers
- **Decision:** Emit native ESC/POS barcode/QR commands via `esc_pos_utils_plus` (`GS k` with `{B` Code-Set B prefix for Code 128, plus `qrcode`) and transliterate ₹ to `Rs.` for Latin-1 safe thermal headers, with automatic fallback to monochrome `generator.imageRaster` (`GS v 0`) for printers whose firmware ignores native 1D barcode commands.
- **Future Work:** Dedicated TSPL/ZPL thermal label printer drivers are deferred beyond ESC/POS roll printers.

### 11. Bundled Unicode PDF Fonts (`NotoSans`) & Route-Scoped Label BLoC
- **Decision:** Bundle static `NotoSans-Regular.ttf` and `NotoSans-Bold.ttf` under `assets/fonts/` (loaded once via `PdfFontLoader`) so `₹` currency prices render cleanly inside sticker and A4 3x8 PDF sheets without remote font fetches. Keep `BarcodeLabelsBloc` factory-provided at the `BarcodeLabelsPage` route level rather than adding it to the global `MultiBlocProvider`.


---

## Phase 3 Decisions — Onboarding, Auth Flow & PIN Security

### 12. Enum-Based Monotonic Onboarding Progression (`OnboardingStep`)
- **Decision:** Replace free-text onboarding step keys with the strongly typed `OnboardingStep` enum (`businessType`, `printingMode`, `businessSetup`, `locationTax`, `setupComplete`, `completed`), accepting legacy snake_case aliases on read while enforcing monotonic progression (`!allowDowngrade`) so earlier steps never overwrite later progress or completed onboarding state.
- **Rationale:** Prevents silent routing regressions caused by typos or partial step updates across cold restarts.

### 13. Post-OTP Account Isolation vs. Same-Phone Re-Login
- **Decision:** In `OnboardingNavigator.completeAuthenticatedSignIn`, compare normalized mobile digits against the previously authenticated phone on device. Re-authenticating with the same number retains local store profile, SQLite catalogue/invoices, and onboarding progress (resuming cleanly at the saved step or `MainNavigationShell`). Switching to a different phone number resets onboarding preferences/step, clears `UserProfile` store identity fields, clears SQLite business data (`AppDatabase.clearAllBusinessData`), and wipes the prior device PIN (`PinStorageService.clearAll`) before starting fresh onboarding.
- **Rationale:** Same-number sessions avoid accidental data loss after temporary logouts, while cross-account switches prevent leaking one merchant's catalogue, ledger, or PIN to another user on the same device.

### 14. Release-Build Offline Auth & `DEMO_AUTH` Gating (`AuthConfig`)
- **Decision:** Gate demo OTP acceptance (`123456` shortcut and pre-filled OTP banner) behind `kDebugMode && --dart-define=DEMO_AUTH=true`. In release builds without a configured auth backend (`--dart-define=HAS_BACKEND_AUTH=false`, default), `SignInPage` validates the mobile number and continues offline cleanly without sending users to a dead fake-OTP screen, while `VerifyOtpPage` disables verification if reached directly and rejects hardcoded test codes.
- **Rationale:** Guarantees no hardcoded `123456` backdoor can ship in production binaries while keeping debug/local testing ergonomic when opted in.

### 15. Local App PIN Hashing, Exponential Lockout & `local_auth` Biometrics
- **Decision:** Store the 4-digit app lock PIN inside `flutter_secure_storage` (Android Keystore / iOS Keychain) using salted PBKDF2-HMAC-SHA256 (`PinHasher`, 50,000 iterations, 16-byte `Random.secure()` salt, constant-time comparison) rather than plaintext preferences. Enforce a 5-attempt lockout with exponential backoff (`30s` doubling up to `300s`), block even valid PINs during cooldown, provide optional `local_auth` biometric unlock on `SecurityPage` / `PinLockPage`, and replace the dishonest `Forgot PIN?` SMS claim with an accurate local-reset explanation.
- **Rationale:** Protects local financial data at rest and against brute-force attempts without claiming non-existent server SMS PIN recovery.


---

## Phase 4 Decisions — Backup, Restore & Local Data Exposure

### 16. Application Support Database Storage & OS Exposure Hardening
- **Decision:** Configure `driftDatabase` with `DriftNativeOptions(databaseDirectory: DatabaseStorageMigrator.prepareDefaultDirectory)` so `billx_database.sqlite` resides in `getApplicationSupportDirectory()` instead of `Documents`, performing an idempotent one-time staging move of legacy `.sqlite`, `-wal`, and `-shm` files if present. Set iOS `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` to `false`, drop `getApplicationDocumentsDirectory()` fallback from PDF downloads (`InvoicePdfService.downloadInvoicePdf`), and set Android `android:allowBackup="false"` with explicit `backup_rules.xml` and `data_extraction_rules.xml` excluding databases, preferences, and files.
- **Rationale:** Prevents merchant ledgers and financial SQLite databases from appearing in iOS Files or leaking through unencrypted cloud/ADB auto-backups.

### 17. Self-Contained `.zip` Backup Format, Verified Restore & Pre-Restore Safety Snapshot
- **Decision:** Implement `BackupService` over a pure-Dart PKZIP + deflate codec (`ZipArchive`) without adding extra dependencies outside the branch allow-list (`file_picker` / `archive` avoided). Backups bundle `database/billx_database.sqlite` via `VACUUM INTO`, non-secret `billx_*` preferences in `settings/settings.json`, any existing store logo under `assets/`, and a SHA-256 checksummed `manifest.json` (`appVersion`, `schemaVersion`, `entries`, `checksum`). Hardware-bound PIN secrets in `flutter_secure_storage` are intentionally excluded. Restore validates CRC-32, SHA-256 digests, schema bounds, and `PRAGMA quick_check` in temporary staging, runs Drift schema migrations on older backups (e.g., `v1 -> v2`), creates a `pre_restore_*.zip` safety snapshot first, and rolls back from that snapshot if live swap fails.
- **Rationale:** Guarantees atomic consistency in WAL mode, protects live merchant records against partial/corrupted imports, and preserves backward compatibility across schema upgrades.

### 18. Optional SQLCipher Database Encryption (Deferred Beyond Branch Allow-List)
- **Decision:** Defer swapping `sqlite3_flutter_libs` for `sqlcipher_flutter_libs` (Phase 4 Item 3, marked optional). When scheduled on a dedicated native security pass, generate a 256-bit DB key in `flutter_secure_storage` (Keystore/Keychain) and run a one-time `sqlcipher_export()` migration for pre-existing plaintext databases tested on physical Android/iOS targets.
- **Rationale:** Keeps dependencies within the branch allow-list (`barcode_widget`, `flutter_secure_storage`, `local_auth`) and avoids shipping untested native SQLCipher library swaps without device verification.


---

## Phase 5 Decisions — Compile-Time Feature Gates & Honest Surface Boundaries

### 19. Compile-Time Flags Forced OFF in Release (`FeatureFlags`)
- **Decision:** Introduce `FeatureFlags` backed by `--dart-define` booleans (`ENABLE_SYNC`, `ENABLE_AI_ASSISTANT`, `ENABLE_USB_PRINTING`, `ENABLE_DEMO_DATA`), defaulting all four to `false` and forcing all four strictly to `false` whenever `isReleaseBuild` (`!kDebugMode`) is true. All `*MockDataSource.enableDemo*` toggles and debug fallback catalogs respect `FeatureFlags.isReleaseBuild` and `FeatureFlags.enableDemoData`.
- **Rationale:** Guarantees unfinished capabilities and synthetic sample catalogs cannot ship enabled in release binaries even if misconfigured.

### 20. Gated Sync, AI Vision, USB POS Printing & VAT Invoice Wording
- **Decision:**
  - **Sync:** Hide `SyncStatusCard` on `DashboardPage` and make `DashboardBloc._onTriggerSync` a no-op when `!FeatureFlags.enableSync`, updating `AppSettingsPage`'s `Backup & export` subtitle to reflect local backups. Planned Sync page contract: Free tier shows local on-device records summary in a sheet; Pro tier shows the pending sync queue list once backend sync is implemented.
  - **AI Vision:** Guard `AiVisionRepositoryImpl.processVisionAndPrompt` (throws `UnsupportedError` when `!FeatureFlags.enableAiAssistant`), hide `AiAssistantBannerCard`, `'AI & Automation'` settings, and `AddProductPage` AI shortcut, and render an unavailable screen if `AiVisionPromptPage` is opened directly. Production AI Vision must route through an authenticated backend proxy or Firebase AI Logic with App Check—never with an embedded client API key.
  - **USB Printing:** Gate the `usb` ('USB / Network POS') option and `/ USB` claims in `SelectPrintingModePage`, `ThermalPrinterSettingsPage`, `BillingType.thermal.description`, `BusinessSetupPage`, `MyLogoPage`, `AppSettingsPage`, and `PaymentCollectedPage` behind `FeatureFlags.enableUsbPrinting`, defaulting stored `'usb'` preferences safely to `'bluetooth'` while only `print_bluetooth_thermal` is implemented.
  - **Saudi Tax Copy:** Rename `'ZATCA VAT (15%)'` and `'ZATCA Tax Identification Number'` in `CountryTaxConfig` to `'VAT invoice (15%)'` and `'VAT invoice Tax Identification Number'` until ZATCA TLV/XML CSID compliance is implemented.
- **Rationale:** Prevents presenting simulated, offline-stubbed, or regulatory-unverified features as working production capabilities.


---

## Phase 6 Decisions — Tax Correctness, Offline Fonts & Platform Cleanup

### 21. Versioned Tax Catalog & India GST 2.0 Effective Date (Sep 22, 2025)
- **Decision:** Move tax rules out of UI code into versioned data (`assets/data/tax_rates_catalog.json` + `TaxRulesCatalog` + embedded pure-Dart fallback mirror). Per India's 56th GST Council reform notifications effective **22 September 2025** (`indiaGstReformDate`), new Indian invoices/products offer only the rationalized `[0%, 5%, 18%, 40%]` slabs, while retired `12%` and `28%` rates remain selectable strictly for pre-22-Sep-2025 / existing invoices (`isExistingInvoice: true`). US (`USD`) and Canada (`CAD`) use per-business custom sales/GST+HST rates persisted on `OnboardingPreferences.customTaxRate` via `BusinessTaxLocationPage` and `InvoiceSettingsPage`.
- **Rationale:** Keeps historic invoices immutable and legally accurate across tax regime reforms while avoiding hardcoded single-rate assumptions in destination-based US/Canadian tax jurisdictions.

### 22. Half-Up Minor-Unit Rounding & Intra/Inter-State GST Split Rule
- **Decision:** Centralize all tax math in `TaxCalculator` operating on integer minor units using symmetric **Half-Up** rounding (`roundHalfUp(num, denom) = (num + denom ~/ 2) ~/ denom`). Proportional bill-level discounts allocate line by line (`last line absorbs remainder`), inclusive pricing extracts taxable base via `roundHalfUp(afterDiscount * 10000, 10000 + rateBp)` so `subtotal - discount + tax == grandTotal` reconciles cleanly, and intra-state Indian supply splits GST via `cgst = taxTotal ~/ 2`, `sgst = taxTotal - cgst` so `CGST + SGST == taxTotal` holds to the exact paisa even on odd minor-unit tax totals (inter-state via seller state vs `Party.stateCode` / `placeOfSupply` assigns 100% to `IGST`).
- **Rationale:** Eliminates floating-point drift, guarantees deterministic totals across UI preview, Drift storage, PDF, and PNG Canvas, and documents the exact rounding convention for auditability.

### 23. Unified `InvoiceRenderModel` & Offline Bundled Fonts
- **Decision:** Set `GoogleFonts.config.allowRuntimeFetching = false;` at startup (`main.dart`) and bundle all static `Inter` (`Light`, `Regular`, `Medium`, `SemiBold`, `Bold`, `ExtraBold`), `NotoSans` (`Regular`, `Bold`), and `NotoSansArabic` (`Regular`, `Bold`) TTF assets in `assets/fonts/` and `pubspec.yaml`. Build one `InvoiceRenderModel` shared across `InvoicePdfService`'s PDF generator (`PdfFontLoader.loadTheme()` with `NotoSans` + `NotoSansArabic` `fontFallback`), PNG Canvas painter, WhatsApp caption, and email summary, using `Money.symbolFor` (`₹`, `AED `, `SAR `, `$`) instead of hardcoded `'Rs. '`.
- **Rationale:** Eliminates network font fetching at runtime, prevents missing glyph boxes (`₹` / Arabic) on any OS, and prevents divergence between PDF and Canvas image outputs.

### 24. Android System Photo Picker & Least-Privilege Manifest Permissions
- **Decision:** Remove `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, and `RECEIVE_BOOT_COMPLETED` (no scheduled alarms/notifications in `lib/`) from `android/app/src/main/AndroidManifest.xml`, cap legacy `BLUETOOTH` and `BLUETOOTH_ADMIN` at `android:maxSdkVersion="30"`, and update `AppPermissionService.requestPhotosPermission` + `ImagePickerService.pickImageFromGallery` to invoke the OS system Photo Picker directly without requesting broad Photos/Storage runtime permissions. Confirm `targetSdk` inherits `flutter.targetSdkVersion` (`36`, meeting Play Store API 35/36 requirements).
- **Rationale:** Satisfies Google Play Photo and Video Permissions policy (`Photo Picker`) and Android 12+ (`API 31+`) scoped Bluetooth permission requirements.

### 25. iOS BLE-Only Thermal Support, `sqlite3_flutter_libs` Removal & Mobile Platform Guards
- **Decision:** Confirm `print_bluetooth_thermal` on iOS uses `CoreBluetooth` (`CBCentralManager` BLE-only) and update `ThermalPrinterService` + `ThermalPrinterSettingsPage` to indicate BLE-only scanning and warn that generic Bluetooth Classic (`SPP`/`RFCOMM`) printers are unsupported on iOS. Remove the redundant direct `sqlite3_flutter_libs` dependency from `pubspec.yaml` (`sqlite3` resolves cleanly to `3.5.2`), restrict `firebase.json` and `DefaultFirebaseOptions` to `android` and `ios` (`web`, `windows`, `macos` removed), and add mobile-only guards around `Firebase.initializeApp`, `LocalNotificationService`, `FirebaseNotificationService`, `ThermalPrinterService`, `WhatsAppShare`, and `FlutterEmailSender`.
- **Rationale:** Prevents misleading printer pairing expectations on iOS and eliminates `MissingPluginException` crashes if invoked outside Android/iOS runtimes.


---

## Phase 7 Decisions — Continuous Integration (CI Only)

### 26. GitHub Actions CI Workflow & Pinned Toolchain
- **Decision:** Add `.github/workflows/ci.yml` targeting `push` (`main`, `dev`, `feature/**`) and `pull_request` (`main`, `dev`) with least-privilege `contents: read` permissions on `ubuntu-latest`, pinned Java 17 (`temurin`) and Flutter `3.47.1` (`stable`). The workflow executes `flutter pub get`, `dart format --output=none --set-exit-if-changed lib test`, `dart analyze`, `dart run build_runner build` + `git diff --exit-code`, `flutter test`, and `flutter build apk --debug`. Omit the removed `--delete-conflicting-outputs` flag from the CI workflow (deprecated/ignored in `build_runner 2.16.1`).
- **Rationale:** Ensures codegen freshness, formatting, static checks, automated tests, and Android buildability without adding unrequested release/signing or deployment automation (`CI only`).

### 27. Defer Repo-Wide `dart format` Sweep & Allow Cross-OS Golden Anti-Aliasing Tolerance
- **Decision:**
  1. Leave the 374 pre-existing/non-Dart-3.13-tall-style files un-reformatted in Phase 7 (while keeping newly modified/created Phase 7 Dart files `dart format`-clean) and propose running a dedicated mechanical `dart format lib test` commit before enforcing `dart format --set-exit-if-changed` as a required merge check.
  2. Configure `_CrossPlatformGoldenComparator` in `test/invoice_render_golden_test.dart` (`0%` exact byte/pixel match on Windows, `<= 2%` edge-pixel tolerance on non-Windows Linux/macOS Skia renderers).
- **Rationale:** Avoids mixing a 374-file formatting churn into the CI setup commit while ensuring Linux CI runners do not flake on Windows-vs-FreeType glyph rasterization anti-aliasing.

---

## Excel Backup & Restore Phase 0 Decisions

### 28. Reuse Audit Schema v2 Primary Keys & Existing UUID/Timestamp Columns
- **Decision:** Keep the existing `TextColumn id` primary keys across all 9 Drift tables (`Products`, `Parties`, `Invoices`, `InvoiceItems`, `Payments`, `StockMovements`, `Quotes`, `QuoteItems`, `DocumentSeries`) on `feature/audit-fixes-and-barcode` rather than migrating local PKs to integers. All 9 tables already include unique non-null `uuid`, `createdAt`, `updatedAt`, and nullable `deletedAt` columns (verified with `test/schema_v1_to_v2_migration_test.dart`), and `DatabaseStorageMigrator` already moves SQLite out of Documents into Application Support. Excel backups/restores will still cross-reference relations strictly by `uuid`.
- **Rationale:** Zero schema migration risk or churn against `feature/audit-fixes-and-barcode` while fulfilling every requirement for stable UUID relationships and Application Support DB isolation.

### 29. Persist Language Preference & Quotes UI Before Phase 1 Export
- **Decision:** Add `language` (default `'English'`) to `OnboardingPreferences` + `PreferencesLocalDataSourceImpl` (`billx_pref_language`), wire `LanguageRegionPage` to save via `AccountBloc`, and add `QuotesLocalDataSource` wired into `InjectionContainer.initProduction` + `QuoteGenerationPage` (using existing Drift `Quotes`, `QuoteItems`, and `DocumentSeries` `'QT'` counters). Leave secondary widget-only stubs outside the backup contract (`CustomizeDesignPage`, `NotificationsPage`, `RecordPaymentPage` UI wiring, and manual stock adjustment `StockMovements` logging) untouched in Phase 0.
- **Rationale:** Ensures every data category exported in Phase 1 (`Business.language` and `Quotes`/`QuoteItems` sheets) has real disk persistence without introducing unrelated scope creep.

---

## Excel Backup & Restore Phase 1 Decisions

### 30. Direct OOXML `.xlsx` Codec via Cached `archive` + `xml` + `image`
- **Decision:** Implement the `.xlsx` workbook writer and streaming SAX reader directly on top of the already-resolved, cached `archive` (`4.3.0`, MIT), `xml` (`7.0.1`, MIT), and `image` (`4.10.1`, MIT) packages rather than adding `excel_plus` (`2.29.3`, MIT), using `ZipArchive.encode` (native `ZLibCodec(raw: true)`) for fast `.xlsx` compression and `ZipDecoder` + `xml_events` streaming for memory-efficient verification/import.
- **Rationale:** `excel_plus` was not present in the local Pub cache and `pub.dev` downloads hit `CERTIFICATE_VERIFY_FAILED` in this environment; additionally, direct OOXML streaming avoids building hundreds of thousands of in-memory Excel cell DOM objects and reliably hits the `< 10 s` target for 10,000 invoices with items.

### 31. `.xlsx` Column & Cell Type Conventions (`*Minor` -> Major 2dp, FKs -> `*Uuid`, Text Safety)
- **Decision:** Omit local `id` PKs from table sheets and map every foreign key (`partyId`, `invoiceId`, `productId`, `quoteId`, `convertedInvoiceId`) to `<relation>Uuid` (`partyUuid`, `invoiceUuid`, `productUuid`, `quoteUuid`, `convertedInvoiceUuid`), including soft-deleted rows (`deletedAt` non-null). Export integer minor-unit money columns (`priceMinor`, `mrpMinor`, `balanceMinor`, `subtotalMinor`, `discountTotalMinor`, `taxTotalMinor`, `totalMinor`, `amountPaidMinor`, `unitPriceMinor`, `discountMinor`, `taxAmountMinor`, `lineTotalMinor`, `amountMinor`) as 2-decimal major currency numeric cells under major names (`price`, `mrp`, `balance`, `subtotal`, `discountTotal`, `taxTotal`, `total`, `amountPaid`, `unitPrice`, `discount`, `taxAmount`, `lineTotal`, `amount`) via a single shared `ExcelMoneyCodec`. Export calendar dates (`invoiceDate`, `dueDate`, `quoteDate`, `validUntil`) as Excel 1900 date serial numbers (`yyyy-mm-dd`), timestamps (`archivedAt`, `paidAt`, `createdAt`, `updatedAt`, `deletedAt`, `exportedAt`) as ISO-8601 UTC text, and all IDs, UUIDs, phone numbers, codes, barcodes, and user text strictly as text cells (`t="s"` with `@` format, never formulas).
- **Rationale:** Preserves leading zeros and neutralizes formula injection (e.g. `=SUM(1,1)`), keeps human-edited Excel workbooks consistent with 2-decimal money expectations, and ensures exact UUID-based relational round-trips.

---

## Excel Backup & Restore Phase 2 Decisions

### 32. `file_picker` (`^12.2.0`) with `FileType.any` + `"PK"` Fallback
- **Decision:** Add `file_picker: ^12.2.0` (MIT License, Dart `>=3.10.0 <4.0.0`, Flutter `>=3.38.0`, Android `ACTION_GET_CONTENT` with zero storage permissions, iOS deployment target `>=14.0`). Invoke `FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['xlsx'])` by default, and offer a `FileType.any` fallback (or automatic fallback when prompted/cancelled on restrictive OS pickers) that verifies the `.xlsx` extension and `"PK"` (`0x50 0x4B`) ZIP header before parsing.
- **Rationale:** `file_picker` 12.2.0 uses the modern static `FilePicker.pickFile` API, requires no storage permissions on Android or iOS, is cached locally, and gracefully handles OEM Android/iOS document pickers that grey out custom MIME/UTType `.xlsx` files.

### 33. Preserve Restored Business Profile Across Fresh-Install Sign-In
- **Decision:** Only treat sign-in in `OnboardingNavigator.completeAuthenticatedSignIn` as a cross-account switch (wiping local business data) when `getLastAuthenticatedPhone()` is already populated and differs from the newly verified phone number—never fall back to `profile.phoneNumber` when `lastAuthenticatedPhone` is empty. Additionally, resolve post-restore navigation using the exact same stored onboarding-state router as app startup (`OnboardingNavigator.resolveAppStartScreen`).
- **Rationale:** When a user reinstalls BillX, restores a `.xlsx` backup from `WelcomePage` (`lastAuthenticatedPhone` is `null`), and subsequently signs in (potentially with an updated/different phone number), falling back to `profile.phoneNumber` previously wiped the restored database and pushed the user back into onboarding.

---

## Excel Backup & Restore Phase 3 Decisions

### 34. Storage Plugin Spike: Local `packages/billx_storage` (`FlutterPlugin` via `applicationContext`) Over `media_store_plus` / `public_file_saver`
- **Decision:** Build the dedicated local Flutter plugin package `packages/billx_storage` (Kotlin `BillxStoragePlugin : FlutterPlugin`) rather than depending on `media_store_plus` or `public_file_saver`. Keep `WRITE_EXTERNAL_STORAGE` with `android:maxSdkVersion="28"` for legacy Android 7–9 because `android/app/build.gradle.kts` (`minSdk = flutter.minSdkVersion`) resolves to API `24` (`< 29`).
- **Rationale:**
  1. **Background engine / WorkManager safety:** `media_store_plus` retains a `lateinit var` `Activity` via `ActivityAware` and requires `MediaStore.ensureInitialized()` with an active Activity, throwing `UninitializedPropertyAccessException` when invoked from a headless background FlutterEngine (such as `workmanager` when the app has been swiped away). `public_file_saver` likewise targets save-only helpers (e.g. Downloads) and lacks owned-file listing/deletion primitives.
  2. **14-day retention & ownership isolation:** Implementing our own `FlutterPlugin` against `applicationContext.contentResolver` + `MediaStore.Files` (`Documents/BillX/`, filtered by `OWNER_PACKAGE_NAME`) and API 24–28 legacy `Environment.DIRECTORY_DOCUMENTS/BillX` provides foreground + headless-background `save`, `listOwned`, and `deleteOwned` in one place (`ActivityAware` is strictly optional for runtime API <= 28 permission requests only, never touched by background storage I/O).
  3. **Build environment offline constraint:** Neither `media_store_plus` nor `public_file_saver` is present in the local Pub cache, and direct `pub.dev` HTTPS downloads fail TLS validation (`CERTIFICATE_VERIFY_FAILED` / `SEC_E_UNTRUSTED_ROOT`) behind the local proxy; keeping `packages/billx_storage` as a local path plugin also keeps builds deterministic offline.

### 35. Android Auto Backup Exclusion (`android:allowBackup="false"` + Exclusions Retained)
- **Decision:** Keep `android:allowBackup="false"` in `android/app/src/main/AndroidManifest.xml` along with `<exclude domain="database/sharedpref/file" path="." />` in `backup_rules.xml` and `data_extraction_rules.xml`.
- **Rationale:** Ensures a single explicit Excel (`.xlsx`) backup and restore path across reinstalls/device transfers rather than silently restoring partial or stale SQLite/SharedPreferences state through Android Auto Backup alongside device-specific auth/PIN state.

### 36. iOS `Documents/BillX Backups` Sharing & App Deletion Trade-off
- **Decision:** Enable `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` (`true`) in `ios/Runner/Info.plist` so auto-saved `.xlsx` backups in `<AppDocuments>/BillX Backups` appear in the iOS Files app (`On My iPhone > Billx > BillX Backups`). Keep `billx_database.sqlite`, logos, and pre-restore snapshots strictly inside `Application Support` so no internal DB or private files are exposed.
- **Rationale:** Matches Apple's user-accessible Documents model while isolating internal database files. Because iOS removes an app's `Documents` container when the user deletes the app, users are surfaced a note/manual `"Save to..."` option (Files / iCloud Drive) for uninstall-proof storage.

---

## Excel Backup & Restore Phase 4 Decisions

### 37. `workmanager` `pub.dev` TLS Block & `BackupTaskScheduler` Drop-In Architecture
- **Decision:** Introduce the abstract `BackupTaskScheduler` interface, `WorkmanagerStubTaskScheduler` (default runtime adapter while offline/TLS-blocked), and top-level `@pragma('vm:entry-point') excelBackupBackgroundEntryPoint` / `runHeadlessScheduledBackupTask` in `lib/core/backup/excel/backup_scheduler.dart` rather than adding `workmanager` into `pubspec.yaml` while `pub.dev` is unreachable. Keep `android.permission.RECEIVE_BOOT_COMPLETED` absent until `workmanager` itself is linked.
- **Rationale:** Running `flutter pub add workmanager --dry-run` (both sandboxed and unsandboxed) fails with `Got TLS error trying to find package drift at https://pub.dev`, and neither `workmanager` nor `androidx.work` exists in local Pub/Gradle caches (`file:///C:/Users/Paul/AppData/Local/Pub/Cache`, `~/.gradle/caches`). Implementing the complete scheduling policy (`BackupSchedulePolicy`), cross-isolate lock (`BackupExecutionMutex`), headless fresh-`AppDatabase` + `prefs.reload()` + `BackupStorage` + `billx_backup_channel` failure-only alert isolate runner, app-start/resume catch-up, and pre-logout flow ensures full Phase 4 behavior is testable and ready; linking real OS wakeup requires only `flutter pub add workmanager` on a clean network and swapping `WorkmanagerStubTaskScheduler` to `Workmanager().registerOneOffTask(..., existingWorkPolicy: ExistingWorkPolicy.replace, constraints: Constraints(requiresStorageNotLow: true))`.

---

## Excel Backup & Restore Phase 5 Decisions

### 38. Replacing Fake `SyncStatusCard` UI With Compact `BackupActions` & Unconditional Dashboard Visibility
- **Decision:** Replace the fake offline-sales text (`All sales synced` / `N offline sales queued`) and fake `TriggerSyncEvent` / `"Syncing offline sales..."` tap action on `SyncStatusCard` with the reusable `BackupActions` widget (`compact` mode: one-line `"Last saved: ..."` / red `"Not saved yet"` plus `"Save to..."` and `"Upload to cloud"` icon buttons) under the title `"Excel Backup"`, opening `SyncPage` on card tap, and render `SyncStatusCard` unconditionally on `DashboardPage` instead of hiding it behind `FeatureFlags.enableSync`. Keep `FeatureFlags.enableSync` guarding legacy `DashboardBloc._onTriggerSync` cleanly until Phase 6 cloud upload ships.
- **Rationale:** Showing real device Excel backup status and direct manual save/sync navigation on Dashboard is no longer fake offline sync telemetry, so gating the card behind `ENABLE_SYNC=false` would hide both `BackupActions` and `SyncPage` from users. Passing `loadStatus` via `BackupStatusStore.revision` keeps Dashboard, `SyncPage`, and `Backup & Export` synchronized automatically.

---

## Excel Backup & Restore Phase 6 Decisions

### 39. Server-Free Cloud Backup Pipeline (`CloudBackupRepository` + `enableCloudUpload` + `AccountPlan.pro`)
- **Decision:** Default `InjectionContainer.cloudBackupRepository` to `NotConfiguredCloudBackupRepository` and gate `"Upload to cloud"` button visibility strictly behind `FeatureFlags.enableCloudUpload && AccountPlanProvider.current == AccountPlan.pro` (both forced `false`/`AccountPlan.free` in release builds), keeping HTTP dependencies (`dio`) out of `pubspec.yaml` and backend implementation deferred to [CLOUD_BACKUP_API.md](./CLOUD_BACKUP_API.md).
- **Rationale:** Matches server-enforced Pro authorization (`403` on backend) cleanly without exposing non-functional upload UI in release or Free accounts, while enabling full end-to-end debug UX testing via `FakeCloudBackupRepository` (copies `.xlsx` + `.meta.json` into a temp directory with progress & cancellation support).
