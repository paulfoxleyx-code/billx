import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';
import '../../../account/presentation/pages/account_page.dart';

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
    _typeController = TextEditingController(text: 'Percentage (%)');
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false),
          tablet: (context) => _buildContent(isDesktop: false),
          desktop: (context) => _buildContent(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent({required bool isDesktop}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 28),
          Text(_formatCurrency(widget.draft.subtotal), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Subtotal before tax', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 22),
          _fieldLabel('Discount type'),
          _field(_typeController, readOnly: true),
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

    if (isDesktop) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: content));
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
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AccountPage()),
            );
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('AV', style: AppTextStyles.avatarText),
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
        textInputAction: textInputAction ?? (readOnly ? null : TextInputAction.done),
        onSubmitted: onSubmitted,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle,
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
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
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _applyDiscount,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Apply Discount', style: AppTextStyles.actionButtonText),
          ),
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
