import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/tax/tax_calculator.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import 'invoice_layout_page.dart';

class InvoiceSettingsPage extends StatefulWidget {
  const InvoiceSettingsPage({super.key});

  @override
  State<InvoiceSettingsPage> createState() => _InvoiceSettingsPageState();
}

class _InvoiceSettingsPageState extends State<InvoiceSettingsPage> {
  // Invoice numbering controllers
  late final TextEditingController _prefixController;
  late final TextEditingController _numberController;
  late final TextEditingController _orderNumberController;

  // Billed to controllers
  late final TextEditingController _clientNameController;
  late final TextEditingController _businessNameController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;

  // Tax & payment controllers
  late final TextEditingController _priceEntryController;
  late final TextEditingController _gstController;
  late final TextEditingController _termsController;
  bool _roundOffTotal = false;
  TaxPricingMode _taxPricingMode = TaxPricingMode.exclusive;
  late TaxPricingMode _initialTaxPricingMode;

  // FocusNodes for sequential Enter key progression
  late final FocusNode _prefixFocusNode;
  late final FocusNode _numberFocusNode;
  late final FocusNode _orderNumberFocusNode;
  late final FocusNode _clientNameFocusNode;
  late final FocusNode _businessNameFocusNode;
  late final FocusNode _addressFocusNode;
  late final FocusNode _phoneFocusNode;
  late final FocusNode _priceEntryFocusNode;
  late final FocusNode _gstFocusNode;
  late final FocusNode _termsFocusNode;

  bool _isEditing = false;
  bool _isSaving = false;

  late String _initialPrefix;
  late String _initialNumber;
  late String _initialOrderNumber;
  late String _initialClientName;
  late String _initialBusinessName;
  late String _initialAddress;
  late String _initialPhone;
  late String _initialPriceEntry;
  late String _initialGst;
  late String _initialTerms;
  late bool _initialRoundOff;

