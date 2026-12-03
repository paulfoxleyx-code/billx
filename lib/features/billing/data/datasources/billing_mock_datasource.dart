import '../../../../core/config/feature_flags.dart';

import '../../domain/entities/invoice_item.dart';
import '../models/billing_summary_model.dart';
import '../models/invoice_item_model.dart';

abstract class BillingDataSource {
  Future<BillingSummaryModel> getBillingSummary();
  Future<List<InvoiceItemModel>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  });
}

/// Mock data source providing exact figures and invoices from the Figma Billing screen.
class BillingMockDataSource implements BillingDataSource {
  static bool _enableDemoInvoices = false;

  /// Controls whether hardcoded demo invoices are returned.
  /// Only active in debug/test builds; always false in release builds.
  static bool get enableDemoInvoices =>
      !FeatureFlags.isReleaseBuild &&
      (_enableDemoInvoices || FeatureFlags.enableDemoData);
  static set enableDemoInvoices(bool value) {
    if (FeatureFlags.isReleaseBuild) return;
    _enableDemoInvoices = value;
  }

  static final List<InvoiceItemModel> _demoInvoices = [
    // Today · 17 September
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

    // Yesterday · 16 September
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

    // Earlier September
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

  late final List<InvoiceItemModel> _allInvoices;

  BillingMockDataSource() {
    _allInvoices = enableDemoInvoices
        ? List<InvoiceItemModel>.from(_demoInvoices)
        : <InvoiceItemModel>[];
  }

  @override
  Future<BillingSummaryModel> getBillingSummary() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (_allInvoices.isEmpty) {
      return const BillingSummaryModel(
        totalAmount: 0.0,
        totalInvoices: 0,
        periodLabel: 'This Month',
        paidCount: 0,
        pendingCount: 0,
        overdueCount: 0,
      );
    }
    return const BillingSummaryModel(
      totalAmount: 184250.0,
      totalInvoices: 42,
      periodLabel: 'September 2026',
      paidCount: 34,
      pendingCount: 6,
      overdueCount: 2,
    );
  }

  @override
  Future<List<InvoiceItemModel>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));

    var filtered = List<InvoiceItemModel>.from(_allInvoices);

    // Apply search filter
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = searchQuery.trim().toLowerCase();
      filtered = filtered.where((inv) {
        return inv.clientName.toLowerCase().contains(query) ||
            inv.invoiceNumber.toLowerCase().contains(query);
      }).toList();
    }

    // Apply status filter
    if (statusFilter != null) {
      filtered = filtered.where((inv) => inv.status == statusFilter).toList();
    }

    // Apply sorting
    switch (sortOption) {
      case InvoiceSortOption.newest:
        filtered.sort((a, b) => b.dateTime.compareTo(a.dateTime));
        break;
      case InvoiceSortOption.oldest:
        filtered.sort((a, b) => a.dateTime.compareTo(b.dateTime));
        break;
      case InvoiceSortOption.amount:
        filtered.sort((a, b) => b.amount.compareTo(a.amount));
        break;
    }

    return filtered;
  }
}
