// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<({ProviderContainer container, GoRouter router})> pumpPlanBApp(
    WidgetTester tester, {
    String initialLocation = AppRoutes.home,
  }) async {
    tester.view.physicalSize = const Size(430, 932);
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

    final router = createAppRouter(initialLocation: initialLocation);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: PlanBApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    return (container: container, router: router);
  }

  group('PlanB KR End-to-End Integration Flows', () {
    testWidgets(
      '1. Rain trigger -> PlanBTriggerSheet -> PatchReview diff -> Apply -> LOCK untouched -> Undo restores Plan A',
      (tester) async {
        final ctx = await pumpPlanBApp(tester);
        final container = ctx.container;

        final initialTrip = container.read(tripControllerProvider).activeTrip;
        expect(initialTrip, isNotNull);
        final initialLockIds = initialTrip!
            .eventsForDay(0)
            .where((e) => e.isLocked)
            .map((e) => e.id)
            .toList();
        final initialTitles =
            initialTrip.eventsForDay(0).map((e) => e.title).toList();
        expect(initialLockIds, isNotEmpty);

        // Tap the '비 옴' variable chip to open PlanBTriggerSheet.
        await tester.tap(find.text('비 옴').first);
        await tester.pumpAndSettle();

        expect(find.text('패치 초안 만들기'), findsOneWidget);

        // Generate patch draft and navigate to PatchReviewScreen.
        await tester.tap(find.text('패치 초안 만들기'));
        await tester.pumpAndSettle();

        expect(find.text('적용 & 다음 일정 길찾기'), findsOneWidget);

        // Ensure deadline overrun checkbox is handled if shown.
        final confirmExtension = find.text('마감 연장 확인');
        if (confirmExtension.evaluate().isNotEmpty) {
          await tester.tap(confirmExtension.first);
          await tester.pumpAndSettle();
        }

        // Apply patch (returns to HomeTimelineScreen or opens nav sheet).
        final applyButton = find.text('적용 & 다음 일정 길찾기');
        await tester.ensureVisible(applyButton);
        await tester.tap(applyButton);
        await tester.pumpAndSettle();

        final updatedState = container.read(tripControllerProvider);
        expect(updatedState.canUndo, isTrue);

        // All LOCK events remain untouched with identical IDs & titles.
        final updatedDay0 = updatedState.dayEvents;
        final updatedLockIds =
            updatedDay0.where((e) => e.isLocked).map((e) => e.id).toList();
        expect(updatedLockIds, equals(initialLockIds));

        // Undo restores original Plan A timeline.
        await container.read(tripControllerProvider.notifier).undoLastPatch();
        await tester.pumpAndSettle();

        final restoredTitles = container
            .read(tripControllerProvider)
            .dayEvents
            .map((e) => e.title)
            .toList();
        expect(restoredTitles, equals(initialTitles));
      },
    );

    testWidgets(
      '2. ImportLockScreen scans Gmail samples and confirms selected drafts as LOCK events',
      (tester) async {
        final ctx = await pumpPlanBApp(tester);
        final container = ctx.container;
        final initialLockCount = container
            .read(tripControllerProvider)
            .activeTrip!
            .events
            .where((e) => e.isLocked)
            .length;

        // Navigate to /import via the '가져오기' icon button.
        await tester.tap(find.byTooltip('가져오기'));
        await tester.pumpAndSettle();

        // Scan sample Gmail inbox.
        final scanBtn = find.text('샘플 예약 메일 스캔하기');
        await tester.ensureVisible(scanBtn);
        await tester.tap(scanBtn);
        await tester.pumpAndSettle();

        expect(
          container.read(tripControllerProvider).reservationDrafts,
          isNotEmpty,
        );

        // Confirm selected drafts as LOCK events.
        final confirmBtn = find.text('선택 항목 LOCK 확정 반영');
        await tester.scrollUntilVisible(
          confirmBtn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        final finalLockCount = container
            .read(tripControllerProvider)
            .activeTrip!
            .events
            .where((e) => e.isLocked)
            .length;
        expect(finalLockCount, greaterThan(initialLockCount));
      },
    );

    testWidgets(
      '3. Offline patch shows 대기 중 & 스냅샷 미최신 badges and reconnect flushes queue',
      (tester) async {
        final ctx = await pumpPlanBApp(tester);
        final container = ctx.container;
        final controller = container.read(tripControllerProvider.notifier);

        // Switch offline.
        await controller.toggleOnline();
        await tester.pumpAndSettle();
        expect(container.read(tripControllerProvider).isOnline, isFalse);

        // Generate & apply a patch while offline.
        controller.setTriggers(const <TriggerVariableChip>{
          TriggerVariableChip.rain,
        });
        await controller.generatePlanBPatch();
        await controller.applyPendingPatch(allowDeadlineOverrun: true);
        await tester.pumpAndSettle();

        expect(
          container.read(tripControllerProvider).pendingSyncCount,
          greaterThan(0),
        );
        expect(find.textContaining('대기 중'), findsWidgets);
        expect(find.textContaining('스냅샷 미최신'), findsWidgets);

        // Reconnect online -> queue flushes.
        await controller.toggleOnline();
        await tester.pumpAndSettle();

        expect(container.read(tripControllerProvider).isOnline, isTrue);
        expect(container.read(tripControllerProvider).pendingSyncCount, 0);
      },
    );

    testWidgets(
      '4. Share token encodes trip and /share?data=... renders 읽기 전용 스냅샷 without edit controls',
      (tester) async {
        final ctx = await pumpPlanBApp(tester);
        final container = ctx.container;
        final router = ctx.router;

        final token = container
            .read(tripControllerProvider.notifier)
            .encodeActiveTripShareToken();
        expect(token, isNotEmpty);

        // Navigate directly to shared read-only route with token query parameter.
        router.go('${AppRoutes.sharedView}?data=${Uri.encodeQueryComponent(token)}');
        await tester.pumpAndSettle();

        expect(find.text('읽기 전용 스냅샷'), findsOneWidget);
        expect(find.textContaining(DemoTripsData.jejuTrip().title), findsWidgets);

        // Edit controls must be hidden on read-only snapshot view.
        expect(find.text('말로 수정하기'), findsNothing);
        expect(find.text('가져오기'), findsNothing);
        expect(find.text('패치 초안 만들기'), findsNothing);
        expect(find.text('비 옴'), findsNothing);
      },
    );
  });
}
