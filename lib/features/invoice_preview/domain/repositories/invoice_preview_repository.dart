import '../entities/invoice_detail.dart';

/// Abstract repository contract for Invoice Preview operations.
/// Follows Dependency Inversion Principle (DIP).
abstract class InvoicePreviewRepository {
  Future<InvoiceDetail> getInvoiceDetail(String invoiceNumber);
  Future<void> downloadPdf(String invoiceNumber);
  Future<void> shareInvoice(String invoiceNumber);
}
