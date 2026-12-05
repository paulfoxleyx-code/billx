import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_text_styles.dart';
import 'thermal_printer_service.dart';

/// Centralized service to manage runtime Camera permission across Android and
/// iOS. Photo selection uses the system Photo Picker (`image_picker`), so
/// broad photo library / storage permissions are never requested.
class AppPermissionService {
  AppPermissionService._();

  static const String _prefKeyFirstLaunchPermissionsPrompted =
      'billx_pref_first_launch_permissions_prompted';

  /// Check if the first-time permission onboarding dialog should be displayed,
  /// and show it if not already shown.
  static Future<void> checkAndPromptFirstLaunchPermissions(
      BuildContext context) async {
    // Only prompt on mobile platforms (Android and iOS)
    if (!Platform.isAndroid && !Platform.isIOS) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyPrompted =
          prefs.getBool(_prefKeyFirstLaunchPermissionsPrompted) ?? false;

      if (!alreadyPrompted && context.mounted) {
        await prefs.setBool(_prefKeyFirstLaunchPermissionsPrompted, true);
        if (context.mounted) {
          await showFirstLaunchPermissionDialog(context);
        }
      }
    } catch (e) {
      debugPrint('Error checking first-launch permissions: $e');
    }
  }

  /// Displays a friendly, modern onboarding modal explaining why permissions
  /// are required before triggering the native OS permission popups.
  static Future<void> showFirstLaunchPermissionDialog(
      BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.security_rounded,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Permissions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BillX uses privacy-preserving system pickers for gallery photos and only asks permission for the camera when needed:',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF475569),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              _permissionBullet(
                icon: Icons.camera_alt_rounded,
                title: 'Camera',
                description:
                    'To capture live photos for logos and profile pictures.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Not Now',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await requestAllMediaPermissions();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
                elevation: 0,
              ),
              child: const Text(
                'Continue & Allow',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  static Widget _permissionBullet({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primaryBlue, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Requests camera permission (Photo selection relies on the system photo
  /// picker and requires no storage or photo-library permission).
  static Future<void> requestAllMediaPermissions() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final status = await Permission.camera.request();
      debugPrint('Requested startup camera permission: $status');
    }
  }

  /// Explicitly requests camera permission before opening the camera.
  static Future<bool> requestCameraPermission(BuildContext context) async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;

    final status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) {
      return true;
    }

    if (status.isPermanentlyDenied && context.mounted) {
      _showPermissionDeniedDialog(
        context,
        permissionName: 'Camera',
        rationale:
            'Camera permission is required to take live photos. Please enable it in Settings.',
      );
    }
    return false;
  }

  /// System Photo Picker (`image_picker`) does not require `READ_MEDIA_IMAGES`,
  /// `Permission.photos`, or `Permission.storage`. Always returns `true` so
  /// gallery selection proceeds straight to the OS picker.
  static Future<bool> requestPhotosPermission(BuildContext context) async {
    return true;
  }

  /// Requests Bluetooth runtime permissions required for discovering and
  /// printing to thermal POS printers, showing an App Settings dialog if
  /// permanently denied.
  static Future<bool> requestBluetoothPermissions(BuildContext context) async {
    final granted = await ThermalPrinterService.instance.requestPermissions();
    if (granted) return true;

    final permanentlyDenied =
        await ThermalPrinterService.instance.isPermissionPermanentlyDenied();
    if (permanentlyDenied && context.mounted) {
      _showPermissionDeniedDialog(
        context,
        permissionName: 'Bluetooth',
        rationale:
            'Bluetooth (Nearby devices) permission is required to discover and connect to thermal printers. Please enable it in Settings.',
      );
    }
    return false;
  }

  /// Opens the OS App Settings page so the user can grant denied permissions.
  static Future<bool> openSystemSettings() => openAppSettings();

  static void _showPermissionDeniedDialog(
    BuildContext context, {
    required String permissionName,
    required String rationale,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$permissionName Permission Needed'),
        content: Text(rationale),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
