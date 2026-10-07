import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/entities/ai_vision_models.dart';

abstract class AiVisionEvent extends Equatable {
  const AiVisionEvent();

  @override
  List<Object?> get props => [];
}

class SelectPhotoEvent extends AiVisionEvent {
  final AiPhotoAsset photo;

  const SelectPhotoEvent(this.photo);

  @override
  List<Object?> get props => [photo];
}

class PickOrSnapPhotoEvent extends AiVisionEvent {
  final BuildContext context;
  final ImageSource source;

  const PickOrSnapPhotoEvent({required this.context, required this.source});

  @override
  List<Object?> get props => [source];
}

class RemovePhotoEvent extends AiVisionEvent {
  const RemovePhotoEvent();
}

class UpdatePromptEvent extends AiVisionEvent {
  final String prompt;

  const UpdatePromptEvent(this.prompt);

  @override
  List<Object?> get props => [prompt];
}

class ApplyPresetPromptEvent extends AiVisionEvent {
  final String presetLabel;
  final String promptText;

  const ApplyPresetPromptEvent({
    required this.presetLabel,
    required this.promptText,
  });

  @override
  List<Object?> get props => [presetLabel, promptText];
}

class ProcessAiVisionEvent extends AiVisionEvent {
  const ProcessAiVisionEvent();
}

class ResetSessionEvent extends AiVisionEvent {
  const ResetSessionEvent();
}
