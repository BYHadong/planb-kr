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
import '../widgets/responsive_center.dart';
import '../widgets/sync_status_banner.dart';
import '../widgets/timeline_event_card.dart';
import '../widgets/travel_connector_row.dart';
import '../widgets/weather_badge.dart';

/// Main Home / Timeline screen (**오늘 타임라인**).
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

    final compactIconStyle = isCompactBar
        ? IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            minimumSize: const Size(38, 44),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppTokens.spaceMd,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              trip?.title ?? '오늘 타임라인',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompactBar ? 16 : 18,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            if (trip != null)
              Text(
                '${trip.vehicleClass.label} · 반경 ${trip.searchRadiusKm.toStringAsFixed(0)}km',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            onPressed: () =>
                ref.read(tripControllerProvider.notifier).cycleThemeMode(),
            tooltip: themeTooltip,
            style: compactIconStyle,
            icon: Icon(themeIcon, color: colors.textSecondary),
          ),
          IconButton(
            onPressed: () =>
                ref.read(tripControllerProvider.notifier).toggleOnline(),
            tooltip: state.isOnline ? '오프라인 전환' : '온라인 전환',
            style: compactIconStyle,
            icon: Icon(
              state.isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: state.isOnline ? colors.marginSafe : colors.offlineAccent,
            ),
          ),
          IconButton(
            onPressed: () => _pushRoute(context, AppRoutes.importLock),
            tooltip: '가져오기',
            style: compactIconStyle,
            icon: Icon(Icons.file_download_outlined, color: colors.textPrimary),
          ),
          if (isCompactBar)
            IconButton(
              onPressed: () => _pushRoute(context, AppRoutes.sharedView),
              tooltip: '공유 링크',
              style: compactIconStyle,
              icon: Icon(Icons.share_rounded, color: colors.primary),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.spaceSm),
              child: TextButton.icon(
                onPressed: () => _pushRoute(context, AppRoutes.sharedView),
                style: TextButton.styleFrom(
                  foregroundColor: colors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text(
                  '공유 링크',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Day selector + WeatherBadge bar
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
                  final dayChips = SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < (trip?.totalDays ?? 1); i++)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppTokens.spaceSm,
                            ),
                            child: ChoiceChip(
                              label: Text('${i + 1}일차'),
                              selected: state.selectedDayIndex == i,
                              onSelected: (_) => ref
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
                        dayChips,
                        const SizedBox(height: AppTokens.spaceXs),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: weatherBadge,
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: <Widget>[
                      Expanded(child: dayChips),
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

          // Pinned top action bar: one-tap variable chips + 말로 수정하기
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
                  const SizedBox(height: AppTokens.spaceSm),
                  SizedBox(
                    height: AppTokens.kMinDriverTouchHeight,
                    child: ElevatedButton.icon(
                      onPressed: () => PlanBTriggerSheet.show(context),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(
                          double.infinity,
                          AppTokens.kMinDriverTouchHeight,
                        ),
                      ),
                      icon: const Icon(Icons.mic_rounded, size: 22),
                      label: const Text(
                        '말로 수정하기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Scrollable Timeline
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
    final icon = switch (chip) {
      TriggerVariableChip.rain => Icons.umbrella_rounded,
      TriggerVariableChip.closedOrWait => Icons.hourglass_bottom_rounded,
      TriggerVariableChip.parkingAlternative => Icons.local_parking_rounded,
      TriggerVariableChip.lowEnergy => Icons.battery_alert_rounded,
    };

    final bgColor = isSelected ? colors.rainBg : colors.background;
    final fgColor = isSelected ? colors.primary : colors.textPrimary;
    final borderColor = isSelected ? colors.primary : colors.border;

    return SizedBox(
      height: 48,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(color: borderColor, width: isSelected ? 1.8 : 1.0),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceMd),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 18, color: fgColor),
                const SizedBox(width: 6),
                Text(
                  chip.label,
                  style: TextStyle(
                    fontSize: 14,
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
