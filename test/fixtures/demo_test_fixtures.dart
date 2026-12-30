import 'package:billx/features/billing/data/models/billing_summary_model.dart';
import 'package:billx/features/billing/data/models/invoice_item_model.dart';
import 'package:billx/features/billing/domain/entities/invoice_item.dart';
import 'package:billx/features/cosmetics/data/datasources/cosmetics_metadata_store.dart';
import 'package:billx/features/cosmetics/domain/entities/cosmetics_metadata.dart';
import 'package:billx/features/dashboard/data/models/recent_bill_model.dart';
import 'package:billx/features/dashboard/data/models/sales_metrics_model.dart';
import 'package:billx/features/dashboard/domain/entities/recent_bill.dart';
import 'package:billx/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:billx/features/invoice_preview/data/models/business_entity_model.dart';
import 'package:billx/features/invoice_preview/data/models/client_address_model.dart';
import 'package:billx/features/invoice_preview/data/models/invoice_detail_model.dart';
import 'package:billx/features/invoice_preview/data/models/invoice_line_item_model.dart';
import 'package:billx/features/parties/data/models/party_item_model.dart';
import 'package:billx/features/parties/domain/entities/party_item.dart';
import 'package:billx/features/parties/domain/repositories/parties_repository.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/domain/repositories/products_repository.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/data/models/customer_selection_model.dart';
import 'package:billx/features/quick_bill/data/models/quick_bill_draft_model.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';

final List<InvoiceItemModel> testBillingInvoices = [
  InvoiceItemModel(
    id: 'inv_048',
    clientName: 'Kavya Traders',
    invoiceNumber: '#048',
    dateTime: DateTime(2026, 9, 17, 11, 42),
    amount: 3540.0,
    status: InvoiceStatus.paid,
  ),
  InvoiceItemModel(
    id: 'inv_047',
    clientName: 'Rahul Menon',
    invoiceNumber: '#047',
    dateTime: DateTime(2026, 9, 17, 10, 18),
    amount: 2150.0,
    status: InvoiceStatus.pending,
  ),
  InvoiceItemModel(
    id: 'inv_046',
    clientName: 'Meera Stores',
    invoiceNumber: '#046',
    dateTime: DateTime(2026, 9, 16, 16, 35),
    amount: 6800.0,
    status: InvoiceStatus.paid,
  ),
  InvoiceItemModel(
    id: 'inv_045',
    clientName: 'City Mart',
    invoiceNumber: '#045',
    dateTime: DateTime(2026, 9, 16, 9, 20),
    amount: 8400.0,
    status: InvoiceStatus.overdue,
  ),
  InvoiceItemModel(
    id: 'inv_044',
    clientName: 'Apex Hypermarket',
    invoiceNumber: '#044',
    dateTime: DateTime(2026, 9, 15, 14, 10),
    amount: 14200.0,
    status: InvoiceStatus.paid,
  ),
  InvoiceItemModel(
    id: 'inv_043',
    clientName: 'Green Valley Grocers',
    invoiceNumber: '#043',
    dateTime: DateTime(2026, 9, 14, 18, 05),
    amount: 4900.0,
    status: InvoiceStatus.paid,
  ),
  InvoiceItemModel(
    id: 'inv_042',
    clientName: 'Horizon Wholesale',
    invoiceNumber: '#042',
    dateTime: DateTime(2026, 9, 13, 11, 30),
    amount: 12500.0,
    status: InvoiceStatus.pending,
  ),
  InvoiceItemModel(
    id: 'inv_041',
    clientName: 'Royal Spices & Dryfruits',
    invoiceNumber: '#041',
    dateTime: DateTime(2026, 9, 12, 16, 45),
    amount: 9350.0,
    status: InvoiceStatus.overdue,
  ),
  InvoiceItemModel(
    id: 'inv_040',
    clientName: 'Lulu Express Mini',
    invoiceNumber: '#040',
    dateTime: DateTime(2026, 9, 11, 10, 00),
    amount: 7200.0,
    status: InvoiceStatus.paid,
  ),
];

const BillingSummaryModel testBillingSummary = BillingSummaryModel(
  totalAmount: 184250.0,
  totalInvoices: 42,
  periodLabel: 'September 2026',
  paidCount: 34,
  pendingCount: 6,
  overdueCount: 2,
);

