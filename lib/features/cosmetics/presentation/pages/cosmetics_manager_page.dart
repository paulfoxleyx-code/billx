import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_event.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../../dashboard/presentation/bloc/dashboard_event.dart';
import '../../../parties/presentation/bloc/parties_bloc.dart';
import '../../../parties/presentation/bloc/parties_event.dart';
import '../../../products/domain/entities/product_batch_item.dart';
import '../../../products/domain/entities/product_item.dart';
import '../../../products/domain/entities/shrinkage_reason.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../domain/entities/cosmetics_metadata.dart';
import '../../domain/services/cosmetics_demo_seed_service.dart';

/// Executive Senior Manager Control Center strictly gated to Cosmetics stores.
/// Surfaces brand margins, category mix, batch expiry risk (30/60/90d) with
/// 1-tap clearance/write-off, reorder suppliers, counter tester spend, and
/// Beauty Advisor commissions.
class CosmeticsManagerPage extends StatefulWidget {
  const CosmeticsManagerPage({super.key});

  @override
  State<CosmeticsManagerPage> createState() => _CosmeticsManagerPageState();
}

class _CosmeticsManagerPageState extends State<CosmeticsManagerPage> {
  static const Color _accentRose = Color(0xFFBE185D);
  static const Color _accentSoftBg = Color(0xFFFDF2F8);
  static const Color _accentBorder = Color(0xFFFBCFE8);

  bool _isLoading = true;
  bool _isBusy = false;
  int _selectedExpiryWindowDays = 60;

  List<ProductItem> _products = const [];
  Map<String, CosmeticsProductMeta> _metas = const {};
  List<ProductBatchItem> _allBatches = const [];
  List<CosmeticsAdvisor> _advisors = const [];
  List<CosmeticsInvoiceTag> _invoiceTags = const [];
  List<CosmeticsTesterLog> _testerLogs = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final products = await InjectionContainer.getProductsUseCase();
      final metas =
          await InjectionContainer.cosmeticsMetadataStore.getAllProductMetas();
      final advisors =
          await InjectionContainer.cosmeticsMetadataStore.getAdvisors();
      final tags =
          await InjectionContainer.cosmeticsMetadataStore.getInvoiceTags();
      final testerLogs =
          await InjectionContainer.cosmeticsMetadataStore.getTesterLogs();

