// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Shared design tokens for PlanB KR's airy Korean leisure travel UI.
abstract final class AppTokens {
  /// Minimum vertical height for primary interactive controls (driver safety).
  static const double kMinDriverTouchHeight = 54.0;

  /// Persistent Material 3 bottom navigation bar height.
  static const double kBottomNavHeight = 68.0;

  /// Tabular numeric figures for timestamps, distances, drive times, and margins.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  // Brand & Surface — Airy Travel Azure
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDeep = Color(0xFF1E40AF);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF0EA5E9);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color background = Color(0xFFF7F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE6ECF2);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Calm Pearl LOCK (Slate-Indigo rail + Warm Sand-Amber seal) vs FLEX (Azure)
  static const Color lockBg = Color(0xFFFAFBFD);
  static const Color lockBorder = Color(0xFFDCE3EC);
  static const Color lockAccent = Color(0xFF475569);
  static const Color lockText = Color(0xFF1E293B);
  static const Color lockBadge = Color(0xFF334155);
  static const Color lockSealBg = Color(0xFFFEF3C7);
  static const Color lockSealFg = Color(0xFFB45309);

  static const Color flexBg = Color(0xFFEFF6FF);
  static const Color flexBorder = Color(0xFF2563EB);
  static const Color flexText = Color(0xFF1D4ED8);
  static const Color flexBadge = Color(0xFF2563EB);

  // Deadline margin statuses (Crimson reserved strictly for critical overrun)
  static const Color marginSafe = Color(0xFF059669);
  static const Color marginSafeBg = Color(0xFFECFDF5);
  static const Color marginTight = Color(0xFFB45309);
  static const Color marginTightBg = Color(0xFFFFFBEB);
  static const Color marginCritical = Color(0xFFDC2626);
  static const Color marginCriticalBg = Color(0xFFFEF2F2);

  // Weather & Alert
  static const Color rainAccent = Color(0xFF0284C7);
  static const Color rainBg = Color(0xFFE0F2FE);
  static const Color offlineAccent = Color(0xFFC2410C);
  static const Color offlineBg = Color(0xFFFFF1E6);

  // Radii & Spacing
  static const double radiusXs = 6.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 20.0;
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceLg = 16.0;
  static const double spaceXl = 24.0;
}
