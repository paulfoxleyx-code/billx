import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Central theme configuration for the application.
class AppTheme {
  AppTheme._();

  static const List<String> _fontFallback = ['NotoSans', 'NotoSansArabic'];

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryBlue,
        primary: AppColors.primaryBlue,
        secondary: AppColors.actionAmber,
        surface: AppColors.background,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
      ),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: 'Inter',
        fontFamilyFallback: _fontFallback,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.cardBorder,
        thickness: 1,
      ),
    );
  }
}
