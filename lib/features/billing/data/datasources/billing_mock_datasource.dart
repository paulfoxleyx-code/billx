import 'package:intl/intl.dart';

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

/// Pure in-memory [BillingDataSource] starting empty unless initialized by tests.
class BillingMockDataSource implements BillingDataSource {
  final List<InvoiceItemModel> _allInvoices;
  final BillingSummaryModel? summaryOverride;

  BillingMockDataSource({
    List<InvoiceItemModel>? initialInvoices,
    this.summaryOverride,
  }) : _allInvoices = List<InvoiceItemModel>.from(initialInvoices ?? const []);

  @override
  Future<BillingSummaryModel> getBillingSummary() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (summaryOverride != null) {
      return summaryOverride!;
    }
    if (_allInvoices.isEmpty) {
      return const BillingSummaryModel(
        totalAmount: 0.0,
        totalInvoices: 0,
        periodLabel: 'This Month',
        paidCount: 0,
        pendingCount: 0,
        partiallyPaidCount: 0,
        overdueCount: 0,
      );
    }

    double total = 0.0;
    int paidCount = 0;
    int pendingCount = 0;
    int partiallyPaidCount = 0;
    int overdueCount = 0;
    DateTime latest = _allInvoices.first.dateTime;

    for (final inv in _allInvoices) {
      total += inv.amount;
      if (inv.dateTime.isAfter(latest)) latest = inv.dateTime;
      switch (inv.status) {
        case InvoiceStatus.paid:
          paidCount++;
          break;
        case InvoiceStatus.pending:
          pendingCount++;
          break;
        case InvoiceStatus.partiallyPaid:
          partiallyPaidCount++;
          break;
        case InvoiceStatus.overdue:
          overdueCount++;
          break;
      }
    }

    return BillingSummaryModel(
      totalAmount: total,
      totalInvoices: _allInvoices.length,
      periodLabel: DateFormat('MMMM yyyy').format(latest),
      paidCount: paidCount,
      pendingCount: pendingCount,
      partiallyPaidCount: partiallyPaidCount,
      overdueCount: overdueCount,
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
