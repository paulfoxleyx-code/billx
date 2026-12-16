import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../domain/entities/product_item.dart';
import 'adjust_stock_page.dart';

/// Screen displaying Stock Updated confirmation (A4 Copier Paper · 52 packs available)
/// matching the Figma reference design with full responsive support.
class StockUpdatedPage extends StatelessWidget {
  final ProductItem? product;
  final String productName;
  final int availableStock;
  final int? availableStockMilli;
  final String stockUnit;
  final int previousStock;
  final int? previousStockMilli;
  final int stockAdded;
  final int? stockDeltaMilli;
  final String reason;
  final String date;
  final VoidCallback? onMakeAnotherAdjustment;
  final VoidCallback? onDone;
  final VoidCallback? onBack;

  const StockUpdatedPage({
    super.key,
    this.product,
    this.productName = '',
    this.availableStock = 0,
    this.availableStockMilli,
    this.stockUnit = 'units',
    this.previousStock = 0,
    this.previousStockMilli,
    this.stockAdded = 0,
    this.stockDeltaMilli,
    this.reason = '',
    this.date = '',
    this.onMakeAnotherAdjustment,
    this.onDone,
    this.onBack,
  });

  int get _effectiveAvailableMilli =>
      availableStockMilli ?? (availableStock * QuantityFormatter.scale);

  int get _effectivePreviousMilli =>
      previousStockMilli ?? (previousStock * QuantityFormatter.scale);

  int get _effectiveDeltaMilli =>
      stockDeltaMilli ?? (stockAdded * QuantityFormatter.scale);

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
        const SizedBox(height: 28),
        _buildSectionHeader(),
        const SizedBox(height: 18),
        _buildDetailsSection(),
        const SizedBox(height: 24),
        _buildActivityNotice(),
        const SizedBox(height: 20),
        _buildMakeAnotherAdjustmentButton(context),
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
            if (onBack != null) {
              onBack!();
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
                'Stock Updated',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                productName,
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
    final availableLabel =
        QuantityFormatter.formatMilli(_effectiveAvailableMilli);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          availableLabel,
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_capitalizedUnit(stockUnit)} available',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader() {
    return Text(
      'Stock updated',
      style: AppTextStyles.sectionHeaderTitle.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildDetailsSection() {
    final isRemoval = _effectiveDeltaMilli < 0;
    final changeLabel = isRemoval ? 'Stock removed' : 'Stock added';
    final changeValue =
        '${QuantityFormatter.formatMilli(_effectiveDeltaMilli.abs())} $stockUnit';
    final prevValue =
        '${QuantityFormatter.formatMilli(_effectivePreviousMilli)} $stockUnit';
    return Column(
      children: [
        _detailRow('Previous stock', prevValue),
        const SizedBox(height: 16),
        _detailRow(changeLabel, changeValue),
        const SizedBox(height: 16),
        _detailRow('Reason', reason),
        const SizedBox(height: 16),
        _detailRow('Date', date),
      ],
    );
  }

  String _capitalizedUnit(String unit) {
    final trimmed = unit.trim();
    if (trimmed.isEmpty) return 'Units';
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildActivityNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'The adjustment has been added to product activity.',
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 13.5,
          color: const Color(0xFF334155),
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildMakeAnotherAdjustmentButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: () {
          if (onMakeAnotherAdjustment != null) {
            onMakeAnotherAdjustment!();
          } else if (product != null) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => AdjustStockPage(product: product!),
              ),
            );
          } else {
            Navigator.of(context).maybePop();
          }
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF0F3E99),
          side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          'Make another adjustment',
          style: AppTextStyles.actionButtonText.copyWith(
            color: const Color(0xFF0F3E99),
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: () {
            if (onDone != null) {
              onDone!();
            } else {
              Navigator.of(context).maybePop();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
          ),
          child: Text(
            'Done',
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
