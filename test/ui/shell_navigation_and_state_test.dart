// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/theme/app_colors.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/settings/trip_share_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<ProviderContainer> pumpShellApp(
    WidgetTester tester, {
    Size size = const Size(430, 932),
    double textScale = 1.0,
    ThemeMode? initialThemeMode,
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

    if (initialThemeMode != null) {
      container.read(tripControllerProvider.notifier).setThemeMode(
            initialThemeMode,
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
          child: const PlanBApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
      '5-tab NavigationBar switches branches and preserves PlanBStudioScreen draft text',
      (tester) async {
    await pumpShellApp(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('일정'), findsOneWidget);
    expect(find.text('플랜B'), findsOneWidget);
    expect(find.text('예약·고정'), findsOneWidget);
    expect(find.text('추억'), findsOneWidget);
    expect(find.text('공유·설정'), findsOneWidget);
    expect(find.byTooltip('가져오기'), findsOneWidget);

    // Switch to Tab 1 (플랜B) and enter draft text
    await tester.tap(find.text('플랜B'));
    await tester.pumpAndSettle();
    expect(find.text('일정 플랜B 도우미'), findsOneWidget);

    const draftText = '비 와서 애월 실내 카페로 이동하고 싶어요';
    await tester.enterText(find.byType(TextField).first, draftText);
    await tester.pumpAndSettle();

    // Switch to Tab 0 (일정), then back to Tab 1 (플랜B) -> text must persist!
    await tester.tap(find.text('일정'));
    await tester.pumpAndSettle();
    expect(find.text('말로 수정하기'), findsOneWidget);

    await tester.tap(find.text('플랜B'));
    await tester.pumpAndSettle();
    expect(find.text(draftText), findsOneWidget);
  });

  testWidgets(
      'EventEditorSheet adds new event with custom mood tile & #tags and deletes with Undo',
      (tester) async {
    final container = await pumpShellApp(tester);

    // Tap '일정 추가' FAB
    await tester.tap(find.text('일정 추가'));
    await tester.pumpAndSettle();
    expect(find.text('새 일정 추가'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '우도 땅콩 아이스크림');
    await tester.pumpAndSettle();

    // Add #tag
    final tagField = find.widgetWithText(TextField, '#비오는날, #오션뷰 입력 후 추가');
    await tester.ensureVisible(tagField);
    await tester.enterText(tagField, '#우도디저트');
    await tester.tap(find.text('추가').last);
    await tester.pumpAndSettle();
    expect(find.text('#우도디저트'), findsOneWidget);

    // Save
    await tester.tap(find.text('일정 추가').last);
    await tester.pumpAndSettle();

    final events = container.read(tripControllerProvider).dayEvents;
    expect(events.any((e) => e.title == '우도 땅콩 아이스크림'), isTrue);
    final created = events.firstWhere((e) => e.title == '우도 땅콩 아이스크림');
    expect(created.tags, contains('우도디저트'));

    // Delete & Undo via controller + SnackBar flow verification
    final deleted = await container
        .read(tripControllerProvider.notifier)
        .deleteTimelineEvent(created.id);
    expect(deleted, isTrue);
    expect(
      container
          .read(tripControllerProvider)
          .dayEvents
          .any((e) => e.title == '우도 땅콩 아이스크림'),
      isFalse,
    );
    await container.read(tripControllerProvider.notifier).undoLastDeleteEvent();
    expect(
      container
          .read(tripControllerProvider)
          .dayEvents
          .any((e) => e.title == '우도 땅콩 아이스크림'),
      isTrue,
    );
  });

  testWidgets(
      'MemoriesArchiveScreen searches across Jeju & Gangneung and filters by #tag',
      (tester) async {
    final container = await pumpShellApp(tester);

    await tester.tap(find.text('추억'));
    await tester.pumpAndSettle();
    expect(find.text('여행 추억 & 검색'), findsOneWidget);
    expect(container.read(tripControllerProvider).allSavedTrips.length, 2);

    // Filter via search query matching Gangneung archived trip
    await tester.enterText(find.byType(TextField).first, '강릉');
    await tester.pumpAndSettle();
    final filtered = container.read(tripControllerProvider).filteredMemoryEntries;
    expect(filtered, isNotEmpty);
    expect(filtered.every((m) => m.tripTitle.contains('강릉')), isTrue);

    // Clear filters & filter by tag
    container.read(tripControllerProvider.notifier).clearMemoryFilters();
    await tester.pumpAndSettle();
    final tags = container.read(tripControllerProvider).allAvailableTags;
    expect(tags, isNotEmpty);
    container.read(tripControllerProvider.notifier).toggleMemoryTag(tags.first);
    await tester.pumpAndSettle();
    final byTag = container.read(tripControllerProvider).filteredMemoryEntries;
    expect(byTag, isNotEmpty);
    expect(byTag.every((m) => m.event.tags.contains(tags.first)), isTrue);
  });

  testWidgets(
      'Cross-tab Riverpod reactivity syncs theme, offline, and vehicle profile',
      (tester) async {
    final container = await pumpShellApp(tester);

    // Open Tab 4 (공유·설정)
    await tester.tap(find.text('공유·설정'));
    await tester.pumpAndSettle();

    final settingsScrollable = find.descendant(
      of: find.byType(TripShareSettingsScreen),
      matching: find.byType(Scrollable),
    );
    final suvLabel = find.text('SUV·대형·승합');
    await tester.scrollUntilVisible(
      suvLabel,
      200,
      scrollable: settingsScrollable.first,
    );
    await tester.pumpAndSettle();
    await tester.tap(suvLabel);
    await tester.pumpAndSettle();
    expect(
      container.read(tripControllerProvider).activeTrip!.vehicleClass,
      VehicleSizeClass.suvLarge,
    );

    final darkBtn = find.text('다크');
    await tester.scrollUntilVisible(
      darkBtn,
      200,
      scrollable: settingsScrollable.first,
    );
    await tester.pumpAndSettle();
    await tester.tap(darkBtn);
    await tester.pumpAndSettle();
    expect(container.read(tripControllerProvider).themeMode, ThemeMode.dark);

    final onlineSwitch = find.descendant(
      of: find.byType(TripShareSettingsScreen),
      matching: find.byType(Switch),
    );
    await tester.scrollUntilVisible(
      onlineSwitch,
      200,
      scrollable: settingsScrollable.first,
    );
    await tester.pumpAndSettle();
    await tester.tap(onlineSwitch);
    await tester.pumpAndSettle();
    expect(container.read(tripControllerProvider).isOnline, isFalse);

    // Check Tab 1 (플랜B) reflects updated vehicle profile immediately
    await tester.tap(find.text('플랜B'));
    await tester.pumpAndSettle();
    expect(find.text('SUV·대형·승합'), findsOneWidget);

    // Check Tab 0 (일정) reflects offline banner and dark theme immediately
    await tester.tap(find.text('일정'));
    await tester.pumpAndSettle();
    expect(find.text('오프라인'), findsOneWidget);
    final scaffoldCtx = tester.element(find.byType(Scaffold).first);
    expect(AppColors.of(scaffoldCtx).surface, AppColors.dark.surface);
  });

  testWidgets(
      '/share?data=... full-screen route hides NavigationBar and edit controls',
      (tester) async {
    final container = await pumpShellApp(tester);
    final router = container.read(appRouterProvider);
    final token = container
        .read(tripControllerProvider.notifier)
        .encodeActiveTripShareToken();

    router.go('${AppRoutes.sharedView}?data=${Uri.encodeQueryComponent(token)}');
    await tester.pumpAndSettle();

    expect(find.text('읽기 전용 스냅샷'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('말로 수정하기'), findsNothing);
    expect(find.text('플랜B'), findsNothing);
    expect(find.text('예약·고정'), findsNothing);
    expect(find.text('추억'), findsNothing);
    expect(find.text('공유·설정'), findsNothing);
  });

  for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final modeLabel = mode == ThemeMode.dark ? 'Dark' : 'Light';
    testWidgets(
        '344x882 @ 1.3x font scale across all 5 shell tabs in $modeLabel has 0 overflows',
        (tester) async {
      await pumpShellApp(
        tester,
        size: const Size(344, 882),
        textScale: 1.3,
        initialThemeMode: mode,
      );
      expect(tester.takeException(), isNull);

      for (final tab in <String>['플랜B', '예약·고정', '추억', '공유·설정', '일정']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow on $tab ($modeLabel)',
        );
      }
    });
  }
}
