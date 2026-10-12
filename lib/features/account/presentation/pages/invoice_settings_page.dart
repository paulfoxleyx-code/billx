import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../bloc/account_bloc.dart';
import 'invoice_layout_page.dart';

class InvoiceSettingsPage extends StatefulWidget {
  const InvoiceSettingsPage({super.key});

  @override
  State<InvoiceSettingsPage> createState() => _InvoiceSettingsPageState();
}

class _InvoiceSettingsPageState extends State<InvoiceSettingsPage> {
  late final TextEditingController _prefixController;
  late final TextEditingController _numberController;
  late final TextEditingController _priceEntryController;
  late final TextEditingController _gstController;
  late final TextEditingController _termsController;
  bool _roundOffTotal = false;

  @override
  void initState() {
    super.initState();
    _prefixController = TextEditingController(text: 'INV-2026-');
    _numberController = TextEditingController(text: '049');
    _priceEntryController = TextEditingController(text: 'Exclusive of GST');
    _gstController = TextEditingController(text: 'Use product-specific rate');
    _termsController = TextEditingController(text: 'Due in 7 days');
  }

  @override
  void dispose() {
    _prefixController.dispose();
    _numberController.dispose();
    _priceEntryController.dispose();
    _gstController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
        children: [_buildHeader(), const SizedBox(height: 24), _buildForm()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_buildHeader(), const SizedBox(height: 24), _buildForm()],
          ),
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
              Text('Invoice Settings', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Defaults for new invoices', style: AppTextStyles.greetingSubtitle),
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

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Invoice numbering', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _field('Invoice prefix', _prefixController),
        const SizedBox(height: 18),
        _field('Next invoice number', _numberController),
        const SizedBox(height: 20),
        Text('Tax & payment', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _field('Default price entry', _priceEntryController),
        const SizedBox(height: 18),
        _field('Default GST rate', _gstController),
        const SizedBox(height: 18),
        _field(
          'Payment terms',
          _termsController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveSettings(),
        ),
        const SizedBox(height: 20),
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) {
                try {
                  return BlocProvider.value(
                    value: context.read<AccountBloc>(),
                    child: const InvoiceLayoutPage(),
                  );
                } catch (_) {
                  return const InvoiceLayoutPage();
                }
              },
            ),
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
                      Text('Invoice layout', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text('Choose the default PDF design', style: AppTextStyles.cardSubtitle),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textPrimary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _buildRoundOffToggle(),
        const SizedBox(height: 28),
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
        ),
      ],
    );
  }

  Widget _buildRoundOffToggle() {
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
                Text('Round off total', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('Round the final amount to the nearest rupee', style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Switch(
            value: _roundOffTotal,
            onChanged: (value) => setState(() => _roundOffTotal = value),
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }

  void _saveSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invoice settings saved'), behavior: SnackBarBehavior.floating),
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
            onPressed: _saveSettings,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save Settings', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}
