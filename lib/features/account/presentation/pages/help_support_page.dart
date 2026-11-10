import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/services/app_info_service.dart';
import '../../../../core/widgets/common_app_bar.dart';
import 'help_article_page.dart';
import 'support_request_page.dart';

class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({super.key});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {
  String _appVersion = AppInfoService.instance.version;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final v = await AppInfoService.instance.getAppVersion();
    if (mounted && v != _appVersion) {
      setState(() => _appVersion = v);
    }
  }

  final List<_HelpItem> _items = [
    _HelpItem(
      title: 'Create your first invoice',
      subtitle: 'A guide to parties, products and taxes',
      trailing: Icons.chevron_right,
    ),
    _HelpItem(
      title: 'Track pending payments',
      subtitle: 'Record full or partial receipts',
      trailing: Icons.chevron_right,
    ),
    _HelpItem(
      title: 'Manage your catalogue',
      subtitle: 'Add products and update stock',
      trailing: Icons.chevron_right,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Help & Support',
              subtitle: 'We are here to help',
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
              Text('Help & Support', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('We are here to help', style: AppTextStyles.greetingSubtitle),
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
        Text('How can we help?', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        Text('Search help', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        _searchField(),
        const SizedBox(height: 18),
        ..._items.map((item) => _helpRow(item)),
        const SizedBox(height: 20),
        Text('Contact support', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SupportRequestPage()),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text(
              'Send a support request',
              style: AppTextStyles.actionButtonText.copyWith(
                fontSize: 16,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Text('App information', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 14),
        Text('SM BillX · Version $_appVersion', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        InkWell(
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Salesmarker website opened'), behavior: SnackBarBehavior.floating),
          ),
          child: Text(
            'A product of Salesmarker.in',
            style: AppTextStyles.sectionActionLink,
          ),
        ),
      ],
    );
  }

  Widget _searchField() {
    return InkWell(
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Search help selected'), behavior: SnackBarBehavior.floating),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.searchBarBg,
          borderRadius: AppDimensions.borderRadiusLarge,
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Try "record a payment"',
                style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textPrimary),
          ],
        ),
      ),
    );
  }

  Widget _helpRow(_HelpItem item) {
    return InkWell(
      onTap: item.title == 'Track pending payments'
          ? () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpArticlePage()))
          : () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${item.title} tapped'), behavior: SnackBarBehavior.floating),
            ),
      child: Container(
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
                  Text(item.title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(item.subtitle, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
            Icon(item.trailing, color: AppColors.textPrimary),
          ],
        ),
      ),
    );
  }
}

class _HelpItem {
  const _HelpItem({
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final IconData trailing;
}
