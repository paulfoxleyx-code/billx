import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/services/image_picker_service.dart';

class ChooseImagePage extends StatefulWidget {
  const ChooseImagePage({super.key});

  @override
  State<ChooseImagePage> createState() => _ChooseImagePageState();
}

class _ChooseImagePageState extends State<ChooseImagePage> {
  String? _selectedSource;
  File? _pickedImage;
  bool _isLoading = false;

  Future<void> _handleSourceSelection(String label) async {
    setState(() {
      _selectedSource = label;
      _isLoading = true;
    });

    File? file;
    if (label == 'Photo library') {
      file = await ImagePickerService.pickImageFromGallery(context);
    } else if (label == 'Take a photo') {
      file = await ImagePickerService.takePhotoWithCamera(context);
    } else if (label == 'Browse files') {
      file = await ImagePickerService.browseImageFiles(context);
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (file != null) {
          _pickedImage = file;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(context),
          tablet: (context) => _buildTabletDesktopView(context, isDesktop: false),
          desktop: (context) => _buildTabletDesktopView(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 28),
          _buildOptionsSection(),
          if (_pickedImage != null) ...[
            const SizedBox(height: 6),
            _buildImagePreviewCard(),
            const SizedBox(height: 18),
          ],
          const SizedBox(height: 6),
          _buildRequirementsSection(),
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
          maxWidth: isDesktop ? 1040 : 840,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 28),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Source selection buttons & loading
                  Expanded(
                    flex: isDesktop ? 5 : 5,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: _buildOptionsSection(),
                    ),
                  ),
                  const SizedBox(width: 24),

                  // Right Column: Preview of chosen image & requirements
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
                          if (_pickedImage != null) ...[
                            _buildImagePreviewCard(),
                            const SizedBox(height: 20),
                          ] else ...[
                            _buildEmptyPreviewPlaceholder(),
                            const SizedBox(height: 20),
                          ],
                          _buildRequirementsSection(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose an image',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        _sourceButton(
          label: 'Photo library',
          icon: Icons.photo_library_outlined,
          subtitle: 'Select from your device photos',
        ),
        _sourceButton(
          label: 'Take a photo',
          icon: Icons.camera_alt_outlined,
          subtitle: 'Use camera to capture image',
        ),
        _sourceButton(
          label: 'Browse files',
          icon: Icons.folder_open_outlined,
          subtitle: 'Browse storage or documents',
        ),
        if (_isLoading) ...[
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyPreviewPlaceholder() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.add_photo_alternate_outlined,
            size: 48,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 12),
          const Text(
            'No image selected yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select an option on the left to capture or upload',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF94A3B8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreviewCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: const Color(0xFF16A34A), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              _pickedImage!,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 60,
                height: 60,
                color: const Color(0xFFF1F5F9),
                child: const Icon(Icons.image_rounded,
                    color: Color(0xFF94A3B8)),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        color: Color(0xFF16A34A), size: 16),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Image selected',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _pickedImage!.path.split(Platform.pathSeparator).last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Color(0xFF94A3B8), size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Remove',
            onPressed: () => setState(() => _pickedImage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Image requirements',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 14),
        _buildNotice(),
        const SizedBox(height: 18),
        Text(
          'The next step lets you review the image before saving.',
          style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
        ),
      ],
    );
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
              Text(
                'Choose Image',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(
                'Choose a business image',
                style: AppTextStyles.greetingSubtitle,
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.avatarBg,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
        ),
      ],
    );
  }

  Widget _sourceButton({
    required String label,
    required IconData icon,
    required String subtitle,
  }) {
    final selected = _selectedSource == label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () => _handleSourceSelection(label),
        borderRadius: AppDimensions.borderRadiusLarge,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlueLight : AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(
              color: selected ? AppColors.primaryBlue : AppColors.primaryBlue,
              width: selected ? 2.0 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryBlue
                      : AppColors.primaryBlueLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.actionButtonText.copyWith(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              if (selected && _pickedImage != null)
                const Icon(
                  Icons.check_circle,
                  color: Color(0xFF16A34A),
                  size: 20,
                )
              else
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: BoxDecoration(
        color: AppColors.statusPendingBg,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Text(
        'PNG or JPG · Maximum 5 MB\nFor a logo, use a square image. For a UPI QR, use the original image provided by your payment app.',
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13, height: 1.45),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final enabled = _pickedImage != null;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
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
                  side: const BorderSide(
                      color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: AppTextStyles.actionButtonText
                      .copyWith(color: AppColors.primaryBlue),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: enabled
                    ? () => Navigator.of(context).pop(_pickedImage)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  disabledBackgroundColor: const Color(0xFFE2E8F0),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0xFF94A3B8),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
                child: Text(
                  'Use Image',
                  style: AppTextStyles.actionButtonText.copyWith(
                    color: enabled ? Colors.white : const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
