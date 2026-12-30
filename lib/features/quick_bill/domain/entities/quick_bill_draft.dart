import 'package:equatable/equatable.dart';
import '../../../../core/tax/tax_calculator.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/utils/money.dart';
import 'bill_product_item.dart';
import 'customer_selection.dart';

enum PaymentMethodType {
  cash,
  upi,
  credit,
}

/// Aggregate entity for the quick counter bill draft.
class QuickBillDraft extends Equatable {
  final String invoiceNumber;
  final DateTime date;
  final CustomerSelection customer;
  final List<BillProductItem> products;
  final PaymentMethodType paymentMethod;
  final String? paymentReference;
  final String? paymentNotes;
  final double discount;
  final double gstPercentage;
  final String taxPricingMode;
  final String? sellerState;
  final String? placeOfSupply;
  final String countryCode;
  final String currency;

  const QuickBillDraft({
    required this.invoiceNumber,
    required this.date,
    required this.customer,
    required this.products,
    required this.paymentMethod,
    this.paymentReference,
    this.paymentNotes,
    this.discount = 0.0,
    this.gstPercentage = 18.0,
    this.taxPricingMode = 'exclusive',
    this.sellerState,
    this.placeOfSupply,
    this.countryCode = 'IN',
    this.currency = 'INR',
  });

  double get subtotal =>
      products.fold(0.0, (sum, item) => sum + item.lineTotal);

  InvoiceTaxBreakdown computeTaxBreakdown({bool taxRegistered = true}) {
    final resolvedCurrency = currency.isNotEmpty
        ? currency
        : TaxRulesCatalog.resolveCurrencyForCountry(countryCode);
    final lineInputs = products
        .map(
          (p) => TaxLineInput(
            description: p.name,
            hsnSac: p.hsnSac,
            quantity: p.quantity,
            quantityMilli: p.quantityMilli,
            unitPriceMinor:
                Money.fromMajor(p.unitPrice, currency: resolvedCurrency)
                    .minorUnits,
            taxRatePercent: p.gstRate ?? gstPercentage,
          ),
        )
        .toList(growable: false);

    return TaxCalculator.calculate(
      countryCodeOrName: countryCode,
      lines: lineInputs,
      pricingMode: TaxPricingMode.fromStorage(taxPricingMode),
      discountMinor:
          Money.fromMajor(discount, currency: resolvedCurrency).minorUnits,
      sellerState: sellerState,
      placeOfSupplyState: placeOfSupply,
      taxRegistered: taxRegistered,
    );
  }

  double get gstAmount {
    final b = computeTaxBreakdown();
    return Money.fromMinor(b.taxTotalMinor, currency: b.currency).majorUnits;
  }

  double get grandTotal {
    final b = computeTaxBreakdown();
    return Money.fromMinor(b.grandTotalMinor, currency: b.currency).majorUnits;
  }

  QuickBillDraft copyWith({
    String? invoiceNumber,
    DateTime? date,
    CustomerSelection? customer,
    List<BillProductItem>? products,
    PaymentMethodType? paymentMethod,
    String? paymentReference,
    bool clearPaymentReference = false,
    String? paymentNotes,
    bool clearPaymentNotes = false,
    double? discount,
    double? gstPercentage,
    String? taxPricingMode,
    String? sellerState,
    String? placeOfSupply,
    String? countryCode,
    String? currency,
  }) {
    return QuickBillDraft(
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      date: date ?? this.date,
      customer: customer ?? this.customer,
      products: products ?? this.products,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentReference: clearPaymentReference
          ? null
          : (paymentReference ?? this.paymentReference),
      paymentNotes:
          clearPaymentNotes ? null : (paymentNotes ?? this.paymentNotes),
      discount: discount ?? this.discount,
      gstPercentage: gstPercentage ?? this.gstPercentage,
      taxPricingMode: taxPricingMode ?? this.taxPricingMode,
      sellerState: sellerState ?? this.sellerState,
      placeOfSupply: placeOfSupply ?? this.placeOfSupply,
      countryCode: countryCode ?? this.countryCode,
      currency: currency ?? this.currency,
    );
  }

  @override
  List<Object?> get props => [
        invoiceNumber,
        date,
        customer,
        products,
        paymentMethod,
        paymentReference,
        paymentNotes,
        discount,
        gstPercentage,
        taxPricingMode,
        sellerState,
        placeOfSupply,
        countryCode,
        currency,
      ];
}
