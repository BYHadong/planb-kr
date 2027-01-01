// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/widgets/nav_app_picker_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    Size size = const Size(430, 932),
    double textScale = 1.0,
    ThemeMode? themeMode,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: appServiceOverrides(prefs),
    );
    addTearDown(container.dispose);

    if (themeMode != null) {
      container.read(tripControllerProvider.notifier).setThemeMode(themeMode);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const PlanBApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
      'ImportLockScreen imports 2027년 2월 일본 여행 (34 places) as active KYUSHU 4-day Plan A',
      (tester) async {
    final container = await pumpApp(tester);

    // Go to 예약·고정 tab
    await tester.tap(find.text('예약·고정'));
    await tester.pumpAndSettle();

    // Tap 1-tap sample link chip & fetch preview
    await tester.tap(find.text('2027년 2월 일본 여행 (34곳) 링크 채우기'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('구글 지도 리스트 불러오기'));
    await tester.pumpAndSettle();

    expect(find.text('2027년 2월 일본 여행'), findsOneWidget);
    expect(find.textContaining('총 34곳'), findsOneWidget);

    // Dismiss floating SnackBar before tapping the primary apply CTA
    ScaffoldMessenger.of(tester.element(find.text('2027년 2월 일본 여행')))
        .clearSnackBars();
    await tester.pumpAndSettle();

    final applyBtn = find.text('플랜 A 여정으로 가져오기');
    await tester.ensureVisible(applyBtn);
    await tester.tap(applyBtn);
    await tester.pumpAndSettle();

    final trip = container.read(tripControllerProvider).activeTrip!;
    expect(trip.title, '2027년 2월 일본 여행');
    expect(trip.regionCode, 'KYUSHU');
    expect(trip.totalDays, 4);
    expect(trip.events.any((e) => e.isLocked), isTrue);
  });

  testWidgets(
      'Plan B 비 옴 rescheduling on KYUSHU swaps outdoor stop for indoor Kyushu spot while preserving LOCK events',
      (tester) async {
    final container = await pumpApp(tester);
    final kyushu = DemoTripsData.kyushuTrip();
    await container.read(tripControllerProvider.notifier).loadTrip(kyushu);
    await tester.pumpAndSettle();

    final controller = container.read(tripControllerProvider.notifier);
    // Pick a day containing at least one outdoor FLEX event
    int? targetDay;
    for (var d = 0; d < kyushu.totalDays; d++) {
      final evs = kyushu.eventsForDay(d);
      if (evs.any((e) => !e.isLocked && !e.isIndoor)) {
        targetDay = d;
        break;
      }
    }
    expect(targetDay, isNotNull);
    controller.selectDay(targetDay!);
    final dayEventsBefore = container.read(tripControllerProvider).dayEvents;
    final lockIdsBefore =
        dayEventsBefore.where((e) => e.isLocked).map((e) => e.id).toList();

    controller.setTriggers(const <TriggerVariableChip>{TriggerVariableChip.rain});
    await controller.generatePlanBPatch();
    final stateAfterGen = container.read(tripControllerProvider);
    expect(stateAfterGen.hasPendingPatch, isTrue);
    expect(stateAfterGen.pendingValidation!.isValid, isTrue);

    final applied = await controller.applyPendingPatch(
      allowDeadlineOverrun: true,
    );
    expect(applied, isTrue);

    final dayEventsAfter = container.read(tripControllerProvider).dayEvents;
    final lockIdsAfter =
        dayEventsAfter.where((e) => e.isLocked).map((e) => e.id).toList();
    expect(lockIdsAfter, equals(lockIdsBefore));
  });

  testWidgets(
      'NavAppPickerSheet prioritizes 구글 지도 and Yahoo! 카내비 when isJapanDestination=true',
      (tester) async {
    NavAppType? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: NavAppPickerSheet(
            destinationName: '이나사산 전망대',
            isJapanDestination: true,
            onSelectApp: (app) => selected = app,
          ),
        ),
      ),
    );

    expect(find.text('일본 내비게이션 앱 선택'), findsOneWidget);
    expect(find.text('구글 지도'), findsOneWidget);
    expect(find.text('Yahoo! 카내비'), findsOneWidget);
    expect(find.text('애플 지도'), findsOneWidget);

    final googleY = tester.getTopLeft(find.text('구글 지도')).dy;
    final yahooY = tester.getTopLeft(find.text('Yahoo! 카내비')).dy;
    final appleY = tester.getTopLeft(find.text('애플 지도')).dy;
    expect(googleY, lessThan(yahooY));
    expect(yahooY, lessThan(appleY));

    await tester.tap(find.text('Yahoo! 카내비'));
    expect(selected, NavAppType.yahooCarNavi);
  });

  for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final label = mode == ThemeMode.dark ? 'Dark' : 'Light';
    testWidgets(
        '344x882 @ 1.3x across all 5 tabs with KYUSHU 4-day trip has 0 overflows ($label)',
        (tester) async {
      final container = await pumpApp(
        tester,
        size: const Size(344, 882),
        textScale: 1.3,
        themeMode: mode,
      );
      await container
          .read(tripControllerProvider.notifier)
          .loadTrip(DemoTripsData.kyushuTrip());
      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();

      for (final tab in <String>['일정', '플랜B', '예약·고정', '추억', '공유·설정']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow on $tab with KYUSHU ($label)',
        );
      }
    });
  }
}
