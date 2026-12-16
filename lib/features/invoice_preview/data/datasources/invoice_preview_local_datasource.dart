import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/tax/tax_calculator.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../account/data/datasources/account_mock_datasource.dart';
import '../../../account/domain/entities/country_regions_catalog.dart';
import '../../../account/domain/entities/user_profile.dart';
import '../models/business_entity_model.dart';
import '../models/client_address_model.dart';
import '../models/invoice_detail_model.dart';
import '../models/invoice_line_item_model.dart';
import '../services/invoice_pdf_service.dart';
import 'invoice_preview_mock_datasource.dart';

/// Durable local [InvoicePreviewDataSource] reading immutable invoice snapshots
/// and line items directly from Drift v2 ([Invoices] + [InvoiceItems]),
/// backed by [InvoicePdfService].
class InvoicePreviewLocalDataSource implements InvoicePreviewDataSource {
  final AppDatabase database;
  final AccountDataSource accountDataSource;
  final SharedPreferences? sharedPreferences;

  const InvoicePreviewLocalDataSource({
    required this.database,
    required this.accountDataSource,
    this.sharedPreferences,
  });

  Future<SharedPreferences?> _getPrefs() async {
    if (sharedPreferences != null) return sharedPreferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  String _normalizeNumber(String invoiceNumber) =>
      invoiceNumber.trim().replaceFirst(RegExp(r'^#'), '');

  String? _resolveStateToken({
    String? explicitState,
    String? taxId,
    String? address,
  }) {
    final cleanExplicit = (explicitState ?? '').trim();
    if (cleanExplicit.isNotEmpty) return cleanExplicit;

    final cleanTax = (taxId ?? '').trim();
    if (cleanTax.length >= 2 && RegExp(r'^\d{2}').hasMatch(cleanTax)) {
      return cleanTax.substring(0, 2);
    }

    final cleanAddr = (address ?? '').trim().toLowerCase();
    if (cleanAddr.isNotEmpty) {
      for (final state in CountryRegionsCatalog.getStatesForCountry('India')) {
        if (cleanAddr.contains(state.name.toLowerCase())) {
          return state.gstCode ?? state.name;
        }
      }
    }
    return null;
  }

  String _countryFromCurrency(String currency) {
    switch (currency.toUpperCase()) {
      case 'INR':
        return 'IN';
      case 'AED':
        return 'AE';
      case 'SAR':
        return 'SA';
      case 'USD':
        return 'US';
      case 'GBP':
        return 'GB';
      case 'CAD':
        return 'CA';
      case 'AUD':
        return 'AU';
      default:
        return 'OTHER';
    }
  }

  String _taxLabelForCountry(String countryCode) {
    switch (countryCode.toUpperCase()) {
      case 'IN':
        return 'GST';
      case 'AE':
      case 'SA':
      case 'GB':
        return 'VAT';
      case 'US':
        return 'Sales Tax';
      default:
        return 'Tax';
    }
  }

  @override
  Future<InvoiceDetailModel> getInvoiceDetail(String invoiceNumber) async {
    final normalized = _normalizeNumber(invoiceNumber);
    final rows = await database.getAllInvoices();
    final matched = rows.where((r) {
      if (normalized.isEmpty) return true;
      return _normalizeNumber(r.invoiceNumber) == normalized ||
          _normalizeNumber(r.id) == normalized;
    }).toList();

    final profile = await accountDataSource.getUserProfile();
    final prefs = await _getPrefs();

    if (matched.isNotEmpty) {
      final row = matched.last;
      final itemRows = await database.getInvoiceItemsForInvoice(row.id);
      final partyRow = row.partyId != null
          ? await database.getPartyById(row.partyId!)
          : null;

      final storeName = row.businessNameSnapshot.trim().isNotEmpty
          ? row.businessNameSnapshot
          : (profile.storeName.isNotEmpty ? profile.storeName : 'Your Store');
      final storeTaxId = row.businessTaxIdSnapshot.trim().isNotEmpty
          ? row.businessTaxIdSnapshot
          : profile.gstin;
      final storeAddress = row.businessAddressSnapshot.trim().isNotEmpty
          ? row.businessAddressSnapshot
          : profile.address;

      final items = itemRows
          .map(
            (i) => InvoiceLineItemModel(
              name: i.descriptionSnapshot,
              quantity: i.quantity,
              quantityMilli: i.quantityMilli,
              unit: i.unitSnapshot,
              rate: Money.fromMinor(i.unitPriceMinor, currency: row.currency)
                  .majorUnits,
              amount: Money.fromMinor(i.lineTotalMinor, currency: row.currency)
                  .majorUnits,
              hsnSac: i.hsnSacSnapshot,
              gstRate: i.gstRate,
              taxAmount: Money.fromMinor(i.taxAmountMinor, currency: row.currency)
                  .majorUnits,
            ),
          )
          .toList();

      final gstPct = itemRows.isNotEmpty
          ? itemRows.first.gstRate
          : ((row.subtotalMinor - row.discountTotalMinor) > 0 &&
                  row.taxTotalMinor > 0
              ? double.parse(
                  ((row.taxTotalMinor /
                              (row.subtotalMinor - row.discountTotalMinor)) *
                          100.0)
                      .toStringAsFixed(2),
                )
              : 0.0);

      final prefCountry = prefs?.getString('billx_pref_country');
      final resolvedCountry = (prefCountry != null && prefCountry.trim().isNotEmpty)
          ? TaxRulesCatalog.normalizeCountryCode(prefCountry)
          : _countryFromCurrency(row.currency);

      final sellerState = _resolveStateToken(
        explicitState: prefs?.getString('billx_pref_state'),
        taxId: storeTaxId,
        address: storeAddress,
      );
      final placeOfSupply = _resolveStateToken(
        explicitState: partyRow?.stateCode,
        taxId: row.customerTaxIdSnapshot,
        address: row.customerAddressSnapshot.isNotEmpty
            ? row.customerAddressSnapshot
            : partyRow?.businessAddress,
      );

      final supplyType = TaxCalculator.resolveSupplyType(
        countryCodeOrName: resolvedCountry,
        sellerState: sellerState,
        placeOfSupplyState: placeOfSupply,
      );

      int cgstMinor = 0;
      int sgstMinor = 0;
      int igstMinor = 0;
      if (supplyType == SupplyType.intraState) {
        cgstMinor = row.taxTotalMinor ~/ 2;
        sgstMinor = row.taxTotalMinor - cgstMinor;
      } else if (supplyType == SupplyType.interState) {
        igstMinor = row.taxTotalMinor;
      }

      final grossMinorSum = itemRows.fold<int>(
        0,
        (sum, e) =>
            sum +
            QuantityFormatter.computeLineTotalMinor(
              unitPriceMinor: e.unitPriceMinor,
              quantityMilli: e.quantityMilli ?? (e.quantity * 1000),
            ),
      );
      final pricingMode = (itemRows.isNotEmpty &&
              row.taxTotalMinor > 0 &&
              row.subtotalMinor < grossMinorSum)
          ? 'inclusive'
          : (prefs?.getString('billx_pref_tax_pricing_mode') ?? 'exclusive');

      final isPaid = AppDatabase.deriveEffectiveStatus(row) == 'PAID';

      return InvoiceDetailModel(
        invoiceNumber: row.invoiceNumber,
        issuer: BusinessEntityModel(
          name: storeName,
          initials: UserProfile.computeInitials(storeName),
          gstin: storeTaxId,
          address: storeAddress,
        ),
        client: ClientAddressModel(
          clientName: row.customerNameSnapshot.trim().isNotEmpty
              ? row.customerNameSnapshot
              : row.clientName,
          address: row.customerAddressSnapshot,
          invoiceDate: row.invoiceDate,
        ),
        items: items,
        subtotal: Money.fromMinor(row.subtotalMinor, currency: row.currency)
            .majorUnits,
        discount: Money.fromMinor(row.discountTotalMinor, currency: row.currency)
            .majorUnits,
        gstPercentage: gstPct,
        gstAmount: Money.fromMinor(row.taxTotalMinor, currency: row.currency)
            .majorUnits,
        total:
            Money.fromMinor(row.totalMinor, currency: row.currency).majorUnits,
        isPaid: isPaid,
        paymentMethod: row.paymentMethod,
        paymentDate: row.invoiceDate,
        note: row.notes ?? 'Thank you for your business.',
        currency: row.currency,
        taxPricingMode: pricingMode,
        sellerState: sellerState,
        placeOfSupply: placeOfSupply,
        cgstAmount: Money.fromMinor(cgstMinor, currency: row.currency).majorUnits,
        sgstAmount: Money.fromMinor(sgstMinor, currency: row.currency).majorUnits,
        igstAmount: Money.fromMinor(igstMinor, currency: row.currency).majorUnits,
        taxLabel: _taxLabelForCountry(resolvedCountry),
      );
    }

    final issuerName =
        profile.storeName.isNotEmpty ? profile.storeName : 'Your Store';
    return InvoiceDetailModel(
      invoiceNumber: invoiceNumber.isEmpty ? 'INV-0001' : invoiceNumber,
      issuer: BusinessEntityModel(
        name: issuerName,
        initials: UserProfile.computeInitials(issuerName),
        gstin: profile.gstin,
        address: profile.address,
      ),
      client: ClientAddressModel(
        clientName: 'Walk-in Customer',
        address: '',
        invoiceDate: DateTime.now(),
      ),
      items: const [],
      subtotal: 0.0,
      discount: 0.0,
      gstPercentage: 0.0,
      gstAmount: 0.0,
      total: 0.0,
      isPaid: true,
      paymentMethod: 'CASH',
      paymentDate: DateTime.now(),
      note: 'Thank you for your business.',
    );
  }

  Future<String> _resolveLayout() async {
    final prefs = await _getPrefs();
    final layout = prefs?.getString('billx_pref_invoice_layout');
    if (layout != null && layout.trim().isNotEmpty) {
      return layout;
    }
    return 'Classic';
  }

  @override
  Future<void> downloadPdf(String invoiceNumber) async {
    final detail = await getInvoiceDetail(invoiceNumber);
    final layout = await _resolveLayout();
    await InvoicePdfService.downloadInvoicePdf(
      invoice: detail,
      layout: layout,
    );
  }

  @override
  Future<void> shareInvoice(String invoiceNumber) async {
    final detail = await getInvoiceDetail(invoiceNumber);
    final layout = await _resolveLayout();
    await InvoicePdfService.sharePdfDocument(
      invoice: detail,
      layout: layout,
    );
  }
}
