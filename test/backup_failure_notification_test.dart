import 'package:billx/core/services/notifications/app_notification_manager.dart';
import 'package:billx/core/services/notifications/firebase_notification_service.dart';
import 'package:billx/core/services/notifications/local_notification_service.dart';
import 'package:billx/core/services/notifications/notification_channels.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');

  late List<MethodCall> recordedCalls;

  setUp(() {
    recordedCalls = <MethodCall>[];
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      recordedCalls.add(call);
      if (call.method == 'initialize') {
        return true;
      }
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('NotificationChannels defines billx_backup_channel metadata', () {
    expect(NotificationChannels.backupChannelId, 'billx_backup_channel');
    expect(NotificationChannels.backupChannelName, isNotEmpty);
    expect(NotificationChannels.backupChannelDesc, isNotEmpty);
  });

  test('registers billx_backup_channel on Android and dispatches failure alert cleanly',
      () async {
    final local = LocalNotificationService();
    final manager = AppNotificationManager(
      localService: local,
      firebaseService: FirebaseNotificationService(local),
    );

    final longReason = 'Permission denied while writing backup ' * 8;
    await manager.notifyBackupFailed(reason: longReason);

    final createCalls = recordedCalls
        .where((c) => c.method == 'createNotificationChannel')
        .toList();
    expect(
      createCalls.any((c) {
        final args = Map<Object?, Object?>.from(c.arguments as Map);
        return args['id'] == 'billx_backup_channel';
      }),
      isTrue,
    );

    final showCalls =
        recordedCalls.where((c) => c.method == 'show').toList();
    expect(showCalls, hasLength(1));
    final args = Map<Object?, Object?>.from(showCalls.single.arguments as Map);
    expect(args['id'], LocalNotificationService.backupFailureNotificationId);
    expect(args['title'], 'Automatic Backup Failed');
    expect(args['payload'], 'backup_failed');
    final body = args['body'] as String;
    expect(body.length, lessThanOrEqualTo(140));
    expect(body.endsWith('...'), isTrue);

    final platformSpecifics = Map<Object?, Object?>.from(
      (args['platformSpecifics'] as Map?) ?? const <Object?, Object?>{},
    );
    expect(
      platformSpecifics['channelId'] ?? args['channelId'],
      'billx_backup_channel',
    );
  });

  test('notifyBackupFailed falls back to generic message when reason is blank',
      () async {
    final local = LocalNotificationService();
    await local.initialize();
    await local.showBackupFailureNotification(reason: '   \n  ');

    final showCalls =
        recordedCalls.where((c) => c.method == 'show').toList();
    expect(showCalls, hasLength(1));
    final args = Map<Object?, Object?>.from(showCalls.single.arguments as Map);
    expect(
      args['body'],
      'Automatic Excel backup failed. Open BillX to save a backup manually.',
    );
  });

  test('notifyBackupFailed skips cleanly on Windows desktop without channel calls',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final local = LocalNotificationService();
    final manager = AppNotificationManager(
      localService: local,
      firebaseService: FirebaseNotificationService(local),
    );

    await manager.notifyBackupFailed(reason: 'Storage full');
    expect(recordedCalls, isEmpty);
    expect(local.isInitialized, isFalse);
  });
}
