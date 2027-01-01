// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/services/region_catalog.dart';
import '../widgets/mood_tile_image.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';

/// Full-screen multi-trip hub (**전체 여행 보관함**, `/trips`).
///
/// Lets users browse active & archived itineraries, jump directly to any day,
/// edit title/start date/days, create a new trip, or delete archived trips.
class TripsHubScreen extends ConsumerWidget {
  const TripsHubScreen({super.key});

  String _formatDateRange(TripPlan trip) {
    String fmt(DateTime d) =>
        '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';
    return '${fmt(trip.startDate)} – ${fmt(trip.endDate)}';
  }

  Future<void> _showCreateTripDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final result = await showDialog<_TripFormResult>(
      context: context,
      builder: (_) => _TripFormDialog(
        dialogTitle: '새 여행 만들기',
        confirmLabel: '만들기',
        showRegionField: true,
        initialTitle: '',
        initialRegion: 'JEJU',
        initialStartDate: DateTime.now(),
        initialTotalDays: 2,
      ),
    );
    if (result == null || !context.mounted) return;
    await ref.read(tripControllerProvider.notifier).createNewTrip(
          title: result.title,
          regionCode: result.regionCode,
          startDate: result.startDate,
          totalDays: result.totalDays,
        );
    if (context.mounted) context.go(AppRoutes.home);
  }

  Future<void> _showEditTripDialog(
    BuildContext context,
    WidgetRef ref,
    TripPlan trip,
  ) async {
    final result = await showDialog<_TripFormResult>(
      context: context,
      builder: (_) => _TripFormDialog(
        dialogTitle: '여행 정보 수정',
        confirmLabel: '저장',
        showRegionField: false,
        initialTitle: trip.title,
        initialRegion: trip.regionCode,
        initialStartDate: trip.startDate,
        initialTotalDays: trip.totalDays,
      ),
    );
    if (result == null || !context.mounted) return;
    await ref.read(tripControllerProvider.notifier).updateTripMetadataById(
          trip.tripId,
          title: result.title,
          startDate: result.startDate,
          totalDays: result.totalDays,
        );
  }

  Future<void> _confirmDeleteArchived(
    BuildContext context,
    WidgetRef ref,
    TripPlan trip,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('보관 여행을 삭제할까요?'),
        content: Text('"${trip.title}" 일정을 보관함에서 삭제합니다.'),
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
    await ref
        .read(tripControllerProvider.notifier)
        .deleteArchivedTrip(trip.tripId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final controller = ref.read(tripControllerProvider.notifier);
    final allTrips = state.allSavedTrips;
    final activeId = state.activeTrip?.tripId;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '전체 여행 보관함',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.spaceSm),
            child: TextButton.icon(
              onPressed: () => _showCreateTripDialog(context, ref),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('새 여행'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            children: <Widget>[
              Text(
                '저장된 여행 (${allTrips.length}건)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.textSecondary,
                  fontFeatures: AppTokens.tabularFigures,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              for (final trip in allTrips) ...<Widget>[
                _TripHubCard(
                  trip: trip,
                  isActive: trip.tripId == activeId,
                  dateRange: _formatDateRange(trip),
                  onSelectDay: (dayIndex) async {
                    await controller.selectTripAndDay(
                      trip.tripId,
                      dayIndex: dayIndex,
                      showAllDays: false,
                    );
                    if (context.mounted) context.go(AppRoutes.home);
                  },
                  onSelectAllDays: () async {
                    await controller.selectTripAndDay(
                      trip.tripId,
                      showAllDays: true,
                    );
                    if (context.mounted) context.go(AppRoutes.home);
                  },
                  onEdit: () => _showEditTripDialog(context, ref, trip),
                  onDelete: trip.tripId == activeId
                      ? null
                      : () => _confirmDeleteArchived(context, ref, trip),
                ),
                const SizedBox(height: AppTokens.spaceMd),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TripFormResult {
  const _TripFormResult({
    required this.title,
    required this.regionCode,
    required this.startDate,
    required this.totalDays,
  });

  final String title;
  final String regionCode;
  final DateTime startDate;
  final int totalDays;
}

/// Self-owning dialog widget so its [TextEditingController]s are disposed
/// strictly inside `State.dispose()` after the route pop animation finishes.
class _TripFormDialog extends StatefulWidget {
  const _TripFormDialog({
    required this.dialogTitle,
    required this.confirmLabel,
    required this.showRegionField,
    required this.initialTitle,
    required this.initialRegion,
    required this.initialStartDate,
    required this.initialTotalDays,
  });

  final String dialogTitle;
  final String confirmLabel;
  final bool showRegionField;
  final String initialTitle;
  final String initialRegion;
  final DateTime initialStartDate;
  final int initialTotalDays;

  @override
  State<_TripFormDialog> createState() => _TripFormDialogState();
}

class _TripFormDialogState extends State<_TripFormDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _regionCtrl;
  late DateTime _startDate;
  late int _totalDays;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _regionCtrl = TextEditingController(text: widget.initialRegion);
    _startDate = widget.initialStartDate;
    _totalDays = widget.initialTotalDays;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _regionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.dialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: '여행 제목',
                hintText: '예) 부산 광안리 1박 2일',
              ),
            ),
            if (widget.showRegionField) ...<Widget>[
              const SizedBox(height: 10),
              TextField(
                controller: _regionCtrl,
                decoration: const InputDecoration(
                  labelText: '지역 코드',
                  hintText: 'JEJU / GANGNEUNG / KYUSHU / TOKYO / OSAKA',
                ),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2032),
                );
                if (picked != null && mounted) {
                  setState(() => _startDate = picked);
                }
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
              ),
              icon: const Icon(Icons.calendar_today_rounded, size: 16),
              label: Text(
                '출발일 ${_startDate.year}.${_startDate.month.toString().padLeft(2, '0')}.${_startDate.day.toString().padLeft(2, '0')}',
                style: const TextStyle(
                  fontFeatures: AppTokens.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Text('여행 일수'),
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: _totalDays > 1
                          ? () => setState(() => _totalDays--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text(
                      '$_totalDays일',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTokens.tabularFigures,
                      ),
                    ),
                    IconButton(
                      onPressed: _totalDays < 14
                          ? () => setState(() => _totalDays++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('취소'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(
            _TripFormResult(
              title: _titleCtrl.text.trim(),
              regionCode: _regionCtrl.text.trim(),
              startDate: _startDate,
              totalDays: _totalDays,
            ),
          ),
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _TripHubCard extends StatelessWidget {
  const _TripHubCard({
    required this.trip,
    required this.isActive,
    required this.dateRange,
    required this.onSelectDay,
    required this.onSelectAllDays,
    required this.onEdit,
    this.onDelete,
  });

  final TripPlan trip;
  final bool isActive;
  final String dateRange;
  final ValueChanged<int> onSelectDay;
  final VoidCallback onSelectAllDays;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final cover = trip.events.isNotEmpty ? trip.events.first : null;
    final regionLabel = RegionCatalog.displayLabel(trip.regionCode);

    return Card(
      color: isActive ? colors.flexBg : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(
          color: isActive ? colors.primary : colors.border,
          width: isActive ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (cover != null)
                  MoodTileImage.forEvent(
                    event: cover,
                    size: 56,
                    borderRadius: 12,
                  )
                else
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: PlanBCategoryMedallion(
                        category: EventCategory.attraction,
                        size: 36,
                      ),
                    ),
                  ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? colors.primary
                                  : colors.surfaceMuted,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              isActive ? '진행 중' : '보관됨',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: isActive
                                    ? colors.onPrimary
                                    : colors.textSecondary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              regionLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        trip.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dateRange · 일정 ${trip.events.length}개'
                        '${trip.savedPoolPlaces.isNotEmpty ? ' · 후보 ${trip.savedPoolPlaces.length}곳' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                          fontFeatures: AppTokens.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                ActionChip(
                  label: const Text('전체 보기'),
                  backgroundColor: colors.surface,
                  side: BorderSide(color: colors.border),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                  onPressed: onSelectAllDays,
                ),
                for (var i = 0; i < trip.totalDays; i++)
                  ActionChip(
                    label: Text('${i + 1}일차'),
                    backgroundColor: colors.surface,
                    side: BorderSide(color: colors.border),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                    onPressed: () => onSelectDay(i),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('정보 수정'),
                ),
                if (onDelete != null)
                  TextButton.icon(
                    onPressed: onDelete,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.marginCritical,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: const Text('삭제'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
