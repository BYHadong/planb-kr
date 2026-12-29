// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/travel_segment.dart';

/// Displays calculated driving distance/minutes, walk buffer, and a
/// color-coded `반납 마감 여유` pill between consecutive timeline events.
class TravelConnectorRow extends StatelessWidget {
  const TravelConnectorRow({
    super.key,
    required this.segment,
  });

  final TravelSegment segment;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final marginColor = _marginColor(colors, segment.marginLevel);
    final marginBg = _marginBgColor(colors, segment.marginLevel);
    final bufferMinutes = segment.nextLockBufferMinutes;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 24,
            height: 44,
            child: Center(
              child: Container(
                width: 2.5,
                height: 44,
                decoration: BoxDecoration(
                  color: marginColor.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.directions_car_rounded,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${segment.distanceKm.toStringAsFixed(1)}km · '
                        '차량 ${segment.driveMinutes}분',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (segment.walkBufferMinutes > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.directions_walk_rounded,
                        size: 15,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          '도보 ${segment.walkBufferMinutes}분',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (bufferMinutes != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: marginBg,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      border:
                          Border.all(color: marginColor.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      '반납 마감 여유 '
                      '${bufferMinutes >= 0 ? '+$bufferMinutes분' : '$bufferMinutes분'} '
                      '(${segment.marginLevel.label})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: marginColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Color _marginColor(AppColors colors, DeadlineMarginLevel level) {
    return switch (level) {
      DeadlineMarginLevel.safe => colors.marginSafe,
      DeadlineMarginLevel.tight => colors.marginTight,
      DeadlineMarginLevel.critical => colors.marginCritical,
    };
  }

  static Color _marginBgColor(AppColors colors, DeadlineMarginLevel level) {
    return switch (level) {
      DeadlineMarginLevel.safe => colors.marginSafeBg,
      DeadlineMarginLevel.tight => colors.marginTightBg,
      DeadlineMarginLevel.critical => colors.marginCriticalBg,
    };
  }
}
