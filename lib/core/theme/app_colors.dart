// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Semantic color tokens for PlanB KR's Korean Mobility Cockpit & Route Ledger.
///
/// Light mode draws from Korean Expressway Signpost Cobalt + Slate Ink anchors.
/// Dark mode mirrors a ccNC Night Driving Instrument Cluster (obsidian + sky
/// cobalt + warm amber-gold LOCK rails). Crimson is reserved exclusively for
/// real `< 10분` critical deadline overruns and conflict warnings.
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

  static const AppColors light = AppColors(
    primary: Color(0xFF1252BA),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF0284C7),
    background: Color(0xFFF4F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEBEEF5),
    border: Color(0xFFD5DCE8),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    lockBg: Color(0xFFF8FAFC),
    lockBorder: Color(0xFFCBD5E1),
    lockAccent: Color(0xFF1E293B),
    lockText: Color(0xFF1E293B),
    lockBadge: Color(0xFF1E293B),
    lockSealBg: Color(0xFFFEF3C7),
    lockSealFg: Color(0xFFB45309),
    flexBg: Color(0xFFEFF5FF),
    flexBorder: Color(0xFF1252BA),
    flexText: Color(0xFF0F3D8A),
    flexBadge: Color(0xFF1252BA),
    marginSafe: Color(0xFF047857),
    marginSafeBg: Color(0xFFECFDF5),
    marginTight: Color(0xFFB45309),
    marginTightBg: Color(0xFFFFFBEB),
    marginCritical: Color(0xFFDC2626),
    marginCriticalBg: Color(0xFFFEF2F2),
    rainAccent: Color(0xFF0369A1),
    rainBg: Color(0xFFE0F2FE),
    offlineAccent: Color(0xFFC2410C),
    offlineBg: Color(0xFFFFF1E6),
    chipOverlay: Color(0xE6FFFFFF),
    commandBarBg: Color(0xFF0F2957),
    commandBarFg: Color(0xFFFFFFFF),
    commandMicBg: Color(0xFFFBBF24),
    commandMicFg: Color(0xFF0F172A),
  );

  /// ccNC Night Driving Instrument Cluster palette (>= 4.5:1 text contrast).
  static const AppColors dark = AppColors(
    primary: Color(0xFF5B9BFF),
    onPrimary: Color(0xFF07111F),
    secondary: Color(0xFF38BDF8),
    background: Color(0xFF0A0E17),
    surface: Color(0xFF121826),
    surfaceMuted: Color(0xFF1A2336),
    border: Color(0xFF26334D),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF8C9BB5),
    lockBg: Color(0xFF151E30),
    lockBorder: Color(0xFF2D3B56),
    lockAccent: Color(0xFFF59E0B),
    lockText: Color(0xFFFDE68A),
    lockBadge: Color(0xFF334155),
    lockSealBg: Color(0xFF3B2806),
    lockSealFg: Color(0xFFFBBF24),
    flexBg: Color(0xFF112240),
    flexBorder: Color(0xFF5B9BFF),
    flexText: Color(0xFFBFDBFE),
    flexBadge: Color(0xFF2563EB),
    marginSafe: Color(0xFF34D399),
    marginSafeBg: Color(0xFF063A2C),
    marginTight: Color(0xFFFBBF24),
    marginTightBg: Color(0xFF3A2404),
    marginCritical: Color(0xFFEF4444),
    marginCriticalBg: Color(0xFF2E1419),
    rainAccent: Color(0xFF7DD3FC),
    rainBg: Color(0xFF0C3654),
    offlineAccent: Color(0xFFFB923C),
    offlineBg: Color(0xFF381A0A),
    chipOverlay: Color(0xCC1A2336),
    commandBarBg: Color(0xFF1C3C78),
    commandBarFg: Color(0xFFF8FAFC),
    commandMicBg: Color(0xFFFBBF24),
    commandMicFg: Color(0xFF0A0E17),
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
    );
  }
}
