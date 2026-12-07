import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/backup/backup_service.dart';
import '../../../../core/backup/excel/auto_backup_settings.dart';
import '../../../../core/backup/excel/backup_scheduler.dart';
import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../billing/presentation/bloc/billing_bloc.dart';
import '../../../billing/presentation/bloc/billing_event.dart';
import '../../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../../dashboard/presentation/bloc/dashboard_event.dart';
import '../../../parties/presentation/bloc/parties_bloc.dart';
import '../../../parties/presentation/bloc/parties_event.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_bloc.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_event.dart';
import '../../domain/usecases/restore_excel_backup_usecase.dart';
import '../../domain/usecases/save_excel_backup_usecase.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../utils/excel_restore_coordinator.dart';
import 'export_data_page.dart';

class BackupAndExportPage extends StatefulWidget {
  final BackupService? backupService;
  final Future<void> Function(File file)? shareBackupOverride;
  final RestoreExcelBackupUseCase? excelRestoreUseCase;
  final SaveExcelBackupUseCase? excelSaveUseCase;
  final AutoBackupSettingsStore? autoSettingsStore;
  final BackupScheduler? backupScheduler;

  const BackupAndExportPage({
    super.key,
    this.backupService,
    this.shareBackupOverride,
    this.excelRestoreUseCase,
    this.excelSaveUseCase,
    this.autoSettingsStore,
    this.backupScheduler,
  });

  @override
  State<BackupAndExportPage> createState() => _BackupAndExportPageState();
}

class _BackupAndExportPageState extends State<BackupAndExportPage> {
  bool _automaticSync = true;
  bool _wifiOnly = false;
  int _invoicesCount = 0;
  int _productsCount = 0;
  int _partiesCount = 0;
  bool _isLoadingCounts = true;
  bool _isBusyBackup = false;
  List<File> _localBackups = const [];
  BackupCreationResult? _lastBackupResult;
  BackupStatus _excelBackupStatus = BackupStatus.empty;
  AutoBackupSettings _autoBackupSettings = const AutoBackupSettings();
  String? _statusNotice;

  BackupService get _backupService =>
      widget.backupService ?? InjectionContainer.backupService;

  AutoBackupSettingsStore get _autoSettingsStore =>
      widget.autoSettingsStore ?? InjectionContainer.autoBackupSettingsStore;

  BackupScheduler get _backupScheduler =>
      widget.backupScheduler ?? InjectionContainer.backupScheduler;

  @override
  void initState() {
    super.initState();
    _loadBusinessDataCounts();
    _loadLocalBackups();
    _loadExcelBackupStatus();
    _loadAutoBackupSettings();
  }

  Future<void> _loadAutoBackupSettings() async {
    try {
      final loaded = await _autoSettingsStore.load();
      if (mounted) {
        setState(() => _autoBackupSettings = loaded);
      }
    } catch (_) {}
  }

  Future<void> _setAutoBackupEnabled(bool enabled) async {
    final updated = await _autoSettingsStore.setEnabled(enabled);
    if (mounted) {
      setState(() => _autoBackupSettings = updated);
    }
    try {
      await _backupScheduler.syncSchedule();
    } catch (_) {}
  }