      final batches = <ProductBatchItem>[];
      for (final p in products) {
        if (p.isService) continue;
        try {
          final pBatches =
              await InjectionContainer.getProductBatchesUseCase(p.id);
          batches.addAll(pBatches.where((b) => b.quantityMilli > 0));
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _products = products;
        _metas = metas;
        _allBatches = batches;
        _advisors = advisors;
        _invoiceTags = tags;
        _testerLogs = testerLogs;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _syncBlocsAfterChange() {
    try {
      context.read<ProductsBloc>().add(const LoadProductsEvent());
    } catch (_) {}
    try {
      context.read<PartiesBloc>().add(const LoadPartiesEvent());
    } catch (_) {}
    try {
      context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
    } catch (_) {}
  }

  Future<void> _seedDemoData() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      try {
        final accState = context.read<AccountBloc>().state;
        if (accState is AccountLoadedState &&
            !accState.preferences.inventoryCapabilitiesCustomized &&
            CosmeticsFeatureGate.isActiveForPrefs(accState.preferences)) {
          final recommended = InventoryCapabilities.defaultsFor(
            businessType: BusinessType.vendor,
            category: accState.preferences.businessCategory,
          );
          context.read<AccountBloc>().add(
                SavePreferencesEvent(
                  accState.preferences.copyWith(
                    expiryAlertsEnabled: true,
                    inventoryCapabilities: recommended,
                  ),
                ),
              );
        }
      } catch (_) {}

      final result = await CosmeticsDemoSeedService.seedDemoData(
        productsRepository: InjectionContainer.productsRepository,
        partiesRepository: InjectionContainer.partiesRepository,
        metadataStore: InjectionContainer.cosmeticsMetadataStore,
        dashboardRepository: InjectionContainer.dashboardRepository,
      );

      _syncBlocsAfterChange();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Demo ready: ${result.productsAdded} SKUs, ${result.partiesAdded} CRM customers & ${result.tagsAdded} advisor bills added.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _applyClearanceDiscount(ProductItem product) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final discountedPrice =
          double.parse((product.price * 0.80).toStringAsFixed(0));
      final updated = product.copyWith(price: discountedPrice);
      await InjectionContainer.updateProductUseCase(updated);
      _syncBlocsAfterChange();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Applied 20% clearance on ${product.name} (Now ₹${discountedPrice.toInt()})',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _writeOffExpiredBatch(
    ProductItem product,
    ProductBatchItem batch,
  ) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await InjectionContainer.adjustStockUseCase(
        productId: product.id,
        delta: -QuantityFormatter.toLegacyInt(
          batch.quantityMilli,
          minimumOneIfPositive: true,
        ),
        deltaMilli: -batch.quantityMilli,
        reason: 'Expired batch write-off (${batch.batchNumber})',
        reasonCode: StockAdjustmentReasonCode.expired.code,
        batchId: batch.id,
      );
      _syncBlocsAfterChange();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Wrote off expired batch ${batch.batchNumber} for ${product.name}',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openAddAdvisorDialog() async {
    final nameCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController(text: 'Beauty Advisor');
    final commissionCtrl = TextEditingController(text: '3.5');

    final created = await showDialog<CosmeticsAdvisor>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Add Beauty Advisor',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('cosmetics_advisor_name_input'),
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Advisor Name',
                  hintText: 'e.g. Kavya Menon',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: specialtyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Counter Specialty',
                  hintText: 'e.g. Skincare, Makeup, Fragrance',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('cosmetics_advisor_commission_input'),
                controller: commissionCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Commission Rate (%)',
                  hintText: '3.5',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('cosmetics_save_advisor_btn'),
            onPressed: () {
              final cleanName = nameCtrl.text.trim();
              if (cleanName.isEmpty) return;
              final comm =
                  (double.tryParse(commissionCtrl.text.trim()) ?? 3.5)
                      .clamp(0.0, 50.0);
              Navigator.of(ctx).pop(
                CosmeticsAdvisor(
                  id: 'adv_${DateTime.now().microsecondsSinceEpoch}',
                  name: cleanName,
                  specialty: specialtyCtrl.text.trim().isEmpty
                      ? 'Beauty Advisor'
                      : specialtyCtrl.text.trim(),
                  commissionPercent: comm,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentRose,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save Advisor'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    specialtyCtrl.dispose();
    commissionCtrl.dispose();

    if (created == null || !mounted) return;
    await InjectionContainer.cosmeticsMetadataStore.saveAdvisor(created);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final isCosmetics =
        CosmeticsFeatureGate.isActiveForContext(context, listen: true);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: const CommonAppBar(
        title: 'Cosmetics Manager Hub',
        subtitle: 'Counter insights, expiry risk, testers & advisors',
        showBackButton: true,
        backgroundColor: AppColors.scaffoldBackground,
      ),
      body: SafeArea(
        child: !isCosmetics
            ? _buildNotCosmeticsNotice(context)
            : _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _accentRose),
                  )
                : RefreshIndicator(
                    color: _accentRose,
                    onRefresh: _loadData,
                    child: ResponsiveLayout(
                      mobile: (ctx) => _buildBody(ctx, maxWidth: double.infinity),
                      tablet: (ctx) => _buildBody(ctx, maxWidth: 820),
                      desktop: (ctx) => _buildBody(ctx, maxWidth: 1080),
                    ),
                  ),
      ),
    );
  }

