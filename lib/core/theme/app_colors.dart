// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Semantic color tokens supporting both high-contrast Light and night-driving Dark modes.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.lockBg,
    required this.lockBorder,
    required this.lockText,
    required this.lockBadge,
    required this.flexBg,
    required this.flexBorder,
    required this.flexText,
    required this.flexBadge,
    required this.marginSafe,
    required this.marginSafeBg,
    required this.marginTight,
    required this.marginTightBg,
    required this.marginCritical,
    required this.marginCriticalBg,
    required this.rainAccent,
    required this.rainBg,
    required this.offlineAccent,
    required this.offlineBg,
    required this.chipOverlay,
  });

  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color lockBg;
  final Color lockBorder;
  final Color lockText;
  final Color lockBadge;
  final Color flexBg;
  final Color flexBorder;
  final Color flexText;
  final Color flexBadge;
  final Color marginSafe;
  final Color marginSafeBg;
  final Color marginTight;
  final Color marginTightBg;
  final Color marginCritical;
  final Color marginCriticalBg;
  final Color rainAccent;
  final Color rainBg;
  final Color offlineAccent;
  final Color offlineBg;
  final Color chipOverlay;

  static const AppColors light = AppColors(
    primary: Color(0xFF0F4C81),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF1E88A8),
    background: Color(0xFFF5F7FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECEFF4),
    border: Color(0xFFD0D7E2),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF4B5563),
    textMuted: Color(0xFF6B7280),
    lockBg: Color(0xFFFEF2F2),
    lockBorder: Color(0xFFB91C1C),
    lockText: Color(0xFF7F1D1D),
    lockBadge: Color(0xFFB91C1C),
    flexBg: Color(0xFFEFF6FF),
    flexBorder: Color(0xFF1D4ED8),
    flexText: Color(0xFF1E3A8A),
    flexBadge: Color(0xFF1D4ED8),
    marginSafe: Color(0xFF047857),
    marginSafeBg: Color(0xFFECFDF5),
    marginTight: Color(0xFFB45309),
    marginTightBg: Color(0xFFFFFBEB),
    marginCritical: Color(0xFFB91C1C),
    marginCriticalBg: Color(0xFFFEF2F2),
    rainAccent: Color(0xFF0369A1),
    rainBg: Color(0xFFE0F2FE),
    offlineAccent: Color(0xFF9A3412),
    offlineBg: Color(0xFFFFEDD5),
    chipOverlay: Color(0xCCFFFFFF),
  );

  /// High-contrast night-driving palette (>= 4.5:1 text contrast).
  static const AppColors dark = AppColors(
    primary: Color(0xFF60A5FA),
    onPrimary: Color(0xFF0B1220),
    secondary: Color(0xFF38BDF8),
    background: Color(0xFF0B1220),
    surface: Color(0xFF131C2E),
    surfaceMuted: Color(0xFF1E293B),
    border: Color(0xFF334155),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    lockBg: Color(0xFF2D161A),
    lockBorder: Color(0xFFF87171),
    lockText: Color(0xFFFECACA),
    lockBadge: Color(0xFFDC2626),
    flexBg: Color(0xFF172554),
    flexBorder: Color(0xFF60A5FA),
    flexText: Color(0xFFBFDBFE),
    flexBadge: Color(0xFF2563EB),
    marginSafe: Color(0xFF34D399),
    marginSafeBg: Color(0xFF064E3B),
    marginTight: Color(0xFFFBBF24),
    marginTightBg: Color(0xFF451A03),
    marginCritical: Color(0xFFF87171),
    marginCriticalBg: Color(0xFF3B151A),
    rainAccent: Color(0xFF7DD3FC),
    rainBg: Color(0xFF0C4A6E),
    offlineAccent: Color(0xFFFDBA74),
    offlineBg: Color(0xFF431407),
    chipOverlay: Color(0x991E293B),
  );

  static AppColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  AppColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? lockBg,
    Color? lockBorder,
    Color? lockText,
    Color? lockBadge,
    Color? flexBg,
    Color? flexBorder,
    Color? flexText,
    Color? flexBadge,
    Color? marginSafe,
    Color? marginSafeBg,
    Color? marginTight,
    Color? marginTightBg,
    Color? marginCritical,
    Color? marginCriticalBg,
    Color? rainAccent,
    Color? rainBg,
    Color? offlineAccent,
    Color? offlineBg,
    Color? chipOverlay,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      secondary: secondary ?? this.secondary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      lockBg: lockBg ?? this.lockBg,
      lockBorder: lockBorder ?? this.lockBorder,
      lockText: lockText ?? this.lockText,
      lockBadge: lockBadge ?? this.lockBadge,
      flexBg: flexBg ?? this.flexBg,
      flexBorder: flexBorder ?? this.flexBorder,
      flexText: flexText ?? this.flexText,
      flexBadge: flexBadge ?? this.flexBadge,
      marginSafe: marginSafe ?? this.marginSafe,
      marginSafeBg: marginSafeBg ?? this.marginSafeBg,
      marginTight: marginTight ?? this.marginTight,
      marginTightBg: marginTightBg ?? this.marginTightBg,
      marginCritical: marginCritical ?? this.marginCritical,
      marginCriticalBg: marginCriticalBg ?? this.marginCriticalBg,
      rainAccent: rainAccent ?? this.rainAccent,
      rainBg: rainBg ?? this.rainBg,
      offlineAccent: offlineAccent ?? this.offlineAccent,
      offlineBg: offlineBg ?? this.offlineBg,
      chipOverlay: chipOverlay ?? this.chipOverlay,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      lockBg: Color.lerp(lockBg, other.lockBg, t)!,
      lockBorder: Color.lerp(lockBorder, other.lockBorder, t)!,
      lockText: Color.lerp(lockText, other.lockText, t)!,
      lockBadge: Color.lerp(lockBadge, other.lockBadge, t)!,
      flexBg: Color.lerp(flexBg, other.flexBg, t)!,
      flexBorder: Color.lerp(flexBorder, other.flexBorder, t)!,
      flexText: Color.lerp(flexText, other.flexText, t)!,
      flexBadge: Color.lerp(flexBadge, other.flexBadge, t)!,
      marginSafe: Color.lerp(marginSafe, other.marginSafe, t)!,
      marginSafeBg: Color.lerp(marginSafeBg, other.marginSafeBg, t)!,
      marginTight: Color.lerp(marginTight, other.marginTight, t)!,
      marginTightBg: Color.lerp(marginTightBg, other.marginTightBg, t)!,
      marginCritical: Color.lerp(marginCritical, other.marginCritical, t)!,
      marginCriticalBg:
          Color.lerp(marginCriticalBg, other.marginCriticalBg, t)!,
      rainAccent: Color.lerp(rainAccent, other.rainAccent, t)!,
      rainBg: Color.lerp(rainBg, other.rainBg, t)!,
      offlineAccent: Color.lerp(offlineAccent, other.offlineAccent, t)!,
      offlineBg: Color.lerp(offlineBg, other.offlineBg, t)!,
      chipOverlay: Color.lerp(chipOverlay, other.chipOverlay, t)!,
    );
  }
}
