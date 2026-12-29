// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/state/trip_state.dart';
import 'package:plan_b_trip/core/theme/app_colors.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/import_lock/import_lock_screen.dart';
import 'package:plan_b_trip/ui/patch_review/patch_review_screen.dart';
import 'package:plan_b_trip/ui/shared_view/shared_read_only_screen.dart';
import 'package:plan_b_trip/ui/sheets/parking_alternatives_sheet.dart';
import 'package:plan_b_trip/ui/sheets/plan_b_trigger_sheet.dart';
import 'package:plan_b_trip/ui/timeline/home_timeline_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PreloadedController extends TripController {
  _PreloadedController(this._initial);

  final TripState _initial;

  @override
  TripState build() => _initial;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('R1-04 & R1-05 Responsive 344x882 @ 1.3x font scale (Light & Dark)', () {
    for (final brightness in <Brightness>[Brightness.light, Brightness.dark]) {
      final modeName = brightness == Brightness.dark ? 'Dark' : 'Light';
      final theme =
          brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light();

      testWidgets('All 4 screens + 2 sheets render without overflow in $modeName',
          (tester) async {
        tester.view.physicalSize = const Size(344, 882);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await SharedPreferences.getInstance();
        final trip = DemoTripsData.jejuTrip();
        final day0 = trip.eventsForDay(0);
        final flexEvent = day0.firstWhere((e) => !e.isLocked);
        final lockEvent = day0.lastWhere((e) => e.isLocked);
        final parkings = DemoTripsData.parkingCandidates.take(2).toList();

        final seedState = TripState(
          activeTrip: trip,
          undoSnapshot: trip,
          isOnline: false,
          pendingSyncCount: 2,
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          pendingPatch: TimelinePatchDocument(
            patchId: 'patch_ui_reg',
            tripId: trip.tripId,
            dayIndex: 0,
            triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
            summary: '비 예보 실내 대체 패치',
            operations: <PatchOperation>[
              PatchOperation(
                op: PatchOpType.replaceEvent,
                targetEventId: flexEvent.id,
                candidateId: 'cand_jeju_indoor_food_01',
                reason: '우천 대비',
              ),
            ],
            createdAt: DateTime(2026, 5, 15, 11, 0),
          ),
          pendingValidation: PatchValidationResult(
            isValid: true,
            hasDeadlineOverrun: true,
            overrunMinutes: 15,
            conflictingLockEvent: lockEvent,
            recommendedDropEvent: flexEvent,
            warnings: const <String>['반납 마감 시각 초과 주의'],
            previewEvents: day0,
            diffItems: <PatchDiffItem>[
              PatchDiffItem(
                opType: PatchOpType.replaceEvent,
                targetEventId: flexEvent.id,
                beforeLabel: flexEvent.title,
                afterLabel: '애월 흑돼지 솥밥 실내관',
                reason: '우천 대비 실내 식당',
              ),
            ],
          ),
        );

        Future<void> pumpSurface(Widget child) async {
          final container = ProviderContainer(
            overrides: <dynamic>[
              ...appServiceOverrides(prefs),
              tripControllerProvider
                  .overrideWith(() => _PreloadedController(seedState)),
            ].cast(),
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(344, 882),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: MaterialApp(
                  theme: theme,
                  home: child,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        // 1. HomeTimelineScreen (offline + Undo + stale badge + narrow header)
        await pumpSurface(const HomeTimelineScreen());
        expect(find.text('2일차'), findsOneWidget);
        expect(find.text('오프라인'), findsOneWidget);

        // Verify dark mode uses dark surface colors
        final scaffoldCtx = tester.element(find.byType(Scaffold).first);
        final resolvedColors = AppColors.of(scaffoldCtx);
        expect(
          resolvedColors.surface,
          brightness == Brightness.dark
              ? AppColors.dark.surface
              : AppColors.light.surface,
        );

        // 2. PlanBTriggerSheet
        await pumpSurface(const Scaffold(body: PlanBTriggerSheet()));
        expect(find.text('패치 초안 만들기'), findsOneWidget);

        // 3. ParkingAlternativesSheet (stacked vertical buttons)
        await pumpSurface(
          Scaffold(
            body: ParkingAlternativesSheet(
              targetEvent: flexEvent,
              initialCandidates: parkings,
            ),
          ),
        );
        final attachY = tester.getTopLeft(find.text('이 주차장 연결').first).dy;
        final navY = tester.getTopLeft(find.text('이 주차장으로 길찾기').first).dy;
        expect(attachY, greaterThan(navY));

        // 4. PatchReviewScreen (stacked warning & bottom CTA buttons)
        await pumpSurface(const PatchReviewScreen());
        final applyY = tester.getTopLeft(find.text('적용 & 다음 일정 길찾기')).dy;
        final editY = tester.getTopLeft(find.text('수정 요청')).dy;
        expect(editY, greaterThan(applyY));

        // 5. ImportLockScreen
        await pumpSurface(const ImportLockScreen());
        expect(find.text('샘플 예약 메일 스캔하기'), findsOneWidget);

        // 6. SharedReadOnlyScreen
        await pumpSurface(const SharedReadOnlyScreen());
        expect(find.text('읽기 전용 스냅샷'), findsOneWidget);
      });
    }
  });

  group('R1-04 Theme toggle & R1-06 Post-apply NavAppPickerSheet', () {
    testWidgets('cycles ThemeMode and opens NavAppPickerSheet after patch apply',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: appServiceOverrides(prefs));
      addTearDown(container.dispose);
      final router = createAppRouter(initialLocation: AppRoutes.home);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: PlanBApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      // Cycle ThemeMode: system -> light -> dark
      expect(container.read(tripControllerProvider).themeMode, ThemeMode.system);
      container.read(tripControllerProvider.notifier).cycleThemeMode();
      await tester.pumpAndSettle();
      expect(container.read(tripControllerProvider).themeMode, ThemeMode.light);
      container.read(tripControllerProvider.notifier).cycleThemeMode();
      await tester.pumpAndSettle();
      expect(container.read(tripControllerProvider).themeMode, ThemeMode.dark);

      // Generate rain patch & apply via PatchReviewScreen
      container.read(tripControllerProvider.notifier).setTriggers(
            const <TriggerVariableChip>{TriggerVariableChip.rain},
          );
      await container.read(tripControllerProvider.notifier).generatePlanBPatch();
      router.push(AppRoutes.patchReview);
      await tester.pumpAndSettle();

      await tester.tap(find.text('적용 & 다음 일정 길찾기'));
      await tester.pumpAndSettle();

      // R1-06: NavAppPickerSheet must appear automatically after applying!
      expect(find.text('내비게이션 앱 선택'), findsOneWidget);
      expect(find.text('카카오내비'), findsOneWidget);
      expect(find.text('티맵'), findsOneWidget);
      expect(find.text('네이버지도'), findsOneWidget);
    });
  });

  group('R1-05 Foldable Unfolded max-width cap', () {
    testWidgets('caps timeline card width at 760dp on 1280px wide viewport',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: appServiceOverrides(prefs));
      addTearDown(container.dispose);
      final router = createAppRouter(initialLocation: AppRoutes.home);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: PlanBApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      final listViewSize = tester.getSize(find.byType(ListView).first);
      expect(listViewSize.width, lessThanOrEqualTo(760.0));
      expect(tester.takeException(), isNull);
    });
  });
}
