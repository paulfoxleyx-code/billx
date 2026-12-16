import '../utils/money.dart';
import '../utils/quantity_formatter.dart';
import '../../features/account/domain/entities/country_regions_catalog.dart';
import 'tax_rules_catalog.dart';

enum TaxPricingMode {
  exclusive,
  inclusive;

  static TaxPricingMode fromStorage(String? raw) {
    final clean = (raw ?? '').trim().toLowerCase();
    if (clean == 'inclusive' || clean.contains('inclusive')) {
      return TaxPricingMode.inclusive;
    }
    return TaxPricingMode.exclusive;
  }

  String get displayLabel => this == TaxPricingMode.inclusive
      ? 'Inclusive of Tax'
      : 'Exclusive of Tax';
}

enum SupplyType {
  /// India intra-state supply: split equally into CGST + SGST.
  intraState,

  /// India inter-state supply: charged as single IGST.
  interState,

  /// Non-India VAT / Sales Tax supply.
  standard,
}

class TaxLineInput {
  final String description;
  final String? hsnSac;
  final int quantity;
  final int? quantityMilli;
  final int unitPriceMinor;
  final double taxRatePercent;

  const TaxLineInput({
    required this.description,
    this.hsnSac,
    required this.quantity,
    this.quantityMilli,
    required this.unitPriceMinor,
    required this.taxRatePercent,
  });

  int get effectiveQuantityMilli => quantityMilli ?? (quantity * 1000);
}

class TaxLineBreakdown {
  final String description;
  final String? hsnSac;
  final int quantity;
  final int? quantityMilli;
  final int unitPriceMinor;
  final int grossBeforeDiscountMinor;
  final int discountMinor;
  final int taxableMinor;
  final double taxRatePercent;
  final int taxMinor;
  final int lineTotalMinor;

  const TaxLineBreakdown({
    required this.description,
    this.hsnSac,
    required this.quantity,
    this.quantityMilli,
    required this.unitPriceMinor,
    required this.grossBeforeDiscountMinor,
    required this.discountMinor,
    required this.taxableMinor,
    required this.taxRatePercent,
    required this.taxMinor,
    required this.lineTotalMinor,
  });
}

class InvoiceTaxBreakdown {
  final TaxPricingMode pricingMode;
  final SupplyType supplyType;
  final String currency;
  final int subtotalMinor;
  final int discountMinor;
  final int taxableTotalMinor;
  final int taxTotalMinor;
  final int cgstMinor;
  final int sgstMinor;
  final int igstMinor;
  final int grandTotalMinor;
  final String? sellerState;
  final String? placeOfSupplyState;
  final List<TaxLineBreakdown> lines;

  const InvoiceTaxBreakdown({
    required this.pricingMode,
    required this.supplyType,
    required this.currency,
    required this.subtotalMinor,
    required this.discountMinor,
    required this.taxableTotalMinor,
    required this.taxTotalMinor,
    required this.cgstMinor,
    required this.sgstMinor,
    required this.igstMinor,
    required this.grandTotalMinor,
    this.sellerState,
    this.placeOfSupplyState,
    required this.lines,
  });
}

/// Authoritative minor-unit tax calculator supporting:
/// - Exclusive vs Inclusive pricing
/// - Proportional bill discount distribution across lines
/// - India CGST+SGST (intra-state) vs IGST (inter-state via seller state and
///   place of supply)
///
/// Documented Rounding Rule:
/// All taxable and tax amounts are computed in integer minor units using
/// symmetric **Half-Up** rounding (`(num + denom ~/ 2) ~/ denom`).
/// When splitting intra-state GST into CGST and SGST,
/// `cgstMinor = taxTotalMinor ~/ 2` and `sgstMinor = taxTotalMinor - cgstMinor`
/// so `cgstMinor + sgstMinor == taxTotalMinor` always holds to the exact paisa.
class TaxCalculator {
  const TaxCalculator._();

  /// Half-up integer division for non-negative numerators.
  static int roundHalfUp(int numerator, int denominator) {
    if (denominator <= 0) {
      throw ArgumentError.value(denominator, 'denominator', 'Must be > 0');
    }
    if (numerator <= 0) return 0;
    return (numerator + (denominator ~/ 2)) ~/ denominator;
  }

  /// Determines India GST supply type from [sellerState] and [placeOfSupplyState].
  ///
  /// Matches either exact state name (case-insensitive) or 2-digit GST state
  /// code (via [CountryRegionsCatalog.getGstCodeForState]). Missing buyer place
  /// of supply (walk-in counter sale) defaults to [SupplyType.intraState].
  static SupplyType resolveSupplyType({
    required String? countryCodeOrName,
    String? sellerState,
    String? placeOfSupplyState,
  }) {
    final code = TaxRulesCatalog.normalizeCountryCode(countryCodeOrName);
    if (code != 'IN') return SupplyType.standard;

    final cleanSeller = _normalizeIndianStateToken(sellerState);
    final cleanPos = _normalizeIndianStateToken(placeOfSupplyState);
    if (cleanSeller.isEmpty || cleanPos.isEmpty) {
      return SupplyType.intraState;
    }
    return cleanSeller == cleanPos
        ? SupplyType.intraState
        : SupplyType.interState;
  }

  static String _normalizeIndianStateToken(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return '';
    if (RegExp(r'^\d{2}$').hasMatch(trimmed)) return trimmed;
    final code = CountryRegionsCatalog.getGstCodeForState(trimmed);
    if (code != null && code.isNotEmpty) return code;
    return trimmed.toLowerCase();
  }

