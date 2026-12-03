import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../bloc/ai_vision_bloc.dart';
import '../bloc/ai_vision_event.dart';
import '../bloc/ai_vision_state.dart';
import '../widgets/ai_bottom_action_bar.dart';
import '../widgets/ai_generated_insights_card.dart';
import '../widgets/ai_prompt_card.dart';
import '../widgets/ai_selected_photo_card.dart';
import '../widgets/ai_upload_card.dart';

/// Screen for multimodal AI vision analysis, prompt instruction, and smart content generation.
/// Uses the globally configured CommonAppBar and responsive 2-column landscape layout.
class AiVisionPromptPage extends StatefulWidget {
  const AiVisionPromptPage({super.key});

  @override
  State<AiVisionPromptPage> createState() => _AiVisionPromptPageState();
}

class _AiVisionPromptPageState extends State<AiVisionPromptPage> {
  late final TextEditingController _promptController;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController();
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureFlags.enableAiAssistant) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: CommonAppBar(
          title: 'AI Vision & Prompt',
          subtitle: 'Feature unavailable',
          showBackButton: true,
          onBackTap: () => Navigator.of(context).maybePop(),
          backgroundColor: AppColors.background,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'AI Vision insights require an authenticated backend or '
              'Firebase AI Logic with App Check and are disabled in this build.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final mediaQuery = MediaQuery.of(context);
    final isLandscape = mediaQuery.orientation == Orientation.landscape &&
        mediaQuery.size.width >= 720;

    return BlocConsumer<AiVisionBloc, AiVisionState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state.toastMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.toastMessage!),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          appBar: CommonAppBar(
            title: 'AI Vision & Prompt',
            subtitle: 'Upload photo or instruct AI',
            showBackButton: true,
            onBackTap: () => Navigator.of(context).maybePop(),
            backgroundColor: AppColors.background,
            action: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFCD34D), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD97706),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'AI ACTIVE',
                    style: AppTextStyles.badgeText.copyWith(
                      color: const Color(0xFFB45309),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: isLandscape
                ? _buildLandscapeView(context, state)
                : _buildPortraitView(context, state),
          ),
          bottomNavigationBar: !isLandscape
              ? _buildPortraitBottomBar(context, state)
              : null,
        );
      },
    );
  }

  // --- Section Header: Media Input & Slot Counter ---
  Widget _buildMediaSectionHeader(AiVisionState state) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MEDIA INPUT & ASSETS',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Provide an image to analyze or transform',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            state.selectedPhoto != null
                ? '1 of 1 slot used'
                : '0 of 1 slot used',
            style: AppTextStyles.badgeText.copyWith(
              fontSize: 10,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // --- Portrait View (Mobile Phone & Tablet Portrait) ---
  Widget _buildPortraitView(BuildContext context, AiVisionState state) {
    final isTablet = MediaQuery.of(context).size.width >= 600;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _buildMediaSectionHeader(state),
        const SizedBox(height: 12),
        if (state.selectedPhoto == null)
          AiUploadCard(
            onPickPhoto: (source) => _handlePickPhoto(context, source),
          )
        else
          AiSelectedPhotoCard(
            photo: state.selectedPhoto!,
            onReplace: () => _showPhotoSourceSheet(context),
            onRemove: () =>
                context.read<AiVisionBloc>().add(const RemovePhotoEvent()),
          ),
        const SizedBox(height: 16),
        AiPromptCard(
          controller: _promptController,
          isProcessing: state.isProcessing,
          onAskAi: () => _handleProcess(context),
          onApplyPreset: (label, prompt) {
            context.read<AiVisionBloc>().add(
              ApplyPresetPromptEvent(presetLabel: label, promptText: prompt),
            );
          },
        ),
        if (state.result != null) ...[
          const SizedBox(height: 16),
          AiGeneratedInsightsCard(
            result: state.result!,
            onRegenerate: () => _handleProcess(context),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : AppDimensions.space16,
        vertical: 12,
      ),
      child: isTablet
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: content,
              ),
            )
          : content,
    );
  }

  // --- Portrait Bottom Action Bar ---
  Widget _buildPortraitBottomBar(BuildContext context, AiVisionState state) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final bar = AiBottomActionBar(
      isDesktopTablet: false,
      isProcessing: state.isProcessing,
      hasPhoto: state.hasPhoto,
      onProcess: () => _handleProcess(context),
      onResetOrChange: () => _handleResetOrChange(context),
    );

    if (isTablet) {
      return SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: bar,
          ),
        ),
      );
    }
    return bar;
  }

  // --- Landscape 2-Column View (Tablet Landscape & Desktop) ---
  Widget _buildLandscapeView(BuildContext context, AiVisionState state) {
    final isDesktop = MediaQuery.of(context).size.width >= 1100;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 36 : 24,
        vertical: 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 1140 : 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- Left Column: Media Input & Assets (flex: 5) ---
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMediaSectionHeader(state),
                        const SizedBox(height: 12),
                        if (state.selectedPhoto == null)
                          AiUploadCard(
                            onPickPhoto: (source) =>
                                _handlePickPhoto(context, source),
                          )
                        else
                          AiSelectedPhotoCard(
                            photo: state.selectedPhoto!,
                            onReplace: () => _showPhotoSourceSheet(context),
                            onRemove: () => context.read<AiVisionBloc>().add(
                              const RemovePhotoEvent(),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),

                  // --- Right Column: AI Prompt & Generated Content (flex: 6) ---
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AiPromptCard(
                          controller: _promptController,
                          isProcessing: state.isProcessing,
                          onAskAi: () => _handleProcess(context),
                          onApplyPreset: (label, prompt) {
                            context.read<AiVisionBloc>().add(
                              ApplyPresetPromptEvent(
                                presetLabel: label,
                                promptText: prompt,
                              ),
                            );
                          },
                        ),
                        if (state.result != null) ...[
                          const SizedBox(height: 16),
                          AiGeneratedInsightsCard(
                            result: state.result!,
                            onRegenerate: () => _handleProcess(context),
                          ),
                        ],
                        const SizedBox(height: 16),
                        AiBottomActionBar(
                          isDesktopTablet: true,
                          isProcessing: state.isProcessing,
                          hasPhoto: state.hasPhoto,
                          onProcess: () => _handleProcess(context),
                          onResetOrChange: () =>
                              _handleResetOrChange(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _showPhotoSourceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Select Photo Source',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: Color(0xFFD97706),
                      size: 22,
                    ),
                  ),
                  title: const Text(
                    'Take Photo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  subtitle: const Text(
                    'Capture a live image with camera',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _handlePickPhoto(context, ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: Color(0xFF2563EB),
                      size: 22,
                    ),
                  ),
                  title: const Text(
                    'Upload Image',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  subtitle: const Text(
                    'Choose image from device gallery',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _handlePickPhoto(context, ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handlePickPhoto(BuildContext context, ImageSource source) {
    context.read<AiVisionBloc>().add(
      PickOrSnapPhotoEvent(context: context, source: source),
    );
  }

  void _handleProcess(BuildContext context) {
    context.read<AiVisionBloc>().add(
      UpdatePromptEvent(_promptController.text.trim()),
    );
    context.read<AiVisionBloc>().add(const ProcessAiVisionEvent());
  }

  void _handleResetOrChange(BuildContext context) {
    _promptController.clear();
    _showPhotoSourceSheet(context);
  }
}
