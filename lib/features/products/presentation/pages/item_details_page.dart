import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/product_item.dart';

class ItemDetailsPage extends StatefulWidget {
  final ProductItem product;
  final String? initialQuantity;

  const ItemDetailsPage({
    super.key,
    required this.product,
    this.initialQuantity,
  });

  @override
  State<ItemDetailsPage> createState() => _ItemDetailsPageState();
}

class _ItemDetailsPageState extends State<ItemDetailsPage> {
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _rateController;
  late final TextEditingController _discountController;
  late final TextEditingController _gstController;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(text: widget.initialQuantity ?? '');
    _unitController = TextEditingController(text: _titleCase(widget.product.unit));
    _rateController = TextEditingController(text: widget.product.price.toStringAsFixed(2));
    _discountController = TextEditingController();
    _gstController = TextEditingController(text: '${_number(widget.product.gstRate)}%');
    for (final controller in [_quantityController, _rateController, _discountController, _gstController]) {
      controller.addListener(_refreshTotals);
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _unitController.dispose();
    _rateController.dispose();
    _discountController.dispose();
    _gstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Item Details',
              subtitle: 'Quantity, price & taxes',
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
          Text(widget.product.name, style: AppTextStyles.cardTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Text('${widget.product.stockQuantity} packs in stock', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 24),
          _fieldLabel('Quantity'),
          _field(_quantityController, hint: 'e.g. 1'),
          _fieldLabel('Unit'),
          _field(_unitController, hint: 'e.g. Pack'),
          _fieldLabel('Rate per pack'),
          _field(_rateController, hint: 'e.g. 400.00'),
          _fieldLabel('Item discount'),
          _field(_discountController, hint: 'e.g. 0.00'),
          _fieldLabel('GST rate'),
          _field(
            _gstController,
            hint: 'e.g. 18%',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => Navigator.of(context).pop(),
          ),
          const Divider(color: AppColors.cardBorder, height: 28),
          _summaryRow('Taxable amount', _formatCurrency(_taxableAmount)),
          _summaryRow('GST', _formatCurrency(_gstAmount)),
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
              Text('Item Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Quantity, price & taxes', style: AppTextStyles.greetingSubtitle),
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
    String? hint,
    TextInputAction textInputAction = TextInputAction.next,
    void Function(String)? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 15,
            color: const Color(0xFF94A3B8),
          ),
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

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save Item', style: AppTextStyles.actionButtonText),
          ),
        ),
      ),
    );
  }

  double get _taxableAmount {
    final quantity = double.tryParse(_quantityController.text) ?? 0;
    final rate = double.tryParse(_rateController.text.replaceAll('₹', '')) ?? 0;
    final discount = double.tryParse(_discountController.text.replaceAll('₹', '')) ?? 0;
    return (quantity * rate - discount).clamp(0, double.infinity);
  }

  double get _gstAmount {
    final gst = double.tryParse(_gstController.text.replaceAll('%', '')) ?? 0;
    return _taxableAmount * gst / 100;
  }

  void _refreshTotals() => setState(() {});

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2);
    return '₹${formatted.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }

  String _titleCase(String value) => value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

  String _number(double value) => value.truncateToDouble() == value ? value.toInt().toString() : value.toString();
}