const List<PartyItemModel> testParties = [
  PartyItemModel(
    id: 'party_1',
    name: 'Kavya Traders',
    phoneNumber: '+91 98765 43210',
    initials: 'KT',
    balance: 0.0,
    status: PartyStatus.settled,
  ),
  PartyItemModel(
    id: 'party_2',
    name: 'Rahul Menon',
    phoneNumber: '+91 98470 12345',
    initials: 'RM',
    balance: 2150.0,
    status: PartyStatus.owesYou,
    email: 'rahul@example.com',
    businessAddress: 'Irinjalakuda, Kerala',
    pinCode: '680121',
    gstin: 'Not registered',
    paymentTerms: '7 days',
  ),
  PartyItemModel(
    id: 'party_3',
    name: 'City Mart',
    phoneNumber: '+91 98950 67890',
    initials: 'CM',
    balance: 8400.0,
    status: PartyStatus.overdue,
  ),
  PartyItemModel(
    id: 'party_4',
    name: 'Meera Stores',
    phoneNumber: '+91 94470 45678',
    initials: 'MS',
    balance: 0.0,
    status: PartyStatus.settled,
  ),
  PartyItemModel(
    id: 'party_5',
    name: 'Arun Kumar',
    phoneNumber: '+91 95670 12345',
    initials: 'AK',
    balance: 6900.0,
    status: PartyStatus.owesYou,
  ),
  PartyItemModel(
    id: 'party_6',
    name: 'Apex Logistics',
    phoneNumber: '+91 98460 55443',
    initials: 'AL',
    balance: 12500.0,
    status: PartyStatus.overdue,
  ),
  PartyItemModel(
    id: 'party_7',
    name: 'Greenline Traders',
    phoneNumber: '+91 97450 11223',
    initials: 'GT',
    balance: 5500.0,
    status: PartyStatus.owesYou,
  ),
  PartyItemModel(
    id: 'party_8',
    name: 'Sunrise Bakers',
    phoneNumber: '+91 96560 33445',
    initials: 'SB',
    balance: 2800.0,
    status: PartyStatus.owesYou,
  ),
  PartyItemModel(
    id: 'party_9',
    name: 'National Stationery',
    phoneNumber: '+91 98450 77889',
    initials: 'NS',
    balance: 1800.0,
    status: PartyStatus.overdue,
  ),
  PartyItemModel(
    id: 'party_10',
    name: 'Metro General Store',
    phoneNumber: '+91 99460 99887',
    initials: 'MG',
    balance: 1400.0,
    status: PartyStatus.owesYou,
  ),
  PartyItemModel(
    id: 'party_11',
    name: 'Universal Books',
    phoneNumber: '+91 98470 22334',
    initials: 'UB',
    balance: 0.0,
    status: PartyStatus.settled,
  ),
];

const List<ProductItemModel> testStationeryProducts = [
  ProductItemModel(
    id: 'prod_1',
    name: 'A4 Copier Paper',
    price: 400.0,
    unit: 'pack',
    stockQuantity: 42,
    category: 'Paper',
    itemCode: 'STA-01',
    iconEmoji: '📄',
  ),
  ProductItemModel(
    id: 'prod_2',
    name: 'Ballpoint Pens',
    price: 100.0,
    unit: 'box',
    stockQuantity: 120,
    category: 'Stationery',
    itemCode: 'STA-02',
    iconEmoji: '🖊️',
  ),
  ProductItemModel(
    id: 'prod_3',
    name: 'Hardbound Notebook',
    price: 85.0,
    unit: 'piece',
    stockQuantity: 68,
    category: 'Stationery',
    itemCode: 'STA-03',
    iconEmoji: '📓',
  ),
  ProductItemModel(
    id: 'prod_4',
    name: 'Packing Tape',
    price: 45.0,
    unit: 'roll',
    stockQuantity: 24,
    category: 'Other',
    itemCode: 'STA-04',
    iconEmoji: '📦',
  ),
  ProductItemModel(
    id: 'prod_5',
    name: 'Sticky Notes 3x3',
    price: 60.0,
    unit: 'pack',
    stockQuantity: 80,
    category: 'Stationery',
    itemCode: 'STA-05',
    iconEmoji: '📝',
  ),
  ProductItemModel(
    id: 'prod_6',
    name: 'Glossy Photo Paper',
    price: 320.0,
    unit: 'pack',
    stockQuantity: 35,
    category: 'Paper',
    itemCode: 'STA-06',
    iconEmoji: '🖨️',
  ),
  ProductItemModel(
    id: 'prod_7',
    name: 'Permanent Markers',
    price: 150.0,
    unit: 'set',
    stockQuantity: 50,
    category: 'Stationery',
    itemCode: 'STA-07',
    iconEmoji: '🖍️',
  ),
  ProductItemModel(
    id: 'prod_8',
    name: 'Bubble Wrap 50m',
    price: 450.0,
    unit: 'roll',
    stockQuantity: 15,
    category: 'Other',
    itemCode: 'STA-08',
    iconEmoji: '🫧',
  ),
];

