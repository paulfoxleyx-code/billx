import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/utils/invoice_number_formatter.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities/quote_data.dart';

abstract class QuotesDataSource {
  Future<List<QuoteData>> getQuotes();
  Future<QuoteData> createQuote(QuoteData quote, {DateTime? validUntil});
  Future<String> previewNextQuoteNumber({DateTime? date});
}

/// In-memory [QuotesDataSource] used strictly by `@visibleForTesting` setups.
class QuotesMockDataSource implements QuotesDataSource {
  final List<QuoteData> _quotes;
  int _nextSeq = 1;

  QuotesMockDataSource({List<QuoteData>? initialQuotes})
      : _quotes = List<QuoteData>.from(initialQuotes ?? const []);

  @override
  Future<List<QuoteData>> getQuotes() async => List<QuoteData>.unmodifiable(_quotes);

  @override
  Future<String> previewNextQuoteNumber({DateTime? date}) async {
    return 'QT-${_nextSeq.toString().padLeft(3, '0')}';
  }

  @override
  Future<QuoteData> createQuote(QuoteData quote, {DateTime? validUntil}) async {
    _nextSeq += 1;
    final saved = quote.copyWith(validUntilDate: validUntil ?? quote.validUntilDate);
    _quotes.insert(0, saved);
    return saved;
  }
}

/// Drift SQLite v2-backed [QuotesDataSource] persisting quotations, line items,
/// and sequential `QT` counters via [AppDatabase.createQuoteTransaction].
class QuotesLocalDataSource implements QuotesDataSource {
  final AppDatabase database;
  final SharedPreferences? sharedPreferences;

  const QuotesLocalDataSource({
    required this.database,
    this.sharedPreferences,
  });

  Future<String> _resolveCurrency() async {
    SharedPreferences? prefs = sharedPreferences;
    if (prefs == null) {
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (_) {
        prefs = null;
      }
    }
    final country = prefs?.getString('billx_pref_country') ?? 'India';
    return TaxRulesCatalog.resolveCurrencyForCountry(country);
  }

  static String _displayStatus(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Draft';
    final lower = trimmed.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  QuoteData _rowToQuoteData(
    QuoteEntry row,
    List<QuoteItemEntry> itemRows,
  ) {
    final mappedItems = itemRows
        .map(
          (item) => QuotedItem(
            name: item.descriptionSnapshot,
            quantity: item.quantity,
            unit: item.unitSnapshot,
            unitPrice: Money.fromMinor(
              item.unitPriceMinor,
              currency: row.currency,
            ).majorUnits,
          ),
        )
        .toList(growable: false);

    final validityText = row.validUntil != null
        ? DateFormat('d MMM yyyy').format(row.validUntil!)
        : 'No expiry';

    return QuoteData(
      client: row.clientName,
      number: row.quoteNumber,
      validity: validityText,
      amount: Money.fromMinor(
        row.totalMinor,
        currency: row.currency,
      ).format(includeDecimals: false),
      status: _displayStatus(row.status),
      totalValue: Money.fromMinor(
        row.totalMinor,
        currency: row.currency,
      ).majorUnits,
      items: mappedItems,
      validUntilDate: row.validUntil,
    );
  }

  @override
  Future<List<QuoteData>> getQuotes() async {
    final rows = await database.getAllQuotes();
    rows.sort((a, b) {
      final dateCmp = b.quoteDate.compareTo(a.quoteDate);
      if (dateCmp != 0) return dateCmp;
      return b.createdAt.compareTo(a.createdAt);
    });

    final result = <QuoteData>[];
    for (final row in rows) {
      final itemRows = await database.getQuoteItemsForQuote(row.id);
      result.add(_rowToQuoteData(row, itemRows));
    }
    return List<QuoteData>.unmodifiable(result);
  }

  @override
  Future<String> previewNextQuoteNumber({DateTime? date}) async {
    final targetDate = date ?? DateTime.now();
    final fy = InvoiceNumberFormatter.indiaFinancialYear(targetDate);
    final nextSeq = await database.previewNextSeriesNumber(
      series: 'QT',
      financialYear: fy,
    );
    return InvoiceNumberFormatter.formatInvoiceNumber(
      series: 'QT',
      financialYear: fy,
      sequence: nextSeq,
    );
  }

  @override
  Future<QuoteData> createQuote(QuoteData quote, {DateTime? validUntil}) async {
    final now = DateTime.now();
    final currency = await _resolveCurrency();

    final lineInputs = <QuoteLineInput>[];
    int subtotalMinor = 0;
    for (final item in quote.items) {
      final unitPriceMinor =
          Money.fromMajor(item.unitPrice, currency: currency).minorUnits;
      final lineTotalMinor = unitPriceMinor * item.quantity;
      subtotalMinor += lineTotalMinor;
      lineInputs.add(
        QuoteLineInput(
          description: item.name,
          unit: item.unit,
          quantity: item.quantity,
          unitPriceMinor: unitPriceMinor,
          gstRate: 18.0,
          lineTotalMinor: lineTotalMinor,
        ),
      );
    }

    final int taxTotalMinor;
    final int totalMinor;
    if (lineInputs.isNotEmpty) {
      taxTotalMinor =
          Money.fromMinor(subtotalMinor, currency: currency).percentage(18).minorUnits;
      totalMinor = subtotalMinor + taxTotalMinor;
    } else {
      subtotalMinor =
          Money.fromMajor(quote.totalValue, currency: currency).minorUnits;
      taxTotalMinor = 0;
      totalMinor = subtotalMinor;
    }

    final created = await database.createQuoteTransaction(
      CreateQuoteRequest(
        series: 'QT',
        quoteNumber: null,
        clientName: quote.client,
        quoteDate: now,
        validUntil: validUntil ?? quote.validUntilDate,
        subtotalMinor: subtotalMinor,
        discountTotalMinor: 0,
        taxTotalMinor: taxTotalMinor,
        totalMinor: totalMinor,
        currency: currency,
        status: quote.status.toUpperCase(),
        items: lineInputs,
      ),
    );

    final itemRows = await database.getQuoteItemsForQuote(created.id);
    return _rowToQuoteData(created, itemRows);
  }
}
