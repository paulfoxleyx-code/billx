import '../../../../core/tax/tax_rules_catalog.dart';

/// Configuration for country-specific regional and tax requirements.
class CountryTaxConfig {
  final String id;
  final String name;
  final String flag;
  final String taxSystemName;
  final String stateLabel;
  final String defaultState;
  final String cityLabel;
  final String defaultCity;
  final String taxRegistrationLabel;
  final List<String> taxRegistrationOptions;
  final String defaultTaxRegistration;
  final String taxIdLabel;
  final String defaultTaxId;
  final String taxIdHint;
  final String taxIdDescription;
  final bool hasGst;

  const CountryTaxConfig({
    required this.id,
    required this.name,
    required this.flag,
    required this.taxSystemName,
    required this.stateLabel,
    required this.defaultState,
    required this.cityLabel,
    required this.defaultCity,
    required this.taxRegistrationLabel,
    required this.taxRegistrationOptions,
    required this.defaultTaxRegistration,
    required this.taxIdLabel,
    required this.defaultTaxId,
    required this.taxIdHint,
    required this.taxIdDescription,
    required this.hasGst,
  });

  /// Canonical currency code driven by versioned [TaxRulesCatalog] data.
  String get currencyCode => TaxRulesCatalog.resolveCurrencyForCountry(id);

  /// Whether this country uses per-business custom sales/state rates (US / CA / Other).
  bool get allowsCustomBusinessRate =>
      TaxRulesCatalog.isCustomRateCountry(id);

  /// Versioned tax slab regime active on [date] (India GST 2.0 vs legacy 1.0, etc.).
  TaxSlabVersion activeRegimeOn(DateTime date) =>
      TaxRulesCatalog.activeRegimeFor(countryCodeOrName: id, date: date);

  /// Selectable rates for an invoice dated [invoiceDate].
  ///
  /// For India after Sep 22, 2025 new invoices offer `[0, 5, 18, 40]` only;
  /// retired rates (`12`, `28`) stay selectable only for existing/pre-reform invoices.
  List<double> offeredRatesForInvoice({
    DateTime? invoiceDate,
    bool isExistingInvoice = false,
    double? existingInvoiceRate,
  }) =>
      TaxRulesCatalog.offeredRatesForInvoice(
        countryCodeOrName: id,
        invoiceDate: invoiceDate,
        isExistingInvoice: isExistingInvoice,
        existingInvoiceRate: existingInvoiceRate,
      );

