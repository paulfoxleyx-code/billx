import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/services/barcode_scanner_service.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../data/datasources/catalog_json_loader.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/services/barcode_payload_parser.dart';
import '../../domain/services/barcode_validator.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../widgets/edit_product_bottom_bar.dart';
import '../widgets/edit_product_text_field.dart';
import '../widgets/product_barcode_field_section.dart';
import '../widgets/retail_inventory_fields_section.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../cosmetics/presentation/widgets/cosmetics_product_fields_section.dart';
import '../../../business_operations/domain/entities/business_domain_models.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../../business_operations/presentation/widgets/vertical_item_fields_section.dart';

/// Dedicated Edit Product page matching the Figma design screenshot.
class EditProductPage extends StatefulWidget {
  final ProductItem product;

  const EditProductPage({
    super.key,
    required this.product,
  });

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _unitController;
  late final TextEditingController _stockController;
  late final TextEditingController _lowStockThresholdController;
  late final TextEditingController _categoryController;
  late final TextEditingController _gstController;
  late final TextEditingController _hsnSacController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _shelfLocationController;
  late final TextEditingController _maxStockController;
  late final TextEditingController _cosmeticsBrandController;
  late final TextEditingController _cosmeticsShadeController;
  late final TextEditingController _cosmeticsShadeHexController;
  late final TextEditingController _cosmeticsPackSizeController;
  late final TextEditingController _cosmeticsSkinTypeController;
  late final TextEditingController _cosmeticsSupplierController;
  String _cosmeticsPao = '';
  int _cosmeticsTesterUnits = 0;

  String _initialCosmeticsBrand = '';
  String _initialCosmeticsShade = '';
  String _initialCosmeticsShadeHex = '';
  String _initialCosmeticsPackSize = '';
  String _initialCosmeticsSkinType = '';
  String _initialCosmeticsPao = '';
  String _initialCosmeticsSupplier = '';
  Map<String, String> _initialVerticalAttrs = const {};
  Map<String, String> _verticalAttrs = {};
  int _verticalSyncRevision = 0;

  bool _isSaving = false;
  bool _isSubmitting = false;
  bool _isGeneratingBarcode = false;
  late String _initialName;
  late String _initialPrice;
  late String _initialUnit;
  late String _initialStock;
  late String _initialLowStockThreshold;
  late String _initialCategory;
  late String _initialGst;
  late String _initialHsnSac;
  late String _initialBarcode;
  late String _initialCostPrice;
  late String _initialShelfLocation;
  late String _initialMaxStock;
  late BarcodeType _initialBarcodeType;
  late BarcodeType _barcodeType;
  String? _barcodeError;
  String? _resolvedPatternKey;
  bool _categoryHasItemCode = true;

  late String _heroPriceDisplay;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _initialName = p.name;
    _initialPrice = p.price.toStringAsFixed(2);
    _initialUnit = p.unit.isNotEmpty
        ? '${p.unit[0].toUpperCase()}${p.unit.substring(1)}'
        : '';
    _initialStock = p.formattedStockQuantity;
    _initialLowStockThreshold =
        QuantityFormatter.formatMilli(p.effectiveLowStockThresholdMilli);
    _initialCostPrice = p.costPrice != null
        ? (p.costPrice!.truncateToDouble() == p.costPrice!
            ? p.costPrice!.toInt().toString()
            : p.costPrice!.toStringAsFixed(2))
        : '';
    _initialShelfLocation = (p.shelfLocation ?? '').trim();
    _initialMaxStock = p.maxStockLevel != null ? '${p.maxStockLevel}' : '';
    _initialCategory = p.category;
    _initialGst = p.gstRate.toStringAsFixed(
      p.gstRate.truncateToDouble() == p.gstRate ? 0 : 1,
    );
    _initialHsnSac = (p.hsnSac ?? '').trim();
    _initialBarcode = (p.barcode ?? '').trim();
    _initialBarcodeType =
        (p.barcodeType != null && p.barcodeType!.isNotEmpty)
            ? BarcodeType.fromStorage(p.barcodeType)
            : (_initialBarcode.isNotEmpty
                ? BarcodeValidator.detectType(_initialBarcode)
                : BarcodeType.code128);
    _barcodeType = _initialBarcodeType;

