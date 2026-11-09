import 'package:flutter/material.dart';

/// App color palette matching the SM-BillX Figma design.
class AppColors {
  AppColors._();

  // Primary Palette
  static const Color primaryBlue = Color(0xFF0F3E99);
  static const Color primaryBlueDark = Color(0xFF0A2E73);
  static const Color primaryBlueLight = Color(0xFFEFF6FF);
  static const Color primaryBlueBorder = Color(0xFFBFDBFE);

  // Accent / Action Colors
  static const Color actionAmber = Color(0xFF0F3E99);
  static const Color actionAmberDark = Color(0xFF0A2E73);
  static const Color actionAmberLight = Color(0xFFEFF6FF);
  static const Color actionAmberBorder = Color(0xFFBFDBFE);

  // Status Colors
  static const Color statusPaidBg = Color(0xFFFFFBEB);
  static const Color statusPaidText = Color(0xFFB45309);
  static const Color statusPaidBorder = Color(0xFFFBBF24);
  static const Color statusPaidDot = Color(0xFFD97706);

  static const Color statusPendingBg = Color(0xFFEFF6FF);
  static const Color statusPendingText = Color(0xFF1D4ED8);
  static const Color statusPendingBorder = Color(0xFF93C5FD);
  static const Color statusPendingDot = Color(0xFF2563EB);

  static const Color statusOverdueBg = Color(0xFFFEF2F2);
  static const Color statusOverdueText = Color(0xFFB91C1C);
  static const Color statusOverdueBorder = Color(0xFFFCA5A5);
  static const Color statusOverdueDot = Color(0xFFDC2626);

  // Search & Filter Chips
  static const Color searchBarBg = Color(0xFFF1F5F9);
  static const Color filterChipInactiveBg = Color(0xFFF1F5F9);
  static const Color filterChipActiveBg = Color(0xFFEFF6FF);
  static const Color filterChipActiveText = Color(0xFF1D4ED8);
  static const Color filterChipInactiveText = Color(0xFF334155);

  // Neutral Colors
  static const Color background = Color(0xFFFFFFFF);
  static const Color scaffoldBackground = Color(0xFFF8FAFC);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color cardShadow = Color(0x0A000000);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);
  static const Color textWhite = Color(0xFFFFFFFF);
  static const Color textWhiteMuted = Color(0xCCFFFFFF);

  // Icon Containers
  static const Color iconBgLight = Color(0xFFF1F5F9);
  static const Color iconBgBlue = Color(0xFFEFF6FF);
  static const Color avatarBg = Color(0xFFE0E7FF);
  static const Color avatarText = Color(0xFF3730A3);

  // Gradients
  static const LinearGradient salesCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0B52E8),
      Color(0xFF073DAE),
    ],
  );

  static const LinearGradient actionButtonGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0F3E99),
      Color(0xFF0A2E73),
    ],
  );
}
