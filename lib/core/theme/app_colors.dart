// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Semantic color tokens for PlanB KR's airy Korean leisure travel palette
/// (inspired by Triple / Toss Travel).
///
/// Light mode uses soft cloud `#F7F8FA`, crisp white plaques, delicate
/// `#E6ECF2` borders, and friendly Travel Azure `#2563EB`.
/// Dark mode uses calm twilight `#0F141F` with sky-blue `#60A5FA` accents and
/// subtle warm amber `#FBBF24` LOCK indicators. Crimson is reserved strictly
/// for real `< 10분` critical deadline overruns and conflict warnings.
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
    required this.lockAccent,
    required this.lockText,
    required this.lockBadge,
    required this.lockSealBg,
    required this.lockSealFg,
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
    required this.commandBarBg,
    required this.commandBarFg,
    required this.commandMicBg,
    required this.commandMicFg,
    required this.navSurface,
    required this.navIndicator,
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
  final Color lockAccent;
  final Color lockText;
  final Color lockBadge;
  final Color lockSealBg;
  final Color lockSealFg;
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
  final Color commandBarBg;
  final Color commandBarFg;
  final Color commandMicBg;
  final Color commandMicFg;
  final Color navSurface;
  final Color navIndicator;

  static const AppColors light = AppColors(
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF0EA5E9),
    background: Color(0xFFF7F8FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F5F9),
    border: Color(0xFFE6ECF2),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    lockBg: Color(0xFFFAFBFD),
    lockBorder: Color(0xFFDCE3EC),
    lockAccent: Color(0xFF475569),
    lockText: Color(0xFF1E293B),
    lockBadge: Color(0xFF334155),
    lockSealBg: Color(0xFFFEF3C7),
    lockSealFg: Color(0xFFB45309),
    flexBg: Color(0xFFEFF6FF),
    flexBorder: Color(0xFF2563EB),
    flexText: Color(0xFF1D4ED8),
    flexBadge: Color(0xFF2563EB),
    marginSafe: Color(0xFF059669),
    marginSafeBg: Color(0xFFECFDF5),
    marginTight: Color(0xFFB45309),
    marginTightBg: Color(0xFFFFFBEB),
    marginCritical: Color(0xFFDC2626),
    marginCriticalBg: Color(0xFFFEF2F2),
    rainAccent: Color(0xFF0284C7),
    rainBg: Color(0xFFE0F2FE),
    offlineAccent: Color(0xFFC2410C),
    offlineBg: Color(0xFFFFF1E6),
    chipOverlay: Color(0xE6FFFFFF),
    commandBarBg: Color(0xFFEFF6FF),
    commandBarFg: Color(0xFF1E3A8A),
    commandMicBg: Color(0xFF2563EB),
    commandMicFg: Color(0xFFFFFFFF),
    navSurface: Color(0xFFFFFFFF),
    navIndicator: Color(0xFFEFF6FF),
  );

  /// Calm twilight dark mode palette (>= 4.5:1 text contrast).
  static const AppColors dark = AppColors(
    primary: Color(0xFF60A5FA),
    onPrimary: Color(0xFF0B1120),
    secondary: Color(0xFF38BDF8),
    background: Color(0xFF0F141F),
    surface: Color(0xFF171E2E),
    surfaceMuted: Color(0xFF202A3E),
    border: Color(0xFF253047),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF8E9DB5),
    lockBg: Color(0xFF151C2B),
    lockBorder: Color(0xFF2A364F),
    lockAccent: Color(0xFFFBBF24),
    lockText: Color(0xFFFDE68A),
    lockBadge: Color(0xFF334155),
    lockSealBg: Color(0xFF3A2807),
    lockSealFg: Color(0xFFFBBF24),
    flexBg: Color(0xFF1A2B4A),
    flexBorder: Color(0xFF60A5FA),
    flexText: Color(0xFFBFDBFE),
    flexBadge: Color(0xFF2563EB),
    marginSafe: Color(0xFF34D399),
    marginSafeBg: Color(0xFF0B3529),
    marginTight: Color(0xFFFBBF24),
    marginTightBg: Color(0xFF382408),
    marginCritical: Color(0xFFEF4444),
    marginCriticalBg: Color(0xFF31161C),
    rainAccent: Color(0xFF7DD3FC),
    rainBg: Color(0xFF0F3550),
    offlineAccent: Color(0xFFFB923C),
    offlineBg: Color(0xFF381C0C),
    chipOverlay: Color(0xCC202A3E),
    commandBarBg: Color(0xFF1A2B4A),
    commandBarFg: Color(0xFFDBEAFE),
    commandMicBg: Color(0xFF60A5FA),
    commandMicFg: Color(0xFF0B1120),
    navSurface: Color(0xFF141B29),
    navIndicator: Color(0xFF1E2D4A),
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
    Color? lockAccent,
    Color? lockText,
    Color? lockBadge,
    Color? lockSealBg,
    Color? lockSealFg,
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
    Color? commandBarBg,
    Color? commandBarFg,
    Color? commandMicBg,
    Color? commandMicFg,
    Color? navSurface,
    Color? navIndicator,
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
      lockAccent: lockAccent ?? this.lockAccent,
      lockText: lockText ?? this.lockText,
      lockBadge: lockBadge ?? this.lockBadge,
      lockSealBg: lockSealBg ?? this.lockSealBg,
      lockSealFg: lockSealFg ?? this.lockSealFg,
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
      commandBarBg: commandBarBg ?? this.commandBarBg,
      commandBarFg: commandBarFg ?? this.commandBarFg,
      commandMicBg: commandMicBg ?? this.commandMicBg,
      commandMicFg: commandMicFg ?? this.commandMicFg,
      navSurface: navSurface ?? this.navSurface,
      navIndicator: navIndicator ?? this.navIndicator,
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
      lockAccent: Color.lerp(lockAccent, other.lockAccent, t)!,
      lockText: Color.lerp(lockText, other.lockText, t)!,
      lockBadge: Color.lerp(lockBadge, other.lockBadge, t)!,
      lockSealBg: Color.lerp(lockSealBg, other.lockSealBg, t)!,
      lockSealFg: Color.lerp(lockSealFg, other.lockSealFg, t)!,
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
      commandBarBg: Color.lerp(commandBarBg, other.commandBarBg, t)!,
      commandBarFg: Color.lerp(commandBarFg, other.commandBarFg, t)!,
      commandMicBg: Color.lerp(commandMicBg, other.commandMicBg, t)!,
      commandMicFg: Color.lerp(commandMicFg, other.commandMicFg, t)!,
      navSurface: Color.lerp(navSurface, other.navSurface, t)!,
      navIndicator: Color.lerp(navIndicator, other.navIndicator, t)!,
    );
  }
}
