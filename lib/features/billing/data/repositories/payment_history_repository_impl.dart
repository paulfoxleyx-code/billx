import '../../../quick_bill/domain/entities/quick_bill_draft.dart';
import '../../domain/entities/payment_transaction_record.dart';
import '../../domain/repositories/payment_history_repository.dart';
import '../datasources/payment_history_datasource.dart';

class PaymentHistoryRepositoryImpl implements PaymentHistoryRepository {
  final PaymentHistoryDataSource dataSource;

  const PaymentHistoryRepositoryImpl({required this.dataSource});

  @override
  Future<List<PaymentTransactionRecord>> getAllPayments({
    String? searchQuery,
    PaymentChannel? channelFilter,
    String? methodFilter,
  }) {
    return dataSource.getAllPayments(
      searchQuery: searchQuery,
      channelFilter: channelFilter,
      methodFilter: methodFilter,
    );
  }

  @override
  Future<PaymentTransactionRecord?> findByReferenceId(String referenceId) {
    return dataSource.findByReferenceId(referenceId);
  }

  @override
  Future<List<PaymentTransactionRecord>> getPaymentsForInvoice(
    String invoiceNumberOrId,
  ) {
    return dataSource.getPaymentsForInvoice(invoiceNumberOrId);
  }

  @override
  Future<void> recordQuickBillPayment(
    QuickBillDraft draft, {
    String? resolvedReference,
  }) {
    return dataSource.recordQuickBillPayment(
      draft,
      resolvedReference: resolvedReference,
    );
  }

  @override
  Future<PaymentTransactionRecord> recordInvoicePayment({
    required String invoiceNumberOrId,
    required double amount,
    required String method,
    DateTime? paidAt,
    String? referenceId,
    String? notes,
    String? clientName,
    double? invoiceTotalHint,
  }) {
    return dataSource.recordInvoicePayment(
      invoiceNumberOrId: invoiceNumberOrId,
      amount: amount,
      method: method,
      paidAt: paidAt,
      referenceId: referenceId,
      notes: notes,
      clientName: clientName,
      invoiceTotalHint: invoiceTotalHint,
    );
  }
}