const List<ProductItemModel> testGroceryProducts = [
  ProductItemModel(
    id: 'gro_1',
    name: 'Daawat Basmati Rice',
    price: 180.0,
    mrp: 220.0,
    unit: '1 kg',
    stockQuantity: 50,
    category: 'Grocery & Supermarket',
    subCategory: 'Grains & Staples',
    itemCode: 'GRO-101',
    iconEmoji: '🌾',
  ),
  ProductItemModel(
    id: 'gro_5',
    name: 'Amul Taaza Fresh Milk',
    price: 72.0,
    mrp: 76.0,
    unit: '1 L',
    stockQuantity: 60,
    category: 'Grocery & Supermarket',
    subCategory: 'Dairy & Eggs',
    itemCode: 'GRO-201',
    iconEmoji: '🥛',
  ),
];

const List<ProductItemModel> testQuickBillVegProducts = [
  ProductItemModel(
    id: 'veg_1',
    name: 'Cowpea Beans (Vallipayar Neelan)',
    price: 24.0,
    mrp: 30.0,
    unit: '250 g',
    stockQuantity: 40,
    category: 'Fresh Vegetables',
    subCategory: 'Leafy and Seasonings',
    iconEmoji: '🥬',
  ),
  ProductItemModel(
    id: 'veg_2',
    name: 'Indian Tomato (Nadan Thakali)',
    price: 21.0,
    mrp: 26.0,
    unit: '500 g',
    stockQuantity: 55,
    category: 'Fresh Vegetables',
    subCategory: 'Fresh Vegetables',
    iconEmoji: '🍅',
  ),
  ProductItemModel(
    id: 'veg_3',
    name: 'Onion (Savala)',
    price: 67.0,
    mrp: 84.0,
    unit: '1 kg',
    stockQuantity: 60,
    category: 'Fresh Vegetables',
    subCategory: 'Roots & Daily',
    iconEmoji: '🧅',
  ),
  ProductItemModel(
    id: 'veg_4',
    name: 'Ooty Carrot',
    price: 29.0,
    mrp: 36.0,
    unit: '250 g',
    stockQuantity: 45,
    category: 'Fresh Vegetables',
    subCategory: 'Roots & Daily',
    iconEmoji: '🥕',
  ),
];

const List<ProductItemModel> testElectronicsProducts = [
  ProductItemModel(
    id: 'elec_1',
    name: 'Samsung 25W USB-C Fast Charger',
    price: 1299.0,
    mrp: 1699.0,
    unit: 'piece',
    stockQuantity: 45,
    category: 'Mobile, Electronics & Computers',
    subCategory: 'Chargers & Cables',
    itemCode: 'ELEC-101',
    iconEmoji: '🔌',
  ),
  ProductItemModel(
    id: 'elec_2',
    name: 'Boat Rockerz Bluetooth Earbuds',
    price: 1499.0,
    mrp: 2990.0,
    unit: 'piece',
    stockQuantity: 30,
    category: 'Mobile, Electronics & Computers',
    subCategory: 'Audio & Wearables',
    itemCode: 'ELEC-102',
    iconEmoji: '🎧',
  ),
  ProductItemModel(
    id: 'elec_4',
    name: 'Logitech B170 Wireless Mouse',
    price: 595.0,
    mrp: 895.0,
    unit: 'piece',
    stockQuantity: 50,
    category: 'Mobile, Electronics & Computers',
    subCategory: 'Computer Peripherals',
    itemCode: 'ELEC-104',
    iconEmoji: '🖱️',
  ),
];

