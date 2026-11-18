import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import 'filtered_billing_page.dart';

class BillFiltersPage extends StatefulWidget {
  const BillFiltersPage({super.key});

  @override
  State<BillFiltersPage> createState() => _BillFiltersPageState();
}

class _BillFiltersPageState extends State<BillFiltersPage> {
  late final TextEditingController _statusController;
  late final TextEditingController _fromController;
  late final TextEditingController _toController;
  late final TextEditingController _minimumController;
  late final TextEditingController _maximumController;
  late final TextEditingController _partyController;

  @override
  void initState() {
    super.initState();
    _statusController = TextEditingController();
    _fromController = TextEditingController();
    _toController = TextEditingController();
    _minimumController = TextEditingController();
    _maximumController = TextEditingController();
    _partyController = TextEditingController();
  }

  @override
  void dispose() {
    _statusController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _minimumController.dispose();
    _maximumController.dispose();
    _partyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Bill Filters',
              subtitle: 'Find the invoices you need',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent({required bool isDesktop, required bool isMobile}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          _sectionTitle('Invoice status'),
          _fieldLabel('Status'),
          _field(_statusController, hintText: 'e.g. Pending & Overdue'),
          const SizedBox(height: 20),
          _sectionTitle('Date range'),
          _fieldLabel('From'),
          _field(_fromController, hintText: 'DD MMM YYYY'),
          _fieldLabel('To'),
          _field(_toController, hintText: 'DD MMM YYYY'),
          const SizedBox(height: 4),
          _sectionTitle('Amount range'),
          _fieldLabel('Minimum'),
          _field(_minimumController, hintText: 'e.g. ₹0'),
          _fieldLabel('Maximum'),
          _field(_maximumController, hintText: 'e.g. ₹50,000'),
          _fieldLabel('Party'),
          _field(
            _partyController,
            hintText: 'Choose a party',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _applyFilters(),
          ),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
    }
    return content;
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
              Text('Bill Filters', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Find the invoices you need', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Text(title, style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(
    TextEditingController controller, {
    String? hintText,
    bool readOnly = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        canRequestFocus: !readOnly,
        mouseCursor: readOnly ? SystemMouseCursors.basic : null,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          focusedBorder: !readOnly
              ? OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                )
              : OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          disabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  void _applyFilters() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const FilteredBillingPage(),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Reset', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _applyFilters,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Apply Filters', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _reset() {
    setState(() {
      _statusController.clear();
      _fromController.clear();
      _toController.clear();
      _minimumController.clear();
      _maximumController.clear();
      _partyController.clear();
    });
  }
}
