import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

class UpiDetailsPage extends StatefulWidget {
  const UpiDetailsPage({super.key});

  @override
  State<UpiDetailsPage> createState() => _UpiDetailsPageState();
}

class _UpiDetailsPageState extends State<UpiDetailsPage> {
  late final TextEditingController _upiController;
  late final TextEditingController _displayNameController;
  bool _showUpiOnInvoices = true;

  bool _isEditing = false;
  bool _isSaving = false;
  late String _initialUpi;
  late String _initialDisplayName;
  late bool _initialShowUpi;

  @override
  void initState() {
    super.initState();
    _initialUpi = '';
    _initialDisplayName = '';
    _initialShowUpi = true;

    _upiController = TextEditingController(text: _initialUpi);
    _displayNameController = TextEditingController(text: _initialDisplayName);
    _showUpiOnInvoices = _initialShowUpi;

    _upiController.addListener(_onFieldChanged);
    _displayNameController.addListener(_onFieldChanged);

    _loadPersistedUpiDetails();
  }

  Future<void> _loadPersistedUpiDetails() async {
    String fallbackUpi = '';
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        fallbackUpi = accState.profile.upiId;
      }
    } catch (_) {}

    try {
      final saved =
          await InjectionContainer.preferencesLocalDataSource.getUpiDetails();

      final loadedUpi = (saved['upiId'] as String?) ?? fallbackUpi;
      final loadedDisplayName = (saved['displayName'] as String?) ?? '';
      final loadedShowOnInvoices = (saved['showOnInvoices'] as bool?) ?? true;
      if (!mounted || _isEditing || _hasChanges) return;
      if (loadedUpi.isEmpty &&
          loadedDisplayName.isEmpty &&
          loadedShowOnInvoices == _initialShowUpi) {
        return;
      }
      setState(() {
        _initialUpi = loadedUpi;
        _initialDisplayName = loadedDisplayName;
        _initialShowUpi = loadedShowOnInvoices;
        _resetToInitial();
      });
    } catch (_) {}
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _upiController.text != _initialUpi ||
        _displayNameController.text != _initialDisplayName ||
        _showUpiOnInvoices != _initialShowUpi;
  }

  void _resetToInitial() {
    _upiController.text = _initialUpi;
    _displayNameController.text = _initialDisplayName;
    _showUpiOnInvoices = _initialShowUpi;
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
    _upiController.dispose();
    _displayNameController.dispose();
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
                title: 'UPI Details',
                subtitle: 'Your business payment address',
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
              Text('UPI Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Your business payment address', style: AppTextStyles.greetingSubtitle),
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
        _field('UPI ID', _upiController, hint: 'Enter UPI ID (e.g. merchant@upi)'),
        const SizedBox(height: 18),
        _field(
          'Display name',
          _displayNameController,
          hint: 'Enter payee or business name',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveUpiDetails(),
        ),
        const SizedBox(height: 18),
        _buildQrCard(),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text(
            'A QR image has not been uploaded. Your UPI ID can still\nappear on invoices.',
            style: AppTextStyles.cardSubtitle,
          ),
        ),
        const SizedBox(height: 18),
        _buildInvoiceToggle(),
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

  Widget _buildQrCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add your UPI QR', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 16),
          Text(
            'Upload the QR image from your payment\napp.',
            style: AppTextStyles.cardSubtitle,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: _isEditing ? () => _showComingSoon() : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text('Choose QR image', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
            ),
          ),
        ],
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
                Text('Show UPI ID on invoices', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('Include it in the payment section', style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Switch(
            value: _showUpiOnInvoices,
            onChanged: _isEditing ? (value) => setState(() => _showUpiOnInvoices = value) : null,
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }

  void _saveUpiDetails() {
    _initialUpi = _upiController.text.trim();
    _initialDisplayName = _displayNameController.text.trim();
    _initialShowUpi = _showUpiOnInvoices;
    try {
      InjectionContainer.preferencesLocalDataSource.saveUpiDetails({
        'upiId': _initialUpi,
        'displayName': _initialDisplayName,
        'showOnInvoices': _initialShowUpi,
      });
    } catch (_) {}
    try {
      final bloc = context.read<AccountBloc>();
      final state = bloc.state;
      if (state is AccountLoadedState) {
        bloc.add(
          UpdateProfileEvent(state.profile.copyWith(upiId: _initialUpi)),
        );
      }
    } catch (_) {
      try {
        InjectionContainer.getUserProfileUseCase().then((profile) {
          InjectionContainer.updateUserProfileUseCase(
            profile.copyWith(upiId: _initialUpi),
          );
        });
      } catch (_) {}
    }
    setState(() {
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('UPI details saved'),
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
                  'Edit UPI Details',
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
                      onPressed: _hasChanges ? _saveUpiDetails : null,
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
                        'Save UPI Details',
                        style: AppTextStyles.actionButtonText.copyWith(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('QR image selection coming soon'), behavior: SnackBarBehavior.floating),
    );
  }
}