    _nameController = TextEditingController(text: _initialName);
    _priceController = TextEditingController(text: _initialPrice);
    _unitController = TextEditingController(text: _initialUnit);
    _stockController = TextEditingController(text: _initialStock);
    _lowStockThresholdController =
        TextEditingController(text: _initialLowStockThreshold);
    _categoryController = TextEditingController(text: _initialCategory);
    _gstController = TextEditingController(text: _initialGst);
    _hsnSacController = TextEditingController(text: _initialHsnSac);
    _barcodeController = TextEditingController(text: _initialBarcode);
    _costPriceController = TextEditingController(text: _initialCostPrice);
    _shelfLocationController =
        TextEditingController(text: _initialShelfLocation);
    _maxStockController = TextEditingController(text: _initialMaxStock);
    _cosmeticsBrandController = TextEditingController();
    _cosmeticsShadeController = TextEditingController();
    _cosmeticsShadeHexController = TextEditingController();
    _cosmeticsPackSizeController = TextEditingController();
    _cosmeticsSkinTypeController = TextEditingController();
    _cosmeticsSupplierController = TextEditingController();

    for (final c in [
      _nameController,
      _priceController,
      _unitController,
      _stockController,
      _lowStockThresholdController,
      _categoryController,
      _gstController,
      _hsnSacController,
      _barcodeController,
      _costPriceController,
      _shelfLocationController,
      _maxStockController,
      _cosmeticsBrandController,
      _cosmeticsShadeController,
      _cosmeticsShadeHexController,
      _cosmeticsPackSizeController,
      _cosmeticsSkinTypeController,
      _cosmeticsSupplierController,
    ]) {
      c.addListener(_onFieldChanged);
    }

