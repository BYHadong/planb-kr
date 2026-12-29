// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';

/// High-contrast, driver-friendly timeline event card (>=54dp touch targets).
class TimelineEventCard extends StatelessWidget {
  const TimelineEventCard({
    super.key,
    required this.event,
    this.onNavigate,
    this.onOpenParking,
    this.onQuickReplace,
  });

  final TimelineEvent event;
  final VoidCallback? onNavigate;
  final VoidCallback? onOpenParking;
  final VoidCallback? onQuickReplace;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isLocked = event.isLocked;
    final cardBg = isLocked ? colors.lockBg : colors.surface;
    final borderColor = isLocked ? colors.lockBorder : colors.border;
    final timeRange =
        '${_formatTime(event.startTime)} – ${_formatTime(event.endTime)}';

    final cardBody = Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: borderColor,
          width: isLocked ? 1.8 : 1.2,
        ),
      ),
      child: InkWell(
        onTap: !isLocked ? onQuickReplace : null,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _TypeBadge(isLocked: isLocked),
                  Text(
                    timeRange,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isLocked ? colors.lockText : colors.textPrimary,
                    ),
                  ),
                  if (isLocked)
                    _MiniChip(
                      icon: Icons.mail_outline_rounded,
                      label: _sourceDisplayLabel(event.source),
                      bgColor: colors.chipOverlay,
                      fgColor: colors.lockText,
                    )
                  else
                    _MiniChip(
                      icon: event.isIndoor
                          ? Icons.roofing_rounded
                          : Icons.park_rounded,
                      label: event.isIndoor ? '실내' : '야외',
                      bgColor:
                          event.isIndoor ? colors.rainBg : colors.marginSafeBg,
                      fgColor: event.isIndoor
                          ? colors.rainAccent
                          : colors.marginSafe,
                    ),
                  _MiniChip(
                    label: event.category.label,
                    bgColor: colors.surfaceMuted,
                    fgColor: colors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          event.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                            height: 1.25,
                          ),
                        ),
                        if (event.subtitle.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            event.subtitle,
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!isLocked && onQuickReplace != null)
                    IconButton(
                      onPressed: onQuickReplace,
                      tooltip: '빠른 교체',
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        color: colors.flexBadge,
                      ),
                    ),
                ],
              ),
              if (event.address.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTokens.spaceXs),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (isLocked) ...<Widget>[
                const SizedBox(height: AppTokens.spaceSm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceSm + 2,
                    vertical: AppTokens.spaceSm,
                  ),
                  decoration: BoxDecoration(
                    color: colors.chipOverlay,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: colors.lockBorder.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_rounded,
                        size: 16,
                        color: colors.lockBadge,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          event.reservationCode != null
                              ? '시간 고정 · 자동 변경 불가 (예약번호 ${event.reservationCode})'
                              : '시간 고정 · 자동 변경 불가',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colors.lockText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (event.attachedParking != null) ...<Widget>[
                const SizedBox(height: AppTokens.spaceSm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceSm + 2,
                    vertical: AppTokens.spaceXs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.flexBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: colors.flexBorder.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.local_parking_rounded,
                        size: 16,
                        color: colors.flexBadge,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '연결 주차장: ${event.attachedParking!.name} '
                          '(도보 ${event.attachedParking!.walkingMinutesToTarget}분)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colors.flexText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final stackVertically = !isLocked &&
                      (constraints.maxWidth < 310 || textScale > 1.25);

                  final navButton = SizedBox(
                    height: AppTokens.kMinDriverTouchHeight,
                    child: ElevatedButton.icon(
                      onPressed: onNavigate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isLocked ? colors.lockBadge : colors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(
                          0,
                          AppTokens.kMinDriverTouchHeight,
                        ),
                      ),
                      icon: const Icon(Icons.navigation_rounded, size: 20),
                      label: const Text(
                        '길찾기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  );

                  if (isLocked) {
                    return SizedBox(width: double.infinity, child: navButton);
                  }

                  final parkingButton = SizedBox(
                    height: AppTokens.kMinDriverTouchHeight,
                    child: OutlinedButton.icon(
                      onPressed: onOpenParking,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(
                          0,
                          AppTokens.kMinDriverTouchHeight,
                        ),
                      ),
                      icon: const Icon(Icons.local_parking_rounded, size: 20),
                      label: const Text(
                        '주차 대안',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  );

                  if (stackVertically) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        navButton,
                        const SizedBox(height: AppTokens.spaceSm),
                        parkingButton,
                      ],
                    );
                  }

                  return Row(
                    children: <Widget>[
                      Expanded(child: navButton),
                      const SizedBox(width: AppTokens.spaceSm),
                      Expanded(child: parkingButton),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );

    if (isLocked || onQuickReplace == null) {
      return cardBody;
    }

    return Dismissible(
      key: ValueKey<String>('swipe_replace_${event.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        onQuickReplace?.call();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppTokens.spaceLg),
        decoration: BoxDecoration(
          color: colors.flexBg,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: colors.flexBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.swap_horiz_rounded, color: colors.flexBadge),
            const SizedBox(width: 6),
            Text(
              'Plan B 교체',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.flexBadge,
              ),
            ),
          ],
        ),
      ),
      child: cardBody,
    );
  }

  static String _sourceDisplayLabel(ReservationSource source) {
    return switch (source) {
      ReservationSource.gmailAccommodation => 'Gmail·숙소',
      ReservationSource.gmailCarRental => 'Gmail·렌터카',
      ReservationSource.calendarImport => '캘린더·고정',
      ReservationSource.manual => '수동 고정',
    };
  }

  static String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.isLocked});

  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isLocked ? colors.lockBadge : colors.flexBadge,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            isLocked ? Icons.lock_rounded : Icons.autorenew_rounded,
            size: 13,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            isLocked ? 'LOCK' : 'FLEX',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final IconData? icon;
  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: fgColor),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
