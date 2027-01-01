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
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/sheets/event_editor_sheet.dart';
import 'package:plan_b_trip/ui/widgets/nav_app_picker_sheet.dart';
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
  await QaBridge.settle(tester, ms: 900);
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

Future<void> _callBridge(String path) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(Uri.parse('http://127.0.0.1:18923$path'));
    final resp = await req.close();
    await resp.transform(utf8.decoder).join();
  } finally {
    client.close(force: true);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 8 v6 Japan + Google Maps Shared List QA on Byc_device',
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
      await _callBridge('/grant');

      final ctx = await _bootApp(tester);
      final container = ctx.container;
      final router = ctx.router;
      final controller = container.read(tripControllerProvider.notifier);

      if (container.read(tripControllerProvider).archivedTrips.length < 2) {
        await controller.initialize(
          fallbackTrip: DemoTripsData.jejuTrip(),
          fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
        );
        await QaBridge.settle(tester, ms: 500);
      }
      debugPrint(
        'R8_INIT active=${container.read(tripControllerProvider).activeTrip?.title} '
        'archived=${container.read(tripControllerProvider).archivedTrips.length}',
      );

      // 01: 예약·고정 tab -> tap sample chip -> load live Google Maps preview (34 places)
      await tester.tap(find.text('예약·고정'));
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      expect(find.text('구글 지도 공유 리스트로 플랜 A 가져오기'), findsOneWidget);

      await tester.tap(find.text('2027년 2월 일본 여행 (34곳) 링크 채우기'));
      await QaBridge.settle(tester, ms: 300);
      await tester.tap(find.text('구글 지도 리스트 불러오기'));
      await QaBridge.settle(tester, ms: 4000);

      final preview =
          container.read(tripControllerProvider).importedGoogleMapsPreview;
      expect(preview, isNotNull);
      expect(preview!.items.length, greaterThanOrEqualTo(34));
      final lockCount = preview.draftPlan.events.where((e) => e.isLocked).length;
      final parkingCount =
          preview.draftPlan.events.where((e) => e.attachedParking != null).length;
      debugPrint(
        'R8_GMAPS_PREVIEW title=${preview.title} count=${preview.items.length} '
        'lock=$lockCount parking=$parkingCount '
        'offlineFallback=${preview.usedOfflineSeedFallback}',
      );

      await _clearSnackBars(tester);
      final importScroll = find.byType(SingleChildScrollView).first;
      await tester.drag(importScroll, const Offset(0, -140));
      await QaBridge.settle(tester, ms: 350);
      await QaBridge.capture('01_gmaps_import_preview');

      // 02: Apply as active Plan A -> 2027년 2월 일본 여행 Day 1 + live Open-Meteo/JMA weather!
      await tester.ensureVisible(find.text('플랜 A 여정으로 가져오기'));
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(find.text('플랜 A 여정으로 가져오기'));
      await QaBridge.settle(tester, ms: 1800);
      await _clearSnackBars(tester);

      final activeTrip = container.read(tripControllerProvider).activeTrip!;
      expect(activeTrip.regionCode, 'KYUSHU');
      expect(activeTrip.totalDays, 4);
      debugPrint(
        'R8_ACTIVE_JAPAN title=${activeTrip.title} region=${activeTrip.regionCode} '
        'days=${activeTrip.totalDays} events=${activeTrip.events.length} '
        'weather=${container.read(tripControllerProvider).weather?.condition.label} '
        'temp=${container.read(tripControllerProvider).weather?.tempCelsius} '
        'precip=${container.read(tripControllerProvider).weather?.precipitationProb}',
      );
      await QaBridge.capture('02_kyushu_home_day1');

      // 06: Japan-aware NavAppPickerSheet (구글 지도 / Yahoo! 카내비 / 애플 지도 / 네이버지도)
      await tester.tap(find.text('길찾기').first);
      await QaBridge.settle(tester, ms: 550);
      expect(find.byType(NavAppPickerSheet), findsOneWidget);
      expect(find.text('구글 지도'), findsOneWidget);
      expect(find.text('Yahoo! 카내비'), findsOneWidget);
      expect(find.text('애플 지도'), findsOneWidget);
      await QaBridge.capture('06_kyushu_nav_picker');
      debugPrint('R8_JP_NAV_PICKER=PASS');
      Navigator.of(tester.element(find.byType(NavAppPickerSheet))).pop();
      await QaBridge.settle(tester, ms: 350);

      // 03: Day 2 Nagasaki (나가사키 바이오 파크, 시카이로, 후쿠사야, 바이게쓰도, 부라부라, 이나사산)
      await tester.tap(find.text('2일차'));
      await QaBridge.settle(tester, ms: 500);
      await _clearSnackBars(tester);
      await QaBridge.capture('03_kyushu_home_day2');

      // 05: ParkingAlternativesSheet on a Kyushu event (mandatory disclaimer verbatim)
      final parkingBtns = find.text('주차 대안');
      await tester.ensureVisible(parkingBtns.first);
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(parkingBtns.first);
      await QaBridge.settle(tester, ms: 1200);
      expect(
        find.text('실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다.'),
        findsOneWidget,
      );
      await QaBridge.capture('05_kyushu_parking_sheet');
      debugPrint('R8_JP_PARKING_SHEET=PASS');
      final parkTitle = find.textContaining('근처 주차장 후보');
      if (parkTitle.evaluate().isNotEmpty) {
        Navigator.of(tester.element(parkTitle.first)).pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 07: Live Fukuoka Airport GPS (130.4436, 33.5815) -> EventEditorSheet -> 현위치로 입력
      controller.selectDay(0);
      await QaBridge.settle(tester, ms: 350);
      await _clearSnackBars(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await QaBridge.settle(tester, ms: 650);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      await tester.ensureVisible(find.text('현위치로 입력'));
      await QaBridge.settle(tester, ms: 300);
      await tester.tap(find.text('현위치로 입력'));
      // Real wall-clock wait for Android LocationManager.getCurrentLocation to subscribe
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await _callBridge('/geo?lng=130.4436&lat=33.5815');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await _callBridge('/geo?lng=130.4436&lat=33.5815');
      await QaBridge.settle(tester, ms: 5500);
      final addrField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == '주소',
      );
      final fukAddress =
          tester.widget<TextField>(addrField.first).controller?.text ?? '';
      debugPrint('R8_GPS_FUKUOKA_ADDRESS=$fukAddress');
      if (fukAddress.isEmpty) {
        final texts = find
            .descendant(of: find.byType(EventEditorSheet), matching: find.byType(Text))
            .evaluate()
            .map((e) => (e.widget as Text).data ?? '')
            .where((s) => s.contains('위치') || s.contains('GPS') || s.contains('권한') || s.contains('주소'))
            .toList();
        debugPrint('R8_GPS_DEBUG_TEXTS=$texts');
      }
      await tester.ensureVisible(find.text('현위치로 입력'));
      await QaBridge.settle(tester, ms: 300);
      await QaBridge.capture('07_kyushu_gps_fukuoka');
      expect(fukAddress.isNotEmpty, isTrue);
      Navigator.of(tester.element(find.byType(EventEditorSheet))).pop();
      await QaBridge.settle(tester, ms: 350);

      // 04: Plan B '비 옴' on KYUSHU -> Patch Review full-screen modal (LOCK preserved!)
      await tester.tap(find.text('플랜B'));
      await QaBridge.settle(tester, ms: 450);
      await _clearSnackBars(tester);
      controller.setTriggers(<TriggerVariableChip>{TriggerVariableChip.rain});
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(find.text('패치 초안 만들기'));
      await QaBridge.settle(tester, ms: 1200);
      expect(find.byType(NavigationBar), findsNothing);
      await QaBridge.capture('04_kyushu_patch_review');
      debugPrint('R8_JP_PLANB_PATCH_REVIEW=PASS');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }
      controller.clearPendingPatch();

      // 08: Foldable Cover 344x882dp @ 1.3x font with 4-day Kyushu pills (0 overflow!)
      await tester.tap(find.text('일정'));
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      await _clearSnackBars(tester);
      await QaBridge.capture('08_kyushu_fold_cover_344dp_13x');

      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 400);

      final logcat = await QaBridge.readLogcat();
      debugPrint('R8_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R8_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });
}
