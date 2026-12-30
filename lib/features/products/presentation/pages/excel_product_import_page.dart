import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/backup/excel/backup_file_picker.dart';
import '../../../../core/backup/excel/backup_manual_saver.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../data/datasources/product_import_history_store.dart';
import '../../domain/entities/product_excel_import.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/repositories/products_repository.dart';
import '../../domain/services/product_excel_file_picker.dart';
import '../../domain/services/product_spreadsheet_parser.dart';
import '../../domain/usecases/import_products_from_excel_usecase.dart';
import '../../domain/usecases/undo_product_excel_import_usecase.dart';
import '../widgets/excel_import_history_sheet.dart';

/// Screen enabling users to pick an `.xlsx` or `.csv` product list, inspect
/// auto-detected columns & row validation before saving, import without
/// duplicates, download a sample `.xlsx` template, or undo an earlier upload.
class ExcelProductImportPage extends StatefulWidget {
  final bool? isServiceOverride;
  final String? defaultCategoryOverride;
  final double defaultGstRate;
  final ProductExcelFilePicker? filePicker;
  final BackupManualSaver? manualSaver;
  final ProductsRepository? productsRepository;
  final ProductImportHistoryStore? historyStore;
  final ImportProductsFromExcelUseCase? importUseCase;
  final UndoProductExcelImportUseCase? undoUseCase;
  final VoidCallback? onImportReverted;

  const ExcelProductImportPage({
    super.key,
    this.isServiceOverride,
    this.defaultCategoryOverride,
    this.defaultGstRate = 18.0,
    this.filePicker,
    this.manualSaver,
    this.productsRepository,
    this.historyStore,
    this.importUseCase,
    this.undoUseCase,
    this.onImportReverted,
  });

  @override
  State<ExcelProductImportPage> createState() => _ExcelProductImportPageState();
}

class _ExcelProductImportPageState extends State<ExcelProductImportPage> {
  ParsedSpreadsheetDocument? _document;
  int _selectedSheetIndex = 0;
  Map<ProductImportField, int?> _columnMapping = const {};
  ProductImportDuplicateMode _duplicateMode = ProductImportDuplicateMode.skip;
  List<ProductItem> _existingProducts = const [];
  List<ParsedProductImportRow> _previewRows = const [];
  List<ProductImportBatch> _recentBatches = const [];
  bool _isBusy = false;
  bool _showColumnMapper = false;
  bool _showInvalidRows = false;
  String? _errorMessage;

  ProductExcelFilePicker get _filePicker =>
      widget.filePicker ?? InjectionContainer.productExcelFilePicker;

  BackupManualSaver get _manualSaver =>
      widget.manualSaver ?? InjectionContainer.backupManualSaver;

  ProductsRepository get _productsRepo =>
      widget.productsRepository ?? InjectionContainer.productsRepository;

  ProductImportHistoryStore get _historyStore =>
      widget.historyStore ?? InjectionContainer.productImportHistoryStore;

  ImportProductsFromExcelUseCase get _importUseCase =>
      widget.importUseCase ??
      ImportProductsFromExcelUseCase(
        repository: _productsRepo,
        historyStore: _historyStore,
      );