    _heroPriceDisplay = _formatHeroPrice(p.price);
    _loadCosmeticsMeta();
    _loadVerticalSpecs();
  }

  Future<void> _loadVerticalSpecs() async {
    final specs = await InjectionContainer.businessOperationsStore
        .getProductSpecs(widget.product.id);
    if (!mounted || specs == null) return;
    setState(() {
      _initialVerticalAttrs = Map.unmodifiable(specs.attributes);
      _verticalAttrs = Map.from(specs.attributes);
      _verticalSyncRevision++;
    });
  }

  Future<void> _loadCosmeticsMeta() async {
    final meta = await InjectionContainer.cosmeticsMetadataStore
        .getProductMeta(widget.product.id);
    if (!mounted || meta == null) return;
    setState(() {
      _initialCosmeticsBrand = meta.brand.trim();
      _initialCosmeticsShade = meta.shadeName.trim();
      _initialCosmeticsShadeHex = meta.shadeHex.trim();
      _initialCosmeticsPackSize = meta.packSize.trim();
      _initialCosmeticsSkinType = meta.skinOrHairType.trim();
      _initialCosmeticsPao = meta.paoMonths.trim();
      _initialCosmeticsSupplier = meta.supplierName.trim();
      _cosmeticsTesterUnits = meta.testerUnits;

      _cosmeticsBrandController.text = _initialCosmeticsBrand;
      _cosmeticsShadeController.text = _initialCosmeticsShade;
      _cosmeticsShadeHexController.text = _initialCosmeticsShadeHex;
      _cosmeticsPackSizeController.text = _initialCosmeticsPackSize;
      _cosmeticsSkinTypeController.text = _initialCosmeticsSkinType;
      _cosmeticsPao = _initialCosmeticsPao;
      _cosmeticsSupplierController.text = _initialCosmeticsSupplier;
    });
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  OnboardingPreferences _readPreferences(BuildContext context, {bool listen = false}) {
    try {
      final accState = listen
          ? context.watch<AccountBloc>().state
          : context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences;
      }
    } catch (_) {}
    return const OnboardingPreferences();
  }

  void _syncCategoryPattern(OnboardingPreferences prefs) {
    final cat = _categoryController.text.trim().isNotEmpty
        ? _categoryController.text.trim()
        : widget.product.category;
    final key = '${prefs.businessType.name}::$cat';
    if (_resolvedPatternKey == key) return;
    _resolvedPatternKey = key;
    CatalogJsonLoader.getPatternFor(
      businessType: prefs.businessType,
      category: cat,
    ).then((pattern) {
      if (!mounted) return;
      if (_categoryHasItemCode != pattern.hasItemCode) {
        setState(() => _categoryHasItemCode = pattern.hasItemCode);
      }
    });
  }

  bool _shouldShowBarcodeSection(BuildContext context, {bool listen = true}) {
    final prefs = _readPreferences(context, listen: listen);
    _syncCategoryPattern(prefs);
    return BarcodeVisibilityHelper.shouldShowBarcodeUi(
      settings: prefs.barcodeSettings,
      businessType: prefs.businessType,
      isService: widget.product.isService,
      categoryHasItemCode: _categoryHasItemCode,
    );
  }

  void _onBarcodeChanged(String raw) {
    final settings = _readPreferences(context).barcodeSettings;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _barcodeError = null;
        _barcodeType = settings.defaultType;
      });
      return;
    }
    final detected = BarcodeValidator.detectType(trimmed);
    final BarcodeType nextType =
        (detected == BarcodeType.ean13 ||
                detected == BarcodeType.upca ||
                detected == BarcodeType.ean8)
            ? detected
            : (_barcodeType == BarcodeType.qr ? BarcodeType.qr : detected);
    final validation = BarcodeValidator.validate(
      trimmed,
      expectedType: nextType == BarcodeType.qr ? BarcodeType.qr : null,
    );
    setState(() {
      _barcodeType = nextType;
      _barcodeError = validation.isValid ? null : validation.errorMessage;
    });
  }

  Future<void> _onGenerateBarcode() async {
    if (_isGeneratingBarcode) return;
    final settings = _readPreferences(context).barcodeSettings;
    setState(() {
      _isGeneratingBarcode = true;
      _barcodeError = null;
    });
    try {
      String generatedValue;
      BarcodeType generatedType;

      ProductsBloc? bloc;
      try {
        bloc = context.read<ProductsBloc>();
      } catch (_) {}

      if (bloc != null &&
          bloc.generateBarcodeUseCase != null &&
          bloc.state is ProductsLoadedState) {
        final prevNonce =
            (bloc.state as ProductsLoadedState).barcodeGenerationNonce;
        bloc.add(
          GenerateProductBarcodeEvent(
            productId: widget.product.id,
            settings: settings,
            updateProduct: false,
          ),
        );
        final nextState = await bloc.stream.firstWhere(
          (s) => s is ProductsLoadedState && s.barcodeGenerationNonce > prevNonce,
        ) as ProductsLoadedState;
        generatedValue = nextState.generatedBarcodeValue ?? '';
        generatedType = nextState.generatedBarcodeType ?? settings.defaultType;
      } else {
        final res = await InjectionContainer.generateBarcodeUseCase(
          settings: settings,
          excludeProductId: widget.product.id,
        );
        generatedValue = res.value;
        generatedType = res.type;
      }

      if (!mounted) return;
      setState(() {
        _barcodeController.text = generatedValue;
        _barcodeType = generatedType;
        _barcodeError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _barcodeError = 'Failed to generate barcode: $e');
    } finally {
      if (mounted) {
        setState(() => _isGeneratingBarcode = false);
      }
    }
  }

  void _onClearBarcode() {
    final settings = _readPreferences(context).barcodeSettings;
    setState(() {
      _barcodeController.clear();
      _barcodeError = null;
      _barcodeType = settings.defaultType;
    });
  }

  Future<void> _onScanBarcode() async {
    final scanned = await BarcodeScannerService.scanBarcode(
      context,
      title: 'Scan Product Barcode',
      subtitle: 'Capture manufacturer or store barcode',
    );
    if (scanned == null || !mounted) return;
    final parsed = BarcodePayloadParser.parseRaw(
      scanned.code,
      hintedType: scanned.type,
    );
    final code = parsed.barcode.trim();
    if (code.isEmpty) return;

    _barcodeController.text = code;
    _onBarcodeChanged(code);
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    final currentPriceClean = _priceController.text.replaceAll('₹', '').trim();
    final currentGstClean = _gstController.text.replaceAll('%', '').trim();
    final initialPriceClean = _initialPrice.replaceAll('₹', '').trim();
    final initialGstClean = _initialGst.replaceAll('%', '').trim();
    final currentBarcode = _barcodeController.text.trim();
    final barcodeChanged = currentBarcode != _initialBarcode ||
        (currentBarcode.isNotEmpty && _barcodeType != _initialBarcodeType);

    final cosmeticsChanged =
        _cosmeticsBrandController.text.trim() != _initialCosmeticsBrand ||
        _cosmeticsShadeController.text.trim() != _initialCosmeticsShade ||
        _cosmeticsShadeHexController.text.trim() != _initialCosmeticsShadeHex ||
        _cosmeticsPackSizeController.text.trim() != _initialCosmeticsPackSize ||
        _cosmeticsSkinTypeController.text.trim() != _initialCosmeticsSkinType ||
        _cosmeticsPao.trim() != _initialCosmeticsPao ||
        _cosmeticsSupplierController.text.trim() != _initialCosmeticsSupplier;

    bool verticalChanged = false;
    final allKeys = <String>{
      ..._initialVerticalAttrs.keys,
      ..._verticalAttrs.keys,
    };
    for (final k in allKeys) {
      if ((_initialVerticalAttrs[k] ?? '').trim() !=
          (_verticalAttrs[k] ?? '').trim()) {
        verticalChanged = true;
        break;
      }
    }

    return _nameController.text.trim() != _initialName.trim() ||
        currentPriceClean != initialPriceClean ||
        _unitController.text.trim() != _initialUnit.trim() ||
        _stockController.text.trim() != _initialStock.trim() ||
        (!widget.product.isService &&
            _lowStockThresholdController.text.trim() !=
                _initialLowStockThreshold.trim()) ||
        _categoryController.text.trim() != _initialCategory.trim() ||
        currentGstClean != initialGstClean ||
        _hsnSacController.text.trim() != _initialHsnSac ||
        _costPriceController.text.trim() != _initialCostPrice ||
        _shelfLocationController.text.trim() != _initialShelfLocation ||
        _maxStockController.text.trim() != _initialMaxStock ||
        barcodeChanged ||
        cosmeticsChanged ||
        verticalChanged;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    _lowStockThresholdController.dispose();
    _categoryController.dispose();
    _gstController.dispose();
    _hsnSacController.dispose();
    _barcodeController.dispose();
    _costPriceController.dispose();
    _shelfLocationController.dispose();
    _maxStockController.dispose();
    _cosmeticsBrandController.dispose();
    _cosmeticsShadeController.dispose();
    _cosmeticsShadeHexController.dispose();
    _cosmeticsPackSizeController.dispose();
    _cosmeticsSkinTypeController.dispose();
    _cosmeticsSupplierController.dispose();
    super.dispose();
  }

  String _formatHeroPrice(double price) {
    if (price.truncateToDouble() == price) {
      return '₹${price.toInt()}';
    } else {
      return '₹${price.toStringAsFixed(2)}';
    }
  }

  void _onPriceChanged(String value) {
    final clean = value.replaceAll('₹', '').trim();
    final parsed = double.tryParse(clean);
    setState(() {
      if (parsed != null) {
        _heroPriceDisplay = _formatHeroPrice(parsed);
      } else if (clean.isNotEmpty) {
        _heroPriceDisplay = '₹$clean';
      } else {
        _heroPriceDisplay = '₹0';
      }
      if (_errorMessage != null) _errorMessage = null;
    });
  }

  Future<void> _onSaveProduct() async {
    if (_isSubmitting) return;
    _isSubmitting = true;
    try {
      final name = _nameController.text.trim();
      final priceText = _priceController.text.replaceAll('₹', '').trim();
      final price = double.tryParse(priceText);
      final caps = resolveInventoryCapabilities(
        context,
        isServiceItem: widget.product.isService,
        listen: false,
      );
      final unit = _unitController.text.trim();
      final stockText = _stockController.text.trim();
      final stockMilli = widget.product.isService
          ? 0
          : (stockText.isEmpty
              ? 0
              : QuantityFormatter.tryParseMilli(
                  stockText,
                  allowFractional: caps.allowFractionalQuantities,
                ));
      final thresholdText = _lowStockThresholdController.text.trim();
      final thresholdMilli = widget.product.isService
          ? widget.product.effectiveLowStockThresholdMilli
          : (thresholdText.isEmpty
              ? 5 * QuantityFormatter.scale
              : QuantityFormatter.tryParseMilli(
                  thresholdText,
                  allowFractional: caps.allowFractionalQuantities,
                ));
      final category = _categoryController.text.trim();
      final gstText = _gstController.text.replaceAll('%', '').trim();
      final gstRate = double.tryParse(gstText) ?? 18.0;
      final hsnSacText = _hsnSacController.text.trim();

      final costText = _costPriceController.text.trim();
      final costPrice =
          costText.isEmpty ? null : double.tryParse(costText);
      if (caps.trackCostAndMargin &&
          costText.isNotEmpty &&
          (costPrice == null || costPrice < 0)) {
        setState(() => _errorMessage = 'Please enter a valid cost price');
        return;
      }

      final shelfText = _shelfLocationController.text.trim();
      final maxText = _maxStockController.text.trim();
      final maxStockLevel = maxText.isEmpty ? null : int.tryParse(maxText);
      if (caps.enableCycleCountAndShelfLocation &&
          !widget.product.isService &&
          maxText.isNotEmpty &&
          (maxStockLevel == null || maxStockLevel < 0)) {
        setState(() => _errorMessage = 'Please enter a valid max stock level');
        return;
      }

      if (name.isEmpty) {
        setState(() => _errorMessage = 'Please enter product name');
        return;
      }

      if (price == null || price < 0) {
        setState(() => _errorMessage = 'Please enter a valid selling price');
        return;
      }

      if (stockMilli == null || stockMilli < 0) {
        setState(() => _errorMessage = 'Please enter a valid stock quantity');
        return;
      }

      if (!widget.product.isService &&
          (thresholdMilli == null || thresholdMilli < 0)) {
        setState(
          () => _errorMessage = 'Please enter a valid low-stock threshold',
        );
        return;
      }

      String? resolvedBarcode = widget.product.barcode;
      String? resolvedBarcodeType = widget.product.barcodeType;
      bool shouldClearBarcode = false;

      if (_shouldShowBarcodeSection(context, listen: false)) {
        final typed = _barcodeController.text.trim();
        if (typed.isEmpty) {
          resolvedBarcode = null;
          resolvedBarcodeType = null;
          shouldClearBarcode = true;
        } else {
          final validation = BarcodeValidator.validate(
            typed,
            expectedType: _barcodeType == BarcodeType.qr ? BarcodeType.qr : null,
          );
          if (!validation.isValid) {
            setState(() => _barcodeError = validation.errorMessage);
            return;
          }
          final detectedType =
              validation.detectedType ?? BarcodeValidator.detectType(typed);
          final conflict = await InjectionContainer.productsRepository
              .findActiveByBarcode(
            typed,
            excludeProductId: widget.product.id,
          );
          if (conflict != null) {
            if (!mounted) return;
            setState(
              () => _barcodeError = 'Already used by ${conflict.name}',
            );
            return;
          }
          resolvedBarcode = typed;
          resolvedBarcodeType = detectedType.storageKey;
        }
      }

      if (!mounted) return;

      _isSaving = true;
      _initialName = name;
      _initialPrice = price.toStringAsFixed(2);
      _initialUnit = unit;
      _initialStock = QuantityFormatter.formatMilli(stockMilli);
      _initialLowStockThreshold =
          QuantityFormatter.formatMilli(thresholdMilli!);
      _initialCategory = category;
      _initialGst = gstRate.toString();
      _initialHsnSac = hsnSacText;
      _initialBarcode = resolvedBarcode ?? '';
      _initialBarcodeType = resolvedBarcodeType != null
          ? BarcodeType.fromStorage(resolvedBarcodeType)
          : _barcodeType;

      final updated = widget.product.copyWith(
        name: name,
        price: price,
        costPrice: caps.trackCostAndMargin ? costPrice : widget.product.costPrice,
        clearCostPrice: caps.trackCostAndMargin && costText.isEmpty,
        unit: unit.isNotEmpty ? unit.toLowerCase() : widget.product.unit,
        stockQuantity: QuantityFormatter.toLegacyInt(
          stockMilli,
          minimumOneIfPositive: true,
        ),
        stockMilli: stockMilli,
        lowStockThreshold: QuantityFormatter.toLegacyInt(thresholdMilli),
        lowStockThresholdMilli: thresholdMilli,
        maxStockLevel: caps.enableCycleCountAndShelfLocation &&
                !widget.product.isService
            ? maxStockLevel
            : widget.product.maxStockLevel,
        clearMaxStockLevel: caps.enableCycleCountAndShelfLocation &&
            !widget.product.isService &&
            maxText.isEmpty,
        shelfLocation: caps.enableCycleCountAndShelfLocation &&
                !widget.product.isService
            ? (shelfText.isEmpty ? null : shelfText)
            : widget.product.shelfLocation,
        clearShelfLocation: caps.enableCycleCountAndShelfLocation &&
            !widget.product.isService &&
            shelfText.isEmpty,
        category: category.isNotEmpty ? category : widget.product.category,
        gstRate: gstRate,
        hsnSac: hsnSacText.isNotEmpty ? hsnSacText : null,
        barcode: resolvedBarcode,
        barcodeType: resolvedBarcodeType,
        clearBarcode: shouldClearBarcode,
      );

      final prefs = _readPreferences(context, listen: false);
      if (CosmeticsFeatureGate.isActiveForPrefs(prefs) &&
          !widget.product.isService) {
        final cosmeticsMeta = CosmeticsProductMeta(
          productId: widget.product.id,
          brand: _cosmeticsBrandController.text.trim(),
          shadeName: _cosmeticsShadeController.text.trim(),
          shadeHex: _cosmeticsShadeHexController.text.trim(),
          packSize: _cosmeticsPackSizeController.text.trim(),
          skinOrHairType: _cosmeticsSkinTypeController.text.trim(),
          paoMonths: _cosmeticsPao.trim(),
          testerUnits: _cosmeticsTesterUnits,
          supplierName: _cosmeticsSupplierController.text.trim(),
        );
        if (cosmeticsMeta.hasAnyAttribute) {
          await InjectionContainer.cosmeticsMetadataStore.saveProductMeta(
            cosmeticsMeta,
          );
        } else {
          await InjectionContainer.cosmeticsMetadataStore.deleteProductMeta(
            widget.product.id,
          );
        }
      } else {
        final verticalSpec = BusinessVerticalCatalog.resolve(
          businessType: widget.product.isService
              ? BusinessType.services
              : prefs.businessType,
          category: prefs.businessCategory.trim().isNotEmpty
              ? prefs.businessCategory
              : widget.product.category,
          isCustomCategory: prefs.isCustomCategory,
        );
        if (!verticalSpec.usesSpecializedCosmeticsModule &&
            verticalSpec.itemFields.isNotEmpty) {
          final cleanAttrs = <String, String>{};
          for (final entry in _verticalAttrs.entries) {
            final v = entry.value.trim();
            if (v.isNotEmpty) cleanAttrs[entry.key] = v;
          }
          await InjectionContainer.businessOperationsStore.saveProductSpecs(
            VerticalProductSpecs(
              productId: widget.product.id,
              verticalKey: verticalSpec.key,
              attributes: cleanAttrs,
              updatedAt: DateTime.now(),
            ),
          );
        }
      }

      if (!mounted) return;
      context.read<ProductsBloc>().add(UpdateProductEvent(updated));
      Navigator.of(context).pop();
    } finally {
      _isSubmitting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving) return;
        final discard = await UnsavedChangesDialog.show(context);
        if (discard && context.mounted) {
          _isSaving = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: isDesktopTablet
            ? const CommonAppBar(
                title: 'Edit Product',
                subtitle: 'Update your catalogue',
                showBackButton: true,
                backgroundColor: AppColors.scaffoldBackground,
              )
            : null,
        body: SafeArea(
          top: !isDesktopTablet,
          child: ResponsiveLayout(
            mobile: (ctx) => _buildMobileView(ctx),
            tablet: (ctx) => _buildTabletDesktopView(ctx, isDesktop: false),
            desktop: (ctx) => _buildTabletDesktopView(ctx, isDesktop: true),
          ),
        ),
        bottomNavigationBar: EditProductBottomBar(
          isSaveEnabled: _hasChanges,
          onCancel: () async {
            if (_hasChanges) {
              final discard = await UnsavedChangesDialog.show(context);
              if (!discard) return;
            }
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
          onSave: _onSaveProduct,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(
            Icons.chevron_left,
            size: 28,
            color: AppColors.textPrimary,
          ),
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
                'Edit Product',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Update your catalogue',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroPrice() {
    return Text(
      _heroPriceDisplay,
      style: AppTextStyles.storeTitle.copyWith(
        fontSize: 38,
        fontWeight: FontWeight.w900,
        color: AppColors.textPrimary,
        letterSpacing: -1.0,
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF87171)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 18, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 1. Product Name
        EditProductTextField(
          label: 'Product name',
          placeholder: 'Product Name',
          controller: _nameController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 2. Selling Price (before GST)
        EditProductTextField(
          label: 'Selling price (before GST)',
          placeholder: '400.00',
          prefixText: '₹',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _priceController,
          onChanged: _onPriceChanged,
        ),
        const SizedBox(height: 18),

        // 3. Unit
        EditProductTextField(
          label: 'Unit',
          placeholder: 'Pack',
          controller: _unitController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 4. Stock quantity
        Builder(
          builder: (ctx) {
            final caps = resolveInventoryCapabilities(
              ctx,
              isServiceItem: widget.product.isService,
              listen: true,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.product.isService) ...[
                  EditProductTextField(
                    label: 'Stock quantity',
                    placeholder: caps.allowFractionalQuantities ? '12.5' : '42',
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: caps.allowFractionalQuantities,
                    ),
                    controller: _stockController,
                    onChanged: (_) {
                      if (_errorMessage != null) {
                        setState(() => _errorMessage = null);
                      }
                    },
                  ),
                  const SizedBox(height: 18),
                  EditProductTextField(
                    fieldKey:
                        const ValueKey('edit_product_low_stock_threshold'),
                    label: 'Low-stock alert threshold',
                    placeholder: '5',
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: caps.allowFractionalQuantities,
                    ),
                    controller: _lowStockThresholdController,
                    onChanged: (_) {
                      if (_errorMessage != null) {
                        setState(() => _errorMessage = null);
                      }
                    },
                  ),
                  const SizedBox(height: 18),
                ],
                RetailInventoryFieldsSection(
                  capabilities: caps,
                  isService: widget.product.isService,
                  costPriceController: _costPriceController,
                  sellingPrice: double.tryParse(
                    _priceController.text.replaceAll('₹', '').trim(),
                  ),
                  shelfLocationController: _shelfLocationController,
                  maxStockController: _maxStockController,
                  showInitialBatchFields: false,
                  onChanged: () {
                    if (_errorMessage != null) {
                      setState(() => _errorMessage = null);
                    }
                  },
                ),
              ],
            );
          },
        ),

        // 5. Category
        EditProductTextField(
          label: 'Category',
          placeholder: 'Paper',
          controller: _categoryController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 5b. Cosmetics or Industry-Specific SKU details
        Builder(
          builder: (ctx) {
            final prefs = _readPreferences(ctx, listen: true);
            final isCosmetics =
                CosmeticsFeatureGate.isActiveForContext(ctx, listen: true) &&
                    !widget.product.isService;
            if (isCosmetics) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: CosmeticsProductFieldsSection(
                  brandController: _cosmeticsBrandController,
                  shadeNameController: _cosmeticsShadeController,
                  shadeHexController: _cosmeticsShadeHexController,
                  packSizeController: _cosmeticsPackSizeController,
                  skinOrHairTypeController: _cosmeticsSkinTypeController,
                  supplierController: _cosmeticsSupplierController,
                  selectedPaoMonths: _cosmeticsPao,
                  testerUnits: _cosmeticsTesterUnits,
                  onPaoSelected: (pao) => setState(() => _cosmeticsPao = pao),
                  onChanged: _onFieldChanged,
                ),
              );
            }
            final verticalSpec = BusinessVerticalCatalog.resolve(
              businessType: widget.product.isService
                  ? BusinessType.services
                  : prefs.businessType,
              category: prefs.businessCategory.trim().isNotEmpty
                  ? prefs.businessCategory
                  : widget.product.category,
              isCustomCategory: prefs.isCustomCategory,
            );
            if (verticalSpec.usesSpecializedCosmeticsModule ||
                verticalSpec.itemFields.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: VerticalItemFieldsSection(
                spec: verticalSpec,
                values: _verticalAttrs,
                syncRevision: _verticalSyncRevision,
                onChanged: (key, val) {
                  setState(() => _verticalAttrs[key] = val);
                },
              ),
            );
          },
        ),

        // 6. HSN / SAC & GST rate
        EditProductTextField(
          label: widget.product.isService
              ? 'SAC code (Optional)'
              : 'HSN / SAC code (Optional)',
          placeholder: widget.product.isService ? '998314' : '847130',
          controller: _hsnSacController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 7. GST rate + versioned slab chips (retired rates retained only for existing item)
        EditProductTextField(
          label: 'GST rate',
          placeholder: '18',
          suffixText: '%',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _gstController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSaveProduct(),
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 10),
        Builder(
          builder: (ctx) {
            final prefs = _readPreferences(ctx, listen: true);
            final slabs = TaxRulesCatalog.offeredRatesForInvoice(
              countryCodeOrName: prefs.country,
              invoiceDate: DateTime.now(),
              isExistingInvoice: true,
              existingInvoiceRate: widget.product.gstRate,
            );
            if (slabs.isEmpty) return const SizedBox.shrink();
            return Wrap(
              spacing: 8,
              runSpacing: 6,
              children: slabs.map((rate) {
                final label = rate.truncateToDouble() == rate
                    ? '${rate.toInt()}%'
                    : '$rate%';
                final isSelected =
                    (double.tryParse(_gstController.text.trim()) ?? -1) ==
                        rate;
                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _gstController.text = rate.truncateToDouble() == rate
                          ? rate.toInt().toString()
                          : rate.toString();
                    });
                  },
                );
              }).toList(),
            );
          },
        ),

        // 7. Barcode section (when enabled for eligible product)
        if (_shouldShowBarcodeSection(context)) ...[
          const SizedBox(height: 18),
          ProductBarcodeFieldSection(
            controller: _barcodeController,
            selectedType: _barcodeType,
            errorText: _barcodeError,
            isGenerating: _isGeneratingBarcode,
            onChanged: _onBarcodeChanged,
            onScanTap: _onScanBarcode,
            onGenerateTap: _onGenerateBarcode,
            onClearTap: _onClearBarcode,
          ),
        ],
      ],
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          _buildHeader(context),
          const SizedBox(height: 24),
          _buildHeroPrice(),
          const SizedBox(height: 24),
          _buildFormFields(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView(BuildContext context, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 860 : 720,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroPrice(),
                const SizedBox(height: 24),
                _buildFormFields(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