const List<ProductItemModel> testSalonServices = [
  ProductItemModel(
    id: 'sal_1',
    name: "Men's Classic Haircut & Style",
    price: 250.0,
    unit: 'session',
    stockQuantity: 99,
    category: 'Salon, Spa & Personal Care',
    isService: true,
    subCategory: 'Hair Styling',
    durationMinutes: 30,
    specialist: 'Senior Barber',
    itemCode: 'SAL-101',
    iconEmoji: '✂️',
  ),
  ProductItemModel(
    id: 'sal_4',
    name: 'Hydra-Glow Deep Cleanse Facial',
    price: 1200.0,
    unit: 'session',
    stockQuantity: 99,
    category: 'Salon, Spa & Personal Care',
    isService: true,
    subCategory: 'Facial & Skin',
    durationMinutes: 60,
    specialist: 'Aesthetician',
    itemCode: 'SAL-201',
    iconEmoji: '🧖‍♀️',
  ),
];

final List<RecentBillModel> testRecentBills = [
  RecentBillModel(
    id: 'bill_048',
    clientName: 'Kavya Traders',
    invoiceNumber: '#048',
    date: DateTime(2026, 9, 17, 11, 42),
    amount: 3540.0,
    status: BillPaymentStatus.paid,
  ),
  RecentBillModel(
    id: 'bill_047',
    clientName: 'Rahul Menon',
    invoiceNumber: '#047',
    date: DateTime(2026, 9, 17, 10, 18),
    amount: 2150.0,
    status: BillPaymentStatus.pending,
  ),
];

const Map<String, SalesMetricsModel> testMonthlyMetrics = {
  'Aug': SalesMetricsModel(
    currentMonthTotal: 163340,
    previousMonthTotal: 149800,
    growthPercentage: 9.0,
    selectedMonth: 'Aug',
    sparklineTrend: [22, 30, 28, 35, 40, 48, 50, 60, 65, 80],
  ),
  'Sep': SalesMetricsModel(
    currentMonthTotal: 184250,
    previousMonthTotal: 163340,
    growthPercentage: 12.8,
    selectedMonth: 'Sep',
    sparklineTrend: [28, 38, 32, 45, 42, 58, 52, 68, 74, 92],
  ),
};

final QuickBillDraft testLastSale = QuickBillDraftModel(
  invoiceNumber: '#048',
  date: DateTime(2026, 9, 17, 11, 42),
  customer: const CustomerSelectionModel(
    id: 'cust_001',
    name: 'Kavya Traders',
    description: 'Market Road, Irinjalakuda • GSTIN: 32ABCDE1234F1Z5',
    isWalkIn: false,
  ),
  products: const [
    BillProductItemModel(
      id: 'prod_a4_paper',
      name: 'A4 Copier Paper',
      quantity: 5,
      unitPrice: 400.0,
      unit: 'pack',
    ),
    BillProductItemModel(
      id: 'prod_pens',
      name: 'Ballpoint Pens',
      quantity: 10,
      unitPrice: 100.0,
      unit: 'box',
    ),
  ],
  paymentMethod: PaymentMethodType.upi,
  discount: 0.0,
  gstPercentage: 18.0,
);

final InvoiceDetailModel testInvoiceDetail048 = InvoiceDetailModel(
  invoiceNumber: 'INV-2026-048',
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
  isPaid: true,
  paymentMethod: 'UPI',
  paymentDate: DateTime(2026, 9, 17),
  note: 'Thank you for your business.',
);