  static const List<CountryTaxConfig> supportedCountries = [
    CountryTaxConfig(
      id: 'IN',
      name: 'India',
      flag: '🇮🇳',
      taxSystemName: 'GST (Goods & Services Tax)',
      stateLabel: 'State',
      defaultState: '',
      cityLabel: 'City',
      defaultCity: '',
      taxRegistrationLabel: 'GST registration',
      taxRegistrationOptions: ['Registered', 'Composition', 'Unregistered'],
      defaultTaxRegistration: 'Registered',
      taxIdLabel: 'GSTIN',
      defaultTaxId: '',
      taxIdHint: '15-digit GSTIN',
      taxIdDescription: 'Goods and Services Tax Identification Number',
      hasGst: true,
    ),
    CountryTaxConfig(
      id: 'AE',
      name: 'United Arab Emirates',
      flag: '🇦🇪',
      taxSystemName: 'VAT (5% Value Added Tax)',
      stateLabel: 'Emirate',
      defaultState: 'Dubai',
      cityLabel: 'City',
      defaultCity: 'Dubai',
      taxRegistrationLabel: 'VAT registration',
      taxRegistrationOptions: ['VAT Registered', 'Exempt / Non-Registered'],
      defaultTaxRegistration: 'VAT Registered',
      taxIdLabel: 'TRN',
      defaultTaxId: '',
      taxIdHint: '15-digit TRN number',
      taxIdDescription: 'Federal Tax Authority Tax Registration Number',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'SA',
      name: 'Saudi Arabia',
      flag: '🇸🇦',
      taxSystemName: 'VAT invoice (15%)',
      stateLabel: 'Province / Region',
      defaultState: 'Riyadh',
      cityLabel: 'City',
      defaultCity: 'Riyadh',
      taxRegistrationLabel: 'VAT registration',
      taxRegistrationOptions: ['VAT Registered', 'Non-Registered'],
      defaultTaxRegistration: 'VAT Registered',
      taxIdLabel: 'VAT Account Number',
      defaultTaxId: '',
      taxIdHint: '15-digit Tax Identification Number',
      taxIdDescription: 'VAT invoice Tax Identification Number',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'US',
      name: 'United States',
      flag: '🇺🇸',
      taxSystemName: 'Sales Tax & EIN',
      stateLabel: 'State',
      defaultState: 'California',
      cityLabel: 'City',
      defaultCity: 'San Francisco',
      taxRegistrationLabel: 'Sales Tax registration',
      taxRegistrationOptions: ['Sales Tax Registered', 'Tax Exempt', 'Not Registered'],
      defaultTaxRegistration: 'Sales Tax Registered',
      taxIdLabel: 'EIN / State Tax ID',
      defaultTaxId: '',
      taxIdHint: 'e.g. 12-3456789 or State ID',
      taxIdDescription: 'Federal Employer Identification Number or State Tax ID',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'GB',
      name: 'United Kingdom',
      flag: '🇬🇧',
      taxSystemName: 'HMRC VAT (20%)',
      stateLabel: 'County / Region',
      defaultState: 'Greater London',
      cityLabel: 'Town / City',
      defaultCity: 'London',
      taxRegistrationLabel: 'VAT status',
      taxRegistrationOptions: ['Standard VAT', 'Flat Rate Scheme', 'Exempt / Below Threshold'],
      defaultTaxRegistration: 'Standard VAT',
      taxIdLabel: 'VAT Registration Number (VRN)',
      defaultTaxId: '',
      taxIdHint: 'e.g. GB 123 4567 89',
      taxIdDescription: '9-digit UK VAT Registration Number',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'CA',
      name: 'Canada',
      flag: '🇨🇦',
      taxSystemName: 'GST / HST',
      stateLabel: 'Province / Territory',
      defaultState: 'Ontario',
      cityLabel: 'City',
      defaultCity: 'Toronto',
      taxRegistrationLabel: 'GST / HST registration',
      taxRegistrationOptions: ['GST / HST Registered', 'Small Supplier (Not Registered)'],
      defaultTaxRegistration: 'GST / HST Registered',
      taxIdLabel: 'Business Number (BN / GST)',
      defaultTaxId: '',
      taxIdHint: 'e.g. 123456789 RT0001',
      taxIdDescription: 'Canada Revenue Agency Business Number',
      hasGst: true,
    ),
    CountryTaxConfig(
      id: 'AU',
      name: 'Australia',
      flag: '🇦🇺',
      taxSystemName: 'Australian GST (10%)',
      stateLabel: 'State / Territory',
      defaultState: 'New South Wales',
      cityLabel: 'City / Suburb',
      defaultCity: 'Sydney',
      taxRegistrationLabel: 'GST registration',
      taxRegistrationOptions: ['GST Registered', 'Not Registered for GST'],
      defaultTaxRegistration: 'GST Registered',
      taxIdLabel: 'ABN (Australian Business Number)',
      defaultTaxId: '',
      taxIdHint: '11-digit ABN number',
      taxIdDescription: '11-digit Australian Business Number',
      hasGst: true,
    ),
    CountryTaxConfig(
      id: 'OTHER',
      name: 'Other Country',
      flag: '🌐',
      taxSystemName: 'Local Tax / Non-GST',
      stateLabel: 'State / Province',
      defaultState: '',
      cityLabel: 'City',
      defaultCity: '',
      taxRegistrationLabel: 'Tax registration',
      taxRegistrationOptions: ['Registered Taxpayer', 'Non-Registered', 'No Tax / Exempt'],
      defaultTaxRegistration: 'Registered Taxpayer',
      taxIdLabel: 'Tax ID / Registration No.',
      defaultTaxId: '',
      taxIdHint: 'National Tax ID or Commercial License',
      taxIdDescription: 'Official business or tax identification number',
      hasGst: false,
    ),
  ];

