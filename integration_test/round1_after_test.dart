// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/state/trip_state.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/gmail/korea_gmail_reservation_parser.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/patch_review/patch_review_screen.dart';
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
  await QaBridge.settle(tester, ms: 600);
  return (container: container, router: router);
}

class _PreloadedWarningController extends TripController {
  _PreloadedWarningController(this._initial);

  final TripState _initial;

  @override
  TripState build() => _initial;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 1 After screenshots and fix verification on Byc_device',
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

      // R1-03 check
      final parser = KoreaGmailReservationParser();
      final inv = await parser.parseFreeformText(
        rawText: '호텔 체크인 2026-02-31 15:00 제주시 애월해안로 274',
        existingEvents: const <TimelineEvent>[],
      );
      final xss = await parser.parseFreeformText(
        rawText: '<script>alert(1)</script>',
        existingEvents: const <TimelineEvent>[],
      );
      expect(inv, isNull);
      expect(xss, isNull);
      debugPrint('R1-03_AFTER invalidDate=$inv xss=$xss');

      // R1-01 check + After capture
      await tester.tap(find.text('말로 수정하기'));
      await QaBridge.settle(tester, ms: 400);
      await tester.enterText(
        find.byType(TextField).first,
        '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
      );
      await QaBridge.settle(tester, ms: 300);
      await QaBridge.capture('round1__R1-01__after');

      await tester.tap(find.text('패치 초안 만들기'));
      await QaBridge.settle(tester, ms: 500);
      final r101Patch = container.read(tripControllerProvider).pendingPatch;
      expect(r101Patch, isNotNull);
      expect(r101Patch!.triggerChips, contains(TriggerVariableChip.rain));
      debugPrint(
        'R1-01_AFTER triggers=${r101Patch.triggerChips} summary=${r101Patch.summary} ops=${r101Patch.operations.map((o) => "${o.op.wireName}:${o.candidateId}").toList()}',
      );
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 300);
      }

      // R1-04 Dark Mode After capture
      await QaBridge.configure(night: 'yes');
      await QaBridge.settle(tester, ms: 700);
      await QaBridge.capture('round1__R1-04__after');
      await QaBridge.configure(night: 'no');
      await QaBridge.settle(tester, ms: 500);

      // R1-05a Narrow Foldable Cover (344x882 dp @ 480dpi) + 1.3x font
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      controller.selectDay(0);
      await controller.toggleOnline();
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('round1__R1-05a__after');

      // R1-05b ParkingAlternativesSheet on 344dp + 1.3x font
      await tester.tap(find.text('주차 대안').first);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-05b__after');
      Navigator.of(tester.element(find.text('이 주차장으로 길찾기').first)).pop();
      await QaBridge.settle(tester, ms: 300);

      // R1-05c SharedReadOnlyScreen on 344dp + 1.3x font
      router.push(AppRoutes.sharedView);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-05c__after');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 300);
      }

      // R1-05e PatchReviewScreen on 344dp + 1.3x font
      controller.setTriggers(const <TriggerVariableChip>{TriggerVariableChip.rain});
      await controller.generatePlanBPatch();
      await QaBridge.settle(tester, ms: 400);
      router.push(AppRoutes.patchReview);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-05e__after');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 300);
      }

      // R1-05d Unfolded Foldable (720x880 dp @ 480dpi) max-width cap
      await QaBridge.configure(size: '2160x2640', density: '480', font: '1.0');
      await QaBridge.settle(tester, ms: 700);
      await QaBridge.capture('round1__R1-05d__after');

      // R1-06 Post-apply NavAppPickerSheet After capture
      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 500);
      if (!container.read(tripControllerProvider).isOnline) {
        await controller.toggleOnline();
      }
      controller.setTriggers(const <TriggerVariableChip>{TriggerVariableChip.rain});
      await controller.generatePlanBPatch();
      await QaBridge.settle(tester, ms: 400);
      router.push(AppRoutes.patchReview);
      await QaBridge.settle(tester, ms: 400);
      await tester.tap(find.text('적용 & 다음 일정 길찾기'));
      await QaBridge.settle(tester, ms: 600);
      expect(find.text('내비게이션 앱 선택'), findsOneWidget);
      debugPrint('R1-06_AFTER navSheetVisible=true');
      await QaBridge.capture('round1__R1-06__after');

      final logcat = await QaBridge.readLogcat();
      debugPrint('R1_AFTER_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R1_AFTER_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });

  testWidgets('Round 1 R1-02 After skip drop verification', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final trip = DemoTripsData.jejuTrip();
    final day1Events = trip.eventsForDay(1);
    final flexView = day1Events.firstWhere((e) => e.id == 'jeju_d1_view');
    final lockReturn = day1Events.firstWhere((e) => e.id == 'jeju_d1_return');

    final warnDoc = TimelinePatchDocument(
      patchId: 'patch_r102_after',
      tripId: trip.tripId,
      dayIndex: 1,
      triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
      summary: '이동 지연으로 렌터카 반납 마감 시각을 초과할 수 있습니다.',
      operations: <PatchOperation>[
        PatchOperation(
          op: PatchOpType.shiftEvent,
          targetEventId: flexView.id,
          deltaMinutes: 120,
          reason: '우천 정체로 이동 지연',
        ),
      ],
      createdAt: DateTime(2026, 5, 16, 11, 0),
    );
    final warnValidation = PatchValidationResult(
      isValid: true,
      hasDeadlineOverrun: true,
      overrunMinutes: 25,
      conflictingLockEvent: lockReturn,
      recommendedDropEvent: flexView,
      warnings: const <String>[
        '고정 일정 "제주공항 렌터카 반납 마감" 시작 시각보다 약 25분 늦어질 수 있습니다.',
      ],
      previewEvents: day1Events,
      diffItems: <PatchDiffItem>[
        PatchDiffItem(
          opType: PatchOpType.shiftEvent,
          targetEventId: flexView.id,
          beforeLabel: '14:40',
          afterLabel: '16:40 (+120분)',
          reason: '우천 정체로 이동 지연',
        ),
      ],
    );

    final container = ProviderContainer(
      overrides: <dynamic>[
        ...appServiceOverrides(prefs),
        tripControllerProvider.overrideWith(
          () => _PreloadedWarningController(
            TripState(
              activeTrip: trip,
              selectedDayIndex: 1,
              pendingPatch: warnDoc,
              pendingValidation: warnValidation,
            ),
          ),
        ),
      ].cast(),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const PatchReviewScreen(),
        ),
      ),
    );
    await QaBridge.settle(tester, ms: 500);

    await tester.tap(find.text('스킵'));
    await QaBridge.settle(tester, ms: 400);
    final afterSkipHasDrop = container
            .read(tripControllerProvider)
            .pendingPatch
            ?.operations
            .any((o) => o.op == PatchOpType.dropEvent) ??
        false;
    final stillOverrun = container
            .read(tripControllerProvider)
            .pendingValidation
            ?.hasDeadlineOverrun ??
        true;
    expect(afterSkipHasDrop, isTrue);
    expect(stillOverrun, isFalse);
    debugPrint('R1-02_AFTER afterSkipHasDrop=$afterSkipHasDrop stillHasOverrun=$stillOverrun');
    await QaBridge.capture('round1__R1-02__after');
  });
}
