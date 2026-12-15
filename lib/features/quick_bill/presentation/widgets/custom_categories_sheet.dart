import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/catalog_category_models.dart';

/// Modal sheet allowing users with a custom ("Other") business type to
/// optionally configure their own Categories & Subcategories (with or without
/// images) or import/export an external JSON catalog matching:
/// `{categories: [{cat_id, category_name, category_image}], subcategories: [{sub_cat_id, cat_id, subcategory_name, sub_cat_image}]}`.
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
  final TextEditingController _jsonController = TextEditingController();

  String _catImage = '';
  String _subImage = '';
  int? _selectedParentCatId;
  bool _showJsonEditor = false;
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
    _jsonController.dispose();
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

  Future<void> _importFromJsonFile() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        dialogTitle: 'Select Categories JSON',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null) return;
      String rawJson;
      try {
        final bytes = await file.readAsBytes();
        rawJson = utf8.decode(bytes);
      } catch (_) {
        if (file.path != null && file.path!.isNotEmpty) {
          rawJson = await File(file.path!).readAsString();
        } else {
          return;
        }
      }
      await _applyImportedJson(rawJson);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Could not read JSON file: $e';
        _statusSuccess = null;
      });
    }
  }

  Future<void> _applyImportedJson(String rawJson) async {
    try {
      final bundle = await InjectionContainer.catalogCategoriesDataSource
          .importCustomJson(
        businessType: widget.businessType,
        businessCategory: widget.businessCategory,
        rawJson: rawJson,
      );
      if (!mounted) return;
      setState(() {
        _categories = List.of(bundle.categories);
        _subcategories = List.of(bundle.subcategories);
        _selectedParentCatId =
            _categories.isNotEmpty ? _categories.first.catId : null;
        _statusError = null;
        _statusSuccess =
            'Imported ${_categories.length} categories & ${_subcategories.length} subcategories';
        _showJsonEditor = false;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusError = e.message;
        _statusSuccess = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Invalid JSON: $e';
        _statusSuccess = null;
      });
    }
  }

  void _toggleJsonEditor() {
    setState(() {
      _showJsonEditor = !_showJsonEditor;
      if (_showJsonEditor) {
        final bundle = _currentBundle();
        _jsonController.text = bundle.isEmpty
            ? const JsonEncoder.withIndent('  ').convert({
                'categories': [
                  {
                    'cat_id': 1,
                    'category_name': 'Living Room',
                    'category_image': '',
                  },
                ],
                'subcategories': [
                  {
                    'sub_cat_id': 101,
                    'cat_id': 1,
                    'subcategory_name': 'Sofas',
                    'sub_cat_image': '',
                  },
                ],
              })
            : bundle.toPrettyExternalJson();
      }
    });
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
                          'Optional: add your own categories & subcategories or import JSON.',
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _importFromJsonFile,
                    icon: const Icon(Icons.upload_file_outlined, size: 16),
                    label: const Text('Import JSON File'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _toggleJsonEditor,
                    icon: Icon(
                      _showJsonEditor ? Icons.list_alt : Icons.data_object,
                      size: 16,
                    ),
                    label: Text(
                      _showJsonEditor ? 'Back to Form' : 'Paste / Edit JSON',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: _showJsonEditor
                      ? _buildJsonEditorView()
                      : _buildManualFormView(),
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

  Widget _buildJsonEditorView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'External JSON Schema (cat_id, category_name, category_image + sub_cat_id, cat_id, subcategory_name, sub_cat_image)',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('custom_catalog_json_input'),
          controller: _jsonController,
          maxLines: 10,
          style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => _applyImportedJson(_jsonController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                child: const Text('Apply JSON'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _jsonController.text));
                setState(() {
                  _statusSuccess = 'JSON copied to clipboard';
                  _statusError = null;
                });
              },
              icon: const Icon(Icons.copy, size: 15),
              label: const Text('Copy'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildManualFormView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Add Category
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
                decoration: InputDecoration(
                  hintText: 'e.g. Living Room, Sofas',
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

        // 2. Add Subcategory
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
                    child: Text('${c.categoryName} (#${c.catId})'),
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
                  decoration: InputDecoration(
                    hintText: 'e.g. 3-Seater Sofa, Coffee Table',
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

        // 3. Existing list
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
                          '${cat.categoryName} (cat_id: ${cat.catId})',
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
