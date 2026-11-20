import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/onboarding_preferences.dart';

abstract class PreferencesLocalDataSource {
  Future<OnboardingPreferences> getPreferences();
  Future<void> savePreferences(OnboardingPreferences preferences);
  Future<bool> isAuthenticated();
  Future<void> setAuthenticated(bool value);
  Future<String?> getAuthToken();
  Future<void> saveAuthToken(String token);
  Future<void> clearAuthToken();
  Future<String?> getOnboardingStep();
  Future<void> setOnboardingStep(String step);
}

class PreferencesMockDataSource implements PreferencesLocalDataSource {
  OnboardingPreferences _preferences;
  bool _isAuthenticated = false;
  String? _onboardingStep;

  PreferencesMockDataSource([OnboardingPreferences? initial, bool? authenticated])
      : _preferences = initial ??
            OnboardingPreferences(
              isOnboardingCompleted: authenticated ?? false,
            ),
        _isAuthenticated = authenticated ?? (initial?.isOnboardingCompleted ?? false);

  @override
  Future<OnboardingPreferences> getPreferences() async => _preferences;

  @override
  Future<void> savePreferences(OnboardingPreferences preferences) async {
    _preferences = preferences;
  }

  @override
  Future<bool> isAuthenticated() async =>
      _isAuthenticated || _preferences.isOnboardingCompleted;

  @override
  Future<void> setAuthenticated(bool value) async {
    _isAuthenticated = value;
    if (!value) {
      _preferences = _preferences.copyWith(isOnboardingCompleted: false);
      _onboardingStep = null;
    } else {
      _preferences = _preferences.copyWith(isOnboardingCompleted: true);
    }
  }

  String? _token;

  @override
  Future<String?> getAuthToken() async => _token;

  @override
  Future<void> saveAuthToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearAuthToken() async {
    _token = null;
  }

  @override
  Future<String?> getOnboardingStep() async => _onboardingStep;

  @override
  Future<void> setOnboardingStep(String step) async {
    _onboardingStep = step;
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
  static const String _keyInvoiceLayout = 'billx_pref_invoice_layout';
  static const String _keyThermalLayout = 'billx_pref_thermal_layout';
  static const String _keyHasSeenFormatSetup = 'billx_pref_has_seen_format_setup_popup';
  static const String _keyEnableAiAssistant = 'billx_pref_enable_ai_vision_assistant';
  static const String _keyLogoShowOnInvoice = 'billx_pref_logo_show_on_invoice';
  static const String _keyLogoShowOnThermal = 'billx_pref_logo_show_on_thermal';
  static const String _keyLogoPath = 'billx_pref_logo_path';
  static const String _keyAuthToken = 'billx_auth_jwt_token';
  static const String _keyOnboardingStep = 'billx_pref_onboarding_step';

  final SharedPreferences? _prefs;
  OnboardingPreferences _memoryCache = const OnboardingPreferences();

  PreferencesLocalDataSourceImpl([this._prefs]);

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs != null) return _prefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<OnboardingPreferences> getPreferences() async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      return _memoryCache;
    }

    final billingTypeStr = prefs.getString(_keyBillingType);
    final businessTypeStr = prefs.getString(_keyBusinessType);
    final category = prefs.getString(_keyCategory) ?? 'Grocery & Supermarket';
    final isCustom = prefs.getBool(_keyIsCustom) ?? false;
    final isCompleted = prefs.getBool(_keyOnboardingDone) ?? false;
    final paperSize = prefs.getString(_keyPaperSize) ?? '80mm';
    final printerInterface = prefs.getString(_keyPrinterInterface) ?? 'bluetooth';
    final printGstBreakdown = prefs.getBool(_keyPrintGstBreakdown) ?? true;
    final printQrCode = prefs.getBool(_keyPrintQrCode) ?? true;
    final receiptFooter = prefs.getString(_keyReceiptFooter) ?? 'Thank you for your business! Visit again.';
    final printCopies = prefs.getInt(_keyPrintCopies) ?? 1;
    final invoiceLayout = prefs.getString(_keyInvoiceLayout) ?? 'Classic';
    final thermalLayout = prefs.getString(_keyThermalLayout) ?? 'Standard';
    final hasSeenFormatSetup = prefs.getBool(_keyHasSeenFormatSetup) ?? false;
    final enableAiAssistant = prefs.getBool(_keyEnableAiAssistant) ?? true;
    final logoShowOnInvoice = prefs.getBool(_keyLogoShowOnInvoice) ?? true;
    final logoShowOnThermal = prefs.getBool(_keyLogoShowOnThermal) ?? true;
    final logoPath = prefs.getString(_keyLogoPath);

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
      invoiceLayout: invoiceLayout,
      thermalLayout: thermalLayout,
      hasSeenFormatSetupPopup: hasSeenFormatSetup,
      enableAiVisionAssistant: enableAiAssistant,
      logoShowOnInvoice: logoShowOnInvoice,
      logoShowOnThermal: logoShowOnThermal,
      logoPath: logoPath,
    );

    return _memoryCache;
  }

  @override
  Future<void> savePreferences(OnboardingPreferences preferences) async {
    _memoryCache = preferences;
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
    } catch (_) {}
  }

  @override
  Future<bool> isAuthenticated() async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      return _memoryCache.isOnboardingCompleted;
    }
    final isAuth = prefs.getBool(_keyIsAuthenticated) ?? false;
    final isOnboardingDone = prefs.getBool(_keyOnboardingDone) ?? false;
    return isAuth || isOnboardingDone;
  }

  @override
  Future<void> setAuthenticated(bool value) async {
    final prefs = await _getPrefs();
    if (prefs != null) {
      await prefs.setBool(_keyIsAuthenticated, value);
      if (!value) {
        await prefs.setBool(_keyOnboardingDone, false);
        await prefs.remove(_keyOnboardingStep);
        _memoryCache = _memoryCache.copyWith(isOnboardingCompleted: false);
      }
    }
  }

  @override
  Future<String?> getAuthToken() async {
    final prefs = await _getPrefs();
    return prefs?.getString(_keyAuthToken);
  }

  @override
  Future<void> saveAuthToken(String token) async {
    final prefs = await _getPrefs();
    await prefs?.setString(_keyAuthToken, token);
  }

  @override
  Future<void> clearAuthToken() async {
    final prefs = await _getPrefs();
    await prefs?.remove(_keyAuthToken);
    await prefs?.remove(_keyOnboardingStep);
  }

  @override
  Future<String?> getOnboardingStep() async {
    final prefs = await _getPrefs();
    return prefs?.getString(_keyOnboardingStep);
  }

  @override
  Future<void> setOnboardingStep(String step) async {
    final prefs = await _getPrefs();
    await prefs?.setString(_keyOnboardingStep, step);
  }
}
