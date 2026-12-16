import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_channels.dart';

class LocalNotificationService {
  static const int backupFailureNotificationId = 9042;

  final FlutterLocalNotificationsPlugin _notificationsPlugin;

  LocalNotificationService({
    FlutterLocalNotificationsPlugin? notificationsPlugin,
  }) : _notificationsPlugin =
            notificationsPlugin ?? FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (_isInitialized) return;
    if (!isSupportedPlatform) {
      debugPrint(
          'LocalNotificationService skipped on unsupported platform ($defaultTargetPlatform).');
      return;
    }

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Local notification clicked: ${response.payload}');
        },
      );

      // Create Android Notification Channels
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

        if (androidImpl != null) {
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationChannels.inventoryChannelId,
              NotificationChannels.inventoryChannelName,
              description: NotificationChannels.inventoryChannelDesc,
              importance: Importance.high,
              playSound: true,
            ),
          );

          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationChannels.salesChannelId,
              NotificationChannels.salesChannelName,
              description: NotificationChannels.salesChannelDesc,
              importance: Importance.high,
              playSound: true,
            ),
          );

          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationChannels.adminChannelId,
              NotificationChannels.adminChannelName,
              description: NotificationChannels.adminChannelDesc,
              importance: Importance.high,
              playSound: true,
            ),
          );

          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationChannels.backupChannelId,
              NotificationChannels.backupChannelName,
              description: NotificationChannels.backupChannelDesc,
              importance: Importance.high,
              playSound: true,
            ),
          );
        }
      }

      _isInitialized = true;
      debugPrint('LocalNotificationService initialized successfully.');
    } catch (e, stack) {
      debugPrint('LocalNotificationService init error: $e\n$stack');
    }
  }

  /// Generic display notification method
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    String? channelDescription,
    String? payload,
    Importance importance = Importance.high,
    Priority priority = Priority.high,
  }) async {
    if (!isSupportedPlatform || !_isInitialized) {
      debugPrint(
          'LocalNotificationService not active on this platform; skipping notification.');
      return;
    }
    try {
      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: importance,
        priority: priority,
        icon: '@mipmap/ic_launcher',
        playSound: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing local notification: $e');
    }
  }

  /// In-app notification: Product Added
  Future<void> showProductAddedNotification({
    required String productName,
    required double price,
    int? productId,
  }) async {
    final int id = productId ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    await showNotification(
      id: id,
      title: 'Product Added Successfully',
      body: '$productName (₹${price.toStringAsFixed(2)}) has been added to inventory.',
      channelId: NotificationChannels.inventoryChannelId,
      channelName: NotificationChannels.inventoryChannelName,
      channelDescription: NotificationChannels.inventoryChannelDesc,
      payload: 'product_$id',
    );
  }

  /// In-app notification: Low Stock Warning
  Future<void> showLowStockNotification({
    required String productName,
    required int remainingStock,
    int? productId,
  }) async {
    final int id =
        (productId != null) ? (productId + 10000) : (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    await showNotification(
      id: id,
      title: '⚠️ Low Stock Alert',
      body: '$productName is running low! Only $remainingStock units remaining.',
      channelId: NotificationChannels.inventoryChannelId,
      channelName: NotificationChannels.inventoryChannelName,
      channelDescription: NotificationChannels.inventoryChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      payload: 'stock_$id',
    );
  }

  /// In-app notification: Near-Expiry / Expired Batch Warning
  Future<void> showNearExpiryNotification({
    required String productName,
    required String batchNumber,
    required int daysRemaining,
    int? batchHashId,
  }) async {
    final int id = (batchHashId != null)
        ? (batchHashId + 20000)
        : (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final statusText = daysRemaining < 0
        ? 'expired ${daysRemaining.abs()} day(s) ago'
        : (daysRemaining == 0
            ? 'expires today'
            : 'expires in $daysRemaining day(s)');
    await showNotification(
      id: id,
      title: daysRemaining < 0 ? '🚫 Expired Batch Alert' : '⏳ Near-Expiry Alert',
      body: '$productName (Batch $batchNumber) $statusText.',
      channelId: NotificationChannels.inventoryChannelId,
      channelName: NotificationChannels.inventoryChannelName,
      channelDescription: NotificationChannels.inventoryChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      payload: 'expiry_$id',
    );
  }

  /// In-app notification: Invoice Generated
  Future<void> showBillCreatedNotification({
    required String invoiceNumber,
    required double totalAmount,
  }) async {
    final int id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await showNotification(
      id: id,
      title: 'Invoice Generated',
      body: 'Invoice #$invoiceNumber created for ₹${totalAmount.toStringAsFixed(2)}.',
      channelId: NotificationChannels.salesChannelId,
      channelName: NotificationChannels.salesChannelName,
      channelDescription: NotificationChannels.salesChannelDesc,
      payload: 'invoice_$invoiceNumber',
    );
  }

  /// In-app notification: Payment Collected
  Future<void> showPaymentCollectedNotification({
    required String customerName,
    required double amount,
  }) async {
    final int id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await showNotification(
      id: id,
      title: 'Payment Received',
      body: 'Received ₹${amount.toStringAsFixed(2)} from $customerName.',
      channelId: NotificationChannels.salesChannelId,
      channelName: NotificationChannels.salesChannelName,
      channelDescription: NotificationChannels.salesChannelDesc,
      payload: 'payment_$customerName',
    );
  }

  /// Failure alert shown ONLY when a background or scheduled Excel backup fails.
  Future<void> showBackupFailureNotification({
    required String reason,
  }) async {
    if (!isSupportedPlatform) return;
    if (!_isInitialized) {
      await initialize();
    }
    final normalized = reason.replaceAll(RegExp(r'\s+'), ' ').trim();
    final summary = normalized.isEmpty
        ? 'Automatic Excel backup failed. Open BillX to save a backup manually.'
        : (normalized.length > 140
            ? '${normalized.substring(0, 137)}...'
            : normalized);
    await showNotification(
      id: backupFailureNotificationId,
      title: 'Automatic Backup Failed',
      body: summary,
      channelId: NotificationChannels.backupChannelId,
      channelName: NotificationChannels.backupChannelName,
      channelDescription: NotificationChannels.backupChannelDesc,
      payload: 'backup_failed',
    );
  }
}
