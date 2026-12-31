import 'package:flutter/foundation.dart';
import 'local_notification_service.dart';
import 'firebase_notification_service.dart';

/// Unified Facade for all Notifications in BillX (SOLID / Facade pattern)
class AppNotificationManager {
  final LocalNotificationService localService;
  final FirebaseNotificationService firebaseService;

  AppNotificationManager({
    required this.localService,
    required this.firebaseService,
  });

  /// Initializes local offline notifications without triggering any network
  /// or Firebase Cloud Messaging calls.
  Future<void> initializeLocal() async {
    await localService.initialize();
    debugPrint('AppNotificationManager local notifications initialized.');
  }

  /// Initialize notification services (local always; Firebase only if online).
  Future<void> initialize() async {
    await localService.initialize();
    await firebaseService.initialize();
    debugPrint('AppNotificationManager fully initialized.');
  }

  // --- Local In-App Events ---

  /// Trigger local notification when a product is added
  Future<void> notifyProductAdded({
    required String productName,
    required double price,
    int? productId,
  }) async {
    await localService.showProductAddedNotification(
      productName: productName,
      price: price,
      productId: productId,
    );
  }

  /// Trigger local notification when inventory stock is low
  Future<void> notifyLowStock({
    required String productName,
    required int remainingStock,
    int? productId,
  }) async {
    await localService.showLowStockNotification(
      productName: productName,
      remainingStock: remainingStock,
      productId: productId,
    );
  }

  /// Trigger local notification when a batch is near expiry or expired
  Future<void> notifyNearExpiry({
    required String productName,
    required String batchNumber,
    required int daysRemaining,
    int? batchHashId,
  }) async {
    await localService.showNearExpiryNotification(
      productName: productName,
      batchNumber: batchNumber,
      daysRemaining: daysRemaining,
      batchHashId: batchHashId,
    );
  }

  /// Trigger local notification when an invoice is generated
  Future<void> notifyBillCreated({
    required String invoiceNumber,
    required double totalAmount,
  }) async {
    await localService.showBillCreatedNotification(
      invoiceNumber: invoiceNumber,
      totalAmount: totalAmount,
    );
  }

  /// Trigger local notification when a payment is collected
  Future<void> notifyPaymentCollected({
    required String customerName,
    required double amount,
  }) async {
    await localService.showPaymentCollectedNotification(
      customerName: customerName,
      amount: amount,
    );
  }

  /// Trigger local notification ONLY when an automatic or scheduled Excel backup fails.
  Future<void> notifyBackupFailed({
    required String reason,
  }) async {
    await localService.showBackupFailureNotification(reason: reason);
  }

  // --- Admin & Firebase Cloud Messaging ---

  /// Get device FCM token for server registration
  String? get adminFcmToken => firebaseService.fcmToken;

  /// Subscribe to custom admin topic (returns false if offline/unavailable).
  Future<bool> subscribeToAdminTopic(String topic) async {
    return firebaseService.subscribeToTopic(topic);
  }

  /// Unsubscribe from custom admin topic (returns false if offline/unavailable).
  Future<bool> unsubscribeFromAdminTopic(String topic) async {
    return firebaseService.unsubscribeFromTopic(topic);
  }
}
