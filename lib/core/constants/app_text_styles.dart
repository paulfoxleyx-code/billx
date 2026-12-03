import 'package:flutter/material.dart';
import 'app_colors.dart';

/// App typography hierarchy using synchronously loaded bundled `Inter` fonts
/// with `NotoSans` and `NotoSansArabic` fallbacks (no runtime font fetching).
class AppTextStyles {
  AppTextStyles._();

  static const List<String> _fontFallback = ['NotoSans', 'NotoSansArabic'];

  static TextStyle get storeTitle => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -0.5,
      );

  static TextStyle get greetingSubtitle => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      );

  static TextStyle get avatarText => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.avatarText,
      );

  static TextStyle get cardHeaderWhite => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textWhiteMuted,
        letterSpacing: 0.1,
      );

  static TextStyle get monthDropdownText => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textWhite,
      );

  static TextStyle get salesHeroAmount => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: AppColors.textWhite,
        letterSpacing: -0.8,
      );

  static TextStyle get metricGrowthText => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textWhite,
      );

  static TextStyle get metricSubtext => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textWhiteMuted,
      );

  static TextStyle get cardTitle => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  static TextStyle get cardSubtitle => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  static TextStyle get pillBadgeText => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get badgeText => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get actionButtonText => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textWhite,
        letterSpacing: 0.1,
      );

  static TextStyle get sectionHeaderTitle => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -0.3,
      );

  static TextStyle get sectionActionLink => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryBlue,
      );

  static TextStyle get clientName => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  static TextStyle get clientMetadata => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  static TextStyle get billAmount => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -0.3,
      );

  static TextStyle get navLabel => const TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      );
}
