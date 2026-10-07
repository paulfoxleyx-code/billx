import '../../domain/entities/invoice_detail.dart';
import '../../domain/repositories/invoice_preview_repository.dart';
import '../datasources/invoice_preview_mock_datasource.dart';

class InvoicePreviewRepositoryImpl implements InvoicePreviewRepository {
  final InvoicePreviewDataSource dataSource;

  const InvoicePreviewRepositoryImpl({required this.dataSource});

  @override
  Future<InvoiceDetail> getInvoiceDetail(String invoiceNumber) {
    return dataSource.getInvoiceDetail(invoiceNumber);
  }

  @override
  Future<void> downloadPdf(String invoiceNumber) {
    return dataSource.downloadPdf(invoiceNumber);
  }

  @override
  Future<void> shareInvoice(String invoiceNumber) {
    return dataSource.shareInvoice(invoiceNumber);
  }
}
