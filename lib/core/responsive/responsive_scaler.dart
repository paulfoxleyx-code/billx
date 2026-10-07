import 'package:flutter/material.dart';
import '../constants/app_dimensions.dart';
import 'screen_size.dart';

export 'screen_size.dart';

/// Helper utilities to constrain content and calculate adaptive grid counts.
class ResponsiveScaler {
  ResponsiveScaler._();

  /// Wraps content in a horizontally centered container with max width on Desktop/Tablet.
  static Widget centeredContainer({
    required BuildContext context,
    required Widget child,
    double maxWidth = AppDimensions.maxContentWidth,
  }) {
    return Center(
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }

  /// Calculates responsive padding for page content.
  static EdgeInsets pagePadding(BuildContext context) {
    if (context.isDesktop) return AppDimensions.screenPaddingDesktop;
    if (context.isTablet) return AppDimensions.screenPaddingTablet;
    return AppDimensions.screenPaddingMobile;
  }
}
