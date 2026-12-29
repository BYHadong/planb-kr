// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/weather_snapshot.dart';

/// Compact, tappable weather badge showing precipitation probability and temp.
class WeatherBadge extends StatelessWidget {
  const WeatherBadge({
    super.key,
    required this.weather,
    this.forceRainSimulation = false,
    this.onTap,
  });

  final WeatherSnapshot? weather;
  final bool forceRainSimulation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final snapshot = weather;
    final isRainy = forceRainSimulation || (snapshot?.isRainy ?? false);
    final bgColor = isRainy ? colors.rainBg : colors.surfaceMuted;
    final fgColor = isRainy ? colors.rainAccent : colors.textPrimary;
    final borderColor = isRainy ? colors.rainAccent : colors.border;
    final icon = isRainy ? Icons.umbrella_rounded : Icons.wb_sunny_rounded;

    final String label;
    if (snapshot == null) {
      label = forceRainSimulation ? '강수 70% · 시뮬레이션' : '날씨 확인 중';
    } else {
      final temp = '${snapshot.tempCelsius.round()}°C';
      label = '강수 ${snapshot.precipitationProb}% · $temp';
    }

    return Semantics(
      button: onTap != null,
      label: forceRainSimulation
          ? '$label (비 시뮬레이션 켜짐, 탭하여 전환)'
          : '$label (탭하여 비 시뮬레이션 전환)',
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(color: borderColor, width: isRainy ? 1.5 : 1.0),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceMd,
              vertical: AppTokens.spaceSm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 18, color: fgColor),
                const SizedBox(width: AppTokens.spaceXs + 2),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                ),
                if (forceRainSimulation) ...<Widget>[
                  const SizedBox(width: AppTokens.spaceXs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.rainAccent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'SIM',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
