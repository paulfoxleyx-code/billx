import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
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
            child: ResponsiveLayout(
              mobile: (ctx) => _buildMobileView(ctx, state),
              tablet: (ctx) => _buildTabletDesktopView(ctx, state, isDesktop: false),
              desktop: (ctx) => _buildTabletDesktopView(ctx, state, isDesktop: true),
            ),
          ),
          bottomNavigationBar: MediaQuery.of(context).size.width < 600
              ? AiBottomActionBar(
                  isDesktopTablet: false,
                  isProcessing: state.isProcessing,
                  onProcess: () => _handleProcess(context),
                  onResetOrChange: () => _handleResetOrChange(context),
                )
              : null,
        );
      },
    );
  }

  // --- Mobile Portrait Layout ---
  Widget _buildMobileView(BuildContext context, AiVisionState state) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          AiUploadCard(
            onPickPhoto: (source) => _handlePickPhoto(context, source),
          ),
          if (state.selectedPhoto != null) ...[
            const SizedBox(height: 14),
            AiSelectedPhotoCard(
              photo: state.selectedPhoto!,
              onReplace: () => _handlePickPhoto(context, ImageSource.gallery),
              onRemove: () => context.read<AiVisionBloc>().add(const RemovePhotoEvent()),
            ),
          ],
          const SizedBox(height: 14),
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
            const SizedBox(height: 14),
            AiGeneratedInsightsCard(
              result: state.result!,
              onRegenerate: () => _handleProcess(context),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- Tablet / Desktop Landscape 2-Column Layout ---
  Widget _buildTabletDesktopView(
    BuildContext context,
    AiVisionState state, {
    required bool isDesktop,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 1080 : 860),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 20,
          ),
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
                        Row(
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
                        ),
                        const SizedBox(height: 12),
                        AiUploadCard(
                          onPickPhoto: (source) => _handlePickPhoto(context, source),
                        ),
                        if (state.selectedPhoto != null) ...[
                          const SizedBox(height: 14),
                          AiSelectedPhotoCard(
                            photo: state.selectedPhoto!,
                            onReplace: () =>
                                _handlePickPhoto(context, ImageSource.gallery),
                            onRemove: () => context
                                .read<AiVisionBloc>()
                                .add(const RemovePhotoEvent()),
                          ),
                        ],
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
                          onProcess: () => _handleProcess(context),
                          onResetOrChange: () => _handleResetOrChange(context),
                        ),
                      ],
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
    _handlePickPhoto(context, ImageSource.gallery);
  }
}
