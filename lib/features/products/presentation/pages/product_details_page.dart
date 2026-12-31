import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/services/thermal_printer_service.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../business_operations/domain/entities/business_domain_models.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../data/datasources/catalog_json_loader.dart';
import '../../data/services/barcode_label_pdf_service.dart';
import '../../domain/entities/barcode_label_item.dart';
import '../../domain/entities/product_batch_item.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/shrinkage_reason.dart';
import '../../domain/entities/stock_movement_item.dart';
import '../../domain/services/barcode_validator.dart';
import '../bloc/barcode_labels_bloc.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../widgets/product_barcode_field_section.dart';
import 'adjust_stock_page.dart';
import 'barcode_labels_page.dart';
import 'edit_product_page.dart';

class ProductDetailsPage extends StatefulWidget {
  final ProductItem product;
  final Future<bool> Function(BarcodeLabelItem item, BarcodeSettings settings)?
      onPrintLabelOverride;
  final Future<void> Function(BarcodeLabelItem item, BarcodeSettings settings)?
      onSharePdfOverride;

  const ProductDetailsPage({
    super.key,
    required this.product,
    this.onPrintLabelOverride,
    this.onSharePdfOverride,
  });

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  List<StockMovementItem> _movements = const [];
  List<ProductBatchItem> _batches = const [];
  CosmeticsProductMeta? _cosmeticsMeta;
  VerticalProductSpecs? _verticalSpecs;
  bool _isLoadingMovements = true;
  bool _isIssuingTester = false;
  int _lastStockMilli = -1;
  int _lastAdjustmentNonce = -1;

  @override
  void initState() {
    super.initState();
    _lastStockMilli = widget.product.effectiveStockMilli;
    _loadStockMovements();
  }

