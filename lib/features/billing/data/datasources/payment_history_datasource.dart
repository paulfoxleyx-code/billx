import '../../../../core/database/app_database.dart';
import '../../../../core/utils/money.dart';
import '../../../quick_bill/domain/entities/quick_bill_draft.dart';
import '../../domain/entities/payment_transaction_record.dart';

abstract class PaymentHistoryDataSource {
  Future<List<PaymentTransactionRecord>> getAllPayments({
    String? searchQuery,
    PaymentChannel? channelFilter,
    String? methodFilter,
  });

  Future<PaymentTransactionRecord?> findByReferenceId(String referenceId);

  Future<List<PaymentTransactionRecord>> getPaymentsForInvoice(
    String invoiceNumberOrId,
  );

  Future<void> recordQuickBillPayment(
    QuickBillDraft draft, {
    String? resolvedReference,
  });

  Future<PaymentTransactionRecord> recordInvoicePayment({
    required String invoiceNumberOrId,
    required double amount,
    required String method,
    DateTime? paidAt,
    String? referenceId,
    String? notes,
    String? clientName,
    double? invoiceTotalHint,
  });

  Future<void> clearAll();
}

/// In-memory payment history store used in widget/unit tests and mock mode.
class InMemoryPaymentHistoryDataSource implements PaymentHistoryDataSource {
  final List<PaymentTransactionRecord> _records = [];
  int _idCounter = 0;

  @override
  Future<List<PaymentTransactionRecord>> getAllPayments({
    String? searchQuery,
    PaymentChannel? channelFilter,
    String? methodFilter,
  }) async {
    var list = List<PaymentTransactionRecord>.from(_records);
    list.sort((a, b) => b.paidAt.compareTo(a.paidAt));

    if (channelFilter != null) {
      list = list.where((p) => p.channel == channelFilter).toList();
    }
    if (methodFilter != null && methodFilter.trim().isNotEmpty) {
      final m = methodFilter.trim().toLowerCase();
      list = list.where((p) => p.method.toLowerCase() == m).toList();
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      list = list.where((p) => p.matchesQuery(searchQuery)).toList();
    }
    return List.unmodifiable(list);
  }

