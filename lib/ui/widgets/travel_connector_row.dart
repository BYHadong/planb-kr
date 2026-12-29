// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
    final marginColor = _marginColor(segment.marginLevel);
    final marginBg = _marginBgColor(segment.marginLevel);
    final bufferMinutes = segment.nextLockBufferMinutes;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // Vertical connector line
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
                    const Icon(
                      Icons.directions_car_rounded,
                      size: 16,
                      color: AppTokens.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${segment.distanceKm.toStringAsFixed(1)}km · '
                      '차량 ${segment.driveMinutes}분',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (segment.walkBufferMinutes > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.directions_walk_rounded,
                        size: 15,
                        color: AppTokens.textMuted,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '도보 ${segment.walkBufferMinutes}분',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textMuted,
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
                      border: Border.all(color: marginColor.withValues(alpha: 0.5)),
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

  static Color _marginColor(DeadlineMarginLevel level) {
    return switch (level) {
      DeadlineMarginLevel.safe => AppTokens.marginSafe,
      DeadlineMarginLevel.tight => AppTokens.marginTight,
      DeadlineMarginLevel.critical => AppTokens.marginCritical,
    };
  }

  static Color _marginBgColor(DeadlineMarginLevel level) {
    return switch (level) {
      DeadlineMarginLevel.safe => AppTokens.marginSafeBg,
      DeadlineMarginLevel.tight => AppTokens.marginTightBg,
      DeadlineMarginLevel.critical => AppTokens.marginCriticalBg,
    };
  }
}
