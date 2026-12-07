import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

/// How a backup snapshot save was triggered.
enum BackupTrigger {
  manual,
  daily,
  logout;

  static BackupTrigger? tryParse(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final v in BackupTrigger.values) {
      if (v.name == normalized) return v;
    }
    return null;
  }
}

/// Persisted status summarizing recent Excel backup attempts.
class BackupStatus {
  final DateTime? lastSuccessAt;
  final DateTime? lastAttemptAt;
  final BackupTrigger? lastTrigger;
  final String? lastError;
  final String? lastLocationLabel;

  const BackupStatus({
    this.lastSuccessAt,
    this.lastAttemptAt,
    this.lastTrigger,
    this.lastError,
    this.lastLocationLabel,
  });

  static const BackupStatus empty = BackupStatus();

  bool get hasAttempt => lastAttemptAt != null;
  bool get isLastAttemptSuccess =>
      lastAttemptAt != null && (lastError == null || lastError!.trim().isEmpty);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'lastSuccessAt': lastSuccessAt?.toUtc().toIso8601String(),
      'lastAttemptAt': lastAttemptAt?.toUtc().toIso8601String(),
      'lastTrigger': lastTrigger?.name,
      'lastError': lastError,
      'lastLocationLabel': lastLocationLabel,
    };
  }

  factory BackupStatus.fromJson(Map<String, dynamic> json) {
    DateTime? parseTs(Object? raw) {
      if (raw == null) return null;
      return DateTime.tryParse(raw.toString())?.toUtc();
    }

    return BackupStatus(
      lastSuccessAt: parseTs(json['lastSuccessAt']),
      lastAttemptAt: parseTs(json['lastAttemptAt']),
      lastTrigger: BackupTrigger.tryParse(json['lastTrigger']?.toString()),
      lastError: (json['lastError']?.toString().trim().isEmpty ?? true)
          ? null
          : json['lastError'].toString(),
      lastLocationLabel:
          (json['lastLocationLabel']?.toString().trim().isEmpty ?? true)
              ? null
              : json['lastLocationLabel'].toString(),
    );
  }
}

/// Persists [BackupStatus] inside local device [SharedPreferences].
///
/// Device-only status key (`billx_excel_backup_status_v1`) is excluded from
/// exported backups.
class BackupStatusStore {
  static const String prefsKey = 'billx_excel_backup_status_v1';

  /// Broadcasts changes whenever any isolate/screen updates [BackupStatus] in
  /// this process so dashboard cards and settings stay synchronized.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  final Future<SharedPreferences> Function() _getSharedPreferences;
  final DateTime Function() _clock;

  BackupStatusStore({
    Future<SharedPreferences> Function()? getSharedPreferences,
    DateTime Function()? clock,
  })  : _getSharedPreferences =
            getSharedPreferences ?? SharedPreferences.getInstance,
        _clock = clock ?? DateTime.now;

  Future<BackupStatus> load() async {
    final prefs = await _getSharedPreferences();
    final raw = prefs.getString(prefsKey);
    if (raw == null || raw.trim().isEmpty) return BackupStatus.empty;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return BackupStatus.fromJson(decoded);
      }
    } catch (_) {}
    return BackupStatus.empty;
  }

  Future<BackupStatus> recordSuccess({
    required BackupTrigger trigger,
    required String locationLabel,
    DateTime? timestamp,
  }) async {
    final nowUtc = (timestamp ?? _clock()).toUtc();
    final status = BackupStatus(
      lastSuccessAt: nowUtc,
      lastAttemptAt: nowUtc,
      lastTrigger: trigger,
      lastError: null,
      lastLocationLabel: locationLabel,
    );
    await _save(status);
    return status;
  }

  Future<BackupStatus> recordFailure({
    required BackupTrigger trigger,
    required String error,
    String? locationLabel,
    DateTime? timestamp,
  }) async {
    final previous = await load();
    final nowUtc = (timestamp ?? _clock()).toUtc();
    final cleanError =
        error.trim().isEmpty ? 'Backup failed.' : error.trim();
    final status = BackupStatus(
      lastSuccessAt: previous.lastSuccessAt,
      lastAttemptAt: nowUtc,
      lastTrigger: trigger,
      lastError: cleanError,
      lastLocationLabel:
          (locationLabel != null && locationLabel.trim().isNotEmpty)
              ? locationLabel.trim()
              : previous.lastLocationLabel,
    );
    await _save(status);
    return status;
  }

  Future<void> _save(BackupStatus status) async {
    final prefs = await _getSharedPreferences();
    await prefs.setString(prefsKey, jsonEncode(status.toJson()));
    revision.value += 1;
  }
}
