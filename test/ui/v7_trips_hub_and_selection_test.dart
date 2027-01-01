// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/settings/trip_share_settings_screen.dart';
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
      'HomeTimelineScreen 전체 day toggle shows all days and 후보 장소 sheet adds item',
      (tester) async {
    final container = await pumpApp(tester);
    final kyushu = DemoTripsData.kyushuTrip();
    await container.read(tripControllerProvider.notifier).loadTrip(kyushu);
    await tester.pumpAndSettle();

    // Tap 전체 pill
    await tester.tap(find.text('전체'));
    await tester.pumpAndSettle();
    expect(container.read(tripControllerProvider).showAllDays, isTrue);
    expect(find.textContaining('1일차 ·'), findsOneWidget);

    // Scroll down to verify Day 2 header is rendered in all-days mode
    await tester.scrollUntilVisible(
      find.textContaining('2일차 ·'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('2일차 ·'), findsWidgets);

    // Scroll back up to 후보 장소 pill
    await tester.scrollUntilVisible(
      find.text('후보 장소 34곳'),
      -400,
      scrollable: find.byType(Scrollable).first,
    );
    final initialCount =
        container.read(tripControllerProvider).activeTrip!.events.length;
    await tester.tap(find.text('후보 장소 34곳'));
    await tester.pumpAndSettle();
    expect(find.text('후보 장소 (34곳)'), findsOneWidget);

    await tester.tap(find.text('일정에 추가').first);
    await tester.pumpAndSettle();
    expect(
      container.read(tripControllerProvider).activeTrip!.events.length,
      initialCount + 1,
    );
  });

  testWidgets(
      'ImportLockScreen Google Maps preview supports 전체 해제, 추천 18곳 프리셋, and day stepper',
      (tester) async {
    final container = await pumpApp(tester);

    await tester.tap(find.text('예약·고정'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2027년 2월 일본 여행 (34곳) 링크 채우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('구글 지도 리스트 불러오기'));
    await tester.pumpAndSettle();

    ScaffoldMessenger.of(tester.element(find.text('2027년 2월 일본 여행')))
        .clearSnackBars();
    await tester.pumpAndSettle();

    // Clear all -> 0/34
    final clearBtn = find.text('전체 해제');
    await tester.ensureVisible(clearBtn);
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();
    expect(find.text('선택 0/34'), findsOneWidget);

    // Recommended 18-place preset -> 18/34
    final presetBtn = find.text('추천 18곳 프리셋');
    await tester.ensureVisible(presetBtn);
    await tester.tap(presetBtn);
    await tester.pumpAndSettle();
    expect(find.text('선택 18/34'), findsOneWidget);

    // Increment day count from 4 -> 5
    final incDaysBtn = find.byTooltip('일수 늘리기');
    await tester.ensureVisible(incDaysBtn);
    await tester.pumpAndSettle();
    await tester.tap(incDaysBtn);
    await tester.pumpAndSettle();
    expect(
      container
          .read(tripControllerProvider)
          .importedGoogleMapsPreview!
          .customTotalDays,
      5,
    );

    final applyBtn = find.text('플랜 A 여정으로 가져오기');
    await tester.ensureVisible(applyBtn);
    await tester.tap(applyBtn);
    await tester.pumpAndSettle();

    final trip = container.read(tripControllerProvider).activeTrip!;
    expect(trip.totalDays, 5);
    expect(trip.savedPoolPlaces, hasLength(34));
  });

  testWidgets(
      'TripsHubScreen lists saved trips, switches day, and edits trip title',
      (tester) async {
    final container = await pumpApp(tester);

    await tester.tap(find.byTooltip('내 여행'));
    await tester.pumpAndSettle();
    expect(find.text('전체 여행 보관함'), findsOneWidget);
    expect(find.text('저장된 여행 (3건)'), findsOneWidget);

    // Edit active trip title
    await tester.tap(find.text('정보 수정').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '제주 힐링 드라이브 수정됨');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(
      container.read(tripControllerProvider).activeTrip!.title,
      '제주 힐링 드라이브 수정됨',
    );
    expect(find.text('제주 힐링 드라이브 수정됨'), findsOneWidget);

    // Jump straight to Day 2
    await tester.tap(find.text('2일차').first);
    await tester.pumpAndSettle();
    expect(container.read(tripControllerProvider).selectedDayIndex, 1);
  });

  testWidgets(
      'TripShareSettingsScreen saves optional API keys and tests connectivity',
      (tester) async {
    final container = await pumpApp(tester);

    await tester.tap(find.text('공유·설정'));
    await tester.pumpAndSettle();

    final settingsScroll = find
        .descendant(
          of: find.byType(TripShareSettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final keyCardTitle = find.text('공공데이터 & 카카오 API 설정 (선택)');
    await tester.scrollUntilVisible(
      keyCardTitle,
      250,
      scrollable: settingsScroll,
    );
    await tester.pumpAndSettle();

    final kakaoField = find.widgetWithText(
      TextField,
      'Kakao REST API 키 (선택)',
    );
    await tester.enterText(kakaoField, 'demo_kakao_rest_key_123');
    await tester.tap(find.text('API 키 저장'));
    await tester.pumpAndSettle();

    expect(
      container.read(tripControllerProvider).apiConfig.kakaoRestApiKey,
      'demo_kakao_rest_key_123',
    );
    expect(find.text('공식 API 활성'), findsOneWidget);

    await tester.tap(find.text('연결 테스트'));
    await tester.pumpAndSettle();
    expect(find.textContaining('카카오 로컬 활성'), findsWidgets);
  });

  for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final label = mode == ThemeMode.dark ? 'Dark' : 'Light';
    testWidgets(
        '344x882 @ 1.3x across TripsHubScreen and HomeTimelineScreen showAllDays has 0 overflows ($label)',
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
      container.read(tripControllerProvider.notifier).setShowAllDays(true);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      container.read(appRouterProvider).push(AppRoutes.trips);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
