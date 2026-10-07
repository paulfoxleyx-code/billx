import 'package:flutter/material.dart';

/// App layout dimensions, spacing, and corner radii.
class AppDimensions {
  AppDimensions._();

  // Spacing & Padding
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  // Screen Padding
  static const EdgeInsets screenPaddingMobile = EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);
  static const EdgeInsets screenPaddingTablet = EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0);
  static const EdgeInsets screenPaddingDesktop = EdgeInsets.symmetric(horizontal: 36.0, vertical: 28.0);

  // Corner Radii
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 14.0;
  static const double radiusLarge = 18.0;
  static const double radiusExtraLarge = 24.0;
  static const double radiusPill = 999.0;

  static const BorderRadius borderRadiusMedium = BorderRadius.all(Radius.circular(radiusMedium));
  static const BorderRadius borderRadiusLarge = BorderRadius.all(Radius.circular(radiusLarge));
  static const BorderRadius borderRadiusExtraLarge = BorderRadius.all(Radius.circular(radiusExtraLarge));
  static const BorderRadius borderRadiusPill = BorderRadius.all(Radius.circular(radiusPill));

  // Heights
  static const double buttonHeight = 54.0;
  static const double cardMinHeight = 64.0;
  static const double bottomNavHeight = 72.0;

  // Max Width for Responsive Desktop view
  static const double maxContentWidth = 1100.0;
}
