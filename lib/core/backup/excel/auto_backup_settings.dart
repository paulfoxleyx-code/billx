import 'package:shared_preferences/shared_preferences.dart';

/// User-configurable settings controlling automatic `.xlsx` backups.
class AutoBackupSettings {
  static const bool defaultEnabled = true;
  static const int defaultHour = 17; // 5:00 PM device local time
  static const int defaultMinute = 0;

  final bool enabled;
  final int hour;
  final int minute;

  const AutoBackupSettings({
    this.enabled = defaultEnabled,
    this.hour = defaultHour,
    this.minute = defaultMinute,
  });

  AutoBackupSettings normalized() {
    return AutoBackupSettings(
      enabled: enabled,
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
    );
  }

  AutoBackupSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
  }) {
    return AutoBackupSettings(
      enabled: enabled ?? this.enabled,
      hour: (hour ?? this.hour).clamp(0, 23),
      minute: (minute ?? this.minute).clamp(0, 59),
    );
  }

  /// Formats the configured local time as 12-hour clock text (e.g. `5:00 PM`).
  String formattedTime12h() {
    final safeHour = hour.clamp(0, 23);
    final safeMinute = minute.clamp(0, 59);
    final period = safeHour >= 12 ? 'PM' : 'AM';
    final displayHour = (safeHour % 12) == 0 ? 12 : (safeHour % 12);
    final paddedMinute = safeMinute.toString().padLeft(2, '0');
    return '$displayHour:$paddedMinute $period';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AutoBackupSettings &&
        other.enabled == enabled &&
        other.hour == hour &&
        other.minute == minute;
  }

  @override
  int get hashCode => Object.hash(enabled, hour, minute);

  @override
  String toString() =>
      'AutoBackupSettings(enabled: $enabled, time: ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')})';
}

/// Persists [AutoBackupSettings] inside device-local [SharedPreferences].
class AutoBackupSettingsStore {
  static const String enabledKey = 'billx_pref_auto_backup_enabled';
  static const String hourKey = 'billx_pref_auto_backup_hour';
  static const String minuteKey = 'billx_pref_auto_backup_minute';

  final Future<SharedPreferences> Function() _getSharedPreferences;

  AutoBackupSettingsStore({
    Future<SharedPreferences> Function()? getSharedPreferences,
  }) : _getSharedPreferences =
            getSharedPreferences ?? SharedPreferences.getInstance;

  Future<AutoBackupSettings> load({bool reload = false}) async {
    final prefs = await _getSharedPreferences();
    if (reload) {
      await prefs.reload();
    }
    final enabled = prefs.getBool(enabledKey) ?? AutoBackupSettings.defaultEnabled;
    final hour =
        (prefs.getInt(hourKey) ?? AutoBackupSettings.defaultHour).clamp(0, 23);
    final minute =
        (prefs.getInt(minuteKey) ?? AutoBackupSettings.defaultMinute).clamp(0, 59);
    return AutoBackupSettings(
      enabled: enabled,
      hour: hour,
      minute: minute,
    );
  }

  Future<AutoBackupSettings> save(AutoBackupSettings settings) async {
    final normalized = settings.normalized();
    final prefs = await _getSharedPreferences();
    await prefs.setBool(enabledKey, normalized.enabled);
    await prefs.setInt(hourKey, normalized.hour);
    await prefs.setInt(minuteKey, normalized.minute);
    return normalized;
  }

  Future<AutoBackupSettings> setEnabled(bool enabled) async {
    final current = await load();
    return save(current.copyWith(enabled: enabled));
  }

  Future<AutoBackupSettings> setScheduledTime({
    required int hour,
    required int minute,
  }) async {
    final current = await load();
    return save(current.copyWith(hour: hour, minute: minute));
  }
}
