import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/data/llm/on_device_llm_patch_service.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/parking_candidate.dart';
import 'package:plan_b_trip/domain/models/place_candidate.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:plan_b_trip/domain/validators/patch_schema_validator.dart';
import 'package:plan_b_trip/domain/validators/timeline_patch_validator.dart';

TripPlan _buildSampleTrip() {
  final day = DateTime(2026, 5, 10);
  return TripPlan(
    tripId: 'trip_jeju_001',
    title: '제주 2박 3일 렌터카 여행',
    regionCode: 'jeju',
    startDate: day,
    totalDays: 3,
    vehicleClass: VehicleSizeClass.suvLarge,
    searchRadiusKm: 5.0,
    events: <TimelineEvent>[
      TimelineEvent(
        id: 'evt_beach',
        dayIndex: 0,
        title: '협재 해수욕장',
        subtitle: '야외 해변 산책',
        category: EventCategory.attraction,
        startTime: DateTime(2026, 5, 10, 10, 0),
        endTime: DateTime(2026, 5, 10, 11, 30),
        coord: const GeoCoord(lat: 33.3943, lng: 126.2397),
        address: '제주 제주시 한림읍 협재리',
        isLocked: false,
        isIndoor: false,
        priority: 2,
      ),
      TimelineEvent(
        id: 'evt_cafe',
        dayIndex: 0,
        title: '애월 오션뷰 카페',
        subtitle: '해안 도로 휴식',
        category: EventCategory.cafe,
        startTime: DateTime(2026, 5, 10, 12, 0),
        endTime: DateTime(2026, 5, 10, 13, 0),
        coord: const GeoCoord(lat: 33.4626, lng: 126.3112),
        address: '제주 제주시 애월읍',
        isLocked: false,
        isIndoor: true,
        priority: 1,
      ),
      TimelineEvent(
        id: 'evt_return',
        dayIndex: 0,
        title: '제주공항 렌터카 반납',
        subtitle: '확정 예약',
        category: EventCategory.carRental,
        startTime: DateTime(2026, 5, 10, 17, 0),
        endTime: DateTime(2026, 5, 10, 17, 30),
        coord: const GeoCoord(lat: 33.5066, lng: 126.4932),
        address: '제주 제주시 공항로 2',
        isLocked: true,
        isIndoor: true,
        priority: 5,
        source: ReservationSource.gmailCarRental,
      ),
    ],
    updatedAt: day,
  );
}

List<PlaceCandidate> _sampleCandidates() => const <PlaceCandidate>[
      PlaceCandidate(
        id: 'cand_indoor_01',
        name: '아르떼뮤지엄 제주',
        category: EventCategory.attraction,
        isIndoor: true,
        isOpenNow: true,
        operatingHoursText: '10:00 - 20:00',
        closedDays: <String>[],
        coord: GeoCoord(lat: 33.3968, lng: 126.3452),
        address: '제주 제주시 애월읍 어림비로 478',
        typicalStayMinutes: 75,
        hasDedicatedParking: true,
        supportedVehicles: VehicleSizeClass.values,
        tags: <String>['실내', '주차가능'],
      ),
    ];

List<ParkingCandidate> _sampleParkings() => const <ParkingCandidate>[
      ParkingCandidate(
        id: 'park_01',
        name: '협재 공영주차장',
        isPublic: true,
        address: '제주 제주시 한림읍 협재리 2497',
        coord: GeoCoord(lat: 33.3939, lng: 126.2405),
        feeSummary: '무료',
        supportedVehicles: VehicleSizeClass.values,
        walkingMetersToTarget: 180,
        walkingMinutesToTarget: 3,
      ),
    ];

