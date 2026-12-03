import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'local_notification_service.dart';
import 'notification_channels.dart';

/// Top-level background message handler required by FirebaseMessaging
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling background Firebase message: ${message.messageId}');
}

class FirebaseNotificationService {
  final LocalNotificationService _localNotificationService;

  FirebaseNotificationService(this._localNotificationService);

  FirebaseMessaging? get _messaging {
    try {
      if (Firebase.apps.isNotEmpty) {
        return FirebaseMessaging.instance;
      }
    } catch (_) {}
    return null;
  }

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (_isInitialized) return;
    if (!isSupportedPlatform) {
      debugPrint(
          'FirebaseNotificationService skipped on unsupported platform ($defaultTargetPlatform).');
      return;
    }

    final messaging = _messaging;
    if (messaging == null) {
      debugPrint(
          'Firebase not configured or in test mode; skipping FirebaseNotificationService.');
      return;
    }

    try {
      // 1. Request permission for iOS & Android 13+
      final NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint(
          'Firebase Notification Permission Status: ${settings.authorizationStatus}');

      // 2. Fetch and log device FCM Token
      try {
        _fcmToken = await messaging.getToken();
        debugPrint('FCM Device Token: $_fcmToken');
      } catch (e) {
        debugPrint('Error getting FCM token: $e');
      }

      // Listen for token refresh
      messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        debugPrint('FCM Token Refreshed: $newToken');
      });

      // 3. Set foreground presentation options for iOS
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 4. Foreground Message Listener: Display using LocalNotificationService
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint(
            'Received foreground FCM message: ${message.notification?.title}');
        final notification = message.notification;
        if (notification != null) {
          _localNotificationService.showNotification(
            id: message.hashCode,
            title: notification.title ?? 'Admin Notification',
            body: notification.body ?? '',
            channelId: NotificationChannels.adminChannelId,
            channelName: NotificationChannels.adminChannelName,
            channelDescription: NotificationChannels.adminChannelDesc,
            payload: message.data.toString(),
          );
        }
      });

      // 5. App Opened via notification tap
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('App opened from notification: ${message.data}');
      });

      // 6. Set background handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // 7. Subscribe to default admin topic
      await subscribeToTopic('admin_notifications');

      _isInitialized = true;
      debugPrint('FirebaseNotificationService initialized successfully.');
    } catch (e, stack) {
      debugPrint('FirebaseNotificationService init error: $e\n$stack');
    }
  }

  /// Subscribe to specific admin or branch topic
  Future<void> subscribeToTopic(String topic) async {
    if (!isSupportedPlatform) return;
    final messaging = _messaging;
    if (messaging == null) return;
    try {
      await messaging.subscribeToTopic(topic);
      debugPrint('Subscribed to topic: $topic');
    } catch (e) {
      debugPrint('Error subscribing to topic $topic: $e');
    }
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    if (!isSupportedPlatform) return;
    final messaging = _messaging;
    if (messaging == null) return;
    try {
      await messaging.unsubscribeFromTopic(topic);
      debugPrint('Unsubscribed from topic: $topic');
    } catch (e) {
      debugPrint('Error unsubscribing from topic $topic: $e');
    }
  }
}
