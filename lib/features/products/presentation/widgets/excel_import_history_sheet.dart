import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/backup/excel/backup_manual_saver.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../data/datasources/product_import_history_store.dart';
import '../../domain/entities/product_excel_import.dart';
import '../../domain/usecases/undo_product_excel_import_usecase.dart';

/// Displays recorded Excel product import batches stored in the app's local
/// database and lets the user export a stored file copy or remove a batch.
class ExcelImportHistorySheet extends StatefulWidget {
  final ProductImportHistoryStore? historyStore;
  final UndoProductExcelImportUseCase? undoUseCase;
  final BackupManualSaver? manualSaver;
  final bool isService;
  final VoidCallback? onImportReverted;

  const ExcelImportHistorySheet({
    super.key,
    this.historyStore,
    this.undoUseCase,
    this.manualSaver,
    this.isService = false,
    this.onImportReverted,
  });

  static Future<void> show(
    BuildContext context, {
    ProductImportHistoryStore? historyStore,
    UndoProductExcelImportUseCase? undoUseCase,
    BackupManualSaver? manualSaver,
    bool isService = false,
    VoidCallback? onImportReverted,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ExcelImportHistorySheet(
        historyStore: historyStore,
        undoUseCase: undoUseCase,
        manualSaver: manualSaver,
        isService: isService,
        onImportReverted: onImportReverted,
      ),
    );
  }

  /// Prompts for confirmation and reverts [batch], returning `true` when
  /// products/updates from that Excel upload were rolled back.
  static Future<bool> confirmAndUndoBatch(
    BuildContext context, {
    required ProductImportBatch batch,
    UndoProductExcelImportUseCase? undoUseCase,
    bool isService = false,
  }) async {
    final itemWord = isService ? 'services' : 'products';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        key: const ValueKey('undo_excel_import_confirm_dialog'),
        title: const Text('Remove Excel upload?'),
        content: Text(
          'This will remove ${batch.addedCount} imported $itemWord from "${batch.fileName}"'
          '${batch.updatedCount > 0 ? ' and restore ${batch.updatedCount} updated $itemWord' : ''}'
          '. Any existing bills and invoices stay safely intact.',
          style: AppTextStyles.cardSubtitle.copyWith(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('confirm_undo_excel_import_btn'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;

    final resolvedUndo =
        undoUseCase ?? InjectionContainer.createUndoProductExcelImportUseCase();
    await resolvedUndo(batch);
    return true;
  }

  @override
  State<ExcelImportHistorySheet> createState() =>
      _ExcelImportHistorySheetState();
}

class _ExcelImportHistorySheetState extends State<ExcelImportHistorySheet> {
  List<ProductImportBatch> _batches = const [];
  bool _loading = true;
  bool _reverting = false;

  ProductImportHistoryStore get _store =>
      widget.historyStore ?? InjectionContainer.productImportHistoryStore;

  @override
  void initState() {
    super.initState();
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    final items = await _store.getBatches();
    if (!mounted) return;
    setState(() {
      _batches = items;
      _loading = false;
    });
  }

  Future<void> _handleUndo(ProductImportBatch batch) async {
    if (_reverting) return;
    setState(() => _reverting = true);
    try {
      final reverted = await ExcelImportHistorySheet.confirmAndUndoBatch(
        context,
        batch: batch,
        undoUseCase: widget.undoUseCase,
        isService: widget.isService,
      );
      if (!mounted) return;
      if (reverted) {
        widget.onImportReverted?.call();
        await _loadBatches();
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed Excel upload "${batch.fileName}".'),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
        if (_batches.isEmpty) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not remove upload: $e'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _reverting = false);
      }
    }
  }

  Future<void> _handleSaveCopy(ProductImportBatch batch) async {
    if (_reverting) return;
    try {
      final bytes = await _store.getBatchFileBytes(batch.batchId);
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File copy is not available for this upload.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      final saver = widget.manualSaver ?? InjectionContainer.backupManualSaver;
      final saved = await saver.saveToUserPickedLocation(
        fileName: batch.fileName,
        bytes: bytes,
        dialogTitle: 'Save uploaded Excel file',
      );
      if (!mounted) return;
      if (saved.saved) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved "${batch.fileName}"${saved.locationLabel != null ? ' (${saved.locationLabel})' : ''}.',
            ),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save file: $e'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.72;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Excel Upload History',
                          style: AppTextStyles.sectionHeaderTitle.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Uploaded the wrong Excel file? Remove any upload batch below.',
                          style: AppTextStyles.cardSubtitle.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                    ),
                  ),
                )
              else if (_batches.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'No Excel uploads recorded yet.',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _batches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final batch = _batches[index];
                      final dateText = DateFormat('dd MMM yyyy, hh:mm a')
                          .format(batch.importedAtUtc.toLocal());
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: AppDimensions.borderRadiusMedium,
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.table_chart_outlined,
                                  size: 20,
                                  color: AppColors.primaryBlue,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    batch.fileName,
                                    style: AppTextStyles.cardTitle.copyWith(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (batch.sheetName.isNotEmpty) batch.sheetName,
                                dateText,
                                if (batch.hasStoredFile &&
                                    batch.fileSizeBytes > 0)
                                  _formatSize(batch.fileSizeBytes),
                              ].join(' · '),
                              style: AppTextStyles.cardSubtitle.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (batch.hasStoredFile ||
                                batch.categories.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (batch.hasStoredFile)
                                    _buildTag(
                                      'Saved in local DB',
                                      const Color(0xFFEFF6FF),
                                      AppColors.primaryBlue,
                                    ),
                                  ...batch.categories.take(4).map(
                                        (cat) => _buildTag(
                                          cat,
                                          const Color(0xFFF3E8FF),
                                          const Color(0xFF6B21A8),
                                        ),
                                      ),
                                  if (batch.categories.length > 4)
                                    _buildTag(
                                      '+${batch.categories.length - 4} more',
                                      const Color(0xFFF1F5F9),
                                      const Color(0xFF475569),
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (batch.addedCount > 0)
                                        _buildTag(
                                          '+${batch.addedCount} added',
                                          const Color(0xFFECFDF5),
                                          const Color(0xFF047857),
                                        ),
                                      if (batch.updatedCount > 0)
                                        _buildTag(
                                          '${batch.updatedCount} updated',
                                          const Color(0xFFEFF6FF),
                                          const Color(0xFF1D4ED8),
                                        ),
                                      if (batch.skippedCount > 0)
                                        _buildTag(
                                          '${batch.skippedCount} skipped',
                                          const Color(0xFFF1F5F9),
                                          const Color(0xFF475569),
                                        ),
                                    ],
                                  ),
                                ),
                                if (batch.hasStoredFile) ...[
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    key: ValueKey(
                                      'save_stored_excel_batch_${batch.batchId}',
                                    ),
                                    onPressed: _reverting
                                        ? null
                                        : () => _handleSaveCopy(batch),
                                    icon: const Icon(
                                      Icons.download_outlined,
                                      size: 16,
                                      color: AppColors.primaryBlue,
                                    ),
                                    label: const Text(
                                      'Save',
                                      style: TextStyle(
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: Color(0xFFBFDBFE),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: const Size(0, 34),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  key: ValueKey(
                                    'undo_import_batch_${batch.batchId}',
                                  ),
                                  onPressed: _reverting
                                      ? null
                                      : () => _handleUndo(batch),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                    color: Color(0xFFDC2626),
                                  ),
                                  label: const Text(
                                    'Remove',
                                    style: TextStyle(
                                      color: Color(0xFFDC2626),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Color(0xFFFCA5A5),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(0, 34),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
