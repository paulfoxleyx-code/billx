import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// On-demand internet reachability helper for genuinely online operations.
///
/// Offline-first screens, navigation, SQLite storage, and local utilities must
/// never call this helper; only features that strictly require an external
/// network request (such as remote barcode lookup, cloud backup upload, or
/// remote push subscription) invoke [hasInternet] right when executed.
class NetworkConnectivity {
  NetworkConnectivity._();

  /// Optional test hook to deterministically simulate online/offline states
  /// without performing real OS interface or DNS lookups.
  @visibleForTesting
  static Future<bool> Function()? debugCheckOverride;

  /// Checks right now whether the device can reach external internet hosts.
  ///
  /// Uses a fast local interface short-circuit (<1 ms when Wi-Fi/cellular are
  /// disabled or in airplane mode) followed by a bounded DNS resolution check.
  static Future<bool> hasInternet({
    Duration timeout = const Duration(milliseconds: 1500),
  }) async {
    final override = debugCheckOverride;
    if (override != null) {
      return override();
    }

    if (kIsWeb) {
      return true;
    }

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return false;
    }

    try {
      // Short-circuit immediately when no active network interface is up so
      // offline devices do not wait on a DNS timeout.
      try {
        final interfaces = await NetworkInterface.list(
          includeLoopback: false,
          includeLinkLocal: false,
        );
        final hasActiveAddress = interfaces.any(
          (iface) => iface.addresses.any((addr) => addr.rawAddress.isNotEmpty),
        );
        if (!hasActiveAddress) {
          return false;
        }
      } catch (_) {
        // Fall through to DNS lookup if interface enumeration is restricted.
      }

      final result = await InternetAddress.lookup(
        'clients3.google.com',
      ).timeout(timeout);
      return result.any((addr) => addr.rawAddress.isNotEmpty);
    } on SocketException catch (_) {
      return false;
    } on TimeoutException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }
}
