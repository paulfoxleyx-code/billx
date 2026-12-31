import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/services/barcode_scanner_service.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../../ai_assistant/presentation/pages/ai_vision_prompt_page.dart';
import '../../data/datasources/barcode_catalog_datasource.dart';
import '../../data/datasources/catalog_json_loader.dart';
import '../../domain/entities/barcode_lookup_result.dart';
import '../../domain/entities/product_item.dart';
import '../widgets/retail_inventory_fields_section.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../cosmetics/presentation/widgets/cosmetics_product_fields_section.dart';
import '../../../business_operations/domain/entities/business_domain_models.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../../business_operations/presentation/widgets/vertical_item_fields_section.dart';
import '../../domain/services/barcode_payload_parser.dart';
import '../../domain/services/barcode_validator.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../widgets/product_barcode_field_section.dart';
import 'edit_product_page.dart';

/// Dynamic Add Product / Service page that adapts its fields, labels,
/// units, subcategories, and icons to the selected category pattern.
class AddProductPage extends StatefulWidget {
  final String? category;
  final BusinessType? businessType;
  final bool? isCustomCategory;
  final String? initialName;
  final String? initialBarcode;

  const AddProductPage({
    super.key,
    this.category,
    this.businessType,
    this.isCustomCategory,
    this.initialName,
    this.initialBarcode,
  });

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;
  late final TextEditingController _mrpController;
  late final TextEditingController _stockController;
  late final TextEditingController _lowStockThresholdController;
  late final TextEditingController _itemCodeController;
  late final TextEditingController _hsnSacController;
  late final TextEditingController _gstController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _specialistController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _shelfLocationController;
  late final TextEditingController _maxStockController;
  late final TextEditingController _initialBatchController;
  DateTime? _initialExpiryDate;
  late final TextEditingController _cosmeticsBrandController;
  late final TextEditingController _cosmeticsShadeController;
  late final TextEditingController _cosmeticsShadeHexController;
  late final TextEditingController _cosmeticsPackSizeController;
  late final TextEditingController _cosmeticsSkinTypeController;
  late final TextEditingController _cosmeticsSupplierController;
  String _cosmeticsPao = '';
  final Map<String, String> _verticalAttributes = {};
  int _verticalSyncRevision = 0;

  late final FocusNode _nameFocusNode;
  late final FocusNode _unitFocusNode;
  late final FocusNode _priceFocusNode;
  late final FocusNode _specialistFocusNode;
  late final FocusNode _stockFocusNode;
  late final FocusNode _lowStockThresholdFocusNode;
  late final FocusNode _mrpFocusNode;
  late final FocusNode _itemCodeFocusNode;
  late final FocusNode _hsnSacFocusNode;
  late final FocusNode _descriptionFocusNode;

  CategoryPattern? _pattern;
  bool _isLoadingPattern = true;
  bool _isCustomCategory = false;
  List<String> _resolvedSubcategories = const [];
  Map<String, String> _subCategoryImages = const {};

  late String _selectedUnit;
  String? _selectedSubCategory;
  late String _selectedIcon;
  int _selectedDuration = 30;
  String? _errorMessage;
  String? _selectedImagePath;
  String _mediaMode = 'photo';
  BarcodeType _barcodeType = BarcodeType.code128;
  String? _barcodeError;
  bool _isGeneratingBarcode = false;
  bool _isLookingUpBarcode = false;
  bool _scannedBarcodeConfirmed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _unitController = TextEditingController();
    _priceController = TextEditingController();
    _mrpController = TextEditingController();
    _stockController = TextEditingController();
    _lowStockThresholdController = TextEditingController(text: '5');
    _itemCodeController = TextEditingController();
    final initialPrefs = _readOnboardingPreferences(context);
    final initialCountryCode =
        TaxRulesCatalog.normalizeCountryCode(initialPrefs.country);
    final initialTaxRate =
        TaxRulesCatalog.isCustomRateCountry(initialCountryCode) &&
                initialPrefs.customTaxRate != null
            ? initialPrefs.customTaxRate!
            : TaxRulesCatalog.activeRegimeFor(
                countryCodeOrName: initialCountryCode,
              ).defaultRate;
    _hsnSacController = TextEditingController();
    _gstController = TextEditingController(
      text: initialTaxRate.truncateToDouble() == initialTaxRate
          ? initialTaxRate.toInt().toString()
          : initialTaxRate.toString(),
    );
    final initBarcode = (widget.initialBarcode ?? '').trim();
    _barcodeController = TextEditingController(text: initBarcode);
    if (initBarcode.isNotEmpty) {
      _barcodeType = BarcodeValidator.detectType(initBarcode);
      _scannedBarcodeConfirmed = true;
    }
    _specialistController = TextEditingController();
    _descriptionController = TextEditingController();
    _costPriceController = TextEditingController();
    _shelfLocationController = TextEditingController();
    _maxStockController = TextEditingController();
    _initialBatchController = TextEditingController();
    _cosmeticsBrandController = TextEditingController();
    _cosmeticsShadeController = TextEditingController();
    _cosmeticsShadeHexController = TextEditingController();
    _cosmeticsPackSizeController = TextEditingController();
    _cosmeticsSkinTypeController = TextEditingController();
    _cosmeticsSupplierController = TextEditingController();
    _priceController.addListener(_onPriceOrStockChanged);
    _stockController.addListener(_onPriceOrStockChanged);

    _nameFocusNode = FocusNode();
    _unitFocusNode = FocusNode();
    _priceFocusNode = FocusNode();
    _specialistFocusNode = FocusNode();
    _stockFocusNode = FocusNode();
    _lowStockThresholdFocusNode = FocusNode();
    _mrpFocusNode = FocusNode();
    _itemCodeFocusNode = FocusNode();
    _hsnSacFocusNode = FocusNode();
    _descriptionFocusNode = FocusNode();

