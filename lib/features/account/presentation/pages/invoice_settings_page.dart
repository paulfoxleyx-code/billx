import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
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

  bool _isEditing = false;
  bool _isSaving = false;
  late String _initialPrefix;
  late String _initialNumber;
  late String _initialPriceEntry;
  late String _initialGst;
  late String _initialTerms;
  late bool _initialRoundOff;

  @override
  void initState() {
    super.initState();
    _initialPrefix = '';
    _initialNumber = '';
    _initialPriceEntry = '';
    _initialGst = '';
    _initialTerms = '';
    _initialRoundOff = false;

    _prefixController = TextEditingController(text: _initialPrefix);
    _numberController = TextEditingController(text: _initialNumber);
    _priceEntryController = TextEditingController(text: _initialPriceEntry);
    _gstController = TextEditingController(text: _initialGst);
    _termsController = TextEditingController(text: _initialTerms);
    _roundOffTotal = _initialRoundOff;

    for (final c in [
      _prefixController,
      _numberController,
      _priceEntryController,
      _gstController,
      _termsController,
    ]) {
      c.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _prefixController.text != _initialPrefix ||
        _numberController.text != _initialNumber ||
        _priceEntryController.text != _initialPriceEntry ||
        _gstController.text != _initialGst ||
        _termsController.text != _initialTerms ||
        _roundOffTotal != _initialRoundOff;
  }

  void _resetToInitial() {
    _prefixController.text = _initialPrefix;
    _numberController.text = _initialNumber;
    _priceEntryController.text = _initialPriceEntry;
    _gstController.text = _initialGst;
    _termsController.text = _initialTerms;
    _roundOffTotal = _initialRoundOff;
  }

  Future<void> _handleCancel() async {
    if (_hasChanges) {
      final discard = await UnsavedChangesDialog.show(context);
      if (!discard) return;
    }
    setState(() {
      _resetToInitial();
      _isEditing = false;
    });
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
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving) return;
        final discard = await UnsavedChangesDialog.show(context);
        if (discard && context.mounted) {
          _isSaving = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: ResponsiveLayout(
            mobile: (context) => _buildMobile(),
            tablet: (context) => _buildConstrained(isDesktop: false),
            desktop: (context) => _buildConstrained(isDesktop: true),
          ),
        ),
        bottomNavigationBar: _buildBottomBar(context),
      ),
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
        _field('Invoice prefix', _prefixController, hint: 'e.g. INV-2026-'),
        const SizedBox(height: 18),
        _field('Next invoice number', _numberController, hint: 'e.g. 001'),
        const SizedBox(height: 20),
        Text('Tax & payment', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _field('Default price entry', _priceEntryController, hint: 'e.g. Exclusive of GST'),
        const SizedBox(height: 18),
        _field('Default GST rate', _gstController, hint: 'e.g. 18% or product-specific rate'),
        const SizedBox(height: 18),
        _field(
          'Payment terms',
          _termsController,
          hint: 'e.g. Due on receipt, Due in 7 days',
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
    String? hint,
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
          readOnly: !_isEditing,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle.copyWith(
              color: const Color(0xFF94A3B8),
            ),
            filled: true,
            fillColor: _isEditing ? AppColors.searchBarBg : AppColors.background,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: _isEditing ? BorderSide.none : const BorderSide(color: AppColors.cardBorder, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: _isEditing ? BorderSide.none : const BorderSide(color: AppColors.cardBorder, width: 1),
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
            onChanged: _isEditing ? (value) => setState(() => _roundOffTotal = value) : null,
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
    _initialPrefix = _prefixController.text;
    _initialNumber = _numberController.text;
    _initialPriceEntry = _priceEntryController.text;
    _initialGst = _gstController.text;
    _initialTerms = _termsController.text;
    _initialRoundOff = _roundOffTotal;
    setState(() {
      _isEditing = false;
    });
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
          child: !_isEditing
              ? ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit, size: 18),
                  label: Text('Edit Invoice Settings', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueLight,
                    foregroundColor: AppColors.primaryBlueDark,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        onPressed: _handleCancel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusLarge,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'Cancel',
                          style: AppTextStyles.actionButtonText.copyWith(
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _hasChanges ? _saveSettings : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.actionAmber,
                          foregroundColor: AppColors.textPrimary,
                          disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
                          disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text('Save Settings', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
