import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/backup_service.dart';
import '../backup/excel/auto_backup_settings.dart';
import '../backup/excel/backup_file_picker.dart';
import '../backup/excel/backup_manual_saver.dart';
import '../backup/excel/backup_mutex.dart';
import '../backup/excel/backup_scheduler.dart';
import '../backup/excel/backup_status.dart';
import '../backup/excel/backup_storage.dart';
import '../backup/excel/excel_backup_exporter.dart';
import '../backup/excel/excel_backup_importer.dart';
import '../../features/account/data/repositories/not_configured_cloud_backup_repository.dart';
import '../../features/account/domain/repositories/cloud_backup_repository.dart';
import '../../features/account/domain/usecases/save_excel_backup_usecase.dart';
import '../../features/account/domain/usecases/upload_backup_to_cloud_usecase.dart';
import '../database/app_database.dart';
import '../security/biometric_auth_service.dart';
import '../security/pin_storage_service.dart';
import '../../features/billing/data/datasources/billing_local_datasource.dart';
import '../../features/billing/data/datasources/billing_mock_datasource.dart';
import '../../features/billing/data/datasources/payment_history_datasource.dart';
import '../../features/billing/data/repositories/billing_repository_impl.dart';
import '../../features/billing/data/repositories/payment_history_repository_impl.dart';
import '../../features/billing/domain/repositories/billing_repository.dart';
import '../../features/billing/domain/repositories/payment_history_repository.dart';
import '../../features/billing/domain/usecases/get_billing_summary_usecase.dart';
import '../../features/billing/domain/usecases/get_invoices_usecase.dart';
import '../../features/billing/presentation/bloc/billing_bloc.dart';
import '../../features/billing/presentation/bloc/billing_event.dart';
import '../../features/dashboard/data/datasources/dashboard_local_datasource.dart';
import '../../features/dashboard/data/datasources/dashboard_mock_datasource.dart';
import '../../features/dashboard/data/repositories/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../../features/dashboard/domain/usecases/get_dashboard_data_usecase.dart';
import '../../features/dashboard/domain/usecases/trigger_sync_usecase.dart';
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/dashboard/presentation/bloc/dashboard_event.dart';
import '../../features/quick_bill/data/datasources/catalog_categories_datasource.dart';
import '../../features/quick_bill/data/datasources/quick_bill_local_datasource.dart';
import '../../features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import '../../features/quick_bill/data/repositories/quick_bill_repository_impl.dart';
import '../../features/quick_bill/domain/repositories/quick_bill_repository.dart';
import '../../features/quick_bill/domain/usecases/get_quick_bill_draft_usecase.dart';
import '../../features/quick_bill/domain/usecases/repeat_last_sale_usecase.dart';
import '../../features/quick_bill/domain/usecases/save_bill_draft_usecase.dart';
import '../../features/quick_bill/domain/usecases/update_payment_method_usecase.dart';
import '../../features/quick_bill/domain/usecases/update_product_quantity_usecase.dart';
import '../../features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import '../../features/quick_bill/presentation/bloc/quick_bill_event.dart';
import '../../features/invoice_preview/data/datasources/invoice_preview_local_datasource.dart';
import '../../features/invoice_preview/data/datasources/invoice_preview_mock_datasource.dart';
import '../../features/invoice_preview/data/repositories/invoice_preview_repository_impl.dart';
import '../../features/invoice_preview/domain/repositories/invoice_preview_repository.dart';
import '../../features/invoice_preview/domain/usecases/download_invoice_pdf_usecase.dart';
import '../../features/invoice_preview/domain/usecases/get_invoice_preview_usecase.dart';
import '../../features/invoice_preview/domain/usecases/share_invoice_usecase.dart';
import '../../features/invoice_preview/presentation/bloc/invoice_preview_bloc.dart';
import '../../features/invoice_preview/presentation/bloc/invoice_preview_event.dart';
import '../../features/business_operations/data/datasources/business_operations_store.dart';
import '../../features/cosmetics/data/datasources/cosmetics_metadata_store.dart';
import '../../features/products/data/datasources/barcode_catalog_datasource.dart';
import '../../features/products/data/datasources/product_import_history_store.dart';
import '../../features/products/data/datasources/products_local_datasource.dart';
import '../../features/products/data/datasources/products_mock_datasource.dart';
import '../../features/products/data/repositories/products_repository_impl.dart';
import '../../features/products/domain/repositories/products_repository.dart';
import '../../features/products/domain/services/product_excel_file_picker.dart';
import '../../features/products/domain/usecases/add_product_usecase.dart';
import '../../features/products/domain/usecases/adjust_stock_usecase.dart';
import '../../features/products/domain/usecases/commit_cycle_count_usecase.dart';
import '../../features/products/domain/usecases/delete_product_batch_usecase.dart';
import '../../features/products/domain/usecases/delete_product_usecase.dart';
import '../../features/products/domain/usecases/generate_barcode_usecase.dart';
import '../../features/products/domain/usecases/generate_missing_barcodes_usecase.dart';
import '../../features/products/domain/usecases/get_product_batches_usecase.dart';
import '../../features/products/domain/usecases/get_products_summary_usecase.dart';
import '../../features/products/domain/usecases/get_products_usecase.dart';
import '../../features/products/domain/usecases/get_stock_movements_usecase.dart';
import '../../features/products/domain/usecases/import_products_from_excel_usecase.dart';
import '../../features/products/domain/usecases/lookup_barcode_product_usecase.dart';
import '../../features/products/domain/usecases/undo_product_excel_import_usecase.dart';
import '../../features/products/domain/usecases/update_product_usecase.dart';
import '../../features/products/presentation/bloc/barcode_labels_bloc.dart';
import '../../features/products/presentation/bloc/barcode_labels_event.dart';
import '../../features/products/presentation/bloc/products_bloc.dart';
import '../../features/products/presentation/bloc/products_event.dart';
import '../../features/parties/data/datasources/parties_local_datasource.dart';
import '../../features/parties/data/datasources/parties_mock_datasource.dart';
import '../../features/parties/data/repositories/parties_repository_impl.dart';
import '../../features/parties/domain/repositories/parties_repository.dart';
import '../../features/parties/domain/usecases/add_party_usecase.dart';
import '../../features/parties/domain/usecases/delete_party_usecase.dart';
import '../../features/parties/domain/usecases/get_parties_summary_usecase.dart';
import '../../features/parties/domain/usecases/get_parties_usecase.dart';
import '../../features/parties/presentation/bloc/parties_bloc.dart';
import '../../features/parties/presentation/bloc/parties_event.dart';
import '../../features/account/data/datasources/account_local_datasource.dart';
import '../../features/account/data/datasources/preferences_local_datasource.dart';
import '../../features/account/data/datasources/quotes_local_datasource.dart';
import '../../features/account/domain/usecases/get_onboarding_preferences_usecase.dart';
import '../../features/account/domain/usecases/save_onboarding_preferences_usecase.dart';
import '../../features/account/data/datasources/account_mock_datasource.dart';
import '../../features/account/data/repositories/fake_cloud_backup_repository.dart';
import '../../features/account/data/repositories/account_repository_impl.dart';
import '../../features/account/domain/repositories/account_repository.dart';
import '../../features/account/domain/usecases/check_auth_status_usecase.dart';
import '../../features/account/domain/usecases/get_user_profile_usecase.dart';
import '../../features/account/domain/usecases/logout_usecase.dart';
import '../../features/account/domain/usecases/set_auth_status_usecase.dart';
import '../../features/account/domain/usecases/update_user_profile_usecase.dart';
import '../../features/account/domain/entities/auth_phone_number.dart';
import '../../features/account/domain/usecases/send_otp_usecase.dart';
import '../../features/account/domain/usecases/validate_phone_number_usecase.dart';
import '../../features/account/domain/usecases/validate_otp_usecase.dart';
import '../../features/account/domain/usecases/verify_otp_usecase.dart';
import '../../features/account/presentation/bloc/sign_in/sign_in_bloc.dart';
import '../../features/account/presentation/bloc/verify_otp/verify_otp_bloc.dart';
import '../../features/account/presentation/bloc/account_bloc.dart';
import '../../features/account/presentation/bloc/account_event.dart';
import '../../features/ai_assistant/data/repositories/ai_vision_repository_impl.dart';
import '../../features/ai_assistant/domain/repositories/ai_vision_repository.dart';
import '../../features/ai_assistant/presentation/bloc/ai_vision_bloc.dart';
import '../services/network_connectivity.dart';
import '../services/notifications/local_notification_service.dart';
import '../services/notifications/firebase_notification_service.dart';
import '../services/notifications/app_notification_manager.dart';

