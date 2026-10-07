import 'package:equatable/equatable.dart';
import '../../domain/entities/ai_vision_models.dart';

enum AiVisionStatus { initial, imageLoaded, processing, success, error }

class AiVisionState extends Equatable {
  final AiVisionStatus status;
  final AiPhotoAsset? selectedPhoto;
  final String promptText;
  final String? activePreset;
  final AiVisionResult? result;
  final String? errorMessage;
  final String? toastMessage;

  const AiVisionState({
    this.status = AiVisionStatus.imageLoaded,
    this.selectedPhoto = AiPhotoAsset.defaultSample,
    this.promptText = '',
    this.activePreset,
    this.result,
    this.errorMessage,
    this.toastMessage,
  });

  bool get isProcessing => status == AiVisionStatus.processing;
  bool get hasPhoto => selectedPhoto != null;
  bool get hasResult => result != null;

  AiVisionState copyWith({
    AiVisionStatus? status,
    AiPhotoAsset? selectedPhoto,
    bool clearPhoto = false,
    String? promptText,
    String? activePreset,
    bool clearPreset = false,
    AiVisionResult? result,
    bool clearResult = false,
    String? errorMessage,
    bool clearError = false,
    String? toastMessage,
    bool clearToast = false,
  }) {
    return AiVisionState(
      status: status ?? this.status,
      selectedPhoto: clearPhoto ? null : (selectedPhoto ?? this.selectedPhoto),
      promptText: promptText ?? this.promptText,
      activePreset: clearPreset ? null : (activePreset ?? this.activePreset),
      result: clearResult ? null : (result ?? this.result),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      toastMessage: clearToast ? null : (toastMessage ?? this.toastMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        selectedPhoto,
        promptText,
        activePreset,
        result,
        errorMessage,
        toastMessage,
      ];
}
