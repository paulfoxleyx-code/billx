import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/services/thermal_printer_service.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../data/datasources/catalog_json_loader.dart';
import '../../data/services/barcode_label_pdf_service.dart';
import '../../domain/entities/barcode_label_item.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/services/barcode_validator.dart';
import '../bloc/barcode_labels_bloc.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../widgets/product_barcode_field_section.dart';
import 'adjust_stock_page.dart';
import 'barcode_labels_page.dart';
import 'edit_product_page.dart';

class ProductDetailsPage extends StatelessWidget {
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

  ProductItem _resolveLiveProduct(BuildContext context) {
    try {
      final prodState = context.watch<ProductsBloc>().state;
      if (prodState is ProductsLoadedState) {
        for (final p in prodState.allProducts) {
          if (p.id == product.id) return p;
        }
      }
    } catch (_) {}
    return product;
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Product Details',
              subtitle: product.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(context, isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(context, isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, required bool isMobile}) {
    final liveProduct = _resolveLiveProduct(context);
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
            _buildHeader(context),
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
          Text(
            liveProduct.name,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _detailRow('Category', liveProduct.category),
          _detailRow('Available stock', '${liveProduct.stockQuantity} packs'),
          _detailRow('GST rate', '${_number(liveProduct.gstRate)}%'),
          _detailRow(
            'SKU',
            (liveProduct.itemCode != null && liveProduct.itemCode!.isNotEmpty)
                ? liveProduct.itemCode!
                : 'PAPER-A4-001',
          ),
          _ProductBarcodeCard(
            product: liveProduct,
            onPrintLabelOverride: onPrintLabelOverride,
            onSharePdfOverride: onSharePdfOverride,
          ),
          const SizedBox(height: 8),
          Text(
            'Stock activity',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 16),
          _activityRow('Stock added', '16 Sep · Purchase replenishment', '+50'),
          _activityRow('Invoice #046', '16 Sep · Sold', '-3'),
          _activityRow('Invoice #048', '17 Sep · Sold', '-5'),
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
                'Product Details',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(product.name, style: AppTextStyles.greetingSubtitle),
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
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.cardTitle.copyWith(
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityRow(String title, String subtitle, String amount) {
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
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AdjustStockPage(product: product),
                  ),
                ),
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
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EditProductPage(product: product),
                  ),
                ),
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
