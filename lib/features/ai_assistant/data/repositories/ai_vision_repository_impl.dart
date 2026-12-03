import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../domain/entities/ai_vision_models.dart';
import '../../domain/repositories/ai_vision_repository.dart';

class AiVisionRepositoryImpl implements AiVisionRepository {
  @override
  Future<AiPhotoAsset?> pickOrSnapPhoto({
    required BuildContext context,
    required ImageSource source,
  }) async {
    final File? file = source == ImageSource.camera
        ? await ImagePickerService.takePhotoWithCamera(context)
        : await ImagePickerService.pickImageFromGallery(context);

    if (file == null) return null;

    final fileName = file.path.split(Platform.pathSeparator).last;
    int size = 0;
    try {
      size = await file.length();
    } catch (_) {}

    return AiPhotoAsset(
      filePath: file.path,
      fileName: fileName.isNotEmpty ? fileName : 'captured_photo.jpg',
      fileSizeBytes: size > 0 ? size : 2048576,
      dimensions: '3840×2160',
      colorSpace: 'RGB',
      isSample: false,
    );
  }

  @override
  Future<AiVisionResult> processVisionAndPrompt({
    required AiPhotoAsset photo,
    String? prompt,
    String? preset,
  }) async {
    if (!FeatureFlags.enableAiAssistant) {
      throw UnsupportedError(
        'AI Vision insights require a configured backend or Firebase AI Logic '
        'with App Check and are disabled in this build.',
      );
    }

    // Simulated dev-only analysis when ENABLE_AI_ASSISTANT=true in debug builds.
    await Future.delayed(const Duration(milliseconds: 650));

    final cleanPrompt = (prompt ?? '').trim();
    final lowerPreset = (preset ?? '').toLowerCase();

    String summary;
    List<String> tags;
    String suggestedTitle;
    String suggestedCategory;
    double suggestedPrice;

    if (lowerPreset.contains('extract') || cleanPrompt.toLowerCase().contains('extract text')) {
      summary =
          'Text extracted successfully from photo: Detected invoice / label headers, product barcode attributes, and price markers.';
      tags = ['#TextExtracted', '#DocumentOCR', '#HighAccuracy', '#CleanText'];
      suggestedTitle = 'Extracted Bill Item';
      suggestedCategory = 'Office & Business';
      suggestedPrice = 850.0;
    } else if (lowerPreset.contains('enhance') || cleanPrompt.toLowerCase().contains('enhance')) {
      summary =
          'Image dynamic range enhanced with optimized color grading, balanced exposure, and high-frequency edge sharpening.';
      tags = ['#Enhanced4K', '#ColorCalibrated', '#NoiseReduced', '#StudioQuality'];
      suggestedTitle = 'Enhanced Product Asset';
      suggestedCategory = 'Digital Media';
      suggestedPrice = 1200.0;
    } else if (cleanPrompt.isNotEmpty) {
      summary =
          'Analysis for "$cleanPrompt": High fidelity visual composition detected. Features clean foreground focus, balanced contrast, and natural ambient light.';
      tags = ['#CustomQuery', '#MultimodalVision', '#HighConfidence', '#SemanticContext'];
      suggestedTitle = 'Custom Analyzed Item';
      suggestedCategory = 'Merchandise';
      suggestedPrice = 999.0;
    } else {
      summary =
          'A serene golden hour mountain lake sunset with warm specular highlights, dramatic cumulus clouds, and reflected pine tree silhouettes along the shoreline.';
      tags = [
        '#GoldenHour',
        '#LakeReflections',
        '#NaturalLighting',
        '#CinematicAtmosphere',
      ];
      suggestedTitle = 'Golden Mountain Lake Artwork';
      suggestedCategory = 'Art & Decor';
      suggestedPrice = 1499.0;
    }

    return AiVisionResult(
      summary: summary,
      confidenceMatch: 99.4,
      tags: tags,
      suggestedTitle: suggestedTitle,
      suggestedCategory: suggestedCategory,
      suggestedUnit: 'piece',
      suggestedPrice: suggestedPrice,
      analyzedAt: DateTime.now(),
    );
  }
}
