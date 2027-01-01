// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/demo/demo_trips_data.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/public_api_config.dart';
import '../../domain/models/trip_plan.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';

/// Tab 3: Consumer sharing, demo trip switcher, vehicle profile, theme &
/// offline synchronization hub (**공유·설정**).
class TripShareSettingsScreen extends ConsumerWidget {
  const TripShareSettingsScreen({super.key});

  Future<void> _copyShareLink(BuildContext context, WidgetRef ref) async {
    try {
      final token =
          ref.read(tripControllerProvider.notifier).encodeActiveTripShareToken();
      final link = 'planb://share?data=$token';
      await Clipboard.setData(ClipboardData(text: link));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('공유 링크를 복사했습니다.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('공유 링크 생성 실패: $e')),
      );
    }
  }

  Future<void> _showEditTripDialog(
    BuildContext context,
    WidgetRef ref,
    TripPlan trip,
  ) async {
    final titleCtrl = TextEditingController(text: trip.title);
    var totalDays = trip.totalDays;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('여행 정보 수정'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: '여행 제목'),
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
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
              child: const Text('저장'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && context.mounted) {
      await ref.read(tripControllerProvider.notifier).updateActiveTripMetadata(
            title: titleCtrl.text.trim(),
            totalDays: totalDays,
          );
    }
    titleCtrl.dispose();
  }

