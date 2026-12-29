// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';

/// High-contrast, driver-friendly timeline event card (>=54dp touch targets).
///
/// Visually separates immutable `LOCK` bookings from flexible `FLEX` stops.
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
    final isLocked = event.isLocked;
    final cardBg = isLocked ? AppTokens.lockBg : AppTokens.surface;
    final borderColor = isLocked ? AppTokens.lockBorder : AppTokens.border;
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
              // Top metadata row: LOCK/FLEX badge + time range + indoor/outdoor or source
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
                      color: isLocked
                          ? AppTokens.lockText
                          : AppTokens.textPrimary,
                    ),
                  ),
                  if (isLocked)
                    _MiniChip(
                      icon: Icons.mail_outline_rounded,
                      label: _sourceDisplayLabel(event.source),
                      bgColor: Colors.white.withValues(alpha: 0.8),
                      fgColor: AppTokens.lockText,
                    )
                  else
                    _MiniChip(
                      icon: event.isIndoor
                          ? Icons.roofing_rounded
                          : Icons.park_rounded,
                      label: event.isIndoor ? '실내' : '야외',
                      bgColor: event.isIndoor
                          ? AppTokens.rainBg
                          : AppTokens.marginSafeBg,
                      fgColor: event.isIndoor
                          ? AppTokens.rainAccent
                          : AppTokens.marginSafe,
                    ),
                  _MiniChip(
                    label: event.category.label,
                    bgColor: AppTokens.surfaceMuted,
                    fgColor: AppTokens.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),

              // Title & Subtitle
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          event.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTokens.textPrimary,
                            height: 1.25,
                          ),
                        ),
                        if (event.subtitle.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            event.subtitle,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTokens.textSecondary,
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
                      icon: const Icon(
                        Icons.swap_horiz_rounded,
                        color: AppTokens.flexBadge,
                      ),
                    ),
                ],
              ),

              if (event.address.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTokens.spaceXs),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: AppTokens.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // LOCK restriction note
              if (isLocked) ...<Widget>[
                const SizedBox(height: AppTokens.spaceSm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceSm + 2,
                    vertical: AppTokens.spaceSm,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: AppTokens.lockBorder.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.lock_rounded,
                        size: 16,
                        color: AppTokens.lockBadge,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          event.reservationCode != null
                              ? '시간 고정 · 자동 변경 불가 (예약번호 ${event.reservationCode})'
                              : '시간 고정 · 자동 변경 불가',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.lockText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Attached backup parking chip
              if (event.attachedParking != null) ...<Widget>[
                const SizedBox(height: AppTokens.spaceSm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceSm + 2,
                    vertical: AppTokens.spaceXs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.flexBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: AppTokens.flexBorder.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.local_parking_rounded,
                        size: 16,
                        color: AppTokens.flexBadge,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '연결 주차장: ${event.attachedParking!.name} '
                          '(도보 ${event.attachedParking!.walkingMinutesToTarget}분)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.flexText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Action buttons (>=54dp touch targets)
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: AppTokens.kMinDriverTouchHeight,
                      child: ElevatedButton.icon(
                        onPressed: onNavigate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isLocked
                              ? AppTokens.lockBadge
                              : AppTokens.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(
                            0,
                            AppTokens.kMinDriverTouchHeight,
                          ),
                        ),
                        icon: const Icon(Icons.navigation_rounded, size: 20),
                        label: const Text('길찾기'),
                      ),
                    ),
                  ),
                  if (!isLocked) ...<Widget>[
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: SizedBox(
                        height: AppTokens.kMinDriverTouchHeight,
                        child: OutlinedButton.icon(
                          onPressed: onOpenParking,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(
                              0,
                              AppTokens.kMinDriverTouchHeight,
                            ),
                          ),
                          icon: const Icon(
                            Icons.local_parking_rounded,
                            size: 20,
                          ),
                          label: const Text('주차 대안'),
                        ),
                      ),
                    ),
                  ],
                ],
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
          color: AppTokens.flexBg,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppTokens.flexBorder),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.swap_horiz_rounded, color: AppTokens.flexBadge),
            SizedBox(width: 6),
            Text(
              'Plan B 교체',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTokens.flexBadge,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isLocked ? AppTokens.lockBadge : AppTokens.flexBadge,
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
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
