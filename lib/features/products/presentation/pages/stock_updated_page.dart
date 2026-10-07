import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/product_item.dart';
import 'adjust_stock_page.dart';

/// Screen displaying Stock Updated confirmation (A4 Copier Paper · 52 packs available)
/// matching the Figma reference design with full responsive support.
class StockUpdatedPage extends StatelessWidget {
  final ProductItem? product;
  final String productName;
  final int availableStock;
  final String stockUnit;
  final int previousStock;
  final int stockAdded;
  final String reason;
  final String date;
  final VoidCallback? onMakeAnotherAdjustment;
  final VoidCallback? onDone;
  final VoidCallback? onBack;

  const StockUpdatedPage({
    super.key,
    this.product,
    this.productName = 'A4 Copier Paper',
    this.availableStock = 52,
    this.stockUnit = 'packs',
    this.previousStock = 42,
    this.stockAdded = 10,
    this.reason = 'New stock received',
    this.date = '17 Sep 2026',
    this.onMakeAnotherAdjustment,
    this.onDone,
    this.onBack,
  });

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
          '$availableStock',
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Packs available',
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
    return Column(
      children: [
        _detailRow('Previous stock', '$previousStock $stockUnit'),
        const SizedBox(height: 16),
        _detailRow('Stock added', '$stockAdded $stockUnit'),
        const SizedBox(height: 16),
        _detailRow('Reason', reason),
        const SizedBox(height: 16),
        _detailRow('Date', date),
      ],
    );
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
            onPressed: () {
              if (onDone != null) {
                onDone!();
              } else {
                Navigator.of(context).maybePop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE2EBF8),
              foregroundColor: const Color(0xFF0F3E99),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'Done',
              style: AppTextStyles.actionButtonText.copyWith(
                color: const Color(0xFF0F3E99),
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
