import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';

class BankAccountPage extends StatefulWidget {
  const BankAccountPage({super.key});

  @override
  State<BankAccountPage> createState() => _BankAccountPageState();
}

class _BankAccountPageState extends State<BankAccountPage> {
  late final TextEditingController _holderController;
  late final TextEditingController _bankController;
  late final TextEditingController _accountController;
  late final TextEditingController _confirmController;
  late final TextEditingController _ifscController;
  late final TextEditingController _branchController;
  late final TextEditingController _typeController;

  bool _isEditing = false;
  bool _isSaving = false;
  late String _initialHolder;
  late String _initialBank;
  late String _initialAccount;
  late String _initialConfirm;
  late String _initialIfsc;
  late String _initialBranch;
  late String _initialType;

  @override
  void initState() {
    super.initState();
    _initialHolder = '';
    _initialBank = '';
    _initialAccount = '';
    _initialConfirm = '';
    _initialIfsc = '';
    _initialBranch = '';
    _initialType = '';

    _holderController = TextEditingController(text: _initialHolder);
    _bankController = TextEditingController(text: _initialBank);
    _accountController = TextEditingController(text: _initialAccount);
    _confirmController = TextEditingController(text: _initialConfirm);
    _ifscController = TextEditingController(text: _initialIfsc);
    _branchController = TextEditingController(text: _initialBranch);
    _typeController = TextEditingController(text: _initialType);

    for (final c in [
      _holderController,
      _bankController,
      _accountController,
      _confirmController,
      _ifscController,
      _branchController,
      _typeController,
    ]) {
      c.addListener(_onFieldChanged);
    }

    _loadPersistedBankDetails();
  }

  Future<void> _loadPersistedBankDetails() async {
    try {
      final saved =
          await InjectionContainer.preferencesLocalDataSource.getBankDetails();
      if (!mounted || saved.isEmpty || _isEditing || _hasChanges) return;
      setState(() {
        _initialHolder = saved['holder'] ?? '';
        _initialBank = saved['bankName'] ?? '';
        _initialAccount = saved['accountNumber'] ?? '';
        _initialConfirm = saved['accountNumber'] ?? '';
        _initialIfsc = saved['ifsc'] ?? '';
        _initialBranch = saved['branch'] ?? '';
        _initialType = saved['accountType'] ?? '';
        _resetToInitial();
      });
    } catch (_) {}
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _holderController.text != _initialHolder ||
        _bankController.text != _initialBank ||
        _accountController.text != _initialAccount ||
        _confirmController.text != _initialConfirm ||
        _ifscController.text != _initialIfsc ||
        _branchController.text != _initialBranch ||
        _typeController.text != _initialType;
  }

  void _resetToInitial() {
    _holderController.text = _initialHolder;
    _bankController.text = _initialBank;
    _accountController.text = _initialAccount;
    _confirmController.text = _initialConfirm;
    _ifscController.text = _initialIfsc;
    _branchController.text = _initialBranch;
    _typeController.text = _initialType;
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
    _holderController.dispose();
    _bankController.dispose();
    _accountController.dispose();
    _confirmController.dispose();
    _ifscController.dispose();
    _branchController.dispose();
    _typeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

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
        appBar: isDesktopTablet
            ? const CommonAppBar(
                title: 'Bank Account',
                subtitle: 'Shown on shared invoices',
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
              Text('Bank Account', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Shown on shared invoices', style: AppTextStyles.greetingSubtitle),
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
        _field('Account holder', _holderController, hint: 'Enter account holder name'),
        const SizedBox(height: 18),
        _field('Bank name', _bankController, hint: 'Enter bank name'),
        const SizedBox(height: 18),
        _field('Account number', _accountController, hint: 'Enter account number'),
        const SizedBox(height: 18),
        _field('Confirm account number', _confirmController, hint: 'Re-enter account number'),
        const SizedBox(height: 18),
        _field('IFSC', _ifscController, hint: 'Enter bank IFSC'),
        const SizedBox(height: 18),
        _field('Branch', _branchController, hint: 'Enter branch name (optional)'),
        const SizedBox(height: 18),
        _field(
          'Account type',
          _typeController,
          hint: 'e.g. Current, Savings',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveBankDetails(),
        ),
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
          canRequestFocus: _isEditing,
          mouseCursor: _isEditing ? null : SystemMouseCursors.basic,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          obscureText: (label == 'Account number' || label == 'Confirm account number') && _isEditing,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle,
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
                    borderSide: const BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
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

  void _saveBankDetails() {
    _initialHolder = _holderController.text;
    _initialBank = _bankController.text;
    _initialAccount = _accountController.text;
    _initialConfirm = _confirmController.text;
    _initialIfsc = _ifscController.text;
    _initialBranch = _branchController.text;
    _initialType = _typeController.text;
    try {
      InjectionContainer.preferencesLocalDataSource.saveBankDetails({
        'holder': _initialHolder,
        'bankName': _initialBank,
        'accountNumber': _initialAccount,
        'ifsc': _initialIfsc,
        'branch': _initialBranch,
        'accountType': _initialType,
      });
    } catch (_) {}
    setState(() {
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bank details saved'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: !_isEditing
            ? ElevatedButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit, size: 18, color: Colors.white),
                label: Text(
                  'Edit Bank Details',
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
                      onPressed: _hasChanges ? _saveBankDetails : null,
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
                        'Save Bank Details',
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
