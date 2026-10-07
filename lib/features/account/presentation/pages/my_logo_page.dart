import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import 'choose_image_page.dart';
import 'logo_preview_page.dart';
import 'remove_logo_page.dart';

class MyLogoPage extends StatefulWidget {
  const MyLogoPage({super.key});

  @override
  State<MyLogoPage> createState() => _MyLogoPageState();
}

class _MyLogoPageState extends State<MyLogoPage> {
  bool _showOnInvoices = true;
  bool _hasLogo = true;
  File? _logoFile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'My Logo',
        subtitle: 'Your brand on every bill',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildTabletDesktopView(isDesktop: false),
          desktop: (context) => _buildTabletDesktopView(isDesktop: true),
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
        children: [
          const SizedBox(height: 12),
          _buildLogoPreviewCard(isWide: false),
          const SizedBox(height: 18),
          _buildActionsGroup(),
          const SizedBox(height: 20),
          _buildGuidelinesAndToggle(),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // Tablet & Desktop 2-column balanced layout (following PartiesPage and ProductsPage pattern)
  Widget _buildTabletDesktopView({required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 1040 : 820,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Logo Preview Card & Actions
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLogoPreviewCard(isWide: true),
                      const SizedBox(height: 20),
                      _buildActionsGroup(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Guidelines, Display Preferences & Toggles
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGuidelinesAndToggle(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoPreviewCard({required bool isWide}) {
    final bool fileExists = _logoFile != null && _logoFile!.existsSync();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isWide ? 40 : 34,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Column(
        children: [
          if (fileExists)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                _logoFile!,
                width: isWide ? 110 : 90,
                height: isWide ? 110 : 90,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Text(
                  'AS',
                  style: AppTextStyles.storeTitle.copyWith(
                    fontSize: isWide ? 44 : 38,
                    letterSpacing: 0,
                  ),
                ),
              ),
            )
          else
            Text(
              _hasLogo ? 'AS' : 'AS',
              style: AppTextStyles.storeTitle.copyWith(
                fontSize: isWide ? 44 : 38,
                letterSpacing: 0,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Ananya Stores',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 18),
          Text(
            fileExists ? 'Custom uploaded logo' : 'Current logo',
            style: AppTextStyles.cardSubtitle,
          ),
        ],
      ),
    );
  }

  Widget _buildActionsGroup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fullWidthButton(
          label: 'Upload new logo',
          filled: true,
          onPressed: () async {
            final File? picked = await Navigator.of(context).push<File?>(
              MaterialPageRoute(builder: (_) => const ChooseImagePage()),
            );
            if (picked != null) {
              setState(() {
                _logoFile = picked;
                _hasLogo = true;
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Logo updated successfully!'),
                    backgroundColor: Color(0xFF16A34A),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          },
        ),
        const SizedBox(height: 14),
        _fullWidthButton(
          label: 'Preview on invoice',
          filled: false,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LogoPreviewPage()),
          ),
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RemoveLogoPage()),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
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
                        'Remove logo',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use business name only',
                        style: AppTextStyles.cardSubtitle,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGuidelinesAndToggle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Logo guidelines',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text(
            'PNG or JPG · Up to 5 MB\nA square image with a clear background works best.\nKeep important details away from the edges.',
            style: AppTextStyles.cardSubtitle,
          ),
        ),
        const SizedBox(height: 18),
        _buildInvoiceToggle(),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.print_outlined,
                  size: 20, color: AppColors.primaryBlue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Printed at the top of 58mm/80mm thermal receipts and PDF invoices.',
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fullWidthButton({
    required String label,
    required bool filled,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: filled
          ? ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueLight,
                foregroundColor: AppColors.primaryBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
              ),
              child: Text(
                label,
                style: AppTextStyles.actionButtonText.copyWith(
                  color: AppColors.primaryBlue,
                ),
              ),
            )
          : OutlinedButton(
              onPressed: onPressed,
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
                label,
                style: AppTextStyles.actionButtonText.copyWith(
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
    );
  }

  Widget _buildInvoiceToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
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
                  'Show on invoices',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Include your logo on shared bills',
                  style: AppTextStyles.cardSubtitle,
                ),
              ],
            ),
          ),
          Switch(
            value: _showOnInvoices,
            onChanged: (value) => setState(() => _showOnInvoices = value),
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _showMessage('Logo preferences saved'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
            child: Text(
              'Save Logo',
              style: AppTextStyles.actionButtonText.copyWith(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