  Future<void> _showCreateTripDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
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
                  hintText: 'JEJU / GANGNEUNG / KYUSHU / TOKYO / OSAKA',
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
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
              child: const Text('만들기'),
            ),
          ],
        ),
      ),
    );
    if (created == true && context.mounted) {
      await ref.read(tripControllerProvider.notifier).createNewTrip(
            title: titleCtrl.text.trim(),
            regionCode: regionCtrl.text.trim(),
            startDate: DateTime.now(),
            totalDays: totalDays,
          );
      if (context.mounted) context.go(AppRoutes.home);
    }
    titleCtrl.dispose();
    regionCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final controller = ref.read(tripControllerProvider.notifier);
    final trip = state.activeTrip;
    final vehicleClass = trip?.vehicleClass ?? VehicleSizeClass.sedan;
    final searchRadiusKm = trip?.searchRadiusKm ?? 10.0;
    final jejuTrip = DemoTripsData.jejuTrip();
    final gangneungTrip = DemoTripsData.gangneungTrip();
    final kyushuTrip = DemoTripsData.kyushuTrip();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppTokens.spaceLg,
        title: const Text(
          '공유·설정',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceMd,
              AppTokens.spaceLg,
              AppTokens.spaceXl,
            ),
            children: <Widget>[
              // 1. Companion sharing card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colors.flexBg,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusSm),
                            ),
                            child: Icon(
                              Icons.ios_share_rounded,
                              size: 18,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm + 2),
                          Expanded(
                            child: Text(
                              '동행자 일정 공유',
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
                      const SizedBox(height: 6),
                      Text(
                        '편집자는 1명만 유지하며, 동행자에게는 읽기 전용 스냅샷 링크를 전달합니다.',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      SizedBox(
                        width: double.infinity,
                        height: AppTokens.kMinDriverTouchHeight,
                        child: ElevatedButton.icon(
                          onPressed: trip == null
                              ? null
                              : () => _copyShareLink(context, ref),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text(
                            '공유 링크 복사',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      SizedBox(
                        width: double.infinity,
                        height: AppTokens.kMinDriverTouchHeight,
                        child: OutlinedButton.icon(
                          onPressed: trip == null
                              ? null
                              : () => context.push(AppRoutes.sharedView),
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text(
                            '읽기 전용 스냅샷 보기',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // 2. Demo trip switcher & vehicle profile card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusSm),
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
                              '내 여행 & 차량 설정',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          if (trip != null)
                            TextButton(
                              onPressed: () =>
                                  _showEditTripDialog(context, ref, trip),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              child: const Text('정보 수정'),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push(AppRoutes.trips),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                          ),
                          icon: const Icon(Icons.luggage_rounded, size: 18),
                          label: const Text('전체 여행 보관함 열기'),
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: () => _showCreateTripDialog(context, ref),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('새 여행 만들기'),
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        '여행 코스 전환 (데모)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      _TripSwitchTile(
                        title: jejuTrip.title,
                        subtitle: '${jejuTrip.totalDays}일 코스 · 공항 반납 포함',
                        selected: trip?.tripId == jejuTrip.tripId,
                        onTap: () => controller.switchDemoTrip(jejuTrip),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      _TripSwitchTile(
                        title: gangneungTrip.title,
                        subtitle: '${gangneungTrip.totalDays}일 코스 · 해안 드라이브',
                        selected: trip?.tripId == gangneungTrip.tripId,
                        onTap: () => controller.switchDemoTrip(gangneungTrip),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      _TripSwitchTile(
                        title: kyushuTrip.title,
                        subtitle: '4일 코스 · 규슈 렌터카 34곳 연동',
                        selected: trip?.tripId == kyushuTrip.tripId,
                        onTap: () => controller.switchDemoTrip(kyushuTrip),
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                      Divider(height: 1, color: colors.border),
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        '차량 크기 프로필',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceSm,
                        children: <Widget>[
                          for (final size in VehicleSizeClass.values)
                            _VehiclePill(
                              vehicleClass: size,
                              selected: size == vehicleClass,
                              onTap: () => controller.updateVehicleClass(size),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              '대안 탐색 반경',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.flexBg,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusXs),
                            ),
                            child: Text(
                              '${searchRadiusKm.round()}km',
                              style: TextStyle(
                                fontSize: 13.5,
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
                        onChanged: (r) => controller.updateSearchRadius(r),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // 3. Theme & Offline Sync card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusSm),
                            ),
                            child: Icon(
                              Icons.palette_outlined,
                              size: 18,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm + 2),
                          Expanded(
                            child: Text(
                              '화면 테마 & 오프라인 동기화',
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
                          final textScale =
                              MediaQuery.textScalerOf(context).scale(1.0);
                          final compact =
                              constraints.maxWidth < 310 || textScale > 1.2;
                          if (compact) {
                            return Wrap(
                              spacing: AppTokens.spaceSm,
                              runSpacing: AppTokens.spaceSm,
                              children: <Widget>[
                                for (final mode in const <(ThemeMode, String)>[
                                  (ThemeMode.system, '시스템'),
                                  (ThemeMode.light, '라이트'),
                                  (ThemeMode.dark, '다크'),
                                ])
                                  ChoiceChip(
                                    label: Text(mode.$2),
                                    selected: state.themeMode == mode.$1,
                                    selectedColor: colors.flexBg,
                                    labelStyle: TextStyle(
                                      color: state.themeMode == mode.$1
                                          ? colors.primary
                                          : colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    side: BorderSide(
                                      color: state.themeMode == mode.$1
                                          ? colors.primary
                                          : colors.border,
                                    ),
                                    onSelected: (_) =>
                                        controller.setThemeMode(mode.$1),
                                  ),
                              ],
                            );
                          }

                          return SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: const <ButtonSegment<ThemeMode>>[
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.system,
                                  label: Text('시스템'),
                                ),
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.light,
                                  label: Text('라이트'),
                                ),
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.dark,
                                  label: Text('다크'),
                                ),
                              ],
                              selected: <ThemeMode>{state.themeMode},
                              onSelectionChanged: (values) {
                                if (values.isNotEmpty) {
                                  controller.setThemeMode(values.first);
                                }
                              },
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      Divider(height: 1, color: colors.border),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: state.isOnline,
                        activeThumbColor: colors.primary,
                        title: Text(
                          state.isOnline ? '온라인 연결됨' : '오프라인 모드',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          state.isOnline
                              ? '일정 변경 시 캘린더 큐를 즉시 동기화합니다.'
                              : '오프라인 변경분은 대기 큐에 안전하게 저장됩니다.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.textSecondary,
                          ),
                        ),
                        onChanged: (_) => controller.toggleOnline(),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '대기 중 ${state.pendingSyncCount}건',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: state.pendingSyncCount > 0
                                    ? colors.offlineAccent
                                    : colors.textSecondary,
                                fontFeatures: AppTokens.tabularFigures,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: state.isOnline &&
                                      state.pendingSyncCount > 0
                                  ? () => controller.flushSyncQueue()
                                  : null,
                              icon: const Icon(Icons.sync_rounded, size: 18),
                              label: const Text('지금 동기화'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // 4. Optional official public-data & Kakao Local API keys card
              const _PublicApiConfigCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripSwitchTile extends StatelessWidget {
  const _TripSwitchTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: selected ? colors.flexBg : colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(
          color: selected ? colors.primary : colors.border,
          width: selected ? 1.4 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: <Widget>[
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 20,
                color: selected ? colors.primary : colors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: selected ? colors.flexText : colors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _VehiclePill extends StatelessWidget {
  const _VehiclePill({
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
    final fg = selected ? colors.primary : colors.textSecondary;
    return Material(
      color: selected ? colors.flexBg : colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(
          color: selected ? colors.primary : colors.border,
          width: selected ? 1.4 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PlanBVehicleSilhouette(
                vehicleClass: vehicleClass,
                color: fg,
                width: 34,
                height: 16,
              ),
              const SizedBox(width: 6),
              Text(
                vehicleClass.label,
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

class _PublicApiConfigCard extends ConsumerStatefulWidget {
  const _PublicApiConfigCard();

  @override
  ConsumerState<_PublicApiConfigCard> createState() =>
      _PublicApiConfigCardState();
}

class _PublicApiConfigCardState extends ConsumerState<_PublicApiConfigCard> {
  late final TextEditingController _dataGoKrCtrl;
  late final TextEditingController _kakaoCtrl;
  bool _obscureDataGoKr = true;
  bool _obscureKakao = true;
  bool _isTesting = false;
  String? _testSummary;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(tripControllerProvider).apiConfig;
    _dataGoKrCtrl = TextEditingController(text: cfg.dataGoKrServiceKey);
    _kakaoCtrl = TextEditingController(text: cfg.kakaoRestApiKey);
  }

  @override
  void dispose() {
    _dataGoKrCtrl.dispose();
    _kakaoCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveKeys() async {
    final config = PublicApiConfig(
      dataGoKrServiceKey: _dataGoKrCtrl.text.trim(),
      kakaoRestApiKey: _kakaoCtrl.text.trim(),
    );
    await ref.read(tripControllerProvider.notifier).updatePublicApiConfig(config);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API 설정을 기기에 안전하게 저장했습니다.')),
    );
  }

  Future<void> _testConnection() async {
    setState(() => _isTesting = true);
    final summary =
        await ref.read(tripControllerProvider.notifier).testLiveApiConnectivity();
    if (!mounted) return;
    setState(() {
      _isTesting = false;
      _testSummary = summary;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(summary)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final cfg = ref.watch(tripControllerProvider).apiConfig;
    final hasOfficial = cfg.hasDataGoKrKey || cfg.hasKakaoKey;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Icon(
                        Icons.key_rounded,
                        size: 18,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm + 2),
                    Flexible(
                      child: Text(
                        '공공데이터 & 카카오 API 설정 (선택)',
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
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: hasOfficial ? colors.marginSafeBg : colors.flexBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  ),
                  child: Text(
                    hasOfficial ? '공식 API 활성' : '무키 오픈 API 활성',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: hasOfficial ? colors.marginSafe : colors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'API 키는 기기 로컬 저장소에만 보관되며, 공유 스냅샷 링크에 포함되지 않습니다.',
              style: TextStyle(
                fontSize: 12.5,
                color: colors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            TextField(
              controller: _dataGoKrCtrl,
              obscureText: _obscureDataGoKr,
              decoration: InputDecoration(
                labelText: 'data.go.kr 서비스키 (선택)',
                hintText: '비워두면 Open-Meteo / OSM 무료 API 사용',
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscureDataGoKr = !_obscureDataGoKr),
                  icon: Icon(
                    _obscureDataGoKr
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm + 2),
            TextField(
              controller: _kakaoCtrl,
              obscureText: _obscureKakao,
              decoration: InputDecoration(
                labelText: 'Kakao REST API 키 (선택)',
                hintText: '입력 시 국내 장소·역지오코딩 정확도 향상',
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscureKakao = !_obscureKakao),
                  icon: Icon(
                    _obscureKakao
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                ),
              ),
            ),
            if (_testSummary != null) ...<Widget>[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.marginSafeBg,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: Text(
                  _testSummary!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.marginSafe,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _isTesting ? null : _testConnection,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                      ),
                      child: _isTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('연결 테스트'),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _saveKeys,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                      ),
                      child: const Text('API 키 저장'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
