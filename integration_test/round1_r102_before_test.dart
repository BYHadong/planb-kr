// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/state/trip_state.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/ui/patch_review/patch_review_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'qa_bridge.dart';

class _PreloadedWarningController extends TripController {
  _PreloadedWarningController(this._initial);

  final TripState _initial;

  @override
  TripState build() => _initial;

  @override
  Future<bool> applyPendingPatch({
    bool allowDeadlineOverrun = false,
    TimelineEvent? nextNavEvent,
  }) async {
    final validation = state.pendingValidation;
    if (validation != null &&
        validation.hasDeadlineOverrun &&
        !allowDeadlineOverrun) {
      state = state.copyWith(errorMessage: '마감 초과 경고가 해결되지 않았습니다.');
      return false;
    }
    return super.applyPendingPatch(
      allowDeadlineOverrun: allowDeadlineOverrun,
      nextNavEvent: nextNavEvent,
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Capture R1-02 Before screenshot and prove skip bug', (tester) async {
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
      warnings: const <String>[
        '고정 일정 "제주공항 렌터카 반납 마감" 시작 시각보다 약 25분 늦어질 수 있습니다.',
      ],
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
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const PatchReviewScreen(),
        ),
      ),
    );
    await QaBridge.settle(tester, ms: 600);

    await tester.tap(find.text('스킵'));
    await QaBridge.settle(tester, ms: 300);
    await tester.tap(find.text('적용 & 다음 일정 길찾기'));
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
        false;
    debugPrint('R1-02_PROBE afterSkipHasDrop=$afterSkipHasDrop stillHasOverrun=$stillOverrun');
    await QaBridge.capture('round1__R1-02__before');
  });
}