/// Central dependency composition root for Clean Architecture.
class InjectionContainer {
  InjectionContainer._();

  // Notifications
  static late LocalNotificationService localNotificationService;
  static late FirebaseNotificationService firebaseNotificationService;
  static late AppNotificationManager notificationManager;

  // AI Assistant & Vision
  static late AiVisionRepository aiVisionRepository;

  // Dashboard
  static late DashboardDataSource dashboardDataSource;
  static late DashboardRepository dashboardRepository;
  static late GetDashboardDataUseCase getDashboardDataUseCase;
  static late TriggerSyncUseCase triggerSyncUseCase;

  // Billing
  static late BillingDataSource billingDataSource;
  static late BillingRepository billingRepository;
  static late GetBillingSummaryUseCase getBillingSummaryUseCase;
  static late GetInvoicesUseCase getInvoicesUseCase;
  static late PaymentHistoryDataSource paymentHistoryDataSource;
  static late PaymentHistoryRepository paymentHistoryRepository;

  // Quick Counter Bill
  static CatalogCategoriesDataSource? _catalogCategoriesDataSource;
  static CatalogCategoriesDataSource get catalogCategoriesDataSource =>
      _catalogCategoriesDataSource ??= CatalogCategoriesDataSource(
        sharedPreferences: _sharedPreferences,
      );
  static late QuickBillDataSource quickBillDataSource;
  static late QuickBillRepository quickBillRepository;
  static late GetQuickBillDraftUseCase getQuickBillDraftUseCase;
  static late UpdatePaymentMethodUseCase updatePaymentMethodUseCase;
  static late UpdateProductQuantityUseCase updateProductQuantityUseCase;
  static late SaveBillDraftUseCase saveBillDraftUseCase;
  static late RepeatLastSaleUseCase repeatLastSaleUseCase;