  static InvoiceTaxBreakdown calculate({
    required String? countryCodeOrName,
    required List<TaxLineInput> lines,
    TaxPricingMode pricingMode = TaxPricingMode.exclusive,
    int discountMinor = 0,
    String? sellerState,
    String? placeOfSupplyState,
    bool taxRegistered = true,
  }) {
    final currency =
        TaxRulesCatalog.resolveCurrencyForCountry(countryCodeOrName);
    final supplyType = resolveSupplyType(
      countryCodeOrName: countryCodeOrName,
      sellerState: sellerState,
      placeOfSupplyState: placeOfSupplyState,
    );

    final grossList = lines
        .map(
          (line) => QuantityFormatter.computeLineTotalMinor(
            unitPriceMinor: line.unitPriceMinor,
            quantityMilli: line.effectiveQuantityMilli,
          ),
        )
        .toList(growable: false);
    final totalGrossMinor = grossList.fold<int>(0, (sum, v) => sum + v);
    final clampedDiscount = discountMinor.clamp(0, totalGrossMinor);

    final allocatedDiscounts = _allocateDiscountAcrossLines(
      grossList: grossList,
      totalGrossMinor: totalGrossMinor,
      totalDiscountMinor: clampedDiscount,
    );

    var taxableSum = 0;
    var taxSum = 0;
    var grandTotalSum = 0;
    final breakdowns = <TaxLineBreakdown>[];

    for (var i = 0; i < lines.length; i++) {
      final item = lines[i];
      final gross = grossList[i];
      final lineDiscount = allocatedDiscounts[i];
      final afterDiscount = (gross - lineDiscount).clamp(0, gross);
      final rate = taxRegistered ? item.taxRatePercent.clamp(0.0, 100.0) : 0.0;
      final rateBp = (rate * 100).round(); // 18% -> 1800 basis points

      final int taxable;
      final int tax;
      final int lineTotal;

      if (rateBp <= 0 || afterDiscount == 0) {
        taxable = afterDiscount;
        tax = 0;
        lineTotal = afterDiscount;
      } else if (pricingMode == TaxPricingMode.exclusive) {
        taxable = afterDiscount;
        tax = Money.fromMinor(taxable, currency: currency)
            .percentage(rate)
            .minorUnits;
        lineTotal = taxable + tax;
      } else {
        // Inclusive: price after discount already includes GST/VAT.
        taxable = roundHalfUp(afterDiscount * 10000, 10000 + rateBp);
        tax = afterDiscount - taxable;
        lineTotal = afterDiscount;
      }

      taxableSum += taxable;
      taxSum += tax;
      grandTotalSum += lineTotal;

      breakdowns.add(
        TaxLineBreakdown(
          description: item.description,
          hsnSac: item.hsnSac,
          quantity: item.quantity,
          quantityMilli: item.quantityMilli,
          unitPriceMinor: item.unitPriceMinor,
          grossBeforeDiscountMinor: gross,
          discountMinor: lineDiscount,
          taxableMinor: taxable,
          taxRatePercent: rate,
          taxMinor: tax,
          lineTotalMinor: lineTotal,
        ),
      );
    }

    int cgstMinor = 0;
    int sgstMinor = 0;
    int igstMinor = 0;

    if (supplyType == SupplyType.intraState) {
      cgstMinor = taxSum ~/ 2;
      sgstMinor = taxSum - cgstMinor;
    } else if (supplyType == SupplyType.interState) {
      igstMinor = taxSum;
    }

    // In exclusive mode, subtotal displayed is pre-discount pre-tax gross;
    // in inclusive mode, subtotal displayed is taxable base + discount so
    // subtotal - discount + tax == grandTotal holds consistently when itemized.
    final subtotalMinor = pricingMode == TaxPricingMode.exclusive
        ? totalGrossMinor
        : taxableSum + clampedDiscount;

    return InvoiceTaxBreakdown(
      pricingMode: pricingMode,
      supplyType: supplyType,
      currency: currency,
      subtotalMinor: subtotalMinor,
      discountMinor: clampedDiscount,
      taxableTotalMinor: taxableSum,
      taxTotalMinor: taxSum,
      cgstMinor: cgstMinor,
      sgstMinor: sgstMinor,
      igstMinor: igstMinor,
      grandTotalMinor: grandTotalSum,
      sellerState: sellerState,
      placeOfSupplyState: placeOfSupplyState,
      lines: List<TaxLineBreakdown>.unmodifiable(breakdowns),
    );
  }

  static List<int> _allocateDiscountAcrossLines({
    required List<int> grossList,
    required int totalGrossMinor,
    required int totalDiscountMinor,
  }) {
    if (linesAllZero(grossList) || totalDiscountMinor <= 0) {
      return List<int>.filled(grossList.length, 0);
    }
    var remaining = totalDiscountMinor;
    final out = List<int>.filled(grossList.length, 0);
    for (var i = 0; i < grossList.length; i++) {
      if (i == grossList.length - 1) {
        out[i] = remaining.clamp(0, grossList[i]);
      } else {
        final share =
            roundHalfUp(totalDiscountMinor * grossList[i], totalGrossMinor)
                .clamp(0, remaining)
                .clamp(0, grossList[i]);
        out[i] = share;
        remaining -= share;
      }
    }
    return out;
  }

  static bool linesAllZero(List<int> list) =>
      list.isEmpty || list.every((v) => v <= 0);
}
