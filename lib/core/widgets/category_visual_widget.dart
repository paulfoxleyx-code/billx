import 'dart:io';

import 'package:flutter/material.dart';

/// Renders a category, subcategory, or product visual from an external image string.
///
/// Supports:
/// - Empty / null string -> renders nothing (`SizedBox.shrink()`)
/// - Network URL (`http://` or `https://`) -> `Image.network`
/// - Bundled Flutter asset path (`assets/...`) -> `Image.asset`
/// - Local filesystem photo path -> `Image.file`
/// - Emoji / short icon glyph -> `Text`
class CategoryVisualWidget extends StatelessWidget {
  final String? imageSource;
  final double size;
  final double emojiSize;
  final double borderRadius;
  final BoxFit fit;
  final String? fallbackEmoji;

  const CategoryVisualWidget({
    super.key,
    required this.imageSource,
    this.size = 32,
    this.emojiSize = 24,
    this.borderRadius = 8,
    this.fit = BoxFit.cover,
    this.fallbackEmoji,
  });

  /// Returns `true` when [imageSource] contains a non-empty image/icon value.
  static bool hasVisual(String? imageSource) {
    return imageSource != null && imageSource.trim().isNotEmpty;
  }

  /// Returns `true` when [source] points to an image file/URL/asset rather than an emoji.
  static bool isImageUriOrPath(String source) {
    final lower = source.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('assets/') ||
        lower.startsWith('/') ||
        RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(source);
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageSource?.trim() ?? '';
    if (trimmed.isEmpty) {
      if (fallbackEmoji != null && fallbackEmoji!.trim().isNotEmpty) {
        return Text(
          fallbackEmoji!.trim(),
          style: TextStyle(fontSize: emojiSize),
        );
      }
      return const SizedBox.shrink();
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.network(
          trimmed,
          width: size,
          height: size,
          fit: fit,
          errorBuilder: (_, _, _) => _buildFallback(),
        ),
      );
    }

    if (trimmed.startsWith('assets/')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          trimmed,
          width: size,
          height: size,
          fit: fit,
          errorBuilder: (_, _, _) => _buildFallback(),
        ),
      );
    }

    if (isImageUriOrPath(trimmed)) {
      final file = File(trimmed);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: fit,
            errorBuilder: (_, _, _) => _buildFallback(),
          ),
        );
      }
      return _buildFallback();
    }

    return Text(
      trimmed,
      style: TextStyle(fontSize: emojiSize),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildFallback() {
    if (fallbackEmoji != null && fallbackEmoji!.trim().isNotEmpty) {
      return Text(
        fallbackEmoji!.trim(),
        style: TextStyle(fontSize: emojiSize),
      );
    }
    return Icon(
      Icons.image_not_supported_outlined,
      size: size * 0.65,
      color: const Color(0xFF94A3B8),
    );
  }
}
