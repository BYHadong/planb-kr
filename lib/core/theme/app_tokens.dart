// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Shared design tokens for high-contrast, driver-friendly UI.
abstract final class AppTokens {
  /// Minimum vertical height for primary interactive controls (driver safety).
  static const double kMinDriverTouchHeight = 54.0;

  // Brand & Surface
  static const Color primary = Color(0xFF0F4C81);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF1E88A8);
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFECEFF4);
  static const Color border = Color(0xFFD0D7E2);

  // Text
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);

  // High-contrast LOCK vs FLEX distinction
  static const Color lockBg = Color(0xFFFEF2F2);
  static const Color lockBorder = Color(0xFFB91C1C);
  static const Color lockText = Color(0xFF7F1D1D);
  static const Color lockBadge = Color(0xFFB91C1C);

  static const Color flexBg = Color(0xFFEFF6FF);
  static const Color flexBorder = Color(0xFF1D4ED8);
  static const Color flexText = Color(0xFF1E3A8A);
  static const Color flexBadge = Color(0xFF1D4ED8);

  // Deadline margin statuses
  static const Color marginSafe = Color(0xFF047857);
  static const Color marginSafeBg = Color(0xFFECFDF5);
  static const Color marginTight = Color(0xFFB45309);
  static const Color marginTightBg = Color(0xFFFFFBEB);
  static const Color marginCritical = Color(0xFFB91C1C);
  static const Color marginCriticalBg = Color(0xFFFEF2F2);

  // Weather & Alert
  static const Color rainAccent = Color(0xFF0369A1);
  static const Color rainBg = Color(0xFFE0F2FE);
  static const Color offlineAccent = Color(0xFF9A3412);
  static const Color offlineBg = Color(0xFFFFEDD5);

  // Radii & Spacing
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceLg = 16.0;
  static const double spaceXl = 24.0;
}