  Future<void> _pickAutoBackupTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _autoBackupSettings.hour,
        minute: _autoBackupSettings.minute,
      ),
    );
    if (picked == null || !mounted) return;
    final updated = await _autoSettingsStore.setScheduledTime(
      hour: picked.hour,
      minute: picked.minute,
    );
    if (mounted) {
      setState(() => _autoBackupSettings = updated);
    }
    try {
      await _backupScheduler.syncSchedule();
    } catch (_) {}
  }

  Future<void> _loadExcelBackupStatus() async {
    try {
      final status = await (widget.excelSaveUseCase?.loadStatus() ??
          InjectionContainer.backupStatusStore.load());
      if (mounted) {
        setState(() => _excelBackupStatus = status);
      }
    } catch (_) {}
  }

  Future<void> _saveExcelBackupToPickedLocation() async {
    if (_isBusyBackup) return;
    setState(() => _isBusyBackup = true);
    try {
      final updated = await ExcelRestoreCoordinator.runInteractiveSaveTo(
        context,
        useCase: widget.excelSaveUseCase,
      );
      if (mounted && updated != null) {
        setState(() => _excelBackupStatus = updated);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusyBackup = false);
      }
    }
  }

  Future<void> _loadBusinessDataCounts() async {
    try {
      final invFuture = InjectionContainer.billingRepository.getInvoices();
      final prodFuture =
          InjectionContainer.productsRepository.getProductsSummary();
      final partyFuture =
          InjectionContainer.partiesRepository.getPartiesSummary();

      final results = await Future.wait([
        invFuture,
        prodFuture,
        partyFuture,
      ]);

      if (!mounted) return;
      setState(() {
        _invoicesCount = (results[0] as List<dynamic>).length;
        _productsCount = (results[1] as dynamic).totalProductsCount;
        _partiesCount = (results[2] as dynamic).totalPartiesCount;
        _isLoadingCounts = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingCounts = false);
      }
    }
  }

  Future<void> _loadLocalBackups() async {
    try {
      final files = await _backupService.listLocalBackups();
      if (!mounted) return;
      setState(() => _localBackups = files);
    } catch (_) {}
  }

  Future<void> _createBackup() async {
    if (_isBusyBackup) return;
    setState(() {
      _isBusyBackup = true;
      _statusNotice = null;
    });
    try {
      final result = await _backupService.createBackup();
      if (!mounted) return;
      setState(() {
        _lastBackupResult = result;
        _statusNotice =
            'Backup saved (${_formatKb(result.sizeBytes)} · Schema v${result.manifest.schemaVersion})';
      });
      await _loadLocalBackups();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup created: ${_basename(result.file.path)}'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => _shareBackupFile(result.file),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog('Backup failed', e.toString());
    } finally {
      if (mounted) {
        setState(() => _isBusyBackup = false);
      }
    }
  }

  Future<void> _shareBackupFile(File file) async {
    if (widget.shareBackupOverride != null) {
      await widget.shareBackupOverride!(file);
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: 'application/zip',
            name: _basename(file.path),
          ),
        ],
        subject: 'SM BillX Local Backup',
      ),
    );
  }

  Future<void> _openRestorePicker() async {
    if (_isBusyBackup) return;
    await _loadLocalBackups();
    if (!mounted) return;

    final File? selectedFile = await showModalBottomSheet<File>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RestorePickerSheet(
        localBackups: _localBackups,
        basenameOf: _basename,
        formatKbOf: _formatKb,
      ),
    );

    if (selectedFile == null || !mounted) return;
    await _validateAndConfirmRestore(selectedFile);
  }

  Future<void> _validateAndConfirmRestore(File file) async {
    setState(() => _isBusyBackup = true);
    BackupManifest? manifest;
    try {
      manifest = await _backupService.validateBackupFile(file);
    } on BackupValidationException catch (e) {
      if (!mounted) return;
      setState(() => _isBusyBackup = false);
      await _showErrorDialog('Invalid backup file', e.message);
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusyBackup = false);
      await _showErrorDialog('Invalid backup file', e.toString());
      return;
    }

    if (!mounted) return;
    setState(() => _isBusyBackup = false);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm restore'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Archive: ${_basename(file.path)}'),
            const SizedBox(height: 6),
            Text('App version: ${manifest!.appVersion}'),
            Text('Schema version: v${manifest.schemaVersion}'),
            if (manifest.schemaVersion < AppDatabase.currentSchemaVersion) ...[
              const SizedBox(height: 6),
              Text(
                'Older schema v${manifest.schemaVersion} will be automatically upgraded to v${AppDatabase.currentSchemaVersion}.',
                style: const TextStyle(color: AppColors.primaryBlue),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'A safety snapshot of your current data will be saved before restoring.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('confirm_restore_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Restore now'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isBusyBackup = true;
      _statusNotice = null;
    });
    try {
      final res = await _backupService.restoreBackup(file);
      if (!mounted) return;
      _refreshBlocsAfterRestore();
      await _loadBusinessDataCounts();
      await _loadLocalBackups();
      if (!mounted) return;
      final upgradedNote =
          res.migratedFromSchemaVersion < res.currentSchemaVersion
              ? ' (migrated from v${res.migratedFromSchemaVersion} to v${res.currentSchemaVersion})'
              : '';
      setState(() {
        _statusNotice =
            'Restored cleanly$upgradedNote · Safety snapshot saved';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup restored$upgradedNote'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on BackupValidationException catch (e) {
      if (!mounted) return;
      _showErrorDialog('Restore failed', e.message);
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog('Restore failed', e.toString());
    } finally {
      if (mounted) {
        setState(() => _isBusyBackup = false);
      }
    }
  }

  void _refreshBlocsAfterRestore() {
    try {
      context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
    } catch (_) {}
    try {
      context.read<BillingBloc>().add(const LoadBillingDataEvent());
    } catch (_) {}
    try {
      context.read<QuickBillBloc>().add(const LoadQuickBillEvent());
    } catch (_) {}
    try {
      context.read<ProductsBloc>().add(const LoadProductsEvent());
    } catch (_) {}
    try {
      context.read<PartiesBloc>().add(const LoadPartiesEvent());
    } catch (_) {}
    try {
      context.read<AccountBloc>().add(const CheckAuthStatusEvent());
    } catch (_) {}
  }

  Future<void> _showErrorDialog(String title, String message) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  static String _basename(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  static String _formatKb(int bytes) {
    final kb = (bytes / 1024).clamp(0.1, double.infinity);
    return '${kb.toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Backup & Export',
              subtitle: 'Keep your records available',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(), const SizedBox(height: 24), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
                'Backup & Export',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(
                'Keep your records available',
                style: AppTextStyles.greetingSubtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.primaryBlue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Up to date',
                style:
                    AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Last synced just now',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 8),
        Text(
          '17 Sep 2026 · 12:10 PM',
          style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 22),
        _toggleRow(
          'Automatic sync',
          'Sync changes when internet is available',
          _automaticSync,
          (value) => setState(() => _automaticSync = value),
        ),
        _toggleRow(
          'Wi‑Fi only',
          'Use Wi‑Fi for document attachments',
          _wifiOnly,
          (value) => setState(() => _wifiOnly = value),
        ),
        const SizedBox(height: 22),
        Text(
          'Your business data',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _dataRow(
          'Invoices',
          _isLoadingCounts
              ? 'Loading...'
              : '$_invoicesCount ${_invoicesCount == 1 ? 'saved invoice' : 'saved invoices'}',
        ),
        _dataRow(
          'Products',
          _isLoadingCounts
              ? 'Loading...'
              : '$_productsCount ${_productsCount == 1 ? 'catalogue item' : 'catalogue items'}',
        ),
        _dataRow(
          'Parties',
          _isLoadingCounts
              ? 'Loading...'
              : '$_partiesCount ${_partiesCount == 1 ? 'client record' : 'client records'}',
        ),
        const SizedBox(height: 24),
        _buildLocalBackupCard(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildLocalBackupCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.searchBarBg,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Local Backup & Restore',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            'Create a verified .zip snapshot (database, settings, and store logo) or restore a saved backup.',
            style: AppTextStyles.cardSubtitle,
          ),
          const SizedBox(height: 10),
          Text(
            _localBackups.isEmpty
                ? 'No local .zip backups found yet'
                : 'Latest local backup: ${_basename(_localBackups.first.path)}',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          if (_statusNotice != null) ...[
            const SizedBox(height: 8),
            Container(
              key: const ValueKey('backup_status_notice'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _statusNotice!,
                style: AppTextStyles.cardSubtitle.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (_lastBackupResult != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'SHA-256: ${_lastBackupResult!.manifest.checksum.substring(0, 12)}...',
                    style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('share_backup_zip_button'),
                  onPressed: () => _shareBackupFile(_lastBackupResult!.file),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share ZIP'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  key: const ValueKey('create_backup_zip_button'),
                  onPressed: _isBusyBackup ? null : _createBackup,
                  icon: const Icon(Icons.backup_outlined, size: 18),
                  label: Text(_isBusyBackup ? 'Working...' : 'Create Backup'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('restore_backup_zip_button'),
                  onPressed: _isBusyBackup ? null : _openRestorePicker,
                  icon: const Icon(Icons.restore_outlined, size: 18),
                  label: const Text('Restore'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto-save daily',
                      style: AppTextStyles.cardTitle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Save an Excel snapshot once a day around '
                      '${_autoBackupSettings.formattedTime12h()}',
                      style: AppTextStyles.cardSubtitle,
                    ),
                  ],
                ),
              ),
              Switch(
                key: const ValueKey('auto_save_daily_switch'),
                value: _autoBackupSettings.enabled,
                onChanged: _setAutoBackupEnabled,
                activeTrackColor: AppColors.primaryBlue,
                activeThumbColor: AppColors.textWhite,
                inactiveTrackColor: AppColors.cardBorder,
                inactiveThumbColor: AppColors.textWhite,
              ),
            ],
          ),
          InkWell(
            key: const ValueKey('auto_save_time_tile'),
            borderRadius: AppDimensions.borderRadiusMedium,
            onTap: _autoBackupSettings.enabled ? _pickAutoBackupTime : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 18,
                    color: _autoBackupSettings.enabled
                        ? AppColors.primaryBlue
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Daily backup time',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        color: _autoBackupSettings.enabled
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    _autoBackupSettings.formattedTime12h(),
                    key: const ValueKey('auto_save_time_value'),
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _autoBackupSettings.enabled
                          ? AppColors.primaryBlue
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 12),
          if (_excelBackupStatus.hasAttempt) ...[
            Text(
              _excelBackupStatus.lastError != null
                  ? 'Last backup attempt failed (${_excelBackupStatus.lastTrigger?.name ?? 'auto'}): ${_excelBackupStatus.lastError}'
                  : 'Last saved (${_excelBackupStatus.lastTrigger?.name ?? 'manual'}): '
                      '${_excelBackupStatus.lastLocationLabel ?? 'Device storage'}',
              key: const ValueKey('excel_backup_status_label'),
              style: TextStyle(
                fontSize: 12,
                color: _excelBackupStatus.lastError != null
                    ? const Color(0xFFB91C1C)
                    : const Color(0xFF15803D),
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const ValueKey('save_excel_backup_button'),
              onPressed:
                  _isBusyBackup ? null : _saveExcelBackupToPickedLocation,
              icon: const Icon(Icons.save_alt_outlined, size: 18),
              label: const Text('Save to... (.xlsx)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('restore_excel_backup_button'),
              onPressed: _isBusyBackup
                  ? null
                  : () => ExcelRestoreCoordinator.runInteractiveRestore(
                        context,
                        useCase: widget.excelRestoreUseCase,
                      ),
              icon: const Icon(Icons.table_view_outlined, size: 18),
              label: const Text('Restore from Excel backup (.xlsx)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0F3E99),
                side: const BorderSide(
                  color: Color(0xFFCBD5E1),
                  width: 1.2,
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('restore_excel_browse_all_button'),
              onPressed: _isBusyBackup
                  ? null
                  : () => ExcelRestoreCoordinator.runInteractiveRestore(
                        context,
                        useCase: widget.excelRestoreUseCase,
                        forceAnyFileType: true,
                      ),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Browse all files if .xlsx is hidden',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggleRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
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
                  style:
                      AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: AppColors.primaryBlue,
              activeThumbColor: AppColors.textWhite,
              inactiveTrackColor: AppColors.cardBorder,
              inactiveThumbColor: AppColors.textWhite,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dataRow(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: AppTextStyles.cardSubtitle),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ExportDataPage()),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
          ),
          child: Text(
            'Export Data',
            style: AppTextStyles.actionButtonText.copyWith(
              fontSize: 16,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _RestorePickerSheet extends StatefulWidget {
  final List<File> localBackups;
  final String Function(String path) basenameOf;
  final String Function(int bytes) formatKbOf;

  const _RestorePickerSheet({
    required this.localBackups,
    required this.basenameOf,
    required this.formatKbOf,
  });

  @override
  State<_RestorePickerSheet> createState() => _RestorePickerSheetState();
}

class _RestorePickerSheetState extends State<_RestorePickerSheet> {
  final TextEditingController _pathController = TextEditingController();

  @override
  void dispose() {
    _pathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Backup Archive (.zip)',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose a local backup or enter the full path to a .zip backup archive.',
            style: AppTextStyles.cardSubtitle,
          ),
          const SizedBox(height: 14),
          if (widget.localBackups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No local backups saved on device yet.',
                style: AppTextStyles.cardSubtitle,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.localBackups.length,
                itemBuilder: (_, idx) {
                  final file = widget.localBackups[idx];
                  final sizeBytes = file.lengthSync();
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.archive_outlined,
                      color: AppColors.primaryBlue,
                    ),
                    title: Text(
                      widget.basenameOf(file.path),
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
                    ),
                    subtitle: Text(
                      widget.formatKbOf(sizeBytes),
                      style: AppTextStyles.cardSubtitle,
                    ),
                    onTap: () => Navigator.of(context).pop(file),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('restore_custom_path_field'),
            controller: _pathController,
            decoration: InputDecoration(
              hintText: 'Or paste backup .zip path...',
              filled: true,
              fillColor: AppColors.searchBarBg,
              border: OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const ValueKey('restore_use_custom_path_button'),
              onPressed: () {
                final raw = _pathController.text.trim();
                if (raw.isEmpty) return;
                Navigator.of(context).pop(File(raw));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Validate & Continue'),
            ),
          ),
        ],
      ),
    );
  }
}