Future<void> seedCosmeticsTestData({
  required ProductsRepository productsRepository,
  required PartiesRepository partiesRepository,
  required CosmeticsMetadataStore metadataStore,
  DashboardRepository? dashboardRepository,
}) async {
  final now = DateTime.now();
  final p1 = ProductItem(
    id: 'cos_test_1',
    name: 'Lakmé Absolute Matte Melt Lipstick',
    price: 499.0,
    mrp: 600.0,
    costPrice: 310.0,
    unit: 'piece',
    stockQuantity: 28,
    lowStockThreshold: 6,
    category: 'Makeup',
    subCategory: 'Lip Care',
    barcode: '8901030812345',
    itemCode: 'COS-LAK-01',
    gstRate: 18.0,
    nearestExpiryDate: DateTime(now.year, now.month, now.day).add(
      const Duration(days: 22),
    ),
  );
  final p2 = ProductItem(
    id: 'cos_test_2',
    name: 'Maybelline Fit Me Matte Foundation',
    price: 629.0,
    mrp: 699.0,
    costPrice: 410.0,
    unit: 'bottle',
    stockQuantity: 18,
    lowStockThreshold: 5,
    category: 'Makeup',
    subCategory: 'Face Makeup',
    barcode: '6902395772341',
    itemCode: 'COS-MAY-02',
    gstRate: 18.0,
    nearestExpiryDate: DateTime(now.year, now.month, now.day).add(
      const Duration(days: 120),
    ),
  );
  final p3 = ProductItem(
    id: 'cos_test_3',
    name: 'Plum Green Tea Renewed Clarity Gel',
    price: 575.0,
    mrp: 650.0,
    costPrice: 345.0,
    unit: 'jar',
    stockQuantity: 15,
    lowStockThreshold: 4,
    category: 'Skincare',
    subCategory: 'Moisturizers',
    barcode: '8906118412102',
    itemCode: 'COS-PLM-03',
    gstRate: 18.0,
  );

  for (final prod in [p1, p2, p3]) {
    await productsRepository.addProduct(
      prod,
      initialBatchNumber: 'BATCH-${prod.itemCode}',
      initialExpiryDate: prod.nearestExpiryDate,
    );
  }

  await metadataStore.saveProductMeta(
    const CosmeticsProductMeta(
      productId: 'cos_test_1',
      brand: 'Lakmé',
      shadeName: 'Vintage Rose',
      shadeHex: '#BE185D',
      packSize: '4.5 g',
      testerUnits: 2,
    ),
  );
  await metadataStore.saveProductMeta(
    const CosmeticsProductMeta(
      productId: 'cos_test_2',
      brand: 'Maybelline',
      shadeName: 'Natural Beige 220',
      shadeHex: '#D8A47F',
      packSize: '30 ml',
      testerUnits: 1,
    ),
  );
  await metadataStore.saveProductMeta(
    const CosmeticsProductMeta(
      productId: 'cos_test_3',
      brand: 'Plum',
      packSize: '50 ml',
    ),
  );

  await metadataStore.saveAdvisor(
    const CosmeticsAdvisor(
      id: 'adv_1',
      name: 'Advisor One',
      specialty: 'Skincare Expert',
      commissionPercent: 3.5,
    ),
  );
  await metadataStore.saveAdvisor(
    const CosmeticsAdvisor(
      id: 'adv_2',
      name: 'Advisor Two',
      specialty: 'Makeup Artist',
      commissionPercent: 4.0,
    ),
  );

  await partiesRepository.addParty(
    const PartyItem(
      id: 'cos_party_1',
      name: 'Test Beauty Client',
      phoneNumber: '+91 98111 22334',
      initials: 'TB',
      balance: 0.0,
      status: PartyStatus.settled,
    ),
  );

  await metadataStore.saveInvoiceTag(
    CosmeticsInvoiceTag(
      invoiceNumber: 'INV-TEST-01',
      advisorName: 'Advisor One',
      commissionPercent: 3.5,
      totalAmount: 1128.0,
      itemBrands: const ['Lakmé', 'Maybelline'],
      itemCategories: const ['Makeup'],
      createdAt: now,
    ),
  );

  if (dashboardRepository != null) {
    dashboardRepository.addRecentBill(
      RecentBill(
        id: 'bill_cos_test_1',
        clientName: 'Test Beauty Client',
        invoiceNumber: 'INV-TEST-01',
        date: now,
        amount: 1128.0,
        status: BillPaymentStatus.paid,
      ),
    );
  }
}
