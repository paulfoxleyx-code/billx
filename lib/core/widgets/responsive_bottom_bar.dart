import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// A reusable bottom bar container for responsive forms and settings screens.
///
/// - On mobile: renders full width with standard horizontal padding.
/// - On tablet & desktop: constrains the inner action buttons to match the
///   form width (720dp on tablet, 760dp on desktop) and centers them,
///   preventing buttons from stretching excessively across wide viewports.
class ResponsiveBottomBar extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Border? border;
  final double? maxWidth;

  const ResponsiveBottomBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 14),
    this.backgroundColor = AppColors.background,
    this.border = const Border(top: BorderSide(color: AppColors.cardBorder)),
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1024;
    final isTablet = screenWidth >= 600;

    final resolvedMaxWidth = maxWidth ?? (isDesktop ? 760.0 : 720.0);

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: border,
      ),
      padding: padding,
      child: SafeArea(
        top: false,
        child: isTablet
            ? Center(
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: resolvedMaxWidth),
                  child: child,
                ),
              )
            : child,
      ),
    );
  }
}

