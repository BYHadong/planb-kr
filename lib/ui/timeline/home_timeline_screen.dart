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
import '../../domain/models/travel_segment.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/region_catalog.dart';
import '../../domain/services/timeline_segment_calculator.dart';
import '../sheets/event_editor_sheet.dart';
import '../sheets/parking_alternatives_sheet.dart';
import '../sheets/plan_b_trigger_sheet.dart';
import '../widgets/mood_tile_image.dart';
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
            padding: const EdgeInsets.only(right: 6),
            child: Tooltip(
              message: '내 여행',
              child: SizedBox(
                width: 36,
                height: 36,
                child: Material(
                  color: colors.surfaceMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: InkWell(
                    onTap: () => _pushRoute(context, AppRoutes.trips),
                    borderRadius: BorderRadius.circular(10),
                    child: Icon(
                      Icons.luggage_rounded,
                      size: 18,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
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
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _DayPill(
                                label: '전체',
                                selected: state.showAllDays,
                                onTap: () => ref
                                    .read(tripControllerProvider.notifier)
                                    .setShowAllDays(true),
                              ),
                            ),
                            for (var i = 0; i < dayCount; i++)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: _DayPill(
                                  label: '${i + 1}일차',
                                  selected: !state.showAllDays &&
                                      state.selectedDayIndex == i,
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

                  // Light horizontal situation chips (+ 후보 장소 drawer when pool exists)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        if (trip != null && trip.savedPoolPlaces.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppTokens.spaceSm,
                            ),
                            child: SizedBox(
                              height: 40,
                              child: Material(
                                color: colors.flexBg,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppTokens.radiusXl),
                                  side: BorderSide(
                                    color:
                                        colors.primary.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: InkWell(
                                  onTap: () => _SavedPoolPlacesSheet.show(
                                    context,
                                    places: trip.savedPoolPlaces,
                                    targetDayIndex: state.selectedDayIndex,
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(AppTokens.radiusXl),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          Icons.bookmark_added_outlined,
                                          size: 16,
                                          color: colors.primary,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '후보 장소 ${trip.savedPoolPlaces.length}곳',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: colors.primary,
                                            fontFeatures:
                                                AppTokens.tabularFigures,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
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

                  // Itinerary timeline events (single day vs all days grouped)
                  if (state.showAllDays && trip != null)
                    for (var d = 0; d < trip.totalDays; d++) ...<Widget>[
                      Padding(
                        padding: EdgeInsets.only(
                          top: d == 0 ? 0 : AppTokens.spaceLg,
                          bottom: AppTokens.spaceSm,
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.flexBg,
                                borderRadius:
                                    BorderRadius.circular(AppTokens.radiusXs),
                              ),
                              child: Text(
                                '${d + 1}일차 · ${trip.dateForDayIndex(d).month.toString().padLeft(2, '0')}/${trip.dateForDayIndex(d).day.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: colors.primary,
                                  fontFeatures: AppTokens.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ..._buildDayCards(
                        context,
                        ref,
                        events: trip.eventsForDay(d),
                        isRainy: isRainy,
                      ),
                    ]
                  else if (dayEvents.isEmpty)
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
                    ..._buildDayCards(
                      context,
                      ref,
                      events: dayEvents,
                      isRainy: isRainy,
                      precomputedSegments: daySegments,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDayCards(
    BuildContext context,
    WidgetRef ref, {
    required List<TimelineEvent> events,
    required bool isRainy,
    List<TravelSegment>? precomputedSegments,
  }) {
    final segments = precomputedSegments ??
        TimelineSegmentCalculator.computeSegments(events);
    final widgets = <Widget>[];
    for (var index = 0; index < events.length; index++) {
      final event = events[index];
      widgets.add(
        TimelineEventCard(
          event: event,
          isRainyContext: isRainy,
          onNavigate: () => _handleNavigate(context, ref, event),
          onOpenParking: () => ParkingAlternativesSheet.show(
            context,
            targetEvent: event,
          ),
          onQuickReplace: !event.isLocked
              ? () => PlanBTriggerSheet.show(context, focusEvent: event)
              : null,
          onEdit: () => EventEditorSheet.show(
            context,
            existingEvent: event,
            defaultDayIndex: event.dayIndex,
          ),
          onToggleLock: () => ref
              .read(tripControllerProvider.notifier)
              .toggleEventLock(event.id),
          onDelete: () => _confirmDeleteEvent(context, ref, event),
          onTagTap: (tag) {
            final controller = ref.read(tripControllerProvider.notifier);
            controller.clearMemoryFilters();
            controller.toggleMemoryTag(tag);
            final router = GoRouter.maybeOf(context);
            router?.go(AppRoutes.memories);
          },
        ),
      );
      if (index < segments.length) {
        widgets.add(TravelConnectorRow(segment: segments[index]));
      }
    }
    return widgets;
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

/// Modal sheet displaying unscheduled saved Google Maps pool places so users
/// can add any place onto the active day in 1 tap.
class _SavedPoolPlacesSheet extends ConsumerStatefulWidget {
  const _SavedPoolPlacesSheet({
    required this.places,
    required this.targetDayIndex,
  });

  final List<GoogleMapsListPlaceItem> places;
  final int targetDayIndex;

  static Future<void> show(
    BuildContext context, {
    required List<GoogleMapsListPlaceItem> places,
    required int targetDayIndex,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
        ),
      ),
      builder: (_) => _SavedPoolPlacesSheet(
        places: places,
        targetDayIndex: targetDayIndex,
      ),
    );
  }

  @override
  ConsumerState<_SavedPoolPlacesSheet> createState() =>
      _SavedPoolPlacesSheetState();
}

class _SavedPoolPlacesSheetState extends ConsumerState<_SavedPoolPlacesSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.places
        : widget.places
            .where((p) =>
                p.name.toLowerCase().contains(q) ||
                p.address.toLowerCase().contains(q))
            .toList();

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceLg,
            AppTokens.spaceMd,
            AppTokens.spaceLg,
            AppTokens.spaceLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text(
                '후보 장소 (${widget.places.length}곳)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.targetDayIndex + 1}일차 일정에 바로 추가할 수 있어요.',
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: '장소명 · 주소 검색',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final stub = TimelineEvent(
                      id: 'pool_prev_$index',
                      dayIndex: widget.targetDayIndex,
                      title: item.name,
                      subtitle: '',
                      category: item.category,
                      startTime: DateTime.now(),
                      endTime: DateTime.now().add(const Duration(hours: 1)),
                      coord: item.coord,
                      address: item.address,
                      isLocked: item.isLocked,
                      isIndoor: item.isIndoor,
                      source: ReservationSource.googleMapsList,
                      tags: item.defaultTags,
                    );
                    return Row(
                      children: <Widget>[
                        MoodTileImage.forEvent(
                          event: stub,
                          size: 44,
                          borderRadius: 10,
                          showLockSeal: item.isLocked,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: colors.textPrimary,
                                ),
                              ),
                              Text(
                                item.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 40,
                          child: OutlinedButton(
                            onPressed: () async {
                              await ref
                                  .read(tripControllerProvider.notifier)
                                  .addSavedPoolPlaceToTimeline(
                                    item,
                                    dayIndex: widget.targetDayIndex,
                                  );
                              if (!context.mounted) return;
                              Navigator.of(context).pop();
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            child: const Text(
                              '일정에 추가',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
