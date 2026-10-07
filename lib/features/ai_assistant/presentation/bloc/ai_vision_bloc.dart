import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/ai_vision_models.dart';
import '../../domain/repositories/ai_vision_repository.dart';
import 'ai_vision_event.dart';
import 'ai_vision_state.dart';

class AiVisionBloc extends Bloc<AiVisionEvent, AiVisionState> {
  final AiVisionRepository repository;

  AiVisionBloc({required this.repository}) : super(const AiVisionState()) {
    on<SelectPhotoEvent>(_onSelectPhoto);
    on<PickOrSnapPhotoEvent>(_onPickOrSnapPhoto);
    on<RemovePhotoEvent>(_onRemovePhoto);
    on<UpdatePromptEvent>(_onUpdatePrompt);
    on<ApplyPresetPromptEvent>(_onApplyPresetPrompt);
    on<ProcessAiVisionEvent>(_onProcessAiVision);
    on<ResetSessionEvent>(_onResetSession);
  }

  void _onSelectPhoto(SelectPhotoEvent event, Emitter<AiVisionState> emit) {
    emit(
      state.copyWith(
        selectedPhoto: event.photo,
        status: AiVisionStatus.imageLoaded,
        clearError: true,
      ),
    );
  }

  Future<void> _onPickOrSnapPhoto(
    PickOrSnapPhotoEvent event,
    Emitter<AiVisionState> emit,
  ) async {
    try {
      final photo = await repository.pickOrSnapPhoto(
        context: event.context,
        source: event.source,
      );
      if (photo != null) {
        emit(
          state.copyWith(
            selectedPhoto: photo,
            status: AiVisionStatus.imageLoaded,
            clearError: true,
            toastMessage: 'Photo loaded successfully',
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          errorMessage: 'Failed to load photo: $e',
          status: AiVisionStatus.error,
        ),
      );
    }
  }

  void _onRemovePhoto(RemovePhotoEvent event, Emitter<AiVisionState> emit) {
    emit(
      state.copyWith(
        clearPhoto: true,
        clearResult: true,
        status: AiVisionStatus.initial,
        toastMessage: 'Photo removed',
      ),
    );
  }

  void _onUpdatePrompt(UpdatePromptEvent event, Emitter<AiVisionState> emit) {
    emit(state.copyWith(promptText: event.prompt));
  }

  void _onApplyPresetPrompt(
    ApplyPresetPromptEvent event,
    Emitter<AiVisionState> emit,
  ) {
    emit(
      state.copyWith(
        activePreset: event.presetLabel,
        promptText: event.promptText,
      ),
    );
  }

  Future<void> _onProcessAiVision(
    ProcessAiVisionEvent event,
    Emitter<AiVisionState> emit,
  ) async {
    final photo = state.selectedPhoto;
    if (photo == null) {
      emit(
        state.copyWith(
          errorMessage: 'Please upload or snap a photo first.',
          status: AiVisionStatus.error,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: AiVisionStatus.processing,
        clearError: true,
      ),
    );

    try {
      final result = await repository.processVisionAndPrompt(
        photo: photo,
        prompt: state.promptText,
        preset: state.activePreset,
      );
      emit(
        state.copyWith(
          status: AiVisionStatus.success,
          result: result,
          toastMessage: 'AI analysis completed!',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: AiVisionStatus.error,
          errorMessage: 'Failed to process AI analysis: $e',
        ),
      );
    }
  }

  void _onResetSession(ResetSessionEvent event, Emitter<AiVisionState> emit) {
    emit(
      const AiVisionState(
        status: AiVisionStatus.imageLoaded,
        selectedPhoto: AiPhotoAsset.defaultSample,
        promptText: '',
      ),
    );
  }
}
