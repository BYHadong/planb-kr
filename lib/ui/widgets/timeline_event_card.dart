// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';
import 'mood_tile_image.dart';
import 'planb_icons.dart';

/// Airy leisure-travel timeline card featuring an offline mood-tile hero
/// thumbnail, tappable `#tag` pills, CRUD menu, and soft tonal `>=54dp` actions.
class TimelineEventCard extends StatelessWidget {
  const TimelineEventCard({
    super.key,
    required this.event,
    this.isRainyContext = false,
    this.onNavigate,
    this.onOpenParking,
    this.onQuickReplace,
    this.onEdit,
    this.onDelete,
    this.onToggleLock,
    this.onTagTap,
  });

  final TimelineEvent event;
  final bool isRainyContext;
  final VoidCallback? onNavigate;
  final VoidCallback? onOpenParking;
  final VoidCallback? onQuickReplace;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleLock;
  final ValueChanged<String>? onTagTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLocked = event.isLocked;
    final cardBg = isLocked ? colors.lockBg : colors.surface;
    final borderColor = isLocked ? colors.lockBorder : colors.border;
    final railColor = isLocked ? colors.lockAccent : colors.flexBorder;
    final timeRange =
        '${_formatTime(event.startTime)} – ${_formatTime(event.endTime)}';

