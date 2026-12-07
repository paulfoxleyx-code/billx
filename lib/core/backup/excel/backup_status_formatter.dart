import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backup_status.dart';
import 'backup_storage.dart';

/// Formatted one-line display model for [BackupActions].
class BackupLastSavedDisplay {
  final String text;
  final bool isNotSavedYet;
  final bool hasRecentError;

  const BackupLastSavedDisplay({
    required this.text,
    required this.isNotSavedYet,
    required this.hasRecentError,
  });
}

/// Pure formatting helpers for human-readable backup status lines and concise
/// error snackbars.
class BackupStatusFormatter {
  const BackupStatusFormatter._();

  /// Produces a single-line status string such as `"Last saved: Today 5:00 PM"`
  /// or `"Not saved yet"` when no successful backup has completed yet.
  static BackupLastSavedDisplay formatLastSaved(
    BackupStatus status, {
    DateTime? nowLocal,
  }) {
    final lastSuccessUtc = status.lastSuccessAt;
    if (lastSuccessUtc == null) {
      return BackupLastSavedDisplay(
        text: 'Not saved yet',
        isNotSavedYet: true,
        hasRecentError: status.lastError != null,
      );
    }

    final savedLocal = lastSuccessUtc.toLocal();
    final referenceLocal = nowLocal ?? DateTime.now();
    final savedDate = DateTime(savedLocal.year, savedLocal.month, savedLocal.day);
    final refDate = DateTime(
      referenceLocal.year,
      referenceLocal.month,
      referenceLocal.day,
    );
    final dayDelta = refDate.difference(savedDate).inDays;
    final timeText = DateFormat('h:mm a').format(savedLocal);

    final String dayLabel;
    if (dayDelta == 0) {
      dayLabel = 'Today';
    } else if (dayDelta == 1) {
      dayLabel = 'Yesterday';
    } else {
      dayLabel = DateFormat('d MMM yyyy').format(savedLocal);
    }

    return BackupLastSavedDisplay(
      text: 'Last saved: $dayLabel $timeText',
      isNotSavedYet: false,
      hasRecentError: status.lastError != null,
    );
  }

  /// Normalizes export/storage exceptions into short user-friendly snackbar text
  /// surfacing storage full, permission denial, or other failure reasons.
  static String formatFailureReason(Object error) {
    if (error is BackupStoragePermissionException) {
      return 'Save failed: storage permission not allowed.';
    }

    final raw = error
        .toString()
        .replaceFirst(RegExp(r'^(Exception|Bad state|StateError):\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final lower = raw.toLowerCase();

    if (lower.contains('storage full') ||
        lower.contains('disk full') ||
        lower.contains('no space') ||
        lower.contains('enospc')) {
      return 'Save failed: storage full.';
    }
    if (lower.contains('not allowed') ||
        lower.contains('permission denied') ||
        lower.contains('denied') ||
        lower.contains('eacces') ||
        lower.contains('eperm')) {
      return 'Save failed: permission not allowed.';
    }
    if (raw.isEmpty) {
      return 'Save failed.';
    }
    final shortReason = raw.length > 90 ? '${raw.substring(0, 87)}...' : raw;
    return 'Save failed: $shortReason';
  }
}

/// Persists a device-local flag so the sensitive-contents notice is surfaced
/// only once on the user's first manual `"Save to..."` export.
class FirstManualSaveNoticeStore {
  static const String prefsKey = 'billx_pref_first_manual_save_notice_shown';
  static const String noticeText =
      'This file contains your customers and sales. Keep it safe.';

  final Future<SharedPreferences> Function() _getSharedPreferences;

  FirstManualSaveNoticeStore({
    Future<SharedPreferences> Function()? getSharedPreferences,
  }) : _getSharedPreferences =
            getSharedPreferences ?? SharedPreferences.getInstance;

  Future<bool> hasShown() async {
    final prefs = await _getSharedPreferences();
    return prefs.getBool(prefsKey) ?? false;
  }

  /// Returns `true` only the first time a manual save succeeds, and persists the
  /// shown marker immediately.
  Future<bool> consumeIfFirstSave() async {
    final prefs = await _getSharedPreferences();
    final alreadyShown = prefs.getBool(prefsKey) ?? false;
    if (alreadyShown) return false;
    await prefs.setBool(prefsKey, true);
    return true;
  }
}
