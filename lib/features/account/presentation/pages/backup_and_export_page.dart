import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import 'export_data_page.dart';

class BackupAndExportPage extends StatefulWidget {
  const BackupAndExportPage({super.key});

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

  @override
  void initState() {
    super.initState();
    _loadBusinessDataCounts();
  }

  Future<void> _loadBusinessDataCounts() async {
    try {
      final invFuture = InjectionContainer.billingRepository.getInvoices();
      final prodFuture = InjectionContainer.productsRepository.getProductsSummary();
      final partyFuture = InjectionContainer.partiesRepository.getPartiesSummary();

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
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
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
              Text('Backup & Export', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Keep your records available', style: AppTextStyles.greetingSubtitle),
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
              Text('Up to date', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Last synced just now', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 8),
        Text('17 Sep 2026 · 12:10 PM', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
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
        Text('Your business data', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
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
      ],
    );
  }

  Widget _toggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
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
                Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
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
          Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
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
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Export Data', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16, color: Colors.white)),
        ),
      ),
    );
  }
}
