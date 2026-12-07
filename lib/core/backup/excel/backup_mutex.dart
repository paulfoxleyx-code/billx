import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:path_provider/path_provider.dart';

/// Outcome returned by [BackupExecutionMutex.runIfIdle].
class BackupMutexResult<T> {
  final bool acquired;
  final T? value;

  const BackupMutexResult._({
    required this.acquired,
    this.value,
  });

  const BackupMutexResult.acquired(T value)
      : this._(acquired: true, value: value);

  const BackupMutexResult.skippedDuplicate()
      : this._(acquired: false, value: null);
}

/// Coordinates backup exports so two backups never execute simultaneously
/// across foreground catch-up, manual saves, pre-logout flows, or headless
/// background isolate runs.
///
/// Uses both an in-isolate async queue/active flag and an atomic exclusive lock
/// file in application support storage (`O_CREAT | O_EXCL` / `CREATE_NEW`,
/// with stale-lease recovery if a process crashed mid-backup).
class BackupExecutionMutex {
  static const String lockFileName = 'billx_excel_backup.lock';
  static const Duration defaultStaleLeaseAge = Duration(minutes: 10);
  static const Duration defaultExclusiveWaitTimeout = Duration(seconds: 60);
  static const Duration _pollInterval = Duration(milliseconds: 50);

  final Future<Directory?> Function() _lockParentDirProvider;
  final DateTime Function() _clock;
  final Duration staleLeaseAge;
  final Duration exclusiveWaitTimeout;

  bool _heldInIsolate = false;
  Future<void> _isolateQueueTail = Future<void>.value();
  int _nonceCounter = 0;

  BackupExecutionMutex({
    Future<Directory?> Function()? lockParentDirProvider,
    DateTime Function()? clock,
    this.staleLeaseAge = defaultStaleLeaseAge,
    this.exclusiveWaitTimeout = defaultExclusiveWaitTimeout,
  })  : _lockParentDirProvider =
            lockParentDirProvider ?? _defaultSupportDirProvider,
        _clock = clock ?? DateTime.now;

  /// Pure in-memory mutex without touching the local filesystem (for tests).
  factory BackupExecutionMutex.inMemory({
    DateTime Function()? clock,
    Duration exclusiveWaitTimeout = defaultExclusiveWaitTimeout,
  }) {
    return BackupExecutionMutex(
      lockParentDirProvider: () async => null,
      clock: clock,
      exclusiveWaitTimeout: exclusiveWaitTimeout,
    );
  }

  static Future<Directory?> _defaultSupportDirProvider() async {
    try {
      return await getApplicationSupportDirectory();
    } on MissingPluginException {
      // Fallback cleanly to in-isolate locking when path_provider is absent in
      // widget/unit tests.
      return null;
    } on UnimplementedError {
      return null;
    }
  }

  bool get isBusy => _heldInIsolate;

  /// Runs [action] only if no export is currently running anywhere.
  ///
  /// Duplicate triggers (e.g. background worker + resume catch-up firing at
  /// roughly the same moment) are ignored immediately without waiting.
  Future<BackupMutexResult<T>> runIfIdle<T>(Future<T> Function() action) async {
    if (_heldInIsolate) {
      return BackupMutexResult<T>.skippedDuplicate();
    }

    _heldInIsolate = true;
    _CrossIsolateLease? diskLease;
    try {
      diskLease = await _tryAcquireDiskLease();
      if (diskLease == null) {
        return BackupMutexResult<T>.skippedDuplicate();
      }
      final result = await action();
      return BackupMutexResult<T>.acquired(result);
    } finally {
      await _releaseDiskLease(diskLease);
      _heldInIsolate = false;
    }
  }

