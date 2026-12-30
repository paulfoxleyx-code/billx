import 'package:equatable/equatable.dart';

/// Represents a photo asset loaded or snapped by the merchant for AI analysis.
class AiPhotoAsset extends Equatable {
  final String? filePath;
  final String fileName;
  final int fileSizeBytes;
  final String dimensions;
  final String colorSpace;

  const AiPhotoAsset({
    this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    this.dimensions = '3840×2160',
    this.colorSpace = 'RGB',
  });

  String get fileSizeFormatted {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  List<Object?> get props => [
        filePath,
        fileName,
        fileSizeBytes,
        dimensions,
        colorSpace,
      ];
}

/// Represents the multimodal analysis and content generation result.
class AiVisionResult extends Equatable {
  final String summary;
  final double confidenceMatch;
  final List<String> tags;
  final String? suggestedTitle;
  final double? suggestedPrice;
  final String? suggestedCategory;
  final String? suggestedUnit;
  final DateTime analyzedAt;

  const AiVisionResult({
    required this.summary,
    required this.confidenceMatch,
    required this.tags,
    this.suggestedTitle,
    this.suggestedPrice,
    this.suggestedCategory,
    this.suggestedUnit,
    required this.analyzedAt,
  });

  @override
  List<Object?> get props => [
        summary,
        confidenceMatch,
        tags,
        suggestedTitle,
        suggestedPrice,
        suggestedCategory,
        suggestedUnit,
        analyzedAt,
      ];
}
