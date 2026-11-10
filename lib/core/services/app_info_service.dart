import 'package:package_info_plus/package_info_plus.dart';

/// Centralized service to retrieve runtime application version and package info.
/// Reads directly from the platform package info populated by `pubspec.yaml`.
class AppInfoService {
  AppInfoService._();
  static final AppInfoService instance = AppInfoService._();

  PackageInfo? _packageInfo;

  /// Initializes package information asynchronously.
  Future<void> init() async {
    try {
      _packageInfo = await PackageInfo.fromPlatform();
    } catch (_) {
      // Fallback in tests or unsupported environments
    }
  }

  /// Synchronous version getter, falling back to cached or default '1.0.0'.
  String get version => _packageInfo?.version.isNotEmpty == true
      ? _packageInfo!.version
      : '1.0.0';

  /// Synchronous build number getter, falling back to cached or default '1'.
  String get buildNumber => _packageInfo?.buildNumber.isNotEmpty == true
      ? _packageInfo!.buildNumber
      : '1';

  /// App name getter (e.g. "SM BillX").
  String get appName => _packageInfo?.appName.isNotEmpty == true
      ? _packageInfo!.appName
      : 'SM BillX';

  /// Full formatted version string (e.g. "Version 1.0.0").
  String get formattedVersion => 'Version $version';

  /// Asynchronous getter that loads info on-demand if not yet cached.
  Future<String> getAppVersion() async {
    if (_packageInfo != null && _packageInfo!.version.isNotEmpty) {
      return _packageInfo!.version;
    }
    try {
      _packageInfo = await PackageInfo.fromPlatform();
      return _packageInfo?.version.isNotEmpty == true
          ? _packageInfo!.version
          : '1.0.0';
    } catch (_) {
      return '1.0.0';
    }
  }

  /// For unit & widget testing: allows injecting a custom or mock PackageInfo.
  void setPackageInfoForTesting(PackageInfo info) {
    _packageInfo = info;
  }
}
