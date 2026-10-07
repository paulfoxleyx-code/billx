import '../entities/invoice_detail.dart';
import '../repositories/invoice_preview_repository.dart';

/// Use case to fetch full invoice preview details by invoice number.
/// Follows Single Responsibility Principle (SRP).
class GetInvoicePreviewUseCase {
  final InvoicePreviewRepository repository;

  const GetInvoicePreviewUseCase(this.repository);

  Future<InvoiceDetail> call(String invoiceNumber) {
    return repository.getInvoiceDetail(invoiceNumber);
  }
}
