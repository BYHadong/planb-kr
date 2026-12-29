// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/repositories/service_contracts.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/ui/widgets/timeline_event_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAddressResolver implements AddressResolverService {
  _FakeAddressResolver({this.gpsResult});

  final CurrentLocationAddressResult? gpsResult;

  @override
  Future<CurrentLocationAddressResult> resolveCurrentLocation({
    required String regionCode,
    GeoCoord? fallbackAnchor,
    bool isOnline = true,
  }) async {
    return gpsResult ??
        const CurrentLocationAddressResult(
          status: DeviceLocationStatus.ok,
          resolved: ResolvedPlaceSuggestion(
            title: '제주국제공항 인근',
            roadAddress: '제주특별자치도 제주시 공항로 2',
            coord: GeoCoord(lat: 33.5066, lng: 126.4928),
            sourceLabel: '현위치 GPS',
          ),
          suggestions: <ResolvedPlaceSuggestion>[
            ResolvedPlaceSuggestion(
              title: '롯데렌터카 제주오토하우스',
              roadAddress: '제주특별자치도 제주시 공항로 2 (롯데렌터카 제주오토하우스)',
              coord: GeoCoord(lat: 33.5042, lng: 126.4951),
              sourceLabel: '주변 POI',
            ),
          ],
        );
  }

  @override
  Future<ResolvedPlaceSuggestion?> resolveFromFreeform({
    required String rawInput,
    String? titleHint,
    String? regionCode,
    GeoCoord? fallbackAnchor,
    bool isOnline = true,
  }) async {
    return null;
  }

  @override
  Future<List<ResolvedPlaceSuggestion>> searchSuggestions({
    required String query,
    String? regionCode,
    GeoCoord? near,
    bool isOnline = true,
    int limit = 8,
  }) async {
    return const <ResolvedPlaceSuggestion>[];
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    AddressResolverService? resolver,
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

    Widget app = const PlanBApp();
    if (resolver != null) {
      app = ProviderScope(
        overrides: [
          addressResolverServiceProvider.overrideWithValue(resolver),
        ],
        child: app,
      );
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: app,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
      'typing 롯데렌터카 제주 and saving blank address auto-fills road address + verified coord',
      (tester) async {
    final container = await pumpApp(tester);

    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();

    // Title stays TextField.first
    await tester.enterText(find.byType(TextField).first, '롯데렌터카 제주');
    await tester.pumpAndSettle();

    // Live 0ms auto-detection banner appears
    expect(find.textContaining('자동 인식: 롯데렌터카 제주오토하우스'), findsOneWidget);

    // Save with blank address -> _save() auto-resolves verified road address & coord
    await tester.tap(find.text('일정 추가').last);
    await tester.pumpAndSettle();

    final created = container
        .read(tripControllerProvider)
        .dayEvents
        .firstWhere((e) => e.title == '롯데렌터카 제주');
    expect(
      created.address,
      '제주특별자치도 제주시 공항로 2 (롯데렌터카 제주오토하우스)',
    );
    expect(created.isApproximateLocation, isFalse);
    expect(created.coord.lat, closeTo(33.5042, 0.002));
  });

  testWidgets(
      'searching 테라로사 in 장소·업체 검색 and tapping fills title, road address, and coord',
      (tester) async {
    final container = await pumpApp(tester);

    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();

    final searchChip = find.text('장소·업체 검색');
    await tester.ensureVisible(searchChip);
    await tester.tap(searchChip);
    await tester.pumpAndSettle();

    final searchField = find.widgetWithText(
      TextField,
      '쏘카, 롯데렌터카, 성산일출봉, 카페명 검색',
    );
    await tester.ensureVisible(searchField);
    await tester.enterText(searchField, '테라로사');
    await tester.pumpAndSettle();

    final tile = find.textContaining('테라로사 커피공장 강릉본점');
    expect(tile, findsOneWidget);
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    await tester.tap(find.text('일정 추가').last);
    await tester.pumpAndSettle();

    final created = container
        .read(tripControllerProvider)
        .dayEvents
        .firstWhere((e) => e.title.contains('테라로사'));
    expect(created.address, isNotEmpty);
    expect(created.isApproximateLocation, isFalse);
  });

  testWidgets('현위치로 입력 populates address and nearby picks on GPS ok',
      (tester) async {
    await pumpApp(tester, resolver: _FakeAddressResolver());
    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();

    final gpsChip = find.text('현위치로 입력');
    await tester.ensureVisible(gpsChip);
    await tester.tap(gpsChip);
    await tester.pumpAndSettle();

    expect(
      find.text('현위치 주소를 반영했습니다. 아래 주변 장소를 바로 선택할 수도 있어요.'),
      findsOneWidget,
    );
    expect(find.text('제주특별자치도 제주시 공항로 2'), findsOneWidget);
    expect(find.text('롯데렌터카 제주오토하우스'), findsOneWidget);
  });

  testWidgets(
      '현위치로 입력 handles permissionDenied with graceful Korean notice and fallback picks',
      (tester) async {
    await pumpApp(
      tester,
      resolver: _FakeAddressResolver(
        gpsResult: const CurrentLocationAddressResult(
          status: DeviceLocationStatus.permissionDenied,
          usedFallbackAnchor: true,
          noticeMessageKo: '위치 권한이 허용되지 않았습니다. 주변 추천 장소를 선택해 주세요.',
          suggestions: <ResolvedPlaceSuggestion>[
            ResolvedPlaceSuggestion(
              title: '성산일출봉',
              roadAddress: '제주특별자치도 서귀포시 성산읍 일출로 284-12',
              coord: GeoCoord(lat: 33.4581, lng: 126.9425),
              sourceLabel: '추천 명소',
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();

    final gpsChipDenied = find.text('현위치로 입력');
    await tester.ensureVisible(gpsChipDenied);
    await tester.tap(gpsChipDenied);
    await tester.pumpAndSettle();

    expect(
      find.text('위치 권한이 허용되지 않았습니다. 주변 추천 장소를 선택해 주세요.'),
      findsOneWidget,
    );
    expect(find.text('성산일출봉'), findsOneWidget);
  });

  testWidgets(
      'unknown place with blank address saves isApproximateLocation=true and renders safely at 344x882 @ 1.3x Light/Dark',
      (tester) async {
    final container = await pumpApp(tester);

    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      '우도 숨은 땅콩아이스크림',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('일정 추가').last);
    await tester.pumpAndSettle();

    final unknown = container
        .read(tripControllerProvider)
        .dayEvents
        .firstWhere((e) => e.title == '우도 숨은 땅콩아이스크림');
    expect(unknown.isApproximateLocation, isTrue);
    expect(unknown.address, isEmpty);

    // Check TimelineEventCard renders fallback caption
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TimelineEventCard(event: unknown),
        ),
      ),
    );
    expect(find.text('주소 미입력 · 상호명 검색 길찾기'), findsOneWidget);

    // 344x882 @ 1.3x Light & Dark check inside EventEditorSheet
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final c = await pumpApp(
        tester,
        size: const Size(344, 882),
        textScale: 1.3,
        themeMode: mode,
      );
      expect(c.read(tripControllerProvider).themeMode, mode);
      await tester.tap(find.text('일정 추가'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
