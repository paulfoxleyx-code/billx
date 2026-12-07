import 'auto_backup_settings.dart';
import 'backup_status.dart';

/// Pure scheduling rules for BillX daily Excel backups and start/resume catch-up.
class BackupSchedulePolicy {
  const BackupSchedulePolicy._();

  /// Returns the scheduled target [DateTime] in device local time on
  /// [localDate]'s calendar day.
  static DateTime scheduledTargetForDate(
    DateTime localDate,
    AutoBackupSettings settings,
  ) {
    final normalized = settings.normalized();
    return DateTime(
      localDate.year,
      localDate.month,
      localDate.day,
      normalized.hour,
      normalized.minute,
    );
  }

  /// Computes the next local occurrence of [settings]'s configured time strictly
  /// after [nowLocal] (unless today's occurrence has not passed yet, in which
  /// case today's target is returned).
  static DateTime nextScheduledRunLocal({
    required DateTime nowLocal,
    required AutoBackupSettings settings,
  }) {
    final todayTarget = scheduledTargetForDate(nowLocal, settings);
    if (nowLocal.isBefore(todayTarget)) {
      return todayTarget;
    }
    final tomorrowLocal = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day + 1,
      todayTarget.hour,
      todayTarget.minute,
    );
    return tomorrowLocal;
  }

  /// Initial delay passed to the OS one-off scheduler from [nowLocal].
  static Duration nextInitialDelay({
    required DateTime nowLocal,
    required AutoBackupSettings settings,
  }) {
    final nextRun = nextScheduledRunLocal(
      nowLocal: nowLocal,
      settings: settings,
    );
    final diff = nextRun.difference(nowLocal);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Returns `true` when catch-up auto-backup should execute on app start or
  /// resume:
  /// - auto-save is enabled,
  /// - today's configured local time has passed (`nowLocal >= todayTarget`), and
  /// - there has been no successful backup recorded at or after `todayTarget`.
  static bool shouldRunCatchUp({
    required AutoBackupSettings settings,
    required BackupStatus status,
    required DateTime nowLocal,
  }) {
    if (!settings.enabled) return false;
    final todayTarget = scheduledTargetForDate(nowLocal, settings);
    if (nowLocal.isBefore(todayTarget)) return false;

    final lastSuccessUtc = status.lastSuccessAt;
    if (lastSuccessUtc == null) return true;
    final lastSuccessLocal = lastSuccessUtc.toLocal();
    return lastSuccessLocal.isBefore(todayTarget);
  }
}
