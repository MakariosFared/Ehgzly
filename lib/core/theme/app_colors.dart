import 'package:flutter/material.dart';

/// Emerald Sports Luxury color system for Ehgzly (احجزلي).
abstract final class AppColors {
  // Primary Emerald Palette
  static const Color primary = Color(0xFF059669);
  static const Color primaryDark = Color(0xFF047857);
  static const Color primaryDeep = Color(0xFF064E3B);
  static const Color primarySoft = Color(0xFFECFDF5);
  static const Color primaryBorder = Color(0xFFA7F3D0);

  // Neutral Surfaces & Typography
  static const Color background = Color(0xFFF6F8F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // Semantic Status Colors
  static const Color pendingText = Color(0xFFB45309);
  static const Color pendingBg = Color(0xFFFEF3C7);
  static const Color pendingBorder = Color(0xFFFDE68A);

  static const Color confirmedText = Color(0xFF047857);
  static const Color confirmedBg = Color(0xFFD1FAE5);
  static const Color confirmedBorder = Color(0xFFA7F3D0);

  static const Color cancelledText = Color(0xFFB91C1C);
  static const Color cancelledBg = Color(0xFFFEE2E2);
  static const Color cancelledBorder = Color(0xFFFECACA);

  static const Color completedText = Color(0xFF1D4ED8);
  static const Color completedBg = Color(0xFFDBEAFE);
  static const Color completedBorder = Color(0xFFBFDBFE);

  // Source Badges
  static const Color manualSourceText = Color(0xFF6D28D9);
  static const Color manualSourceBg = Color(0xFFEDE9FE);

  static const Color appSourceText = Color(0xFF0369A1);
  static const Color appSourceBg = Color(0xFFE0F2FE);

  // Category Accent
  static const Color padelAccent = Color(0xFF0284C7);
  static const Color padelSoft = Color(0xFFE0F2FE);
}
