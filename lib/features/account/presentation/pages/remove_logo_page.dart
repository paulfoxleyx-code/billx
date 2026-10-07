import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import 'logo_removed_page.dart';

class RemoveLogoPage extends StatelessWidget {
  const RemoveLogoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false),
          tablet: (context) => _buildContent(context, isDesktop: false),
          desktop: (context) => _buildContent(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 28),
          Text('Remove your current logo?', style: AppTextStyles.cardTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Text(
            'New invoices and quotations will show your business name without a logo. Documents already shared will stay the same.',
            style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400, height: 1.45),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: AppDimensions.borderRadiusLarge),
            child: Text('You can upload another logo at any time.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: content));
    }
    return content;
  }

  Widget _buildHeader(BuildContext context) {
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
              Text('Remove Logo', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Confirm brand change', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Keep Logo', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LogoRemovedPage()),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueLight,
                  foregroundColor: AppColors.primaryBlueDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Remove Logo', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlueDark)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