    _selectedUnit = 'piece';
    _selectedIcon = '🏬';
    _mediaMode = 'photo';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pattern == null) {
      _loadCategoryPattern();
    }
  }

  Future<void> _loadCategoryPattern() async {
    final prefs = _readOnboardingPreferences(context);
    final BusinessType businessType = widget.businessType ?? prefs.businessType;
    String category = (widget.category != null && widget.category!.isNotEmpty)
        ? widget.category!
        : prefs.businessCategory;

    if (category.isEmpty) {
      category = businessType == BusinessType.services
          ? 'IT, Creative, Freelance & Web'
          : 'Grocery & Supermarket';
    }

    final isCustom = widget.isCustomCategory ??
        (prefs.isCustomCategory &&
            prefs.businessCategory.toLowerCase().trim() ==
                category.toLowerCase().trim());

    final pattern = await CatalogJsonLoader.getPatternFor(
      businessType: businessType,
      category: category,
    );

    if (!mounted) return;
    setState(() {
      _pattern = pattern;
      _isCustomCategory = isCustom;
      _resolvedSubcategories = isCustom ? const [] : pattern.subcategories;
      _subCategoryImages = const {};
      _isLoadingPattern = false;
      _selectedUnit = pattern.defaultUnit;
      _unitController.text = _selectedUnit;
      _selectedSubCategory = _resolvedSubcategories.contains(category)
          ? category
          : (_resolvedSubcategories.isNotEmpty
              ? _resolvedSubcategories.first
              : null);
      _selectedIcon = isCustom ? '' : pattern.icon;
      _mediaMode = pattern.isService ? 'icon' : 'photo';
      if (pattern.durationOptions.isNotEmpty) {
        _selectedDuration = pattern.durationOptions.first;
      }
      if (_barcodeController.text.isEmpty) {
        _barcodeType = _readBarcodeSettings(context).defaultType;
      }
    });

    // Hydrate subcategory images / custom categories non-blockingly.
    final catalogDs = InjectionContainer.catalogCategoriesDataSource;
    await catalogDs.ensureLoaded();
    if (!mounted) return;

    final subImages = <String, String>{};
    List<String> subcategories = isCustom ? const [] : pattern.subcategories;

    if (isCustom) {
      final customBundle = await catalogDs.getCustomBundle(
        businessType: businessType,
        businessCategory: prefs.businessCategory.isNotEmpty
            ? prefs.businessCategory
            : category,
      );
      if (customBundle != null && !customBundle.isEmpty) {
        final matchedCats = customBundle.categories.where(
          (c) => c.categoryName.toLowerCase() == category.toLowerCase(),
        );
        if (matchedCats.isNotEmpty) {
          final subs =
              customBundle.subcategoriesForCategory(matchedCats.first.catId);
          subcategories = subs.map((s) => s.subcategoryName).toList();
          for (final s in subs) {
            subImages[s.subcategoryName] = s.subCatImage;
          }
        } else {
          final names = <String>[];
          for (final c in customBundle.categories) {
            final subs = customBundle.subcategoriesForCategory(c.catId);
            if (subs.isEmpty) {
              names.add(c.categoryName);
              subImages[c.categoryName] = c.categoryImage;
            } else {
              for (final s in subs) {
                names.add(s.subcategoryName);
                subImages[s.subcategoryName] = s.subCatImage;
              }
            }
          }
          subcategories = names;
        }
      }
    } else {
      final businessCatName = prefs.businessCategory.isNotEmpty
          ? prefs.businessCategory
          : category;
      final bundle = catalogDs.getCuratedBundle(businessCatName, businessType) ??
          catalogDs.getCuratedBundle(category, businessType);
      if (bundle != null) {
        for (final s in bundle.subcategories) {
          subImages.putIfAbsent(s.subcategoryName, () => s.subCatImage);
        }
        for (final c in bundle.categories) {
          subImages.putIfAbsent(c.filterKey, () => c.categoryImage);
        }
      }
    }

    if (mounted) {
      setState(() {
        _resolvedSubcategories = subcategories;
        _subCategoryImages = subImages;
        if (_selectedSubCategory == null ||
            !subcategories.contains(_selectedSubCategory)) {
          _selectedSubCategory = subcategories.contains(category)
              ? category
              : (subcategories.isNotEmpty ? subcategories.first : null);
        }
      });
    }
  }

  OnboardingPreferences _readOnboardingPreferences(
    BuildContext context, {
    bool listen = false,
  }) {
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

  BarcodeSettings _readBarcodeSettings(BuildContext context, {bool listen = false}) {
    return _readOnboardingPreferences(context, listen: listen).barcodeSettings;
  }

  BusinessType _readEffectiveBusinessType(BuildContext context, {bool listen = false}) {
    if (widget.businessType != null) return widget.businessType!;
    try {
      final accState = listen
          ? context.watch<AccountBloc>().state
          : context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences.businessType;
      }
    } catch (_) {}
    return BusinessType.vendor;
  }

  bool _shouldShowBarcodeSection(BuildContext context, CategoryPattern pattern,
      {bool listen = true}) {
    final settings = _readBarcodeSettings(context, listen: listen);
    final businessType = _readEffectiveBusinessType(context, listen: listen);
    return BarcodeVisibilityHelper.shouldShowBarcodeUi(
      settings: settings,
      businessType: businessType,
      isService: pattern.isService,
      categoryHasItemCode: pattern.hasItemCode,
    );
  }

  void _onBarcodeChanged(String raw) {
    final settings = _readBarcodeSettings(context);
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
    final settings = _readBarcodeSettings(context);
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
        final prevNonce = (bloc.state as ProductsLoadedState).barcodeGenerationNonce;
        bloc.add(GenerateProductBarcodeEvent(settings: settings));
        final nextState = await bloc.stream.firstWhere(
          (s) => s is ProductsLoadedState && s.barcodeGenerationNonce > prevNonce,
        ) as ProductsLoadedState;
        generatedValue = nextState.generatedBarcodeValue ?? '';
        generatedType = nextState.generatedBarcodeType ?? settings.defaultType;
      } else {
        final res = await InjectionContainer.generateBarcodeUseCase(
          settings: settings,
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
    final settings = _readBarcodeSettings(context);
    setState(() {
      _barcodeController.clear();
      _barcodeError = null;
      _scannedBarcodeConfirmed = false;
      _barcodeType = settings.defaultType;
    });
  }

  Future<void> _onScanBarcodeTap() async {
    if (_isLookingUpBarcode) return;
    final scanned = await BarcodeScannerService.scanBarcode(
      context,
      title: 'Scan Product Barcode',
      subtitle: 'Point camera at barcode or QR to fill name & unit',
    );
    if (scanned == null || !mounted) return;

    final effectiveType = _readEffectiveBusinessType(context);
    final pattern = _pattern ??
        CategoryPattern.fallback(
          categoryName: widget.category,
          isService: effectiveType == BusinessType.services,
        );

    setState(() => _isLookingUpBarcode = true);
    final BarcodeLookupResult result;
    try {
      result = await InjectionContainer.lookupBarcodeProductUseCase(
        scanned.code,
        preferredType: scanned.type,
        availableUnits: pattern.units,
      );
    } finally {
      if (mounted) {
        setState(() => _isLookingUpBarcode = false);
      }
    }
    if (!mounted) return;

    if (result.source == BarcodeLookupSource.localInventory &&
        result.existingProduct != null) {
      await _showExistingBarcodeMatchDialog(result.existingProduct!);
      return;
    }

    _applyBarcodeLookupResult(result, pattern);
  }

  Future<void> _onScanIntoBarcodeFieldTap() async {
    final scanned = await BarcodeScannerService.scanBarcode(
      context,
      title: 'Scan Barcode Label',
      subtitle: 'Capture manufacturer barcode for this product',
    );
    if (scanned == null || !mounted) return;

    final parsed = BarcodePayloadParser.parseRaw(
      scanned.code,
      hintedType: scanned.type,
    );
    final code = parsed.barcode.trim();
    if (code.isEmpty) return;

    final validation = BarcodeValidator.validate(
      code,
      expectedType:
          parsed.barcodeType == BarcodeType.qr ? BarcodeType.qr : null,
    );
    setState(() {
      _barcodeController.text = code;
      _barcodeType = validation.detectedType ?? parsed.barcodeType;
      _barcodeError = validation.isValid ? null : validation.errorMessage;
      _scannedBarcodeConfirmed = validation.isValid;
    });
  }

  void _applyBarcodeLookupResult(
    BarcodeLookupResult result,
    CategoryPattern pattern,
  ) {
    final validation = BarcodeValidator.validate(
      result.barcode,
      expectedType:
          result.barcodeType == BarcodeType.qr ? BarcodeType.qr : null,
    );

    setState(() {
      _barcodeController.text = result.barcode;
      _barcodeType = validation.detectedType ?? result.barcodeType;
      _barcodeError = validation.isValid ? null : validation.errorMessage;
      _scannedBarcodeConfirmed = result.barcode.isNotEmpty;
      _errorMessage = null;

      if (result.suggestedName != null &&
          result.suggestedName!.trim().isNotEmpty) {
        _nameController.text = result.suggestedName!.trim();
      }
      if (result.suggestedUnit != null &&
          result.suggestedUnit!.trim().isNotEmpty) {
        _selectedUnit = result.suggestedUnit!.trim();
        _unitController.text = _selectedUnit;
      }
      if (result.suggestedPrice != null &&
          _priceController.text.trim().isEmpty) {
        final p = result.suggestedPrice!;
        _priceController.text =
            p.truncateToDouble() == p ? p.toInt().toString() : p.toStringAsFixed(2);
      }
      if (result.suggestedMrp != null && _mrpController.text.trim().isEmpty) {
        final m = result.suggestedMrp!;
        _mrpController.text =
            m.truncateToDouble() == m ? m.toInt().toString() : m.toStringAsFixed(2);
      }
      if (result.suggestedHsnSac != null &&
          _hsnSacController.text.trim().isEmpty) {
        _hsnSacController.text = result.suggestedHsnSac!.trim();
      }
      if (result.suggestedGstRate != null) {
        final g = result.suggestedGstRate!;
        _gstController.text =
            g.truncateToDouble() == g ? g.toInt().toString() : g.toString();
      }
      if (result.suggestedSubCategory != null) {
        for (final sub in _resolvedSubcategories) {
          if (sub.toLowerCase() ==
              result.suggestedSubCategory!.trim().toLowerCase()) {
            _selectedSubCategory = sub;
            break;
          }
        }
      }
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (result.hasSuggestions) {
      final filledName = result.suggestedName ?? _nameController.text.trim();
      final filledUnit = result.suggestedUnit ?? _unitController.text.trim();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Filled "$filledName" ($filledUnit) from barcode ${result.barcode}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Barcode ${result.barcode} (${_barcodeType.displayName}) attached. Enter name & unit to save.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (_nameController.text.trim().isEmpty) {
        _nameFocusNode.requestFocus();
      }
    }
  }

  Future<void> _showExistingBarcodeMatchDialog(ProductItem existing) async {
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('barcode_existing_product_dialog'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Barcode Already in Inventory',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${existing.name}" (${existing.unit}) already uses barcode ${existing.barcode ?? ''}.',
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 8),
            Text(
              'Price: ₹${existing.price.toStringAsFixed(existing.price.truncateToDouble() == existing.price ? 0 : 2)} · Stock: ${existing.stockQuantity}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('copy_details'),
            child: const Text('Fill Name & Unit Only'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop('open_existing'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Edit Existing'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (action == 'open_existing') {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EditProductPage(product: existing),
        ),
      );
      return;
    }

    if (action == 'copy_details') {
      setState(() {
        _nameController.text = existing.name;
        _selectedUnit = existing.unit;
        _unitController.text = existing.unit;
        if (_priceController.text.trim().isEmpty) {
          _priceController.text =
              existing.price.truncateToDouble() == existing.price
                  ? existing.price.toInt().toString()
                  : existing.price.toStringAsFixed(2);
        }
        if (existing.mrp != null && _mrpController.text.trim().isEmpty) {
          _mrpController.text = existing.mrp!.truncateToDouble() == existing.mrp!
              ? existing.mrp!.toInt().toString()
              : existing.mrp!.toStringAsFixed(2);
        }
        if ((existing.hsnSac ?? '').isNotEmpty &&
            _hsnSacController.text.trim().isEmpty) {
          _hsnSacController.text = existing.hsnSac!;
        }
        _barcodeController.clear();
        _barcodeError = null;
        _scannedBarcodeConfirmed = false;
      });
    }
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    _unitFocusNode.dispose();
    _priceFocusNode.dispose();
    _specialistFocusNode.dispose();
    _stockFocusNode.dispose();
    _lowStockThresholdFocusNode.dispose();
    _mrpFocusNode.dispose();
    _itemCodeFocusNode.dispose();
    _hsnSacFocusNode.dispose();
    _descriptionFocusNode.dispose();

    _nameController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _mrpController.dispose();
    _stockController.dispose();
    _lowStockThresholdController.dispose();
    _itemCodeController.dispose();
    _hsnSacController.dispose();
    _gstController.dispose();
    _barcodeController.dispose();
    _specialistController.dispose();
    _descriptionController.dispose();
    _costPriceController.dispose();
    _shelfLocationController.dispose();
    _maxStockController.dispose();
    _initialBatchController.dispose();
    _cosmeticsBrandController.dispose();
    _cosmeticsShadeController.dispose();
    _cosmeticsShadeHexController.dispose();
    _cosmeticsPackSizeController.dispose();
    _cosmeticsSkinTypeController.dispose();
    _cosmeticsSupplierController.dispose();
    super.dispose();
  }

  void _onPriceOrStockChanged() {
    if (mounted) setState(() {});
  }

  void _selectUnit(String unit) {
    setState(() {
      _selectedUnit = unit;
      _unitController.text = unit;
    });
  }

  Future<void> _takePhoto() async {
    try {
      final file = await ImagePickerService.takePhotoWithCamera(context);
      if (file != null && mounted) {
        setState(() {
          _selectedImagePath = file.path;
          _mediaMode = 'photo';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open camera: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final file = await ImagePickerService.pickImageFromGallery(context);
      if (file != null && mounted) {
        setState(() {
          _selectedImagePath = file.path;
          _mediaMode = 'photo';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open gallery: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _save({required bool addAnother}) async {
    if (_isSaving) return;
    _isSaving = true;
    try {
      final effectiveType = _readEffectiveBusinessType(context);
      final barcodeSettings = _readBarcodeSettings(context);
      final prefs = _readOnboardingPreferences(context);

      final pattern = _pattern ??
          CategoryPattern.fallback(
            categoryName: widget.category,
            isService: effectiveType == BusinessType.services,
          );

      final name = _nameController.text.trim();
      final price = double.tryParse(_priceController.text.trim());
      final mrpText = _mrpController.text.trim();
      final mrp = mrpText.isNotEmpty ? double.tryParse(mrpText) : null;

      final effectiveCaps = resolveInventoryCapabilities(
        context,
        fallbackBusinessType: effectiveType,
        fallbackCategory: pattern.categoryName,
        isServiceItem: pattern.isService,
        listen: false,
      );

      final stockText = _stockController.text.trim();
      final stockMilli = pattern.hasStock
          ? (stockText.isEmpty
              ? 0
              : QuantityFormatter.tryParseMilli(
                  stockText,
                  allowFractional: effectiveCaps.allowFractionalQuantities,
                ))
          : 0;
      final thresholdText = _lowStockThresholdController.text.trim();
      final thresholdMilli = pattern.hasStock
          ? (thresholdText.isEmpty
              ? 5 * QuantityFormatter.scale
              : QuantityFormatter.tryParseMilli(
                  thresholdText,
                  allowFractional: effectiveCaps.allowFractionalQuantities,
                ))
          : 5 * QuantityFormatter.scale;

      final costText = _costPriceController.text.trim();
      final costPrice = costText.isNotEmpty ? double.tryParse(costText) : null;
      if (effectiveCaps.trackCostAndMargin &&
          costText.isNotEmpty &&
          (costPrice == null || costPrice < 0)) {
        setState(() => _errorMessage = 'Please enter a valid cost price');
        return;
      }

      final shelfText = _shelfLocationController.text.trim();
      final maxText = _maxStockController.text.trim();
      final maxStockLevel = maxText.isNotEmpty ? int.tryParse(maxText) : null;
      if (effectiveCaps.enableCycleCountAndShelfLocation &&
          pattern.hasStock &&
          !pattern.isService &&
          maxText.isNotEmpty &&
          (maxStockLevel == null || maxStockLevel < 0)) {
        setState(() => _errorMessage = 'Please enter a valid max stock level');
        return;
      }

      if (name.isEmpty) {
        setState(() =>
            _errorMessage = 'Please enter ${pattern.nameLabel.toLowerCase()}');
        return;
      }

      if (price == null || price < 0) {
        setState(() => _errorMessage = 'Please enter a valid price');
        return;
      }

      if (pattern.hasStock && (stockMilli == null || stockMilli < 0)) {
        setState(() => _errorMessage = 'Please enter a valid stock quantity');
        return;
      }

      if (pattern.hasStock &&
          (thresholdMilli == null || thresholdMilli < 0)) {
        setState(
          () => _errorMessage = 'Please enter a valid low-stock threshold',
        );
        return;
      }

      String? finalBarcode;
      String? finalBarcodeType;
      final showBarcode = BarcodeVisibilityHelper.shouldShowBarcodeUi(
        settings: barcodeSettings,
        businessType: effectiveType,
        isService: pattern.isService,
        categoryHasItemCode: pattern.hasItemCode,
      );

      final typedBarcode = _barcodeController.text.trim();
      final shouldPersistBarcode = !pattern.isService &&
          pattern.hasItemCode &&
          (showBarcode || (_scannedBarcodeConfirmed && typedBarcode.isNotEmpty));

      if (shouldPersistBarcode) {
        if (typedBarcode.isNotEmpty) {
          final validation = BarcodeValidator.validate(
            typedBarcode,
            expectedType: _barcodeType == BarcodeType.qr ? BarcodeType.qr : null,
          );
          if (!validation.isValid) {
            setState(() => _barcodeError = validation.errorMessage);
            return;
          }
          final resolvedType =
              validation.detectedType ?? BarcodeValidator.detectType(typedBarcode);
          final conflict = await InjectionContainer.productsRepository
              .findActiveByBarcode(typedBarcode);
          if (conflict != null) {
            if (!mounted) return;
            setState(
              () => _barcodeError = 'Already used by ${conflict.name}',
            );
            return;
          }
          finalBarcode = typedBarcode;
          finalBarcodeType = resolvedType.storageKey;
        } else if (showBarcode && barcodeSettings.autoGenerateOnNewProduct) {
          final generated = await InjectionContainer.generateBarcodeUseCase(
            settings: barcodeSettings,
          );
          finalBarcode = generated.value;
          finalBarcodeType = generated.type.storageKey;
        }
      }

      if (!mounted) return;

      final parsedGst = double.tryParse(_gstController.text.trim());
      final effectiveTaxRate = (parsedGst ?? 18.0).clamp(0.0, 100.0);
      final trimmedHsnSac = _hsnSacController.text.trim();
      final effectiveUnit = _unitController.text.trim().isNotEmpty
          ? _unitController.text.trim()
          : _selectedUnit;

      final product = ProductItem(
        id: 'prod_${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        price: price,
        costPrice: effectiveCaps.trackCostAndMargin ? costPrice : null,
        mrp: mrp,
        unit: effectiveUnit,
        stockQuantity: QuantityFormatter.toLegacyInt(
          stockMilli ?? 0,
          minimumOneIfPositive: true,
        ),
        stockMilli: stockMilli ?? 0,
        lowStockThreshold: QuantityFormatter.toLegacyInt(
          thresholdMilli ?? (5 * QuantityFormatter.scale),
        ),
        lowStockThresholdMilli: thresholdMilli ?? (5 * QuantityFormatter.scale),
        maxStockLevel: effectiveCaps.enableCycleCountAndShelfLocation &&
                pattern.hasStock &&
                !pattern.isService
            ? maxStockLevel
            : null,
        shelfLocation: effectiveCaps.enableCycleCountAndShelfLocation &&
                pattern.hasStock &&
                !pattern.isService &&
                shelfText.isNotEmpty
            ? shelfText
            : null,
        category: pattern.categoryName,
        subCategory: _selectedSubCategory,
        gstRate: effectiveTaxRate,
        hsnSac: trimmedHsnSac.isNotEmpty ? trimmedHsnSac : null,
        isService: pattern.isService,
        durationMinutes: pattern.hasDuration ? _selectedDuration : null,
        specialist:
            pattern.hasSpecialist ? _specialistController.text.trim() : null,
        itemCode: pattern.hasItemCode ? _itemCodeController.text.trim() : null,
        barcode: finalBarcode,
        barcodeType: finalBarcodeType,
        iconEmoji: _selectedIcon.trim().isNotEmpty ? _selectedIcon.trim() : null,
        imagePath: _selectedImagePath,
        description: _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : null,
      );

      final trackBatchOnAdd = effectiveCaps.trackInventory &&
          effectiveCaps.trackExpiryAndBatches &&
          !pattern.isService &&
          (stockMilli ?? 0) > 0;
      context.read<ProductsBloc>().add(
            AddProductEvent(
              product,
              initialBatchNumber: trackBatchOnAdd &&
                      _initialBatchController.text.trim().isNotEmpty
                  ? _initialBatchController.text.trim()
                  : null,
              initialExpiryDate: trackBatchOnAdd ? _initialExpiryDate : null,
            ),
          );

      final isCosmetics = !pattern.isService &&
          effectiveType != BusinessType.services &&
          (CosmeticsFeatureGate.isActiveForPrefs(prefs) ||
              CosmeticsFeatureGate.isCosmeticsBusiness(
                businessType: effectiveType,
                category: pattern.categoryName,
              ));
      final verticalSpec = BusinessVerticalCatalog.resolve(
        businessType: pattern.isService ? BusinessType.services : effectiveType,
        category: prefs.businessCategory.trim().isNotEmpty
            ? prefs.businessCategory
            : pattern.categoryName,
        isCustomCategory: prefs.isCustomCategory,
      );
      if (isCosmetics) {
        final cosmeticsMeta = CosmeticsProductMeta(
          productId: product.id,
          brand: _cosmeticsBrandController.text.trim(),
          shadeName: _cosmeticsShadeController.text.trim(),
          shadeHex: _cosmeticsShadeHexController.text.trim(),
          packSize: _cosmeticsPackSizeController.text.trim(),
          skinOrHairType: _cosmeticsSkinTypeController.text.trim(),
          paoMonths: _cosmeticsPao.trim(),
          supplierName: _cosmeticsSupplierController.text.trim(),
        );
        if (cosmeticsMeta.hasAnyAttribute) {
          await InjectionContainer.cosmeticsMetadataStore.saveProductMeta(
            cosmeticsMeta,
          );
        }
      } else if (!verticalSpec.usesSpecializedCosmeticsModule &&
          verticalSpec.itemFields.isNotEmpty) {
        final cleanAttrs = <String, String>{};
        for (final entry in _verticalAttributes.entries) {
          final v = entry.value.trim();
          if (v.isNotEmpty) cleanAttrs[entry.key] = v;
        }
        if (cleanAttrs.isNotEmpty) {
          await InjectionContainer.businessOperationsStore.saveProductSpecs(
            VerticalProductSpecs(
              productId: product.id,
              verticalKey: verticalSpec.key,
              attributes: cleanAttrs,
              updatedAt: DateTime.now(),
            ),
          );
        }
      }

      if (finalBarcode != null && finalBarcode.isNotEmpty) {
        await InjectionContainer.barcodeCatalogDataSource.learnBarcode(
          BarcodeCatalogEntry(
            barcode: finalBarcode,
            productName: name,
            unit: effectiveUnit,
            price: price,
            mrp: mrp,
            gstRate: effectiveTaxRate,
            hsnSac: trimmedHsnSac.isNotEmpty ? trimmedHsnSac : null,
            subCategory: _selectedSubCategory,
          ),
        );
      }

      InjectionContainer.notificationManager.notifyProductAdded(
        productName: name,
        price: price,
      );

      if (prefs.lowStockAlertsEnabled &&
          pattern.hasStock &&
          (stockMilli ?? 0) <=
              (thresholdMilli ?? (5 * QuantityFormatter.scale))) {
        InjectionContainer.notificationManager.notifyLowStock(
          productName: name,
          remainingStock: product.stockQuantity,
          productId: product.id.hashCode,
        );
      }

      if (!mounted) return;
      if (addAnother) {
        _nameController.clear();
        _priceController.clear();
        _mrpController.clear();
        _stockController.clear();
        _lowStockThresholdController.text = '5';
        _itemCodeController.clear();
        _hsnSacController.clear();
        _barcodeController.clear();
        _specialistController.clear();
        _descriptionController.clear();
        _costPriceController.clear();
        _shelfLocationController.clear();
        _maxStockController.clear();
        _initialBatchController.clear();
        _cosmeticsBrandController.clear();
        _cosmeticsShadeController.clear();
        _cosmeticsShadeHexController.clear();
        _cosmeticsPackSizeController.clear();
        _cosmeticsSkinTypeController.clear();
        _cosmeticsSupplierController.clear();
        _verticalAttributes.clear();
        setState(() {
          _initialExpiryDate = null;
          _cosmeticsPao = '';
          _verticalSyncRevision++;
          _selectedImagePath = null;
          _errorMessage = null;
          _barcodeError = null;
          _scannedBarcodeConfirmed = false;
          _barcodeType = barcodeSettings.defaultType;
        });
      } else {
        Navigator.of(context).maybePop(product);
      }
    } finally {
      _isSaving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;
    final pattern = _pattern;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () =>
            _save(addAnother: false),
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () =>
            _save(addAnother: false),
        const SingleActivator(LogicalKeyboardKey.enter, control: true, shift: true):
            () => _save(addAnother: true),
        const SingleActivator(LogicalKeyboardKey.enter, meta: true, shift: true):
            () => _save(addAnother: true),
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: isDesktopTablet
            ? CommonAppBar(
                title: pattern?.isService == true ? 'Add Service' : 'Add Product',
                subtitle: pattern != null
                    ? (_isCustomCategory
                        ? 'Adding to ${pattern.categoryName}'
                        : 'Adding to ${pattern.icon} ${pattern.categoryName}')
                    : 'Catalogue item & pricing',
                showBackButton: true,
                backgroundColor: AppColors.background,
                actions: (pattern != null && !_isCustomCategory)
                    ? [
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: pattern.isService
                                    ? const Color(0xFFF3E8FF)
                                    : const Color(0xFFE2E8F0),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                pattern.icon,
                                style: const TextStyle(fontSize: 20),
                              ),
                            ),
                          ),
                        ),
                      ]
                    : null,
              )
            : null,
        body: SafeArea(
          top: !isDesktopTablet,
          child: _isLoadingPattern
              ? const Center(child: CircularProgressIndicator())
              : ResponsiveLayout(
                  mobile: (context) => _buildMobile(context),
                  tablet: (context) => _buildTabletDesktop(context, isDesktop: false),
                  desktop: (context) => _buildTabletDesktop(context, isDesktop: true),
                ),
        ),
        bottomNavigationBar: _buildBottomBar(),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final pattern = _pattern!;
    final title = pattern.isService ? 'Add Service' : 'Add Product';
    final subtitle = _isCustomCategory
        ? 'Adding to ${pattern.categoryName}'
        : 'Adding to ${pattern.icon} ${pattern.categoryName}';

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
                title,
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.greetingSubtitle.copyWith(
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (!_isCustomCategory)
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: pattern.isService
                  ? const Color(0xFFF3E8FF)
                  : const Color(0xFFE2E8F0),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              pattern.icon,
              style: const TextStyle(fontSize: 22),
            ),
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
          _buildCategoryBadge(),
          const SizedBox(height: 16),
          _buildForm(),
        ],
      ),
    );
  }

  Widget _buildTabletDesktop(BuildContext context, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCategoryBadge(),
              const SizedBox(height: 16),
              _buildForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryBadge() {
    final pattern = _pattern!;
    final isService = pattern.isService;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isService ? const Color(0xFFFAF5FF) : const Color(0xFFF0F5FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isService ? const Color(0xFFDDD6FE) : const Color(0xFFBFDBFE),
        ),
      ),
      child: Row(
        children: [
          if (!_isCustomCategory) ...[
            Text(pattern.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pattern.categoryName,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isService
                        ? const Color(0xFF6B21A8)
                        : const Color(0xFF0F3E99),
                  ),
                ),
                Text(
                  isService
                      ? 'Service Pattern • Duration & Appointments'
                      : 'Inventory Pattern • Stock & Unit Pricing',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final pattern = _pattern!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(10),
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
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 1. Core Details Section
        _section(
          title: 'Required details',
          subtitle: pattern.isService
              ? 'Tailored service configuration for ${pattern.categoryName}'
              : 'Fast setup for local vendors',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!pattern.isService) ...[
                if (FeatureFlags.enableAiAssistant) _aiVisionButton(),
                _barcodeButton(),
                const SizedBox(height: 16),
              ],

              // Name Field (customized placeholder & label per category)
              _field(
                pattern.isService ? pattern.nameLabel : 'Product name',
                pattern.namePlaceholder,
                _nameController,
                focusNode: _nameFocusNode,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _unitFocusNode.requestFocus(),
              ),
              const SizedBox(height: 16),

              // Unit Text Field & Chips
              _field(
                'Unit',
                pattern.defaultUnit,
                _unitController,
                focusNode: _unitFocusNode,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _priceFocusNode.requestFocus(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: pattern.units.map((unit) => _unitChip(unit)).toList(),
              ),
              const SizedBox(height: 16),

              // Pricing Field
              _field(
                pattern.isService ? pattern.priceLabel : 'Final selling price',
                pattern.pricePlaceholder,
                _priceController,
                focusNode: _priceFocusNode,
                numeric: true,
                prefix: '₹ ',
                textInputAction: TextInputAction.next,
                onSubmitted: (_) {
                  if (pattern.hasSpecialist) {
                    _specialistFocusNode.requestFocus();
                  } else if (pattern.hasStock) {
                    _stockFocusNode.requestFocus();
                  } else if (pattern.hasMrp) {
                    _mrpFocusNode.requestFocus();
                  } else if (pattern.hasItemCode) {
                    _itemCodeFocusNode.requestFocus();
                  } else {
                    _descriptionFocusNode.requestFocus();
                  }
                },
              ),

              // Duration chips for Service categories
              if (pattern.hasDuration) ...[
                const SizedBox(height: 18),
                Text(pattern.durationLabel, style: AppTextStyles.cardTitle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: pattern.durationOptions.map((mins) {
                    final isSel = _selectedDuration == mins;
                    return ChoiceChip(
                      label: Text('$mins mins'),
                      selected: isSel,
                      onSelected: (_) {
                        setState(() => _selectedDuration = mins);
                      },
                      selectedColor: const Color(0xFFF3E8FF),
                      backgroundColor: AppColors.searchBarBg,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        color: isSel
                            ? const Color(0xFF6B21A8)
                            : AppColors.textSecondary,
                      ),
                      side: BorderSide(
                        color: isSel
                            ? const Color(0xFF7C3AED)
                            : Colors.transparent,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }).toList(),
                ),
              ],

              // Specialist field for Service categories
              if (pattern.hasSpecialist) ...[
                const SizedBox(height: 16),
                _field(
                  pattern.specialistLabel,
                  pattern.specialistPlaceholder,
                  _specialistController,
                  focusNode: _specialistFocusNode,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) {
                    if (pattern.hasItemCode) {
                      _itemCodeFocusNode.requestFocus();
                    } else {
                      _descriptionFocusNode.requestFocus();
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Advanced Details Section
        _section(
          title: 'Advanced details',
          optional: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stock & low-stock threshold fields for inventory categories
              if (pattern.hasStock) ...[
                _field(
                  'Opening stock',
                  '0',
                  _stockController,
                  fieldKey: const ValueKey('add_product_opening_stock'),
                  focusNode: _stockFocusNode,
                  numeric: true,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _lowStockThresholdFocusNode.requestFocus(),
                ),
                const SizedBox(height: 16),
                _field(
                  'Low-stock alert threshold',
                  '5',
                  _lowStockThresholdController,
                  fieldKey: const ValueKey('add_product_low_stock_threshold'),
                  focusNode: _lowStockThresholdFocusNode,
                  numeric: true,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) {
                    if (pattern.hasMrp) {
                      _mrpFocusNode.requestFocus();
                    } else if (pattern.hasItemCode) {
                      _itemCodeFocusNode.requestFocus();
                    } else {
                      _descriptionFocusNode.requestFocus();
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],

              // MRP field (if category has MRP)
              if (pattern.hasMrp) ...[
                _field(
                  pattern.mrpLabel,
                  '0.00',
                  _mrpController,
                  focusNode: _mrpFocusNode,
                  numeric: true,
                  prefix: '₹ ',
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) {
                    if (pattern.hasItemCode) {
                      _itemCodeFocusNode.requestFocus();
                    } else {
                      _descriptionFocusNode.requestFocus();
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Subcategory selection
              if (_resolvedSubcategories.isNotEmpty) ...[
                Text('Subcategory', style: AppTextStyles.cardTitle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _resolvedSubcategories.map((sub) {
                    final isSel = _selectedSubCategory == sub;
                    final subImg = _subCategoryImages[sub] ?? '';
                    return ChoiceChip(
                      avatar: CategoryVisualWidget.hasVisual(subImg)
                          ? CategoryVisualWidget(
                              imageSource: subImg,
                              size: 18,
                              emojiSize: 14,
                              borderRadius: 4,
                            )
                          : null,
                      label: Text(sub),
                      selected: isSel,
                      onSelected: (_) {
                        setState(() => _selectedSubCategory = sub);
                      },
                      selectedColor: const Color(0xFFEFF6FF),
                      backgroundColor: AppColors.searchBarBg,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        color: isSel
                            ? const Color(0xFF0F3E99)
                            : AppColors.textSecondary,
                      ),
                      side: BorderSide(
                        color: isSel
                            ? const Color(0xFF0F3E99)
                            : Colors.transparent,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              // Visual Media selection (Photo / Live Camera / Icon Badge)
              _buildVisualMediaSection(pattern),

              // Item Code (if applicable)
              if (pattern.hasItemCode) ...[
                _field(
                  pattern.itemCodeLabel,
                  'e.g. BAR-101, SKU',
                  _itemCodeController,
                  focusNode: _itemCodeFocusNode,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _hsnSacFocusNode.requestFocus(),
                ),
                const SizedBox(height: 16),
              ],

              // Retail cost/margin, shelf/par & opening batch fields (category-tailored)
              Builder(
                builder: (ctx) {
                  final caps = resolveInventoryCapabilities(
                    ctx,
                    fallbackBusinessType: _readEffectiveBusinessType(ctx, listen: true),
                    fallbackCategory: pattern.categoryName,
                    isServiceItem: pattern.isService,
                    listen: true,
                  );
                  final openingMilli = QuantityFormatter.tryParseMilli(
                        _stockController.text.trim(),
                        allowFractional: true,
                      ) ??
                      0;
                  return RetailInventoryFieldsSection(
                    capabilities: caps,
                    isService: pattern.isService,
                    costPriceController: _costPriceController,
                    sellingPrice:
                        double.tryParse(_priceController.text.trim()),
                    shelfLocationController: _shelfLocationController,
                    maxStockController: _maxStockController,
                    batchNumberController: _initialBatchController,
                    expiryDate: _initialExpiryDate,
                    showInitialBatchFields: pattern.hasStock,
                    hasPositiveOpeningStock: openingMilli > 0,
                    onPickExpiryDate: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: _initialExpiryDate ??
                            now.add(const Duration(days: 30)),
                        firstDate: now.subtract(const Duration(days: 365)),
                        lastDate: now.add(const Duration(days: 3650)),
                      );
                      if (picked != null && mounted) {
                        setState(() => _initialExpiryDate = picked);
                      }
                    },
                    onClearExpiryDate: () =>
                        setState(() => _initialExpiryDate = null),
                    onChanged: () => setState(() {}),
                  );
                },
              ),

              Builder(
                builder: (ctx) {
                  final prefs = _readOnboardingPreferences(ctx, listen: true);
                  final effectiveType = _readEffectiveBusinessType(
                    ctx,
                    listen: true,
                  );
                  final isCosmetics = !pattern.isService &&
                      effectiveType != BusinessType.services &&
                      (CosmeticsFeatureGate.isActiveForPrefs(prefs) ||
                          CosmeticsFeatureGate.isCosmeticsBusiness(
                            businessType: effectiveType,
                            category: pattern.categoryName,
                          ));
                  if (isCosmetics) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: CosmeticsProductFieldsSection(
                        brandController: _cosmeticsBrandController,
                        shadeNameController: _cosmeticsShadeController,
                        shadeHexController: _cosmeticsShadeHexController,
                        packSizeController: _cosmeticsPackSizeController,
                        skinOrHairTypeController: _cosmeticsSkinTypeController,
                        supplierController: _cosmeticsSupplierController,
                        selectedPaoMonths: _cosmeticsPao,
                        onPaoSelected: (pao) =>
                            setState(() => _cosmeticsPao = pao),
                        onChanged: () => setState(() {}),
                      ),
                    );
                  }
                  final verticalSpec = BusinessVerticalCatalog.resolve(
                    businessType: pattern.isService
                        ? BusinessType.services
                        : effectiveType,
                    category: prefs.businessCategory.trim().isNotEmpty
                        ? prefs.businessCategory
                        : pattern.categoryName,
                    isCustomCategory: prefs.isCustomCategory,
                  );
                  if (verticalSpec.usesSpecializedCosmeticsModule ||
                      verticalSpec.itemFields.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: VerticalItemFieldsSection(
                      spec: verticalSpec,
                      values: _verticalAttributes,
                      syncRevision: _verticalSyncRevision,
                      onChanged: (key, val) {
                        setState(() => _verticalAttributes[key] = val);
                      },
                    ),
                  );
                },
              ),

              // HSN / SAC Code + Versioned Tax Slab / Rate
              _buildTaxAndHsnSection(context, pattern),
              const SizedBox(height: 16),

              // Barcode section (setting ON, non-service product, category hasItemCode)
              if (_shouldShowBarcodeSection(context, pattern)) ...[
                ProductBarcodeFieldSection(
                  controller: _barcodeController,
                  selectedType: _barcodeType,
                  errorText: _barcodeError,
                  isGenerating: _isGeneratingBarcode,
                  onChanged: _onBarcodeChanged,
                  onScanTap: _onScanIntoBarcodeFieldTap,
                  onGenerateTap: _onGenerateBarcode,
                  onClearTap: _onClearBarcode,
                ),
                const SizedBox(height: 16),
              ],

              // Description
              _field(
                'Description / Details',
                pattern.descriptionPlaceholder,
                _descriptionController,
                focusNode: _descriptionFocusNode,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(addAnother: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildTaxAndHsnSection(BuildContext context, CategoryPattern pattern) {
    final prefs = _readOnboardingPreferences(context, listen: true);
    final countryCode = TaxRulesCatalog.normalizeCountryCode(prefs.country);
    final isCustomRate = TaxRulesCatalog.isCustomRateCountry(countryCode);
    final slabs = TaxRulesCatalog.offeredRatesForInvoice(
      countryCodeOrName: countryCode,
      invoiceDate: DateTime.now(),
    );
    final hsnLabel = pattern.isService ? 'SAC Code (Optional)' : 'HSN Code (Optional)';
    final currentRate = double.tryParse(_gstController.text.trim()) ?? -1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          hsnLabel,
          pattern.isService ? 'e.g. 998314' : 'e.g. 847130',
          _hsnSacController,
          focusNode: _hsnSacFocusNode,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _descriptionFocusNode.requestFocus(),
        ),
        const SizedBox(height: 16),
        if (!isCustomRate && slabs.isNotEmpty) ...[
          Text(
            countryCode == 'IN' ? 'GST Rate Slab (%)' : 'Tax Rate (%)',
            style: AppTextStyles.cardTitle,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: slabs.map((rate) {
              final selected = (currentRate - rate).abs() < 0.001;
              final label = rate.truncateToDouble() == rate
                  ? '${rate.toInt()}%'
                  : '$rate%';
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _gstController.text = rate.truncateToDouble() == rate
                        ? rate.toInt().toString()
                        : rate.toString();
                  });
                },
                selectedColor: const Color(0xFFEFF6FF),
                backgroundColor: AppColors.searchBarBg,
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF0F3E99)
                      : AppColors.textSecondary,
                ),
                side: BorderSide(
                  color: selected
                      ? const Color(0xFF0F3E99)
                      : Colors.transparent,
                ),
              );
            }).toList(),
          ),
        ] else ...[
          _field(
            'Tax Rate (%)',
            prefs.customTaxRate?.toString() ?? '0.0',
            _gstController,
            numeric: true,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _descriptionFocusNode.requestFocus(),
          ),
        ],
      ],
    );
  }

  Widget _buildVisualMediaSection(CategoryPattern pattern) {
    final hasImage = _selectedImagePath != null && File(_selectedImagePath!).existsSync();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                pattern.isService ? 'Service Visual (Icon / Photo)' : 'Product Visual (Photo / Icon)',
                style: AppTextStyles.cardTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasImage)
              InkWell(
                onTap: () => setState(() => _selectedImagePath = null),
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'Remove Photo',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.statusOverdueText,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // 2-Option Segmented Tab [ 📷 Photo ]  [ 🎨 Icon ]
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _mediaMode = 'photo'),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _mediaMode == 'photo' ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: _mediaMode == 'photo'
                          ? const [BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1))]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 16,
                          color: _mediaMode == 'photo' ? AppColors.primaryBlue : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Photo',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: _mediaMode == 'photo' ? FontWeight.w700 : FontWeight.w500,
                              color: _mediaMode == 'photo' ? AppColors.primaryBlue : const Color(0xFF64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasImage) ...[
                          const SizedBox(width: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _mediaMode = 'icon'),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _mediaMode == 'icon' ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: _mediaMode == 'icon'
                          ? const [BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1))]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.category_outlined,
                          size: 16,
                          color: _mediaMode == 'icon' ? AppColors.primaryBlue : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Icon',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: _mediaMode == 'icon' ? FontWeight.w700 : FontWeight.w500,
                              color: _mediaMode == 'icon' ? AppColors.primaryBlue : const Color(0xFF64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Photo Mode Body
        if (_mediaMode == 'photo') ...[
          if (hasImage) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(_selectedImagePath!),
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Photo Attached',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Will be displayed on bill receipts and catalog items.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _takePhoto,
                              icon: const Icon(Icons.camera_alt_outlined, size: 14),
                              label: const Text('Retake', style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryBlue,
                                side: const BorderSide(color: AppColors.primaryBlue),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _pickFromGallery,
                              icon: const Icon(Icons.photo_library_outlined, size: 14),
                              label: const Text('Gallery', style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFCBD5E1),
                ),
              ),
              child: Column(
                children: [
                  const Icon(Icons.add_a_photo_outlined, size: 36, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 8),
                  Text(
                    pattern.isService ? 'Upload Service Mockup / Portfolio Photo' : 'Upload Product or Furniture Photo',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Clear photos help customers easily identify items in billing and receipts.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _takePhoto,
                        icon: const Icon(Icons.camera_alt_rounded, size: 16),
                        label: const Text('Take Live Photo', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickFromGallery,
                        icon: const Icon(Icons.photo_library_outlined, size: 16),
                        label: const Text('Gallery', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF334155),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],

        // Icon Mode Body
        if (_mediaMode == 'icon') ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: _selectedIcon.trim().isNotEmpty
                          ? Text(
                              _selectedIcon,
                              style: const TextStyle(fontSize: 24),
                            )
                          : const Icon(
                              Icons.hide_image_outlined,
                              size: 20,
                              color: Color(0xFF94A3B8),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Active Selected Icon',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pattern.isService
                                ? 'Pick a service badge from below to identify this deliverable.'
                                : 'Pick an item emoji/badge to represent this product.',
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: (pattern.suggestedIcons.isNotEmpty
                          ? pattern.suggestedIcons
                          : (pattern.isService
                              ? const ['💻', '🌐', '📱', '🎨', '🚀', '🔒', '⚙️', '📊']
                              : const ['🛋️', '🪑', '🚪', '🏬', '📦', '🏷️', '🛒', '🧾']))
                      .map((emoji) {
                    final isSel = _selectedIcon == emoji;
                    return InkWell(
                      onTap: () => setState(() => _selectedIcon = emoji),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFFE2EBF8) : AppColors.searchBarBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSel ? const Color(0xFF0F3E99) : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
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
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
              ),
              if (optional)
                Text(
                  'Optional',
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
            ),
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
      height: 48,
      margin: const EdgeInsets.only(bottom: 12),
      child: TextButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const AiVisionPromptPage())),
        icon: const Icon(Icons.auto_awesome, color: Color(0xFFD97706), size: 20),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Auto-fill with AI Vision (Photo / Prompt)',
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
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
    final scannedCode = _barcodeController.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: TextButton.icon(
            key: const ValueKey('scan_barcode_fill_btn'),
            onPressed: _isLookingUpBarcode ? null : _onScanBarcodeTap,
            icon: _isLookingUpBarcode
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryBlue,
                    ),
                  )
                : const Icon(
                    Icons.crop_free,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
            label: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _isLookingUpBarcode
                    ? 'Looking up barcode...'
                    : 'Scan barcode to fill name and unit',
                style: AppTextStyles.cardTitle.copyWith(fontSize: 13.5),
              ),
            ),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.searchBarBg,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
          ),
        ),
        if (_scannedBarcodeConfirmed && scannedCode.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            key: const ValueKey('scanned_barcode_badge'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _barcodeError != null
                    ? Colors.red.shade300
                    : const Color(0xFFBFDBFE),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.qr_code_2_rounded,
                  size: 18,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$scannedCode (${_barcodeType.displayName})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
                InkWell(
                  key: const ValueKey('clear_scanned_barcode_badge_btn'),
                  onTap: _onClearBarcode,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    Key? fieldKey,
    bool numeric = false,
    String? prefix,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle.copyWith(
              color: const Color(0xFF94A3B8),
              fontSize: 14,
            ),
            prefixText: prefix,
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _unitChip(String unit) {
    final displayLabel = (unit.toLowerCase() == 'piece')
        ? 'Piece'
        : (unit.length > 1 ? '${unit[0].toUpperCase()}${unit.substring(1)}' : unit);
    final selected = unit.toLowerCase() == _selectedUnit.toLowerCase();
    return ChoiceChip(
      label: Text(displayLabel),
      selected: selected,
      onSelected: (_) => _selectUnit(displayLabel),
      selectedColor: const Color(0xFFE2EBF8),
      backgroundColor: AppColors.searchBarBg,
      labelStyle: AppTextStyles.cardTitle.copyWith(
        color: selected ? const Color(0xFF0F3E99) : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
      side: BorderSide(
        color: selected ? const Color(0xFF0F3E99) : Colors.transparent,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildBottomBar() {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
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
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () => _save(addAnother: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                  child: Text(
                    'Save & Start Sale',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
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
