import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';

class MyDetailsPage extends StatefulWidget {
  final UserProfile profile;

  const MyDetailsPage({super.key, required this.profile});

  @override
  State<MyDetailsPage> createState() => _MyDetailsPageState();
}

class _MyDetailsPageState extends State<MyDetailsPage> {
  late final TextEditingController _businessNameController;
  late final TextEditingController _legalNameController;
  late final TextEditingController _typeController;
  late final TextEditingController _categoryController;
  late final TextEditingController _gstRegistrationController;
  late final TextEditingController _gstinController;

  @override
  void initState() {
    super.initState();
    _businessNameController = TextEditingController(
      text: widget.profile.storeName,
    );
    _legalNameController = TextEditingController(
      text: widget.profile.storeName,
    );
    _typeController = TextEditingController(text: 'Sole proprietorship');
    _categoryController = TextEditingController(
      text: 'Stationery & office supplies',
    );
    _gstRegistrationController = TextEditingController(text: 'Registered');
    _gstinController = TextEditingController(text: widget.profile.gstin);
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _legalNameController.dispose();
    _typeController.dispose();
    _categoryController.dispose();
    _gstRegistrationController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  void _save() {
    final businessName = _businessNameController.text.trim();
    final legalName = _legalNameController.text.trim();
    if (businessName.isEmpty || legalName.isEmpty) return;

    context.read<AccountBloc>().add(
      UpdateProfileEvent(
        widget.profile.copyWith(
          storeName: businessName,
          gstin: _gstinController.text.trim(),
        ),
      ),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'My Details',
        subtitle: 'Business & tax information',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(context),
          tablet: (context) => _buildTabletDesktopView(context, isDesktop: false),
          desktop: (context) => _buildTabletDesktopView(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _buildBusinessIdentitySection(),
          const SizedBox(height: 20),
          _buildTaxDetailsSection(),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // Tablet & Desktop 2-column balanced layout (following PartiesPage and ProductsPage pattern)
  Widget _buildTabletDesktopView(
    BuildContext context, {
    required bool isDesktop,
  }) {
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
              // Left Column: Business Identity Information
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: _buildBusinessIdentitySection(),
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Tax Details & Invoicing Compliance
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
                      _buildTaxDetailsSection(),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueLight,
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                        child: Text(
                          'Your business name and GSTIN are automatically printed on customer invoices and receipts.',
                          style: AppTextStyles.cardSubtitle,
                        ),
                      ),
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

  Widget _buildBusinessIdentitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business identity',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _field('Business name', _businessNameController),
        const SizedBox(height: 16),
        _field('Legal business name', _legalNameController),
        const SizedBox(height: 16),
        _field('Business type', _typeController),
        const SizedBox(height: 16),
        _field('Business category', _categoryController),
      ],
    );
  }

  Widget _buildTaxDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tax details',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _field('GST registration', _gstRegistrationController),
        const SizedBox(height: 16),
        _field(
          'GSTIN',
          _gstinController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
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
            onPressed: _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
            child: Text(
              'Save Changes',
              style: AppTextStyles.actionButtonText.copyWith(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }
}