  bool get _isService {
    if (widget.isServiceOverride != null) return widget.isServiceOverride!;
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        return state.preferences.businessType == BusinessType.services;
      }
    } catch (_) {}
    return false;
  }

  String get _defaultCategory {
    if (widget.defaultCategoryOverride != null &&
        widget.defaultCategoryOverride!.trim().isNotEmpty) {
      return widget.defaultCategoryOverride!.trim();
    }
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState &&
          state.preferences.businessCategory.trim().isNotEmpty) {
        return state.preferences.businessCategory.trim();
      }
    } catch (_) {}
    return _isService ? 'Services' : 'General';
  }

  ParsedSpreadsheetSheet? get _activeSheet {
    final doc = _document;
    if (doc == null || doc.sheets.isEmpty) return null;
    if (_selectedSheetIndex < 0 || _selectedSheetIndex >= doc.sheets.length) {
      return doc.sheets.first;
    }
    return doc.sheets[_selectedSheetIndex];
  }

  @override
  void initState() {
    super.initState();
    _loadInitialContext();
  }

  Future<void> _loadInitialContext() async {
    try {
      final results = await Future.wait([
        _productsRepo.getProducts(),
        _historyStore.getBatches(),
      ]);
      if (!mounted) return;
      setState(() {
        _existingProducts = results[0] as List<ProductItem>;
        _recentBatches = results[1] as List<ProductImportBatch>;
      });
    } catch (_) {}
  }

  Future<void> _pickFile({bool forceAny = false}) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      final picked = await _filePicker.pickProductSpreadsheet(
        forceAnyFileType: forceAny,
      );
      if (picked == null) {
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      final doc = ProductSpreadsheetParser.parseBytes(
        fileName: picked.fileName,
        bytes: picked.bytes,
      );
      final existing = await _productsRepo.getProducts();
      if (!mounted) return;

      final firstSheet = doc.sheets.first;
      final autoMapping =
          ProductSpreadsheetParser.autoDetectMappings(firstSheet.headers);
      final preview = ProductSpreadsheetParser.buildPreviewRows(
        sheet: firstSheet,
        columnMapping: autoMapping,
        existingProducts: existing,
        duplicateMode: _duplicateMode,
        defaultCategory: _defaultCategory,
        isService: _isService,
        defaultGstRate: widget.defaultGstRate,
      );

      final missingRequired = autoMapping[ProductImportField.name] == null ||
          autoMapping[ProductImportField.price] == null;

      setState(() {
        _document = doc;
        _selectedSheetIndex = 0;
        _existingProducts = existing;
        _columnMapping = autoMapping;
        _previewRows = preview;
        _showColumnMapper = missingRequired;
        _showInvalidRows = false;
        _isBusy = false;
      });
    } on BackupFilePickerException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isBusy = false;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isBusy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not read Excel file: $e';
        _isBusy = false;
      });
    }
  }

  void _rebuildPreview() {
    final sheet = _activeSheet;
    if (sheet == null) return;
    final preview = ProductSpreadsheetParser.buildPreviewRows(
      sheet: sheet,
      columnMapping: _columnMapping,
      existingProducts: _existingProducts,
      duplicateMode: _duplicateMode,
      defaultCategory: _defaultCategory,
      isService: _isService,
      defaultGstRate: widget.defaultGstRate,
    );
    setState(() {
      _previewRows = preview;
    });
  }

  void _selectSheet(int index) {
    final doc = _document;
    if (doc == null || index < 0 || index >= doc.sheets.length) return;
    final sheet = doc.sheets[index];
    final mapping = ProductSpreadsheetParser.autoDetectMappings(sheet.headers);
    setState(() {
      _selectedSheetIndex = index;
      _columnMapping = mapping;
      _showColumnMapper = mapping[ProductImportField.name] == null ||
          mapping[ProductImportField.price] == null;
    });
    _rebuildPreview();
  }

  Future<void> _downloadSampleTemplate() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      final bytes = ProductSpreadsheetParser.buildSampleTemplateXlsx(
        isService: _isService,
        defaultCategory: _defaultCategory,
      );
      final fileName = _isService
          ? 'billx_services_template.xlsx'
          : 'billx_products_template.xlsx';
      final saved = await _manualSaver.saveToUserPickedLocation(
        fileName: fileName,
        bytes: bytes,
        dialogTitle: 'Save Sample Excel Template (.xlsx)',
      );
      if (!mounted) return;
      if (saved.saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Sample template saved${saved.locationLabel != null ? ' (${saved.locationLabel})' : ''}.',
            ),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not save sample template: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _commitImport() async {
    final doc = _document;
    final sheet = _activeSheet;
    if (_isBusy || doc == null || sheet == null) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      final result = await _importUseCase(
        fileName: doc.fileName,
        sheetName: sheet.name,
        rows: _previewRows,
        isService: _isService,
      );
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Import failed: $e';
        _isBusy = false;
      });
    }
  }

  Future<void> _openHistorySheet() async {
    await ExcelImportHistorySheet.show(
      context,
      historyStore: _historyStore,
      undoUseCase: widget.undoUseCase,
      isService: _isService,
      onImportReverted: () {
        widget.onImportReverted?.call();
        _loadInitialContext();
      },
    );
    await _loadInitialContext();
  }

  @override
  Widget build(BuildContext context) {
    final itemWord = _isService ? 'Services' : 'Products';
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: CommonAppBar(
        title: 'Import $itemWord from Excel',
        actions: [
          if (_recentBatches.isNotEmpty)
            IconButton(
              key: const ValueKey('excel_import_appbar_history_btn'),
              tooltip: 'Excel upload history / Undo',
              icon: const Icon(Icons.history),
              onPressed: _openHistorySheet,
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (ctx) => _buildBody(ctx, maxWidth: 640, padding: 16),
          tablet: (ctx) => _buildBody(ctx, maxWidth: 780, padding: 24),
          desktop: (ctx) => _buildBody(ctx, maxWidth: 960, padding: 32),
        ),
      ),
      bottomNavigationBar: _document != null ? _buildBottomBar(context) : null,
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required double maxWidth,
    required double padding,
  }) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: maxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_errorMessage != null) ...[
              _buildErrorBanner(_errorMessage!),
              const SizedBox(height: 14),
            ],
            if (_document == null)
              _buildLandingView(context)
            else
              _buildPreviewView(context),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: AppDimensions.borderRadiusMedium,
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.cardSubtitle.copyWith(
                color: const Color(0xFF991B1B),
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandingView(BuildContext context) {
    final itemLower = _isService ? 'services' : 'products';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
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
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.upload_file_outlined,
                      color: AppColors.primaryBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload Excel or CSV list',
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Supports .xlsx and .csv spreadsheets',
                          style: AppTextStyles.cardSubtitle.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Already have your $itemLower in an Excel sheet? Upload it once and BillX will auto-detect your columns, preview every row, skip duplicates, and add them directly to your catalogue.',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13.5,
                  color: const Color(0xFF475569),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  key: const ValueKey('excel_import_pick_file_btn'),
                  onPressed: _isBusy ? null : () => _pickFile(),
                  icon: _isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.folder_open_outlined, size: 20),
                  label: Text(
                    _isBusy ? 'Reading file...' : 'Choose Excel / CSV File',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  key: const ValueKey('excel_import_download_template_btn'),
                  onPressed: _isBusy ? null : _downloadSampleTemplate,
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text(
                    'Download Sample Template (.xlsx)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: Color(0xFFBFDBFE)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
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
              Text(
                'Auto-detected columns',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Required: Name and Selling Price. Optional: Unit, Stock/Qty, Category, GST/Tax %, MRP, Cost Price, Barcode, SKU, HSN/SAC, Low Stock Alert, Shelf Location, Description.',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (_recentBatches.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.history,
                  color: Color(0xFFB45309),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Uploaded the wrong Excel file?',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_recentBatches.length} recent upload${_recentBatches.length == 1 ? '' : 's'} can be removed cleanly.',
                        style: AppTextStyles.cardSubtitle.copyWith(
                          fontSize: 12.5,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const ValueKey('excel_import_view_history_btn'),
                  onPressed: _openHistorySheet,
                  child: const Text(
                    'Manage',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPreviewView(BuildContext context) {
    final doc = _document!;
    final sheet = _activeSheet!;
    final addCount = _previewRows
        .where((r) => r.action == ProductImportRowAction.add)
        .length;
    final updateCount = _previewRows
        .where((r) => r.action == ProductImportRowAction.update)
        .length;
    final skipCount = _previewRows
        .where((r) => r.action == ProductImportRowAction.skipDuplicate)
        .length;
    final invalidRows = _previewRows
        .where((r) => r.action == ProductImportRowAction.invalid)
        .toList();
    final mappedCount =
        _columnMapping.values.where((idx) => idx != null).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // File header card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.table_chart_outlined,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.fileName,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${sheet.dataRows.length} rows found · $mappedCount columns auto-matched',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const ValueKey('excel_import_change_file_btn'),
                onPressed: _isBusy ? null : () => _pickFile(),
                child: const Text('Change'),
              ),
            ],
          ),
        ),

        if (doc.sheets.length > 1) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _selectedSheetIndex,
            decoration: InputDecoration(
              labelText: 'Worksheet',
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
              ),
            ),
            items: List.generate(
              doc.sheets.length,
              (i) => DropdownMenuItem(
                value: i,
                child: Text(
                  '${doc.sheets[i].name} (${doc.sheets[i].dataRows.length} rows)',
                ),
              ),
            ),
            onChanged: (idx) {
              if (idx != null) _selectSheet(idx);
            },
          ),
        ],

        const SizedBox(height: 12),

        // Duplicate mode + Column mapping toggle
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'If product already exists in app',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ProductImportDuplicateMode.values.map((mode) {
                  final selected = _duplicateMode == mode;
                  return ChoiceChip(
                    key: ValueKey('duplicate_mode_${mode.name}'),
                    label: Text(mode.label),
                    selected: selected,
                    selectedColor: const Color(0xFFEFF6FF),
                    onSelected: (_) {
                      setState(() => _duplicateMode = mode);
                      _rebuildPreview();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              InkWell(
                key: const ValueKey('toggle_column_mapping_btn'),
                onTap: () =>
                    setState(() => _showColumnMapper = !_showColumnMapper),
                child: Row(
                  children: [
                    const Icon(
                      Icons.tune,
                      size: 18,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _showColumnMapper
                            ? 'Hide column mapping'
                            : 'Adjust column mapping ($mappedCount matched)',
                        style: const TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    Icon(
                      _showColumnMapper
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: AppColors.primaryBlue,
                    ),
                  ],
                ),
              ),
              if (_showColumnMapper) ...[
                const SizedBox(height: 12),
                KeyedSubtree(
                  key: ValueKey('sheet_mapper_$_selectedSheetIndex'),
                  child: Column(
                    children: ProductImportField.values.map((field) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DropdownButtonFormField<int?>(
                          key: ValueKey('col_map_${field.name}'),
                          initialValue: _columnMapping[field],
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: field.required
                                ? '${field.label} *'
                                : field.label,
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('— Not mapped —'),
                            ),
                            ...List.generate(
                              sheet.headers.length,
                              (colIdx) => DropdownMenuItem<int?>(
                                value: colIdx,
                                child: Text(
                                  sheet.headers[colIdx],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (colIdx) {
                            setState(() {
                              _columnMapping =
                                  Map<ProductImportField, int?>.from(
                                _columnMapping,
                              )..[field] = colIdx;
                            });
                            _rebuildPreview();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Summary chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildSummaryPill(
              '$addCount Ready to add',
              const Color(0xFFECFDF5),
              const Color(0xFF047857),
            ),
            if (updateCount > 0)
              _buildSummaryPill(
                '$updateCount Will update',
                const Color(0xFFEFF6FF),
                const Color(0xFF1D4ED8),
              ),
            if (skipCount > 0)
              _buildSummaryPill(
                '$skipCount Duplicates skipped',
                const Color(0xFFFFFBEB),
                const Color(0xFFB45309),
              ),
            if (invalidRows.isNotEmpty)
              ActionChip(
                backgroundColor: const Color(0xFFFEF2F2),
                label: Text(
                  '${invalidRows.length} Invalid (${_showInvalidRows ? 'hide' : 'view'})',
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                onPressed: () =>
                    setState(() => _showInvalidRows = !_showInvalidRows),
              ),
          ],
        ),

        if (addCount == 0 && updateCount == 0 && skipCount > 0) ...[
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('excel_import_all_duplicates_banner'),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: AppDimensions.borderRadiusMedium,
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Color(0xFFB45309),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All $skipCount item${skipCount == 1 ? '' : 's'} in this spreadsheet '
                    '${skipCount == 1 ? 'is' : 'are'} already saved in your catalogue. '
                    'Select "Update existing products" above to update prices or stock.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF92400E),
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_showInvalidRows && invalidRows.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: AppDimensions.borderRadiusMedium,
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: invalidRows
                  .take(10)
                  .map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Row ${r.rowNumber}: ${r.errors.join(', ')}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],

        const SizedBox(height: 14),
        Text(
          'Preview (${_previewRows.length} rows)',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),

        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _previewRows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, index) => _buildPreviewRowCard(_previewRows[index]),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPreviewRowCard(ParsedProductImportRow row) {
    final (badgeText, badgeBg, badgeFg) = switch (row.action) {
      ProductImportRowAction.add => (
          'New',
          const Color(0xFFECFDF5),
          const Color(0xFF047857),
        ),
      ProductImportRowAction.update => (
          'Update',
          const Color(0xFFEFF6FF),
          const Color(0xFF1D4ED8),
        ),
      ProductImportRowAction.skipDuplicate => (
          'Skip',
          const Color(0xFFFFFBEB),
          const Color(0xFFB45309),
        ),
      ProductImportRowAction.invalid => (
          'Invalid',
          const Color(0xFFFEF2F2),
          const Color(0xFFDC2626),
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusMedium,
        border: Border.all(
          color: row.action == ProductImportRowAction.invalid
              ? const Color(0xFFFCA5A5)
              : AppColors.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${row.rowNumber}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name.isNotEmpty ? row.name : '(Missing name)',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (row.price != null) 'Price: ${row.price!.toStringAsFixed(2)}',
                    if (!_isService) 'Stock: ${row.stockQuantity} ${row.unit}',
                    row.category,
                    'Tax ${row.gstRate}%',
                    if (row.barcode != null) 'Barcode: ${row.barcode}',
                  ].join(' · '),
                  style: AppTextStyles.cardSubtitle.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (row.errors.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    row.errors.join(', '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildSummaryPill(badgeText, badgeBg, badgeFg),
        ],
      ),
    );
  }

  Widget _buildSummaryPill(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final actionableCount = _previewRows
        .where(
          (r) =>
              r.action == ProductImportRowAction.add ||
              r.action == ProductImportRowAction.update,
        )
        .length;
    final itemWord = _isService ? 'Services' : 'Products';

    return ResponsiveBottomBar(
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _isBusy ? null : () => Navigator.of(context).maybePop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                key: const ValueKey('excel_import_confirm_btn'),
                onPressed:
                    (_isBusy || actionableCount == 0) ? null : _commitImport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Import $actionableCount $itemWord',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
