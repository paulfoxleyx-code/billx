import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';

class BillDiscountPage extends StatefulWidget {
  final QuickBillDraft draft;

  const BillDiscountPage({
    super.key,
    required this.draft,
  });

  @override
  State<BillDiscountPage> createState() => _BillDiscountPageState();
}

class _BillDiscountPageState extends State<BillDiscountPage> {
  late final TextEditingController _typeController;
  late final TextEditingController _valueController;

  @override
  void initState() {
    super.initState();
    _typeController = TextEditingController();
    _valueController = TextEditingController();
    _valueController.addListener(_refresh);
  }

  @override
  void dispose() {
    _typeController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Bill Discount',
              subtitle: 'Apply a discount to this bill',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent({required bool isDesktop, required bool isMobile}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          Text(_formatCurrency(widget.draft.subtotal), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Subtotal before tax', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 22),
          _fieldLabel('Discount type'),
          _field(_typeController, hintText: 'Percentage (%)', readOnly: true),
          _fieldLabel('Discount value'),
          _field(
            _valueController,
            hintText: 'e.g. 10',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _applyDiscount(),
          ),
          const SizedBox(height: 2),
          _summaryRow('Discount amount', '- ${_formatCurrency(_discountAmount)}'),
          _summaryRow('Taxable subtotal', _formatCurrency(_taxableSubtotal)),
          _summaryRow('GST · ${_number(widget.draft.gstPercentage)}%', _formatCurrency(_gstAmount)),
          const Divider(color: AppColors.cardBorder, height: 28),
          Text(_formatCurrency(_revisedTotal), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Revised invoice total', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 20),
          _buildNotice(),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
    }
    return content;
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
              Text('Bill Discount', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Apply a discount to this bill', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(
    TextEditingController controller, {
    String? hintText,
    bool readOnly = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        canRequestFocus: !readOnly,
        mouseCursor: readOnly ? SystemMouseCursors.basic : null,
        textInputAction: textInputAction ?? (readOnly ? null : TextInputAction.done),
        onSubmitted: onSubmitted,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle,
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          focusedBorder: !readOnly
              ? OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                )
              : OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          disabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('The discount is applied before tax in this example.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  void _applyDiscount() {
    context.read<QuickBillBloc>().add(UpdateBillDiscountEvent(_discountAmount));
    Navigator.of(context).pop();
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _applyDiscount,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Apply Discount', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }

  double get _discountAmount {
    final value = double.tryParse(_valueController.text) ?? 0;
    return widget.draft.subtotal * value / 100;
  }

  double get _taxableSubtotal => widget.draft.subtotal - _discountAmount;
  double get _gstAmount => _taxableSubtotal * widget.draft.gstPercentage / 100;
  double get _revisedTotal => _taxableSubtotal + _gstAmount;

  void _refresh() => setState(() {});

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2);
    return '₹${formatted.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }

  String _number(double value) => value.truncateToDouble() == value ? value.toInt().toString() : value.toString();
}