  // Invoice Preview
  static late InvoicePreviewDataSource invoicePreviewDataSource;
  static late InvoicePreviewRepository invoicePreviewRepository;
  static late GetInvoicePreviewUseCase getInvoicePreviewUseCase;
  static late DownloadInvoicePdfUseCase downloadInvoicePdfUseCase;
  static late ShareInvoiceUseCase shareInvoiceUseCase;

  // Products & Inventory
  static BarcodeCatalogDataSource? _barcodeCatalogDataSource;
  static BarcodeCatalogDataSource get barcodeCatalogDataSource =>
      _barcodeCatalogDataSource ??= BarcodeCatalogDataSource(
        sharedPreferences: _sharedPreferences,
      );
  static late ProductsDataSource productsDataSource;
  static late ProductsRepository productsRepository;
  static late GetProductsUseCase getProductsUseCase;
  static late GetProductsSummaryUseCase getProductsSummaryUseCase;
  static late DeleteProductUseCase deleteProductUseCase;
  static late UpdateProductUseCase updateProductUseCase;
  static late AddProductUseCase addProductUseCase;
  static late AdjustStockUseCase adjustStockUseCase;
  static late GetStockMovementsUseCase getStockMovementsUseCase;
  static late GetProductBatchesUseCase getProductBatchesUseCase;
  static late DeleteProductBatchUseCase deleteProductBatchUseCase;
  static late CommitCycleCountUseCase commitCycleCountUseCase;
  static late GenerateBarcodeUseCase generateBarcodeUseCase;
  static late GenerateMissingBarcodesUseCase generateMissingBarcodesUseCase;
  static late LookupBarcodeProductUseCase lookupBarcodeProductUseCase;
  static ProductImportHistoryStore? _productImportHistoryStoreOverride;
  static ProductExcelFilePicker? _productExcelFilePickerOverride;
  static CosmeticsMetadataStore? _cosmeticsMetadataStoreOverride;
  static BusinessOperationsStore? _businessOperationsStoreOverride;

  // Parties & Customers
  static late PartiesDataSource partiesDataSource;
  static late PartiesRepository partiesRepository;
  static late GetPartiesUseCase getPartiesUseCase;
  static late GetPartiesSummaryUseCase getPartiesSummaryUseCase;
  static late AddPartyUseCase addPartyUseCase;
  static late DeletePartyUseCase deletePartyUseCase;

  // Drift Database & environment mode
  static AppDatabase? _database;
  static bool _isProductionMode = false;
  static AppDatabase get database => _database ??= AppDatabase();
  static set database(AppDatabase db) => _database = db;

  static Future<void> closeDatabase() async {
    _isProductionMode = false;
    final db = _database;
    _database = null;
    if (db != null) {
      await db.close();
    }
  }

  /// Clears local SQLite business records when switching accounts on device,
  /// without instantiating SQLite inside pure-mock test setups.
  static Future<void> clearBusinessDataForAccountSwitch() async {
    if (_database != null || accountDataSource is AccountLocalDataSource) {
      await database.clearAllBusinessData();
    }
    await productImportHistoryStore.clearAll();
    await cosmeticsMetadataStore.clearAll();
    await businessOperationsStore.clearAll();
  }

  // Device Security (PIN & Biometrics) & Local Backup
  static SharedPreferences? _sharedPreferences;
  static PinStorageService? _pinStorageService;
  static PinStorageService get pinStorageService =>
      _pinStorageService ??= PinStorageService();
  static set pinStorageService(PinStorageService service) =>
      _pinStorageService = service;

  static BiometricAuthService? _biometricAuthService;
  static BiometricAuthService get biometricAuthService =>
      _biometricAuthService ??= BiometricAuthService();
  static set biometricAuthService(BiometricAuthService service) =>
      _biometricAuthService = service;

  static BackupService? _backupService;
  static BackupService get backupService =>
      _backupService ??= _createDefaultBackupService();
  static set backupService(BackupService service) => _backupService = service;

  static BackupService _createDefaultBackupService() {
    return BackupService(
      getDatabase: () async => database,
      closeDatabase: closeDatabase,
      rewireAfterRestore: rewireProductionDatabaseAfterRestore,
      getSharedPreferences: () async =>
          _sharedPreferences ?? await SharedPreferences.getInstance(),
    );
  }

  /// Re-opens the single production [AppDatabase] and rewires all local
  /// repositories against restored database and [SharedPreferences] state.
  static Future<void> rewireProductionDatabaseAfterRestore() async {
    final prefs = _sharedPreferences ?? await SharedPreferences.getInstance();
    _sharedPreferences = prefs;
    final restoredDb = AppDatabase();
    final prefDs = PreferencesLocalDataSourceImpl(prefs, restoredDb);
    final isAuth = await prefDs.isAuthenticated();
    initProduction(
      isAuthenticated: isAuth,
      sharedPreferences: prefs,
      db: restoredDb,
      preferencesDataSource: prefDs,
      pinStorageServiceParam: _pinStorageService,
      biometricAuthServiceParam: _biometricAuthService,
      backupServiceParam: _backupService,
    );
  }

