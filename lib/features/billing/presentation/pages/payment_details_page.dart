import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/utils/money.dart';
import '../../../invoice_preview/presentation/pages/invoice_details_page.dart';
import '../../domain/entities/payment_transaction_record.dart';
import '../../domain/repositories/payment_history_repository.dart';

/// Displays complete details for a tracked payment transaction by Reference ID:
/// Online vs Offline classification, method, timestamp, invoice & customer details,
/// full list of purchased items, and sibling payments on the same invoice.
class PaymentDetailsPage extends StatefulWidget {
  final PaymentTransactionRecord? payment;
  final String? referenceId;
  final PaymentHistoryRepository? repository;

  const PaymentDetailsPage({
    super.key,
    this.payment,
    this.referenceId,
    this.repository,
  }) : assert(
         payment != null || referenceId != null,
         'Either payment or referenceId must be provided.',
       );

  @override
  State<PaymentDetailsPage> createState() => _PaymentDetailsPageState();
}

class _PaymentDetailsPageState extends State<PaymentDetailsPage> {
  PaymentTransactionRecord? _record;
  List<PaymentTransactionRecord> _invoicePayments = const [];
  bool _isLoading = true;
  String? _error;

  PaymentHistoryRepository get _repo =>
      widget.repository ?? InjectionContainer.paymentHistoryRepository;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      PaymentTransactionRecord? resolved = widget.payment;
      if (resolved == null && widget.referenceId != null) {
        resolved = await _repo.findByReferenceId(widget.referenceId!);
      } else if (resolved != null) {
        final refreshed = await _repo.findByReferenceId(resolved.referenceId);
        resolved = refreshed ?? resolved;
      }

      if (resolved == null) {
        if (!mounted) return;
        setState(() {
          _record = null;
          _isLoading = false;
          _error =
              'No payment found for Reference ID "${widget.referenceId ?? ''}".';
        });
        return;
      }