  /// Serializes [action] so interactive flows (such as `"Save to..."` or
  /// pre-logout backup) wait cleanly behind any active export rather than
  /// silently skipping.
  Future<T> runExclusive<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _isolateQueueTail = _isolateQueueTail.catchError((_) {}).then((_) async {
      while (_heldInIsolate) {
        await Future<void>.delayed(_pollInterval);
      }
      _heldInIsolate = true;
      _CrossIsolateLease? diskLease;
      try {
        diskLease = await _waitForDiskLease();
        final value = await action();
        if (!completer.isCompleted) {
          completer.complete(value);
        }
      } catch (e, st) {
        if (!completer.isCompleted) {
          completer.completeError(e, st);
        }
      } finally {
        await _releaseDiskLease(diskLease);
        _heldInIsolate = false;
      }
    });
    return completer.future;
  }

  Future<_CrossIsolateLease?> _tryAcquireDiskLease() async {
    final parentDir = await _lockParentDirProvider();
    if (parentDir == null) {
      // In-memory mode uses a sentinel non-null lease.
      return const _CrossIsolateLease.inMemory();
    }
    if (!await parentDir.exists()) {
      await parentDir.create(recursive: true);
    }

    final lockFile = File(_joinPath(parentDir.path, lockFileName));
    final acquired = _acquireFileAndStamp(lockFile);
    if (acquired != null) {
      return acquired;
    }

    // Check if an older crashed isolate left a stale lock file behind.
    if (await _isDiskLockStale(lockFile)) {
      try {
        await lockFile.delete();
      } catch (_) {}
      return _acquireFileAndStamp(lockFile);
    }
    return null;
  }

  Future<_CrossIsolateLease> _waitForDiskLease() async {
    final deadline = _clock().add(exclusiveWaitTimeout);
    while (true) {
      final lease = await _tryAcquireDiskLease();
      if (lease != null) return lease;
      if (!_clock().isBefore(deadline)) {
        throw TimeoutException(
          'Timed out waiting for active Excel backup lock to release.',
          exclusiveWaitTimeout,
        );
      }
      await Future<void>.delayed(_pollInterval);
    }
  }

  _CrossIsolateLease? _acquireFileAndStamp(File lockFile) {
    try {
      lockFile.createSync(recursive: false, exclusive: true);
    } on FileSystemException {
      return null;
    }

    _nonceCounter += 1;
    final token =
        '${pid}_${_clock().toUtc().microsecondsSinceEpoch}_$_nonceCounter';
    try {
      lockFile.writeAsStringSync(
        '${_clock().toUtc().toIso8601String()}|$token',
        flush: true,
      );
    } catch (_) {
      // Exclusive creation itself holds ownership; metadata is best-effort.
    }
    return _CrossIsolateLease(lockFile: lockFile, token: token);
  }

  Future<bool> _isDiskLockStale(File lockFile) async {
    try {
      if (!lockFile.existsSync()) return false;
      final nowUtc = _clock().toUtc();
      final raw = lockFile.readAsStringSync().trim();
      final parts = raw.split('|');
      final ts = DateTime.tryParse(parts.first)?.toUtc();
      if (ts != null) {
        return nowUtc.difference(ts) > staleLeaseAge;
      }
      final stat = lockFile.statSync();
      return nowUtc.difference(stat.modified.toUtc()) > staleLeaseAge;
    } catch (_) {
      return false;
    }
  }

  Future<void> _releaseDiskLease(_CrossIsolateLease? lease) async {
    if (lease == null || lease.isInMemory) return;
    final lockFile = lease.lockFile!;
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        if (!lockFile.existsSync()) return;
        final raw = lockFile.readAsStringSync().trim();
        final parts = raw.split('|');
        if (parts.length >= 2 && parts[1] != lease.token) {
          // Lock was already broken/reclaimed by another owner.
          return;
        }
        lockFile.deleteSync();
        return;
      } catch (_) {
        if (attempt < 4) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }
    }
  }

  static String _joinPath(String dir, String leaf) {
    final sep = Platform.pathSeparator;
    return dir.endsWith(sep) ? '$dir$leaf' : '$dir$sep$leaf';
  }
}

class _CrossIsolateLease {
  final File? lockFile;
  final String? token;

  const _CrossIsolateLease({
    required this.lockFile,
    required this.token,
  });

  const _CrossIsolateLease.inMemory()
      : lockFile = null,
        token = null;

  bool get isInMemory => lockFile == null;
}
