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
import '../../domain/models/trip_plan.dart';
import '../sheets/event_editor_sheet.dart';
import '../widgets/mood_tile_image.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';

/// Tab 3: Multi-trip travel diary & `#tag` memory search archive (**추억**).
class MemoriesArchiveScreen extends ConsumerStatefulWidget {
  const MemoriesArchiveScreen({super.key});

  @override
  ConsumerState<MemoriesArchiveScreen> createState() =>
      _MemoriesArchiveScreenState();
}

class _MemoriesArchiveScreenState extends ConsumerState<MemoriesArchiveScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCreateTripDialog() async {
    final titleCtrl = TextEditingController();
    final regionCtrl = TextEditingController(text: 'JEJU');
    var totalDays = 2;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('새 여행 만들기'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: '여행 제목',
                  hintText: '예) 부산 광안리 1박 2일',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: regionCtrl,
                decoration: const InputDecoration(
                  labelText: '지역 코드',
                  hintText: 'JEJU / GANGNEUNG / BUSAN',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text('여행 일수'),
                  Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: totalDays > 1
                            ? () => setDialogState(() => totalDays--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                      ),
                      Text(
                        '$totalDays일',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTokens.tabularFigures,
                        ),
                      ),
                      IconButton(
                        onPressed: totalDays < 14
                            ? () => setDialogState(() => totalDays++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 44),
              ),
              child: const Text('만들기'),
            ),
          ],
        ),
      ),
    );

    if (created != true || !mounted) {
      titleCtrl.dispose();
      regionCtrl.dispose();
      return;
    }

    await ref.read(tripControllerProvider.notifier).createNewTrip(
          title: titleCtrl.text.trim(),
          regionCode: regionCtrl.text.trim(),
          startDate: DateTime.now(),
          totalDays: totalDays,
        );
    titleCtrl.dispose();
    regionCtrl.dispose();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  Future<void> _openMemoryEntry(MemoryEntry entry) async {
    final controller = ref.read(tripControllerProvider.notifier);
    if (!entry.isFromActiveTrip) {
      await controller.activateArchivedTrip(entry.tripId);
      if (!mounted) return;
    }
    await EventEditorSheet.show(
      context,
      existingEvent: entry.event,
      defaultDayIndex: entry.event.dayIndex,
    );
  }

  Future<void> _deleteArchivedTrip(TripPlan trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('보관 여행을 삭제할까요?'),
        content: Text('"${trip.title}" 기록이 보관함에서 삭제됩니다.'),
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
    if (confirmed != true || !mounted) return;
    await ref
        .read(tripControllerProvider.notifier)
        .deleteArchivedTrip(trip.tripId);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final controller = ref.read(tripControllerProvider.notifier);
    final allTrips = state.allSavedTrips;
    final availableTags = state.allAvailableTags;
    final entries = state.filteredMemoryEntries;
    final hasFilters = state.memorySearchQuery.trim().isNotEmpty ||
        state.selectedMemoryTags.isNotEmpty;

    if (_searchController.text != state.memorySearchQuery) {
      _searchController.value = TextEditingValue(
        text: state.memorySearchQuery,
        selection: TextSelection.collapsed(
          offset: state.memorySearchQuery.length,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppTokens.spaceLg,
        title: Row(
          children: <Widget>[
            const PlanBBrandMark(size: 30),
            const SizedBox(width: AppTokens.spaceSm + 2),
            const Expanded(
              child: Text(
                '여행 추억 & 검색',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.spaceMd),
            child: TextButton.icon(
              onPressed: _showCreateTripDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('새 여행'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceSm,
              AppTokens.spaceLg,
              AppTokens.spaceXl,
            ),
            children: <Widget>[
              // Search input
              TextField(
                controller: _searchController,
                onChanged: controller.setMemorySearchQuery,
                decoration: InputDecoration(
                  hintText: '장소, 메모, #태그, 여행 제목 검색',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: state.memorySearchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            controller.setMemorySearchQuery('');
                          },
                          icon: const Icon(Icons.clear_rounded, size: 19),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),

              // #tag filter cloud
              if (availableTags.isNotEmpty) ...<Widget>[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      if (hasFilters)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: const Text('필터 초기화'),
                            avatar: const Icon(Icons.close_rounded, size: 15),
                            onPressed: () {
                              _searchController.clear();
                              controller.clearMemoryFilters();
                            },
                          ),
                        ),
                      for (final tag in availableTags)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text('#$tag'),
                            selected: state.selectedMemoryTags.contains(tag),
                            selectedColor: colors.flexBg,
                            checkmarkColor: colors.primary,
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: state.selectedMemoryTags.contains(tag)
                                  ? colors.primary
                                  : colors.textPrimary,
                            ),
                            side: BorderSide(
                              color: state.selectedMemoryTags.contains(tag)
                                  ? colors.primary.withValues(alpha: 0.45)
                                  : colors.border,
                            ),
                            onSelected: (_) => controller.toggleMemoryTag(tag),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
              ],

              // Saved trips carousel
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '여행 기록 (${allTrips.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.textPrimary,
                      fontFeatures: AppTokens.tabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(1.0) > 1.15
                    ? 144
                    : 122,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: allTrips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final trip = allTrips[index];
                    final isActive =
                        state.activeTrip?.tripId == trip.tripId;
                    return _TripArchiveCard(
                      trip: trip,
                      isActive: isActive,
                      onOpen: () async {
                        if (!isActive) {
                          await controller.activateArchivedTrip(trip.tripId);
                        }
                        if (!context.mounted) return;
                        context.go(AppRoutes.home);
                      },
                      onDelete: isActive
                          ? null
                          : () => _deleteArchivedTrip(trip),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Filtered memory list
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '저장된 장소·메모 (${entries.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.textPrimary,
                      fontFeatures: AppTokens.tabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              if (entries.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceXl),
                    child: Column(
                      children: <Widget>[
                        const PlanBRadarEmptyEmblem(size: 62),
                        const SizedBox(height: AppTokens.spaceMd),
                        Text(
                          '조건에 맞는 여행 추억이 없습니다.',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '검색어를 바꾸거나 #태그 필터를 초기화해 보세요.',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                        if (hasFilters) ...<Widget>[
                          const SizedBox(height: AppTokens.spaceMd),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              controller.clearMemoryFilters();
                            },
                            child: const Text('필터 초기화'),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else
                for (final entry in entries) ...<Widget>[
                  _MemoryEntryCard(
                    entry: entry,
                    onTap: () => _openMemoryEntry(entry),
                    onTagTap: controller.toggleMemoryTag,
                  ),
                  const SizedBox(height: AppTokens.spaceSm + 2),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TripArchiveCard extends StatelessWidget {
  const _TripArchiveCard({
    required this.trip,
    required this.isActive,
    required this.onOpen,
    this.onDelete,
  });

  final TripPlan trip;
  final bool isActive;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final coverEvent = trip.events.isNotEmpty ? trip.events.first : null;

    return SizedBox(
      width: 264,
      child: Material(
        color: isActive ? colors.flexBg : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(
            color: isActive ? colors.primary : colors.border,
            width: isActive ? 1.5 : 1.0,
          ),
        ),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: <Widget>[
                if (coverEvent != null)
                  MoodTileImage.forEvent(
                    event: coverEvent,
                    size: 62,
                    borderRadius: 12,
                  )
                else
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: PlanBCategoryMedallion(
                        category: EventCategory.attraction,
                        size: 40,
                      ),
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? colors.primary
                                  : colors.surfaceMuted,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isActive ? '진행 중' : '보관됨',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isActive
                                    ? colors.onPrimary
                                    : colors.textSecondary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (onDelete != null)
                            InkWell(
                              onTap: onDelete,
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: colors.textMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        trip.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${trip.totalDays}일 · 일정 ${trip.events.length}개',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.textMuted,
                          fontFeatures: AppTokens.tabularFigures,
                        ),
                      ),
                    ],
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

class _MemoryEntryCard extends StatelessWidget {
  const _MemoryEntryCard({
    required this.entry,
    required this.onTap,
    required this.onTagTap,
  });

  final MemoryEntry entry;
  final VoidCallback onTap;
  final ValueChanged<String> onTagTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ev = entry.event;
    final dateText =
        '${ev.startTime.month.toString().padLeft(2, '0')}/${ev.startTime.day.toString().padLeft(2, '0')} '
        '${ev.startTime.hour.toString().padLeft(2, '0')}:${ev.startTime.minute.toString().padLeft(2, '0')}';

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              MoodTileImage.forEvent(
                event: ev,
                size: 58,
                borderRadius: 12,
                showLockSeal: ev.isLocked,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: entry.isFromActiveTrip
                                ? colors.flexBg
                                : colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            entry.tripTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: entry.isFromActiveTrip
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          dateText,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: colors.textMuted,
                            fontFeatures: AppTokens.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      ev.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (ev.notes != null && ev.notes!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        ev.notes!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ] else if (ev.address.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        ev.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                    if (ev.tags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: <Widget>[
                          for (final tag in ev.tags.take(4))
                            InkWell(
                              onTap: () => onTagTap(tag),
                              borderRadius: BorderRadius.circular(5),
                              child: Container(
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
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: colors.primary,
                                  ),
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
        ),
      ),
    );
  }
}
