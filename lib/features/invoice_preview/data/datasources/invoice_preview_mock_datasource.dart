import '../models/business_entity_model.dart';
import '../models/client_address_model.dart';
import '../models/invoice_detail_model.dart';
import '../models/invoice_line_item_model.dart';

abstract class InvoicePreviewDataSource {
  Future<InvoiceDetailModel> getInvoiceDetail(String invoiceNumber);
  Future<void> downloadPdf(String invoiceNumber);
  Future<void> shareInvoice(String invoiceNumber);
}

class InvoicePreviewMockDataSource implements InvoicePreviewDataSource {
  @override
  Future<InvoiceDetailModel> getInvoiceDetail(String invoiceNumber) async {
    await Future.delayed(const Duration(milliseconds: 100));

    final isPaid = invoiceNumber != 'INV-2026-049';

    // Default mock data matching the Figma screenshot for INV-2026-048
    return InvoiceDetailModel(
      invoiceNumber: invoiceNumber.isEmpty ? 'INV-2026-048' : invoiceNumber,
      orderNumber: 'ORD-2026-048',
      issuer: const BusinessEntityModel(
        name: 'Ananya Stores',
        initials: 'AS',
        gstin: '32ABCDE1234F1Z5',
      ),
      client: ClientAddressModel(
        clientName: 'Kavya Traders',
        businessName: 'Kavya Retail Pvt Ltd',
        address: 'Market Road, Irinjalakuda, Kerala 680121',
        phone: '+91 98765 43210',
        invoiceDate: DateTime(2026, 9, 17),
      ),
      items: const [
        InvoiceLineItemModel(
          name: 'A4 Copier Paper',
          quantity: 5,
          rate: 400.0,
          amount: 2000.0,
        ),
        InvoiceLineItemModel(
          name: 'Ballpoint Pens',
          quantity: 10,
          rate: 100.0,
          amount: 1000.0,
        ),
      ],
      subtotal: 3000.00,
      discount: 0.00,
      gstPercentage: 18.0,
      gstAmount: 540.00,
      total: 3540.0,
      isPaid: isPaid,
      paymentMethod: 'UPI',
      paymentDate: DateTime(2026, 9, 17),
      note: 'Thank you for your business.',
    );
  }

  @override
  Future<void> downloadPdf(String invoiceNumber) async {
    await Future.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<void> shareInvoice(String invoiceNumber) async {
    await Future.delayed(const Duration(milliseconds: 200));
  }
}
