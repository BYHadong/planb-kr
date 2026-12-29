// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/travel_segment.dart';

/// Slim, airy vertical route thread showing tabular distance, driving time,
/// walk buffer, and delicate `반납 마감 여유` pill between events.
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
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 22,
            height: 44,
            child: CustomPaint(
              painter: _RouteRailPainter(
                railColor: colors.border,
                nodeColor: marginColor,
                surfaceColor: colors.background,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.directions_car_rounded,
                        size: 13.5,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${segment.distanceKm.toStringAsFixed(1)}km  '
                          '${segment.driveMinutes}분',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                            fontFeatures: AppTokens.tabularFigures,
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
                          size: 13,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            '도보 ${segment.walkBufferMinutes}분',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: colors.textMuted,
                              fontFeatures: AppTokens.tabularFigures,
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
                        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: marginColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4.5),
                          Flexible(
                            child: Text(
                              '반납 마감 여유 '
                              '${bufferMinutes >= 0 ? '+$bufferMinutes분' : '$bufferMinutes분'} '
                              '(${segment.marginLevel.label})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: marginColor,
                                fontFeatures: AppTokens.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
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

class _RouteRailPainter extends CustomPainter {
  _RouteRailPainter({
    required this.railColor,
    required this.nodeColor,
    required this.surfaceColor,
  });

  final Color railColor;
  final Color nodeColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final linePaint = Paint()
      ..color = railColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(cx, 2), Offset(cx, cy - 8), linePaint);
    canvas.drawLine(Offset(cx, cy + 8), Offset(cx, size.height - 2), linePaint);

    canvas.drawCircle(Offset(cx, cy), 5.0, Paint()..color = surfaceColor);
    canvas.drawCircle(
      Offset(cx, cy),
      4.2,
      Paint()..color = nodeColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(Offset(cx, cy), 2.3, Paint()..color = nodeColor);
  }

  @override
  bool shouldRepaint(covariant _RouteRailPainter oldDelegate) =>
      oldDelegate.railColor != railColor ||
      oldDelegate.nodeColor != nodeColor ||
      oldDelegate.surfaceColor != surfaceColor;
}
