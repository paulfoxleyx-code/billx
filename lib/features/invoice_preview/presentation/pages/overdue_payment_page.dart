import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import 'settled_payment_received_page.dart';

/// Screen displaying Overdue Payment.
/// matching the Figma reference design with full responsive support.
class OverduePaymentPage extends StatefulWidget {
  final String invoiceNumber;
  final String clientName;
  final double amount;
  final String paymentDate;
  final String paymentMethod;
  final VoidCallback? onSavePayment;
  final VoidCallback? onBack;

  const OverduePaymentPage({
    super.key,
    this.invoiceNumber = '',
    this.clientName = '',
    this.amount = 0.0,
    this.paymentDate = '',
    this.paymentMethod = 'Bank transfer',
    this.onSavePayment,
    this.onBack,
  });

  @override
  State<OverduePaymentPage> createState() => _OverduePaymentPageState();
}

class _OverduePaymentPageState extends State<OverduePaymentPage> {
  late final TextEditingController _amountReceivedController;
  late final TextEditingController _paymentMethodController;
  late final TextEditingController _paymentDateController;
  late final TextEditingController _referenceNumberController;

  static String _formatWholeAmount(double value) {
    final intAmount = value.toInt();
    final str = intAmount.toString();
    if (str.length <= 3) return '₹$str';

    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree';
  }

  static String _formatDecimalsAmount(double value) {
    final intPart = value.floor();
    final decimalPart = (value - intPart).toStringAsFixed(2).substring(1);
    final str = intPart.toString();
    if (str.length <= 3) return '₹$str$decimalPart';

    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree$decimalPart';
  }

  @override
  void initState() {
    super.initState();
    _amountReceivedController = TextEditingController(
      text: _formatDecimalsAmount(widget.amount),
    );
    _paymentMethodController = TextEditingController(
      text: widget.paymentMethod,
    );
    _paymentDateController = TextEditingController(
      text: widget.paymentDate,
    );
    _referenceNumberController = TextEditingController();
  }

  @override
  void dispose() {
    _amountReceivedController.dispose();
    _paymentMethodController.dispose();
    _paymentDateController.dispose();
    _referenceNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobileView(context),
          tablet: (context) => _buildTabletView(context),
          desktop: (context) => _buildDesktopView(context),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 640,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 780,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 28),
        _buildHeroSection(),
        const SizedBox(height: 24),
        _buildFormField(
          label: 'Amount received',
          controller: _amountReceivedController,
          hintText: 'e.g. ₹8,400.00',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 20),
        _buildFormField(
          label: 'Payment method',
          controller: _paymentMethodController,
          hintText: 'e.g. Bank transfer, UPI, Cash',
        ),
        const SizedBox(height: 20),
        _buildFormField(
          label: 'Payment date',
          controller: _paymentDateController,
          hintText: 'e.g. 17 Sep 2026',
        ),
        const SizedBox(height: 20),
        _buildFormField(
          label: 'Reference number',
          controller: _referenceNumberController,
          hintText: 'Enter transaction reference',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _savePayment(),
        ),
        const SizedBox(height: 24),
        _buildBalanceRow(),
        const SizedBox(height: 20),
        _buildNoticeCard(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              Navigator.of(context).maybePop();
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
                'Overdue Payment',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${widget.invoiceNumber} · ${widget.clientName}',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatWholeAmount(widget.amount),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Outstanding balance',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    String? hintText,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
            filled: true,
            fillColor: const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Balance after payment',
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          '₹0.00',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildNoticeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Record this payment only after confirming receipt.',
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 13.5,
          color: const Color(0xFF334155),
          height: 1.4,
        ),
      ),
    );
  }

  Future<void> _savePayment() async {
    if (widget.onSavePayment != null) {
      widget.onSavePayment!();
    } else {
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      final rawMethod = _paymentMethodController.text.trim();
      final method =
          rawMethod.isNotEmpty ? rawMethod : widget.paymentMethod;
      final saved = await InjectionContainer.paymentHistoryRepository
          .recordInvoicePayment(
        invoiceNumberOrId: widget.invoiceNumber.isNotEmpty
            ? widget.invoiceNumber
            : 'INV-OVERDUE',
        amount: widget.amount,
        method: method,
        referenceId: _referenceNumberController.text.trim(),
        clientName: widget.clientName,
        invoiceTotalHint: widget.amount,
      );
      if (!mounted) return;
      await navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => SettledPaymentReceivedPage(
            invoiceNumber: widget.invoiceNumber,
            clientName: widget.clientName,
            amount: widget.amount,
            paymentMethod: method,
            paymentDate: widget.paymentDate,
            invoiceTotal: saved.invoiceTotal,
            balanceDue: saved.balanceDue,
            referenceId: saved.referenceId,
          ),
        ),
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Payment recorded successfully!'),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _savePayment,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
          ),
          child: Text(
            'Save Payment',
            style: AppTextStyles.actionButtonText.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}
