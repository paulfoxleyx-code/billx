import 'package:equatable/equatable.dart';
import '../../../../core/config/feature_flags.dart';
import 'barcode_settings.dart';
import 'inventory_capabilities.dart';
export 'barcode_settings.dart';
export 'inventory_capabilities.dart';
export 'onboarding_step.dart';

/// Supported billing output modes in BillX.
enum BillingType {
  invoice,
  thermal,
  both;

  String get displayName {
    switch (this) {
      case BillingType.invoice:
        return 'Standard Invoice';
      case BillingType.thermal:
        return 'Thermal Printing (POS)';
      case BillingType.both:
        return 'Both (Hybrid)';
    }
  }

  String get description {
    switch (this) {
      case BillingType.invoice:
        return 'Formal A4 / PDF / Eco-Compact invoices for GST & tax billing';
      case BillingType.thermal:
        return FeatureFlags.enableUsbPrinting
            ? 'Fast 58mm / 80mm POS thermal receipts via Bluetooth / USB'
            : 'Fast 58mm / 80mm POS thermal receipts via Bluetooth';
      case BillingType.both:
        return 'Switch seamlessly between thermal receipts and formal invoices';
    }
  }

  bool get isInvoiceEnabled => this == BillingType.invoice || this == BillingType.both;
  bool get isThermalEnabled => this == BillingType.thermal || this == BillingType.both;
  bool get isBoth => this == BillingType.both;
}

/// Primary nature of the business.
enum BusinessType {
  vendor,
  services,
  both;

  String get displayName {
    switch (this) {
      case BusinessType.vendor:
        return 'Vendor / Retail / Wholesale';
      case BusinessType.services:
        return 'Services';
      case BusinessType.both:
        return 'Both (Products & Services)';
    }
  }

  String get description {
    switch (this) {
      case BusinessType.vendor:
        return 'Shops selling physical inventory, items, or wholesale goods';
      case BusinessType.services:
        return 'Professionals, agencies, repairs, or service providers';
      case BusinessType.both:
        return 'Businesses providing both physical products and billed services';
    }
  }
}

/// Domain entity representing the merchant's onboarding preferences.
class OnboardingPreferences extends Equatable {
  final BillingType billingType;
  final BusinessType businessType;
  final String businessCategory;
  final bool isCustomCategory;
  final bool isOnboardingCompleted;
  final String paperSize; // '58mm' or '80mm'
  final String printerInterface; // 'bluetooth' or 'usb'
  final bool printGstBreakdown;
  final bool printQrCode;
  final String receiptFooter;
  final int printCopies;
  final String country;
  final String state;
  final String city;
  final String taxRegistration;
  final String taxId;
  final String invoiceLayout; // 'Classic', 'Compact', 'Modern Branded'
  final String thermalLayout; // 'Standard', 'Compact', 'Detailed Tax'
  final bool hasSeenFormatSetupPopup;
  final bool enableAiVisionAssistant;
  final bool logoShowOnInvoice;
  final bool logoShowOnThermal;
  final String? logoPath;
  final bool printPhoneOnInvoice;
  final bool printEmailOnInvoice;
  final bool printAddressOnInvoice;
  final BarcodeSettings barcodeSettings;
  final String taxPricingMode;
  final double? customTaxRate;
  final String language;
  final bool lowStockAlertsEnabled;
  final bool expiryAlertsEnabled;
  final InventoryCapabilities? inventoryCapabilities;
  final bool inventoryCapabilitiesCustomized;

  const OnboardingPreferences({
    this.billingType = BillingType.both,
    this.businessType = BusinessType.vendor,
    this.businessCategory = 'Grocery & Supermarket',
    this.isCustomCategory = false,
    this.isOnboardingCompleted = false,
    this.paperSize = '80mm',
    this.printerInterface = 'bluetooth',
    this.printGstBreakdown = true,
    this.printQrCode = true,
    this.receiptFooter = 'Thank you for your business! Visit again.',
    this.printCopies = 1,
    this.country = 'India',
    this.state = '',
    this.city = '',
    this.taxRegistration = 'Registered',
    this.taxId = '',
    this.invoiceLayout = 'Classic',
    this.thermalLayout = 'Standard',
    this.hasSeenFormatSetupPopup = false,
    this.enableAiVisionAssistant = true,
    this.logoShowOnInvoice = true,
    this.logoShowOnThermal = true,
    this.logoPath,
    this.printPhoneOnInvoice = true,
    this.printEmailOnInvoice = true,
    this.printAddressOnInvoice = true,
    this.barcodeSettings = const BarcodeSettings(),
    this.taxPricingMode = 'exclusive',
    this.customTaxRate,
    this.language = 'English',
    this.lowStockAlertsEnabled = true,
    this.expiryAlertsEnabled = true,
    this.inventoryCapabilities,
    this.inventoryCapabilitiesCustomized = false,
  });