  // Account
  static late PreferencesLocalDataSource preferencesLocalDataSource;
  static late AccountDataSource accountDataSource;
  static late QuotesDataSource quotesDataSource;
  static late AccountRepository accountRepository;
  static late GetUserProfileUseCase getUserProfileUseCase;
  static late UpdateUserProfileUseCase updateUserProfileUseCase;
  static late LogoutUseCase logoutUseCase;
  static late CheckAuthStatusUseCase checkAuthStatusUseCase;
  static late SetAuthStatusUseCase setAuthStatusUseCase;
  static late GetOnboardingPreferencesUseCase getOnboardingPreferencesUseCase;
  static late SaveOnboardingPreferencesUseCase saveOnboardingPreferencesUseCase;
  static late ValidatePhoneNumberUseCase validatePhoneNumberUseCase;
  static late SendOtpUseCase sendOtpUseCase;
  static late ValidateOtpUseCase validateOtpUseCase;
  static late VerifyOtpUseCase verifyOtpUseCase;

  /// Initializes production dependencies backed by the single Drift [AppDatabase]
  /// instance and [SharedPreferences] local data sources.
  static void initProduction({
    required bool isAuthenticated,
    required SharedPreferences sharedPreferences,
    AppDatabase? db,
    PreferencesLocalDataSource? preferencesDataSource,
    PinStorageService? pinStorageServiceParam,
    BiometricAuthService? biometricAuthServiceParam,
    BackupService? backupServiceParam,
    Future<bool> Function()? ensureFirebaseInitializedParam,
  }) {
    _isProductionMode = true;
    _sharedPreferences = sharedPreferences;
    _productImportHistoryStoreOverride = null;
    _productExcelFilePickerOverride = null;
    _cosmeticsMetadataStoreOverride = null;
    _businessOperationsStoreOverride = null;
    _catalogCategoriesDataSource = CatalogCategoriesDataSource(
      sharedPreferences: sharedPreferences,
    );
    _barcodeCatalogDataSource = BarcodeCatalogDataSource(
      sharedPreferences: sharedPreferences,
    );
    if (db != null) {
      _database = db;
    }
    _pinStorageService = pinStorageServiceParam ?? PinStorageService();
    _biometricAuthService = biometricAuthServiceParam ?? BiometricAuthService();
    _backupService = backupServiceParam ?? _createDefaultBackupService();
    final resolvedDb = database;
    final resolvedPrefsDataSource = preferencesDataSource ??
        PreferencesLocalDataSourceImpl(sharedPreferences, resolvedDb);
    final resolvedAccountDataSource = AccountLocalDataSource(
      sharedPreferences: sharedPreferences,
      preferencesDataSource: resolvedPrefsDataSource,
    );

    _wireDependencies(
      preferencesDataSourceParam: resolvedPrefsDataSource,
      accountDataSourceParam: resolvedAccountDataSource,
      dashboardDataSourceParam: DashboardLocalDataSource(database: resolvedDb),
      billingDataSourceParam: BillingLocalDataSource(database: resolvedDb),
      paymentHistoryDataSourceParam: PaymentHistoryLocalDataSource(
        database: resolvedDb,
      ),
      quickBillDataSourceParam: QuickBillLocalDataSource(
        database: resolvedDb,
        accountDataSource: resolvedAccountDataSource,
        sharedPreferences: sharedPreferences,
        notificationManagerProvider: () => notificationManager,
      ),
      invoicePreviewDataSourceParam: InvoicePreviewLocalDataSource(
        database: resolvedDb,
        accountDataSource: resolvedAccountDataSource,
        sharedPreferences: sharedPreferences,
      ),
      productsDataSourceParam: ProductsLocalDataSource(
        database: resolvedDb,
        sharedPreferences: sharedPreferences,
      ),
      partiesDataSourceParam: PartiesLocalDataSource(
        database: resolvedDb,
        sharedPreferences: sharedPreferences,
      ),
      quotesDataSourceParam: QuotesLocalDataSource(
        database: resolvedDb,
        sharedPreferences: sharedPreferences,
      ),
      ensureFirebaseInitializedParam: ensureFirebaseInitializedParam,
    );
  }

