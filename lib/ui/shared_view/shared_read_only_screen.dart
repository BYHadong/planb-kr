// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/services/region_catalog.dart';
import '../widgets/mood_tile_image.dart';
import '../widgets/nav_app_picker_sheet.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';

/// Screen 6: Editorial Travel Itinerary Pass — read-only snapshot view obeying
/// the 1-editor principle. Strictly hides all edit controls, variable trigger
/// chips, natural-language prompt buttons, Undo, and Gmail import actions.
class SharedReadOnlyScreen extends ConsumerWidget {
  const SharedReadOnlyScreen({
    super.key,
    this.encodedToken,
  });

  final String? encodedToken;

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min';
  }

  Future<void> _copyShareLink(BuildContext context, String token) async {
    final link = 'planb://share?data=$token';
    await Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('공유 링크를 복사했습니다.')),
    );
  }

  Future<void> _openNavigation(
    BuildContext context,
    WidgetRef ref,
    TimelineEvent event,
  ) async {
    final trip = ref.read(tripControllerProvider).activeTrip;
    final isJapan = RegionCatalog.isJapanCoord(event.navigationTargetCoord) ||
        RegionCatalog.isJapanRegionCode(trip?.regionCode);
    final selectedApp = await NavAppPickerSheet.show(
      context,
      destinationName: event.title,
      isJapanDestination: isJapan,
    );
    if (selectedApp == null || !context.mounted) return;
    await ref.read(tripControllerProvider.notifier).launchNavigation(
          appType: selectedApp,
          event: event,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final controller = ref.read(tripControllerProvider.notifier);

    TripPlan? trip;
    String? shareToken = encodedToken;
    String? decodeError;

    if (encodedToken != null && encodedToken!.trim().isNotEmpty) {
      try {
        trip = controller.decodeShareToken(encodedToken!.trim());
      } catch (e) {
        decodeError = '공유 스냅샷을 해석하지 못했습니다.';
      }
    } else if (state.activeTrip != null) {
      trip = state.activeTrip;
      try {
        shareToken = controller.encodeActiveTripShareToken();
      } catch (_) {
        shareToken = null;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text(
              '공유 일정',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: colors.rainBg,
                  borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                ),
                child: Text(
                  '읽기 전용 스냅샷',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: colors.rainAccent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: trip == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceXl),
                  child: Text(
                    decodeError ?? '표시할 공유 일정 스냅샷이 없습니다.',
                    style: TextStyle(
                      fontSize: 15,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              )
            : ResponsiveCenter(
                child: ListView(
                  padding: const EdgeInsets.all(AppTokens.spaceLg),
                  children: [
                    _buildItineraryPassHeader(
                      context,
                      trip: trip,
                      weatherText: state.weather?.badgeText,
                      shareToken: shareToken,
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    ...List.generate(trip.totalDays, (dayIndex) {
                      final events = trip!.eventsForDay(dayIndex);
                      if (events.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTokens.spaceSm,
                              top: AppTokens.spaceXs,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Day ${dayIndex + 1}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: colors.primary,
                                    fontFeatures: AppTokens.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...events.map(
                            (event) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppTokens.spaceMd,
                              ),
                              child: _ReadOnlyEventCard(
                                event: event,
                                timeRange:
                                    '${_formatTime(event.startTime)} ~ ${_formatTime(event.endTime)}',
                                onOpenMap: () =>
                                    _openNavigation(context, ref, event),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildItineraryPassHeader(
    BuildContext context, {
    required TripPlan trip,
    required String? weatherText,
    required String? shareToken,
  }) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Deep cobalt pass header strip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            decoration: BoxDecoration(
              color: colors.commandBarBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTokens.radiusLg - 1),
              ),
            ),
            child: Row(
              children: [
                const PlanBBrandMark(size: 38),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PlanB KR 일정 패스',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: colors.primary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trip.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: colors.commandBarFg,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  children: [
                    if (weatherText != null)
                      _InfoChip(
                        label: weatherText,
                        bgColor: colors.rainBg,
                        fgColor: colors.rainAccent,
                      ),
                    _InfoChip(
                      label: '${trip.totalDays}일 일정',
                      bgColor: colors.surfaceMuted,
                      fgColor: colors.textSecondary,
                    ),
                    _InfoChip(
                      label: trip.vehicleClass.label,
                      bgColor: colors.surfaceMuted,
                      fgColor: colors.textSecondary,
                    ),
                  ],
                ),
                if (shareToken != null && shareToken.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.spaceMd),
                  SizedBox(
                    width: double.infinity,
                    height: AppTokens.kMinDriverTouchHeight,
                    child: OutlinedButton.icon(
                      onPressed: () => _copyShareLink(context, shareToken),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text(
                        '공유 링크 복사',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyEventCard extends StatelessWidget {
  const _ReadOnlyEventCard({
    required this.event,
    required this.timeRange,
    required this.onOpenMap,
  });

  final TimelineEvent event;
  final String timeRange;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isLocked = event.isLocked;
    return Container(
      decoration: BoxDecoration(
        color: isLocked ? colors.lockBg : colors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: isLocked ? colors.lockBorder : colors.border,
          width: 1.1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd - 1),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd + 6,
                AppTokens.spaceMd + 2,
                AppTokens.spaceMd + 2,
                AppTokens.spaceMd + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppTokens.spaceSm,
                    runSpacing: AppTokens.spaceXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: isLocked ? colors.lockBadge : colors.flexBadge,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusXs),
                        ),
                        child: Text(
                          isLocked ? 'LOCK' : 'FLEX',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Text(
                        timeRange,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                          fontFeatures: AppTokens.tabularFigures,
                        ),
                      ),
                      Text(
                        event.isIndoor ? '실내' : '야외',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceSm + 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      MoodTileImage.forEvent(
                        event: event,
                        size: 52,
                        borderRadius: 12,
                        showLockSeal: isLocked,
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: colors.textPrimary,
                              ),
                            ),
                            if (event.address.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                event.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                            if (event.tags.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final tag in event.tags.take(3))
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceMuted,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        '#$tag',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  SizedBox(
                    width: double.infinity,
                    height: AppTokens.kMinDriverTouchHeight,
                    child: OutlinedButton.icon(
                      onPressed: onOpenMap,
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text(
                        '길찾기 / 지도 열기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(
                color: isLocked ? colors.lockAccent : colors.flexBorder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusXs),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fgColor,
          fontFeatures: AppTokens.tabularFigures,
        ),
      ),
    );
  }
}