  @override
  void initState() {
    super.initState();
    _initialPrefix = '';
    _initialNumber = '';
    _initialOrderNumber = '';
    _initialClientName = '';
    _initialBusinessName = '';
    _initialAddress = '';
    _initialPhone = '';
    _initialPriceEntry = TaxPricingMode.exclusive.displayLabel;
    _initialGst = '';
    _initialTerms = '';
    _initialRoundOff = false;
    _initialTaxPricingMode = TaxPricingMode.exclusive;

    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        final prefs = accState.preferences;
        _initialTaxPricingMode = TaxPricingMode.fromStorage(prefs.taxPricingMode);
        _taxPricingMode = _initialTaxPricingMode;
        _initialPriceEntry = _taxPricingMode.displayLabel;
        if (prefs.customTaxRate != null) {
          _initialGst = prefs.customTaxRate!.toString();
        }
      }
    } catch (_) {}

    _prefixController = TextEditingController(text: _initialPrefix);
    _numberController = TextEditingController(text: _initialNumber);
    _orderNumberController = TextEditingController(text: _initialOrderNumber);
    _clientNameController = TextEditingController(text: _initialClientName);
    _businessNameController = TextEditingController(text: _initialBusinessName);
    _addressController = TextEditingController(text: _initialAddress);
    _phoneController = TextEditingController(text: _initialPhone);
    _priceEntryController = TextEditingController(text: _initialPriceEntry);
    _gstController = TextEditingController(text: _initialGst);
    _termsController = TextEditingController(text: _initialTerms);
    _roundOffTotal = _initialRoundOff;

    _prefixFocusNode = FocusNode();
    _numberFocusNode = FocusNode();
    _orderNumberFocusNode = FocusNode();
    _clientNameFocusNode = FocusNode();
    _businessNameFocusNode = FocusNode();
    _addressFocusNode = FocusNode();
    _phoneFocusNode = FocusNode();
    _priceEntryFocusNode = FocusNode();
    _gstFocusNode = FocusNode();
    _termsFocusNode = FocusNode();

    for (final c in [
      _prefixController,
      _numberController,
      _orderNumberController,
      _clientNameController,
      _businessNameController,
      _addressController,
      _phoneController,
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
        _orderNumberController.text != _initialOrderNumber ||
        _clientNameController.text != _initialClientName ||
        _businessNameController.text != _initialBusinessName ||
        _addressController.text != _initialAddress ||
        _phoneController.text != _initialPhone ||
        _priceEntryController.text != _initialPriceEntry ||
        _gstController.text != _initialGst ||
        _termsController.text != _initialTerms ||
        _roundOffTotal != _initialRoundOff ||
        _taxPricingMode != _initialTaxPricingMode;
  }

  void _resetToInitial() {
    _prefixController.text = _initialPrefix;
    _numberController.text = _initialNumber;
    _orderNumberController.text = _initialOrderNumber;
    _clientNameController.text = _initialClientName;
    _businessNameController.text = _initialBusinessName;
    _addressController.text = _initialAddress;
    _phoneController.text = _initialPhone;
    _priceEntryController.text = _initialPriceEntry;
    _gstController.text = _initialGst;
    _termsController.text = _initialTerms;
    _roundOffTotal = _initialRoundOff;
    _taxPricingMode = _initialTaxPricingMode;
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
    _orderNumberController.dispose();
    _clientNameController.dispose();
    _businessNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _priceEntryController.dispose();
    _gstController.dispose();
    _termsController.dispose();

    _prefixFocusNode.dispose();
    _numberFocusNode.dispose();
    _orderNumberFocusNode.dispose();
    _clientNameFocusNode.dispose();
    _businessNameFocusNode.dispose();
    _addressFocusNode.dispose();
    _phoneFocusNode.dispose();
    _priceEntryFocusNode.dispose();
    _gstFocusNode.dispose();
    _termsFocusNode.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_isEditing) {
            _handleCancel();
          } else {
            Navigator.of(context).maybePop();
          }
        },
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () {
          if (_isEditing) {
            _saveSettings();
          }
        },
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () {
          if (_isEditing) {
            _saveSettings();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: PopScope(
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
            appBar: isDesktopTablet
                ? const CommonAppBar(
                    title: 'Invoice Settings',
                    subtitle: 'Defaults for new invoices',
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
          ),
        ),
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
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: _buildForm(),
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
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Invoice Numbering / Invoice Section
        Text('Invoice numbering', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _field(
          'Invoice prefix',
          _prefixController,
          focusNode: _prefixFocusNode,
          hint: 'e.g. INV-2026-',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _numberFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Next invoice number',
          _numberController,
          focusNode: _numberFocusNode,
          hint: 'e.g. 001',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _orderNumberFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Order number',
          _orderNumberController,
          focusNode: _orderNumberFocusNode,
          hint: 'e.g. ORD-2026-001',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _clientNameFocusNode.requestFocus(),
        ),
        const SizedBox(height: 24),

        // 2. Billed To Section
        Text('Billed to', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _field(
          'Client name',
          _clientNameController,
          focusNode: _clientNameFocusNode,
          hint: 'Enter client name',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _businessNameFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Business name (optional)',
          _businessNameController,
          focusNode: _businessNameFocusNode,
          hint: 'Enter business name',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _addressFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Billing address',
          _addressController,
          focusNode: _addressFocusNode,
          hint: 'Street, city and PIN code',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _phoneFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Mobile number',
          _phoneController,
          focusNode: _phoneFocusNode,
          hint: 'Enter 10-digit number',
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _priceEntryFocusNode.requestFocus(),
        ),
        const SizedBox(height: 24),

        // 3. Tax & Payment Section
        Text('Tax & payment', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TaxPricingMode.values.map((mode) {
            final selected = _taxPricingMode == mode;
            return ChoiceChip(
              label: Text(mode.displayLabel),
              selected: selected,
              onSelected: _isEditing
                  ? (_) {
                      setState(() {
                        _taxPricingMode = mode;
                        _priceEntryController.text = mode.displayLabel;
                      });
                    }
                  : null,
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _field(
          'Default price entry',
          _priceEntryController,
          focusNode: _priceEntryFocusNode,
          hint: 'e.g. Exclusive of Tax',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _gstFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Default Tax / Custom Rate (%)',
          _gstController,
          focusNode: _gstFocusNode,
          hint: 'e.g. 18% or US/Canada custom rate (8.25)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _termsFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),
        _field(
          'Payment terms',
          _termsController,
          focusNode: _termsFocusNode,
          hint: 'e.g. Due on receipt, Due in 7 days',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveSettings(),
        ),
        const SizedBox(height: 20),

        // 4. Invoice layout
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

        // 5. Round off total
        _buildRoundOffToggle(),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    FocusNode? focusNode,
    String? hint,
    TextInputType? keyboardType,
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
          focusNode: focusNode,
          keyboardType: keyboardType,
          readOnly: !_isEditing,
          canRequestFocus: _isEditing,
          mouseCursor: _isEditing ? null : SystemMouseCursors.basic,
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
            focusedBorder: _isEditing
                ? OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                    borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  )
                : OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                    borderSide: const BorderSide(color: AppColors.cardBorder, width: 1),
                  ),
            disabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: const BorderSide(color: AppColors.cardBorder, width: 1),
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
    _initialOrderNumber = _orderNumberController.text;
    _initialClientName = _clientNameController.text;
    _initialBusinessName = _businessNameController.text;
    _initialAddress = _addressController.text;
    _initialPhone = _phoneController.text;
    _initialPriceEntry = _priceEntryController.text;
    _initialGst = _gstController.text;
    _initialTerms = _termsController.text;
    _initialRoundOff = _roundOffTotal;
    _initialTaxPricingMode = _taxPricingMode;

    try {
      final accountBloc = context.read<AccountBloc>();
      final accState = accountBloc.state;
      if (accState is AccountLoadedState) {
        final rawRate = _gstController.text.replaceAll('%', '').trim();
        final parsedCustomRate =
            rawRate.isNotEmpty ? double.tryParse(rawRate) : null;
        final isCustom =
            TaxRulesCatalog.isCustomRateCountry(accState.preferences.country);
        accountBloc.add(
          SavePreferencesEvent(
            accState.preferences.copyWith(
              taxPricingMode: _taxPricingMode.name,
              customTaxRate: isCustom ? parsedCustomRate : null,
            ),
          ),
        );
      }
    } catch (_) {}

    setState(() {
      _isEditing = false;
    });
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: !_isEditing
            ? ElevatedButton.icon(
                onPressed: () {
                  setState(() => _isEditing = true);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _prefixFocusNode.requestFocus();
                  });
                },
                icon: const Icon(Icons.edit, size: 18, color: Colors.white),
                label: Text(
                  'Edit Invoice Settings',
                  style: AppTextStyles.actionButtonText.copyWith(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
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
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
                        disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Save Settings',
                        style: AppTextStyles.actionButtonText.copyWith(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