void main() {
  group('OnDeviceLlmPatchService', () {
    test('zero candidates on rain trigger returns safe rollback message', () async {
      final service = OnDeviceLlmPatchService();
      final result = await service.generatePatch(
        trip: _buildSampleTrip(),
        dayIndex: 0,
        triggers: const <TriggerVariableChip>{TriggerVariableChip.rain},
        filteredCandidates: const <PlaceCandidate>[],
        nearbyParkings: _sampleParkings(),
      );

      expect(result.phase, InferencePhase.failedSafeKeep);
      expect(result.usedFallback, isTrue);
      expect(result.rawJson, isEmpty);
      expect(
        result.fallbackReason,
        '조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다.',
      );
    });

    test('built-in engine generates valid rain + parking + lowEnergy patch', () async {
      final trip = _buildSampleTrip();
      final candidates = _sampleCandidates();
      final parkings = _sampleParkings();
      final service = OnDeviceLlmPatchService();

      final result = await service.generatePatch(
        trip: trip,
        dayIndex: 0,
        triggers: const <TriggerVariableChip>{
          TriggerVariableChip.rain,
          TriggerVariableChip.parkingAlternative,
          TriggerVariableChip.lowEnergy,
        },
        filteredCandidates: candidates,
        nearbyParkings: parkings,
      );

      expect(result.phase, InferencePhase.completed);
      expect(result.usedFallback, isFalse);

      final schema = PatchSchemaValidator.validateRawJson(result.rawJson);
      expect(schema.isValid, isTrue);
      expect(schema.document, isNotNull);

      final ops = schema.document!.operations;
      expect(ops.any((o) => o.op == PatchOpType.replaceEvent), isTrue);
      expect(ops.any((o) => o.op == PatchOpType.attachParking), isTrue);
      expect(ops.any((o) => o.op == PatchOpType.dropEvent), isTrue);

      final validation = TimelinePatchValidator.validate(
        dayEvents: trip.eventsForDay(0),
        patch: schema.document!,
        allowedCandidates: candidates,
        allowedParkings: parkings,
      );
      expect(validation.isValid, isTrue);
    });

    test('retries malformed JSON with validation error feedback and recovers', () async {
      final receivedErrors = <String?>[];
      final service = OnDeviceLlmPatchService(
        maxRetries: 2,
        onDeviceGenerator: (prompt, previousError) async {
          receivedErrors.add(previousError);
          if (receivedErrors.length == 1) {
            return 'not-valid-json {{{';
          }
          return '''
```json
{
  "patch_id": "patch_retry_ok",
  "trip_id": "trip_jeju_001",
  "day_index": 0,
  "trigger_chips": ["rain"],
  "summary": "재시도 성공",
  "operations": [
    {
      "op": "replace_event",
      "target_event_id": "evt_beach",
      "candidate_id": "cand_indoor_01",
      "reason": "비로 인한 실내 교체"
    }
  ]
}
```
''';
        },
      );

      final result = await service.generatePatch(
        trip: _buildSampleTrip(),
        dayIndex: 0,
        triggers: const <TriggerVariableChip>{TriggerVariableChip.rain},
        filteredCandidates: _sampleCandidates(),
        nearbyParkings: _sampleParkings(),
      );

      expect(result.phase, InferencePhase.completed);
      expect(result.usedFallback, isFalse);
      expect(receivedErrors.length, 2);
      expect(receivedErrors.first, isNull);
      expect(receivedErrors[1], contains('JSON 구문 오류'));
    });

    test('rejects is_locked mutation attacks and safely rolls back', () async {
      var attempts = 0;
      final lockedAttackJson = jsonEncode(<String, dynamic>{
        'patch_id': 'patch_attack',
        'trip_id': 'trip_jeju_001',
        'day_index': 0,
        'operations': <Map<String, dynamic>>[
          <String, dynamic>{
            'op': 'drop_event',
            'target_event_id': 'evt_return',
            'reason': '반납 일정 강제 삭제 시도',
          },
        ],
      });

      final service = OnDeviceLlmPatchService(
        maxRetries: 2,
        onDeviceGenerator: (prompt, previousError) async {
          attempts++;
          return lockedAttackJson;
        },
      );

      final result = await service.generatePatch(
        trip: _buildSampleTrip(),
        dayIndex: 0,
        triggers: const <TriggerVariableChip>{TriggerVariableChip.lowEnergy},
        filteredCandidates: _sampleCandidates(),
        nearbyParkings: _sampleParkings(),
      );

      expect(attempts, 3); // 1 initial + 2 retries
      expect(result.phase, InferencePhase.failedSafeKeep);
      expect(result.usedFallback, isTrue);
      expect(result.rawJson, isEmpty);
      expect(result.fallbackReason, contains('LOCK'));
    });

    test('uses opt-in cloud fallback when local retries fail', () async {
      final service = OnDeviceLlmPatchService(
        maxRetries: 1,
        enableCloudFallback: true,
        onDeviceGenerator: (_, _) async => '{}',
        cloudFallbackGenerator: (_, previousError) async {
          expect(previousError, isNotNull);
          return jsonEncode(<String, dynamic>{
            'patch_id': 'patch_cloud_ok',
            'trip_id': 'trip_jeju_001',
            'day_index': 0,
            'operations': <Map<String, dynamic>>[
              <String, dynamic>{
                'op': 'replace_event',
                'target_event_id': 'evt_beach',
                'candidate_id': 'cand_indoor_01',
                'reason': '클라우드 폴백 교체',
              },
            ],
          });
        },
      );

      final result = await service.generatePatch(
        trip: _buildSampleTrip(),
        dayIndex: 0,
        triggers: const <TriggerVariableChip>{TriggerVariableChip.rain},
        filteredCandidates: _sampleCandidates(),
        nearbyParkings: _sampleParkings(),
      );

      expect(result.phase, InferencePhase.usingFallback);
      expect(result.usedFallback, isTrue);
      expect(result.rawJson, isNotEmpty);
    });
  });
}
