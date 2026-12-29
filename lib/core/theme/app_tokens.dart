// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Shared design tokens for the Korean Mobility Cockpit & Route Ledger system.
abstract final class AppTokens {
  /// Minimum vertical height for primary interactive controls (driver safety).
  static const double kMinDriverTouchHeight = 54.0;

  /// Tabular numeric figures for timestamps, distances, drive times, and margins.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  // Brand & Surface — Daylight Expressway Signpost Cobalt
  static const Color primary = Color(0xFF1252BA);
  static const Color primaryDeep = Color(0xFF0A2558);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF0284C7);
  static const Color amberAccent = Color(0xFFFBBF24);
  static const Color background = Color(0xFFF4F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEBEEF5);
  static const Color border = Color(0xFFD5DCE8);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Authoritative LOCK (Deep Slate Ink + Amber Seal) vs FLEX (Expressway Cobalt)
  static const Color lockBg = Color(0xFFF8FAFC);
  static const Color lockBorder = Color(0xFFCBD5E1);
  static const Color lockAccent = Color(0xFF1E293B);
  static const Color lockText = Color(0xFF1E293B);
  static const Color lockBadge = Color(0xFF1E293B);
  static const Color lockSealBg = Color(0xFFFEF3C7);
  static const Color lockSealFg = Color(0xFFB45309);

  static const Color flexBg = Color(0xFFEFF5FF);
  static const Color flexBorder = Color(0xFF1252BA);
  static const Color flexText = Color(0xFF0F3D8A);
  static const Color flexBadge = Color(0xFF1252BA);

  // Deadline margin statuses (Crimson reserved strictly for critical overrun)
  static const Color marginSafe = Color(0xFF047857);
  static const Color marginSafeBg = Color(0xFFECFDF5);
  static const Color marginTight = Color(0xFFB45309);
  static const Color marginTightBg = Color(0xFFFFFBEB);
  static const Color marginCritical = Color(0xFFDC2626);
  static const Color marginCriticalBg = Color(0xFFFEF2F2);

  // Weather & Alert
  static const Color rainAccent = Color(0xFF0369A1);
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