      final siblings = await _repo.getPaymentsForInvoice(resolved.invoiceNumber);
      if (!mounted) return;
      setState(() {
        _record = resolved;
        _invoicePayments = siblings;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Unable to load payment details: $e';
      });
    }
  }

  Future<void> _copyReferenceId(String refId) async {
    await Clipboard.setData(ClipboardData(text: refId));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied Reference ID: $refId'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openInvoice(PaymentTransactionRecord record) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => InjectionContainer.createInvoicePreviewBloc(
            record.invoiceNumber,
          ),
          child: InvoiceDetailsPage(invoiceNumber: record.invoiceNumber),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Payment Tracking Details',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 18),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.cardBorder),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _record == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 48,
                color: AppColors.textTertiary,
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? 'Payment record not found.',
                textAlign: TextAlign.center,
                style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final record = _record!;
    return ResponsiveLayout(
      mobile: (ctx) => SingleChildScrollView(
        padding: AppDimensions.screenPaddingMobile,
        child: _buildContentColumn(record),
      ),
      tablet: (ctx) => SingleChildScrollView(
        padding: AppDimensions.screenPaddingTablet,
        child: ResponsiveScaler.centeredContainer(
          context: ctx,
          maxWidth: 760,
          child: _buildContentColumn(record),
        ),
      ),
      desktop: (ctx) => SingleChildScrollView(
        padding: AppDimensions.screenPaddingDesktop,
        child: ResponsiveScaler.centeredContainer(
          context: ctx,
          maxWidth: 880,
          child: _buildContentColumn(record),
        ),
      ),
    );
  }

  Widget _buildContentColumn(PaymentTransactionRecord record) {
    final symbol = Money.symbolFor(record.currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeroReferenceCard(record, symbol),
        const SizedBox(height: 16),
        _buildTransactionInfoCard(record, symbol),
        const SizedBox(height: 16),
        _buildCustomerAndInvoiceCard(record, symbol),
        const SizedBox(height: 16),
        _buildPurchasedItemsCard(record, symbol),
        if (_invoicePayments.length > 1) ...[
          const SizedBox(height: 16),
          _buildInvoicePaymentsTimelineCard(record, symbol),
        ],
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildHeroReferenceCard(
    PaymentTransactionRecord record,
    String symbol,
  ) {
    final isOnline = record.channel == PaymentChannel.online;
    final channelColor =
        isOnline ? const Color(0xFF1D4ED8) : const Color(0xFF047857);
    final channelBg =
        isOnline ? const Color(0xFFDBEAFE) : const Color(0xFFD1FAE5);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: channelBg,
                      borderRadius: AppDimensions.borderRadiusPill,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOnline
                              ? Icons.wifi_tethering_rounded
                              : Icons.point_of_sale_rounded,
                          size: 15,
                          color: channelColor,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            record.channel.detailedLabel,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.pillBadgeText.copyWith(
                              color: channelColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(status: record.invoiceStatus),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$symbol${record.amount.toStringAsFixed(2)}',
            style: AppTextStyles.storeTitle.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 4),
          Text(
            'Paid via ${record.methodLabel} · ${DateFormat('dd MMM yyyy, hh:mm a').format(record.paidAt)}',
            style: AppTextStyles.cardSubtitle,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBackground,
              borderRadius: AppDimensions.borderRadiusMedium,
              border: Border.all(color: AppColors.primaryBlueBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.qr_code_2_rounded,
                  size: 20,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reference ID',
                        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        record.referenceId,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: AppColors.primaryBlue,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('payment_details_copy_ref_btn'),
                  tooltip: 'Copy Reference ID',
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 19,
                    color: AppColors.primaryBlue,
                  ),
                  onPressed: () => _copyReferenceId(record.referenceId),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionInfoCard(
    PaymentTransactionRecord record,
    String symbol,
  ) {
    return _SectionCard(
      title: 'Payment Details',
      child: Column(
        children: [
          _InfoRow(label: 'Reference ID', value: record.referenceId),
          const Divider(height: 20),
          _InfoRow(label: 'Payment Mode', value: record.channel.detailedLabel),
          const Divider(height: 20),
          _InfoRow(label: 'Payment Method', value: record.methodLabel),
          const Divider(height: 20),
          _InfoRow(
            label: 'Amount Paid',
            value: '$symbol${record.amount.toStringAsFixed(2)}',
            valueColor: AppColors.primaryBlue,
          ),
          const Divider(height: 20),
          _InfoRow(
            label: 'Payment Date',
            value: DateFormat('dd MMM yyyy · hh:mm a').format(record.paidAt),
          ),
          if (record.notes != null && record.notes!.trim().isNotEmpty) ...[
            const Divider(height: 20),
            _InfoRow(label: 'Notes', value: record.notes!.trim()),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerAndInvoiceCard(
    PaymentTransactionRecord record,
    String symbol,
  ) {
    return _SectionCard(
      title: 'Customer & Invoice Summary',
      trailing: TextButton.icon(
        key: const ValueKey('payment_details_open_invoice_btn'),
        onPressed: () => _openInvoice(record),
        icon: const Icon(Icons.receipt_long_rounded, size: 17),
        label: const Text('Open Invoice'),
      ),
      child: Column(
        children: [
          _InfoRow(label: 'Customer', value: record.clientName),
          if (record.customerPhone.isNotEmpty) ...[
            const Divider(height: 20),
            _InfoRow(label: 'Phone', value: record.customerPhone),
          ],
          if (record.customerAddress.isNotEmpty) ...[
            const Divider(height: 20),
            _InfoRow(label: 'Address', value: record.customerAddress),
          ],
          if (record.customerTaxId.isNotEmpty) ...[
            const Divider(height: 20),
            _InfoRow(label: 'GSTIN / Tax ID', value: record.customerTaxId),
          ],
          const Divider(height: 20),
          _InfoRow(label: 'Invoice Number', value: record.invoiceNumber),
          const Divider(height: 20),
          _InfoRow(
            label: 'Invoice Total',
            value: '$symbol${record.invoiceTotal.toStringAsFixed(2)}',
          ),
          const Divider(height: 20),
          _InfoRow(
            label: 'Total Paid on Invoice',
            value: '$symbol${record.invoicePaidTotal.toStringAsFixed(2)}',
          ),
          const Divider(height: 20),
          _InfoRow(
            label: 'Balance Due',
            value: '$symbol${record.balanceDue.toStringAsFixed(2)}',
            valueColor: record.balanceDue > 0.01
                ? AppColors.statusOverdueText
                : const Color(0xFF047857),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchasedItemsCard(
    PaymentTransactionRecord record,
    String symbol,
  ) {
    return _SectionCard(
      title: 'Purchased Products (${record.items.length})',
      child: record.items.isEmpty
          ? Text(
              'No individual product lines recorded for this invoice.',
              style: AppTextStyles.cardSubtitle,
            )
          : Column(
              children: [
                for (var i = 0; i < record.items.length; i++) ...[
                  if (i > 0) const Divider(height: 22),
                  _PurchasedItemRow(item: record.items[i], symbol: symbol),
                ],
              ],
            ),
    );
  }

  Widget _buildInvoicePaymentsTimelineCard(
    PaymentTransactionRecord current,
    String symbol,
  ) {
    return _SectionCard(
      title: 'All Payments on ${current.invoiceNumber}',
      child: Column(
        children: [
          for (var i = 0; i < _invoicePayments.length; i++) ...[
            if (i > 0) const Divider(height: 18),
            InkWell(
              onTap: _invoicePayments[i].referenceId == current.referenceId
                  ? null
                  : () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => PaymentDetailsPage(
                            payment: _invoicePayments[i],
                            repository: _repo,
                          ),
                        ),
                      );
                    },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: _invoicePayments[i].referenceId == current.referenceId
                      ? AppColors.primaryBlueLight
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      _invoicePayments[i].channel == PaymentChannel.online
                          ? Icons.wifi_tethering_rounded
                          : Icons.point_of_sale_rounded,
                      size: 18,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _invoicePayments[i].referenceId,
                            style: AppTextStyles.cardTitle.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_invoicePayments[i].channel.label} · ${_invoicePayments[i].methodLabel} · ${DateFormat('dd MMM yyyy').format(_invoicePayments[i].paidAt)}',
                            style: AppTextStyles.cardSubtitle.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$symbol${_invoicePayments[i].amount.toStringAsFixed(2)}',
                      style: AppTextStyles.cardTitle,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 16),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(label, style: AppTextStyles.cardSubtitle),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 14,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _PurchasedItemRow extends StatelessWidget {
  final PaymentPurchasedItem item;
  final String symbol;

  const _PurchasedItemRow({
    required this.item,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    final unitRate = '$symbol${item.unitPrice.toStringAsFixed(2)}';
    final taxLabel = item.gstRate > 0
        ? ' · GST ${item.gstRate.toStringAsFixed(item.gstRate.truncateToDouble() == item.gstRate ? 0 : 1)}%'
        : '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.iconBgBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            item.isService
                ? Icons.miscellaneous_services_rounded
                : Icons.inventory_2_outlined,
            size: 18,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.productName,
                style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 3),
              Text(
                '${item.formattedQuantity} ${item.unit} × $unitRate$taxLabel',
                style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
              ),
              if (item.discount > 0 || item.hsnSac != null) ...[
                const SizedBox(height: 2),
                Text(
                  [
                    if (item.hsnSac != null && item.hsnSac!.isNotEmpty)
                      'HSN/SAC ${item.hsnSac}',
                    if (item.discount > 0)
                      'Disc: -$symbol${item.discount.toStringAsFixed(2)}',
                  ].join(' · '),
                  style: AppTextStyles.cardSubtitle.copyWith(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$symbol${item.lineTotal.toStringAsFixed(2)}',
          style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();
    final Color bg;
    final Color text;
    if (lower == 'paid') {
      bg = const Color(0xFFECFDF5);
      text = const Color(0xFF047857);
    } else if (lower.contains('overdue')) {
      bg = AppColors.statusOverdueBg;
      text = AppColors.statusOverdueText;
    } else {
      bg = AppColors.statusPendingBg;
      text = AppColors.statusPendingText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        status,
        style: AppTextStyles.pillBadgeText.copyWith(color: text),
      ),
    );
  }
}
