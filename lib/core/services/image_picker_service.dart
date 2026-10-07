import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'app_permission_service.dart';

/// Centralized image picking service that combines runtime permission handling
/// with camera and gallery selection for iOS and Android.
class ImagePickerService {
  ImagePickerService._();

  static final ImagePicker _picker = ImagePicker();

  /// Optional test hook to mock image picking in widget/unit tests.
  @visibleForTesting
  static Future<File?> Function(BuildContext context, ImageSource source)? mockPicker;

  /// Picks an image from the user's device photo gallery.
  static Future<File?> pickImageFromGallery(BuildContext context) async {
    if (mockPicker != null) {
      return mockPicker!(context, ImageSource.gallery);
    }
    final hasPermission =
        await AppPermissionService.requestPhotosPermission(context);
    if (!hasPermission) return null;

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        return File(pickedFile.path);
      }
    } catch (e) {
      debugPrint('Error picking image from gallery: $e');
    }
    return null;
  }

  /// Captures a live photo using the device camera.
  static Future<File?> takePhotoWithCamera(BuildContext context) async {
    if (mockPicker != null) {
      return mockPicker!(context, ImageSource.camera);
    }
    final hasPermission =
        await AppPermissionService.requestCameraPermission(context);
    if (!hasPermission) return null;

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        return File(pickedFile.path);
      }
    } catch (e) {
      debugPrint('Error taking photo with camera: $e');
    }
    return null;
  }

  /// Browses files / documents for an image file.
  static Future<File?> browseImageFiles(BuildContext context) async {
    return pickImageFromGallery(context);
  }

  /// Opens an action sheet with options:
  /// - Take Live Photo
  /// - Choose from Gallery
  /// - Remove Photo (if existing)
  static Future<void> showImagePickerOptionsModal(
    BuildContext context, {
    required ValueChanged<File> onImageSelected,
    VoidCallback? onRemovePhoto,
    bool hasExistingPhoto = false,
    String title = 'Select Photo',
  }) async {
    await showModalBottomSheet<void>(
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
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),

                // Option 1: Take Live Photo
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        color: AppColors.primaryBlue, size: 22),
                  ),
                  title: const Text(
                    'Take Live Photo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  subtitle: const Text(
                    'Use camera to capture right now',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final file = await takePhotoWithCamera(context);
                    if (file != null) {
                      onImageSelected(file);
                    }
                  },
                ),

                // Option 2: Pick from Gallery
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.photo_library_rounded,
                        color: Color(0xFF16A34A), size: 22),
                  ),
                  title: const Text(
                    'Choose from Gallery',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  subtitle: const Text(
                    'Select existing image from photo library',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final file = await pickImageFromGallery(context);
                    if (file != null) {
                      onImageSelected(file);
                    }
                  },
                ),

                // Option 3: Remove Photo (if existing)
                if (hasExistingPhoto && onRemovePhoto != null) ...[
                  const Divider(height: 16, color: Color(0xFFF1F5F9)),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.delete_outline_rounded,
                          color: Color(0xFFDC2626), size: 22),
                    ),
                    title: const Text(
                      'Remove Photo',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      onRemovePhoto();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
