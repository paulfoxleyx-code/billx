import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import 'payment_received_page.dart';

class RecordPaymentPage extends StatefulWidget {
  final String invoiceNumber;
  final String clientName;
  final double outstandingBalance;

  const RecordPaymentPage({
    super.key,
    required this.invoiceNumber,
    this.clientName = '',
    this.outstandingBalance = 2150.0,
  });

  @override
  State<RecordPaymentPage> createState() => _RecordPaymentPageState();
}

class _RecordPaymentPageState extends State<RecordPaymentPage> {
  late final TextEditingController _amountController;
  late final TextEditingController _paymentMethodController;
  late final TextEditingController _referenceController;
  late final TextEditingController _notesController;
  late final TextEditingController _dateController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _paymentMethodController = TextEditingController();
    _referenceController = TextEditingController();
    _notesController = TextEditingController();
    _dateController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _paymentMethodController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Record Payment',
              subtitle: widget.clientName.isNotEmpty
                  ? '${widget.invoiceNumber} · ${widget.clientName}'
                  : widget.invoiceNumber,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(), const SizedBox(height: 18), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_buildContent()],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
              Text('Record Payment', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(
                widget.clientName.isNotEmpty
                    ? '${widget.invoiceNumber} · ${widget.clientName}'
                    : widget.invoiceNumber,
                style: AppTextStyles.greetingSubtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('₹2,150', style: AppTextStyles.salesHeroAmount.copyWith(color: AppColors.textPrimary, fontSize: 36, letterSpacing: -1.0)),
        const SizedBox(height: 8),
        Text('Outstanding balance', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
        const SizedBox(height: 18),
        _fieldLabel('Amount received'),
        _textField(_amountController, 'e.g. ₹1,000.00', keyboardType: TextInputType.number),
        const SizedBox(height: 12),
        Text('Enter the full amount or a partial payment.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
        const SizedBox(height: 18),
        _fieldLabel('Payment method'),
        _textField(_paymentMethodController, 'e.g. UPI, Cash, Card', hasBackground: true),
        const SizedBox(height: 18),
        _fieldLabel('Payment date'),
        _textField(_dateController, 'e.g. 17 Sep 2026', hasBackground: true),
        const SizedBox(height: 18),
        _fieldLabel('Reference number'),
        _textField(_referenceController, 'e.g. UPI-170926-1047 (optional)', hasBackground: true),
        const SizedBox(height: 18),
        _fieldLabel('Notes'),
        _textField(
          _notesController,
          'e.g. First instalment',
          hasBackground: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _savePayment(),
        ),
        const SizedBox(height: 18),
        const Divider(color: AppColors.cardBorder),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Balance after payment',
                style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 10),
            Text('₹1,150.00', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String hintText, {
    TextInputType? keyboardType,
    bool isReadOnly = false,
    bool hasBackground = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      readOnly: isReadOnly,
      canRequestFocus: !isReadOnly,
      mouseCursor: isReadOnly ? SystemMouseCursors.basic : null,
      keyboardType: keyboardType,
      textInputAction: textInputAction ?? (isReadOnly ? null : TextInputAction.next),
      onSubmitted: onSubmitted ?? (isReadOnly ? null : (_) => FocusScope.of(context).nextFocus()),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
        filled: true,
        fillColor: hasBackground ? AppColors.searchBarBg : AppColors.background,
        border: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
          borderSide: BorderSide.none,
        ),
        focusedBorder: !isReadOnly
            ? OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
                borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
              )
            : OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
                borderSide: BorderSide.none,
              ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      ),
    );
  }

  void _savePayment() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentReceivedPage(
          invoiceNumber: widget.invoiceNumber,
          clientName: widget.clientName,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _savePayment,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Save Payment', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16, color: Colors.white)),
        ),
      ),
    );
  }
}
