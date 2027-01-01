// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/reservation_draft.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/korea_poi_directory.dart';
import '../../domain/services/mood_tile_catalog.dart';
import '../../domain/services/region_catalog.dart';
import '../widgets/mood_tile_image.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';

/// Screen 5: Reservation import, Gmail scan, manual parsing, and Plan A profile setup.
class ImportLockScreen extends ConsumerStatefulWidget {
  const ImportLockScreen({super.key});

  @override
  ConsumerState<ImportLockScreen> createState() => _ImportLockScreenState();
}

class _ImportLockScreenState extends ConsumerState<ImportLockScreen> {
  static const String _sampleJapanListUrl =
      'https://maps.app.goo.gl/nnkqYwTzZxi4S4616';

  final TextEditingController _pasteController = TextEditingController();
  final TextEditingController _gmapsUrlController = TextEditingController();

  @override
  void dispose() {
    _pasteController.dispose();
    _gmapsUrlController.dispose();
    super.dispose();
  }

  Future<void> _handlePreviewGoogleMapsList() async {
    final rawUrl = _gmapsUrlController.text.trim();
    if (rawUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('구글 지도 공유 리스트 링크를 입력해 주세요.')),
      );
      return;
    }
    await ref
        .read(tripControllerProvider.notifier)
        .previewGoogleMapsSharedList(rawUrl);
  }

  Future<void> _handleApplyGoogleMapsPlanA() async {
    final preview = ref.read(tripControllerProvider).importedGoogleMapsPreview;
    if (preview == null) return;
    final ok = await ref
        .read(tripControllerProvider.notifier)
        .applyImportedGoogleMapsPlanA();
    if (!mounted || !ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '"${preview.title}" (${preview.items.length}곳) 플랜 A 여정을 불러왔습니다.',
        ),
      ),
    );
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(AppRoutes.home);
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$month/$day $hour:$min';
  }

  Future<void> _handleConfirmLocks() async {
    final count = await ref
        .read(tripControllerProvider.notifier)
        .confirmSelectedDraftsAsLocks();
    if (!mounted) return;
    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('선택한 예약 $count건을 LOCK 일정으로 반영했습니다.')),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go(AppRoutes.home);
        }
      }
    }
  }

  Future<void> _handleParseText() async {
    final raw = _pasteController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('붙여넣은 예약 텍스트가 없습니다.')),
      );
      return;
    }
    final draft = await ref
        .read(tripControllerProvider.notifier)
        .parseFreeformReservation(raw);
    if (!mounted) return;
    if (draft != null) {
      _pasteController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final controller = ref.read(tripControllerProvider.notifier);
    final trip = state.activeTrip;
    final vehicleClass = trip?.vehicleClass ?? VehicleSizeClass.sedan;
    final searchRadiusKm = trip?.searchRadiusKm ?? 10.0;
    final drafts = state.reservationDrafts;
    final selectableCount =
        drafts.where((d) => d.selectedForLock && !d.isDuplicate).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '예약 가져오기 & 플랜 A 설정',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              _buildGoogleMapsListCard(
                context,
                isLoading: state.isLoading,
                preview: state.importedGoogleMapsPreview,
                onClearPreview: () => controller.clearGoogleMapsPreview(),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _buildVehicleAndRadiusCard(
                context,
                vehicleClass: vehicleClass,
                searchRadiusKm: searchRadiusKm,
                onVehicleChanged: (v) => controller.updateVehicleClass(v),
                onRadiusChanged: (r) => controller.updateSearchRadius(r),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _buildGmailCard(
                context,
                isLoading: state.isLoading,
                drafts: drafts,
                selectableCount: selectableCount,
                onScan: () => controller.scanGmailSamples(),
                onToggleDraft: (id) => controller.toggleDraftSelection(id),
                onConfirm: _handleConfirmLocks,
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _buildManualPasteCard(context, isLoading: state.isLoading),
              if (state.errorMessage != null) ...[
                const SizedBox(height: AppTokens.spaceMd),
                Container(
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  decoration: BoxDecoration(
                    color: colors.marginCriticalBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: colors.marginCritical.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.marginCritical,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceXl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleMapsListCard(
    BuildContext context, {
    required bool isLoading,
    required GoogleMapsListImportPreview? preview,
    required VoidCallback onClearPreview,
  }) {
    final colors = AppColors.of(context);
    final lockCount = preview == null
        ? 0
        : preview.draftPlan.events.where((e) => e.isLocked).length;
    final parkingCount = preview == null
        ? 0
        : preview.draftPlan.events.where((e) => e.attachedParking != null).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.flexBg,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Icon(
                        Icons.map_rounded,
                        size: 18,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm + 2),
                    Flexible(
                      child: Text(
                        '구글 지도 공유 리스트로 플랜 A 가져오기',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.marginSafeBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  ),
                  child: Text(
                    '한국 · 일본 무료 연동',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: colors.marginSafe,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              '공유 리스트의 저장 장소를 기기에서 직접 분석해 일자별 플랜 A 여정과 LOCK 예약을 자동 구성합니다.',
              style: TextStyle(
                fontSize: 12.5,
                color: colors.textSecondary,
                height: 1.38,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            TextField(
              controller: _gmapsUrlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://maps.app.goo.gl/... 공유 리스트 링크 붙여넣기',
                prefixIcon: Icon(Icons.link_rounded, size: 19),
              ),
            ),
            const SizedBox(height: 8),
            ActionChip(
              avatar: Icon(
                Icons.auto_awesome_rounded,
                size: 15,
                color: colors.primary,
              ),
              label: const Text(
                '2027년 2월 일본 여행 (34곳) 링크 채우기',
                style: TextStyle(fontSize: 12),
              ),
              backgroundColor: colors.flexBg,
              side: BorderSide(color: colors.primary.withValues(alpha: 0.25)),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
              onPressed: () {
                setState(() {
                  _gmapsUrlController.text = _sampleJapanListUrl;
                });
              },
            ),
            const SizedBox(height: AppTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: AppTokens.kMinDriverTouchHeight,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : _handlePreviewGoogleMapsList,
                icon: isLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.travel_explore_rounded, size: 20),
                label: const Text(
                  '구글 지도 리스트 불러오기',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (preview != null) ...[
              const SizedBox(height: AppTokens.spaceLg),
              Container(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    preview.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.flexBg,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      RegionCatalog.displayLabel(
                                        preview.regionCode,
                                      ),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: colors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '총 ${preview.items.length}곳 · LOCK $lockCount · 주차 연결 $parkingCount',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textSecondary,
                                  fontFeatures: AppTokens.tabularFigures,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: onClearPreview,
                          tooltip: '미리보기 닫기',
                          icon: const Icon(Icons.close_rounded, size: 19),
                        ),
                      ],
                    ),
                    if (preview.noticeMessageKo != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        preview.noticeMessageKo!,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.marginTight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    // Interactive schedule controls: start date & day count stepper
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: preview.customStartDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2032),
                            );
                            if (picked != null) {
                              ref
                                  .read(tripControllerProvider.notifier)
                                  .updateGoogleMapsPreviewSchedule(
                                    startDate: picked,
                                  );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            size: 15,
                          ),
                          label: Text(
                            '시작일 ${preview.customStartDate.year}.${preview.customStartDate.month.toString().padLeft(2, '0')}.${preview.customStartDate.day.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFeatures: AppTokens.tabularFigures,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: '일수 줄이기',
                                onPressed: preview.customTotalDays > 1
                                    ? () => ref
                                        .read(tripControllerProvider.notifier)
                                        .updateGoogleMapsPreviewSchedule(
                                          totalDays:
                                              preview.customTotalDays - 1,
                                        )
                                    : null,
                                icon: const Icon(Icons.remove_rounded, size: 17),
                              ),
                              Text(
                                '${preview.customTotalDays}일',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: AppTokens.tabularFigures,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: '일수 늘리기',
                                onPressed: preview.customTotalDays < 14
                                    ? () => ref
                                        .read(tripControllerProvider.notifier)
                                        .updateGoogleMapsPreviewSchedule(
                                          totalDays:
                                              preview.customTotalDays + 1,
                                        )
                                    : null,
                                icon: const Icon(Icons.add_rounded, size: 17),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ActionChip(
                          label: const Text(
                            '전체 선택',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () => ref
                              .read(tripControllerProvider.notifier)
                              .setAllGoogleMapsPreviewItems(true),
                        ),
                        ActionChip(
                          label: const Text(
                            '전체 해제',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () => ref
                              .read(tripControllerProvider.notifier)
                              .setAllGoogleMapsPreviewItems(false),
                        ),
                        if (RegionCatalog.isJapanRegionCode(preview.regionCode))
                          ActionChip(
                            label: const Text(
                              '추천 18곳 프리셋',
                              style: TextStyle(fontSize: 11.5),
                            ),
                            backgroundColor: colors.flexBg,
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                            ),
                            onPressed: () => ref
                                .read(tripControllerProvider.notifier)
                                .applyRecommendedKyushuPresetSelection(),
                          ),
                        Text(
                          '선택 ${preview.selectedIndices.length}/${preview.items.length}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                            fontFeatures: AppTokens.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: preview.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final item = preview.items[index];
                          final isSelected =
                              preview.selectedIndices.contains(index);
                          final stubEvent = TimelineEvent(
                            id: 'gmaps_prev_$index',
                            dayIndex: 0,
                            title: item.name,
                            subtitle: '',
                            category: item.category,
                            startTime: preview.customStartDate,
                            endTime: preview.customStartDate
                                .add(const Duration(hours: 1)),
                            coord: item.coord,
                            address: item.address,
                            isLocked: item.isLocked,
                            isIndoor: item.isIndoor,
                            source: ReservationSource.googleMapsList,
                            tags: item.defaultTags,
                          );
                          return InkWell(
                            onTap: () => ref
                                .read(tripControllerProvider.notifier)
                                .toggleGoogleMapsPreviewItem(index),
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: Checkbox(
                                    value: isSelected,
                                    onChanged: (_) => ref
                                        .read(tripControllerProvider.notifier)
                                        .toggleGoogleMapsPreviewItem(index),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                MoodTileImage.forEvent(
                                  event: stubEvent,
                                  size: 36,
                                  borderRadius: 8,
                                  showLockSeal: item.isLocked,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        item.address,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: item.isLocked
                                        ? colors.lockSealBg
                                        : colors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    item.isLocked
                                        ? 'LOCK'
                                        : item.category.label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: item.isLocked
                                          ? colors.lockSealFg
                                          : colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    SizedBox(
                      width: double.infinity,
                      height: AppTokens.kMinDriverTouchHeight,
                      child: ElevatedButton.icon(
                        onPressed:
                            isLoading ? null : _handleApplyGoogleMapsPlanA,
                        icon: const Icon(Icons.playlist_add_check_rounded),
                        label: const Text(
                          '플랜 A 여정으로 가져오기',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleAndRadiusCard(
    BuildContext context, {
    required VehicleSizeClass vehicleClass,
    required double searchRadiusKm,
    required ValueChanged<VehicleSizeClass> onVehicleChanged,
    required ValueChanged<double> onRadiusChanged,
  }) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.flexBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: Icon(
                    Icons.directions_car_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm + 2),
                Expanded(
                  child: Text(
                    '차량 크기 프로필',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final stackVertical =
                    constraints.maxWidth < 340 || textScale > 1.15;

                if (stackVertical) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final size in VehicleSizeClass.values) ...[
                        _VehicleSelectRow(
                          vehicleClass: size,
                          selected: size == vehicleClass,
                          onTap: () => onVehicleChanged(size),
                        ),
                        if (size != VehicleSizeClass.values.last)
                          const SizedBox(height: AppTokens.spaceSm),
                      ],
                    ],
                  );
                }

                return Row(
                  children: [
                    for (var i = 0; i < VehicleSizeClass.values.length; i++) ...[
                      Expanded(
                        child: _VehicleSelectCard(
                          vehicleClass: VehicleSizeClass.values[i],
                          selected: VehicleSizeClass.values[i] == vehicleClass,
                          onTap: () =>
                              onVehicleChanged(VehicleSizeClass.values[i]),
                        ),
                      ),
                      if (i < VehicleSizeClass.values.length - 1)
                        const SizedBox(width: AppTokens.spaceSm),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '대안 탐색 반경',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.flexBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  ),
                  child: Text(
                    '${searchRadiusKm.round()}km',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                      fontFeatures: AppTokens.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            Slider(
              value: searchRadiusKm.clamp(1.0, 50.0),
              min: 1.0,
              max: 50.0,
              divisions: 49,
              label: '${searchRadiusKm.round()}km',
              onChanged: onRadiusChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGmailCard(
    BuildContext context, {
    required bool isLoading,
    required List<ReservationDraft> drafts,
    required int selectableCount,
    required VoidCallback onScan,
    required ValueChanged<String> onToggleDraft,
    required VoidCallback onConfirm,
  }) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.lockSealBg,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Icon(
                        Icons.mail_outline_rounded,
                        size: 18,
                        color: colors.lockSealFg,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm + 2),
                    Flexible(
                      child: Text(
                        'Gmail 예약 메일 연동',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.marginSafeBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  ),
                  child: Text(
                    '읽기 전용 OAuth',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: colors.marginSafe,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              '원문 메일 본문은 서버로 전송되지 않으며, 기기 내에서 숙소·렌터카 예약만 파싱합니다.',
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: AppTokens.kMinDriverTouchHeight,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : onScan,
                icon: const Icon(Icons.mark_email_read_outlined),
                label: const Text(
                  '샘플 예약 메일 스캔하기',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (drafts.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceLg),
              Text(
                '파싱된 예약 초안 (${drafts.length}건)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                  fontFeatures: AppTokens.tabularFigures,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              ...drafts.map(
                (draft) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                  child: _DraftTile(
                    draft: draft,
                    timeLabel:
                        '${_formatDateTime(draft.startTime)} ~ ${_formatDateTime(draft.endTime)}',
                    onToggle: () => onToggleDraft(draft.id),
                    onEdit: () => _editDraft(context, draft),
                    onDelete: () => ref
                        .read(tripControllerProvider.notifier)
                        .deleteReservationDraft(draft.id),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                width: double.infinity,
                height: AppTokens.kMinDriverTouchHeight,
                child: ElevatedButton.icon(
                  onPressed:
                      (!isLoading && selectableCount > 0) ? onConfirm : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.lockBadge,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.lock_rounded, size: 18),
                  label: const Text(
                    '선택 항목 LOCK 확정 반영',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editDraft(BuildContext context, ReservationDraft draft) async {
    final titleCtrl = TextEditingController(text: draft.title);
    final addressCtrl = TextEditingController(text: draft.address);
    final tagCtrl = TextEditingController(text: draft.tags.join(', '));
    var selectedCoord = draft.coord;
    String? helperMsg;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final colors = AppColors.of(ctx);
          final activeRegion =
              ref.read(tripControllerProvider).activeTrip?.regionCode;
          final isOnline = ref.read(tripControllerProvider).isOnline;

          return AlertDialog(
            title: const Text('예약 초안 수정'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: '제목'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: '주소'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        avatar: Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: colors.primary,
                        ),
                        label: const Text(
                          '업체·장소 자동 주소 찾기',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () {
                          final query =
                              '${titleCtrl.text} ${addressCtrl.text}'.trim();
                          final match = KoreaPoiDirectory.matchBestFromText(
                            query,
                            regionCode: activeRegion,
                          );
                          setDialogState(() {
                            if (match != null) {
                              addressCtrl.text = match.roadAddress;
                              selectedCoord = match.coord;
                              helperMsg = '"${match.name}" 주소를 반영했습니다.';
                            } else {
                              helperMsg = '일치하는 업체·장소 주소를 찾지 못했습니다.';
                            }
                          });
                        },
                      ),
                      ActionChip(
                        avatar: Icon(
                          Icons.my_location_rounded,
                          size: 15,
                          color: colors.primary,
                        ),
                        label: const Text(
                          '현위치',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () async {
                          final resolver =
                              ref.read(addressResolverServiceProvider);
                          final res = await resolver.resolveCurrentLocation(
                            regionCode: activeRegion ?? 'JEJU',
                            fallbackAnchor: selectedCoord,
                            isOnline: isOnline,
                          );
                          if (!ctx.mounted) return;
                          setDialogState(() {
                            if (res.resolved != null &&
                                !res.usedFallbackAnchor) {
                              addressCtrl.text = res.resolved!.roadAddress;
                              selectedCoord = res.resolved!.coord;
                              helperMsg = '현위치 주소와 좌표를 반영했습니다.';
                            } else {
                              helperMsg =
                                  res.noticeMessageKo ?? '현위치를 확인하지 못했습니다.';
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  if (helperMsg != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      helperMsg!,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: tagCtrl,
                    decoration: const InputDecoration(
                      labelText: '#해시태그 (쉼표 구분)',
                      hintText: '예) 숙소, 오션뷰, 체크인',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: const Text('취소'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                child: const Text('저장'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true && mounted) {
      final newTitle = titleCtrl.text.trim();
      final parsedTags = MoodTileCatalog.sanitizeTags(
        tagCtrl.text.split(RegExp(r'[\s,]+')),
      );
      final GeoCoord finalCoord = selectedCoord;
      ref.read(tripControllerProvider.notifier).updateReservationDraft(
            draft.copyWith(
              title: newTitle.isEmpty ? draft.title : newTitle,
              address: addressCtrl.text.trim(),
              coord: finalCoord,
              tags: parsedTags,
            ),
          );
    }
    titleCtrl.dispose();
    addressCtrl.dispose();
    tagCtrl.dispose();
  }

  Widget _buildManualPasteCard(
    BuildContext context, {
    required bool isLoading,
  }) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: Icon(
                    Icons.edit_note_rounded,
                    size: 20,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm + 2),
                Expanded(
                  child: Text(
                    '수동 / 캘린더 텍스트 가져오기',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            TextField(
              controller: _pasteController,
              maxLines: 4,
              style: TextStyle(color: colors.textPrimary),
              decoration: InputDecoration(
                hintText:
                    '예약 문자·카톡·캘린더 텍스트를 붙여넣으면 업체명으로 도로명 주소까지 자동 보완합니다.\n예) 롯데렌터카 05/15 10:00 제주공항 / 강릉역 쏘카 06/20 11:00',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                contentPadding: const EdgeInsets.all(AppTokens.spaceMd),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: AppTokens.kMinDriverTouchHeight,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : _handleParseText,
                icon: const Icon(Icons.auto_fix_high_rounded),
                label: const Text(
                  '텍스트 파싱',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleSelectCard extends StatelessWidget {
  const _VehicleSelectCard({
    required this.vehicleClass,
    required this.selected,
    required this.onTap,
  });

  final VehicleSizeClass vehicleClass;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fgColor = selected ? colors.primary : colors.textSecondary;
    return Material(
      color: selected ? colors.flexBg : colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(
          color: selected ? colors.primary : colors.border,
          width: selected ? 1.8 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlanBVehicleSilhouette(
                vehicleClass: vehicleClass,
                color: fgColor,
                width: 58,
                height: 28,
              ),
              const SizedBox(height: 8),
              Text(
                vehicleClass.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? colors.primary : colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VehicleSelectRow extends StatelessWidget {
  const _VehicleSelectRow({
    required this.vehicleClass,
    required this.selected,
    required this.onTap,
  });

  final VehicleSizeClass vehicleClass;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fgColor = selected ? colors.primary : colors.textSecondary;
    return Material(
      color: selected ? colors.flexBg : colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(
          color: selected ? colors.primary : colors.border,
          width: selected ? 1.8 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              PlanBVehicleSilhouette(
                vehicleClass: vehicleClass,
                color: fgColor,
                width: 52,
                height: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  vehicleClass.label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? colors.primary : colors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: colors.primary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DraftTile extends StatelessWidget {
  const _DraftTile({
    required this.draft,
    required this.timeLabel,
    required this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  final ReservationDraft draft;
  final String timeLabel;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isLocked = draft.selectedForLock && !draft.isDuplicate;
    final previewEvent = draft.toLockedEvent(dayIndex: 0);

    return Material(
      color: isLocked ? colors.lockBg : colors.surfaceMuted,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(
          color: isLocked ? colors.lockBorder : colors.border,
          width: 1.1,
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: CheckboxListTile(
              value: isLocked,
              onChanged: draft.isDuplicate ? null : (_) => onToggle(),
              controlAffinity: ListTileControlAffinity.trailing,
              activeColor: colors.lockBadge,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceMd,
                vertical: AppTokens.spaceXs,
              ),
              title: Row(
                children: [
                  MoodTileImage.forEvent(
                    event: previewEvent,
                    size: 42,
                    borderRadius: 10,
                    showLockSeal: isLocked,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      draft.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$timeLabel  ${draft.source.label}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                        fontFeatures: AppTokens.tabularFigures,
                      ),
                    ),
                    if (draft.address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        draft.address,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (draft.isDuplicate)
                          _DraftBadge(
                            label: '중복 감지됨',
                            bgColor: colors.marginTightBg,
                            fgColor: colors.marginTight,
                          ),
                        if (draft.usedLlmFallbackParser)
                          _DraftBadge(
                            label: '폴백 사용',
                            bgColor: colors.offlineBg,
                            fgColor: colors.offlineAccent,
                          ),
                        if (!draft.isDuplicate)
                          _DraftBadge(
                            label: 'LOCK',
                            bgColor: colors.lockBadge,
                            fgColor: Colors.white,
                          ),
                        if (onEdit != null)
                          InkWell(
                            onTap: onEdit,
                            borderRadius: BorderRadius.circular(5),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              child: Text(
                                '수정',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ),
                        if (onDelete != null)
                          InkWell(
                            onTap: onDelete,
                            borderRadius: BorderRadius.circular(5),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              child: Text(
                                '삭제',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.marginCritical,
                                ),
                              ),
                            ),
                          ),
                      ],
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
            width: 4,
            child: ColoredBox(
              color: isLocked ? colors.lockAccent : colors.border,
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftBadge extends StatelessWidget {
  const _DraftBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusXs),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: fgColor,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
