import 'dart:convert';
import 'dart:io';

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

Future<void> _dismissKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await QaBridge.settle(tester, ms: 550);
}

Future<void> _scrollSheetToShow(WidgetTester tester, Finder target) async {
  final sheetScroll = find.descendant(
    of: find.byType(EventEditorSheet),
    matching: find.byType(SingleChildScrollView),
  );
  if (sheetScroll.evaluate().isNotEmpty && target.evaluate().isNotEmpty) {
    await tester.ensureVisible(target.first);
    await QaBridge.settle(tester, ms: 350);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 7 v5 Smart Address Assistant E2E on Byc_device',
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

      final ctx = await _bootApp(tester);
      final container = ctx.container;
      final controller = container.read(tripControllerProvider.notifier);

      if (container.read(tripControllerProvider).archivedTrips.isEmpty) {
        await controller.initialize(
          fallbackTrip: DemoTripsData.jejuTrip(),
          fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
        );
        await QaBridge.settle(tester, ms: 500);
      }

      // Open EventEditorSheet (Create)
      await _clearSnackBars(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await QaBridge.settle(tester, ms: 650);
      expect(find.byType(EventEditorSheet), findsOneWidget);

      // 01: Type '롯데렌터카 제주' -> live auto-detection banner + 3 helper chips
      final titleField = find.byType(TextField).first;
      await tester.enterText(titleField, '롯데렌터카 제주');
      await _dismissKeyboard(tester);
      expect(find.textContaining('자동 인식: 롯데렌터카 제주오토하우스'), findsOneWidget);
      await _scrollSheetToShow(tester, find.text('현위치로 입력'));
      await tester.ensureVisible(find.textContaining('자동 인식: 롯데렌터카 제주오토하우스'));
      await QaBridge.settle(tester, ms: 350);
      await QaBridge.capture('01_editor_smart_address_auto_detect');
      debugPrint('R7_AUTO_DETECT_LOTTE=PASS');

      // 02: Grant Android location permission post-install, then tap '현위치로 입력'
      // and push a live emulator GNSS fix straight into the active listener!
      final grantClient = HttpClient();
      try {
        final req = await grantClient.getUrl(
          Uri.parse('http://127.0.0.1:18923/grant'),
        );
        final resp = await req.close();
        await resp.transform(utf8.decoder).join();
      } finally {
        grantClient.close(force: true);
      }
      await tester.ensureVisible(find.text('현위치로 입력'));
      await QaBridge.settle(tester, ms: 300);
      await tester.tap(find.text('현위치로 입력'));
      await tester.pump(const Duration(milliseconds: 500));
      final geoClient = HttpClient();
      try {
        final req = await geoClient.getUrl(
          Uri.parse('http://127.0.0.1:18923/geo?lng=126.4929&lat=33.5070'),
        );
        final resp = await req.close();
        await resp.transform(utf8.decoder).join();
      } finally {
        geoClient.close(force: true);
      }
      await QaBridge.settle(tester, ms: 4200);
      final addressAfterGps = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == '주소',
      );
      final gpsAddrText =
          tester.widget<TextField>(addressAfterGps.first).controller?.text ?? '';
      debugPrint('R7_GPS_OK_ADDRESS=$gpsAddrText');
      if (gpsAddrText.isEmpty) {
        final bannerTexts = find
            .descendant(
              of: find.byType(EventEditorSheet),
              matching: find.byType(Text),
            )
            .evaluate()
            .map((e) => (e.widget as Text).data ?? '')
            .where((s) => s.contains('위치') || s.contains('주소') || s.contains('권한'))
            .toList();
        debugPrint('R7_GPS_DEBUG_TEXTS=$bannerTexts');
      }
      expect(gpsAddrText.isNotEmpty, isTrue);
      await _scrollSheetToShow(tester, find.text('현위치로 입력'));
      await QaBridge.capture('02_editor_gps_jeju_airport_ok');

      // 04: Open '장소·업체 검색' panel and search '오설록'
      await tester.tap(find.text('장소·업체 검색'));
      await QaBridge.settle(tester, ms: 400);
      final searchInput = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('성산일출봉') ?? false),
      );
      expect(searchInput, findsOneWidget);
      await tester.enterText(searchInput, '오설록');
      await _dismissKeyboard(tester);
      expect(find.textContaining('오설록'), findsWidgets);
      await _scrollSheetToShow(tester, find.text('검색'));
      await QaBridge.settle(tester, ms: 300);
      await QaBridge.capture('04_editor_place_search_panel');
      debugPrint('R7_PLACE_SEARCH_OSULLOC=PASS');

      // 08: Dark Mode inside EventEditorSheet (smart address section)
      controller.setThemeMode(ThemeMode.dark);
      await QaBridge.configure(night: 'yes');
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('08_editor_dark_mode');

      // 07: Foldable Cover 344x882dp @ 1.3x font with smart address helpers open
      controller.setThemeMode(ThemeMode.light);
      await QaBridge.configure(night: 'no');
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      await _scrollSheetToShow(tester, find.text('현위치로 입력'));
      await QaBridge.capture('07_editor_fold_cover_344dp_13x');

      // Reset screen back to slab
      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 600);

      // Close sheet and create unknown place '우도 숨은 땅콩아이스크림' with blank address
      Navigator.of(tester.element(find.byType(EventEditorSheet))).pop();
      await QaBridge.settle(tester, ms: 400);
      await _clearSnackBars(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await QaBridge.settle(tester, ms: 600);
      await tester.enterText(find.byType(TextField).first, '우도 숨은 땅콩아이스크림');
      await _dismissKeyboard(tester);
      final saveBtn = find.descendant(
        of: find.byType(EventEditorSheet),
        matching: find.byType(ElevatedButton),
      );
      await tester.tap(saveBtn.last);
      await QaBridge.settle(tester, ms: 600);

      // 06: Home timeline showing '주소 미입력 · 상호명 검색 길찾기'
      final approxEvent = container
          .read(tripControllerProvider)
          .dayEvents
          .firstWhere((e) => e.title == '우도 숨은 땅콩아이스크림');
      expect(approxEvent.isApproximateLocation, isTrue);
      expect(approxEvent.address, isEmpty);
      await _clearSnackBars(tester);
      final homeList = find.byType(ListView).first;
      await tester.drag(homeList, const Offset(0, -180));
      await QaBridge.settle(tester, ms: 350);
      expect(find.text('주소 미입력 · 상호명 검색 길찾기'), findsOneWidget);
      await QaBridge.capture('06_home_approximate_location_card');
      debugPrint('R7_APPROX_LOCATION_CARD=PASS');

      // Clean up synthetic event
      await controller.deleteTimelineEvent(approxEvent.id);
      await QaBridge.settle(tester, ms: 250);
      await _clearSnackBars(tester);

      // 05: ImportLockScreen manual paste auto-fill ('롯데렌터카 05/15 10:00 제주공항')
      await tester.tap(find.text('예약·고정'));
      await QaBridge.settle(tester, ms: 500);
      final importList = find.byType(ListView).first;
      await tester.drag(importList, const Offset(0, -420));
      await QaBridge.settle(tester, ms: 350);
      final pasteField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('롯데렌터카 05/15') ?? false),
      );
      expect(pasteField, findsOneWidget);
      await tester.enterText(pasteField, '롯데렌터카 05/15 10:00 제주공항');
      await _dismissKeyboard(tester);
      await tester.ensureVisible(find.text('텍스트 파싱'));
      await QaBridge.settle(tester, ms: 300);
      await tester.tap(find.text('텍스트 파싱'));
      await QaBridge.settle(tester, ms: 700);
      await _clearSnackBars(tester);
      await tester.drag(importList, const Offset(0, 180));
      await QaBridge.settle(tester, ms: 350);
      final parsedDrafts = container.read(tripControllerProvider).reservationDrafts;
      debugPrint(
        'R7_PASTE_DRAFTS count=${parsedDrafts.length} '
        'first=${parsedDrafts.isNotEmpty ? "${parsedDrafts.first.title} | ${parsedDrafts.first.address}" : "NONE"}',
      );
      expect(parsedDrafts.isNotEmpty, isTrue);
      expect(
        parsedDrafts.any(
          (d) => d.address.contains('롯데렌터카 제주오토하우스') || d.address.contains('공항로 2'),
        ),
        isTrue,
      );
      await QaBridge.capture('05_import_lock_manual_paste_autofill');
      debugPrint('R7_IMPORT_AUTO_ADDRESS=PASS');

      final logcat = await QaBridge.readLogcat();
      debugPrint('R7_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R7_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });
}