  /// Effective inventory capabilities resolved from explicit overrides or
  /// the minimal baseline for [businessType] + [businessCategory].
  InventoryCapabilities get effectiveInventoryCapabilities =>
      inventoryCapabilities ??
      InventoryCapabilities.minimalFor(
        businessType: businessType,
        category: businessCategory,
      );

  OnboardingPreferences copyWith({
    BillingType? billingType,
    BusinessType? businessType,
    String? businessCategory,
    bool? isCustomCategory,
    bool? isOnboardingCompleted,
    String? paperSize,
    String? printerInterface,
    bool? printGstBreakdown,
    bool? printQrCode,
    String? receiptFooter,
    int? printCopies,
    String? country,
    String? state,
    String? city,
    String? taxRegistration,
    String? taxId,
    String? invoiceLayout,
    String? thermalLayout,
    bool? hasSeenFormatSetupPopup,
    bool? enableAiVisionAssistant,
    bool? logoShowOnInvoice,
    bool? logoShowOnThermal,
    String? logoPath,
    bool? printPhoneOnInvoice,
    bool? printEmailOnInvoice,
    bool? printAddressOnInvoice,
    BarcodeSettings? barcodeSettings,
    String? taxPricingMode,
    double? customTaxRate,
    bool clearCustomTaxRate = false,
    String? language,
    bool? lowStockAlertsEnabled,
    bool? expiryAlertsEnabled,
    InventoryCapabilities? inventoryCapabilities,
    bool clearInventoryCapabilities = false,
    bool? inventoryCapabilitiesCustomized,
  }) {
    return OnboardingPreferences(
      billingType: billingType ?? this.billingType,
      businessType: businessType ?? this.businessType,
      businessCategory: businessCategory ?? this.businessCategory,
      isCustomCategory: isCustomCategory ?? this.isCustomCategory,
      isOnboardingCompleted: isOnboardingCompleted ?? this.isOnboardingCompleted,
      paperSize: paperSize ?? this.paperSize,
      printerInterface: printerInterface ?? this.printerInterface,
      printGstBreakdown: printGstBreakdown ?? this.printGstBreakdown,
      printQrCode: printQrCode ?? this.printQrCode,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      printCopies: printCopies ?? this.printCopies,
      country: country ?? this.country,
      state: state ?? this.state,
      city: city ?? this.city,
      taxRegistration: taxRegistration ?? this.taxRegistration,
      taxId: taxId ?? this.taxId,
      invoiceLayout: invoiceLayout ?? this.invoiceLayout,
      thermalLayout: thermalLayout ?? this.thermalLayout,
      hasSeenFormatSetupPopup: hasSeenFormatSetupPopup ?? this.hasSeenFormatSetupPopup,
      enableAiVisionAssistant: enableAiVisionAssistant ?? this.enableAiVisionAssistant,
      logoShowOnInvoice: logoShowOnInvoice ?? this.logoShowOnInvoice,
      logoShowOnThermal: logoShowOnThermal ?? this.logoShowOnThermal,
      logoPath: logoPath ?? this.logoPath,
      printPhoneOnInvoice: printPhoneOnInvoice ?? this.printPhoneOnInvoice,
      printEmailOnInvoice: printEmailOnInvoice ?? this.printEmailOnInvoice,
      printAddressOnInvoice: printAddressOnInvoice ?? this.printAddressOnInvoice,
      barcodeSettings: barcodeSettings ?? this.barcodeSettings,
      taxPricingMode: taxPricingMode ?? this.taxPricingMode,
      customTaxRate:
          clearCustomTaxRate ? null : (customTaxRate ?? this.customTaxRate),
      language: language ?? this.language,
      lowStockAlertsEnabled:
          lowStockAlertsEnabled ?? this.lowStockAlertsEnabled,
      expiryAlertsEnabled: expiryAlertsEnabled ?? this.expiryAlertsEnabled,
      inventoryCapabilities: clearInventoryCapabilities
          ? null
          : (inventoryCapabilities ?? this.inventoryCapabilities),
      inventoryCapabilitiesCustomized: inventoryCapabilitiesCustomized ??
          this.inventoryCapabilitiesCustomized,
    );
  }

  @override
  List<Object?> get props => [
        billingType,
        businessType,
        businessCategory,
        isCustomCategory,
        isOnboardingCompleted,
        paperSize,
        printerInterface,
        printGstBreakdown,
        printQrCode,
        receiptFooter,
        printCopies,
        country,
        state,
        city,
        taxRegistration,
        taxId,
        invoiceLayout,
        thermalLayout,
        hasSeenFormatSetupPopup,
        enableAiVisionAssistant,
        logoShowOnInvoice,
        logoShowOnThermal,
        logoPath,
        printPhoneOnInvoice,
        printEmailOnInvoice,
        printAddressOnInvoice,
        barcodeSettings,
        taxPricingMode,
        customTaxRate,
        language,
        lowStockAlertsEnabled,
        expiryAlertsEnabled,
        inventoryCapabilities,
        inventoryCapabilitiesCustomized,
      ];
}
