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

  testWidgets('Round 4 4-tab shell QA sweep and 16 fresh v3 screenshots',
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

      // Re-verify R1-03 date/leap/XSS guards
      final parser = KoreaGmailReservationParser();
      expect(
        await parser.parseFreeformText(
          rawText: '호텔 체크인 2026-02-29 15:00 제주시 애월해안로 274',
          existingEvents: const <TimelineEvent>[],
        ),
        isNull,
      );
      expect(
        await parser.parseFreeformText(
          rawText: '호텔 체크인 2028-02-29 15:00 제주시 애월해안로 274',
          existingEvents: const <TimelineEvent>[],
        ),
        isNotNull,
      );
      expect(
        await parser.parseFreeformText(
          rawText: '<script>alert(1)</script>',
          existingEvents: const <TimelineEvent>[],
        ),
        isNull,
      );
      debugPrint('R4_PARSER_GUARDS=PASS');

      final ctx = await _bootApp(tester);
      final container = ctx.container;
      final router = ctx.router;
      final controller = container.read(tripControllerProvider.notifier);

      // Verify persistent 4-tab Bottom NavigationBar
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('일정'), findsOneWidget);
      expect(find.text('플랜B'), findsOneWidget);
      expect(find.text('예약·고정'), findsOneWidget);
      expect(find.text('공유·설정'), findsOneWidget);

      // 01: Tab 1 (일정) Light
      await QaBridge.capture('01_tab1_home_timeline_light');

      // 02: Tab 1 scrolled showing soft tonal pills + LOCK stay check-in card
      final homeList = find.byType(ListView).first;
      await tester.drag(homeList, const Offset(0, -780));
      await QaBridge.settle(tester, ms: 450);
      await QaBridge.capture('02_tab1_home_timeline_scrolled_lock');
      await tester.drag(homeList, const Offset(0, 900));
      await QaBridge.settle(tester, ms: 350);

      // 10: ParkingAlternativesSheet (capture on 협재해수욕장 산책 with real nearby parking)
      await tester.tap(find.text('주차 대안').first);
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('10_sheet_parking_alternatives');
      final parkingTitle = find.textContaining('근처 주차장 후보');
      if (parkingTitle.evaluate().isNotEmpty) {
        Navigator.of(tester.element(parkingTitle.first)).pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 06: PlanBTriggerSheet
      await tester.tap(find.text('말로 수정하기'));
      await QaBridge.settle(tester, ms: 500);
      await tester.enterText(
        find.byType(TextField).first,
        '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await QaBridge.settle(tester, ms: 450);
      await QaBridge.capture('06_sheet_plan_b_trigger');

      // Submit draft -> 07: Full-screen PatchReviewScreen (NO NavigationBar!)
      await tester.tap(find.text('패치 초안 만들기'));
      await QaBridge.settle(tester, ms: 600);
      expect(find.byType(NavigationBar), findsNothing);
      await QaBridge.capture('07_fullscreen_patch_review_diff');

      // Apply patch -> 11: Post-apply NavAppPickerSheet above bottom nav
      await tester.tap(find.text('적용 & 다음 일정 길찾기'));
      await QaBridge.settle(tester, ms: 600);
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).first))
          ?.clearSnackBars();
      await QaBridge.settle(tester, ms: 200);
      expect(find.text('내비게이션 앱 선택'), findsOneWidget);
      await QaBridge.capture('11_sheet_nav_app_picker');
      Navigator.of(tester.element(find.text('내비게이션 앱 선택'))).pop();
      await QaBridge.settle(tester, ms: 350);

      // Undo patch & clear lingering snackbars so tabs showcase clean state
      await controller.undoLastPatch();
      await QaBridge.settle(tester, ms: 250);
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).first))
          ?.clearSnackBars();
      await QaBridge.settle(tester, ms: 250);

      // 03: Tab 2 (플랜B) Studio Light
      await tester.tap(find.text('플랜B'));
      await QaBridge.settle(tester, ms: 500);
      expect(find.byType(NavigationBar), findsOneWidget);
      tester.widget<TextField>(find.byType(TextField).first).controller!.text =
          '비 오는데 반납 전까지 실내 밥집으로 바꿔줘';
      await QaBridge.settle(tester, ms: 350);
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).first))
          ?.clearSnackBars();
      await QaBridge.settle(tester, ms: 200);
      await QaBridge.capture('03_tab2_plan_b_studio_light');

      // 04: Tab 3 (예약·고정) Gmail scanned drafts
      await tester.tap(find.text('예약·고정'));
      await QaBridge.settle(tester, ms: 500);
      await tester.tap(find.text('샘플 예약 메일 스캔하기'));
      await QaBridge.settle(tester, ms: 550);
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).first))
          ?.clearSnackBars();
      final importList = find.byType(ListView).first;
      await tester.drag(importList, const Offset(0, -240));
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('04_tab3_import_lock_gmail');

      // 05: Tab 4 (공유·설정) Share pass, vehicle/trip settings, theme & offline
      await tester.tap(find.text('공유·설정'));
      await QaBridge.settle(tester, ms: 500);
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).first))
          ?.clearSnackBars();
      await QaBridge.settle(tester, ms: 200);
      await QaBridge.capture('05_tab4_share_and_settings');

      // 12: Full-screen /share?data=... (NO NavigationBar, NO edit controls)
      final shareToken = controller.encodeActiveTripShareToken();
      router.push(
        '${AppRoutes.sharedView}?data=${Uri.encodeQueryComponent(shareToken)}',
      );
      await QaBridge.settle(tester, ms: 550);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('말로 수정하기'), findsNothing);
      await QaBridge.capture('12_fullscreen_shared_readonly');
      if (router.canPop()) {
        router.pop();
        await QaBridge.settle(tester, ms: 350);
      }

      // 13 & 14: Twilight Dark Mode across Tab 1 & Tab 2 + live Fold↔Unfold draft retention
      controller.setThemeMode(ThemeMode.dark);
      await QaBridge.configure(night: 'yes');
      await tester.tap(find.text('일정'));
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('13_dark_mode_tab1_home');

      await tester.tap(find.text('플랜B'));
      await QaBridge.settle(tester, ms: 500);
      const longDraft =
          '비 오는데 반납 전까지 실내 밥집 추천해줘! ☕ <script>alert(1)</script> '
          'Supercalifragilisticexpialidocious1234567890 ㄱㄴㄷㄹㅁㅂㅅ '
          '제주애월오션뷰가족여행일정조정테스트';
      tester.widget<TextField>(find.byType(TextField).first).controller!.text =
          longDraft;
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).first))
          ?.clearSnackBars();
      await QaBridge.settle(tester, ms: 400);
      await QaBridge.capture('14_dark_mode_tab2_plan_b');

      // Live Fold (344dp @ 1.3x) ↔ Unfold (720dp) mid-tab inside 플랜B!
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3');
      await QaBridge.settle(tester, ms: 700);
      final foldedDraft =
          tester.widget<TextField>(find.byType(TextField).first).controller!.text;
      expect(foldedDraft, contains('실내 밥집 추천해줘'));
      debugPrint('R4_LIVE_FOLD_DRAFT_LEN=${foldedDraft.length}');

      // Also check Tab 1 on 344dp @ 1.3x Light -> 15_foldable_cover_344dp_130font
      await QaBridge.configure(size: '1032x2646', density: '480', font: '1.3', night: 'no');
      controller.setThemeMode(ThemeMode.light);
      await tester.tap(find.text('일정'));
      await QaBridge.settle(tester, ms: 650);
      await QaBridge.capture('15_foldable_cover_344dp_130font');

      // Switch back to 플랜B after Unfold to confirm indexedStack draft preservation
      await QaBridge.configure(size: '2160x2640', density: '480', font: '1.0', night: 'no');
      await QaBridge.settle(tester, ms: 650);
      await tester.tap(find.text('플랜B'));
      await QaBridge.settle(tester, ms: 450);
      final unfoldedDraft =
          tester.widget<TextField>(find.byType(TextField).first).controller!.text;
      expect(unfoldedDraft, equals(foldedDraft));
      debugPrint('R4_LIVE_UNFOLD_TAB_DRAFT_PRESERVED=true');

      // 16: Foldable Unfolded 720dp Tab 1
      await tester.tap(find.text('일정'));
      await QaBridge.settle(tester, ms: 550);
      await QaBridge.capture('16_foldable_unfolded_720dp');

      await QaBridge.resetConfig();
      await QaBridge.settle(tester, ms: 450);

      final logcat = await QaBridge.readLogcat();
      debugPrint('R4_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R4_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });

  testWidgets('Round 4 full-screen PatchReview warning (08) and rollback (09)',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final trip = DemoTripsData.jejuTrip();
    final day1 = trip.eventsForDay(1);
    final flexView = day1.firstWhere((e) => e.id == 'jeju_d1_view');
    final lockReturn = day1.firstWhere((e) => e.id == 'jeju_d1_return');

    // 08: Deadline overrun warning
    final warnContainer = ProviderContainer(
      overrides: <dynamic>[
        ...appServiceOverrides(prefs),
        tripControllerProvider.overrideWith(
          () => _SeededController(
            TripState(
              activeTrip: trip,
              selectedDayIndex: 1,
              pendingPatch: TimelinePatchDocument(
                patchId: 'patch_r4_warn',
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
    await QaBridge.capture('08_fullscreen_patch_review_warning');

    // 09: Safe rollback empty state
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
    await QaBridge.capture('09_fullscreen_patch_review_rollback');
  });
}
