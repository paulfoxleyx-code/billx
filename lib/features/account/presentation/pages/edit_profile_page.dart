import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';

class EditProfilePage extends StatefulWidget {
  final UserProfile profile;

  const EditProfilePage({super.key, required this.profile});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  String? _photoPath;
  bool _isSaving = false;

  late String _initialName;
  late String _initialEmail;
  late String _initialPhone;
  late String? _initialPhotoPath;

  @override
  void initState() {
    super.initState();
    _initialPhotoPath = widget.profile.photoPath;
    _initialName = widget.profile.name;
    _initialEmail = widget.profile.email;
    _initialPhone = widget.profile.phoneNumber;

    _photoPath = _initialPhotoPath;
    _nameController = TextEditingController(text: _initialName);
    _roleController = TextEditingController();
    _emailController = TextEditingController(text: _initialEmail);
    _phoneController = TextEditingController(text: _initialPhone);

    for (final c in [_nameController, _emailController, _phoneController]) {
      c.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _nameController.text.trim() != _initialName ||
        _emailController.text.trim() != _initialEmail ||
        _phoneController.text.trim() != _initialPhone ||
        _photoPath != _initialPhotoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    _isSaving = true;
    _initialName = name;
    _initialEmail = _emailController.text.trim();
    _initialPhone = _phoneController.text.trim();
    _initialPhotoPath = _photoPath;

    final nameParts = name.split(RegExp(r'\s+'));
    final initials = nameParts.length > 1
        ? '${nameParts.first[0]}${nameParts[1][0]}'.toUpperCase()
        : name.substring(0, name.length > 1 ? 2 : 1).toUpperCase();

    context.read<AccountBloc>().add(
      UpdateProfileEvent(
        widget.profile.copyWith(
          name: name,
          initials: initials,
          email: _emailController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          photoPath: _photoPath,
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  void _pickProfilePhoto() {
    final hasPhoto = _photoPath != null && _photoPath!.isNotEmpty;
    ImagePickerService.showImagePickerOptionsModal(
      context,
      hasExistingPhoto: hasPhoto,
      title: 'Profile Picture',
      onImageSelected: (file) {
        setState(() {
          _photoPath = file.path;
        });
      },
      onRemovePhoto: () {
        setState(() {
          _photoPath = null;
        });
      },
    );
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
        appBar: const CommonAppBar(
          title: 'Edit Profile',
          subtitle: 'Your personal details',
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
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Center(child: _buildPhotoCard(isWide: false)),
          const SizedBox(height: 20),
          _buildFormFields(),
          const SizedBox(height: 20),
          _buildInfoNotice(),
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
              // Left Column: Photo & Role Hero Card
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildPhotoCard(isWide: true),
                      const SizedBox(height: 24),
                      const Divider(color: AppColors.cardBorder),
                      const SizedBox(height: 16),
                      _buildInfoNotice(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Personal details form
              Expanded(
                flex: isDesktop ? 6 : 6,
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
                      Text(
                        'Personal Details',
                        style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 20),
                      _buildFormFields(),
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

  Widget _buildPhotoCard({required bool isWide}) {
    final bool hasPhoto = _photoPath != null && _photoPath!.isNotEmpty;

    return Column(
      children: [
        Container(
          width: isWide ? 90 : 76,
          height: isWide ? 90 : 76,
          decoration: const BoxDecoration(
            color: AppColors.avatarBg,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: hasPhoto
              ? ClipOval(
                  child: Image.file(
                    File(_photoPath!),
                    width: isWide ? 90 : 76,
                    height: isWide ? 90 : 76,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Text(
                      widget.profile.initials,
                      style: AppTextStyles.storeTitle.copyWith(
                        fontSize: isWide ? 32 : 28,
                      ),
                    ),
                  ),
                )
              : Text(
                  widget.profile.initials,
                  style: AppTextStyles.storeTitle.copyWith(
                    fontSize: isWide ? 32 : 28,
                  ),
                ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _pickProfilePhoto,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryBlue,
            side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
            minimumSize: const Size(190, 48),
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
          ),
          child: Text(
            hasPhoto ? 'Change profile photo' : 'Add profile picture',
            style: AppTextStyles.actionButtonText.copyWith(
              color: AppColors.primaryBlue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field('Owner name', _nameController, hint: 'Enter full name'),
        const SizedBox(height: 18),
        _field('Role', _roleController, hint: 'e.g. Business owner', readOnly: true),
        const SizedBox(height: 18),
        _field('Email', _emailController, hint: 'Enter email address', keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 18),
        _field(
          'Mobile',
          _phoneController,
          hint: 'Enter mobile number',
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
      ],
    );
  }

  Widget _buildInfoNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Text(
        'Your owner profile is separate from the business\ninformation printed on invoices.',
        style: AppTextStyles.cardSubtitle,
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    bool readOnly = false,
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
          readOnly: readOnly,
          keyboardType: keyboardType,
          textInputAction: textInputAction ?? (readOnly ? null : TextInputAction.next),
          onSubmitted: onSubmitted ?? (readOnly ? null : (_) => FocusScope.of(context).nextFocus()),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle.copyWith(
              color: const Color(0xFF94A3B8),
            ),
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
            onPressed: _hasChanges ? _save : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
              disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save Changes', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}