  Widget _buildNotCosmeticsNotice(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline,
              size: 40,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Cosmetics Manager Hub is only active for Cosmetics & Beauty Store businesses.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, {required double maxWidth}) {
    final physicalProducts = _products.where((p) => !p.isService).toList();
    final productById = {for (final p in physicalProducts) p.id: p};

    double stockRetailValue = 0;
    double stockCostValue = 0;
    int marginCount = 0;
    double marginSum = 0;

    for (final p in physicalProducts) {
      final qty = p.effectiveStockQuantity;
      stockRetailValue += qty * p.price;
      if (p.costPrice != null) {
        stockCostValue += qty * p.costPrice!;
      }
      final margin = p.grossMarginPercent;
      if (margin != null) {
        marginSum += margin;
        marginCount++;
      }
    }
    final avgMargin = marginCount > 0 ? (marginSum / marginCount) : 0.0;

    final testerSpend = _testerLogs.fold<double>(
      0,
      (sum, log) => sum + log.totalCost,
    );
    final totalTesterUnits = _testerLogs.fold<int>(
      0,
      (sum, log) => sum + log.units,
    );

    // Risk batches within _selectedExpiryWindowDays (including already expired).
    final riskBatches = _allBatches.where((b) {
      if (b.expiryDate == null) return false;
      return b.isExpiredAt() ||
          b.isExpiringWithinDays(_selectedExpiryWindowDays);
    }).toList()
      ..sort((a, b) => a.expiryDate!.compareTo(b.expiryDate!));

    // Also include product-level nearestExpiryDate fallback if no batch rows exist
    final productsWithBatchIds =
        _allBatches.map((b) => b.productId).toSet();
    final expiringFallbackProducts = physicalProducts.where((p) {
      if (productsWithBatchIds.contains(p.id)) return false;
      return p.isExpiredNearestAt() ||
          p.isExpiringWithinDays(_selectedExpiryWindowDays);
    }).toList();

    double atRiskValue = 0;
    for (final b in riskBatches) {
      final p = productById[b.productId];
      if (p != null) {
        atRiskValue += b.quantity * p.price;
      }
    }
    for (final p in expiringFallbackProducts) {
      atRiskValue += p.effectiveStockQuantity * p.price;
    }

    final lowStockProducts =
        physicalProducts.where((p) => p.needsRestock).toList();

    final listContent = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: context.isMobile ? 16 : 24,
        vertical: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopDemoBanner(),
          const SizedBox(height: 16),
          _buildKpiGrid(
            retailValue: stockRetailValue,
            costValue: stockCostValue,
            avgMargin: avgMargin,
            riskCount: riskBatches.length + expiringFallbackProducts.length,
            atRiskValue: atRiskValue,
            testerSpend: testerSpend,
            testerUnits: totalTesterUnits,
          ),
          const SizedBox(height: 20),
          _buildBrandBreakdownCard(physicalProducts),
          const SizedBox(height: 16),
          _buildCategoryMixCard(physicalProducts),
          const SizedBox(height: 16),
          _buildExpiryRiskCard(
            riskBatches: riskBatches,
            fallbackProducts: expiringFallbackProducts,
            productById: productById,
          ),
          const SizedBox(height: 16),
          _buildLowStockReorderCard(lowStockProducts),
          const SizedBox(height: 16),
          _buildTestersCard(testerSpend: testerSpend),
          const SizedBox(height: 16),
          _buildAdvisorsCard(),
          const SizedBox(height: 32),
        ],
      ),
    );

    if (maxWidth == double.infinity) return listContent;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: listContent,
      ),
    );
  }

  Widget _buildTopDemoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFDF2F8), Color(0xFFFFF1F2)],
        ),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: _accentBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _accentBorder),
            ),
            child: const Icon(
              Icons.auto_awesome,
              size: 20,
              color: _accentRose,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Presentation Demo Control',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Populate 8 cosmetics SKUs, expiring batches, testers & beauty advisor sales.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            key: const ValueKey('cosmetics_manager_seed_btn'),
            onPressed: _isBusy ? null : _seedDemoData,
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentRose,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Load Demo Data',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid({
    required double retailValue,
    required double costValue,
    required double avgMargin,
    required int riskCount,
    required double atRiskValue,
    required double testerSpend,
    required int testerUnits,
  }) {
    final cards = [
      _KpiTileData(
        title: 'Retail Stock Value',
        value: '₹${_fmt(retailValue)}',
        subtitle: costValue > 0
            ? 'Cost ₹${_fmt(costValue)} (${_products.where((p) => !p.isService).length} SKUs)'
            : '${_products.where((p) => !p.isService).length} active SKUs',
        color: AppColors.primaryBlue,
        icon: Icons.inventory_2_outlined,
      ),
      _KpiTileData(
        title: 'Blended Gross Margin',
        value: '${avgMargin.toStringAsFixed(1)}%',
        subtitle: 'Across SKUs with cost price',
        color: const Color(0xFF047857),
        icon: Icons.trending_up_outlined,
      ),
      _KpiTileData(
        title: 'Expiry Risk (${_selectedExpiryWindowDays}d)',
        value: '$riskCount lot${riskCount == 1 ? '' : 's'}',
        subtitle: 'At risk ₹${_fmt(atRiskValue)}',
        color: riskCount > 0 ? AppColors.statusOverdueText : const Color(0xFF047857),
        icon: Icons.event_busy_outlined,
      ),
      _KpiTileData(
        title: 'Counter Tester Cost',
        value: '₹${_fmt(testerSpend)}',
        subtitle: '$testerUnits tester unit${testerUnits == 1 ? '' : 's'} issued',
        color: _accentRose,
        icon: Icons.science_outlined,
      ),
    ];

    return LayoutBuilder(
      key: const ValueKey('cosmetics_manager_kpi_grid'),
      builder: (context, constraints) {
        final crossCount = constraints.maxWidth >= 720 ? 4 : 2;
        final width = (constraints.maxWidth - (10 * (crossCount - 1))) / crossCount;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: cards.map((card) {
            return SizedBox(
              width: width,
              child: Container(
                padding: const EdgeInsets.all(14),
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
                        Icon(card.icon, size: 17, color: card.color),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            card.title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      card.value,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: card.color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      card.subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildBrandBreakdownCard(List<ProductItem> products) {
    final brandStats = <String, _BrandStat>{};
    for (final p in products) {
      final brand = _metas[p.id]?.brand.trim();
      final key = (brand == null || brand.isEmpty) ? 'House / Unbranded' : brand;
      final existing = brandStats[key] ?? _BrandStat(brand: key);
      existing.skuCount++;
      existing.stockValue += p.effectiveStockQuantity * p.price;
      if (p.grossMarginPercent != null) {
        existing.marginSum += p.grossMarginPercent!;
        existing.marginCount++;
      }
      brandStats[key] = existing;
    }

    for (final tag in _invoiceTags) {
      for (final brand in tag.itemBrands.toSet()) {
        final key = brand.trim().isEmpty ? 'House / Unbranded' : brand.trim();
        final existing = brandStats[key] ?? _BrandStat(brand: key);
        existing.trackedSales +=
            tag.itemBrands.isEmpty ? tag.totalAmount : (tag.totalAmount / tag.itemBrands.toSet().length);
        brandStats[key] = existing;
      }
    }

    final sorted = brandStats.values.toList()
      ..sort((a, b) => (b.stockValue + b.trackedSales).compareTo(a.stockValue + a.trackedSales));

    return _sectionCard(
      key: const ValueKey('cosmetics_manager_brand_section'),
      icon: Icons.store_mall_directory_outlined,
      title: 'Brand Performance & Margin',
      subtitle: 'Stock valuation, gross margin % & counter sales by brand',
      child: sorted.isEmpty
          ? _emptySectionHint('No cosmetics SKUs yet. Load Demo Data or add products with Brand metadata.')
          : Column(
              children: sorted.map((b) {
                final avgM = b.marginCount > 0
                    ? '${(b.marginSum / b.marginCount).toStringAsFixed(0)}% margin'
                    : 'No cost';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.brand,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${b.skuCount} SKU${b.skuCount == 1 ? '' : 's'} · $avgM',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Stock ₹${_fmt(b.stockValue)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (b.trackedSales > 0)
                            Text(
                              'Sales ₹${_fmt(b.trackedSales)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _accentRose,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildCategoryMixCard(List<ProductItem> products) {
    final mix = <String, double>{};
    double total = 0;
    for (final p in products) {
      final label = (p.subCategory?.trim().isNotEmpty ?? false)
          ? p.subCategory!.trim()
          : p.category;
      final value = p.effectiveStockQuantity * p.price;
      mix[label] = (mix[label] ?? 0) + value;
      total += value;
    }
    final entries = mix.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _sectionCard(
      icon: Icons.pie_chart_outline,
      title: 'Cosmetics Category Mix',
      subtitle: 'Retail inventory distribution across Skincare, Makeup, Hair & Fragrance',
      child: entries.isEmpty
          ? _emptySectionHint('Add items to view category stock mix.')
          : Column(
              children: entries.map((e) {
                final pct = total > 0 ? (e.value / total) : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.key,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '₹${_fmt(e.value)} (${(pct * 100).toStringAsFixed(0)}%)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: pct.clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: const Color(0xFFF1F5F9),
                          valueColor: const AlwaysStoppedAnimation<Color>(_accentRose),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildExpiryRiskCard({
    required List<ProductBatchItem> riskBatches,
    required List<ProductItem> fallbackProducts,
    required Map<String, ProductItem> productById,
  }) {
    return _sectionCard(
      key: const ValueKey('cosmetics_manager_expiry_section'),
      icon: Icons.event_busy_outlined,
      title: 'Near-Expiry & Clearance Control',
      subtitle: 'Mark down aging stock by 20% or write off expired lots immediately',
      trailing: Wrap(
        spacing: 6,
        children: [30, 60, 90].map((days) {
          final selected = _selectedExpiryWindowDays == days;
          return ChoiceChip(
            label: Text('${days}d', style: const TextStyle(fontSize: 11.5)),
            selected: selected,
            selectedColor: _accentRose.withValues(alpha: 0.14),
            visualDensity: VisualDensity.compact,
            onSelected: (_) => setState(() => _selectedExpiryWindowDays = days),
          );
        }).toList(),
      ),
      child: riskBatches.isEmpty && fallbackProducts.isEmpty
          ? _emptySectionHint(
              'No batches expired or expiring within $_selectedExpiryWindowDays days.',
            )
          : Column(
              children: [
                ...riskBatches.map((batch) {
                  final product = productById[batch.productId];
                  if (product == null) return const SizedBox.shrink();
                  final isExpired = batch.isExpiredAt();
                  final daysLeft = batch.daysUntilExpiry() ?? 0;
                  final dateText = batch.expiryDate != null
                      ? DateFormat('d MMM yyyy').format(batch.expiryDate!)
                      : '';
                  return _expiryRow(
                    key: ValueKey('expiry_batch_row_${batch.id}'),
                    title: product.name,
                    detail:
                        'Batch ${batch.batchNumber} · ${batch.formattedQuantity} units · ₹${product.price.toInt()} · '
                        '${isExpired ? 'Expired ($dateText)' : 'Expires in ${daysLeft}d ($dateText)'}',
                    isExpired: isExpired,
                    actionButton: isExpired
                        ? OutlinedButton(
                            key: ValueKey('cosmetics_writeoff_btn_${batch.id}'),
                            onPressed: _isBusy
                                ? null
                                : () => _writeOffExpiredBatch(product, batch),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.statusOverdueText,
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                            ),
                            child: const Text('Write off Expired'),
                          )
                        : OutlinedButton(
                            key: ValueKey('cosmetics_clearance_btn_${product.id}'),
                            onPressed: _isBusy
                                ? null
                                : () => _applyClearanceDiscount(product),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _accentRose,
                              side: const BorderSide(color: _accentBorder),
                            ),
                            child: const Text('20% Clearance'),
                          ),
                  );
                }),
                ...fallbackProducts.map((product) {
                  final isExpired = product.isExpiredNearestAt();
                  return _expiryRow(
                    title: product.name,
                    detail:
                        '${product.formattedStockQuantity} units · ₹${product.price.toInt()} · '
                        '${isExpired ? 'Expired' : 'Expiring soon'}',
                    isExpired: isExpired,
                    actionButton: OutlinedButton(
                      onPressed: _isBusy || isExpired
                          ? null
                          : () => _applyClearanceDiscount(product),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accentRose,
                        side: const BorderSide(color: _accentBorder),
                      ),
                      child: const Text('20% Clearance'),
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Widget _expiryRow({
    Key? key,
    required String title,
    required String detail,
    required bool isExpired,
    required Widget actionButton,
  }) {
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isExpired ? AppColors.statusOverdueBg : AppColors.statusPendingBg,
        borderRadius: AppDimensions.borderRadiusMedium,
        border: Border.all(
          color: isExpired ? const Color(0xFFFECACA) : const Color(0xFFFDE68A),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          actionButton,
        ],
      ),
    );
  }

  Widget _buildLowStockReorderCard(List<ProductItem> lowStockProducts) {
    return _sectionCard(
      icon: Icons.local_shipping_outlined,
      title: 'Low-Stock Reorder Queue (${lowStockProducts.length})',
      subtitle: 'Fast-moving cosmetics below threshold with supplier lookup',
      child: lowStockProducts.isEmpty
          ? _emptySectionHint('All cosmetics SKUs are healthy above par alert thresholds.')
          : Column(
              children: lowStockProducts.map((p) {
                final meta = _metas[p.id];
                final supplier = (meta?.supplierName.trim().isNotEmpty ?? false)
                    ? meta!.supplierName.trim()
                    : 'No supplier set';
                final reorder = p.suggestedReorderQuantity > 0
                    ? 'Order ${QuantityFormatter.formatDouble(p.suggestedReorderQuantity)} ${p.unit}s'
                    : 'Below threshold (${QuantityFormatter.formatMilli(p.effectiveLowStockThresholdMilli)})';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Stock: ${p.formattedStockQuantity} · Supplier: $supplier',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusPendingBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          reorder,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.statusPendingText,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildTestersCard({required double testerSpend}) {
    final activeTesterProducts =
        _metas.values.where((m) => m.testerUnits > 0).toList();
    return _sectionCard(
      key: const ValueKey('cosmetics_manager_testers_section'),
      icon: Icons.science_outlined,
      title: 'Counter Testers & Sample Spend',
      subtitle: 'Tracks demo/tester stock removed from sellable inventory',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: _accentSoftBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _accentBorder),
        ),
        child: Text(
          '₹${_fmt(testerSpend)} total',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _accentRose,
          ),
        ),
      ),
      child: _testerLogs.isEmpty && activeTesterProducts.isEmpty
          ? _emptySectionHint(
              'No counter testers issued yet. Open any product details page to issue 1 unit as Counter Tester.',
            )
          : Column(
              children: _testerLogs.take(8).map((log) {
                final dateStr = DateFormat('d MMM').format(log.issuedAt);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              log.productName,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${log.brand.isNotEmpty ? '${log.brand} · ' : ''}${log.shadeName.isNotEmpty ? '${log.shadeName} · ' : ''}$dateStr · By ${log.issuedBy}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${log.units} unit · ₹${_fmt(log.totalCost)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _accentRose,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildAdvisorsCard() {
    final salesByAdvisor = <String, ({int bills, double sales, double commission})>{};
    for (final tag in _invoiceTags) {
      final name = tag.advisorName.trim();
      if (name.isEmpty) continue;
      final prev = salesByAdvisor[name] ?? (bills: 0, sales: 0.0, commission: 0.0);
      salesByAdvisor[name] = (
        bills: prev.bills + 1,
        sales: prev.sales + tag.totalAmount,
        commission: prev.commission + tag.commissionAmount,
      );
    }

    return _sectionCard(
      key: const ValueKey('cosmetics_manager_advisors_section'),
      icon: Icons.badge_outlined,
      title: 'Beauty Advisors & Commissions',
      subtitle: 'Track counter staff sales & commission payouts per advisor',
      trailing: TextButton.icon(
        key: const ValueKey('cosmetics_add_advisor_btn'),
        onPressed: _openAddAdvisorDialog,
        icon: const Icon(Icons.person_add_alt_1_outlined, size: 17),
        label: const Text('Add Advisor'),
        style: TextButton.styleFrom(foregroundColor: _accentRose),
      ),
      child: Column(
        children: _advisors.map((advisor) {
          final perf = salesByAdvisor[advisor.name] ??
              (bills: 0, sales: 0.0, commission: 0.0);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _accentSoftBg,
                  child: Text(
                    advisor.name.isNotEmpty
                        ? advisor.name[0].toUpperCase()
                        : 'B',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _accentRose,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        advisor.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${advisor.specialty} · ${advisor.commissionPercent.toStringAsFixed(1)}% comm · ${perf.bills} bill${perf.bills == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${_fmt(perf.sales)}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Comm ₹${_fmt(perf.commission)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionCard({
    Key? key,
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: _accentRose),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.sectionHeaderTitle.copyWith(
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing,
              ],
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _emptySectionHint(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 12.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  String _fmt(double amount) {
    if (amount >= 100000) {
      return NumberFormat('#,##,##0', 'en_IN').format(amount.round());
    }
    if (amount.truncateToDouble() == amount) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(0);
  }
}

class _KpiTileData {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _KpiTileData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
}

class _BrandStat {
  final String brand;
  int skuCount = 0;
  double stockValue = 0;
  double marginSum = 0;
  int marginCount = 0;
  double trackedSales = 0;

  _BrandStat({required this.brand});
}
