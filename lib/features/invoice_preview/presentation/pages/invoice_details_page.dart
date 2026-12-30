import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/di/injection_container.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
import '../../../billing/presentation/pages/payment_details_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/invoice_detail.dart';
import 'pending_invoice_preview_page.dart';
import 'record_payment_page.dart';
import '../bloc/invoice_preview_bloc.dart';
import '../bloc/invoice_preview_event.dart';
import '../bloc/invoice_preview_state.dart';

class InvoiceDetailsPage extends StatelessWidget {
  final String invoiceNumber;
  final InvoiceDetail? initialInvoice;

  const InvoiceDetailsPage({
    super.key,
    this.invoiceNumber = '',
    this.initialInvoice,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InvoicePreviewBloc, InvoicePreviewState>(
      listener: (context, state) {
        if (state is InvoicePreviewErrorState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${state.message}'),
              backgroundColor: AppColors.statusOverdueText,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is InvoicePreviewLoadingState || state is InvoicePreviewInitialState) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            ),
          );
        }

        if (state is InvoicePreviewErrorState) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.statusOverdueText),
                  const SizedBox(height: 16),
                  Text('Failed to load invoice: ${state.message}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<InvoicePreviewBloc>().add(LoadInvoicePreviewEvent(invoiceNumber));
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is InvoicePreviewLoadedState || initialInvoice != null) {
          final invoice = initialInvoice ?? (state as InvoicePreviewLoadedState).invoice;
          final isPending = !invoice.isPaid;
          final isDesktopTablet = !context.isMobile;
          final invoiceId = _invoiceId(invoice);
          final clientName = invoice.client.clientName;

          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: isDesktopTablet
                ? CommonAppBar(
                    title: invoiceId,
                    subtitle: clientName.isNotEmpty ? clientName : 'Invoice details',
                    showBackButton: true,
                    backgroundColor: AppColors.background,
                  )
                : null,
            body: SafeArea(
              top: !isDesktopTablet,
              child: ResponsiveLayout(
                mobile: (ctx) => _buildMobile(ctx, invoice, isPending),
                tablet: (ctx) => _buildConstrained(ctx, invoice, isPending, isDesktop: false),
                desktop: (ctx) => _buildConstrained(ctx, invoice, isPending, isDesktop: true),
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildMobile(BuildContext context, dynamic invoice, bool isPending) {
    final invoiceId = _invoiceId(invoice);
    final clientName = invoice is Map ? (invoice['clientName'] as String? ?? '') : invoice.client.clientName;
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, invoiceId, clientName),
          const SizedBox(height: 18),
          _buildBalanceSection(invoice, isPending),
          const SizedBox(height: 18),
          _buildMetaRows(invoice),
          const SizedBox(height: 24),
          _buildInvoiceItems(invoice),
          const SizedBox(height: 24),
          _buildActivity(context, invoice),
          const SizedBox(height: 20),
          _buildActionButtons(context, invoice),
        ],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, dynamic invoice, bool isPending, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBalanceSection(invoice, isPending),
              const SizedBox(height: 18),
              _buildMetaRows(invoice),
              const SizedBox(height: 24),
              _buildInvoiceItems(invoice),
              const SizedBox(height: 24),
              _buildActivity(context, invoice),
              const SizedBox(height: 20),
              _buildActionButtons(context, invoice),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String invoiceNumber, String clientName) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Invoice Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(
                clientName.isNotEmpty ? '$invoiceNumber · $clientName' : invoiceNumber,
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceSection(dynamic invoice, bool isPending) {
    final total = _asCurrencyValue(invoice is Map ? invoice['total'] : invoice.total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('₹${_formatCurrency(total)}', style: AppTextStyles.salesHeroAmount.copyWith(color: AppColors.textPrimary, fontSize: 36, letterSpacing: -1.0)),
        const SizedBox(height: 8),
        Text('Balance due', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isPending ? AppColors.statusPendingBg : AppColors.statusPaidBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isPending ? AppColors.statusPendingDot : AppColors.statusPaidDot,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isPending ? 'Pending' : 'Paid',
                style: AppTextStyles.cardSubtitle.copyWith(
                  color: isPending ? AppColors.statusPendingText : AppColors.statusPaidText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrackedPaymentsSection(BuildContext context, dynamic invoice) {
    final invNumber = _invoiceId(invoice);
    if (invNumber.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<List<PaymentTransactionRecord>>(
      future: InjectionContainer.paymentHistoryRepository.getPaymentsForInvoice(
        invNumber,
      ),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const [];
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tracked Payments',
                style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
              ),
              const SizedBox(height: 10),
              for (final pay in items)
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaymentDetailsPage(payment: pay),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          pay.channel == PaymentChannel.online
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
                                pay.referenceId,
                                style: AppTextStyles.cardTitle.copyWith(
                                  fontSize: 13,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${pay.channel.label} · ${pay.methodLabel}',
                                style: AppTextStyles.cardSubtitle.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetaRows(dynamic invoice) {
    final total = _asCurrencyValue(invoice is Map ? invoice['total'] : invoice.total);
    final clientName = invoice is Map ? (invoice['clientName'] as String? ?? '') : invoice.client.clientName;
    final phone = invoice is Map ? (invoice['phone'] as String? ?? '') : (invoice.client.phone ?? '');
    final DateTime? rawDate = invoice is Map ? null : invoice.client.invoiceDate as DateTime?;
    final DateTime resolvedDate = rawDate ?? DateTime.now();
    final isPaid = invoice is Map ? (invoice['isPaid'] as bool? ?? false) : (invoice.isPaid as bool? ?? false);
    final receivedVal = isPaid ? total : 0.0;
    final dateFmt = DateFormat('d MMM yyyy').format(resolvedDate);
    final dueFmt = DateFormat('d MMM yyyy').format(resolvedDate.add(const Duration(days: 7)));
    return Column(
      children: [
        _metaRow('Invoice total', '₹${_formatCurrency(total)}'),
        _metaRow('Received', receivedVal > 0 ? '₹${_formatCurrency(receivedVal)}' : '₹0.00'),
        _metaRow('Invoice date', dateFmt),
        _metaRow('Due date', dueFmt),
        if (clientName.isNotEmpty) _partyRow(clientName, phone),
      ],
    );
  }

  Widget _metaRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _partyRow(String name, String phone) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(phone, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textPrimary),
        ],
      ),
    );
  }

  Widget _buildInvoiceItems(dynamic invoice) {
    final dynamic rawItems = invoice is Map ? invoice['items'] : invoice.items;
    final List items = rawItems is List ? rawItems : [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Invoice items', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        ...items.map((item) {
          final name = item is Map ? item['name'] : item.name;
          final quantity = item is Map ? item['quantity'] : item.quantity;
          final rate = item is Map ? item['rate'] : item.rate;
          final amount = item is Map ? item['amount'] : item.amount;
          return Container(
            padding: const EdgeInsets.only(bottom: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                        '$quantity pieces × ₹${_formatCurrency(rate)} · Tax included',
                        style: AppTextStyles.cardSubtitle,
                      ),
                    ],
                  ),
                ),
                Text('₹${_formatCurrency(amount)}', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActivity(BuildContext context, dynamic invoice) {
    final DateTime? rawDate = invoice is Map ? null : invoice.client.invoiceDate as DateTime?;
    final resolvedDate = rawDate ?? DateTime.now();
    final activityTime = DateFormat('d MMM • hh:mm a').format(resolvedDate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTrackedPaymentsSection(context, invoice),
        Text('Activity', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _activityRow('Invoice created', activityTime),
      ],
    );
  }

  Widget _activityRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500))),
          Text(value, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, dynamic invoice) {
    final invoiceId = _invoiceId(invoice);
    final clientName = invoice is Map ? (invoice['clientName'] as String? ?? '') : invoice.client.clientName;
    final total = _asCurrencyValue(invoice is Map ? invoice['total'] : invoice.total);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PendingInvoicePreviewPage(invoiceNumber: invoiceId),
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primaryBlue),
              foregroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text(
              'Preview',
              style: AppTextStyles.actionButtonText.copyWith(
                fontSize: 16,
                color: AppColors.primaryBlue,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RecordPaymentPage(
                  invoiceNumber: invoiceId,
                  clientName: clientName,
                  outstandingBalance: total.toDouble(),
                ),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Record Payment', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
          ),
        ),
      ],
    );
  }

  String _formatCurrency(num value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ',',
      );
    }
    return value.toStringAsFixed(2).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  String _invoiceId(dynamic invoice) {
    if (invoice is Map) {
      return (invoice['invoiceNumber'] ?? invoiceNumber) as String;
    }
    return invoice.invoiceNumber ?? invoiceNumber;
  }

  num _asCurrencyValue(dynamic value) {
    if (value is num) {
      return value;
    }
    return 0;
  }
}
