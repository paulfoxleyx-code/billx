import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/catalog_category_models.dart';

/// Modal sheet allowing merchants with a custom ("Other") business type to
/// organise their own Categories & Subcategories (with optional icons/photos)
/// without exposing technical JSON or import schemas.
class CustomCategoriesSheet extends StatefulWidget {
  final BusinessType businessType;
  final String businessCategory;
  final BusinessCatalogBundle? initialBundle;

  const CustomCategoriesSheet({
    super.key,
    required this.businessType,
    required this.businessCategory,
    this.initialBundle,
  });

  static Future<BusinessCatalogBundle?> show(
    BuildContext context, {
    required BusinessType businessType,
    required String businessCategory,
    BusinessCatalogBundle? initialBundle,
  }) {
    return showModalBottomSheet<BusinessCatalogBundle>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => CustomCategoriesSheet(
        businessType: businessType,
        businessCategory: businessCategory,
        initialBundle: initialBundle,
      ),
    );
  }

  @override
  State<CustomCategoriesSheet> createState() => _CustomCategoriesSheetState();
}

class _CustomCategoriesSheetState extends State<CustomCategoriesSheet> {
  late List<CatalogCategoryModel> _categories;
  late List<CatalogSubCategoryModel> _subcategories;

  final TextEditingController _catNameController = TextEditingController();
  final TextEditingController _subNameController = TextEditingController();

  String _catImage = '';
  String _subImage = '';
  int? _selectedParentCatId;
  String? _statusError;
  String? _statusSuccess;

  @override
  void initState() {
    super.initState();
    _categories = List.of(widget.initialBundle?.categories ?? const []);
    _subcategories = List.of(widget.initialBundle?.subcategories ?? const []);
    if (_categories.isNotEmpty) {
      _selectedParentCatId = _categories.first.catId;
    }
  }

  @override
  void dispose() {
    _catNameController.dispose();
    _subNameController.dispose();
    super.dispose();
  }

  int _nextCatId() {
    if (_categories.isEmpty) return 1;
    var maxId = 0;
    for (final c in _categories) {
      if (c.catId > maxId) maxId = c.catId;
    }
    return maxId + 1;
  }

  int _nextSubCatId(int parentCatId) {
    final existing = _subcategories.where((s) => s.catId == parentCatId);
    if (existing.isEmpty) return parentCatId * 100 + 1;
    var maxId = parentCatId * 100;
    for (final s in existing) {
      if (s.subCatId > maxId) maxId = s.subCatId;
    }
    return maxId + 1;
  }

  BusinessCatalogBundle _currentBundle() {
    return BusinessCatalogBundle(
      businessType: widget.businessType,
      businessCategoryName: widget.businessCategory,
      categories: List.unmodifiable(_categories),
      subcategories: List.unmodifiable(_subcategories),
    );
  }

  Future<void> _persistAndNotify([String? successMsg]) async {
    final bundle = _currentBundle();
    await InjectionContainer.catalogCategoriesDataSource.saveCustomBundle(bundle);
    if (!mounted) return;
    setState(() {
      _statusError = null;
      _statusSuccess = successMsg;
    });
  }

  Future<void> _pickImageFor({required bool isCategory}) async {
    final file = await ImagePickerService.pickImageFromGallery(context);
    if (file == null || !mounted) return;
    setState(() {
      if (isCategory) {
        _catImage = file.path;
      } else {
        _subImage = file.path;
      }
    });
  }