  Future<void> _loadStockMovements() async {
    try {
      final items = await InjectionContainer.getStockMovementsUseCase(
        widget.product.id,
      );
      List<ProductBatchItem> batches = const [];
      try {
        batches = await InjectionContainer.getProductBatchesUseCase(
          widget.product.id,
        );
      } catch (_) {}
      CosmeticsProductMeta? cosmeticsMeta;
      try {
        cosmeticsMeta = await InjectionContainer.cosmeticsMetadataStore
            .getProductMeta(widget.product.id);
      } catch (_) {}
      VerticalProductSpecs? verticalSpecs;
      try {
        verticalSpecs = await InjectionContainer.businessOperationsStore
            .getProductSpecs(widget.product.id);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _movements = items;
        _batches = batches;
        _cosmeticsMeta = cosmeticsMeta;
        _verticalSpecs = verticalSpecs;
        _isLoadingMovements = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _movements = const [];
        _batches = const [];
        _isLoadingMovements = false;
      });
    }
  }

  ProductItem _resolveLiveProduct(BuildContext context) {
    try {
      final prodState = context.watch<ProductsBloc>().state;
      if (prodState is ProductsLoadedState) {
        for (final p in prodState.allProducts) {
          if (p.id == widget.product.id) {
            if (p.effectiveStockMilli != _lastStockMilli ||
                prodState.stockAdjustmentNonce != _lastAdjustmentNonce) {
              _lastStockMilli = p.effectiveStockMilli;
              _lastAdjustmentNonce = prodState.stockAdjustmentNonce;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _loadStockMovements();
              });
            }
            return p;
          }
        }
      }
    } catch (_) {}
    return widget.product;
  }

  String _pluralUnit(String unit) {
    final u = unit.trim();
    if (u.isEmpty) return 'units';
    final lower = u.toLowerCase();
    if (lower.endsWith('s')) return lower;
    if (lower == 'box') return 'boxes';
    return '${lower}s';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;
    tryReadOnboardingPreferences(context, listen: true);
    final liveProduct = _resolveLiveProduct(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Product Details',
              subtitle: liveProduct.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, liveProduct, isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(context, liveProduct, isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(context, liveProduct, isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context, liveProduct),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProductItem liveProduct, {
    required bool isDesktop,
    required bool isMobile,
  }) {
    final caps = resolveInventoryCapabilities(
      context,
      isServiceItem: liveProduct.isService,
      listen: true,
    );
    final showBatches = !liveProduct.isService &&
        caps.trackInventory &&
        caps.trackExpiryAndBatches;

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
            _buildHeader(context, liveProduct),
            const SizedBox(height: 28),
          ],
          Text(
            '₹${liveProduct.price.toInt()}',
            style: AppTextStyles.salesHeroAmount.copyWith(
              color: Colors.black,
              fontSize: 38,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Selling price / ${_unitLabel(liveProduct.unit)} · Before GST',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  liveProduct.name,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (liveProduct.isOutOfStock)
                _statusPill(
                  'Out of stock',
                  AppColors.statusOverdueBg,
                  AppColors.statusOverdueText,
                )
              else if (liveProduct.isLowStockWarning)
                _statusPill(
                  'Low stock',
                  AppColors.statusPendingBg,
                  AppColors.statusPendingText,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _detailRow('Category', liveProduct.category),
          _detailRow(
            'Available stock',
            '${liveProduct.formattedStockQuantity} ${_pluralUnit(liveProduct.unit)}',
          ),
          if (!liveProduct.isService)
            _detailRow(
              'Low-stock threshold',
              '${QuantityFormatter.formatMilli(liveProduct.effectiveLowStockThresholdMilli)} ${_pluralUnit(liveProduct.unit)}',
            ),
          if (caps.trackCostAndMargin && liveProduct.costPrice != null) ...[
            _detailRow(
              'Purchase / cost price',
              '₹${_number(liveProduct.costPrice!)}',
            ),
            if (liveProduct.grossMarginAmount != null &&
                liveProduct.grossMarginPercent != null)
              _detailRow(
                'Gross profit & margin',
                '₹${_number(liveProduct.grossMarginAmount!)} (${liveProduct.grossMarginPercent!.toStringAsFixed(1)}%)',
              ),
          ],
          if (!liveProduct.isService &&
              caps.trackInventory &&
              caps.enableCycleCountAndShelfLocation) ...[
            if (liveProduct.shelfLocation != null &&
                liveProduct.shelfLocation!.trim().isNotEmpty)
              _detailRow('Shelf / Aisle location', liveProduct.shelfLocation!.trim()),
            if (liveProduct.maxStockLevel != null)
              _detailRow(
                'Max / Par stock',
                '${liveProduct.maxStockLevel} ${_pluralUnit(liveProduct.unit)}',
              ),
            if (liveProduct.suggestedReorderQuantity > 0)
              _detailRow(
                'Suggested reorder qty',
                '${QuantityFormatter.formatDouble(liveProduct.suggestedReorderQuantity)} ${_pluralUnit(liveProduct.unit)}',
              ),
          ],
          _detailRow('GST rate', '${_number(liveProduct.gstRate)}%'),
          _detailRow(
            'SKU',
            (liveProduct.itemCode != null && liveProduct.itemCode!.isNotEmpty)
                ? liveProduct.itemCode!
                : '—',
          ),
          _buildCosmeticsSection(context, liveProduct),
          _buildVerticalSpecsSection(context, liveProduct),
          if (showBatches) ...[
            const SizedBox(height: 16),
            _buildBatchesSection(context, liveProduct, caps),
          ],
          _ProductBarcodeCard(
            product: liveProduct,
            onPrintLabelOverride: widget.onPrintLabelOverride,
            onSharePdfOverride: widget.onSharePdfOverride,
          ),
          const SizedBox(height: 8),
          Text(
            'Stock activity',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 16),
          _buildStockActivitySection(),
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

  Future<void> _issueCounterTester(
    BuildContext context,
    ProductItem liveProduct,
  ) async {
    if (_isIssuingTester ||
        liveProduct.effectiveStockMilli < QuantityFormatter.scale) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    ProductsBloc? productsBloc;
    try {
      productsBloc = context.read<ProductsBloc>();
    } catch (_) {}
    setState(() => _isIssuingTester = true);
    try {

      const reasonText = 'Counter tester issued';
      if (productsBloc != null) {
        productsBloc.add(
          AdjustStockEvent(
            productId: liveProduct.id,
            delta: -1,
            deltaMilli: -QuantityFormatter.scale,
            reason: reasonText,
            reasonCode: StockAdjustmentReasonCode.internalUse.code,
          ),
        );
      } else {
        await InjectionContainer.adjustStockUseCase(
          productId: liveProduct.id,
          delta: -1,
          deltaMilli: -QuantityFormatter.scale,
          reason: reasonText,
          reasonCode: StockAdjustmentReasonCode.internalUse.code,
        );
      }

      final existing = _cosmeticsMeta ??
          await InjectionContainer.cosmeticsMetadataStore
              .getProductMeta(liveProduct.id) ??
          CosmeticsProductMeta(productId: liveProduct.id);
      final updatedMeta = existing.copyWith(
        testerUnits: existing.testerUnits + 1,
      );
      await InjectionContainer.cosmeticsMetadataStore
          .saveProductMeta(updatedMeta);

      final unitCost = liveProduct.costPrice ?? (liveProduct.price * 0.65);
      await InjectionContainer.cosmeticsMetadataStore.addTesterLog(
        CosmeticsTesterLog(
          id: 'tester_${DateTime.now().microsecondsSinceEpoch}',
          productId: liveProduct.id,
          productName: liveProduct.name,
          brand: updatedMeta.brand,
          shadeName: updatedMeta.shadeName,
          units: 1,
          unitCost: unitCost,
          issuedAt: DateTime.now(),
        ),
      );

      if (!mounted) return;
      setState(() => _cosmeticsMeta = updatedMeta);
      await _loadStockMovements();
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Issued 1 unit of ${liveProduct.name} as Counter Tester (${updatedMeta.testerUnits} active)',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isIssuingTester = false);
      }
    }
  }

  Widget _buildCosmeticsSection(
    BuildContext context,
    ProductItem liveProduct,
  ) {
    final isCosmetics =
        CosmeticsFeatureGate.isActiveForContext(context, listen: true) &&
            !liveProduct.isService;
    if (!isCosmetics) return const SizedBox.shrink();

    final meta = _cosmeticsMeta;
    final swatchColor = meta?.parsedShadeColor;
    final testerCount = meta?.testerUnits ?? 0;
    final canIssueTester =
        !_isIssuingTester && liveProduct.effectiveStockMilli >= QuantityFormatter.scale;

    return Container(
      key: const ValueKey('product_cosmetics_meta_card'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF2F8),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: const Color(0xFFFBCFE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.face_retouching_natural_outlined,
                size: 18,
                color: Color(0xFFBE185D),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Cosmetics Counter Profile',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (testerCount > 0)
                _statusPill(
                  '$testerCount tester${testerCount == 1 ? '' : 's'} active',
                  Colors.white,
                  const Color(0xFF9D174D),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (meta == null || !meta.hasAnyAttribute)
            Text(
              'Tap Edit Product to add Brand, Shade swatch, Pack size, PAO & Supplier.',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12.5),
            )
          else ...[
            if (meta.hasBrand) _detailRow('Brand', meta.brand.trim()),
            if (meta.hasShade)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        'Shade / Variant',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      flex: 5,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (swatchColor != null) ...[
                            Container(
                              width: 14,
                              height: 14,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: swatchColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                            ),
                          ],
                          Flexible(
                            child: Text(
                              meta.shadeName.trim(),
                              textAlign: TextAlign.end,
                              style: AppTextStyles.cardTitle.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (meta.hasPackSize) _detailRow('Pack size', meta.packSize.trim()),
            if (meta.skinOrHairType.trim().isNotEmpty)
              _detailRow('Skin / Hair type', meta.skinOrHairType.trim()),
            if (meta.paoMonths.trim().isNotEmpty)
              _detailRow('PAO (After opening)', meta.paoMonths.trim()),
            if (meta.supplierName.trim().isNotEmpty)
              _detailRow('Brand distributor', meta.supplierName.trim()),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('issue_counter_tester_btn'),
              onPressed: canIssueTester
                  ? () => _issueCounterTester(context, liveProduct)
                  : null,
              icon: const Icon(Icons.science_outlined, size: 17),
              label: Text(
                canIssueTester
                    ? 'Issue 1 Unit as Counter Tester'
                    : 'Insufficient Stock for Counter Tester',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFBE185D),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFF9A8D4)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalSpecsSection(
    BuildContext context,
    ProductItem liveProduct,
  ) {
    final prefs = tryReadOnboardingPreferences(context, listen: true);
    if (prefs == null ||
        (CosmeticsFeatureGate.isActiveForContext(context, listen: true) &&
            !liveProduct.isService)) {
      return const SizedBox.shrink();
    }
    final spec = BusinessVerticalCatalog.resolve(
      businessType:
          liveProduct.isService ? BusinessType.services : prefs.businessType,
      category: prefs.businessCategory.trim().isNotEmpty
          ? prefs.businessCategory
          : liveProduct.category,
      isCustomCategory: prefs.isCustomCategory,
    );
    if (spec.usesSpecializedCosmeticsModule || spec.itemFields.isEmpty) {
      return const SizedBox.shrink();
    }
    final specs = _verticalSpecs;
    final hasAny = specs != null && specs.hasAnyAttribute;

    return Container(
      key: ValueKey('product_vertical_specs_card_${spec.key}'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: spec.accentSoftBg,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: spec.accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(spec.hubIcon, size: 18, color: spec.accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  spec.itemSectionTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasAny)
            Text(
              'Tap Edit Product to fill ${spec.itemFields.map((f) => f.label).join(', ')}.',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12.5),
            )
          else
            for (final field in spec.itemFields)
              if (specs.valueFor(field.key).isNotEmpty)
                _detailRow(field.label, specs.valueFor(field.key)),
        ],
      ),
    );
  }

  Widget _buildBatchesSection(
    BuildContext context,
    ProductItem liveProduct,
    InventoryCapabilities caps,
  ) {
    final activeBatches = _batches.where((b) => b.quantityMilli > 0).toList();
    return Container(
      key: const ValueKey('product_batches_section'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.inventory_outlined,
                size: 17,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Batches & Expiry (${activeBatches.length})',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openAdjustStock(context, liveProduct),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add batch'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (activeBatches.isEmpty)
            Text(
              'No active batch lots tracked. Use Adjust Stock to add a batch & expiry date.',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12.5),
            )
          else
            Column(
              children: activeBatches.map((b) {
                final isExpired = b.isExpiredAt();
                final isSoon = b.isExpiringWithinDays(caps.expiryAlertDays);
                final daysLeft = b.daysUntilExpiry();
                final badgeText = b.expiryDate == null
                    ? 'No expiry'
                    : (isExpired
                        ? 'Expired (${DateFormat('d MMM').format(b.expiryDate!)})'
                        : (isSoon
                            ? 'Expiring in ${daysLeft}d (${DateFormat('d MMM').format(b.expiryDate!)})'
                            : 'Exp ${DateFormat('d MMM yyyy').format(b.expiryDate!)}'));
                final badgeBg = isExpired
                    ? AppColors.statusOverdueBg
                    : (isSoon
                        ? AppColors.statusPendingBg
                        : const Color(0xFFECFDF5));
                final badgeFg = isExpired
                    ? AppColors.statusOverdueText
                    : (isSoon
                        ? AppColors.statusPendingText
                        : const Color(0xFF047857));

                return Container(
                  key: ValueKey('batch_row_${b.id}'),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppDimensions.borderRadiusMedium,
                    border: Border.all(
                      color: isExpired
                          ? const Color(0xFFFECACA)
                          : AppColors.cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Batch ${b.batchNumber} · ${b.formattedQuantity} ${_pluralUnit(liveProduct.unit)}',
                              style: AppTextStyles.cardTitle.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _statusPill(badgeText, badgeBg, badgeFg),
                          ],
                        ),
                      ),
                      if (isExpired)
                        TextButton(
                          key: ValueKey('write_off_batch_${b.id}'),
                          onPressed: () {
                            context.read<ProductsBloc>().add(
                                  AdjustStockEvent(
                                    productId: liveProduct.id,
                                    delta: -QuantityFormatter.toLegacyInt(
                                      b.quantityMilli,
                                      minimumOneIfPositive: true,
                                    ),
                                    deltaMilli: -b.quantityMilli,
                                    reason: 'Expired batch write-off',
                                    reasonCode:
                                        StockAdjustmentReasonCode.expired.code,
                                    batchId: b.id,
                                  ),
                                );
                          },
                          child: const Text(
                            'Write off',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.statusOverdueText,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _statusPill(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildStockActivitySection() {
    if (_isLoadingMovements) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primaryBlue,
            ),
          ),
        ),
      );
    }

    if (_movements.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.searchBarBg,
          borderRadius: AppDimensions.borderRadiusLarge,
        ),
        child: Text(
          'No stock activity recorded yet.',
          style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13.5),
        ),
      );
    }

    return Column(
      children: _movements.map((m) {
        final dateLabel = DateFormat('d MMM yyyy').format(m.createdAt);
        final hasInvoice =
            m.invoiceNumber != null && m.invoiceNumber!.trim().isNotEmpty;
        final title = hasInvoice
            ? 'Invoice ${m.invoiceNumber}'
            : (m.reason.trim().isNotEmpty
                ? m.reason.trim()
                : (m.effectiveDeltaMilli >= 0 ? 'Stock added' : 'Stock removed'));
        final parts = <String>[
          dateLabel,
          if (hasInvoice) 'Sold',
          if (m.batchNumber != null && m.batchNumber!.trim().isNotEmpty)
            'Batch ${m.batchNumber!.trim()}',
          'Balance: ${m.formattedBalanceAfter}',
          if (m.shrinkageLossValue != null && m.shrinkageLossValue! > 0)
            'Loss ₹${_number(m.shrinkageLossValue!)}',
        ];
        final subtitle = parts.join(' · ');
        final amount = m.formattedDelta;
        return _activityRow(
          title,
          subtitle,
          amount,
          isPositive: m.effectiveDeltaMilli >= 0,
        );
      }).toList(),
    );
  }

  Widget _buildHeader(BuildContext context, ProductItem liveProduct) {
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
                'Product Details',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(liveProduct.name, style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: AppTextStyles.cardTitle.copyWith(
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.cardTitle.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityRow(
    String title,
    String subtitle,
    String amount, {
    bool isPositive = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 0),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w600,
              color: isPositive ? const Color(0xFF15803D) : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openAdjustStock(BuildContext context, ProductItem liveProduct) async {
    ProductsBloc? productsBloc;
    try {
      productsBloc = context.read<ProductsBloc>();
    } catch (_) {}

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => productsBloc != null
            ? BlocProvider.value(
                value: productsBloc,
                child: AdjustStockPage(product: liveProduct),
              )
            : AdjustStockPage(product: liveProduct),
      ),
    );
    if (mounted) {
      await _loadStockMovements();
    }
  }

  Future<void> _openEditProduct(BuildContext context, ProductItem liveProduct) async {
    ProductsBloc? productsBloc;
    try {
      productsBloc = context.read<ProductsBloc>();
    } catch (_) {}

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => productsBloc != null
            ? BlocProvider.value(
                value: productsBloc,
                child: EditProductPage(product: liveProduct),
              )
            : EditProductPage(product: liveProduct),
      ),
    );
    if (mounted) {
      await _loadStockMovements();
    }
  }

  Widget _buildBottomBar(BuildContext context, ProductItem liveProduct) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _openAdjustStock(context, liveProduct),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(
                    color: AppColors.primaryBlue,
                    width: 1.5,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
                child: Text(
                  'Adjust Stock',
                  style: AppTextStyles.actionButtonText.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _openEditProduct(context, liveProduct),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
                child: Text(
                  'Edit Product',
                  style: AppTextStyles.actionButtonText.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _unitLabel(String unit) => unit.isEmpty ? 'unit' : unit;

  String _number(double value) => value.truncateToDouble() == value
      ? value.toInt().toString()
      : value.toString();
}

class _ProductBarcodeCard extends StatefulWidget {
  final ProductItem product;
  final Future<bool> Function(BarcodeLabelItem item, BarcodeSettings settings)?
      onPrintLabelOverride;
  final Future<void> Function(BarcodeLabelItem item, BarcodeSettings settings)?
      onSharePdfOverride;

  const _ProductBarcodeCard({
    required this.product,
    this.onPrintLabelOverride,
    this.onSharePdfOverride,
  });

  @override
  State<_ProductBarcodeCard> createState() => _ProductBarcodeCardState();
}

class _ProductBarcodeCardState extends State<_ProductBarcodeCard> {
  String? _resolvedKey;
  bool _categoryHasItemCode = true;
  bool _isBusy = false;

  @override
  Widget build(BuildContext context) {
    OnboardingPreferences? prefs;
    String businessName = '';
    try {
      final accState = context.watch<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        prefs = accState.preferences;
        businessName = accState.profile.storeName;
      }
    } catch (_) {}

    if (prefs == null) return const SizedBox.shrink();

    final key = '${prefs.businessType.name}::${widget.product.category}';
    if (_resolvedKey != key) {
      _resolvedKey = key;
      CatalogJsonLoader.getPatternFor(
        businessType: prefs.businessType,
        category: widget.product.category,
      ).then((pattern) {
        if (!mounted) return;
        if (_categoryHasItemCode != pattern.hasItemCode) {
          setState(() => _categoryHasItemCode = pattern.hasItemCode);
        }
      });
    }

    final shouldShow = BarcodeVisibilityHelper.shouldShowBarcodeUi(
      settings: prefs.barcodeSettings,
      businessType: prefs.businessType,
      isService: widget.product.isService,
      categoryHasItemCode: _categoryHasItemCode,
    );
    if (!shouldShow) return const SizedBox.shrink();

    final code = (widget.product.barcode ?? '').trim();
    final settings = prefs.barcodeSettings;

    if (code.isEmpty) {
      ProductsBloc? productsBloc;
      try {
        productsBloc = context.read<ProductsBloc>();
      } catch (_) {}
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text('No barcode assigned to this product yet'),
              ),
              if (productsBloc != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const ValueKey('details_generate_barcode_btn'),
                  onPressed: () {
                    productsBloc!.add(
                      GenerateProductBarcodeEvent(
                        productId: widget.product.id,
                        settings: settings,
                        updateProduct: true,
                      ),
                    );
                  },
                  child: const Text('Generate'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final type = (widget.product.barcodeType != null &&
            widget.product.barcodeType!.isNotEmpty)
        ? BarcodeType.fromStorage(widget.product.barcodeType)
        : BarcodeValidator.detectType(code);
    final labelItem = BarcodeLabelItem.fromProduct(
      widget.product,
      copies: settings.defaultCopies,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Container(
        key: const ValueKey('product_details_barcode_card'),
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
              children: [
                Expanded(
                  child: Text(
                    'Barcode',
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    type.displayName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    bw.BarcodeWidget(
                      key: const ValueKey('details_barcode_widget'),
                      barcode: toWidgetBarcode(type),
                      data: code,
                      width: type == BarcodeType.qr ? 120 : 220,
                      height: type == BarcodeType.qr ? 120 : 68,
                      drawText: false,
                      errorBuilder: (context, error) => Container(
                        padding: const EdgeInsets.all(12),
                        color: const Color(0xFFFEE2E2),
                        child: Text(
                          'Invalid ${type.displayName} barcode data',
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      code,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('details_print_label_btn'),
                    onPressed: _isBusy
                        ? null
                        : () => _handlePrintLabel(
                              context,
                              item: labelItem,
                              settings: settings,
                              paperSize: prefs!.paperSize.contains('80')
                                  ? PaperSize.mm80
                                  : PaperSize.mm58,
                              businessName: businessName,
                            ),
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print label'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    key: const ValueKey('details_share_pdf_btn'),
                    onPressed: _isBusy
                        ? null
                        : () => _handleSharePdf(
                              context,
                              item: labelItem,
                              settings: settings,
                              businessName: businessName,
                            ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Share PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('details_more_labels_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BlocProvider<BarcodeLabelsBloc>(
                        create: (_) => InjectionContainer.createBarcodeLabelsBloc(
                          preselectedProductId: widget.product.id,
                        ),
                        child: const BarcodeLabelsPage(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.qr_code_2, size: 16),
                label: const Text('More label options'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePrintLabel(
    BuildContext context, {
    required BarcodeLabelItem item,
    required BarcodeSettings settings,
    required PaperSize paperSize,
    required String businessName,
  }) async {
    setState(() => _isBusy = true);
    try {
      final ok = widget.onPrintLabelOverride != null
          ? await widget.onPrintLabelOverride!(item, settings)
          : await ThermalPrinterService.instance.printBarcodeLabels(
              items: [item],
              settings: settings,
              paperSize: paperSize,
              businessName: businessName,
            );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Barcode label sent to thermal printer'
                : 'No thermal printer connected. Check Bluetooth Printer Settings.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleSharePdf(
    BuildContext context, {
    required BarcodeLabelItem item,
    required BarcodeSettings settings,
    required String businessName,
  }) async {
    setState(() => _isBusy = true);
    try {
      if (widget.onSharePdfOverride != null) {
        await widget.onSharePdfOverride!(item, settings);
      } else {
        await BarcodeLabelPdfService.sharePdf(
          items: [item],
          settings: settings,
          businessName: businessName,
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to share PDF: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }
}
