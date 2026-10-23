import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import 'invoice_paid_page.dart';

/// Screen displaying Record Payment for remaining balance (INV-2026-047 · Rahul Menon · ₹1,150)
/// matching the Figma reference design with full responsive support.
class RemainingPaymentPage extends StatefulWidget {
  final String invoiceNumber;
  final String clientName;
  final double amount;
  final String paymentMethod;
  final String paymentDate;
  final String notes;
  final double previouslyReceived;
  final VoidCallback? onSavePayment;
  final VoidCallback? onBack;

  const RemainingPaymentPage({
    super.key,
    this.invoiceNumber = 'INV-2026-047',
    this.clientName = 'Rahul Menon',
    this.amount = 1150.0,
    this.paymentMethod = 'Cash',
    this.paymentDate = '17 Sep 2026',
    this.notes = 'Final payment',
    this.previouslyReceived = 1000.0,
    this.onSavePayment,
    this.onBack,
  });

  @override
  State<RemainingPaymentPage> createState() => _RemainingPaymentPageState();
}

class _RemainingPaymentPageState extends State<RemainingPaymentPage> {
  late final TextEditingController _amountReceivedController;
  late final TextEditingController _paymentMethodController;
  late final TextEditingController _paymentDateController;
  late final TextEditingController _notesController;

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
    _notesController = TextEditingController(
      text: widget.notes,
    );
  }

  @override
  void dispose() {
    _amountReceivedController.dispose();
    _paymentMethodController.dispose();
    _paymentDateController.dispose();
    _notesController.dispose();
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
          hintText: 'e.g. ₹1,150.00',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 20),
        _buildFormField(
          label: 'Payment method',
          controller: _paymentMethodController,
          hintText: 'e.g. Cash, UPI, Card',
        ),
        const SizedBox(height: 20),
        _buildFormField(
          label: 'Payment date',
          controller: _paymentDateController,
          hintText: 'e.g. 17 Sep 2026',
        ),
        const SizedBox(height: 20),
        _buildFormField(
          label: 'Notes',
          controller: _notesController,
          hintText: 'e.g. Final payment',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _savePayment(),
        ),
        const SizedBox(height: 24),
        _buildBalanceRows(),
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
                'Record Payment',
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
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.avatarBg,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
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
          'Remaining invoice balance',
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

  Widget _buildBalanceRows() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Previously received',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              _formatDecimalsAmount(widget.previouslyReceived),
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Balance after payment',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 15,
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
        ),
      ],
    );
  }

  void _savePayment() {
    if (widget.onSavePayment != null) {
      widget.onSavePayment!();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => InvoicePaidPage(
            invoiceNumber: widget.invoiceNumber,
            clientName: widget.clientName,
          ),
        ),
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Payment saved successfully!'),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _savePayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'Save Payment',
              style: AppTextStyles.actionButtonText.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
