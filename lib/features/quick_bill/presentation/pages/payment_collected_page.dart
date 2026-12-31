import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/services/app_permission_service.dart';
import '../../../../core/services/thermal_printer_service.dart';
import '../../../../core/widgets/thermal_printer_connect_sheet.dart';
import '../../../../core/di/injection_container.dart';
import '../../../account/domain/entities/invoice_layout_template.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_event.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/invoice_layout_page.dart';
import '../../../account/presentation/pages/thermal_printer_settings_page.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
import '../../../billing/presentation/pages/payment_details_page.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';
import '../../../invoice_preview/presentation/bloc/invoice_preview_bloc.dart';
import '../../../invoice_preview/presentation/pages/invoice_preview_page.dart';
import '../../../invoice_preview/presentation/pages/share_document_page.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';

/// Screen displayed after tapping "Collect Payment".
/// Dynamically adapts to the billing mode selected by the merchant during onboarding:
/// - [BillingType.both]: displays BOTH "Standard Invoice" and "Thermal Printing" options.
/// - [BillingType.invoice]: displays ONLY the "Standard Invoice" option.
/// - [BillingType.thermal]: displays ONLY the "Thermal Printing" option.
class PaymentCollectedPage extends StatefulWidget {
  final QuickBillDraft draft;
  final BillingType? billingType;
  final VoidCallback? onDone;
  final VoidCallback? onBack;

  const PaymentCollectedPage({
    super.key,
    required this.draft,
    this.billingType,
    this.onDone,
    this.onBack,
  });

  @override
  State<PaymentCollectedPage> createState() => _PaymentCollectedPageState();
}

