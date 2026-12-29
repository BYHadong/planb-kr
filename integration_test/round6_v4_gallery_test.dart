// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/services/mood_tile_catalog.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/sheets/event_editor_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'qa_bridge.dart';

Future<({ProviderContainer container, GoRouter router})> _bootApp(
  WidgetTester tester,
) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: appServiceOverrides(prefs));
  final router = createAppRouter(initialLocation: AppRoutes.home);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      key: UniqueKey(),
      container: container,
      child: PlanBApp(router: router),
    ),
  );
  await QaBridge.settle(tester, ms: 850);
  return (container: container, router: router);
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  for (final element in find.byType(Scaffold).evaluate()) {
    final messenger = ScaffoldMessenger.maybeOf(element);
    messenger?.clearSnackBars();
    messenger?.removeCurrentSnackBar();
  }
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 6 v4 QA sweep & 18 emulator screenshots on Byc_device',
      (tester) async {
    final errors = <String>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      errors.add(details.exceptionAsString());
      prevOnError?.call(details);
    };

    try {
      await QaBridge.resetConfig();
      await QaBridge.clearLogcat();

      // Verify all 32 mood tile presets load as valid bundled assets!
      expect(MoodTileCatalog.all.length, 32);
      final ctx = await _bootApp(tester);
      final container = ctx.container;
      final router = ctx.router;
      final controller = container.read(tripControllerProvider.notifier);

      // Ensure fallback archived trips (Gangneung) are initialized
      final initialState = container.read(tripControllerProvider);
      if (initialState.archivedTrips.isEmpty) {
        await controller.initialize(
          fallbackTrip: DemoTripsData.jejuTrip(),
          fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
        );
        await QaBridge.settle(tester, ms: 500);
      }
      debugPrint(
        'R6_INIT active=${container.read(tripControllerProvider).activeTrip?.title} '
        'archived=${container.read(tripControllerProvider).archivedTrips.length}',
      );

      // Verify 5-tab Bottom NavigationBar
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('일정'), findsOneWidget);
      expect(find.text('플랜B'), findsOneWidget);
      expect(find.text('예약·고정'), findsOneWidget);
      expect(find.text('추억'), findsOneWidget);
      expect(find.text('공유·설정'), findsOneWidget);

      // Pre-load all 32 mood tiles in Flutter asset bundle to assert 0 missing assets!
      final rootContext = tester.element(find.byType(Scaffold).first);
      for (final preset in MoodTileCatalog.all) {
        final data = await DefaultAssetBundle.of(rootContext).load(preset.assetPath);
        expect(data.lengthInBytes, greaterThan(1000), reason: 'Missing ${preset.assetPath}');
      }
      debugPrint('R6_ALL_32_MOOD_TILES_VERIFIED=PASS');

      // 01: Home 일정 tab (Light) with A+D mood-tile cards, #tags, FAB, 5-tab bar
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('01_home_timeline_ad_mood_light');

      // 03: Rainy mode dynamic mood-tile switching (switch to 2일차 to showcase
      // cafe tile switching from 07_cafe_ocean_dessert -> 08_cafe_rainy_drip!)
      controller.selectDay(1);
      await controller.toggleRainSimulation();
      await QaBridge.settle(tester, ms: 500);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 250);
      await QaBridge.capture('03_home_timeline_rainy_mode');

      // 02: Home 일정 tab (Dark Mode, Day 1, clear weather matching 01)
      controller.selectDay(0);
      await controller.toggleRainSimulation();
      controller.setThemeMode(ThemeMode.dark);
      await QaBridge.configure(night: 'yes');
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 250);
      await QaBridge.capture('02_home_timeline_ad_mood_dark');

      // Back to Light
      controller.setThemeMode(ThemeMode.light);
      await QaBridge.configure(night: 'no');
      await QaBridge.settle(tester, ms: 450);
      await _clearSnackBars(tester);

      // 04: EventEditorSheet (Create) from 일정 추가 FAB
      final fab = find.byType(FloatingActionButton);
      await tester.tap(fab);
      await QaBridge.settle(tester, ms: 650);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      await QaBridge.capture('04_crud_editor_create_sheet');

      // 18: Live Fold ↔ Unfold mid-CRUD draft retention inside EventEditorSheet!
      final editorTitleFinder = find.byType(TextField).first;
      tester.widget<TextField>(editorTitleFinder).controller!.text =
          '성산일출봉 비 오는 날 티하우스';
      await QaBridge.settle(tester, ms: 250);
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.2');
      await QaBridge.settle(tester, ms: 700);
      final draftOnFold =
          tester.widget<TextField>(find.byType(TextField).first).controller!.text;
      expect(draftOnFold, equals('성산일출봉 비 오는 날 티하우스'));
      await QaBridge.capture('18_mid_crud_fold_retention');
      await QaBridge.configure(size: 'reset', density: 'reset', font: '1.0');
      await QaBridge.settle(tester, ms: 650);
      final draftAfterUnfold =
          tester.widget<TextField>(find.byType(TextField).first).controller!.text;
      expect(draftAfterUnfold, equals('성산일출봉 비 오는 날 티하우스'));
      debugPrint('R6_MID_CRUD_FOLD_RETENTION=PASS');

      // Save the new event inside EventEditorSheet
      final saveBtn = find.descendant(
        of: find.byType(EventEditorSheet),
        matching: find.byType(ElevatedButton),
      );
      await tester.ensureVisible(saveBtn.last);
      await tester.tap(saveBtn.last);
      await QaBridge.settle(tester, ms: 550);
      debugPrint(
        'R6_CRUD_CREATE_PRESENT=${container.read(tripControllerProvider).dayEvents.any((e) => e.title.contains('성산일출봉'))}',
      );

      // 06: Home timeline showing newly created event + verify delete & Undo
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 300);
      final homeList = find.byType(ListView).first;
      await tester.drag(homeList, const Offset(0, -140));
      await QaBridge.settle(tester, ms: 350);
      await QaBridge.capture('06_home_after_crud_create_and_undo');
      await tester.drag(homeList, const Offset(0, 300));
      await QaBridge.settle(tester, ms: 300);

      // Verify delete + undoLastDeleteEvent round-trip
      final createdEv = container
          .read(tripControllerProvider)
          .dayEvents
          .firstWhere((e) => e.title.contains('성산일출봉'));
      await controller.deleteTimelineEvent(createdEv.id);
      await QaBridge.settle(tester, ms: 250);
      expect(
        container
            .read(tripControllerProvider)
            .dayEvents
            .any((e) => e.id == createdEv.id),
        isFalse,
      );
      await controller.undoLastDeleteEvent();
      await QaBridge.settle(tester, ms: 250);
      expect(
        container
            .read(tripControllerProvider)
            .dayEvents
            .any((e) => e.id == createdEv.id),
        isTrue,
      );
      // Cleanly remove synthetic event so remaining showcase shots show curated demo
      await controller.deleteTimelineEvent(createdEv.id);
      await QaBridge.settle(tester, ms: 250);
      await _clearSnackBars(tester);
      debugPrint('R6_CRUD_DELETE_UNDO=PASS');

      // 05: EventEditorSheet editing an existing event via ⋮ menu
      final moreBtn = find.byTooltip('일정 메뉴');
      if (moreBtn.evaluate().isNotEmpty) {
        await tester.tap(moreBtn.first);
      } else {
        await tester.tap(find.byType(PopupMenuButton<String>).first);
      }
      await QaBridge.settle(tester, ms: 400);
      await tester.tap(find.text('일정 수정').first);
      await QaBridge.settle(tester, ms: 600);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      await QaBridge.capture('05_crud_editor_edit_existing');
      Navigator.of(tester.element(find.byType(EventEditorSheet))).pop();
      await QaBridge.settle(tester, ms: 350);

      // 09: ParkingAlternativesSheet modal (mandatory disclaimer verbatim)
      // Scroll slightly so card 2's '주차 대안' sits cleanly above the FAB.
      await tester.drag(find.byType(ListView).first, const Offset(0, -240));
      await QaBridge.settle(tester, ms: 350);
      await tester.tap(find.text('주차 대안').first);
      await QaBridge.settle(tester, ms: 550);
      expect(
        find.text('실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다.'),
        findsOneWidget,
      );
      await QaBridge.capture('09_parking_sheet_modal');
      final parkTitle = find.textContaining('근처 주차장 후보');
      if (parkTitle.evaluate().isNotEmpty) {
        Navigator.of(tester.element(parkTitle.first)).pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 07: Tab 1 (플랜B) Light
      await tester.tap(find.text('플랜B'));
      await QaBridge.settle(tester, ms: 450);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 200);
      await QaBridge.capture('07_planb_tab_light');

      // 08: Patch Review full-screen modal (NO bottom nav bar)
      await tester.tap(find.text('패치 초안 만들기'));
      await QaBridge.settle(tester, ms: 650);
      expect(find.byType(NavigationBar), findsNothing);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 200);
      await QaBridge.capture('08_patch_review_modal');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }
      controller.clearPendingPatch();

      // 10: Tab 2 (예약·고정) with 42x42 mood tiles inside draft rows
      await tester.tap(find.text('예약·고정'));
      await QaBridge.settle(tester, ms: 500);
      await tester.tap(find.text('샘플 예약 메일 스캔하기'));
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      final importList = find.byType(ListView).first;
      await tester.drag(importList, const Offset(0, -220));
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('10_import_lock_crud_tab');

      // 11: New Tab 3 (추억) overview Light (Jeju + Gangneung!)
      await tester.tap(find.text('추억'));
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 250);
      await QaBridge.capture('11_memories_tab_overview_light');

      // 12: 추억 tab filtered by #오션뷰 across trips (visible chip on screen!)
      final totalBeforeFilter =
          container.read(tripControllerProvider).filteredMemoryEntries.length;
      final oceanTag = find.text('#오션뷰');
      await tester.tap(oceanTag.first);
      await QaBridge.settle(tester, ms: 450);
      final filteredCount =
          container.read(tripControllerProvider).filteredMemoryEntries.length;
      debugPrint(
        'R6_MEMORY_TAG_FILTER #오션뷰 $totalBeforeFilter -> $filteredCount',
      );
      expect(filteredCount, greaterThan(0));
      expect(filteredCount, lessThan(totalBeforeFilter));
      await QaBridge.capture('12_memories_tab_tag_filtered');

      // 13: 추억 tab (Dark Mode)
      controller.setThemeMode(ThemeMode.dark);
      await QaBridge.configure(night: 'yes');
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('13_memories_tab_dark');
      controller.clearMemoryFilters();

      // 14: Tab 4 (공유·설정) Light with 정보 수정 & 새 여행 만들기 controls
      controller.setThemeMode(ThemeMode.light);
      await QaBridge.configure(night: 'no');
      await tester.tap(find.text('공유·설정'));
      await QaBridge.settle(tester, ms: 500);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 250);
      await QaBridge.capture('14_settings_trip_hub_light');

      // 15: /share read-only snapshot (52x52 mood tiles + #tags, NO nav bar, NO edit buttons)
      final shareToken = controller.encodeActiveTripShareToken();
      router.push(
        '${AppRoutes.sharedView}?data=${Uri.encodeQueryComponent(shareToken)}',
      );
      await QaBridge.settle(tester, ms: 550);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('말로 수정하기'), findsNothing);
      expect(find.text('일정 추가'), findsNothing);
      await QaBridge.capture('15_shared_readonly_mood');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 16: Foldable Cover 344x882dp @ 1.3x font (5-tab NavigationBar check!)
      await tester.tap(find.text('일정'));
      await QaBridge.settle(tester, ms: 350);
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await QaBridge.settle(tester, ms: 250);
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      await _clearSnackBars(tester);
      await QaBridge.settle(tester, ms: 200);
      await QaBridge.capture('16_fold_cover_344dp_13x');

      // 17: Unfolded 720x880dp responsive layout
      await QaBridge.configure(size: '2160x2640', density: '480', font: '1.0');
      await QaBridge.settle(tester, ms: 700);
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await QaBridge.settle(tester, ms: 300);
      await QaBridge.capture('17_unfolded_720dp');

      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 400);

      final logcat = await QaBridge.readLogcat();
      debugPrint('R6_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R6_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });
}
