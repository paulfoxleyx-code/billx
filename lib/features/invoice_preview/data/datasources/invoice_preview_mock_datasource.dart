import '../models/business_entity_model.dart';
import '../models/client_address_model.dart';
import '../models/invoice_detail_model.dart';

abstract class InvoicePreviewDataSource {
  Future<InvoiceDetailModel> getInvoiceDetail(String invoiceNumber);
  Future<void> downloadPdf(String invoiceNumber);
  Future<void> shareInvoice(String invoiceNumber);
}

/// Pure in-memory [InvoicePreviewDataSource] with zero hardcoded dummy records.
class InvoicePreviewMockDataSource implements InvoicePreviewDataSource {
  final Map<String, InvoiceDetailModel> _invoices;
  final InvoiceDetailModel? fallbackInvoice;

  InvoicePreviewMockDataSource({
    Map<String, InvoiceDetailModel>? initialInvoices,
    this.fallbackInvoice,
  }) : _invoices = Map<String, InvoiceDetailModel>.from(initialInvoices ?? const {});

  @override
  Future<InvoiceDetailModel> getInvoiceDetail(String invoiceNumber) async {
    await Future.delayed(const Duration(milliseconds: 50));

    final direct = _invoices[invoiceNumber];
    if (direct != null) return direct;
    if (fallbackInvoice != null) return fallbackInvoice!;

    final now = DateTime.now();
    return InvoiceDetailModel(
      invoiceNumber: invoiceNumber.isEmpty ? 'INV-0001' : invoiceNumber,
      issuer: const BusinessEntityModel(
        name: 'Your Store',
        initials: 'YS',
        gstin: '',
      ),
      client: ClientAddressModel(
        clientName: 'Walk-in Customer',
        address: '',
        invoiceDate: now,
      ),
      items: const [],
      subtotal: 0.0,
      discount: 0.0,
      gstPercentage: 0.0,
      gstAmount: 0.0,
      total: 0.0,
      isPaid: true,
      paymentMethod: 'CASH',
      paymentDate: now,
      note: 'Thank you for your business.',
    );
  }

  @override
  Future<void> downloadPdf(String invoiceNumber) async {
    await Future.delayed(const Duration(milliseconds: 100));
  }

  @override
  Future<void> shareInvoice(String invoiceNumber) async {
    await Future.delayed(const Duration(milliseconds: 100));
  }
}