  /// Initializes dependencies for tests, defaulting to in-memory mock data sources
  /// unless concrete implementations are provided.
  @visibleForTesting
  static void init({
    bool isAuthenticated = true,
    AppDatabase? db,
    PreferencesLocalDataSource? preferencesDataSource,
    AccountDataSource? accountDataSourceParam,
    DashboardDataSource? dashboardDataSourceParam,
    BillingDataSource? billingDataSourceParam,
    PaymentHistoryDataSource? paymentHistoryDataSourceParam,
    QuickBillDataSource? quickBillDataSourceParam,
    InvoicePreviewDataSource? invoicePreviewDataSourceParam,
    ProductsDataSource? productsDataSourceParam,
    PartiesDataSource? partiesDataSourceParam,
    QuotesDataSource? quotesDataSourceParam,
    BarcodeCatalogDataSource? barcodeCatalogDataSourceParam,
    PinStorageService? pinStorageServiceParam,
    BiometricAuthService? biometricAuthServiceParam,
    BackupService? backupServiceParam,
    ProductImportHistoryStore? productImportHistoryStoreParam,
    ProductExcelFilePicker? productExcelFilePickerParam,
    CosmeticsMetadataStore? cosmeticsMetadataStoreParam,
    BusinessOperationsStore? businessOperationsStoreParam,
  }) {
    _isProductionMode = false;
    _sharedPreferences = null;
    _productImportHistoryStoreOverride =
        productImportHistoryStoreParam ?? InMemoryProductImportHistoryStore();
    _productExcelFilePickerOverride = productExcelFilePickerParam;
    _cosmeticsMetadataStoreOverride =
        cosmeticsMetadataStoreParam ?? InMemoryCosmeticsMetadataStore();
    _businessOperationsStoreOverride =
        businessOperationsStoreParam ?? InMemoryBusinessOperationsStore();
    _catalogCategoriesDataSource = CatalogCategoriesDataSource();
    _barcodeCatalogDataSource =
        barcodeCatalogDataSourceParam ?? BarcodeCatalogDataSource();
    if (db != null) {
      _database = db;
    }
    _pinStorageService = pinStorageServiceParam ??
        PinStorageService(store: InMemorySecureKeyValueStore());
    _biometricAuthService = biometricAuthServiceParam ?? BiometricAuthService();
    _backupService = backupServiceParam;
    _wireDependencies(
      preferencesDataSourceParam: preferencesDataSource ??
          PreferencesMockDataSource(null, isAuthenticated),
      accountDataSourceParam: accountDataSourceParam ??
          AccountMockDataSource(isAuthenticated: isAuthenticated),
      dashboardDataSourceParam:
          dashboardDataSourceParam ?? DashboardMockDataSource(),
      billingDataSourceParam: billingDataSourceParam ?? BillingMockDataSource(),
      paymentHistoryDataSourceParam:
          paymentHistoryDataSourceParam ?? InMemoryPaymentHistoryDataSource(),
      quickBillDataSourceParam:
          quickBillDataSourceParam ?? QuickBillMockDataSource(),
      invoicePreviewDataSourceParam:
          invoicePreviewDataSourceParam ?? InvoicePreviewMockDataSource(),
      productsDataSourceParam:
          productsDataSourceParam ?? ProductsMockDataSource(),
      partiesDataSourceParam: partiesDataSourceParam ?? PartiesMockDataSource(),
      quotesDataSourceParam: quotesDataSourceParam ?? QuotesMockDataSource(),
    );
  }

  static void _wireDependencies({
    required PreferencesLocalDataSource preferencesDataSourceParam,
    required AccountDataSource accountDataSourceParam,
    required DashboardDataSource dashboardDataSourceParam,
    required BillingDataSource billingDataSourceParam,
    required PaymentHistoryDataSource paymentHistoryDataSourceParam,
    required QuickBillDataSource quickBillDataSourceParam,
    required InvoicePreviewDataSource invoicePreviewDataSourceParam,
    required ProductsDataSource productsDataSourceParam,
    required PartiesDataSource partiesDataSourceParam,
    required QuotesDataSource quotesDataSourceParam,
    Future<bool> Function()? ensureFirebaseInitializedParam,
  }) {
    // AI Assistant Repository
    aiVisionRepository = AiVisionRepositoryImpl();

    // Notifications
    localNotificationService = LocalNotificationService();
    firebaseNotificationService = FirebaseNotificationService(
      localNotificationService,
      ensureFirebaseInitialized: ensureFirebaseInitializedParam,
    );
    notificationManager = AppNotificationManager(
      localService: localNotificationService,
      firebaseService: firebaseNotificationService,
    );

    // Dashboard Data Sources & Repositories
    dashboardDataSource = dashboardDataSourceParam;
    dashboardRepository = DashboardRepositoryImpl(dataSource: dashboardDataSource);
    getDashboardDataUseCase = GetDashboardDataUseCase(dashboardRepository);
    triggerSyncUseCase = TriggerSyncUseCase(dashboardRepository);

    // Billing Data Sources & Repositories
    billingDataSource = billingDataSourceParam;
    billingRepository = BillingRepositoryImpl(dataSource: billingDataSource);
    paymentHistoryDataSource = paymentHistoryDataSourceParam;
    paymentHistoryRepository = PaymentHistoryRepositoryImpl(
      dataSource: paymentHistoryDataSource,
    );
    getBillingSummaryUseCase = GetBillingSummaryUseCase(billingRepository);
    getInvoicesUseCase = GetInvoicesUseCase(billingRepository);

    // Quick Bill Data Sources & Repositories
    quickBillDataSource = quickBillDataSourceParam;
    quickBillRepository = QuickBillRepositoryImpl(dataSource: quickBillDataSource);
    getQuickBillDraftUseCase = GetQuickBillDraftUseCase(quickBillRepository);
    updatePaymentMethodUseCase = UpdatePaymentMethodUseCase(quickBillRepository);
    updateProductQuantityUseCase = UpdateProductQuantityUseCase(quickBillRepository);
    saveBillDraftUseCase = SaveBillDraftUseCase(quickBillRepository);
    repeatLastSaleUseCase = RepeatLastSaleUseCase(quickBillRepository);

    // Invoice Preview Data Sources & Repositories
    invoicePreviewDataSource = invoicePreviewDataSourceParam;
    invoicePreviewRepository = InvoicePreviewRepositoryImpl(dataSource: invoicePreviewDataSource);
    getInvoicePreviewUseCase = GetInvoicePreviewUseCase(invoicePreviewRepository);
    downloadInvoicePdfUseCase = DownloadInvoicePdfUseCase(invoicePreviewRepository);
    shareInvoiceUseCase = ShareInvoiceUseCase(invoicePreviewRepository);

    // Products Data Sources & Repositories
    productsDataSource = productsDataSourceParam;
    productsRepository = ProductsRepositoryImpl(dataSource: productsDataSource);
    getProductsUseCase = GetProductsUseCase(productsRepository);
    getProductsSummaryUseCase = GetProductsSummaryUseCase(productsRepository);
    deleteProductUseCase = DeleteProductUseCase(productsRepository);
    updateProductUseCase = UpdateProductUseCase(productsRepository);
    addProductUseCase = AddProductUseCase(productsRepository);
    adjustStockUseCase = AdjustStockUseCase(productsRepository);
    getStockMovementsUseCase = GetStockMovementsUseCase(productsRepository);
    getProductBatchesUseCase = GetProductBatchesUseCase(productsRepository);
    deleteProductBatchUseCase = DeleteProductBatchUseCase(productsRepository);
    commitCycleCountUseCase = CommitCycleCountUseCase(productsRepository);
    generateBarcodeUseCase = GenerateBarcodeUseCase(productsRepository);
    generateMissingBarcodesUseCase =
        GenerateMissingBarcodesUseCase(productsRepository);
    lookupBarcodeProductUseCase = LookupBarcodeProductUseCase(
      repository: productsRepository,
      catalogDataSource: barcodeCatalogDataSource,
    );

    // Parties Data Sources & Repositories
    partiesDataSource = partiesDataSourceParam;
    partiesRepository = PartiesRepositoryImpl(dataSource: partiesDataSource);
    getPartiesUseCase = GetPartiesUseCase(partiesRepository);
    getPartiesSummaryUseCase = GetPartiesSummaryUseCase(partiesRepository);
    addPartyUseCase = AddPartyUseCase(partiesRepository);
    deletePartyUseCase = DeletePartyUseCase(partiesRepository);

    // Account Data Sources & Repositories
    preferencesLocalDataSource = preferencesDataSourceParam;
    accountDataSource = accountDataSourceParam;
    quotesDataSource = quotesDataSourceParam;
    accountRepository = AccountRepositoryImpl(
      dataSource: accountDataSource,
      preferencesDataSource: preferencesLocalDataSource,
    );
    getUserProfileUseCase = GetUserProfileUseCase(accountRepository);
    updateUserProfileUseCase = UpdateUserProfileUseCase(accountRepository);
    logoutUseCase = LogoutUseCase(accountRepository);
    checkAuthStatusUseCase = CheckAuthStatusUseCase(accountRepository);
    setAuthStatusUseCase = SetAuthStatusUseCase(accountRepository);
    getOnboardingPreferencesUseCase = GetOnboardingPreferencesUseCase(accountRepository);
    saveOnboardingPreferencesUseCase = SaveOnboardingPreferencesUseCase(accountRepository);
    validatePhoneNumberUseCase = const ValidatePhoneNumberUseCase();
    sendOtpUseCase = SendOtpUseCase(accountRepository);
    validateOtpUseCase = const ValidateOtpUseCase();
    verifyOtpUseCase = VerifyOtpUseCase(accountRepository);
  }

