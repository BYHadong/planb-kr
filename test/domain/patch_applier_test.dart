import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:plan_b_trip/domain/services/patch_applier.dart';

void main() {
  final base = DateTime(2026, 5, 1);
  const coord = GeoCoord(lat: 33.4996, lng: 126.5312);

  TimelineEvent event(String id, int day, int startHour, String title) {
    return TimelineEvent(
      id: id,
      dayIndex: day,
      title: title,
      subtitle: '',
      category: EventCategory.attraction,
      startTime: base.add(Duration(hours: startHour)),
      endTime: base.add(Duration(hours: startHour + 1)),
      coord: coord,
      address: '제주시',
      isLocked: false,
      isIndoor: false,
    );
  }

  TripPlan makeTrip() => TripPlan(
        tripId: 'trip_1',
        title: '제주 2일',
        regionCode: 'jeju',
        startDate: base,
        totalDays: 2,
        vehicleClass: VehicleSizeClass.sedan,
        searchRadiusKm: 10.0,
        events: <TimelineEvent>[
          event('d0_1', 0, 10, '기존 1일차'),
          event('d1_1', 1, 10, '기존 2일차'),
        ],
        updatedAt: base,
      );

  group('PatchApplier', () {
    test('applies valid patch and preserves other days and undo snapshot', () {
      final trip = makeTrip();
      final validation = PatchValidationResult(
        isValid: true,
        previewEvents: <TimelineEvent>[
          event('d0_1', 0, 10, '대체된 실내 일정'),
        ],
      );

      final applied = PatchApplier.applyValidatedPatch(
        currentPlan: trip,
        dayIndex: 0,
        validation: validation,
      );

      expect(applied.undoSnapshot.eventsForDay(0).first.title, '기존 1일차');
      expect(applied.updatedPlan.eventsForDay(0).first.title, '대체된 실내 일정');
      expect(applied.updatedPlan.eventsForDay(1).first.title, '기존 2일차');
    });

    test('throws when patch is invalid', () {
      final trip = makeTrip();
      const invalid = PatchValidationResult(
        isValid: false,
        errors: <String>['LOCK 수정 불가'],
      );

      expect(
        () => PatchApplier.applyValidatedPatch(
          currentPlan: trip,
          dayIndex: 0,
          validation: invalid,
        ),
        throwsStateError,
      );
    });

    test('throws on unapproved deadline overrun and succeeds when approved', () {
      final trip = makeTrip();
      final overrun = PatchValidationResult(
        isValid: true,
        hasDeadlineOverrun: true,
        overrunMinutes: 20,
        conflictingLockEvent: event('lock_1', 0, 12, '공항 반납'),
        previewEvents: <TimelineEvent>[
          event('d0_1', 0, 10, '연장된 일정'),
        ],
      );

      expect(
        () => PatchApplier.applyValidatedPatch(
          currentPlan: trip,
          dayIndex: 0,
          validation: overrun,
          allowDeadlineOverrun: false,
        ),
        throwsStateError,
      );

      final applied = PatchApplier.applyValidatedPatch(
        currentPlan: trip,
        dayIndex: 0,
        validation: overrun,
        allowDeadlineOverrun: true,
      );
      expect(applied.updatedPlan.eventsForDay(0).first.title, '연장된 일정');
    });
  });
}
