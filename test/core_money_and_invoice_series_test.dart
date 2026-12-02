import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/utils/currency_formatter.dart';
import 'package:billx/core/utils/invoice_number_formatter.dart';
import 'package:billx/core/utils/money.dart';
import 'package:billx/core/utils/uuid_generator.dart';

void main() {
  group('Money minor-unit arithmetic', () {
    test('avoids IEEE-754 rounding drift when converting major units', () {
      final itemPrice = Money.fromMajor(19.99);
      expect(itemPrice.minorUnits, 1999);
      expect(itemPrice.majorUnits, 19.99);

      final tax = itemPrice.percentage(18);
      // 1999 * 18% = 359.82 -> rounds to 360 paise
      expect(tax.minorUnits, 360);

      final lineTotal = (itemPrice + tax).multiply(3);
      expect(lineTotal.minorUnits, (1999 + 360) * 3);
      expect(CurrencyFormatter.formatMinor(235900), contains('2,359'));
    });

    test('supports currency-specific scales', () {
      expect(Money.fromMajor(100, currency: 'JPY').minorUnits, 100);
      expect(Money.fromMajor(12.345, currency: 'KWD').minorUnits, 12345);
      expect(Money.fromMajor(10.50, currency: 'USD').minorUnits, 1050);
    });

    test('throws on cross-currency addition', () {
      expect(
        () => Money.fromMajor(10, currency: 'INR') + Money.fromMajor(10, currency: 'USD'),
        throwsArgumentError,
      );
    });
  });

  group('UuidGenerator', () {
    test('generates unique valid RFC 4122 v4 UUIDs', () {
      final uuids = List.generate(100, (_) => UuidGenerator.newUuidV4());
      expect(uuids.toSet(), hasLength(100));
      for (final u in uuids) {
        expect(UuidGenerator.isValidUuidV4(u), isTrue);
      }
    });
  });

  group('InvoiceNumberFormatter India FY & GST 16-char rule', () {
    test('computes Apr-Mar financial year boundaries accurately', () {
      expect(
        InvoiceNumberFormatter.indiaFinancialYear(DateTime(2026, 3, 31, 23, 59)),
        '2025-26',
      );
      expect(
        InvoiceNumberFormatter.indiaFinancialYear(DateTime(2026, 4, 1, 0, 0)),
        '2026-27',
      );
      expect(
        InvoiceNumberFormatter.indiaFinancialYear(DateTime(2027, 1, 15)),
        '2026-27',
      );
    });

    test('keeps formatted invoice numbers <= 16 characters across high counters', () {
      final first = InvoiceNumberFormatter.formatInvoiceNumber(
        series: 'INV',
        financialYear: '2026-27',
        sequence: 1,
      );
      expect(first, 'INV-26-27-0001');
      expect(first.length, lessThanOrEqualTo(16));

      final high = InvoiceNumberFormatter.formatInvoiceNumber(
        series: 'RETAIL',
        financialYear: '2026-27',
        sequence: 123456,
      );
      expect(high.length, lessThanOrEqualTo(16));
      expect(RegExp(r'^[A-Z0-9-]+$').hasMatch(high), isTrue);
    });
  });
}
