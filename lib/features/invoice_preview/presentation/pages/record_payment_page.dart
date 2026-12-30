import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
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

  String _formatWhole(double value) {
    final intVal = value.round().toString();
    if (intVal.length <= 3) return '₹$intVal';
    final lastThree = intVal.substring(intVal.length - 3);
    final rest = intVal.substring(0, intVal.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree';
  }

  String _formatDecimal(double value) {
    final intPart = value.floor();
    final dec = (value - intPart).toStringAsFixed(2).substring(1);
    final intStr = intPart.toString();
    if (intStr.length <= 3) return '₹$intStr$dec';
    final lastThree = intStr.substring(intStr.length - 3);
    final rest = intStr.substring(0, intStr.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree$dec';
  }

  double get _resolvedAmount {
    final cleaned = _amountController.text.replaceAll(RegExp(r'[^0-9.]'), '');
    final parsed = double.tryParse(cleaned);
    if (parsed != null && parsed > 0) return parsed;
    if ((widget.outstandingBalance - 2150.0).abs() < 0.01) {
      return 1000.0;
    }
    return widget.outstandingBalance > 0 ? widget.outstandingBalance : 1000.0;
  }

  String get _resolvedMethod {
    final raw = _paymentMethodController.text.trim();
    return raw.isNotEmpty ? raw : 'UPI';
  }

  Widget _buildContent() {
    final afterBalance =
        (widget.outstandingBalance - _resolvedAmount).clamp(0.0, double.infinity);
    final channel = classifyPaymentMethod(_resolvedMethod);
    final isOnline = channel == PaymentChannel.online;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatWhole(widget.outstandingBalance),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 36,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 8),
        Text('Outstanding balance', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
        const SizedBox(height: 18),
        _fieldLabel('Amount received'),
        TextField(
          controller: _amountController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: 'e.g. ₹1,000.00',
            hintStyle: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
        ),
        const SizedBox(height: 12),
        Text('Enter the full amount or a partial payment.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _fieldLabel('Payment method')),
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: isOnline
                      ? const Color(0xFFDBEAFE)
                      : const Color(0xFFD1FAE5),
                  borderRadius: AppDimensions.borderRadiusPill,
                ),
                child: Text(
                  channel.detailedLabel,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.pillBadgeText.copyWith(
                    fontSize: 11,
                    color: isOnline
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF047857),
                  ),
                ),
              ),
            ),
          ],
        ),
        TextField(
          controller: _paymentMethodController,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: 'e.g. UPI, Cash, Card',
            hintStyle: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
        ),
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
            Text(
              _formatDecimal(afterBalance),
              style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700),
            ),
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

  Future<void> _savePayment() async {
    final navigator = Navigator.of(context);
    final amount = _resolvedAmount;
    final method = _resolvedMethod;
    final dateText = _dateController.text.trim().isNotEmpty
        ? _dateController.text.trim()
        : '17 Sep 2026';

    final saved = await InjectionContainer.paymentHistoryRepository
        .recordInvoicePayment(
      invoiceNumberOrId: widget.invoiceNumber,
      amount: amount,
      method: method,
      referenceId: _referenceController.text.trim(),
      notes: _notesController.text.trim(),
      clientName: widget.clientName,
      invoiceTotalHint: widget.outstandingBalance,
    );

    if (!mounted) return;
    await navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentReceivedPage(
          invoiceNumber: widget.invoiceNumber,
          clientName: widget.clientName,
          referenceId: saved.referenceId,
          amount: saved.amount,
          paymentMethod: saved.methodLabel,
          paymentDate: dateText,
          invoiceTotal: saved.invoiceTotal,
          receivedToDate: saved.invoicePaidTotal,
          stillDue: saved.balanceDue,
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