    final navBg = isLocked ? colors.surfaceMuted : colors.flexBg;
    final navFg = isLocked
        ? (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155))
        : colors.primary;

    final hasMenu = onEdit != null || onToggleLock != null || onDelete != null;
    final visibleTags = event.tags.take(3).toList();
    final extraTagCount = event.tags.length - visibleTags.length;

    final cardBody = Material(
      color: cardBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(
          color: borderColor,
          width: 1.0,
        ),
      ),
      child: Stack(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: InkWell(
              onTap: onEdit ?? (!isLocked ? onQuickReplace : null),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceLg - 1,
                  AppTokens.spaceMd + 2,
                  AppTokens.spaceLg,
                  AppTokens.spaceMd + 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Top metadata row: subtle tag + tabular time + menu
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Wrap(
                            spacing: AppTokens.spaceSm,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              _TypeBadge(isLocked: isLocked),
                              Text(
                                timeRange,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: colors.textPrimary,
                                  fontFeatures: AppTokens.tabularFigures,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              if (isLocked)
                                _MiniTag(
                                  icon: Icons.mail_outline_rounded,
                                  label: _sourceDisplayLabel(event.source),
                                  bgColor: colors.lockSealBg,
                                  fgColor: colors.lockSealFg,
                                )
                              else
                                _MiniTag(
                                  icon: event.isIndoor
                                      ? Icons.roofing_rounded
                                      : Icons.wb_sunny_outlined,
                                  label: event.isIndoor ? '실내' : '야외',
                                  bgColor: event.isIndoor
                                      ? colors.rainBg
                                      : colors.marginSafeBg,
                                  fgColor: event.isIndoor
                                      ? colors.rainAccent
                                      : colors.marginSafe,
                                ),
                            ],
                          ),
                        ),
                        if (hasMenu)
                          PopupMenuButton<String>(
                            tooltip: '일정 메뉴',
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.more_horiz_rounded,
                              size: 20,
                              color: colors.textMuted,
                            ),
                            onSelected: (value) {
                              if (value == 'edit') onEdit?.call();
                              if (value == 'lock') onToggleLock?.call();
                              if (value == 'delete') onDelete?.call();
                            },
                            itemBuilder: (_) => <PopupMenuEntry<String>>[
                              if (onEdit != null)
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(Icons.edit_outlined, size: 18),
                                      SizedBox(width: 8),
                                      Text('일정 수정'),
                                    ],
                                  ),
                                ),
                              if (onToggleLock != null)
                                PopupMenuItem<String>(
                                  value: 'lock',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        isLocked
                                            ? Icons.lock_open_rounded
                                            : Icons.lock_outline_rounded,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(isLocked ? 'LOCK 해제' : 'LOCK 고정'),
                                    ],
                                  ),
                                ),
                              if (onDelete != null)
                                PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: colors.marginCritical,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '일정 삭제',
                                        style: TextStyle(
                                          color: colors.marginCritical,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    // Hero mood-tile illustration + title/subtitle
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        MoodTileImage.forEvent(
                          event: event,
                          isRainyContext: isRainyContext,
                          size: 68,
                          borderRadius: 14,
                          showLockSeal: isLocked,
                          showRainBadge: isRainyContext && event.isIndoor,
                        ),
                        const SizedBox(width: AppTokens.spaceMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                event.title,
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: colors.textPrimary,
                                  letterSpacing: -0.35,
                                  height: 1.25,
                                ),
                              ),
                              if (event.subtitle.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 3),
                                Text(
                                  event.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textSecondary,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                              if (event.address.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 5),
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.place_outlined,
                                      size: 13.5,
                                      color: event.isApproximateLocation
                                          ? colors.marginTight
                                          : colors.textMuted,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        event.address,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                    ),
                                    if (event.isApproximateLocation) ...<Widget>[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.surfaceMuted,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          '상호명 길찾기',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: colors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ] else ...<Widget>[
                                const SizedBox(height: 5),
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.travel_explore_rounded,
                                      size: 13.5,
                                      color: colors.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '주소 미입력 · 상호명 검색 길찾기',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!isLocked && onQuickReplace != null)
                          SizedBox(
                            width: 34,
                            height: 34,
                            child: IconButton(
                              onPressed: onQuickReplace,
                              padding: EdgeInsets.zero,
                              tooltip: '빠른 교체',
                              style: IconButton.styleFrom(
                                backgroundColor: colors.surfaceMuted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: Icon(
                                Icons.swap_horiz_rounded,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    // Compact tappable #tag pills
                    if (visibleTags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: <Widget>[
                          for (final tag in visibleTags)
                            InkWell(
                              onTap: onTagTap != null
                                  ? () => onTagTap!(tag)
                                  : null,
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '#$tag',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                            ),
                          if (extraTagCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceMuted,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '+$extraTagCount',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textMuted,
                                  fontFeatures: AppTokens.tabularFigures,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (isLocked) ...<Widget>[
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      Divider(
                        height: 1,
                        color: colors.lockBorder.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.lock_rounded,
                            size: 14,
                            color: colors.lockSealFg,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              event.reservationCode != null
                                  ? '시간 고정 · 자동 변경 불가 (예약번호 ${event.reservationCode})'
                                  : '시간 고정 · 자동 변경 불가',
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
                    ],
                    if (event.attachedParking != null) ...<Widget>[
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.flexBg,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusSm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const PlanBTriggerGlyph(
                              chip: TriggerVariableChip.parkingAlternative,
                              size: 16,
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
                                  fontFeatures: AppTokens.tabularFigures,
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
                        final textScale =
                            MediaQuery.textScalerOf(context).scale(1.0);
                        final stackVertically = !isLocked &&
                            (constraints.maxWidth < 305 || textScale > 1.25);

                        final navButton = SizedBox(
                          height: AppTokens.kMinDriverTouchHeight,
                          child: ElevatedButton.icon(
                            onPressed: onNavigate,
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: navBg,
                              foregroundColor: navFg,
                              minimumSize: const Size(
                                0,
                                AppTokens.kMinDriverTouchHeight,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusMd,
                                ),
                              ),
                            ),
                            icon: Icon(
                              Icons.navigation_rounded,
                              size: 18,
                              color: navFg,
                            ),
                            label: const Text(
                              '길찾기',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        );

                        if (isLocked) {
                          return SizedBox(
                            width: double.infinity,
                            child: navButton,
                          );
                        }

                        final parkingButton = SizedBox(
                          height: AppTokens.kMinDriverTouchHeight,
                          child: OutlinedButton.icon(
                            onPressed: onOpenParking,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: colors.surface,
                              foregroundColor: colors.textPrimary,
                              side: BorderSide(color: colors.border),
                              minimumSize: const Size(
                                0,
                                AppTokens.kMinDriverTouchHeight,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusMd,
                                ),
                              ),
                            ),
                            icon: const PlanBTriggerGlyph(
                              chip: TriggerVariableChip.parkingAlternative,
                              size: 17,
                            ),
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
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: ColoredBox(color: railColor),
          ),
        ],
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
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.swap_horiz_rounded, color: colors.primary),
            const SizedBox(width: 6),
            Text(
              'Plan B 교체',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: colors.primary,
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
      ReservationSource.googleMapsList => '구글지도·리스트',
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
    final bg = isLocked ? colors.surfaceMuted : colors.flexBg;
    final fg = isLocked ? colors.lockBadge : colors.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveFg = isLocked && isDark ? const Color(0xFFFDE68A) : fg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusXs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            isLocked ? Icons.lock_rounded : Icons.route_rounded,
            size: 11.5,
            color: effectiveFg,
          ),
          const SizedBox(width: 3.5),
          Text(
            isLocked ? 'LOCK' : 'FLEX',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: effectiveFg,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({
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
        borderRadius: BorderRadius.circular(AppTokens.radiusXs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: fgColor),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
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
