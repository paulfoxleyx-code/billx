import 'package:flutter/material.dart';

/// A reusable tablet & desktop layout wrapper that enforces the top-anchored,
/// horizontally-centered responsive pattern recommended for large screen displays.
///
/// Prevents short content or settings pages from floating vertically in the dead
/// center of the screen by aligning content to [Alignment.topCenter] with standard
/// horizontal and vertical padding.
class TabletConstrainedBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  const TabletConstrainedBody({
    super.key,
    required this.child,
    this.maxWidth = 640.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
    this.scrollable = true,
  });

  /// Standard preset for 2-column balanced card layouts (e.g. Account, Edit Profile, My Logo).
  factory TabletConstrainedBody.cards({
    Key? key,
    required Widget child,
    required bool isDesktop,
    EdgeInsetsGeometry? padding,
    bool scrollable = true,
  }) {
    return TabletConstrainedBody(
      key: key,
      maxWidth: isDesktop ? 1040.0 : 820.0,
      padding: padding ??
          EdgeInsets.symmetric(
            horizontal: isDesktop ? 32.0 : 24.0,
            vertical: 24.0,
          ),
      scrollable: scrollable,
      child: child,
    );
  }

  /// Standard preset for single-column form or settings layouts (e.g. Payment Details, App Settings).
  factory TabletConstrainedBody.form({
    Key? key,
    required Widget child,
    required bool isDesktop,
    EdgeInsetsGeometry? padding,
    bool scrollable = true,
  }) {
    return TabletConstrainedBody(
      key: key,
      maxWidth: isDesktop ? 760.0 : 720.0,
      padding: padding ??
          EdgeInsets.symmetric(
            horizontal: isDesktop ? 32.0 : 24.0,
            vertical: 24.0,
          ),
      scrollable: scrollable,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bodyContent = scrollable
        ? SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            child: child,
          )
        : Padding(
            padding: padding,
            child: child,
          );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: bodyContent,
      ),
    );
  }
}