  Future<void> _addCategory() async {
    final name = _catNameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _statusError = 'Please enter a category name';
        _statusSuccess = null;
      });
      return;
    }

    final duplicate = _categories.any(
      (c) => c.categoryName.toLowerCase().trim() == name.toLowerCase(),
    );
    if (duplicate) {
      setState(() {
        _statusError = 'Category "$name" already exists';
        _statusSuccess = null;
      });
      return;
    }

    final catId = _nextCatId();
    final created = CatalogCategoryModel(
      catId: catId,
      categoryName: name,
      categoryImage: _catImage.trim(),
      sectionTitle: 'Custom Categories',
      filterKey: name,
    );

    setState(() {
      _categories = [..._categories, created];
      _selectedParentCatId ??= catId;
      _catNameController.clear();
      _catImage = '';
    });
    await _persistAndNotify('Category "$name" added');
  }

  Future<void> _addSubCategory() async {
    final parentId = _selectedParentCatId;
    if (parentId == null) {
      setState(() {
        _statusError = 'Add a category first before adding subcategories';
        _statusSuccess = null;
      });
      return;
    }
    final name = _subNameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _statusError = 'Please enter a subcategory name';
        _statusSuccess = null;
      });
      return;
    }

    final duplicate = _subcategories.any(
      (s) =>
          s.catId == parentId &&
          s.subcategoryName.toLowerCase().trim() == name.toLowerCase(),
    );
    if (duplicate) {
      setState(() {
        _statusError = 'Subcategory "$name" already exists here';
        _statusSuccess = null;
      });
      return;
    }

    final sub = CatalogSubCategoryModel(
      subCatId: _nextSubCatId(parentId),
      catId: parentId,
      subcategoryName: name,
      subCatImage: _subImage.trim(),
    );

    setState(() {
      _subcategories = [..._subcategories, sub];
      _subNameController.clear();
      _subImage = '';
    });
    await _persistAndNotify('Subcategory "$name" added');
  }

  Future<void> _removeCategory(int catId) async {
    setState(() {
      _categories = _categories.where((c) => c.catId != catId).toList();
      _subcategories = _subcategories.where((s) => s.catId != catId).toList();
      if (_selectedParentCatId == catId) {
        _selectedParentCatId =
            _categories.isNotEmpty ? _categories.first.catId : null;
      }
    });
    await _persistAndNotify('Category removed');
  }

  Future<void> _removeSubCategory(int subCatId) async {
    setState(() {
      _subcategories =
          _subcategories.where((s) => s.subCatId != subCatId).toList();
    });
    await _persistAndNotify('Subcategory removed');
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Categories for ${widget.businessCategory}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Add your own categories & subcategories to organise your items.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(_currentBundle()),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_statusError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB91C1C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (_statusSuccess != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusSuccess!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF15803D),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Flexible(
                child: SingleChildScrollView(
                  child: _buildManualFormView(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(_currentBundle()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManualFormView() {
    final catHint = widget.businessType == BusinessType.services
        ? 'e.g. Installations, Consultations'
        : 'e.g. Best Sellers, Accessories, Gift Packs';
    final subHint = widget.businessType == BusinessType.services
        ? 'e.g. Home Visit, Express Repair'
        : 'e.g. Travel Size, Combo Offers';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add Category',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('custom_cat_name_input'),
                controller: _catNameController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addCategory(),
                decoration: InputDecoration(
                  hintText: catHint,
                  filled: true,
                  fillColor: AppColors.searchBarBg,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () => _pickImageFor(isCategory: true),
              tooltip: 'Optional category photo',
              icon: Icon(
                _catImage.isNotEmpty
                    ? Icons.check_circle
                    : Icons.add_photo_alternate_outlined,
                color: _catImage.isNotEmpty
                    ? const Color(0xFF16A34A)
                    : AppColors.primaryBlue,
              ),
            ),
            ElevatedButton(
              key: const Key('custom_add_category_btn'),
              onPressed: _addCategory,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_categories.isNotEmpty) ...[
          const Text(
            'Add Subcategory',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            initialValue: _selectedParentCatId,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.searchBarBg,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            items: _categories
                .map(
                  (c) => DropdownMenuItem<int>(
                    value: c.catId,
                    child: Text(c.categoryName),
                  ),
                )
                .toList(),
            onChanged: (val) => setState(() => _selectedParentCatId = val),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('custom_subcat_name_input'),
                  controller: _subNameController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addSubCategory(),
                  decoration: InputDecoration(
                    hintText: subHint,
                    filled: true,
                    fillColor: AppColors.searchBarBg,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _pickImageFor(isCategory: false),
                tooltip: 'Optional subcategory photo',
                icon: Icon(
                  _subImage.isNotEmpty
                      ? Icons.check_circle
                      : Icons.add_photo_alternate_outlined,
                  color: _subImage.isNotEmpty
                      ? const Color(0xFF16A34A)
                      : AppColors.primaryBlue,
                ),
              ),
              ElevatedButton(
                key: const Key('custom_add_subcategory_btn'),
                onPressed: _addSubCategory,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        if (_categories.isNotEmpty) ...[
          const Text(
            'Your Custom Categories & Subcategories',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          ..._categories.map((cat) {
            final subs =
                _subcategories.where((s) => s.catId == cat.catId).toList();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (CategoryVisualWidget.hasVisual(cat.categoryImage)) ...[
                        CategoryVisualWidget(
                          imageSource: cat.categoryImage,
                          size: 28,
                          emojiSize: 18,
                          borderRadius: 6,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          cat.categoryName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        onPressed: () => _removeCategory(cat.catId),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  if (subs.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: subs.map((s) {
                        return Chip(
                          avatar: CategoryVisualWidget.hasVisual(s.subCatImage)
                              ? CategoryVisualWidget(
                                  imageSource: s.subCatImage,
                                  size: 18,
                                  emojiSize: 14,
                                  borderRadius: 4,
                                )
                              : null,
                          label: Text(
                            s.subcategoryName,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          onDeleted: () => _removeSubCategory(s.subCatId),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}
