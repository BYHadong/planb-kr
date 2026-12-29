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

class _SeededController extends TripController {
  _SeededController(this._seed);

  final TripState _seed;

  @override
  TripState build() => _seed;
}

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
  await QaBridge.settle(tester, ms: 700);
  return (container: container, router: router);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 2 re-break convergence and 16-screen mobile gallery',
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

      // -----------------------------------------------------------------
      // A. Re-break R1-03 adjacent date & leap-year boundaries
      // -----------------------------------------------------------------
      final parser = KoreaGmailReservationParser();
      final feb29Invalid = await parser.parseFreeformText(
        rawText: '호텔 체크인 2026-02-29 15:00 제주시 애월해안로 274',
        existingEvents: const <TimelineEvent>[],
      );
      final feb29Leap = await parser.parseFreeformText(
        rawText: '호텔 체크인 2028-02-29 15:00 제주시 애월해안로 274',
        existingEvents: const <TimelineEvent>[],
      );
      final apr31Invalid = await parser.parseFreeformText(
        rawText: '호텔 체크인 2026-04-31 15:00 제주시 애월해안로 274',
        existingEvents: const <TimelineEvent>[],
      );
      expect(feb29Invalid, isNull);
      expect(apr31Invalid, isNull);
      expect(feb29Leap, isNotNull);
      expect(feb29Leap!.startTime, DateTime(2028, 2, 29, 15, 0));
      expect(feb29Leap.endTime, DateTime(2028, 3, 1, 11, 0));
      debugPrint('R2_REBREAK_R103=PASS');

      // -----------------------------------------------------------------
      // B. Standard Light Mode Showcase (01, 02, 03, 04, 07, 08, 09, 10, 11, 12)
      // -----------------------------------------------------------------
      final ctx = await _bootApp(tester);
      final container = ctx.container;
      final router = ctx.router;
      final controller = container.read(tripControllerProvider.notifier);

      // 01: Home Timeline Day 1 Light
      await QaBridge.capture('01_home_timeline_day1_light');

      // 02: Home Timeline Rain Sim + scrolled bottom
      await controller.toggleRainSimulation();
      await QaBridge.settle(tester, ms: 400);
      final listFinder = find.byType(ListView).first;
      await tester.drag(listFinder, const Offset(0, -650));
      await QaBridge.settle(tester, ms: 450);
      await QaBridge.capture('02_home_timeline_rain_sim_bottom');

      // Scroll back to top
      await tester.drag(listFinder, const Offset(0, 800));
      await QaBridge.settle(tester, ms: 400);

      // 08: ParkingAlternativesSheet (capture on 협재해수욕장 산책 with real nearby parking candidates)
      await tester.tap(find.text('주차 대안').first);
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('08_sheet_parking_alternatives');
      final parkingSheetTitle = find.textContaining('근처 주차장 후보');
      if (parkingSheetTitle.evaluate().isNotEmpty) {
        Navigator.of(tester.element(parkingSheetTitle.first)).pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 03: PlanBTriggerSheet (dismiss soft keyboard so prompt + chips + CTA are crisp)
      await tester.tap(find.text('말로 수정하기'));
      await QaBridge.settle(tester, ms: 500);
      await tester.enterText(
        find.byType(TextField).first,
        '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await QaBridge.settle(tester, ms: 450);
      await QaBridge.capture('03_sheet_plan_b_trigger');

      // Create patch draft -> 04
      await tester.tap(find.text('패치 초안 만들기'));
      await QaBridge.settle(tester, ms: 600);
      await QaBridge.capture('04_patch_review_replace_diff');

      // Pop back home & go offline before apply -> 07 & 09
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }
      await controller.toggleOnline();
      await QaBridge.settle(tester, ms: 350);
      await controller.generatePlanBPatch(
        userPrompt: '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
      );
      await QaBridge.settle(tester, ms: 350);
      router.push(AppRoutes.patchReview);
      await QaBridge.settle(tester, ms: 400);
      await tester.tap(find.text('적용 & 다음 일정 길찾기'));
      await QaBridge.settle(tester, ms: 600);

      // 09: Post-apply NavAppPickerSheet
      expect(find.text('내비게이션 앱 선택'), findsOneWidget);
      await QaBridge.capture('09_sheet_nav_app_picker');
      Navigator.of(tester.element(find.text('내비게이션 앱 선택'))).pop();
      await QaBridge.settle(tester, ms: 400);

      // 07: Home applied + offline + Undo banner
      await QaBridge.capture('07_home_applied_offline_undo');

      // 10: ImportLockScreen Gmail scanned
      router.push(AppRoutes.importLock);
      await QaBridge.settle(tester, ms: 500);
      await tester.tap(find.text('샘플 예약 메일 스캔하기'));
      await QaBridge.settle(tester, ms: 550);
      final importList = find.byType(ListView).first;
      await tester.drag(importList, const Offset(0, -320));
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('10_import_lock_gmail_scanned');

      // 11: ImportLockScreen manual paste (also fuzz XSS/garbage inertness)
      await tester.drag(importList, const Offset(0, -520));
      await QaBridge.settle(tester, ms: 400);
      await tester.enterText(
        find.byType(TextField).first,
        '롯데렌터카 예약번호 LT-2026-1004 / 차종 레이 경차 / 대여 2026-05-15 09:00 / 반납 2026-05-16 17:00 / 제주공항',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await QaBridge.settle(tester, ms: 350);
      await QaBridge.capture('11_import_lock_manual_paste');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 12: SharedReadOnlyScreen
      router.push(AppRoutes.sharedView);
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('12_shared_read_only_view');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // -----------------------------------------------------------------
      // C. Dark Mode Showcase (13, 14) + Compound Stress + Live Fold↔Unfold
      // -----------------------------------------------------------------
      controller.setThemeMode(ThemeMode.dark);
      await QaBridge.configure(night: 'yes');
      await QaBridge.settle(tester, ms: 600);
      await QaBridge.capture('13_dark_mode_home_timeline');

      // Open PlanBTriggerSheet in Dark Mode + live Fold ↔ Unfold draft retention
      await tester.tap(find.text('말로 수정하기'));
      await QaBridge.settle(tester, ms: 450);
      const longCompoundPayload =
          '비 오는데 반납 전까지 실내 밥집 추천해줘! ☕ <script>alert(1)</script> '
          'Supercalifragilisticexpialidocious1234567890 ㄱㄴㄷㄹㅁㅂㅅ '
          '제주애월오션뷰가족여행일정조정테스트';
      await tester.enterText(find.byType(TextField).first, longCompoundPayload);
      FocusManager.instance.primaryFocus?.unfocus();
      await QaBridge.settle(tester, ms: 350);
      await QaBridge.capture('14_dark_mode_trigger_and_patch');

      // Live Fold (344dp + 1.3x font) mid-sheet with 140+ char mixed KO/EN/Emoji/XSS string
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      final draftOnFold =
          tester.widget<TextField>(find.byType(TextField).first).controller!.text;
      expect(draftOnFold, contains('실내 밥집 추천해줘'));
      debugPrint('R2_LIVE_FOLD_DRAFT_LEN=${draftOnFold.length}');

      // Live Unfold (720dp) mid-sheet
      await QaBridge.configure(size: '2160x2640', density: '480', font: '1.0');
      await QaBridge.settle(tester, ms: 700);
      final draftOnUnfold =
          tester.widget<TextField>(find.byType(TextField).first).controller!.text;
      expect(draftOnUnfold, equals(draftOnFold));
      debugPrint('R2_LIVE_UNFOLD_DRAFT_PRESERVED=true');

      // Dismiss sheet for clean posture captures
      Navigator.of(tester.element(find.text('패치 초안 만들기'))).pop();
      await QaBridge.settle(tester, ms: 400);

      // 16: Foldable Unfolded 720dp
      controller.setThemeMode(ThemeMode.light);
      await QaBridge.configure(night: 'no');
      await QaBridge.settle(tester, ms: 600);
      await QaBridge.capture('16_foldable_unfolded_720dp');

      // 15: Foldable Cover 344dp @ 1.3x font
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      await QaBridge.capture('15_foldable_cover_344dp_130font');

      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 500);

      final logcat = await QaBridge.readLogcat();
      debugPrint('R2_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R2_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });

  testWidgets('Round 2 gallery shots 05 (deadline warning) and 06 (safe rollback)',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final trip = DemoTripsData.jejuTrip();
    final day1 = trip.eventsForDay(1);
    final flexView = day1.firstWhere((e) => e.id == 'jeju_d1_view');
    final lockReturn = day1.firstWhere((e) => e.id == 'jeju_d1_return');

    // 05: Deadline Warning
    final warnContainer = ProviderContainer(
      overrides: <dynamic>[
        ...appServiceOverrides(prefs),
        tripControllerProvider.overrideWith(
          () => _SeededController(
            TripState(
              activeTrip: trip,
              selectedDayIndex: 1,
              pendingPatch: TimelinePatchDocument(
                patchId: 'patch_gal_05',
                tripId: trip.tripId,
                dayIndex: 1,
                triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
                summary: '우천 정체로 반납 마감 시각 초과가 예상됩니다.',
                operations: <PatchOperation>[
                  PatchOperation(
                    op: PatchOpType.shiftEvent,
                    targetEventId: flexView.id,
                    deltaMinutes: 120,
                    reason: '우천 정체 지연',
                  ),
                ],
                createdAt: DateTime(2026, 5, 16, 11, 0),
              ),
              pendingValidation: PatchValidationResult(
                isValid: true,
                hasDeadlineOverrun: true,
                overrunMinutes: 25,
                conflictingLockEvent: lockReturn,
                recommendedDropEvent: flexView,
                warnings: const <String>[
                  '고정 일정 "제주공항 렌터카 반납 마감" 시작 시각보다 약 25분 늦어질 수 있습니다.',
                ],
                previewEvents: day1,
                diffItems: <PatchDiffItem>[
                  PatchDiffItem(
                    opType: PatchOpType.shiftEvent,
                    targetEventId: flexView.id,
                    beforeLabel: '14:40',
                    afterLabel: '16:40 (+120분)',
                    reason: '우천 정체 지연',
                  ),
                ],
              ),
            ),
          ),
        ),
      ].cast(),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: warnContainer,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const PatchReviewScreen(),
        ),
      ),
    );
    await QaBridge.settle(tester, ms: 600);
    await QaBridge.capture('05_patch_review_deadline_warning');

    // 06: Safe Rollback
    final rollbackContainer = ProviderContainer(
      overrides: <dynamic>[
        ...appServiceOverrides(prefs),
        tripControllerProvider.overrideWith(
          () => _SeededController(
            TripState(
              activeTrip: trip,
              selectedDayIndex: 0,
              inferencePhase: InferencePhase.failedSafeKeep,
              errorMessage: '탐색 반경 3km 내 우천·SUV 조건을 만족하는 실내 후보가 없습니다.',
              pendingValidation: const PatchValidationResult(
                isValid: false,
                errors: <String>[
                  '허용된 후보 풀(0건)에서 대체 장소를 찾을 수 없습니다.',
                  '기존 타임라인(LOCK/FLEX)은 안전하게 그대로 유지되었습니다.',
                ],
              ),
            ),
          ),
        ),
      ].cast(),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: rollbackContainer,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const PatchReviewScreen(),
        ),
      ),
    );
    await QaBridge.settle(tester, ms: 600);
    await QaBridge.capture('06_patch_review_safe_rollback');
  });
}
