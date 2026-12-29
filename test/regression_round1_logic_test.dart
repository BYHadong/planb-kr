import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/state/trip_state.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/gmail/korea_gmail_reservation_parser.dart';
import 'package:plan_b_trip/data/llm/on_device_llm_patch_service.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/parking_candidate.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/place_candidate.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/services/korean_prompt_intent.dart';
import 'package:plan_b_trip/domain/validators/patch_schema_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SeededStateController extends TripController {
  _SeededStateController(this._seed);

  final TripState _seed;

  @override
  TripState build() => _seed;
}

void main() {
  group('R1-01 Korean prompt intent parsing & LLM wiring', () {
    test('extracts rain trigger and restaurant category from Korean prompt', () {
      final intent = KoreanPromptIntent.parse('비 오는데 반납 전까지 실내 밥집으로 바꿔줘');
      expect(intent.triggers, contains(TriggerVariableChip.rain));
      expect(intent.preferredCategory, EventCategory.restaurant);
      expect(intent.requestsDrop, isFalse);
      expect(intent.shiftMinutes, isNull);
    });

    test('parses shift clamp (5..180), drop intent, and sanitizes control chars / length', () {
      final shiftHigh = KoreanPromptIntent.parse('일정 999분 미뤄줘\x00\x07');
      expect(shiftHigh.shiftMinutes, 180);
      expect(shiftHigh.sanitizedPrompt.contains('\x00'), isFalse);

      final shiftLow = KoreanPromptIntent.parse('1분 뒤로 늦춰줘');
      expect(shiftLow.shiftMinutes, 5);

      final drop = KoreanPromptIntent.parse('대기가 길어서 이 일정 스킵해줘');
      expect(drop.triggers, contains(TriggerVariableChip.closedOrWait));
      expect(drop.requestsDrop, isTrue);

      final longPrompt = '비 옴 ' * 120;
      final capped = KoreanPromptIntent.parse(longPrompt);
      expect(capped.sanitizedPrompt.length, lessThanOrEqualTo(KoreanPromptIntent.maxPromptLength));
    });

    test('OnDeviceLlmPatchService honors Korean prompt without pre-selected chips', () async {
      final trip = DemoTripsData.jejuTrip();
      const candidates = <PlaceCandidate>[
        PlaceCandidate(
          id: 'cand_art',
          name: '실내 박물관',
          category: EventCategory.attraction,
          isIndoor: true,
          isOpenNow: true,
          operatingHoursText: '10:00 - 18:00',
          closedDays: <String>[],
          coord: GeoCoord(lat: 33.4000, lng: 126.2500),
          address: '제주시 한림읍',
          typicalStayMinutes: 60,
          hasDedicatedParking: true,
          supportedVehicles: VehicleSizeClass.values,
          tags: <String>['실내'],
        ),
        PlaceCandidate(
          id: 'cand_food',
          name: '한림 실내 흑돼지 밥집',
          category: EventCategory.restaurant,
          isIndoor: true,
          isOpenNow: true,
          operatingHoursText: '11:00 - 20:00',
          closedDays: <String>[],
          coord: GeoCoord(lat: 33.4050, lng: 126.2550),
          address: '제주시 한림읍',
          typicalStayMinutes: 55,
          hasDedicatedParking: true,
          supportedVehicles: VehicleSizeClass.values,
          tags: <String>['실내', '밥집'],
        ),
      ];

      final service = OnDeviceLlmPatchService();
      final result = await service.generatePatch(
        trip: trip,
        dayIndex: 0,
        triggers: const <TriggerVariableChip>{},
        filteredCandidates: candidates,
        nearbyParkings: const <ParkingCandidate>[],
        userPrompt: '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
      );

      expect(result.phase, InferencePhase.completed);
      final schema = PatchSchemaValidator.validateRawJson(result.rawJson);
      expect(schema.isValid, isTrue);
      expect(schema.document!.operations.first.op, PatchOpType.replaceEvent);
      expect(schema.document!.operations.first.candidateId, 'cand_food');
    });

    test('TripController.generatePlanBPatch passes userPrompt triggers into state', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: appServiceOverrides(prefs));
      addTearDown(container.dispose);

      await container.read(tripControllerProvider.notifier).initialize(
            fallbackTrip: DemoTripsData.jejuTrip(),
          );
      await container.read(tripControllerProvider.notifier).generatePlanBPatch(
            userPrompt: '비 오는데 반납 전까지 실내 밥집으로 바꿔줘',
          );

      final st = container.read(tripControllerProvider);
      expect(st.selectedTriggers, contains(TriggerVariableChip.rain));
      expect(st.pendingPatch, isNotNull);
      expect(st.pendingPatch!.triggerChips, contains(TriggerVariableChip.rain));
    });
  });

  group('R1-02 applyRecommendedDropToPendingPatch', () {
    test('appends drop_event for recommended FLEX event and resolves deadline overrun', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final trip = DemoTripsData.jejuTrip();
      final day1 = trip.eventsForDay(1);
      final flexView = day1.firstWhere((e) => e.id == 'jeju_d1_view');
      final lockReturn = day1.firstWhere((e) => e.id == 'jeju_d1_return');

      final patch = TimelinePatchDocument(
        patchId: 'patch_overrun',
        tripId: trip.tripId,
        dayIndex: 1,
        triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
        summary: '지연 발생',
        operations: <PatchOperation>[
          PatchOperation(
            op: PatchOpType.shiftEvent,
            targetEventId: flexView.id,
            deltaMinutes: 120,
            reason: '우천 정체',
          ),
        ],
        createdAt: DateTime(2026, 5, 16, 11, 0),
      );

      final validation = PatchValidationResult(
        isValid: true,
        hasDeadlineOverrun: true,
        overrunMinutes: 30,
        conflictingLockEvent: lockReturn,
        recommendedDropEvent: flexView,
        warnings: const <String>['반납 마감 초과'],
        previewEvents: day1,
      );

      final container = ProviderContainer(
        overrides: <dynamic>[
          ...appServiceOverrides(prefs),
          tripControllerProvider.overrideWith(
            () => _SeededStateController(
              TripState(
                activeTrip: trip,
                selectedDayIndex: 1,
                pendingPatch: patch,
                pendingValidation: validation,
              ),
            ),
          ),
        ].cast(),
      );
      addTearDown(container.dispose);

      final ok = container
          .read(tripControllerProvider.notifier)
          .applyRecommendedDropToPendingPatch();
      expect(ok, isTrue);

      final updated = container.read(tripControllerProvider);
      expect(
        updated.pendingPatch!.operations
            .any((op) => op.op == PatchOpType.dropEvent && op.targetEventId == flexView.id),
        isTrue,
      );
      expect(updated.pendingValidation!.hasDeadlineOverrun, isFalse);

      // LOCK event must remain untouched.
      expect(
        updated.pendingValidation!.previewEvents.any((e) => e.id == lockReturn.id && e.isLocked),
        isTrue,
      );
    });

    test('refuses to drop a LOCK event even if recommendedDropEvent is locked', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final trip = DemoTripsData.jejuTrip();
      final day1 = trip.eventsForDay(1);
      final lockReturn = day1.firstWhere((e) => e.id == 'jeju_d1_return');

      final container = ProviderContainer(
        overrides: <dynamic>[
          ...appServiceOverrides(prefs),
          tripControllerProvider.overrideWith(
            () => _SeededStateController(
              TripState(
                activeTrip: trip,
                selectedDayIndex: 1,
                pendingPatch: TimelinePatchDocument(
                  patchId: 'patch_lock',
                  tripId: trip.tripId,
                  dayIndex: 1,
                  triggerChips: const <TriggerVariableChip>[],
                  summary: '테스트',
                  operations: const <PatchOperation>[],
                  createdAt: DateTime(2026, 5, 16, 11, 0),
                ),
                pendingValidation: PatchValidationResult(
                  isValid: true,
                  hasDeadlineOverrun: true,
                  recommendedDropEvent: lockReturn,
                ),
              ),
            ),
          ),
        ].cast(),
      );
      addTearDown(container.dispose);

      final ok = container
          .read(tripControllerProvider.notifier)
          .applyRecommendedDropToPendingPatch();
      expect(ok, isFalse);
    });
  });

  group('R1-03 KoreaGmailReservationParser strict date & garbage guard', () {
    final parser = KoreaGmailReservationParser();

    test('rejects invalid calendar dates and accepts valid leap day', () async {
      expect(
        await parser.parseFreeformText(
          rawText: '호텔 체크인 2026-02-31 15:00 제주시 애월해안로 274',
          existingEvents: const <TimelineEvent>[],
        ),
        isNull,
      );
      expect(
        await parser.parseFreeformText(
          rawText: '호텔 체크인 2026-02-29 15:00 제주시 애월해안로 274',
          existingEvents: const <TimelineEvent>[],
        ),
        isNull,
      );
      expect(
        await parser.parseFreeformText(
          rawText: '호텔 체크인 2026-04-31 15:00 제주시 애월해안로 274',
          existingEvents: const <TimelineEvent>[],
        ),
        isNull,
      );

      final leapValid = await parser.parseFreeformText(
        rawText: '호텔 체크인 2028-02-29 15:00 제주시 애월해안로 274',
        existingEvents: const <TimelineEvent>[],
      );
      expect(leapValid, isNotNull);
      expect(leapValid!.startTime, DateTime(2028, 2, 29, 15, 0));
      expect(leapValid.endTime, DateTime(2028, 3, 1, 11, 0));
    });

    test('returns null on XSS, Hangul garbage, and bare digit strings', () async {
      for (final payload in const <String>[
        '<script>alert(1)</script>',
        '가나다라마바사',
        '99999999',
        'ㄱㄴㄷㄹㅁㅂㅅ',
        'hello world',
      ]) {
        final draft = await parser.parseFreeformText(
          rawText: payload,
          existingEvents: const <TimelineEvent>[],
        );
        expect(draft, isNull, reason: 'Expected null for garbage payload: $payload');
      }
    });
  });
}
