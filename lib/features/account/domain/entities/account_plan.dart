import '../../../../core/config/feature_flags.dart';

/// Account subscription tier driving optional Pro-only client affordances.
///
/// Entitlement for cloud backups is always enforced server-side (`403` when
/// not Pro); this client value only decides whether to show the cloud button.
enum AccountPlan {
  free,
  pro,
}

/// Holds the active client [AccountPlan], defaulting to [AccountPlan.free]
/// until populated by the backend account API, with a debug/test-only override.
class AccountPlanProvider {
  const AccountPlanProvider._();

  static AccountPlan? _debugOverride;

  static AccountPlan get current {
    if (FeatureFlags.isReleaseBuild) return AccountPlan.free;
    return _debugOverride ?? AccountPlan.free;
  }

  /// True only when both `--dart-define=ENABLE_CLOUD_UPLOAD=true` (in debug/test)
  /// AND the account plan is [AccountPlan.pro].
  static bool get isCloudUploadVisible =>
      FeatureFlags.enableCloudUpload && current == AccountPlan.pro;

  static void setDebugOverride(AccountPlan? plan) {
    if (FeatureFlags.isReleaseBuild) return;
    _debugOverride = plan;
  }

  static void resetDebugOverride() {
    _debugOverride = null;
  }
}
