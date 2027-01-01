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
  await QaBridge.settle(tester, ms: 1600);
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

  testWidgets('Round 9 v7 TripsHub, Selector, All-Days & Live KR APIs QA',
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
      final router = ctx.router;
      final controller = container.read(tripControllerProvider.notifier);

      if (container.read(tripControllerProvider).archivedTrips.length < 2) {
        await controller.initialize(
          fallbackTrip: DemoTripsData.jejuTrip(),
          fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
        );
        await QaBridge.settle(tester, ms: 1200);
      }

      // 05: Active Jeju with live keyless KR Open-Meteo weather!
      final jejuWeather = container.read(tripControllerProvider).weather;
      debugPrint(
        'R9_JEJU_KR_WEATHER label=${jejuWeather?.regionLabel} '
        'cond=${jejuWeather?.condition.label} temp=${jejuWeather?.tempCelsius} '
        'precip=${jejuWeather?.precipitationProb}',
      );
      await _clearSnackBars(tester);
      await QaBridge.capture('05_jeju_live_kr_weather_timeline');

      // 01: Open full-screen TripsHubScreen (/trips) via '내 여행' button
      final myTripsBtn = find.byTooltip('내 여행');
      expect(myTripsBtn, findsOneWidget);
      await tester.tap(myTripsBtn);
      await QaBridge.settle(tester, ms: 700);
      expect(find.text('전체 여행 보관함'), findsOneWidget);
      await _clearSnackBars(tester);
      await QaBridge.capture('01_trips_hub_all');
      debugPrint('R9_TRIPS_HUB=PASS');

      // 08: TripsHubScreen at Foldable Cover 344x882dp @ 1.3x font (0 overflow!)
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      await QaBridge.capture('08_trips_hub_fold_344dp_13x');
      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 600);

      // Pop back to Home
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 400);
      }

      // 02: 예약·고정 -> Google Maps live import interactive 34-place selector!
      await tester.tap(find.text('예약·고정'));
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      await tester.tap(find.text('2027년 2월 일본 여행 (34곳) 링크 채우기'));
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(find.text('구글 지도 리스트 불러오기'));
      await QaBridge.settle(tester, ms: 3800);

      final preview = container.read(tripControllerProvider).importedGoogleMapsPreview;
      expect(preview, isNotNull);
      expect(preview!.items.length, greaterThanOrEqualTo(34));
      await _clearSnackBars(tester);
      final importScroll = find.byType(SingleChildScrollView).first;
      await tester.drag(importScroll, const Offset(0, -180));
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('02_gmaps_interactive_place_selector');
      debugPrint('R9_INTERACTIVE_SELECTOR count=${preview.items.length} selected=${preview.selectedIndices.length}');

      // Apply curated Kyushu Plan A
      await tester.ensureVisible(find.text('플랜 A 여정으로 가져오기'));
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(find.text('플랜 A 여정으로 가져오기'));
      await QaBridge.settle(tester, ms: 1200);
      await _clearSnackBars(tester);

      // 03: Switch to '전체' continuous multi-day view!
      await tester.tap(find.text('전체'));
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      await QaBridge.capture('03_kyushu_all_days_continuous_view');
      debugPrint('R9_ALL_DAYS_VIEW=PASS');

      // 04: Open '후보 장소 (34곳)' sheet showing saved Google Maps places!
      final poolChip = find.textContaining('후보 장소');
      expect(poolChip, findsWidgets);
      await tester.ensureVisible(poolChip.first);
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(poolChip.first);
      await QaBridge.settle(tester, ms: 600);
      await QaBridge.capture('04_kyushu_saved_pool_sheet');
      debugPrint('R9_SAVED_POOL_SHEET=PASS');
      // Close '후보 장소 (34곳)' modal sheet cleanly via rootNavigator
      Navigator.of(
        tester.element(find.text('일정에 추가').first),
        rootNavigator: true,
      ).pop();
      await QaBridge.settle(tester, ms: 400);

      // 06: 공유·설정 tab scrolled to '공공데이터 & 카카오 API 설정 (선택)'
      await tester.tap(find.text('공유·설정'));
      await QaBridge.settle(tester, ms: 550);
      await _clearSnackBars(tester);
      final settingsList = find.byType(ListView).first;
      for (var i = 0;
          i < 6 && find.textContaining('공공데이터 & 카카오 API').evaluate().isEmpty;
          i++) {
        await tester.drag(settingsList, const Offset(0, -520));
        await QaBridge.settle(tester, ms: 250);
      }
      final apiCardTitle = find.textContaining('공공데이터 & 카카오 API');
      expect(apiCardTitle, findsOneWidget);
      // Scroll slightly further so key inputs + '연결 테스트' button shine
      await tester.drag(settingsList, const Offset(0, -280));
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('06_settings_kr_jp_api_status_card');
      debugPrint('R9_API_SETTINGS_CARD=PASS');

      // 07: Tap live '연결 테스트' button (zero keys required!)
      for (var i = 0;
          i < 4 && find.text('연결 테스트').evaluate().isEmpty;
          i++) {
        await tester.drag(settingsList, const Offset(0, -320));
        await QaBridge.settle(tester, ms: 250);
      }
      final testBtn = find.text('연결 테스트');
      await tester.ensureVisible(testBtn);
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(testBtn);
      await QaBridge.settle(tester, ms: 5200);
      await QaBridge.capture('07_settings_api_connectivity_tested');
      debugPrint('R9_API_CONNECTIVITY_TESTED=PASS');

      final logcat = await QaBridge.readLogcat();
      debugPrint('R9_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R9_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });
}
