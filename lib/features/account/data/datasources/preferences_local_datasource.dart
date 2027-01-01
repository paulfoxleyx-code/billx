import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../models/barcode_settings_model.dart';

abstract class PreferencesLocalDataSource {
  Future<OnboardingPreferences> getPreferences();
  Future<void> savePreferences(OnboardingPreferences preferences);
  Future<bool> isAuthenticated();
  Future<void> setAuthenticated(bool value);
  Future<OnboardingStep?> getOnboardingStep();
  Future<void> setOnboardingStep(
    OnboardingStep step, {
    bool allowDowngrade = false,
  });
  Future<String?> getLastAuthenticatedPhone();
  Future<void> setLastAuthenticatedPhone(String phoneNumber);
  Future<bool> hasSeenWelcome();
  Future<void> setHasSeenWelcome(bool value);
  Future<void> resetOnboardingStateForAccountSwitch();
  Future<Map<String, String>> getBankDetails();
  Future<void> saveBankDetails(Map<String, String> details);
  Future<Map<String, dynamic>> getUpiDetails();
  Future<void> saveUpiDetails(Map<String, dynamic> details);
  Future<Map<String, bool>> getAcceptedPayments();
  Future<void> saveAcceptedPayments(Map<String, bool> methods);
}

class PreferencesMockDataSource implements PreferencesLocalDataSource {
  OnboardingPreferences _preferences;
  bool _isAuthenticated = false;
  bool _hasSeenWelcome = false;
  OnboardingStep? _onboardingStep;
  String? _lastAuthenticatedPhone;
  Map<String, String> _bankDetails = const {};
  Map<String, dynamic> _upiDetails = const {};
  Map<String, bool> _acceptedPayments = const {
    'upi': true,
    'bank': true,
    'cash': true,
    'card': false,
  };

  PreferencesMockDataSource([OnboardingPreferences? initial, bool? authenticated])
      : _preferences = initial ??
            OnboardingPreferences(
              isOnboardingCompleted: authenticated ?? false,
            ),
        _isAuthenticated = authenticated ?? (initial?.isOnboardingCompleted ?? false),
        _hasSeenWelcome = authenticated ?? (initial?.isOnboardingCompleted ?? false);

  @override
  Future<OnboardingPreferences> getPreferences() async => _preferences;

  @override
  Future<void> savePreferences(OnboardingPreferences preferences) async {
    _preferences = preferences;
  }

  @override
  Future<bool> isAuthenticated() async => _isAuthenticated;

  @override
  Future<void> setAuthenticated(bool value) async {
    _isAuthenticated = value;
  }

  @override
  Future<String?> getLastAuthenticatedPhone() async => _lastAuthenticatedPhone;

  @override
  Future<void> setLastAuthenticatedPhone(String phoneNumber) async {
    _lastAuthenticatedPhone = phoneNumber.trim();
  }

  @override
  Future<bool> hasSeenWelcome() async {
    return _hasSeenWelcome ||
        _isAuthenticated ||
        _preferences.isOnboardingCompleted ||
        (_lastAuthenticatedPhone?.trim().isNotEmpty ?? false);
  }

  @override
  Future<void> setHasSeenWelcome(bool value) async {
    _hasSeenWelcome = value;
  }

  @override
  Future<void> resetOnboardingStateForAccountSwitch() async {
    _preferences = const OnboardingPreferences();
    _onboardingStep = OnboardingStep.businessType;
    _bankDetails = const {};
    _upiDetails = const {};
    _acceptedPayments = const {
      'upi': true,
      'bank': true,
      'cash': true,
      'card': false,
    };
  }

  @override
  Future<OnboardingStep?> getOnboardingStep() async => _onboardingStep;

  @override
  Future<void> setOnboardingStep(
    OnboardingStep step, {
    bool allowDowngrade = false,
  }) async {
    if (!allowDowngrade) {
      if (_preferences.isOnboardingCompleted ||
          _onboardingStep == OnboardingStep.completed) {
        return;
      }
      if (_onboardingStep != null && step.isEarlierThan(_onboardingStep!)) {
        return;
      }
    }
    _onboardingStep = step;
  }

  @override
  Future<Map<String, String>> getBankDetails() async => Map.from(_bankDetails);

  @override
  Future<void> saveBankDetails(Map<String, String> details) async {
    _bankDetails = Map.from(details);
  }

  @override
  Future<Map<String, dynamic>> getUpiDetails() async => Map.from(_upiDetails);

  @override
  Future<void> saveUpiDetails(Map<String, dynamic> details) async {
    _upiDetails = Map.from(details);
  }

