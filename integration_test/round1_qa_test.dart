// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/gmail/korea_gmail_reservation_parser.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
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
      container: container,
      child: PlanBApp(router: router),
    ),
  );
  await QaBridge.settle(tester, ms: 600);
  return (container: container, router: router);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 1 adversarial bug proof and Before screenshots', (tester) async {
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

      // R1-03 probe: Gmail parser invalid date + garbage/XSS text
      final parser = KoreaGmailReservationParser();
      final invalidDateDraft = await parser.parseFreeformText(
        rawText: '호텔 체크인 2026-02-31 15:00 제주시 애월해안로 274',
        existingEvents: const <TimelineEvent>[],
      );
      final xssDraft = await parser.parseFreeformText(
        rawText: '<script>alert(1)</script>',
        existingEvents: const <TimelineEvent>[],
      );
      final garbageDraft = await parser.parseFreeformText(
        rawText: '가나다라마바사',
        existingEvents: const <TimelineEvent>[],
      );
      final digitsDraft = await parser.parseFreeformText(
        rawText: '99999999',
        existingEvents: const <TimelineEvent>[],
      );
      debugPrint(
        'R1-03_PROBE invalidDate=${invalidDateDraft?.startTime.toIso8601String()} '
        'xss=${xssDraft?.title}@${xssDraft?.startTime.toIso8601String()} '
        'garbage=${garbageDraft?.title}@${garbageDraft?.startTime.toIso8601String()} '
        'digits=${digitsDraft?.title}@${digitsDraft?.startTime.toIso8601String()}',
      );

      // R1-01: Open PlanBTriggerSheet and type Korean prompt WITHOUT tapping a chip
      await tester.tap(find.text('말로 수정하기'));
      await QaBridge.settle(tester, ms: 400);
      await tester.enterText(
        find.byType(TextField).first,
        '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
      );
      await QaBridge.settle(tester, ms: 300);
      await QaBridge.capture('round1__R1-01__before');

      await tester.tap(find.text('패치 초안 만들기'));
      await QaBridge.settle(tester, ms: 500);
      final r101Patch = container.read(tripControllerProvider).pendingPatch;
      debugPrint(
        'R1-01_PROBE triggers=${r101Patch?.triggerChips} summary=${r101Patch?.summary} ops=${r101Patch?.operations.map((o) => "${o.op.wireName}:${o.candidateId}").toList()}',
      );
      // Pop back home if on patch review
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 300);
      }

      // R1-02: Show deadline overrun warning and tap '스킵'
      // Tested cleanly in dedicated testWidgets below with ProviderScope override.

      // R1-04: OS Dark Mode broken (still bright white daytime UI)
      await QaBridge.configure(night: 'yes');
      await QaBridge.settle(tester, ms: 600);
      await QaBridge.capture('round1__R1-04__before');
      await QaBridge.configure(night: 'no');
      await QaBridge.settle(tester, ms: 400);

      // R1-05a: Narrow Foldable Cover (344x882 dp @ 480dpi => 1032x2646) + 1.3x font scale
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      controller.selectDay(0);
      await controller.toggleOnline(); // show offline + sync banner
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('round1__R1-05a__before');

      // Open ParkingAlternativesSheet on 344dp + 1.3x font
      await tester.tap(find.text('주차 대안').first);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-05b__before');
      Navigator.of(tester.element(find.text('이 주차장으로 길찾기').first)).pop();
      await QaBridge.settle(tester, ms: 300);

      // SharedReadOnlyScreen on 344dp + 1.3x font
      router.push(AppRoutes.sharedView);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-05c__before');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 300);
      }

      // PatchReviewScreen on 344dp + 1.3x font
      controller.setTriggers(const <TriggerVariableChip>{TriggerVariableChip.rain});
      await controller.generatePlanBPatch();
      await QaBridge.settle(tester, ms: 400);
      router.push(AppRoutes.patchReview);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-05e__before');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 300);
      }

      // Unfolded Foldable (720x880 dp @ 480dpi => 2160x2640) stretched cards
      await QaBridge.configure(size: '2160x2640', density: '480', font: '1.0');
      await QaBridge.settle(tester, ms: 700);
      await QaBridge.capture('round1__R1-05d__before');

      // Reset before R1-06
      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 500);

      // R1-06: Apply patch and observe NO NavAppPickerSheet appears
      if (!container.read(tripControllerProvider).isOnline) {
        await controller.toggleOnline();
      }
      controller.setTriggers(const <TriggerVariableChip>{TriggerVariableChip.rain});
      await controller.generatePlanBPatch();
      await QaBridge.settle(tester, ms: 400);
      router.push(AppRoutes.patchReview);
      await QaBridge.settle(tester, ms: 500);
      await QaBridge.capture('round1__R1-06__before');
      await tester.tap(find.text('적용 & 다음 일정 길찾기'));
      await QaBridge.settle(tester, ms: 500);
      debugPrint(
        'R1-06_PROBE navSheetVisible=${find.text('내비게이션 앱 선택').evaluate().isNotEmpty}',
      );

      final logcat = await QaBridge.readLogcat();
      debugPrint('R1_FLUTTER_ERRORS count=${errors.length} sample=${errors.take(5).toList()}');
      debugPrint('R1_LOGCAT_MATCHES count=${logcat['matchCount']} sample=${(logcat['matches'] as List).take(5).toList()}');
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });

  testWidgets('Round 1 R1-02 deadline warning skip defect proof', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final trip = DemoTripsData.jejuTrip();
    final day1Events = trip.eventsForDay(1);
    final flexCafe = day1Events.firstWhere((e) => e.id == 'jeju_d1_cafe');
    final lockReturn = day1Events.firstWhere((e) => e.id == 'jeju_d1_return');
    final warnDoc = TimelinePatchDocument(
      patchId: 'patch_r102_warn',
      tripId: trip.tripId,
      dayIndex: 1,
      triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
      summary: '이동 지연으로 렌터카 반납 마감 시각을 초과할 수 있습니다.',
      operations: <PatchOperation>[
        PatchOperation(
          op: PatchOpType.shiftEvent,
          targetEventId: flexCafe.id,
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
      recommendedDropEvent: flexCafe,
      warnings: const <String>['고정 일정 "제주공항 렌터카 반납 마감" 시작 시각보다 약 25분 늦어질 수 있습니다.'],
      previewEvents: day1Events,
      diffItems: <PatchDiffItem>[
        PatchDiffItem(
          opType: PatchOpType.shiftEvent,
          targetEventId: flexCafe.id,
          beforeLabel: '11:00',
          afterLabel: '13:00 (+120분)',
          reason: '우천 정체로 이동 지연',
        ),
      ],
    );

    final container = ProviderContainer(overrides: appServiceOverrides(prefs));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: PlanBApp(router: router),
      ),
    );
    await QaBridge.settle(tester, ms: 400);

    // Override pendingPatch/pendingValidation in a nested scope using a StateNotifier-less helper
    final seededContainer = ProviderContainer(
      overrides: <dynamic>[
        ...appServiceOverrides(prefs),
        tripControllerProvider.overrideWith(
          () => _SeededController(
            activeTrip: trip,
            dayIndex: 1,
            patch: warnDoc,
            validation: warnValidation,
          ),
        ),
      ].cast(),
    );
    final seededRouter = createAppRouter(initialLocation: AppRoutes.patchReview);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: seededContainer,
        child: PlanBApp(router: seededRouter),
      ),
    );
    await QaBridge.settle(tester, ms: 600);

    await tester.tap(find.text('스킵'));
    await QaBridge.settle(tester, ms: 300);
    await tester.tap(find.text('적용 & 다음 일정 길찾기'));
    await QaBridge.settle(tester, ms: 400);
    final afterSkipHasDrop = seededContainer
        .read(tripControllerProvider)
        .pendingPatch
        ?.operations
        .any((o) => o.op == PatchOpType.dropEvent) ?? false;
    debugPrint('R1-02_PROBE afterSkipHasDrop=$afterSkipHasDrop stillHasOverrun=${seededContainer.read(tripControllerProvider).pendingValidation?.hasDeadlineOverrun}');
    await QaBridge.capture('round1__R1-02__before');
  });
}

class _SeededController extends TripController {
  _SeededController({
    required this.activeTrip,
    required this.dayIndex,
    required this.patch,
    required this.validation,
  });

  final TripPlan activeTrip;
  final int dayIndex;
  final TimelinePatchDocument patch;
  final PatchValidationResult validation;

  @override
  Future<void> initialize({
    TripPlan? fallbackTrip,
    List<TripPlan>? fallbackArchivedTrips,
  }) async {
    state = state.copyWith(
      activeTrip: activeTrip,
      selectedDayIndex: dayIndex,
      pendingPatch: patch,
      pendingValidation: validation,
      isLoading: false,
    );
  }
}
