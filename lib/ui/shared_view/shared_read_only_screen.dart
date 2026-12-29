// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/trip_controller.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/trip_plan.dart';

/// Screen 6: Read-only snapshot view obeying the 1-editor principle.
///
/// Strictly hides all edit controls, variable trigger chips, natural-language
/// prompt buttons, Undo, and Gmail import actions.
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
    final selectedApp = await showModalBottomSheet<NavAppType>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${event.title} 길찾기',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                ...NavAppType.values.map(
                  (app) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                    child: SizedBox(
                      height: AppTokens.kMinDriverTouchHeight,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(sheetContext).pop(app),
                        icon: const Icon(Icons.map_outlined),
                        label: Text(app.label),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedApp == null || !context.mounted) return;
    await ref.read(tripControllerProvider.notifier).launchNavigation(
          appType: selectedApp,
          event: event,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTokens.rainBg,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: const Text(
                '읽기 전용 스냅샷',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTokens.rainAccent,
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
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppTokens.textSecondary,
                    ),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(AppTokens.spaceLg),
                children: [
                  _buildSummaryCard(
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
                          child: Text(
                            'Day ${dayIndex + 1}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTokens.primary,
                            ),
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
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required TripPlan trip,
    required String? weatherText,
    required String? shareToken,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              trip.title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTokens.textPrimary,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              children: [
                if (weatherText != null)
                  _InfoChip(
                    label: weatherText,
                    bgColor: AppTokens.rainBg,
                    fgColor: AppTokens.rainAccent,
                  ),
                _InfoChip(
                  label: '${trip.totalDays}일 일정',
                  bgColor: AppTokens.surfaceMuted,
                  fgColor: AppTokens.textSecondary,
                ),
                _InfoChip(
                  label: trip.vehicleClass.label,
                  bgColor: AppTokens.surfaceMuted,
                  fgColor: AppTokens.textSecondary,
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
                  icon: const Icon(Icons.copy),
                  label: const Text('공유 링크 복사'),
                ),
              ),
            ],
          ],
        ),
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
    return Card(
      color: event.isLocked ? AppTokens.lockBg : AppTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(
          color: event.isLocked ? AppTokens.lockBorder : AppTokens.border,
          width: event.isLocked ? 1.2 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: event.isLocked
                        ? AppTokens.lockBadge
                        : AppTokens.flexBadge,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    event.isLocked ? 'LOCK' : 'FLEX',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTokens.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Text(
                  timeRange,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  event.isIndoor ? '실내' : '야외',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              event.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTokens.textPrimary,
              ),
            ),
            if (event.address.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                event.address,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTokens.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: AppTokens.kMinDriverTouchHeight,
              child: OutlinedButton.icon(
                onPressed: onOpenMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('길찾기 / 지도 열기'),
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
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fgColor,
        ),
      ),
    );
  }
}