  @override
  Future<Map<String, bool>> getAcceptedPayments() async =>
      Map.from(_acceptedPayments);

  @override
  Future<void> saveAcceptedPayments(Map<String, bool> methods) async {
    _acceptedPayments = Map.from(methods);
  }
}

class PreferencesLocalDataSourceImpl implements PreferencesLocalDataSource {
  static const String _keyIsAuthenticated = 'billx_is_authenticated';
  static const String _keyBillingType = 'billx_pref_billing_type';
  static const String _keyBusinessType = 'billx_pref_business_type';
  static const String _keyCategory = 'billx_pref_business_category';
  static const String _keyIsCustom = 'billx_pref_is_custom_category';
  static const String _keyOnboardingDone = 'billx_pref_onboarding_completed';
  static const String _keyPaperSize = 'billx_pref_paper_size';
  static const String _keyPrinterInterface = 'billx_pref_printer_interface';
  static const String _keyPrintGstBreakdown = 'billx_pref_print_gst_breakdown';
  static const String _keyPrintQrCode = 'billx_pref_print_qr_code';
  static const String _keyReceiptFooter = 'billx_pref_receipt_footer';
  static const String _keyPrintCopies = 'billx_pref_print_copies';
  static const String _keyCountry = 'billx_pref_country';
  static const String _keyState = 'billx_pref_state';
  static const String _keyCity = 'billx_pref_city';
  static const String _keyTaxRegistration = 'billx_pref_tax_registration';
  static const String _keyTaxId = 'billx_pref_tax_id';
  static const String _keyInvoiceLayout = 'billx_pref_invoice_layout';
  static const String _keyThermalLayout = 'billx_pref_thermal_layout';
  static const String _keyHasSeenFormatSetup = 'billx_pref_has_seen_format_setup_popup';
  static const String _keyEnableAiAssistant = 'billx_pref_enable_ai_vision_assistant';
  static const String _keyLogoShowOnInvoice = 'billx_pref_logo_show_on_invoice';
  static const String _keyLogoShowOnThermal = 'billx_pref_logo_show_on_thermal';
  static const String _keyLogoPath = 'billx_pref_logo_path';
  static const String _keyPrintPhoneOnInvoice = 'billx_pref_print_phone_on_invoice';
  static const String _keyPrintEmailOnInvoice = 'billx_pref_print_email_on_invoice';
  static const String _keyPrintAddressOnInvoice = 'billx_pref_print_address_on_invoice';
  static const String _keyTaxPricingMode = 'billx_pref_tax_pricing_mode';
  static const String _keyCustomTaxRate = 'billx_pref_custom_tax_rate';
  static const String _keyLanguage = 'billx_pref_language';
  static const String _keyLowStockAlerts = 'billx_pref_low_stock_alerts';
  static const String _keyExpiryAlerts = 'billx_pref_expiry_alerts';
  static const String _keyInventoryCapabilities =
      'billx_pref_inventory_capabilities_v1';
  static const String _keyInventoryCapsCustomized =
      'billx_pref_inventory_caps_customized';
  static const String _keyOnboardingStep = 'billx_pref_onboarding_step';
  static const String _keyLastAuthenticatedPhone = 'billx_last_auth_phone_v1';
  static const String _keyHasSeenWelcome = 'billx_has_seen_welcome_v1';
  static const String _keyBankDetails = 'billx_account_bank_details';
  static const String _keyUpiDetails = 'billx_account_upi_details';
  static const String _keyAcceptedPayments = 'billx_account_accepted_payments';

  static const String _sqlKeyOnboardingPrefs = 'onboarding_preferences_v1';
  static const String _sqlKeyOnboardingStep = 'onboarding_step_v1';
  static const String _sqlKeyBankDetails = 'bank_details_v1';
  static const String _sqlKeyUpiDetails = 'upi_details_v1';
  static const String _sqlKeyAcceptedPayments = 'accepted_payments_v1';

  final SharedPreferences? _prefs;
  final AppDatabase? _database;
  OnboardingPreferences _memoryCache = const OnboardingPreferences();
  bool _memoryHasSeenWelcome = false;
  OnboardingStep? _memoryOnboardingStep;
  String? _memoryLastAuthPhone;
  Map<String, String> _memoryBankDetails = const {};
  Map<String, dynamic> _memoryUpiDetails = const {};
  Map<String, bool> _memoryAcceptedPayments = const {
    'upi': true,
    'bank': true,
    'cash': true,
    'card': false,
  };

