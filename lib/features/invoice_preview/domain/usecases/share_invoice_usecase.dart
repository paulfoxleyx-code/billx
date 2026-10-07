import '../repositories/invoice_preview_repository.dart';

/// Use case to share an invoice with the client.
/// Follows Single Responsibility Principle (SRP).
class ShareInvoiceUseCase {
  final InvoicePreviewRepository repository;

  const ShareInvoiceUseCase(this.repository);

  Future<void> call(String invoiceNumber) {
    return repository.shareInvoice(invoiceNumber);
  }
}
