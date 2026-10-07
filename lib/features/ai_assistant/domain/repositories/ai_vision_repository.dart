import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import '../entities/ai_vision_models.dart';

abstract class AiVisionRepository {
  Future<AiVisionResult> processVisionAndPrompt({
    required AiPhotoAsset photo,
    String? prompt,
    String? preset,
  });

  Future<AiPhotoAsset?> pickOrSnapPhoto({
    required BuildContext context,
    required ImageSource source,
  });
}
