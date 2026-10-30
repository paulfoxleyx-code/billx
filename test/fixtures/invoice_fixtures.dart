import 'package:billx/features/invoice_preview/domain/entities/business_entity.dart';
import 'package:billx/features/invoice_preview/domain/entities/client_address.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_detail.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_line_item.dart';

final testInvoiceDetail047 = InvoiceDetail(
  invoiceNumber: 'INV-2026-047',
  orderNumber: 'ORD-2026-047',
  issuer: const BusinessEntity(
    name: 'Acme Corp',
    initials: 'AC',
    gstin: 'US-TAX-98765432',
  ),
  client: ClientAddress(
    clientName: 'Alex Morgan',
    address: '100 Market Street, Suite 400',
    phone: '+1 555-019-2834',
    invoiceDate: DateTime(2026, 9, 17),
  ),
  items: const [
    InvoiceLineItem(
      name: 'Hardbound Notebook',
      quantity: 25,
      rate: 86.0,
      amount: 2150.0,
    ),
  ],
  subtotal: 2150.0,
  discount: 0.0,
  gstPercentage: 0.0,
  gstAmount: 0.0,
  total: 2150.0,
  isPaid: false,
  paymentMethod: 'Pending',
  paymentDate: DateTime(2026, 9, 17),
  note: 'Thank you for your business.',
);
