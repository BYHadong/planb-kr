import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/parking_candidate.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/place_candidate.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/validators/timeline_patch_validator.dart';

void main() {
  final baseDate = DateTime(2026, 5, 1);
  const jejuCenter = GeoCoord(lat: 33.4996, lng: 126.5312);
  const nearSpot = GeoCoord(lat: 33.5050, lng: 126.5350);
  const farSpot = GeoCoord(lat: 33.4000, lng: 126.6000);

  TimelineEvent lockHotel() => TimelineEvent(
        id: 'lock_hotel',
        dayIndex: 0,
        title: '제주 신라 호텔 체크인',
        subtitle: '예약 확정',
        category: EventCategory.accommodation,
        startTime: baseDate.add(const Duration(hours: 15)),
        endTime: baseDate.add(const Duration(hours: 15, minutes: 30)),
        coord: jejuCenter,
        address: '제주시 연동',
        isLocked: true,
        isIndoor: true,
        priority: 5,
      );

  TimelineEvent flexMorning() => TimelineEvent(
        id: 'flex_1',
        dayIndex: 0,
        title: '함덕 해수욕장 산책',
        subtitle: '야외',
        category: EventCategory.attraction,
        startTime: baseDate.add(const Duration(hours: 12)),
        endTime: baseDate.add(const Duration(hours: 13)),
        coord: nearSpot,
        address: '제주시 조천읍',
        isLocked: false,
        isIndoor: false,
        priority: 2,
      );

  TimelineEvent flexCafe() => TimelineEvent(
        id: 'flex_2',
        dayIndex: 0,
        title: '오션뷰 카페',
        subtitle: '휴식',
        category: EventCategory.cafe,
        startTime: baseDate.add(const Duration(hours: 13, minutes: 30)),
        endTime: baseDate.add(const Duration(hours: 14, minutes: 15)),
        coord: jejuCenter,
        address: '제주시 애월읍',
        isLocked: false,
        isIndoor: true,
        priority: 1,
      );

  const indoorCandidate = PlaceCandidate(
    id: 'place_museum',
    name: '제주 도립 미술관',
    category: EventCategory.attraction,
    isIndoor: true,
    isOpenNow: true,
    operatingHoursText: '09:00 - 18:00',
    closedDays: <String>['월'],
    coord: nearSpot,
    address: '제주시 연동',
    typicalStayMinutes: 90,
    hasDedicatedParking: true,
    supportedVehicles: <VehicleSizeClass>[
      VehicleSizeClass.compact,
      VehicleSizeClass.sedan,
      VehicleSizeClass.suvLarge,
    ],
    tags: <String>['실내'],
  );

  const parkingLot = ParkingCandidate(
    id: 'park_1',
    name: '미술관 공영주차장',
    isPublic: true,
    address: '제주시 연동 123',
    coord: nearSpot,
    feeSummary: '최초 30분 무료',
    supportedVehicles: <VehicleSizeClass>[
      VehicleSizeClass.compact,
      VehicleSizeClass.sedan,
    ],
    walkingMetersToTarget: 150,
    walkingMinutesToTarget: 2,
  );

  group('TimelinePatchValidator', () {
    test('rejects replace, drop, or shift targeting a LOCK event', () {
      final events = <TimelineEvent>[flexMorning(), lockHotel()];
      for (final opType in <PatchOpType>[
        PatchOpType.replaceEvent,
        PatchOpType.dropEvent,
        PatchOpType.shiftEvent,
      ]) {
        final patch = TimelinePatchDocument(
          patchId: 'p_lock_${opType.name}',
          tripId: 't1',
          dayIndex: 0,
          triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
          summary: 'test lock',
          operations: <PatchOperation>[
            PatchOperation(
              op: opType,
              targetEventId: 'lock_hotel',
              candidateId: opType == PatchOpType.replaceEvent
                  ? indoorCandidate.id
                  : null,
              deltaMinutes: opType == PatchOpType.shiftEvent ? 30 : null,
              reason: 'invalid attempt',
            ),
          ],
          createdAt: baseDate,
        );

        final result = TimelinePatchValidator.validate(
          dayEvents: events,
          patch: patch,
          allowedCandidates: const <PlaceCandidate>[indoorCandidate],
          allowedParkings: const <ParkingCandidate>[parkingLot],
        );

        expect(result.isValid, isFalse);
        expect(result.errors.first, contains('LOCK'));
      }
    });

    test('rejects unknown candidate_id, parking_id, or target_event_id', () {
      final events = <TimelineEvent>[flexMorning(), lockHotel()];
      final patch = TimelinePatchDocument(
        patchId: 'p_unknown',
        tripId: 't1',
        dayIndex: 0,
        triggerChips: const <TriggerVariableChip>[],
        summary: 'unknown refs',
        operations: const <PatchOperation>[
          PatchOperation(
            op: PatchOpType.replaceEvent,
            targetEventId: 'flex_1',
            candidateId: 'missing_place',
            reason: 'missing',
          ),
          PatchOperation(
            op: PatchOpType.attachParking,
            targetEventId: 'lock_hotel',
            parkingId: 'missing_parking',
            reason: 'missing',
          ),
          PatchOperation(
            op: PatchOpType.dropEvent,
            targetEventId: 'missing_event',
            reason: 'missing',
          ),
        ],
        createdAt: baseDate,
      );

      final result = TimelinePatchValidator.validate(
        dayEvents: events,
        patch: patch,
        allowedCandidates: const <PlaceCandidate>[indoorCandidate],
        allowedParkings: const <ParkingCandidate>[parkingLot],
      );

      expect(result.isValid, isFalse);
      expect(result.errors, hasLength(3));
    });

    test('allows attach_parking on LOCK event and produces diff', () {
      final events = <TimelineEvent>[flexMorning(), lockHotel()];
      final patch = TimelinePatchDocument(
        patchId: 'p_park',
        tripId: 't1',
        dayIndex: 0,
        triggerChips: const <TriggerVariableChip>[
          TriggerVariableChip.parkingAlternative,
        ],
        summary: '주차장 연결',
        operations: const <PatchOperation>[
          PatchOperation(
            op: PatchOpType.attachParking,
            targetEventId: 'lock_hotel',
            parkingId: 'park_1',
            reason: '체크인 인근 주차',
          ),
        ],
        createdAt: baseDate,
      );

      final result = TimelinePatchValidator.validate(
        dayEvents: events,
        patch: patch,
        allowedCandidates: const <PlaceCandidate>[],
        allowedParkings: const <ParkingCandidate>[parkingLot],
      );

      expect(result.isValid, isTrue);
      expect(result.diffItems, hasLength(1));
      final updatedLock =
          result.previewEvents.firstWhere((e) => e.id == 'lock_hotel');
      expect(updatedLock.attachedParking?.id, 'park_1');
    });

    test('cascades FLEX events and flags LOCK overrun with recommended drop',
        () {
      final longCandidate = indoorCandidate.copyWith(
        id: 'place_long',
        typicalStayMinutes: 160,
        coord: farSpot,
      );
      final events = <TimelineEvent>[flexMorning(), flexCafe(), lockHotel()];
      final patch = TimelinePatchDocument(
        patchId: 'p_overrun',
        tripId: 't1',
        dayIndex: 0,
        triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
        summary: '긴 실내 일정으로 교체',
        operations: const <PatchOperation>[
          PatchOperation(
            op: PatchOpType.replaceEvent,
            targetEventId: 'flex_1',
            candidateId: 'place_long',
            reason: '실내 이동',
          ),
        ],
        createdAt: baseDate,
      );

      final result = TimelinePatchValidator.validate(
        dayEvents: events,
        patch: patch,
        allowedCandidates: <PlaceCandidate>[longCandidate],
        allowedParkings: const <ParkingCandidate>[],
      );

      expect(result.isValid, isTrue);
      expect(result.hasDeadlineOverrun, isTrue);
      expect(result.overrunMinutes, greaterThan(0));
      expect(result.conflictingLockEvent?.id, 'lock_hotel');
      // flex_2 has priority 1 (lowest) vs flex_1 priority 2.
      expect(result.recommendedDropEvent?.id, 'flex_2');
      expect(result.warnings, isNotEmpty);
    });
  });
}
