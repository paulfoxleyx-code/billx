import '../../../quick_bill/domain/entities/quick_bill_draft.dart';
import '../entities/payment_transaction_record.dart';

/// Repository for querying trackable payment history by Reference ID and
/// recording new Online / Offline payments against invoices.
abstract class PaymentHistoryRepository {
  Future<List<PaymentTransactionRecord>> getAllPayments({
    String? searchQuery,
    PaymentChannel? channelFilter,
    String? methodFilter,
  });

  Future<PaymentTransactionRecord?> findByReferenceId(String referenceId);

  Future<List<PaymentTransactionRecord>> getPaymentsForInvoice(
    String invoiceNumberOrId,
  );

  Future<void> recordQuickBillPayment(
    QuickBillDraft draft, {
    String? resolvedReference,
  });

  Future<PaymentTransactionRecord> recordInvoicePayment({
    required String invoiceNumberOrId,
    required double amount,
    required String method,
    DateTime? paidAt,
    String? referenceId,
    String? notes,
    String? clientName,
    double? invoiceTotalHint,
  });
}
