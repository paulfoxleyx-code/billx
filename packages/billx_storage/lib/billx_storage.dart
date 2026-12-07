import 'package:flutter/services.dart';

/// Metadata for an app-owned backup file stored on Android external storage.
class AndroidOwnedBackupFile {
  final String id;
  final String name;
  final DateTime modifiedAt;
  final int sizeBytes;
  final String locationLabel;

  const AndroidOwnedBackupFile({
    required this.id,
    required this.name,
    required this.modifiedAt,
    required this.sizeBytes,
    required this.locationLabel,
  });

  factory AndroidOwnedBackupFile.fromMap(Map<Object?, Object?> raw) {
    final modifiedMs = (raw['modifiedAtMillis'] as num?)?.toInt() ?? 0;
    final size = (raw['sizeBytes'] as num?)?.toInt() ?? 0;
    return AndroidOwnedBackupFile(
      id: (raw['id'] ?? '').toString(),
      name: (raw['name'] ?? '').toString(),
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(modifiedMs, isUtc: true),
      sizeBytes: size,
      locationLabel: (raw['locationLabel'] ?? 'Documents/BillX').toString(),
    );
  }
}

/// Platform interface for BillX's `BillxStoragePlugin`.
///
/// Works safely from both the main UI isolate and headless background
/// `WorkManager` isolates because native storage operations use only
/// `applicationContext` (`FlutterPluginBinding`).
class BillxStoragePlatform {
  static const String channelName = 'com.salesmarker.in/billx_storage';
  static const MethodChannel _channel = MethodChannel(channelName);

  const BillxStoragePlatform._();

  static Future<int> getAndroidSdkInt() async {
    final sdk = await _channel.invokeMethod<int>('getAndroidSdkInt');
    return sdk ?? 0;
  }

  static Future<bool> hasLegacyWritePermission() async {
    final granted = await _channel.invokeMethod<bool>('hasLegacyWritePermission');
    return granted ?? false;
  }

  static Future<bool> requestLegacyWritePermission() async {
    final granted = await _channel.invokeMethod<bool>(
      'requestLegacyWritePermission',
    );
    return granted ?? false;
  }

  static Future<AndroidOwnedBackupFile> saveAutoBackup({
    required String fileName,
    required Uint8List bytes,
    String relativeDir = 'Documents/BillX',
    String mimeType =
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  }) async {
    final result = await _channel.invokeMapMethod<Object?, Object?>(
      'saveAutoBackup',
      <String, Object?>{
        'fileName': fileName,
        'bytes': bytes,
        'relativeDir': relativeDir,
        'mimeType': mimeType,
      },
    );
    if (result == null) {
      throw PlatformException(
        code: 'NULL_RESULT',
        message: 'saveAutoBackup returned null.',
      );
    }
    return AndroidOwnedBackupFile.fromMap(result);
  }

  static Future<List<AndroidOwnedBackupFile>> listOwnedBackups({
    String relativeDir = 'Documents/BillX',
  }) async {
    final items = await _channel.invokeListMethod<Object?>(
      'listOwnedBackups',
      <String, Object?>{'relativeDir': relativeDir},
    );
    if (items == null) return const [];
    return items
        .whereType<Map<Object?, Object?>>()
        .map(AndroidOwnedBackupFile.fromMap)
        .toList(growable: false);
  }

  static Future<bool> deleteOwnedBackup({required String id}) async {
    final deleted = await _channel.invokeMethod<bool>(
      'deleteOwnedBackup',
      <String, Object?>{'id': id},
    );
    return deleted ?? false;
  }
}