  static DashboardBloc createDashboardBloc() {
    return DashboardBloc(
      getDashboardDataUseCase: getDashboardDataUseCase,
      triggerSyncUseCase: triggerSyncUseCase,
    )..add(const LoadDashboardDataEvent());
  }

  static BillingBloc createBillingBloc() {
    return BillingBloc(
      getBillingSummaryUseCase: getBillingSummaryUseCase,
      getInvoicesUseCase: getInvoicesUseCase,
    )..add(const LoadBillingDataEvent());
  }

  static QuickBillBloc createQuickBillBloc() {
    return QuickBillBloc(
      getQuickBillDraftUseCase: getQuickBillDraftUseCase,
      updatePaymentMethodUseCase: updatePaymentMethodUseCase,
      updateProductQuantityUseCase: updateProductQuantityUseCase,
      saveBillDraftUseCase: saveBillDraftUseCase,
      repeatLastSaleUseCase: repeatLastSaleUseCase,
    )..add(const LoadQuickBillEvent());
  }

  static InvoicePreviewBloc createInvoicePreviewBloc([String invoiceNumber = '']) {
    return InvoicePreviewBloc(
      getInvoicePreviewUseCase: getInvoicePreviewUseCase,
      downloadInvoicePdfUseCase: downloadInvoicePdfUseCase,
      shareInvoiceUseCase: shareInvoiceUseCase,
    )..add(LoadInvoicePreviewEvent(invoiceNumber));
  }

  static ProductsBloc createProductsBloc() {
    return ProductsBloc(
      getProductsUseCase: getProductsUseCase,
      getProductsSummaryUseCase: getProductsSummaryUseCase,
      deleteProductUseCase: deleteProductUseCase,
      updateProductUseCase: updateProductUseCase,
      addProductUseCase: addProductUseCase,
      adjustStockUseCase: adjustStockUseCase,
      commitCycleCountUseCase: commitCycleCountUseCase,
      deleteProductBatchUseCase: deleteProductBatchUseCase,
      generateBarcodeUseCase: generateBarcodeUseCase,
      getOnboardingPreferencesUseCase: getOnboardingPreferencesUseCase,
      notificationManager: notificationManager,
    )..add(const LoadProductsEvent());
  }

