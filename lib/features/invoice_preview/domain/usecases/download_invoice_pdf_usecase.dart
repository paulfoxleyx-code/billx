import '../repositories/invoice_preview_repository.dart';

/// Use case to download or generate the PDF for an invoice.
/// Follows Single Responsibility Principle (SRP).
class DownloadInvoicePdfUseCase {
  final InvoicePreviewRepository repository;

  const DownloadInvoicePdfUseCase(this.repository);

  Future<void> call(String invoiceNumber) {
    return repository.downloadPdf(invoiceNumber);
  }
}
