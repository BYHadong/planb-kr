// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/weather_snapshot.dart';
import 'planb_icons.dart';

/// Compact, tappable weather telemetry badge with custom vector glyph.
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
    final borderColor =
        isRainy ? colors.rainAccent.withValues(alpha: 0.45) : colors.border;

    final String probText;
    final String? tempText;
    if (snapshot == null) {
      probText = forceRainSimulation ? '강수 70%' : '날씨 확인 중';
      tempText = forceRainSimulation ? '시뮬레이션' : null;
    } else {
      probText = '강수 ${snapshot.precipitationProb}%';
      tempText = '${snapshot.tempCelsius.round()}°C';
    }

    final a11yLabel = tempText != null ? '$probText $tempText' : probText;

    return Semantics(
      button: onTap != null,
      label: forceRainSimulation
          ? '$a11yLabel (비 시뮬레이션 켜짐, 탭하여 전환)'
          : '$a11yLabel (탭하여 비 시뮬레이션 전환)',
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          side: BorderSide(color: borderColor, width: isRainy ? 1.2 : 1.0),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceMd,
              vertical: 7,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PlanBWeatherGlyph(
                  isRainy: isRainy,
                  color: fgColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    probText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: fgColor,
                      fontFeatures: AppTokens.tabularFigures,
                    ),
                  ),
                ),
                if (tempText != null) ...<Widget>[
                  Container(
                    width: 1,
                    height: 11,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: fgColor.withValues(alpha: 0.28),
                  ),
                  Text(
                    tempText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: fgColor.withValues(alpha: 0.9),
                      fontFeatures: AppTokens.tabularFigures,
                    ),
                  ),
                ],
                if (forceRainSimulation) ...<Widget>[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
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
                        letterSpacing: 0.3,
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
