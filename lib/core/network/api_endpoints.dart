import 'dart:io';
import 'package:flutter/foundation.dart';

/// Centralized API endpoint constants and base URL resolver.
class ApiEndpoints {
  ApiEndpoints._();

  /// Resolves the appropriate base URL based on platform:
  /// - Android Emulator: http://10.0.2.2:5000 (routes to host machine localhost)
  /// - iOS Simulator, Desktop, Web: http://localhost:5000
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:5000';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:5000';
    } catch (_) {}
    return 'http://localhost:5000';
  }

  // Auth Routes
  static const String sendOtp = '/api/v1/auth/send-otp';
  static const String verifyOtp = '/api/v1/auth/verify-otp';
  static const String login = '/api/v1/auth/login';
  static const String me = '/api/v1/auth/me';

  // Account Routes
  static const String updateBusinessType = '/api/v1/account/business-type';
  static const String updatePrintingBilling = '/api/v1/account/printing-billing';
  static const String updateBusinessSetup = '/api/v1/account/business-setup';
  static const String updateLocationTax = '/api/v1/account/location-tax';

  // Products Routes
  static const String products = '/api/v1/products';

  // Parties / Clients Routes
  static const String parties = '/api/v1/parties';

  // Billing Routes
  static const String invoices = '/api/v1/billing/invoices';
}
