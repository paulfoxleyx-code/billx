import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/entities/product_item.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../../../ai_assistant/presentation/pages/ai_vision_prompt_page.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _categoryController;
  String _selectedUnit = 'Piece';
  String? _errorMessage;

  static const _units = ['Piece', 'Packet', 'Box', 'Dozen', 'kg', 'Litre'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _unitController = TextEditingController(text: _selectedUnit);
    _priceController = TextEditingController();
    _stockController = TextEditingController();
    _categoryController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _selectUnit(String unit) {
    setState(() {
      _selectedUnit = unit;
      _unitController.text = unit;
    });
  }

  void _showComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Barcode scanning coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _save({required bool addAnother}) {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final stockText = _stockController.text.trim();
    final stock = stockText.isEmpty ? 0 : int.tryParse(stockText);

    if (name.isEmpty ||
        price == null ||
        price < 0 ||
        stock == null ||
        stock < 0) {
      setState(
        () => _errorMessage = 'Enter a product name, price, and valid stock',
      );
      return;
    }

    final product = ProductItem(
      id: 'prod_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      price: price,
      unit: _selectedUnit.toLowerCase(),
      stockQuantity: stock,
      category: _categoryController.text.trim().isEmpty
          ? 'Other'
          : _categoryController.text.trim(),
    );
    context.read<ProductsBloc>().add(AddProductEvent(product));

    InjectionContainer.notificationManager.notifyProductAdded(
      productName: name,
      price: price,
    );
    if (stock <= 5) {
      InjectionContainer.notificationManager.notifyLowStock(
        productName: name,
        remainingStock: stock,
      );
    }

    if (addAnother) {
      _nameController.clear();
      _priceController.clear();
      _stockController.clear();
      _categoryController.clear();
      setState(() => _errorMessage = null);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(context),
          tablet: (context) => _buildTabletDesktop(context, isDesktop: false),
          desktop: (context) => _buildTabletDesktop(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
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
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Product',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(
                'Quick catalogue setup for Kerala vendors',
                style: AppTextStyles.greetingSubtitle,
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

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 20),
          _buildForm(),
        ],
      ),
    );
  }

  Widget _buildTabletDesktop(BuildContext context, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section(
          title: 'Required details',
          subtitle: 'Fast setup for Kerala local vendors',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _aiVisionButton(),
              _barcodeButton(),
              const SizedBox(height: 16),
              _field('Product name', 'Enter product name', _nameController),
              const SizedBox(height: 16),
              _field('Unit', 'Piece', _unitController),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _units.map((unit) => _unitChip(unit)).toList(),
              ),
              const SizedBox(height: 16),
              _field(
                'Final selling price',
                '₹0.00',
                _priceController,
                numeric: true,
                prefix: '₹',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _section(
          title: 'Advanced details',
          optional: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field('Opening stock', '0', _stockController, numeric: true),
              const SizedBox(height: 16),
              _field(
                'Category',
                'e.g. Stationery',
                _categoryController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(addAnother: false),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppColors.statusOverdueText),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _section({
    required String title,
    String? subtitle,
    bool optional = false,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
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
              Expanded(child: Text(title, style: AppTextStyles.cardTitle)),
              if (optional) Text('Optional', style: AppTextStyles.cardSubtitle),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: AppTextStyles.cardSubtitle),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _aiVisionButton() {
    return Container(
      width: double.infinity,
      height: 52,
      margin: const EdgeInsets.only(bottom: 12),
      child: TextButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const AiVisionPromptPage())),
        icon: const Icon(Icons.auto_awesome, color: Color(0xFFD97706)),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Auto-fill with AI Vision (Photo / Prompt)',
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFFFFDF5),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusLarge,
            side: const BorderSide(color: Color(0xFFFCD34D), width: 1.2),
          ),
        ),
      ),
    );
  }

  Widget _barcodeButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: TextButton.icon(
        onPressed: _showComingSoon,
        icon: const Icon(Icons.crop_free, color: AppColors.primaryBlue),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Scan barcode to fill name and unit',
            style: AppTextStyles.cardTitle,
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: AppColors.searchBarBg,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    bool numeric = false,
    String? prefix,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle,
            prefixText: prefix,
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
          ),
        ),
      ],
    );
  }

  Widget _unitChip(String unit) {
    final selected = unit == _selectedUnit;
    return ChoiceChip(
      label: Text(unit),
      selected: selected,
      onSelected: (_) => _selectUnit(unit),
      selectedColor: AppColors.primaryBlueLight,
      backgroundColor: AppColors.searchBarBg,
      labelStyle: AppTextStyles.cardTitle.copyWith(
        color: selected ? AppColors.primaryBlue : AppColors.textSecondary,
      ),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => _save(addAnother: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                  child: Text(
                    'Save & Add Another',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _save(addAnother: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                  child: Text(
                    'Save & Start Sale',
                    style: AppTextStyles.actionButtonText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