  /// Route-scoped factory for [BarcodeLabelsPage] (not provided globally).
  static BarcodeLabelsBloc createBarcodeLabelsBloc({
    String? preselectedProductId,
  }) {
    return BarcodeLabelsBloc(
      getProductsUseCase: getProductsUseCase,
      generateMissingBarcodesUseCase: generateMissingBarcodesUseCase,
      getOnboardingPreferencesUseCase: getOnboardingPreferencesUseCase,
      getUserProfileUseCase: getUserProfileUseCase,
    )..add(
        LoadBarcodeLabelsEvent(
          preselectedProductId: preselectedProductId,
        ),
      );
  }

  static PartiesBloc createPartiesBloc() {
    return PartiesBloc(
      getPartiesUseCase: getPartiesUseCase,
      getPartiesSummaryUseCase: getPartiesSummaryUseCase,
      addPartyUseCase: addPartyUseCase,
      deletePartyUseCase: deletePartyUseCase,
    )..add(const LoadPartiesEvent());
  }

  static AccountBloc createAccountBloc() {
    return AccountBloc(
      getUserProfileUseCase: getUserProfileUseCase,
      updateUserProfileUseCase: updateUserProfileUseCase,
      logoutUseCase: logoutUseCase,
      checkAuthStatusUseCase: checkAuthStatusUseCase,
      setAuthStatusUseCase: setAuthStatusUseCase,
      getOnboardingPreferencesUseCase: getOnboardingPreferencesUseCase,
      saveOnboardingPreferencesUseCase: saveOnboardingPreferencesUseCase,
    )..add(const CheckAuthStatusEvent());
  }

  static SignInBloc createSignInBloc({String? initialPhoneNumber}) {
    return SignInBloc(
      validatePhoneNumberUseCase: validatePhoneNumberUseCase,
      sendOtpUseCase: sendOtpUseCase,
      initialPhone: initialPhoneNumber != null && initialPhoneNumber.trim().isNotEmpty
          ? AuthPhoneNumber.parse(initialPhoneNumber)
          : null,
    );
  }

  static VerifyOtpBloc createVerifyOtpBloc({
    String phoneNumber = '',
    String initialCode = '',
  }) {
    return VerifyOtpBloc(
      validateOtpUseCase: validateOtpUseCase,
      verifyOtpUseCase: verifyOtpUseCase,
      sendOtpUseCase: sendOtpUseCase,
      phoneNumber: phoneNumber,
      initialCode: initialCode,
    );
  }

  static ExcelBackupExporter? _excelBackupExporterOverride;
  static ExcelBackupImporter? _excelBackupImporterOverride;
  static BackupFilePickerService? _backupFilePickerOverride;
  static BackupManualSaver? _backupManualSaverOverride;
  static BackupStorage? _autoBackupStorageOverride;
  static BackupStatusStore? _backupStatusStoreOverride;
  static AutoBackupSettingsStore? _autoBackupSettingsStoreOverride;
  static BackupExecutionMutex? _backupExecutionMutexOverride;
  static BackupScheduler? _backupSchedulerOverride;
  static CloudBackupRepository? _cloudBackupRepositoryOverride;

  static AutoBackupSettingsStore? _defaultAutoBackupSettingsStore;
  static BackupExecutionMutex? _defaultBackupExecutionMutex;
  static BackupScheduler? _defaultBackupScheduler;

  static bool get shouldRunAutoBackupTriggers =>
      _backupSchedulerOverride != null || _isProductionMode;

  @visibleForTesting
  static void setExcelBackupOverrides({
    ExcelBackupExporter? exporter,
    ExcelBackupImporter? importer,
    BackupFilePickerService? filePicker,
    BackupManualSaver? manualSaver,
    BackupStorage? autoStorage,
    BackupStatusStore? statusStore,
    AutoBackupSettingsStore? autoSettingsStore,
    BackupExecutionMutex? executionMutex,
    BackupScheduler? scheduler,
    CloudBackupRepository? cloudBackupRepository,
  }) {
    _excelBackupExporterOverride = exporter;
    _excelBackupImporterOverride = importer;
    _backupFilePickerOverride = filePicker;
    _backupManualSaverOverride = manualSaver;
    _autoBackupStorageOverride = autoStorage;
    _backupStatusStoreOverride = statusStore;
    _autoBackupSettingsStoreOverride = autoSettingsStore;
    _backupExecutionMutexOverride = executionMutex;
    _backupSchedulerOverride = scheduler;
    _cloudBackupRepositoryOverride = cloudBackupRepository;
    _defaultAutoBackupSettingsStore = null;
    _defaultBackupExecutionMutex = null;
    _defaultBackupScheduler = null;
  }

  static ExcelBackupExporter get excelBackupExporter {
    return _excelBackupExporterOverride ??
        ExcelBackupExporter(
          getDatabase: () async => database,
        );
  }

  static ExcelBackupImporter get excelBackupImporter {
    return _excelBackupImporterOverride ??
        ExcelBackupImporter(
          getDatabase: () async => database,
        );
  }

  static BackupFilePickerService get backupFilePicker {
    return _backupFilePickerOverride ?? const BackupFilePickerService();
  }

  static BackupManualSaver get backupManualSaver {
    return _backupManualSaverOverride ?? const BackupManualSaver();
  }

