import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import 'export_prepared_page.dart';

class ExportDataPage extends StatefulWidget {
  const ExportDataPage({super.key});

  @override
  State<ExportDataPage> createState() => _ExportDataPageState();
}

class _ExportDataPageState extends State<ExportDataPage> {
  bool _includePaymentHistory = true;
  bool _includeArchivedProducts = false;

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Export Data',
              subtitle: 'Choose the records to download',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: _buildContent(isDesktop: isDesktop, showHeader: false),
      ),
    );
  }

  Widget _buildContent({required bool isDesktop, bool showHeader = true}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          _fieldLabel('Record type'),
          _field('Invoices, products & parties'),
          _fieldLabel('From'),
          _field('01 Apr 2026'),
          _fieldLabel('To'),
          _field('17 Sep 2026'),
          _fieldLabel('Format'),
          _field('CSV spreadsheet'),
          const SizedBox(height: 2),
          _toggleRow('Include payment history', 'Add recorded receipts to the export', _includePaymentHistory, (value) => setState(() => _includePaymentHistory = value)),
          _toggleRow('Include archived products', 'Include products removed from the catalogue', _includeArchivedProducts, (value) => setState(() => _includeArchivedProducts = value)),
          const SizedBox(height: 18),
          _buildNotice(),
        ],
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
              Text('Export Data', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Choose the records to download', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text(text, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
    );
  }

  Widget _toggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
              ],
            ),
          ),
          Switch.adaptive(value: value, activeThumbColor: AppColors.primaryBlue, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('A download will be prepared with your selected records.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () async {
              int invoices = 0;
              int products = 0;
              int parties = 0;
              try {
                final invList = await InjectionContainer.billingRepository.getInvoices();
                invoices = invList.length;
              } catch (_) {}
              try {
                final prodSummary = await InjectionContainer.productsRepository.getProductsSummary();
                products = prodSummary.totalProductsCount;
              } catch (_) {}
              try {
                final partSummary = await InjectionContainer.partiesRepository.getPartiesSummary();
                parties = partSummary.totalPartiesCount;
              } catch (_) {}
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ExportPreparedPage(
                    invoicesCount: invoices,
                    productsCount: products,
                    partiesCount: parties,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueLight,
              foregroundColor: AppColors.primaryBlueDark,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Export CSV', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlueDark)),
          ),
        ),
      ),
    );
  }
}