  PreferencesLocalDataSourceImpl([this._prefs, this._database]);

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs != null) return _prefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _preferencesToJson(OnboardingPreferences p) {
    final bs = p.barcodeSettings;
    return {
      'billingType': p.billingType.name,
      'businessType': p.businessType.name,
      'businessCategory': p.businessCategory,
      'isCustomCategory': p.isCustomCategory,
      'isOnboardingCompleted': p.isOnboardingCompleted,
      'paperSize': p.paperSize,
      'printerInterface': p.printerInterface,
      'printGstBreakdown': p.printGstBreakdown,
      'printQrCode': p.printQrCode,
      'receiptFooter': p.receiptFooter,
      'printCopies': p.printCopies,
      'country': p.country,
      'state': p.state,
      'city': p.city,
      'taxRegistration': p.taxRegistration,
      'taxId': p.taxId,
      'invoiceLayout': p.invoiceLayout,
      'thermalLayout': p.thermalLayout,
      'hasSeenFormatSetupPopup': p.hasSeenFormatSetupPopup,
      'enableAiVisionAssistant': p.enableAiVisionAssistant,
      'logoShowOnInvoice': p.logoShowOnInvoice,
      'logoShowOnThermal': p.logoShowOnThermal,
      'logoPath': p.logoPath,
      'printPhoneOnInvoice': p.printPhoneOnInvoice,
      'printEmailOnInvoice': p.printEmailOnInvoice,
      'printAddressOnInvoice': p.printAddressOnInvoice,
      'taxPricingMode': p.taxPricingMode,
      'customTaxRate': p.customTaxRate,
      'language': p.language,
      'lowStockAlertsEnabled': p.lowStockAlertsEnabled,
      'expiryAlertsEnabled': p.expiryAlertsEnabled,
      'inventoryCapabilities': p.inventoryCapabilities?.toJson(),
      'inventoryCapabilitiesCustomized': p.inventoryCapabilitiesCustomized,
      'barcodeSettings': {
        'enabled': bs.enabled,
        'defaultType': bs.defaultType.storageKey,
        'autoGenerateOnNewProduct': bs.autoGenerateOnNewProduct,
        'code128Prefix': bs.code128Prefix,
        'labelSize': bs.labelSize.name,
        'customWidthMm': bs.customWidthMm,
        'customHeightMm': bs.customHeightMm,
        'showName': bs.showName,
        'showPrice': bs.showPrice,
        'showCodeText': bs.showCodeText,
        'showBusinessName': bs.showBusinessName,
        'defaultCopies': bs.defaultCopies,
      },
    };
  }

  static OnboardingPreferences _preferencesFromJson(
    Map<String, dynamic> json,
  ) {
    BillingType billingType = BillingType.both;
    final billingStr = json['billingType'] as String?;
    if (billingStr == 'invoice') {
      billingType = BillingType.invoice;
    } else if (billingStr == 'thermal') {
      billingType = BillingType.thermal;
    }

    BusinessType businessType = BusinessType.vendor;
    final bizStr = json['businessType'] as String?;
    if (bizStr == 'services') {
      businessType = BusinessType.services;
    } else if (bizStr == 'both') {
      businessType = BusinessType.both;
    }

    final category =
        (json['businessCategory'] as String?) ?? 'Grocery & Supermarket';
    var isCustom = (json['isCustomCategory'] as bool?) ?? false;
    if (isCustom &&
        businessType != BusinessType.services &&
        (category.toLowerCase().trim() == 'cosmetics & beauty store' ||
            category.toLowerCase().trim() == 'cafe, coffee & snacks')) {
      isCustom = false;
    }

    InventoryCapabilities? inventoryCapabilities;
    final rawCaps = json['inventoryCapabilities'];
    if (rawCaps is Map<String, dynamic>) {
      inventoryCapabilities = InventoryCapabilities.fromJson(
        rawCaps,
        fallback: InventoryCapabilities.minimalFor(
          businessType: businessType,
          category: category,
        ),
      );
    }

    final bsMap = json['barcodeSettings'] as Map<String, dynamic>? ?? const {};
    final barcodeSettings = BarcodeSettings(
      enabled: (bsMap['enabled'] as bool?) ?? false,
      defaultType: BarcodeType.fromStorage(bsMap['defaultType'] as String?),
      autoGenerateOnNewProduct:
          (bsMap['autoGenerateOnNewProduct'] as bool?) ?? true,
      code128Prefix: BarcodeSettings.sanitizePrefix(
        (bsMap['code128Prefix'] as String?) ?? 'BX',
      ),
      labelSize: BarcodeLabelSize.fromStorage(bsMap['labelSize'] as String?),
      customWidthMm: (bsMap['customWidthMm'] as num?)?.toDouble() ?? 50.0,
      customHeightMm: (bsMap['customHeightMm'] as num?)?.toDouble() ?? 30.0,
      showName: (bsMap['showName'] as bool?) ?? true,
      showPrice: (bsMap['showPrice'] as bool?) ?? true,
      showCodeText: (bsMap['showCodeText'] as bool?) ?? true,
      showBusinessName: (bsMap['showBusinessName'] as bool?) ?? false,
      defaultCopies: BarcodeSettings.sanitizeCopies(
        (bsMap['defaultCopies'] as num?)?.toInt() ?? 1,
      ),
    );

    final rawLang = (json['language'] as String?)?.trim();
    return OnboardingPreferences(
      billingType: billingType,
      businessType: businessType,
      businessCategory: category,
      isCustomCategory: isCustom,
      isOnboardingCompleted: (json['isOnboardingCompleted'] as bool?) ?? false,
      paperSize: (json['paperSize'] as String?) ?? '80mm',
      printerInterface: (json['printerInterface'] as String?) ?? 'bluetooth',
      printGstBreakdown: (json['printGstBreakdown'] as bool?) ?? true,
      printQrCode: (json['printQrCode'] as bool?) ?? true,
      receiptFooter: (json['receiptFooter'] as String?) ??
          'Thank you for your business! Visit again.',
      printCopies: (json['printCopies'] as num?)?.toInt() ?? 1,
      country: (json['country'] as String?) ?? 'India',
      state: (json['state'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      taxRegistration: (json['taxRegistration'] as String?) ?? 'Registered',
      taxId: (json['taxId'] as String?) ?? '',
      invoiceLayout: (json['invoiceLayout'] as String?) ?? 'Classic',
      thermalLayout: (json['thermalLayout'] as String?) ?? 'Standard',
      hasSeenFormatSetupPopup:
          (json['hasSeenFormatSetupPopup'] as bool?) ?? false,
      enableAiVisionAssistant:
          (json['enableAiVisionAssistant'] as bool?) ?? true,
      logoShowOnInvoice: (json['logoShowOnInvoice'] as bool?) ?? true,
      logoShowOnThermal: (json['logoShowOnThermal'] as bool?) ?? true,
      logoPath: json['logoPath'] as String?,
      printPhoneOnInvoice: (json['printPhoneOnInvoice'] as bool?) ?? true,
      printEmailOnInvoice: (json['printEmailOnInvoice'] as bool?) ?? true,
      printAddressOnInvoice: (json['printAddressOnInvoice'] as bool?) ?? true,
      barcodeSettings: barcodeSettings,
      taxPricingMode: (json['taxPricingMode'] as String?) ?? 'exclusive',
      customTaxRate: (json['customTaxRate'] as num?)?.toDouble(),
      language:
          (rawLang != null && rawLang.isNotEmpty) ? rawLang : 'English',
      lowStockAlertsEnabled: (json['lowStockAlertsEnabled'] as bool?) ?? true,
      expiryAlertsEnabled: (json['expiryAlertsEnabled'] as bool?) ?? true,
      inventoryCapabilities: inventoryCapabilities,
      inventoryCapabilitiesCustomized:
          (json['inventoryCapabilitiesCustomized'] as bool?) ?? false,
    );
  }

  @override
  Future<OnboardingPreferences> getPreferences() async {
    final db = _database;
    if (db != null) {
      try {
        final rawSql = await db.getBusinessSettingJson(_sqlKeyOnboardingPrefs);
        if (rawSql != null && rawSql.trim().isNotEmpty) {
          final decoded = jsonDecode(rawSql) as Map<String, dynamic>;
          _memoryCache = _preferencesFromJson(decoded);
          return _memoryCache;
        }
      } catch (_) {}
    }

    final prefs = await _getPrefs();
    if (prefs == null) {
      if (db != null && _memoryCache != const OnboardingPreferences()) {
        await _persistPrefsToSql(db, _memoryCache);
      }
      return _memoryCache;
    }

    final billingTypeStr = prefs.getString(_keyBillingType);
    final businessTypeStr = prefs.getString(_keyBusinessType);
    final category = prefs.getString(_keyCategory) ?? 'Grocery & Supermarket';
    var isCustom = prefs.getBool(_keyIsCustom) ?? false;
    final isCompleted = prefs.getBool(_keyOnboardingDone) ?? false;
    final paperSize = prefs.getString(_keyPaperSize) ?? '80mm';
    final printerInterface = prefs.getString(_keyPrinterInterface) ?? 'bluetooth';
    final printGstBreakdown = prefs.getBool(_keyPrintGstBreakdown) ?? true;
    final printQrCode = prefs.getBool(_keyPrintQrCode) ?? true;
    final receiptFooter = prefs.getString(_keyReceiptFooter) ?? 'Thank you for your business! Visit again.';
    final printCopies = prefs.getInt(_keyPrintCopies) ?? 1;
    final country = prefs.getString(_keyCountry) ?? 'India';
    final state = prefs.getString(_keyState) ?? '';
    final city = prefs.getString(_keyCity) ?? '';
    final taxRegistration = prefs.getString(_keyTaxRegistration) ?? 'Registered';
    final taxId = prefs.getString(_keyTaxId) ?? '';
    final invoiceLayout = prefs.getString(_keyInvoiceLayout) ?? 'Classic';
    final thermalLayout = prefs.getString(_keyThermalLayout) ?? 'Standard';
    final hasSeenFormatSetup = prefs.getBool(_keyHasSeenFormatSetup) ?? false;
    final enableAiAssistant = prefs.getBool(_keyEnableAiAssistant) ?? true;
    final logoShowOnInvoice = prefs.getBool(_keyLogoShowOnInvoice) ?? true;
    final logoShowOnThermal = prefs.getBool(_keyLogoShowOnThermal) ?? true;
    final logoPath = prefs.getString(_keyLogoPath);
    final printPhoneOnInvoice = prefs.getBool(_keyPrintPhoneOnInvoice) ?? true;
    final printEmailOnInvoice = prefs.getBool(_keyPrintEmailOnInvoice) ?? true;
    final printAddressOnInvoice = prefs.getBool(_keyPrintAddressOnInvoice) ?? true;
    final taxPricingMode = prefs.getString(_keyTaxPricingMode) ?? 'exclusive';
    final customTaxRate = prefs.containsKey(_keyCustomTaxRate)
        ? prefs.getDouble(_keyCustomTaxRate)
        : null;
    final rawLanguage = prefs.getString(_keyLanguage)?.trim();
    final language =
        (rawLanguage != null && rawLanguage.isNotEmpty) ? rawLanguage : 'English';
    final lowStockAlertsEnabled = prefs.getBool(_keyLowStockAlerts) ?? true;
    final expiryAlertsEnabled = prefs.getBool(_keyExpiryAlerts) ?? true;
    final barcodeSettings =
        BarcodeSettingsModel.fromSharedPreferences(prefs).toEntity();

    BillingType billingType = BillingType.both;
    if (billingTypeStr == 'invoice') {
      billingType = BillingType.invoice;
    } else if (billingTypeStr == 'thermal') {
      billingType = BillingType.thermal;
    }

    BusinessType businessType = BusinessType.vendor;
    if (businessTypeStr == 'services') {
      businessType = BusinessType.services;
    } else if (businessTypeStr == 'both') {
      businessType = BusinessType.both;
    }

    // Heal earlier installs where Cosmetics & Beauty Store or Cafe, Coffee & Snacks
    // could be flagged as a custom "Other" category before existing in all pickers.
    if (isCustom &&
        businessType != BusinessType.services &&
        (category.toLowerCase().trim() == 'cosmetics & beauty store' ||
            category.toLowerCase().trim() == 'cafe, coffee & snacks')) {
      isCustom = false;
      prefs.setBool(_keyIsCustom, false);
    }

    InventoryCapabilities? inventoryCapabilities;
    final rawCaps = prefs.getString(_keyInventoryCapabilities);
    if (rawCaps != null && rawCaps.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCaps) as Map<String, dynamic>;
        final defaults = InventoryCapabilities.minimalFor(
          businessType: businessType,
          category: category,
        );
        inventoryCapabilities = InventoryCapabilities.fromJson(
          decoded,
          fallback: defaults,
        );
      } catch (_) {}
    }
    final inventoryCapabilitiesCustomized =
        prefs.getBool(_keyInventoryCapsCustomized) ?? false;

    _memoryCache = OnboardingPreferences(
      billingType: billingType,
      businessType: businessType,
      businessCategory: category,
      isCustomCategory: isCustom,
      isOnboardingCompleted: isCompleted,
      paperSize: paperSize,
      printerInterface: printerInterface,
      printGstBreakdown: printGstBreakdown,
      printQrCode: printQrCode,
      receiptFooter: receiptFooter,
      printCopies: printCopies,
      country: country,
      state: state,
      city: city,
      taxRegistration: taxRegistration,
      taxId: taxId,
      invoiceLayout: invoiceLayout,
      thermalLayout: thermalLayout,
      hasSeenFormatSetupPopup: hasSeenFormatSetup,
      enableAiVisionAssistant: enableAiAssistant,
      logoShowOnInvoice: logoShowOnInvoice,
      logoShowOnThermal: logoShowOnThermal,
      logoPath: logoPath,
      printPhoneOnInvoice: printPhoneOnInvoice,
      printEmailOnInvoice: printEmailOnInvoice,
      printAddressOnInvoice: printAddressOnInvoice,
      barcodeSettings: barcodeSettings,
      taxPricingMode: taxPricingMode,
      customTaxRate: customTaxRate,
      language: language,
      lowStockAlertsEnabled: lowStockAlertsEnabled,
      expiryAlertsEnabled: expiryAlertsEnabled,
      inventoryCapabilities: inventoryCapabilities,
      inventoryCapabilitiesCustomized: inventoryCapabilitiesCustomized,
    );

    if (db != null) {
      await _persistPrefsToSql(db, _memoryCache);
    }

    return _memoryCache;
  }

  Future<void> _persistPrefsToSql(
    AppDatabase db,
    OnboardingPreferences preferences,
  ) async {
    try {
      await db.upsertBusinessSetting(
        _sqlKeyOnboardingPrefs,
        jsonEncode(_preferencesToJson(preferences)),
      );
    } catch (_) {}
  }

  @override
  Future<void> savePreferences(OnboardingPreferences preferences) async {
    _memoryCache = preferences;
    final db = _database;
    if (db != null) {
      await _persistPrefsToSql(db, preferences);
    }
    final prefs = await _getPrefs();
    if (prefs == null) return;

    try {
      String billingStr = 'both';
      if (preferences.billingType == BillingType.invoice) {
        billingStr = 'invoice';
      } else if (preferences.billingType == BillingType.thermal) {
        billingStr = 'thermal';
      }

      String businessStr = 'vendor';
      if (preferences.businessType == BusinessType.services) {
        businessStr = 'services';
      } else if (preferences.businessType == BusinessType.both) {
        businessStr = 'both';
      }

      await prefs.setString(_keyBillingType, billingStr);
      await prefs.setString(_keyBusinessType, businessStr);
      await prefs.setString(_keyCategory, preferences.businessCategory);
      await prefs.setBool(_keyIsCustom, preferences.isCustomCategory);
      await prefs.setBool(_keyOnboardingDone, preferences.isOnboardingCompleted);
      await prefs.setString(_keyPaperSize, preferences.paperSize);
      await prefs.setString(_keyPrinterInterface, preferences.printerInterface);
      await prefs.setBool(_keyPrintGstBreakdown, preferences.printGstBreakdown);
      await prefs.setBool(_keyPrintQrCode, preferences.printQrCode);
      await prefs.setString(_keyReceiptFooter, preferences.receiptFooter);
      await prefs.setInt(_keyPrintCopies, preferences.printCopies);
      await prefs.setString(_keyCountry, preferences.country);
      await prefs.setString(_keyState, preferences.state);
      await prefs.setString(_keyCity, preferences.city);
      await prefs.setString(_keyTaxRegistration, preferences.taxRegistration);
      await prefs.setString(_keyTaxId, preferences.taxId);
      await prefs.setString(_keyInvoiceLayout, preferences.invoiceLayout);
      await prefs.setString(_keyThermalLayout, preferences.thermalLayout);
      await prefs.setBool(_keyHasSeenFormatSetup, preferences.hasSeenFormatSetupPopup);
      await prefs.setBool(_keyEnableAiAssistant, preferences.enableAiVisionAssistant);
      await prefs.setBool(_keyLogoShowOnInvoice, preferences.logoShowOnInvoice);
      await prefs.setBool(_keyLogoShowOnThermal, preferences.logoShowOnThermal);
      if (preferences.logoPath != null) {
        await prefs.setString(_keyLogoPath, preferences.logoPath!);
      } else {
        await prefs.remove(_keyLogoPath);
      }
      await prefs.setBool(_keyPrintPhoneOnInvoice, preferences.printPhoneOnInvoice);
      await prefs.setBool(_keyPrintEmailOnInvoice, preferences.printEmailOnInvoice);
      await prefs.setBool(_keyPrintAddressOnInvoice, preferences.printAddressOnInvoice);
      await prefs.setString(_keyTaxPricingMode, preferences.taxPricingMode);
      if (preferences.customTaxRate != null) {
        await prefs.setDouble(_keyCustomTaxRate, preferences.customTaxRate!);
      } else {
        await prefs.remove(_keyCustomTaxRate);
      }
      await prefs.setString(_keyLanguage, preferences.language);
      await prefs.setBool(
        _keyLowStockAlerts,
        preferences.lowStockAlertsEnabled,
      );
      await prefs.setBool(
        _keyExpiryAlerts,
        preferences.expiryAlertsEnabled,
      );
      await prefs.setBool(
        _keyInventoryCapsCustomized,
        preferences.inventoryCapabilitiesCustomized,
      );
      if (preferences.inventoryCapabilities != null) {
        await prefs.setString(
          _keyInventoryCapabilities,
          jsonEncode(preferences.inventoryCapabilities!.toJson()),
        );
      } else {
        await prefs.remove(_keyInventoryCapabilities);
      }
      await BarcodeSettingsModel.fromEntity(preferences.barcodeSettings)
          .saveToSharedPreferences(prefs);
    } catch (_) {}
  }

  @override
  Future<bool> isAuthenticated() async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      return false;
    }
    return prefs.getBool(_keyIsAuthenticated) ?? false;
  }

  @override
  Future<void> setAuthenticated(bool value) async {
    final prefs = await _getPrefs();
    await prefs?.setBool(_keyIsAuthenticated, value);
  }

  @override
  Future<String?> getLastAuthenticatedPhone() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryLastAuthPhone;
    return prefs.getString(_keyLastAuthenticatedPhone) ?? _memoryLastAuthPhone;
  }

  @override
  Future<void> setLastAuthenticatedPhone(String phoneNumber) async {
    final trimmed = phoneNumber.trim();
    _memoryLastAuthPhone = trimmed;
    final prefs = await _getPrefs();
    await prefs?.setString(_keyLastAuthenticatedPhone, trimmed);
  }

  @override
  Future<bool> hasSeenWelcome() async {
    if (_memoryHasSeenWelcome) return true;
    final prefs = await _getPrefs();
    if (prefs == null) {
      return _memoryCache.isOnboardingCompleted ||
          (_memoryLastAuthPhone?.trim().isNotEmpty ?? false);
    }
    final seen = (prefs.getBool(_keyHasSeenWelcome) ?? false) ||
        (prefs.getBool(_keyIsAuthenticated) ?? false) ||
        (prefs.getBool(_keyOnboardingDone) ?? false) ||
        (prefs.getString(_keyLastAuthenticatedPhone)?.trim().isNotEmpty ?? false);
    if (seen) {
      _memoryHasSeenWelcome = true;
    }
    return seen;
  }

  @override
  Future<void> setHasSeenWelcome(bool value) async {
    _memoryHasSeenWelcome = value;
    final prefs = await _getPrefs();
    await prefs?.setBool(_keyHasSeenWelcome, value);
  }

  @override
  Future<void> resetOnboardingStateForAccountSwitch() async {
    const freshPrefs = OnboardingPreferences();
    await savePreferences(freshPrefs);
    await setOnboardingStep(OnboardingStep.businessType, allowDowngrade: true);
    await saveBankDetails(const {});
    await saveUpiDetails(const {});
    await saveAcceptedPayments(const {
      'upi': true,
      'bank': true,
      'cash': true,
      'card': false,
    });
  }

  @override
  Future<OnboardingStep?> getOnboardingStep() async {
    final db = _database;
    if (db != null) {
      try {
        final rawSql = await db.getBusinessSettingJson(_sqlKeyOnboardingStep);
        if (rawSql != null && rawSql.trim().isNotEmpty) {
          final parsed = OnboardingStep.fromStorage(
            rawSql.replaceAll('"', '').trim(),
          );
          _memoryOnboardingStep = parsed;
          return parsed;
        }
      } catch (_) {}
    }
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryOnboardingStep;
    final raw = prefs.getString(_keyOnboardingStep);
    if (raw == null || raw.trim().isEmpty) return _memoryOnboardingStep;
    final resolved = OnboardingStep.fromStorage(raw);
    if (db != null) {
      await db.upsertBusinessSetting(_sqlKeyOnboardingStep, resolved.name);
    }
    return resolved;
  }

  @override
  Future<void> setOnboardingStep(
    OnboardingStep step, {
    bool allowDowngrade = false,
  }) async {
    final prefs = await _getPrefs();
    if (!allowDowngrade) {
      final currentPrefs = await getPreferences();
      final isDone = (prefs?.getBool(_keyOnboardingDone) ?? false) ||
          _memoryCache.isOnboardingCompleted ||
          currentPrefs.isOnboardingCompleted;
      final currentStep = await getOnboardingStep();
      if (isDone || currentStep == OnboardingStep.completed) {
        return;
      }
      if (currentStep != null && step.isEarlierThan(currentStep)) {
        return;
      }
    }
    _memoryOnboardingStep = step;
    final db = _database;
    if (db != null) {
      await db.upsertBusinessSetting(_sqlKeyOnboardingStep, step.name);
    }
    await prefs?.setString(_keyOnboardingStep, step.name);
  }

  @override
  Future<Map<String, String>> getBankDetails() async {
    final db = _database;
    if (db != null) {
      try {
        final rawSql = await db.getBusinessSettingJson(_sqlKeyBankDetails);
        if (rawSql != null && rawSql.isNotEmpty) {
          final decoded = jsonDecode(rawSql) as Map<String, dynamic>;
          _memoryBankDetails = decoded.map((k, v) => MapEntry(k, v.toString()));
          return Map.from(_memoryBankDetails);
        }
      } catch (_) {}
    }
    final prefs = await _getPrefs();
    if (prefs == null) return Map.from(_memoryBankDetails);
    final raw = prefs.getString(_keyBankDetails);
    if (raw == null || raw.isEmpty) return Map.from(_memoryBankDetails);
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _memoryBankDetails = decoded.map((k, v) => MapEntry(k, v.toString()));
      if (db != null) {
        await db.upsertBusinessSetting(_sqlKeyBankDetails, raw);
      }
    } catch (_) {}
    return Map.from(_memoryBankDetails);
  }

  @override
  Future<void> saveBankDetails(Map<String, String> details) async {
    _memoryBankDetails = Map.from(details);
    final encoded = jsonEncode(details);
    final db = _database;
    if (db != null) {
      await db.upsertBusinessSetting(_sqlKeyBankDetails, encoded);
    }
    final prefs = await _getPrefs();
    await prefs?.setString(_keyBankDetails, encoded);
  }

  @override
  Future<Map<String, dynamic>> getUpiDetails() async {
    final db = _database;
    if (db != null) {
      try {
        final rawSql = await db.getBusinessSettingJson(_sqlKeyUpiDetails);
        if (rawSql != null && rawSql.isNotEmpty) {
          _memoryUpiDetails = jsonDecode(rawSql) as Map<String, dynamic>;
          return Map.from(_memoryUpiDetails);
        }
      } catch (_) {}
    }
    final prefs = await _getPrefs();
    if (prefs == null) return Map.from(_memoryUpiDetails);
    final raw = prefs.getString(_keyUpiDetails);
    if (raw == null || raw.isEmpty) return Map.from(_memoryUpiDetails);
    try {
      _memoryUpiDetails = jsonDecode(raw) as Map<String, dynamic>;
      if (db != null) {
        await db.upsertBusinessSetting(_sqlKeyUpiDetails, raw);
      }
    } catch (_) {}
    return Map.from(_memoryUpiDetails);
  }

  @override
  Future<void> saveUpiDetails(Map<String, dynamic> details) async {
    _memoryUpiDetails = Map.from(details);
    final encoded = jsonEncode(details);
    final db = _database;
    if (db != null) {
      await db.upsertBusinessSetting(_sqlKeyUpiDetails, encoded);
    }
    final prefs = await _getPrefs();
    await prefs?.setString(_keyUpiDetails, encoded);
  }

  @override
  Future<Map<String, bool>> getAcceptedPayments() async {
    final db = _database;
    if (db != null) {
      try {
        final rawSql = await db.getBusinessSettingJson(_sqlKeyAcceptedPayments);
        if (rawSql != null && rawSql.isNotEmpty) {
          final decoded = jsonDecode(rawSql) as Map<String, dynamic>;
          _memoryAcceptedPayments = decoded.map((k, v) => MapEntry(k, v == true));
          return Map.from(_memoryAcceptedPayments);
        }
      } catch (_) {}
    }
    final prefs = await _getPrefs();
    if (prefs == null) return Map.from(_memoryAcceptedPayments);
    final raw = prefs.getString(_keyAcceptedPayments);
    if (raw == null || raw.isEmpty) return Map.from(_memoryAcceptedPayments);
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _memoryAcceptedPayments = decoded.map((k, v) => MapEntry(k, v == true));
      if (db != null) {
        await db.upsertBusinessSetting(_sqlKeyAcceptedPayments, raw);
      }
    } catch (_) {}
    return Map.from(_memoryAcceptedPayments);
  }

  @override
  Future<void> saveAcceptedPayments(Map<String, bool> methods) async {
    _memoryAcceptedPayments = Map.from(methods);
    final encoded = jsonEncode(methods);
    final db = _database;
    if (db != null) {
      await db.upsertBusinessSetting(_sqlKeyAcceptedPayments, encoded);
    }
    final prefs = await _getPrefs();
    await prefs?.setString(_keyAcceptedPayments, encoded);
  }
}