  static ProductImportHistoryStore get productImportHistoryStore {
    if (_productImportHistoryStoreOverride != null) {
      return _productImportHistoryStoreOverride!;
    }
    final legacyPrefs = SharedPrefsProductImportHistoryStore(
      getSharedPreferences: _resolveSharedPreferences,
    );
    if (_database != null || _isProductionMode) {
      return DriftProductImportHistoryStore(
        database: database,
        legacyPrefsStore: legacyPrefs,
      );
    }
    return legacyPrefs;
  }

  static ProductExcelFilePicker get productExcelFilePicker {
    return _productExcelFilePickerOverride ?? const ProductExcelFilePicker();
  }

  static ImportProductsFromExcelUseCase
      createImportProductsFromExcelUseCase() {
    return ImportProductsFromExcelUseCase(
      repository: productsRepository,
      historyStore: productImportHistoryStore,
    );
  }

  static UndoProductExcelImportUseCase createUndoProductExcelImportUseCase() {
    return UndoProductExcelImportUseCase(
      repository: productsRepository,
      historyStore: productImportHistoryStore,
    );
  }

  @visibleForTesting
  static void setProductExcelImportOverrides({
    ProductImportHistoryStore? historyStore,
    ProductExcelFilePicker? filePicker,
  }) {
    _productImportHistoryStoreOverride = historyStore;
    _productExcelFilePickerOverride = filePicker;
  }

  static CosmeticsMetadataStore get cosmeticsMetadataStore {
    if (_cosmeticsMetadataStoreOverride != null) {
      return _cosmeticsMetadataStoreOverride!;
    }
    final legacyPrefs = SharedPrefsCosmeticsMetadataStore(
      getSharedPreferences: _resolveSharedPreferences,
    );
    if (_database != null || _isProductionMode) {
      return DriftCosmeticsMetadataStore(
        database: database,
        legacyPrefsStore: legacyPrefs,
      );
    }
    return legacyPrefs;
  }

  @visibleForTesting
  static void setCosmeticsMetadataStoreOverride(
    CosmeticsMetadataStore? store,
  ) {
    _cosmeticsMetadataStoreOverride = store;
  }

  static BusinessOperationsStore get businessOperationsStore {
    if (_businessOperationsStoreOverride != null) {
      return _businessOperationsStoreOverride!;
    }
    if (_database != null || _isProductionMode) {
      return DriftBusinessOperationsStore(database: database);
    }
    return _businessOperationsStoreOverride ??=
        InMemoryBusinessOperationsStore();
  }

  @visibleForTesting
  static void setBusinessOperationsStoreOverride(
    BusinessOperationsStore? store,
  ) {
    _businessOperationsStoreOverride = store;
  }

  static Future<SharedPreferences> _resolveSharedPreferences() async {
    return _sharedPreferences ?? SharedPreferences.getInstance();
  }

  static BackupStatusStore get backupStatusStore {
    return _backupStatusStoreOverride ??
        BackupStatusStore(getSharedPreferences: _resolveSharedPreferences);
  }

  static AutoBackupSettingsStore get autoBackupSettingsStore {
    return _autoBackupSettingsStoreOverride ??
        (_defaultAutoBackupSettingsStore ??= AutoBackupSettingsStore(
          getSharedPreferences: _resolveSharedPreferences,
        ));
  }

  static BackupExecutionMutex get backupExecutionMutex {
    return _backupExecutionMutexOverride ??
        (_defaultBackupExecutionMutex ??= BackupExecutionMutex());
  }

  static BackupScheduler get backupScheduler {
    return _backupSchedulerOverride ??
        (_defaultBackupScheduler ??= BackupScheduler(
          settingsStore: autoBackupSettingsStore,
          statusStore: backupStatusStore,
          mutex: backupExecutionMutex,
          saveUseCaseFactory: createSaveExcelBackupUseCase,
        ));
  }

  static BackupStorage resolveAutoBackupStorage({
    bool allowInteractivePermissionPrompt = false,
  }) {
    return _autoBackupStorageOverride ??
        PlatformAutoBackupStorage.resolve(
          allowInteractivePermissionPrompt: allowInteractivePermissionPrompt,
        );
  }

  static SaveExcelBackupUseCase createSaveExcelBackupUseCase() {
    return SaveExcelBackupUseCase(
      exporter: excelBackupExporter,
      manualSaver: backupManualSaver,
      autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
          resolveAutoBackupStorage(
        allowInteractivePermissionPrompt: allowInteractivePermissionPrompt,
      ),
      statusStore: backupStatusStore,
      mutex: backupExecutionMutex,
    );
  }

  static CloudBackupRepository get cloudBackupRepository {
    return _cloudBackupRepositoryOverride ??
        const NotConfiguredCloudBackupRepository();
  }

  static UploadBackupToCloudUseCase createUploadBackupToCloudUseCase() {
    final repo = cloudBackupRepository;
    return UploadBackupToCloudUseCase(
      exporter: excelBackupExporter,
      repository: repo,
      mutex: backupExecutionMutex,
      checkInternetConnection:
          repo is FakeCloudBackupRepository ? null : NetworkConnectivity.hasInternet,
    );
  }

  static AiVisionBloc createAiVisionBloc() {
    return AiVisionBloc(repository: aiVisionRepository);
  }
}

