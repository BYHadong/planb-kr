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
import '../../domain/services/region_catalog.dart';
import '../sheets/event_editor_sheet.dart';
import '../sheets/parking_alternatives_sheet.dart';
import '../sheets/plan_b_trigger_sheet.dart';
import '../widgets/nav_app_picker_sheet.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';
import '../widgets/sync_status_banner.dart';
import '../widgets/timeline_event_card.dart';
import '../widgets/travel_connector_row.dart';
import '../widgets/weather_badge.dart';

/// Tab 0: Airy leisure travel timeline (**일정**).
///
/// Utility controls (theme, offline toggle, reservation import) live in
/// Tabs 2 & 3 (`예약·고정`, `공유·설정`) so 75%+ of the viewport breathes.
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
    final isRainy = state.forceRainSimulation || (state.weather?.isRainy ?? false);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isCompactBar = screenWidth < 390 || textScale > 1.15;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: trip == null
            ? null
            : () => EventEditorSheet.show(
                  context,
                  defaultDayIndex: state.selectedDayIndex,
                ),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          '일정 추가',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      appBar: AppBar(
        titleSpacing: AppTokens.spaceLg,
        title: Row(
          children: <Widget>[
            PlanBBrandMark(size: isCompactBar ? 28 : 32),
            const SizedBox(width: AppTokens.spaceSm + 2),
            Expanded(
              child: Text(
                trip?.title ?? '오늘 타임라인',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isCompactBar ? 16 : 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.spaceMd),
            child: SizedBox(
              height: 36,
              child: Material(
                color: colors.flexBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                ),
                child: InkWell(
                  onTap: () => _pushRoute(context, AppRoutes.sharedView),
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompactBar ? 10 : 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.ios_share_rounded,
                          size: 15,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '공유 링크',
                          style: TextStyle(
                            fontSize: isCompactBar ? 12 : 12.5,
                            fontWeight: FontWeight.w700,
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
          // Sync / Offline / Stale / Undo Banner (only visible when needed)
          SyncStatusBanner(
            isOnline: state.isOnline,
            pendingSyncCount: state.pendingSyncCount,
            canUndo: state.canUndo,
            onUndo: () =>
                ref.read(tripControllerProvider.notifier).undoLastPatch(),
            onFlushSync: () =>
                ref.read(tripControllerProvider.notifier).flushSyncQueue(),
          ),

          // Scrollable airy itinerary ledger
          Expanded(
            child: ResponsiveCenter(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceLg,
                  AppTokens.spaceMd,
                  AppTokens.spaceLg,
                  96,
                ),
                children: <Widget>[
                  // Sub-header: soft day pills + WeatherBadge
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stackHeader =
                          constraints.maxWidth < 360 || textScale > 1.15;
                      final dayCount = trip?.totalDays ?? 1;
                      final dayPills = SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (var i = 0; i < dayCount; i++)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: _DayPill(
                                  label: '${i + 1}일차',
                                  selected: state.selectedDayIndex == i,
                                  onTap: () => ref
                                      .read(tripControllerProvider.notifier)
                                      .selectDay(i),
                                ),
                              ),
                          ],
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
                              child: dayPills,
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
                              child: dayPills,
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          weatherBadge,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppTokens.spaceMd),

                  // Light horizontal situation chips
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

                  // Soft light-azure natural-language prompt pill (>= 54dp)
                  _PromptPillBar(
                    onTap: () => PlanBTriggerSheet.show(context),
                  ),
                  const SizedBox(height: AppTokens.spaceLg),

                  // Itinerary timeline events
                  if (dayEvents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text(
                          '표시할 일정이 없습니다.',
                          style: TextStyle(
                            fontSize: 15,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    for (var index = 0; index < dayEvents.length; index++) ...<Widget>[
                      TimelineEventCard(
                        event: dayEvents[index],
                        isRainyContext: isRainy,
                        onNavigate: () => _handleNavigate(
                          context,
                          ref,
                          dayEvents[index],
                        ),
                        onOpenParking: () => ParkingAlternativesSheet.show(
                          context,
                          targetEvent: dayEvents[index],
                        ),
                        onQuickReplace: !dayEvents[index].isLocked
                            ? () => PlanBTriggerSheet.show(
                                  context,
                                  focusEvent: dayEvents[index],
                                )
                            : null,
                        onEdit: () => EventEditorSheet.show(
                          context,
                          existingEvent: dayEvents[index],
                          defaultDayIndex: dayEvents[index].dayIndex,
                        ),
                        onToggleLock: () => ref
                            .read(tripControllerProvider.notifier)
                            .toggleEventLock(dayEvents[index].id),
                        onDelete: () => _confirmDeleteEvent(
                          context,
                          ref,
                          dayEvents[index],
                        ),
                        onTagTap: (tag) {
                          final controller =
                              ref.read(tripControllerProvider.notifier);
                          controller.clearMemoryFilters();
                          controller.toggleMemoryTag(tag);
                          final router = GoRouter.maybeOf(context);
                          router?.go(AppRoutes.memories);
                        },
                      ),
                      if (index < daySegments.length)
                        TravelConnectorRow(segment: daySegments[index]),
                    ],
                ],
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
    final trip = ref.read(tripControllerProvider).activeTrip;
    final isJapan = RegionCatalog.isJapanCoord(event.navigationTargetCoord) ||
        RegionCatalog.isJapanRegionCode(trip?.regionCode);
    final navApp = await NavAppPickerSheet.show(
      context,
      destinationName: event.navigationTargetName,
      isJapanDestination: isJapan,
    );
    if (navApp == null) return;
    await ref.read(tripControllerProvider.notifier).launchNavigation(
          appType: navApp,
          event: event,
        );
  }

  Future<void> _confirmDeleteEvent(
    BuildContext context,
    WidgetRef ref,
    TimelineEvent event,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('일정을 삭제할까요?'),
        content: Text('"${event.title}" 일정을 타임라인에서 삭제합니다.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.of(dialogCtx).marginCritical,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final controller = ref.read(tripControllerProvider.notifier);
    final deleted = await controller.deleteTimelineEvent(event.id);
    if (!context.mounted || !deleted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text('"${event.title}" 일정을 삭제했습니다.'),
        action: SnackBarAction(
          label: '되돌리기',
          onPressed: () => controller.undoLastDeleteEvent(),
        ),
      ),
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

class _DayPill extends StatelessWidget {
  const _DayPill({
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
      color: selected ? colors.primary : colors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppTokens.radiusXl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? colors.onPrimary : colors.textSecondary,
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
    final bgColor = isSelected ? colors.flexBg : colors.surface;
    final fgColor = isSelected ? colors.primary : colors.textSecondary;
    final borderColor =
        isSelected ? colors.primary.withValues(alpha: 0.45) : colors.border;

    return SizedBox(
      height: 40,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          side: BorderSide(color: borderColor, width: isSelected ? 1.3 : 1.0),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PlanBTriggerGlyph(
                  chip: chip,
                  size: 16,
                  color: fgColor,
                ),
                const SizedBox(width: 6),
                Text(
                  chip.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? colors.primary : colors.textPrimary,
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

/// Soft light-azure natural-language prompt trigger pill (>= 54dp).
class _PromptPillBar extends StatelessWidget {
  const _PromptPillBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      height: AppTokens.kMinDriverTouchHeight,
      child: Material(
        color: colors.commandBarBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(color: colors.primary.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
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
                    size: 19,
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
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.commandBarFg,
                    ),
                  ),
                ),
                PlanBVoiceWaveGlyph(
                  color: colors.primary.withValues(alpha: 0.65),
                  width: 20,
                  height: 16,
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.primary.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
