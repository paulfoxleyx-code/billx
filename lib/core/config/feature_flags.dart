import 'package:flutter/foundation.dart';

/// Compile-time feature gates (`--dart-define`) ensuring unfinished or
/// dev-only capabilities are strictly disabled in release builds and off by
/// default until enabled.
///
/// Supported `--dart-define` flags:
/// - `ENABLE_SYNC`
/// - `ENABLE_AI_ASSISTANT`
/// - `ENABLE_USB_PRINTING`
/// - `ENABLE_DEMO_DATA`
/// - `ENABLE_CLOUD_UPLOAD`
class FeatureFlags {
  const FeatureFlags._();

  static const bool _enableSyncEnv =
      bool.fromEnvironment('ENABLE_SYNC', defaultValue: false);
  static const bool _enableAiAssistantEnv =
      bool.fromEnvironment('ENABLE_AI_ASSISTANT', defaultValue: false);
  static const bool _enableUsbPrintingEnv =
      bool.fromEnvironment('ENABLE_USB_PRINTING', defaultValue: false);
  static const bool _enableDemoDataEnv =
      bool.fromEnvironment('ENABLE_DEMO_DATA', defaultValue: false);
  static const bool _enableCloudUploadEnv =
      bool.fromEnvironment('ENABLE_CLOUD_UPLOAD', defaultValue: false);

  static bool? _isReleaseOverride;
  static bool? _enableSyncOverride;
  static bool? _enableAiAssistantOverride;
  static bool? _enableUsbPrintingOverride;
  static bool? _enableDemoDataOverride;
  static bool? _enableCloudUploadOverride;

  /// Overrides flags in unit/widget tests to exercise gated vs enabled paths
  /// and verify release-build suppression.
  @visibleForTesting
  static void setTestOverrides({
    bool? isReleaseOverride,
    bool? enableSync,
    bool? enableAiAssistant,
    bool? enableUsbPrinting,
    bool? enableDemoData,
    bool? enableCloudUpload,
  }) {
    _isReleaseOverride = isReleaseOverride;
    _enableSyncOverride = enableSync;
    _enableAiAssistantOverride = enableAiAssistant;
    _enableUsbPrintingOverride = enableUsbPrinting;
    _enableDemoDataOverride = enableDemoData;
    _enableCloudUploadOverride = enableCloudUpload;
  }

  @visibleForTesting
  static void resetTestOverrides() {
    _isReleaseOverride = null;
    _enableSyncOverride = null;
    _enableAiAssistantOverride = null;
    _enableUsbPrintingOverride = null;
    _enableDemoDataOverride = null;
    _enableCloudUploadOverride = null;
  }

  static bool get isReleaseBuild => _isReleaseOverride ?? !kDebugMode;

  /// Sync status UI & trigger action (always OFF in release until real backend
  /// sync & Pro pending queue are wired).
  static bool get enableSync {
    if (isReleaseBuild) return false;
    return _enableSyncOverride ?? _enableSyncEnv;
  }

  /// AI Vision insights entry points (always OFF in release until backed by
  /// an authenticated backend or Firebase AI Logic with App Check).
  static bool get enableAiAssistant {
    if (isReleaseBuild) return false;
    return _enableAiAssistantOverride ?? _enableAiAssistantEnv;
  }

  /// USB / Network POS printer option (always OFF in release while only
  /// Bluetooth thermal printing is implemented).
  static bool get enableUsbPrinting {
    if (isReleaseBuild) return false;
    return _enableUsbPrintingOverride ?? _enableUsbPrintingEnv;
  }

  /// Synthetic demo catalog/bills/parties seeding (always OFF in release).
  static bool get enableDemoData {
    if (isReleaseBuild) return false;
    return _enableDemoDataOverride ?? _enableDemoDataEnv;
  }

  /// Cloud Excel backup upload UI gate (`--dart-define=ENABLE_CLOUD_UPLOAD`,
  /// always OFF by default in release until server storage is integrated).
  static bool get enableCloudUpload {
    if (isReleaseBuild) return false;
    return _enableCloudUploadOverride ?? _enableCloudUploadEnv;
  }
}