  /// Resolves CountryTaxConfig from ISO code (e.g. 'IN', 'AE', 'US') or phone dial prefix.
  static CountryTaxConfig fromIsoOrPhone(String? isoCode, [String? phone]) {
    if (isoCode != null && isoCode.trim().isNotEmpty) {
      final codeUpper = isoCode.trim().toUpperCase();
      for (final c in supportedCountries) {
        if (c.id.toUpperCase() == codeUpper) {
          return c;
        }
      }

      // Check European / VAT countries
      const vatCountries = {
        'DE', 'FR', 'IT', 'ES', 'NL', 'BE', 'AT', 'SE', 'PL', 'CH', 'IE', 'PT', 'GR', 'CZ', 'RO', 'DK', 'FI', 'NO'
      };
      if (vatCountries.contains(codeUpper)) {
        return CountryTaxConfig(
          id: codeUpper,
          name: 'Europe',
          flag: '🇪🇺',
          taxSystemName: 'VAT (Value Added Tax)',
          stateLabel: 'State / Region',
          defaultState: '',
          cityLabel: 'City',
          defaultCity: '',
          taxRegistrationLabel: 'VAT registration',
          taxRegistrationOptions: const ['VAT Registered', 'Exempt / Non-Registered'],
          defaultTaxRegistration: 'VAT Registered',
          taxIdLabel: 'VAT Number',
          defaultTaxId: '',
          taxIdHint: 'Enter VAT Identification Number',
          taxIdDescription: 'Value Added Tax Identification Number',
          hasGst: false,
        );
      }

      const gstCountries = {'NZ', 'SG'};
      if (gstCountries.contains(codeUpper)) {
        return CountryTaxConfig(
          id: codeUpper,
          name: codeUpper == 'SG' ? 'Singapore' : 'New Zealand',
          flag: codeUpper == 'SG' ? '🇸🇬' : '🇳🇿',
          taxSystemName: 'Goods and Services Tax (GST)',
          stateLabel: 'Region',
          defaultState: '',
          cityLabel: 'City',
          defaultCity: '',
          taxRegistrationLabel: 'GST registration',
          taxRegistrationOptions: const ['GST Registered', 'Not Registered'],
          defaultTaxRegistration: 'GST Registered',
          taxIdLabel: codeUpper == 'SG' ? 'GST / UEN' : 'GST Number',
          defaultTaxId: '',
          taxIdHint: 'Enter GST Registration Number',
          taxIdDescription: 'Goods and Services Tax Registration Number',
          hasGst: true,
        );
      }

      return supportedCountries.firstWhere(
        (c) => c.id == 'OTHER',
        orElse: () => supportedCountries.last,
      );
    }
    if (phone != null && phone.trim().isNotEmpty) {
      final clean = phone.trim();
      if (clean.startsWith('+91')) return supportedCountries[0]; // India
      if (clean.startsWith('+971')) return supportedCountries[1]; // UAE
      if (clean.startsWith('+966')) return supportedCountries[2]; // Saudi
      if (clean.startsWith('+1')) return supportedCountries[3]; // US
      if (clean.startsWith('+44')) return supportedCountries[4]; // UK
      if (clean.startsWith('+61')) return supportedCountries[6]; // Australia
    }
    return supportedCountries.first;
  }

  /// Resolves CountryTaxConfig from country name (e.g. 'India', 'United States').
  static CountryTaxConfig fromCountryName(String? name) {
    if (name == null || name.trim().isEmpty) {
      return supportedCountries.first;
    }
    final clean = name.trim().toLowerCase();
    for (final c in supportedCountries) {
      if (c.name.toLowerCase() == clean) {
        return c;
      }
    }
    return supportedCountries.first;
  }
}
