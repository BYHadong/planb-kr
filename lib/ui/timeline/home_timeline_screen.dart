// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/state/trip_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';
import '../sheets/parking_alternatives_sheet.dart';
import '../sheets/plan_b_trigger_sheet.dart';
import '../widgets/nav_app_picker_sheet.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';
import '../widgets/sync_status_banner.dart';
import '../widgets/timeline_event_card.dart';
import '../widgets/travel_connector_row.dart';
import '../widgets/weather_badge.dart';

/// Main Home / Timeline cockpit screen (**오늘 타임라인**).
class HomeTimelineScreen extends ConsumerWidget {
  const HomeTimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);

    ref.listen<TripState>(tripControllerProvider, (prev, next) {
      final messenger = ScaffoldMessenger.maybeOf(context);

      final navEvent = next.pendingNavEvent;
      if (navEvent != null && navEvent != prev?.pendingNavEvent) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          final consumed = ref
              .read(tripControllerProvider.notifier)
              .consumePendingNavEvent();
          if (consumed != null) {
            _handleNavigate(context, ref, consumed);
          }
        });
      }

      if (messenger == null) return;

      final error = next.errorMessage;
      if (error != null && error != prev?.errorMessage) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: colors.marginCritical,
          ),
        );
        ref.read(tripControllerProvider.notifier).clearMessages();
        return;
      }

      final status = next.statusMessage;
      if (status != null && status != prev?.statusMessage) {
        messenger.showSnackBar(SnackBar(content: Text(status)));
        ref.read(tripControllerProvider.notifier).clearMessages();
      }
    });

    final state = ref.watch(tripControllerProvider);
    final trip = state.activeTrip;
    final dayEvents = state.dayEvents;
    final daySegments = state.daySegments;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isCompactBar = screenWidth < 390 || textScale > 1.15;

    final themeIcon = switch (state.themeMode) {
      ThemeMode.system => Icons.brightness_auto_rounded,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
    };
    final themeTooltip = switch (state.themeMode) {
      ThemeMode.system => '테마: 시스템 (탭하여 라이트)',
      ThemeMode.light => '테마: 라이트 (탭하여 다크)',
      ThemeMode.dark => '테마: 다크 (탭하여 시스템)',
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: isCompactBar ? AppTokens.spaceSm + 2 : AppTokens.spaceMd,
        title: Row(
          children: <Widget>[
            PlanBBrandMark(size: isCompactBar ? 28 : 34),
            const SizedBox(width: AppTokens.spaceSm + 1),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    trip?.title ?? '오늘 타임라인',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isCompactBar ? 15 : 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: colors.textPrimary,
                    ),
                  ),
                  if (trip != null)
                    Text(
                      '${trip.vehicleClass.label}  반경 ${trip.searchRadiusKm.toStringAsFixed(0)}km',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textMuted,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTokens.tabularFigures,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          _AppBarSquircleButton(
            icon: themeIcon,
            color: colors.textSecondary,
            bgColor: colors.surfaceMuted,
            tooltip: themeTooltip,
            compact: isCompactBar,
            onPressed: () =>
                ref.read(tripControllerProvider.notifier).cycleThemeMode(),
          ),
          _AppBarSquircleButton(
            icon: state.isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            color: state.isOnline ? colors.marginSafe : colors.offlineAccent,
            bgColor: state.isOnline ? colors.marginSafeBg : colors.offlineBg,
            tooltip: state.isOnline ? '오프라인 전환' : '온라인 전환',
            compact: isCompactBar,
            onPressed: () =>
                ref.read(tripControllerProvider.notifier).toggleOnline(),
          ),
          _AppBarSquircleButton(
            icon: Icons.file_download_outlined,
            color: colors.textPrimary,
            bgColor: colors.surfaceMuted,
            tooltip: '가져오기',
            compact: isCompactBar,
            onPressed: () => _pushRoute(context, AppRoutes.importLock),
          ),
          if (isCompactBar)
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.spaceSm),
              child: _AppBarSquircleButton(
                icon: Icons.ios_share_rounded,
                color: colors.primary,
                bgColor: colors.flexBg,
                tooltip: '공유 링크',
                compact: true,
                onPressed: () => _pushRoute(context, AppRoutes.sharedView),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(
                left: 4,
                right: AppTokens.spaceMd,
              ),
              child: SizedBox(
                height: 36,
                child: Material(
                  color: colors.flexBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm + 2),
                    side: BorderSide(
                      color: colors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: InkWell(
                    onTap: () => _pushRoute(context, AppRoutes.sharedView),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm + 2),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.ios_share_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '공유 링크',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Day segmented control + custom-vector WeatherBadge bar
          Container(
            width: double.infinity,
            color: colors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceXs,
              AppTokens.spaceMd,
              AppTokens.spaceSm,
            ),
            child: ResponsiveCenter(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stackHeader =
                      constraints.maxWidth < 390 || textScale > 1.15;
                  final dayCount = trip?.totalDays ?? 1;
                  final daySegmented = Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          for (var i = 0; i < dayCount; i++)
                            _DaySegmentTab(
                              label: '${i + 1}일차',
                              selected: state.selectedDayIndex == i,
                              onTap: () => ref
                                  .read(tripControllerProvider.notifier)
                                  .selectDay(i),
                            ),
                        ],
                      ),
                    ),
                  );
                  final weatherBadge = WeatherBadge(
                    weather: state.weather,
                    forceRainSimulation: state.forceRainSimulation,
                    onTap: () => ref
                        .read(tripControllerProvider.notifier)
                        .toggleRainSimulation(),
                  );

                  if (stackHeader) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: daySegmented,
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: weatherBadge,
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: <Widget>[
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: daySegmented,
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceSm),
                      weatherBadge,
                    ],
                  );
                },
              ),
            ),
          ),

          // Sync / Offline / Stale / Undo Banner
          SyncStatusBanner(
            isOnline: state.isOnline,
            pendingSyncCount: state.pendingSyncCount,
            canUndo: state.canUndo,
            onUndo: () =>
                ref.read(tripControllerProvider.notifier).undoLastPatch(),
            onFlushSync: () =>
                ref.read(tripControllerProvider.notifier).flushSyncQueue(),
          ),

          // Pinned cockpit control deck: variable chips + Voice Command Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceSm,
              AppTokens.spaceMd,
              AppTokens.spaceMd,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                bottom: BorderSide(color: colors.border),
              ),
            ),
            child: ResponsiveCenter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final chip in TriggerVariableChip.values)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppTokens.spaceSm,
                            ),
                            child: _VariableChipButton(
                              chip: chip,
                              isSelected: state.selectedTriggers.contains(chip),
                              onTap: () => _handleVariableChipTap(
                                context,
                                ref,
                                chip,
                                dayEvents,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm + 2),
                  _VoiceCommandBar(
                    onTap: () => PlanBTriggerSheet.show(context),
                  ),
                ],
              ),
            ),
          ),

          // Scrollable Route Ledger Timeline
          Expanded(
            child: dayEvents.isEmpty
                ? Center(
                    child: Text(
                      '표시할 일정이 없습니다.',
                      style: TextStyle(
                        fontSize: 16,
                        color: colors.textSecondary,
                      ),
                    ),
                  )
                : ResponsiveCenter(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.spaceMd,
                        AppTokens.spaceMd,
                        AppTokens.spaceMd,
                        AppTokens.spaceXl,
                      ),
                      itemCount: dayEvents.length,
                      itemBuilder: (context, index) {
                        final event = dayEvents[index];
                        final hasConnectorAfter = index < daySegments.length;

                        return Column(
                          children: <Widget>[
                            TimelineEventCard(
                              event: event,
                              onNavigate: () => _handleNavigate(
                                context,
                                ref,
                                event,
                              ),
                              onOpenParking: () =>
                                  ParkingAlternativesSheet.show(
                                context,
                                targetEvent: event,
                              ),
                              onQuickReplace: !event.isLocked
                                  ? () => PlanBTriggerSheet.show(
                                        context,
                                        focusEvent: event,
                                      )
                                  : null,
                            ),
                            if (hasConnectorAfter)
                              TravelConnectorRow(segment: daySegments[index]),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _pushRoute(BuildContext context, String route) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    }
  }

  void _handleVariableChipTap(
    BuildContext context,
    WidgetRef ref,
    TriggerVariableChip chip,
    List<TimelineEvent> dayEvents,
  ) {
    if (chip == TriggerVariableChip.parkingAlternative) {
      final targetEvent = _pickDefaultFlexOrFirst(dayEvents);
      if (targetEvent == null) return;
      ParkingAlternativesSheet.show(context, targetEvent: targetEvent);
      return;
    }

    ref.read(tripControllerProvider.notifier).toggleTrigger(chip);
    PlanBTriggerSheet.show(
      context,
      focusEvent: _pickDefaultFlexOrFirst(dayEvents),
    );
  }

  Future<void> _handleNavigate(
    BuildContext context,
    WidgetRef ref,
    TimelineEvent event,
  ) async {
    final navApp = await NavAppPickerSheet.show(
      context,
      destinationName: event.navigationTargetName,
    );
    if (navApp == null) return;
    await ref.read(tripControllerProvider.notifier).launchNavigation(
          appType: navApp,
          event: event,
        );
  }

  static TimelineEvent? _pickDefaultFlexOrFirst(List<TimelineEvent> events) {
    if (events.isEmpty) return null;
    for (final event in events) {
      if (!event.isLocked) return event;
    }
    return events.first;
  }
}

class _AppBarSquircleButton extends StatelessWidget {
  const _AppBarSquircleButton({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.tooltip,
    required this.compact,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String tooltip;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final boxSize = compact ? 32.0 : 36.0;
    return Padding(
      padding: EdgeInsets.only(left: compact ? 3 : 5),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: boxSize,
              height: boxSize,
              child: Icon(icon, size: compact ? 18 : 19, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _DaySegmentTab extends StatelessWidget {
  const _DaySegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: selected ? colors.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTokens.radiusSm + 1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm + 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? colors.primary : colors.textSecondary,
              fontFeatures: AppTokens.tabularFigures,
            ),
          ),
        ),
      ),
    );
  }
}

class _VariableChipButton extends StatelessWidget {
  const _VariableChipButton({
    required this.chip,
    required this.isSelected,
    required this.onTap,
  });

  final TriggerVariableChip chip;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bgColor = isSelected ? colors.flexBg : colors.background;
    final fgColor = isSelected ? colors.primary : colors.textPrimary;
    final borderColor = isSelected ? colors.primary : colors.border;

    return SizedBox(
      height: 44,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(color: borderColor, width: isSelected ? 1.6 : 1.0),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PlanBTriggerGlyph(
                  chip: chip,
                  size: 18,
                  color: fgColor,
                ),
                const SizedBox(width: 6),
                Text(
                  chip.label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceCommandBar extends StatelessWidget {
  const _VoiceCommandBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      height: AppTokens.kMinDriverTouchHeight,
      child: Material(
        color: colors.commandBarBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.commandMicBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mic_rounded,
                    size: 20,
                    color: colors.commandMicFg,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Text(
                    '말로 수정하기',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.commandBarFg,
                    ),
                  ),
                ),
                PlanBVoiceWaveGlyph(
                  color: colors.commandMicBg.withValues(alpha: 0.9),
                  width: 22,
                  height: 18,
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.commandBarFg.withValues(alpha: 0.72),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
