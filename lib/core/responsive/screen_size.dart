import 'package:flutter/material.dart';

/// Screen device category based on viewport width.
enum DeviceScreenType {
  mobile,
  tablet,
  desktop,
}

/// Breakpoint thresholds in logical pixels.
class Breakpoints {
  Breakpoints._();

  static const double mobileMax = 600.0;
  static const double tabletMax = 1024.0;
}

/// Extension on BuildContext for easy screen size queries.
extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  DeviceScreenType get screenType {
    final width = screenWidth;
    if (width < Breakpoints.mobileMax) {
      return DeviceScreenType.mobile;
    } else if (width < Breakpoints.tabletMax) {
      return DeviceScreenType.tablet;
    } else {
      return DeviceScreenType.desktop;
    }
  }

  bool get isMobile => screenType == DeviceScreenType.mobile;
  bool get isTablet => screenType == DeviceScreenType.tablet;
  bool get isDesktop => screenType == DeviceScreenType.desktop;

  /// Returns responsive value based on current breakpoint.
  T responsive<T>({
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop && desktop != null) return desktop;
    if (isTablet && tablet != null) return tablet;
    return mobile;
  }
}