class _PaymentCollectedPageState extends State<PaymentCollectedPage> {
  late BillingType _currentBillingType;
  late String _currentInvoiceLayout;
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    _currentBillingType = widget.billingType ?? BillingType.both;
    _currentInvoiceLayout = 'Classic';
    ThermalPrinterService.instance.isConnected();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
      }
    });
  }

  BillingType _resolveBillingType(BuildContext context) {
    if (widget.billingType != null) {
      return widget.billingType!;
    }
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        return accountState.preferences.billingType;
      }
    } catch (_) {}
    return _currentBillingType;
  }

  String _resolveInvoiceLayout(BuildContext context) {
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        return accountState.preferences.invoiceLayout;
      }
    } catch (_) {}
    return _currentInvoiceLayout;
  }

  void _updateInvoiceLayout(String newLayout) {
    setState(() {
      _currentInvoiceLayout = newLayout;
    });
    try {
      final accountBloc = context.read<AccountBloc>();
      final currentState = accountBloc.state;
      if (currentState is AccountLoadedState) {
        final updatedPrefs = currentState.preferences.copyWith(
          invoiceLayout: newLayout,
        );
        accountBloc.add(SavePreferencesEvent(updatedPrefs));
      }
    } catch (_) {}
  }

  void _updateBillingType(BillingType newType) {
    setState(() {
      _currentBillingType = newType;
    });
    try {
      final accountBloc = context.read<AccountBloc>();
      final currentState = accountBloc.state;
      if (currentState is AccountLoadedState) {
        final updatedPrefs = currentState.preferences.copyWith(
          billingType: newType,
        );
        accountBloc.add(SavePreferencesEvent(updatedPrefs));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final activeBillingType = _resolveBillingType(context);
    final activeInvoiceLayout = _resolveInvoiceLayout(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildScrollView(context, activeBillingType, activeInvoiceLayout, isDesktop: false),
          tablet: (context) => _buildScrollView(context, activeBillingType, activeInvoiceLayout, isDesktop: false),
          desktop: (context) => _buildScrollView(context, activeBillingType, activeInvoiceLayout, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildScrollView(
    BuildContext context,
    BillingType activeBillingType,
    String activeInvoiceLayout, {
    required bool isDesktop,
  }) {
    final content = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        18,
        isDesktop ? 32 : 20,
        28,
      ),
      child: _buildMainColumn(context, activeBillingType, activeInvoiceLayout),
    );

    if (isDesktop || context.isTablet) {
      return ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 720,
        child: content,
      );
    }
    return content;
  }

  Widget _buildMainColumn(
    BuildContext context,
    BillingType activeBillingType,
    String activeInvoiceLayout,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context, activeBillingType),
        const SizedBox(height: 24),
        _buildSuccessHeroCard(),
        const SizedBox(height: 20),
        _buildBillDetailsCard(),
        const SizedBox(height: 28),
        _buildOutputOptionsHeader(activeBillingType),
        const SizedBox(height: 14),
        _buildDynamicOutputCards(context, activeBillingType, activeInvoiceLayout),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, BillingType activeBillingType) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back, size: 24),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              _handleBack(context);
            }
          },
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Payment Collected',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${widget.draft.invoiceNumber} · Fully Settled',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Mode indicator button that allows instant testing/switching between modes
        InkWell(
          onTap: () => _showModeSelectionDialog(context, activeBillingType),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  activeBillingType == BillingType.both
                      ? Icons.auto_awesome
                      : (activeBillingType == BillingType.thermal
                          ? Icons.receipt_long
                          : Icons.description),
                  size: 14,
                  color: const Color(0xFF0F3E99),
                ),
                const SizedBox(width: 5),
                Text(
                  activeBillingType == BillingType.both
                      ? 'Both'
                      : (activeBillingType == BillingType.thermal
                          ? 'Thermal'
                          : 'Invoice'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3E99),
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.arrow_drop_down,
                  size: 16,
                  color: Color(0xFF0F3E99),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessHeroCard() {
    final methodStr = widget.draft.paymentMethod.name.toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF16A34A),
                size: 36,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Payment Received',
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF15803D),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '₹${widget.draft.grandTotal.toStringAsFixed(2)}',
            style: AppTextStyles.salesHeroAmount.copyWith(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.payments_outlined,
                  size: 14,
                  color: Color(0xFF16A34A),
                ),
                const SizedBox(width: 6),
                Text(
                  'Paid via $methodStr',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillDetailsCard() {
    final dateFormatted = DateFormat('d MMM yyyy, h:mm a').format(widget.draft.date);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Customer',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.draft.customer.name,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.cardBorder),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Invoice No.',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.draft.invoiceNumber,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.cardBorder),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Items Billed',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${widget.draft.products.length} Items (₹${widget.draft.subtotal.toStringAsFixed(2)})',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.cardBorder),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Date & Time',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  dateFormatted,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          if (widget.draft.paymentMethod != PaymentMethodType.credit) ...[
            const Divider(height: 20, color: AppColors.cardBorder),
            _buildPaymentReferenceRows(),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentReferenceRows() {
    final channel = classifyPaymentMethod(widget.draft.paymentMethod.name);
    final refId = PaymentReferenceGenerator.resolveOrGenerate(
      explicitReference: widget.draft.paymentReference,
      method: widget.draft.paymentMethod.name,
      paidAt: widget.draft.date,
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Payment Mode',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                channel.detailedLabel,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: channel == PaymentChannel.online
                      ? const Color(0xFF1D4ED8)
                      : const Color(0xFF047857),
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 20, color: AppColors.cardBorder),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Reference ID',
              style: AppTextStyles.cardSubtitle.copyWith(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      refId,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    key: const ValueKey('payment_collected_copy_ref_btn'),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: refId));
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Copied Reference ID: $refId'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const ValueKey('payment_collected_history_btn'),
            onPressed: () async {
              final navigator = Navigator.of(context);
              await InjectionContainer.paymentHistoryRepository
                  .recordQuickBillPayment(
                widget.draft,
                resolvedReference: refId,
              );
              if (!mounted) return;
              await navigator.push(
                MaterialPageRoute(
                  builder: (_) => PaymentDetailsPage(referenceId: refId),
                ),
              );
            },
            icon: const Icon(Icons.track_changes_rounded, size: 17),
            label: const Text('Track Payment Details'),
          ),
        ),
      ],
    );
  }

  Widget _buildOutputOptionsHeader(BillingType activeBillingType) {
    String subtitle;
    if (activeBillingType == BillingType.both) {
      subtitle = 'Both Standard Invoice & Thermal POS Printing are enabled.';
    } else if (activeBillingType == BillingType.invoice) {
      subtitle = 'Configured for Standard Invoices only (from initial setup).';
    } else {
      subtitle = 'Configured for Thermal POS Printing only (from initial setup).';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Billing & Print Options',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildDynamicOutputCards(
    BuildContext context,
    BillingType activeBillingType,
    String activeInvoiceLayout,
  ) {
    // If BOTH is selected: show BOTH options
    if (activeBillingType == BillingType.both) {
      return Column(
        children: [
          _buildStandardInvoiceCard(context, activeInvoiceLayout),
          const SizedBox(height: 14),
          _buildThermalPrintingCard(context),
        ],
      );
    }

    // If INVOICE only is selected: show ONLY the invoice option
    if (activeBillingType == BillingType.invoice) {
      return Column(
        children: [
          _buildStandardInvoiceCard(context, activeInvoiceLayout),
          const SizedBox(height: 12),
          _buildSetupNotice(
            context,
            'Thermal printing option is hidden because "Standard Invoice" was selected in onboarding setup.',
          ),
        ],
      );
    }

    // If THERMAL only is selected: show ONLY the thermal printing option
    return Column(
      children: [
        _buildThermalPrintingCard(context),
        const SizedBox(height: 12),
        _buildSetupNotice(
          context,
          'Standard A4 invoice option is hidden because "Thermal Printing" was selected in onboarding setup.',
        ),
      ],
    );
  }

  Widget _buildStandardInvoiceCard(BuildContext context, String activeInvoiceLayout) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F3E99).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: Color(0xFF0F3E99),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        const Text(
                          'Standard Invoice',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2EBF8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'A4 / PDF',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F3E99),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Formal tax invoice, GST breakdown, PDF download & WhatsApp sharing',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Active Invoice Layout Badge & Change Button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.palette_outlined,
                  size: 16,
                  color: Color(0xFF0F3E99),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Invoice Layout: ',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                      children: [
                        TextSpan(
                          text: activeInvoiceLayout,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F3E99),
                          ),
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () => _showChangeLayoutBottomSheet(context, activeInvoiceLayout),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.swap_horiz,
                          size: 15,
                          color: Color(0xFF0F3E99),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Change Layout',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F3E99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    InvoicePreviewBloc? bloc;
                    try {
                      bloc = context.read<InvoicePreviewBloc>();
                    } catch (_) {}

                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) {
                          final page = InvoicePreviewPage(
                            invoiceNumber: widget.draft.invoiceNumber,
                            layout: activeInvoiceLayout,
                          );
                          if (bloc != null) {
                            return BlocProvider<InvoicePreviewBloc>.value(
                              value: bloc,
                              child: page,
                            );
                          }
                          return BlocProvider<InvoicePreviewBloc>(
                            create: (_) => InjectionContainer.createInvoicePreviewBloc(
                              widget.draft.invoiceNumber,
                            ),
                            child: page,
                          );
                        },
                      ),
                    );
                  },
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('View Invoice'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F3E99),
                    side: const BorderSide(color: Color(0xFF0F3E99)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final customerPhone = widget.draft.customer.description;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ShareDocumentPage(
                          invoiceNumber: widget.draft.invoiceNumber,
                          draft: widget.draft,
                          layout: activeInvoiceLayout,
                          recipientPhoneNumber: customerPhone,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share Invoice'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F3E99),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showChangeLayoutBottomSheet(BuildContext context, String currentLayout) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Change Invoice Layout',
                      style: AppTextStyles.storeTitle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => Navigator.of(bottomSheetContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Select a template for your invoices. Changes are saved as your new default.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              ...InvoiceLayoutTemplate.defaultTemplates.map((template) {
                final isSelected = currentLayout.toLowerCase() == template.id.toLowerCase();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () {
                      _updateInvoiceLayout(template.id);
                      Navigator.of(bottomSheetContext).pop();
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Invoice layout changed to "${template.id}"!'),
                          backgroundColor: AppColors.primaryBlue,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFF0F5FF) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.8 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        template.title,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isSelected) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0F3E99),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'ACTIVE',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  template.description,
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(bottomSheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const InvoiceLayoutPage()),
                    );
                  },
                  icon: const Icon(Icons.palette_outlined, size: 16, color: Color(0xFF0F3E99)),
                  label: const Text(
                    'Full Invoice Layout Settings & Customize',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F3E99)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _resolveThermalSummary(BuildContext context) {
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final width = accountState.preferences.paperSize.contains('80') ? '80mm' : '58mm';
        final layout = accountState.preferences.thermalLayout.split(' ').first;
        return '$width · $layout';
      }
    } catch (_) {}
    return '58mm · Standard';
  }

  void _openThermalPrinterSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) {
          try {
            return BlocProvider.value(
              value: context.read<AccountBloc>(),
              child: const ThermalPrinterSettingsPage(),
            );
          } catch (_) {
            return const ThermalPrinterSettingsPage();
          }
        },
      ),
    );
  }

  Widget _buildThermalPrintingCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.actionAmber.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFFB45309),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        const Text(
                          'Thermal Printing',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            '58mm / 80mm',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      FeatureFlags.enableUsbPrinting
                          ? 'Fast compact counter receipt for Bluetooth / USB POS printers'
                          : 'Fast compact counter receipt for Bluetooth POS printers',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Thermal Settings Summary badge & Configure link
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDE68A), width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bluetooth_connected_outlined,
                  size: 16,
                  color: Color(0xFFB45309),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Thermal Setup: ',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF78350F),
                      ),
                      children: [
                        TextSpan(
                          text: _resolveThermalSummary(context),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () => _openThermalPrinterSettings(context),
                  borderRadius: BorderRadius.circular(6),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.settings_outlined,
                          size: 14,
                          color: Color(0xFFB45309),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Settings',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Real-time live Bluetooth Connection Status indicator
          AnimatedBuilder(
            animation: Listenable.merge([
              ThermalPrinterService.instance.connectionNotifier,
              ThermalPrinterService.instance.isBluetoothEnabledNotifier,
              ThermalPrinterService.instance.isPermissionGrantedNotifier,
              ThermalPrinterService.instance.isAutoConnectingNotifier,
            ]),
            builder: (context, _) {
              return FutureBuilder<PrinterConnectionState>(
                future: ThermalPrinterService.instance.getDetailedConnectionState(),
                builder: (context, snapshot) {
                  final isConnected = ThermalPrinterService.instance.connectionNotifier.value;
                  final isBtOn = ThermalPrinterService.instance.isBluetoothEnabledNotifier.value;
                  final isConnecting = ThermalPrinterService.instance.isAutoConnectingNotifier.value;
                  final state = snapshot.data ??
                      (!isBtOn
                          ? PrinterConnectionState.bluetoothOff
                          : (isConnected
                              ? PrinterConnectionState.connected
                              : (isConnecting
                                  ? PrinterConnectionState.connecting
                                  : PrinterConnectionState.disconnected)));

                  final printerName = ThermalPrinterService.instance.connectedPrinterName;

                  Color dotColor;
                  String text;
                  String badgeText;
                  Color badgeBg;
                  Color badgeTextColor;
                  Color cardBg;
                  Color cardBorder;

                  switch (state) {
                    case PrinterConnectionState.bluetoothOff:
                      dotColor = const Color(0xFFDC2626);
                      text = 'Bluetooth is OFF · Tap to turn on Bluetooth';
                      badgeText = 'BLUETOOTH OFF';
                      badgeBg = const Color(0xFFFEE2E2);
                      badgeTextColor = const Color(0xFF991B1B);
                      cardBg = const Color(0xFFFEF2F2);
                      cardBorder = const Color(0xFFFECACA);
                      break;
                    case PrinterConnectionState.permissionDenied:
                      dotColor = const Color(0xFFD97706);
                      text = 'Bluetooth permissions required to print';
                      badgeText = 'PERMISSION';
                      badgeBg = const Color(0xFFFEF3C7);
                      badgeTextColor = const Color(0xFF92400E);
                      cardBg = Colors.white;
                      cardBorder = const Color(0xFFFDE68A);
                      break;
                    case PrinterConnectionState.noPrinterConfigured:
                      dotColor = const Color(0xFFD97706);
                      text = 'No printer connected · Tap to search & pair';
                      badgeText = 'NOT PAIRED';
                      badgeBg = const Color(0xFFFEF3C7);
                      badgeTextColor = const Color(0xFF92400E);
                      cardBg = Colors.white;
                      cardBorder = const Color(0xFFFDE68A);
                      break;
                    case PrinterConnectionState.connecting:
                      dotColor = const Color(0xFF2563EB);
                      text = 'Connecting to thermal printer...';
                      badgeText = 'CONNECTING';
                      badgeBg = const Color(0xFFDBEAFE);
                      badgeTextColor = const Color(0xFF1E40AF);
                      cardBg = const Color(0xFFEFF6FF);
                      cardBorder = const Color(0xFFBFDBFE);
                      break;
                    case PrinterConnectionState.connected:
                      dotColor = const Color(0xFF16A34A);
                      text = 'Connected: ${printerName ?? 'Thermal POS Printer'}';
                      badgeText = 'ONLINE';
                      badgeBg = const Color(0xFFDCFCE7);
                      badgeTextColor = const Color(0xFF166534);
                      cardBg = const Color(0xFFF0FDF4);
                      cardBorder = const Color(0xFF86EFAC);
                      break;
                    case PrinterConnectionState.disconnected:
                      dotColor = const Color(0xFF94A3B8);
                      text = 'Device not connected · Ready on print';
                      badgeText = 'DISCONNECTED';
                      badgeBg = const Color(0xFFF1F5F9);
                      badgeTextColor = const Color(0xFF475569);
                      cardBg = Colors.white;
                      cardBorder = const Color(0xFFE2E8F0);
                      break;
                  }

                  return InkWell(
                    onTap: () async {
                      if (state == PrinterConnectionState.permissionDenied) {
                        await AppPermissionService.requestBluetoothPermissions(
                          context,
                        );
                        if (mounted) setState(() {});
                      } else if (ThermalPrinterService
                          .instance.isPlatformSupported) {
                        await showThermalPrinterConnectSheet(
                          context,
                          title: state == PrinterConnectionState.bluetoothOff
                              ? 'Turn On Bluetooth'
                              : 'Connect Thermal Printer',
                          onOpenSettings: () =>
                              _openThermalPrinterSettings(context),
                          onConnectionChanged: () {
                            if (mounted) setState(() {});
                          },
                        );
                      } else {
                        _openThermalPrinterSettings(context);
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cardBorder, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              text,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: state == PrinterConnectionState.connected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: state == PrinterConnectionState.bluetoothOff
                                    ? const Color(0xFFDC2626)
                                    : (state == PrinterConnectionState.connected
                                        ? const Color(0xFF166534)
                                        : const Color(0xFF64748B)),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: badgeTextColor,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isPrinting ? null : () => _handleThermalPrint(context),
              icon: _isPrinting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print_outlined, size: 18),
              label: Text(
                _isPrinting ? 'Printing Receipt...' : 'Print Thermal Receipt',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.actionAmber,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupNotice(BuildContext context, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: Color(0xFF64748B),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF475569),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: 600,
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () {
                      if (widget.onBack != null) {
                        widget.onBack!();
                      } else {
                        _handleBack(context);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.cardBorder, width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => _handleFinishAndNewBill(context),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text(
                      'Done / New Bill',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3E99),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _dispatchReceiptPrintJob({
    required String storeName,
    required String gstin,
    required String dateStr,
    required List<ThermalReceiptItem> items,
    required String upiId,
    required PaperSize paperSize,
    required String layout,
    required String? footer,
    required bool printGstBreakdown,
    required int copies,
  }) async {
    final bytes = await ThermalPrinterService.instance.generateInvoiceReceiptBytes(
      storeName: storeName,
      gstin: gstin,
      invoiceNo: widget.draft.invoiceNumber,
      date: dateStr,
      customerName: widget.draft.customer.name,
      items: items,
      subtotal: widget.draft.subtotal,
      taxAmount: widget.draft.gstAmount,
      grandTotal: widget.draft.grandTotal,
      upiId: upiId,
      paperSize: paperSize,
      layout: layout,
      receiptFooter: footer,
      printGstBreakdown: printGstBreakdown,
    );

    bool printSuccess = true;
    for (int i = 0; i < copies; i++) {
      final res = await ThermalPrinterService.instance.printBytes(bytes);
      if (!res) printSuccess = false;
    }
    return printSuccess;
  }

  Future<void> _handleThermalPrint(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // Retrieve merchant thermal preferences before async calls
    String paperSizeStr = '58mm';
    String layout = 'Standard';
    int copies = 1;
    String? footer;
    bool printGstBreakdown = true;
    String storeName = 'Your Store';
    String gstin = '';
    String upiId = '';

    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final prefs = accountState.preferences;
        paperSizeStr = prefs.paperSize;
        layout = prefs.thermalLayout;
        copies = prefs.printCopies.clamp(1, 5);
        footer = prefs.receiptFooter.isNotEmpty ? prefs.receiptFooter : null;
        printGstBreakdown = prefs.printGstBreakdown;
        if (accountState.profile.storeName.isNotEmpty) {
          storeName = accountState.profile.storeName;
        }
        if (accountState.profile.gstin.isNotEmpty) {
          gstin = accountState.profile.gstin;
        }
        if (accountState.profile.upiId.isNotEmpty) {
          upiId = accountState.profile.upiId;
        }
      }
    } catch (_) {}

    setState(() => _isPrinting = true);

    try {
      final items = widget.draft.products
          .map(
            (p) => ThermalReceiptItem(
              name: p.name,
              quantity: p.quantity,
              quantityMilli: p.quantityMilli,
              rate: p.unitPrice,
              total: p.lineTotal,
            ),
          )
          .toList();

      final dateStr = DateFormat('dd-MM-yyyy HH:mm').format(widget.draft.date);
      final paperSize =
          paperSizeStr.contains('80') ? PaperSize.mm80 : PaperSize.mm58;

      Future<bool> runPrintJob() => _dispatchReceiptPrintJob(
            storeName: storeName,
            gstin: gstin,
            dateStr: dateStr,
            items: items,
            upiId: upiId,
            paperSize: paperSize,
            layout: layout,
            footer: footer,
            printGstBreakdown: printGstBreakdown,
            copies: copies,
          );

      // Verify thermal printer readiness with comprehensive checks
      final readiness =
          await ThermalPrinterService.instance.ensureReadyForPrinting();

      if (!readiness.success) {
        if (!mounted) return;
        setState(() => _isPrinting = false);

        if (ThermalPrinterService.instance.isPlatformSupported) {
          final outcome = await showThermalPrinterConnectSheet(
            this.context,
            title: readiness.state == PrinterConnectionState.bluetoothOff
                ? 'Turn On Bluetooth to Print'
                : 'Connect Thermal Printer',
            contextNotice: readiness.message,
            primaryPrintLabel: 'Print Thermal Receipt',
            onPrintNow: runPrintJob,
            onPreviewReceipt: () =>
                _showThermalReceiptPreview(this.context, dateStr, items),
            onOpenSettings: () => _openThermalPrinterSettings(this.context),
            onConnectionChanged: () {
              if (mounted) setState(() {});
            },
          );
          if (outcome == ThermalConnectSheetResult.printed && mounted) {
            scaffoldMessenger.hideCurrentSnackBar();
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(
                  copies > 1
                      ? 'Printed $copies receipt copies successfully!'
                      : 'Thermal receipt printed successfully!',
                ),
                backgroundColor: const Color(0xFF16A34A),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }

        scaffoldMessenger.hideCurrentSnackBar();
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(readiness.message),
            backgroundColor:
                readiness.state == PrinterConnectionState.bluetoothOff
                    ? const Color(0xFFDC2626)
                    : AppColors.statusOverdueText,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            action: (readiness.state ==
                        PrinterConnectionState.noPrinterConfigured ||
                    readiness.state == PrinterConnectionState.disconnected ||
                    readiness.state == PrinterConnectionState.permissionDenied)
                ? SnackBarAction(
                    label: 'Settings',
                    textColor: Colors.white,
                    onPressed: () =>
                        _openThermalPrinterSettings(this.context),
                  )
                : null,
          ),
        );

        // Show simulated receipt modal as digital preview fallback on desktop/web
        _showThermalReceiptPreview(this.context, dateStr, items);
        return;
      }

      final printSuccess = await runPrintJob();

      if (mounted) {
        if (printSuccess) {
          scaffoldMessenger.hideCurrentSnackBar();
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(
                copies > 1
                    ? 'Printed $copies receipt copies successfully!'
                    : 'Thermal receipt printed successfully!',
              ),
              backgroundColor: const Color(0xFF16A34A),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (ThermalPrinterService.instance.isPlatformSupported) {
          final outcome = await showThermalPrinterConnectSheet(
            this.context,
            title: 'Connect Thermal Printer',
            contextNotice:
                'No printing machine responded. Check printer power or connect another printer below.',
            primaryPrintLabel: 'Print Thermal Receipt',
            onPrintNow: runPrintJob,
            onPreviewReceipt: () =>
                _showThermalReceiptPreview(this.context, dateStr, items),
            onOpenSettings: () => _openThermalPrinterSettings(this.context),
            onConnectionChanged: () {
              if (mounted) setState(() {});
            },
          );
          if (outcome == ThermalConnectSheetResult.printed && mounted) {
            scaffoldMessenger.hideCurrentSnackBar();
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(
                  copies > 1
                      ? 'Printed $copies receipt copies successfully!'
                      : 'Thermal receipt printed successfully!',
                ),
                backgroundColor: const Color(0xFF16A34A),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          scaffoldMessenger.hideCurrentSnackBar();
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: const Text('Device not connected. Printer failed to print receipt.'),
              backgroundColor: AppColors.statusOverdueText,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Settings',
                textColor: Colors.white,
                onPressed: () => _openThermalPrinterSettings(this.context),
              ),
            ),
          );
          _showThermalReceiptPreview(this.context, dateStr, items);
        }
      }
    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Thermal printing: ${e.toString()}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrinting = false);
      }
    }
  }

  void _showThermalReceiptPreview(
    BuildContext context,
    String dateStr,
    List<ThermalReceiptItem> items,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Thermal Receipt Preview',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'YOUR STORE',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const Text(
                    'GSTIN: Active',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                  const Text(
                    'TAX INVOICE',
                    style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const Text(
                    '--------------------------------',
                    style: TextStyle(fontFamily: 'monospace'),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Inv: ${widget.draft.invoiceNumber}',
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                        ),
                      ),
                      Text(dateStr, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('To: ${widget.draft.customer.name}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                  ),
                  const Text(
                    '--------------------------------',
                    style: TextStyle(fontFamily: 'monospace'),
                  ),
                  ...items.map(
                    (it) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${it.name} x${it.quantityFormatted}',
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '₹${it.total.toStringAsFixed(2)}',
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    '--------------------------------',
                    style: TextStyle(fontFamily: 'monospace'),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal:', style: TextStyle(fontFamily: 'monospace', fontSize: 12)),
                      Text('₹${widget.draft.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('GST Tax:', style: TextStyle(fontFamily: 'monospace', fontSize: 12)),
                      Text('₹${widget.draft.gstAmount.toStringAsFixed(2)}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                    ],
                  ),
                  const Text(
                    '================================',
                    style: TextStyle(fontFamily: 'monospace'),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('TOTAL:', style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('₹${widget.draft.grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  const Text(
                    '================================',
                    style: TextStyle(fontFamily: 'monospace'),
                  ),
                  const Text(
                    'Thank you for your business!',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      if (ThermalPrinterService.instance.isPlatformSupported) {
                        await showThermalPrinterConnectSheet(
                          context,
                          title: 'Connect Thermal Printer',
                          onOpenSettings: () =>
                              _openThermalPrinterSettings(context),
                          onConnectionChanged: () {
                            if (mounted) setState(() {});
                          },
                        );
                      } else {
                        _openThermalPrinterSettings(context);
                      }
                    },
                    icon: const Icon(Icons.bluetooth_searching, size: 16),
                    label: const Text('Pair Printer'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F3E99),
                      side: const BorderSide(color: Color(0xFF0F3E99)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Thermal print job dispatched to POS device!'),
                          backgroundColor: Color(0xFF16A34A),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Simulate Print (Test)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.actionAmber,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showModeSelectionDialog(BuildContext context, BillingType current) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Billing Mode (Test)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModeTile(
              ctx,
              BillingType.both,
              'Both (Hybrid)',
              'Shows both Standard Invoice and Thermal POS options',
              current,
            ),
            _buildModeTile(
              ctx,
              BillingType.invoice,
              'Standard Invoice Only',
              'Shows only the Standard Invoice option',
              current,
            ),
            _buildModeTile(
              ctx,
              BillingType.thermal,
              'Thermal Printing Only',
              'Shows only the Thermal Printing option',
              current,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTile(
    BuildContext ctx,
    BillingType value,
    String title,
    String subtitle,
    BillingType current,
  ) {
    final isSelected = current == value;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Icon(
          isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: isSelected ? const Color(0xFF0F3E99) : Colors.grey,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        onTap: () {
          _updateBillingType(value);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _handleBack(BuildContext context) {
    try {
      context.read<QuickBillBloc>().add(const ResetQuickBillEvent());
    } catch (_) {}

    if (widget.onBack != null) {
      widget.onBack!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationShell(initialIndex: 0),
        ),
        (route) => false,
      );
    }
  }

  void _handleFinishAndNewBill(BuildContext context) {
    try {
      context.read<QuickBillBloc>().add(const ResetQuickBillEvent());
    } catch (_) {}

    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      // Redirect directly to Create Bill tab (Add Products screen)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationShell(initialIndex: 0),
        ),
        (route) => false,
      );
    }
  }
}