  @override
  Future<PaymentTransactionRecord?> findByReferenceId(
    String referenceId,
  ) async {
    final normalized = PaymentReferenceGenerator.normalize(referenceId);
    if (normalized.isEmpty) return null;
    for (final p in _records) {
      if (PaymentReferenceGenerator.normalize(p.referenceId) == normalized) {
        return p;
      }
    }
    for (final p in _records) {
      if (PaymentReferenceGenerator.normalize(p.referenceId)
          .contains(normalized)) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<List<PaymentTransactionRecord>> getPaymentsForInvoice(
    String invoiceNumberOrId,
  ) async {
    final clean = invoiceNumberOrId.trim().replaceFirst(RegExp(r'^#'), '');
    return _records
        .where(
          (p) =>
              p.invoiceId == invoiceNumberOrId ||
              p.invoiceNumber.replaceFirst(RegExp(r'^#'), '') == clean,
        )
        .toList();
  }

  @override
  Future<void> recordQuickBillPayment(
    QuickBillDraft draft, {
    String? resolvedReference,
  }) async {
    if (draft.paymentMethod == PaymentMethodType.credit) return;
    final total = draft.grandTotal;
    if (total <= 0) return;

    final methodStr = draft.paymentMethod.name.toUpperCase();
    final ref = PaymentReferenceGenerator.resolveOrGenerate(
      explicitReference: resolvedReference ?? draft.paymentReference,
      method: methodStr,
      paidAt: draft.date,
    );

    final alreadyExists = _records.any(
      (r) =>
          PaymentReferenceGenerator.normalize(r.referenceId) ==
          PaymentReferenceGenerator.normalize(ref),
    );
    if (alreadyExists) return;

    final breakdown = draft.computeTaxBreakdown();
    final purchasedItems = <PaymentPurchasedItem>[];
    for (var i = 0; i < draft.products.length; i++) {
      final p = draft.products[i];
      if (p.effectiveQuantityMilli <= 0) continue;
      final lineTax = i < breakdown.lines.length ? breakdown.lines[i] : null;
      purchasedItems.add(
        PaymentPurchasedItem(
          productId: p.id,
          productName: p.name,
          unit: p.unit ?? 'piece',
          hsnSac: p.hsnSac,
          quantity: p.quantity,
          quantityMilli: p.quantityMilli,
          isService: p.isService,
          unitPrice: p.unitPrice,
          gstRate: p.gstRate ?? draft.gstPercentage,
          discount: lineTax != null
              ? Money.fromMinor(lineTax.discountMinor, currency: draft.currency)
                  .majorUnits
              : 0.0,
          taxAmount: lineTax != null
              ? Money.fromMinor(lineTax.taxMinor, currency: draft.currency)
                  .majorUnits
              : 0.0,
          lineTotal: lineTax != null
              ? Money.fromMinor(
                  lineTax.lineTotalMinor,
                  currency: draft.currency,
                ).majorUnits
              : p.lineTotal,
        ),
      );
    }

    _idCounter++;
    _records.insert(
      0,
      PaymentTransactionRecord(
        id: 'pay_mem_$_idCounter',
        referenceId: ref,
        invoiceId: draft.invoiceNumber,
        invoiceNumber: draft.invoiceNumber,
        partyId: draft.customer.isWalkIn ? null : draft.customer.id,
        clientName: draft.customer.name.trim().isEmpty
            ? 'Walk-in Customer'
            : draft.customer.name.trim(),
        customerAddress: draft.customer.description,
        amount: total,
        invoiceTotal: total,
        invoicePaidTotal: total,
        balanceDue: 0.0,
        currency: draft.currency,
        method: methodStr,
        channel: classifyPaymentMethod(methodStr),
        paidAt: draft.date,
        invoiceStatus: 'Paid',
        notes: draft.paymentNotes,
        items: purchasedItems,
        invoicePaymentsCount: 1,
      ),
    );
  }

  @override
  Future<PaymentTransactionRecord> recordInvoicePayment({
    required String invoiceNumberOrId,
    required double amount,
    required String method,
    DateTime? paidAt,
    String? referenceId,
    String? notes,
    String? clientName,
    double? invoiceTotalHint,
  }) async {
    final paymentDate = paidAt ?? DateTime.now();
    final ref = PaymentReferenceGenerator.resolveOrGenerate(
      explicitReference: referenceId,
      method: method,
      paidAt: paymentDate,
    );
    final existing = await getPaymentsForInvoice(invoiceNumberOrId);
    final prevPaid = existing.fold<double>(0.0, (sum, p) => sum + p.amount);
    final total = existing.isNotEmpty
        ? existing.first.invoiceTotal
        : (invoiceTotalHint ?? (prevPaid + amount));
    final paidTotal = (prevPaid + amount).clamp(0.0, total);
    final balanceDue = (total - paidTotal).clamp(0.0, total);
    final status = balanceDue <= 0.001 ? 'Paid' : 'Partially Paid';

    _idCounter++;
    final record = PaymentTransactionRecord(
      id: 'pay_mem_$_idCounter',
      referenceId: ref,
      invoiceId: invoiceNumberOrId,
      invoiceNumber: invoiceNumberOrId,
      clientName: (clientName != null && clientName.trim().isNotEmpty)
          ? clientName.trim()
          : (existing.isNotEmpty ? existing.first.clientName : 'Customer'),
      amount: amount,
      invoiceTotal: total,
      invoicePaidTotal: paidTotal,
      balanceDue: balanceDue,
      method: method.toUpperCase().trim(),
      channel: classifyPaymentMethod(method),
      paidAt: paymentDate,
      invoiceStatus: status,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      items: existing.isNotEmpty ? existing.first.items : const [],
      invoicePaymentsCount: existing.length + 1,
    );
    _records.insert(0, record);
    return record;
  }

  @override
  Future<void> clearAll() async {
    _records.clear();
  }
}

/// Production SQLite-backed payment history datasource reading joined
/// [Payments], [Invoices], [InvoiceItems], and [Parties] records.
class PaymentHistoryLocalDataSource implements PaymentHistoryDataSource {
  final AppDatabase database;

  const PaymentHistoryLocalDataSource({required this.database});

  String _statusLabel(InvoiceEntry row) {
    final eff = AppDatabase.deriveEffectiveStatus(row);
    switch (eff) {
      case 'PAID':
        return 'Paid';
      case 'PARTIALLY_PAID':
        return 'Partially Paid';
      case 'OVERDUE':
        return 'Overdue';
      case 'PENDING':
      default:
        return 'Pending';
    }
  }

  String _normalizeInv(String v) => v.trim().replaceFirst(RegExp(r'^#'), '');

  Future<List<PaymentTransactionRecord>> _buildRecords() async {
    final paymentRows = await database.getAllPayments();
    if (paymentRows.isEmpty) return const [];

    final allInvoices = await database.getAllInvoices();
    final invoiceById = {for (final inv in allInvoices) inv.id: inv};
    final itemsByInvoiceId = <String, List<PaymentPurchasedItem>>{};
    final paymentsCountByInvoiceId = <String, int>{};

    for (final p in paymentRows) {
      paymentsCountByInvoiceId[p.invoiceId] =
          (paymentsCountByInvoiceId[p.invoiceId] ?? 0) + 1;
    }

    final parties = await database.getAllParties();
    final partyById = {for (final party in parties) party.id: party};

    final records = <PaymentTransactionRecord>[];
    for (final pay in paymentRows) {
      final inv = invoiceById[pay.invoiceId];
      if (inv == null) continue;

      final items = itemsByInvoiceId[inv.id] ??
          await (() async {
            final itemEntries =
                await database.getInvoiceItemsForInvoice(inv.id);
            final mapped = itemEntries
                .map(
                  (i) => PaymentPurchasedItem(
                    productId: i.productId,
                    productName: i.descriptionSnapshot,
                    unit: i.unitSnapshot,
                    hsnSac: i.hsnSacSnapshot,
                    quantity: i.quantity,
                    quantityMilli: i.quantityMilli,
                    isService: i.isService,
                    unitPrice: Money.fromMinor(
                      i.unitPriceMinor,
                      currency: inv.currency,
                    ).majorUnits,
                    gstRate: i.gstRate,
                    discount: Money.fromMinor(
                      i.discountMinor,
                      currency: inv.currency,
                    ).majorUnits,
                    taxAmount: Money.fromMinor(
                      i.taxAmountMinor,
                      currency: inv.currency,
                    ).majorUnits,
                    lineTotal: Money.fromMinor(
                      i.lineTotalMinor,
                      currency: inv.currency,
                    ).majorUnits,
                  ),
                )
                .toList(growable: false);
            itemsByInvoiceId[inv.id] = mapped;
            return mapped;
          })();

      final linkedParty = pay.partyId != null
          ? partyById[pay.partyId]
          : (inv.partyId != null ? partyById[inv.partyId] : null);

      final referenceId = (pay.reference != null &&
              pay.reference!.trim().isNotEmpty)
          ? pay.reference!.trim()
          : PaymentReferenceGenerator.fallbackForLegacyRow(
              paymentId: pay.id,
              method: pay.method,
              paidAt: pay.paidAt,
            );

      final invTotal =
          Money.fromMinor(inv.totalMinor, currency: inv.currency).majorUnits;
      final invPaid =
          Money.fromMinor(inv.amountPaidMinor, currency: inv.currency)
              .majorUnits;
      final remainingMinor =
          (inv.totalMinor - inv.amountPaidMinor).clamp(0, inv.totalMinor);
      final balanceDue =
          Money.fromMinor(remainingMinor, currency: inv.currency).majorUnits;

      records.add(
        PaymentTransactionRecord(
          id: pay.id,
          referenceId: referenceId,
          invoiceId: inv.id,
          invoiceNumber: inv.invoiceNumber,
          partyId: pay.partyId ?? inv.partyId,
          clientName: inv.clientName.trim().isNotEmpty
              ? inv.clientName.trim()
              : (inv.customerNameSnapshot.trim().isNotEmpty
                  ? inv.customerNameSnapshot.trim()
                  : 'Walk-in Customer'),
          customerPhone: inv.customerPhoneSnapshot.trim().isNotEmpty
              ? inv.customerPhoneSnapshot.trim()
              : (linkedParty?.phoneNumber ?? ''),
          customerAddress: inv.customerAddressSnapshot.trim().isNotEmpty
              ? inv.customerAddressSnapshot.trim()
              : (linkedParty?.businessAddress ?? ''),
          customerTaxId: inv.customerTaxIdSnapshot.trim().isNotEmpty
              ? inv.customerTaxIdSnapshot.trim()
              : (linkedParty?.taxId ?? ''),
          amount:
              Money.fromMinor(pay.amountMinor, currency: pay.currency).majorUnits,
          invoiceTotal: invTotal,
          invoicePaidTotal: invPaid,
          balanceDue: balanceDue,
          currency: pay.currency,
          method: pay.method.toUpperCase(),
          channel: classifyPaymentMethod(pay.method),
          paidAt: pay.paidAt,
          invoiceStatus: _statusLabel(inv),
          notes: pay.notes,
          items: items,
          invoicePaymentsCount: paymentsCountByInvoiceId[inv.id] ?? 1,
        ),
      );
    }

    return records;
  }

  @override
  Future<List<PaymentTransactionRecord>> getAllPayments({
    String? searchQuery,
    PaymentChannel? channelFilter,
    String? methodFilter,
  }) async {
    var list = await _buildRecords();
    if (channelFilter != null) {
      list = list.where((p) => p.channel == channelFilter).toList();
    }
    if (methodFilter != null && methodFilter.trim().isNotEmpty) {
      final m = methodFilter.trim().toLowerCase();
      list = list.where((p) => p.method.toLowerCase() == m).toList();
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      list = list.where((p) => p.matchesQuery(searchQuery)).toList();
    }
    return list;
  }

  @override
  Future<PaymentTransactionRecord?> findByReferenceId(
    String referenceId,
  ) async {
    final clean = PaymentReferenceGenerator.normalize(referenceId);
    if (clean.isEmpty) return null;
    final all = await _buildRecords();
    for (final p in all) {
      if (PaymentReferenceGenerator.normalize(p.referenceId) == clean) {
        return p;
      }
    }
    for (final p in all) {
      if (PaymentReferenceGenerator.normalize(p.referenceId).contains(clean)) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<List<PaymentTransactionRecord>> getPaymentsForInvoice(
    String invoiceNumberOrId,
  ) async {
    final clean = _normalizeInv(invoiceNumberOrId);
    final all = await _buildRecords();
    return all
        .where(
          (p) =>
              p.invoiceId == invoiceNumberOrId ||
              _normalizeInv(p.invoiceNumber) == clean,
        )
        .toList();
  }

  @override
  Future<void> recordQuickBillPayment(
    QuickBillDraft draft, {
    String? resolvedReference,
  }) async {
    // Production persistence is handled atomically in AppDatabase.createBillTransaction
    // inside QuickBillLocalDataSource.saveBill.
  }

  @override
  Future<PaymentTransactionRecord> recordInvoicePayment({
    required String invoiceNumberOrId,
    required double amount,
    required String method,
    DateTime? paidAt,
    String? referenceId,
    String? notes,
    String? clientName,
    double? invoiceTotalHint,
  }) async {
    final clean = _normalizeInv(invoiceNumberOrId);
    final invoicesList = await database.getAllInvoices();
    InvoiceEntry? target;
    for (final inv in invoicesList) {
      if (inv.id == invoiceNumberOrId || _normalizeInv(inv.invoiceNumber) == clean) {
        target = inv;
        break;
      }
    }

    final paymentDate = paidAt ?? DateTime.now();
    final resolvedRef = PaymentReferenceGenerator.resolveOrGenerate(
      explicitReference: referenceId,
      method: method,
      paidAt: paymentDate,
    );

    if (target == null) {
      final total = invoiceTotalHint ?? amount;
      return PaymentTransactionRecord(
        id: 'pay_detached_${DateTime.now().microsecondsSinceEpoch}',
        referenceId: resolvedRef,
        invoiceId: invoiceNumberOrId,
        invoiceNumber: invoiceNumberOrId,
        clientName: (clientName != null && clientName.trim().isNotEmpty)
            ? clientName.trim()
            : 'Customer',
        amount: amount,
        invoiceTotal: total,
        invoicePaidTotal: amount,
        balanceDue: (total - amount).clamp(0.0, total),
        method: method.toUpperCase().trim(),
        channel: classifyPaymentMethod(method),
        paidAt: paymentDate,
        invoiceStatus: (total - amount) <= 0.001 ? 'Paid' : 'Partially Paid',
        notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      );
    }

    final amountMinor =
        Money.fromMajor(amount, currency: target.currency).minorUnits;
    await database.recordPaymentTransaction(
      invoiceId: target.id,
      amountMinor: amountMinor,
      method: method.toUpperCase().trim(),
      paidAt: paymentDate,
      reference: resolvedRef,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
    );

    final created = await findByReferenceId(resolvedRef);
    if (created != null) return created;

    final matches = await getPaymentsForInvoice(target.id);
    if (matches.isNotEmpty) return matches.first;

    final invTotal =
        Money.fromMinor(target.totalMinor, currency: target.currency)
            .majorUnits;
    final paidNow = Money.fromMinor(
      (target.amountPaidMinor + amountMinor).clamp(0, target.totalMinor),
      currency: target.currency,
    ).majorUnits;
    return PaymentTransactionRecord(
      id: 'pay_${target.id}',
      referenceId: resolvedRef,
      invoiceId: target.id,
      invoiceNumber: target.invoiceNumber,
      clientName: target.clientName,
      amount: amount,
      invoiceTotal: invTotal,
      invoicePaidTotal: paidNow,
      balanceDue: (invTotal - paidNow).clamp(0.0, invTotal),
      currency: target.currency,
      method: method.toUpperCase().trim(),
      channel: classifyPaymentMethod(method),
      paidAt: paymentDate,
      invoiceStatus: (invTotal - paidNow) <= 0.001 ? 'Paid' : 'Partially Paid',
      notes: notes,
    );
  }

  @override
  Future<void> clearAll() async {}
}
