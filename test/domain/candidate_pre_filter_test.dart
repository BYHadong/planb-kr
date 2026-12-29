import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/place_candidate.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/services/candidate_pre_filter.dart';

void main() {
  // 2026-05-04 is Monday (월).
  final monday = DateTime(2026, 5, 4, 12, 0);
  const center = GeoCoord(lat: 33.4996, lng: 126.5312);
  const near = GeoCoord(lat: 33.5050, lng: 126.5350);
  const tooFar = GeoCoord(lat: 33.2496, lng: 126.5612); // ~28km

  PlaceCandidate makePlace({
    required String id,
    required String name,
    EventCategory category = EventCategory.attraction,
    bool isIndoor = true,
    bool isOpenNow = true,
    List<String> closedDays = const <String>[],
    GeoCoord coord = near,
    int typicalStayMinutes = 40,
    List<VehicleSizeClass> vehicles = const <VehicleSizeClass>[
      VehicleSizeClass.compact,
      VehicleSizeClass.sedan,
      VehicleSizeClass.suvLarge,
    ],
  }) {
    return PlaceCandidate(
      id: id,
      name: name,
      category: category,
      isIndoor: isIndoor,
      isOpenNow: isOpenNow,
      operatingHoursText: '10:00 - 19:00',
      closedDays: closedDays,
      coord: coord,
      address: '제주시',
      typicalStayMinutes: typicalStayMinutes,
      hasDedicatedParking: true,
      supportedVehicles: vehicles,
      tags: const <String>[],
    );
  }

  group('CandidatePreFilter', () {
    test('filters duplicates, closed days, outdoor on rain, vehicle, radius, and lock feasibility', () {
      final dayEvents = <TimelineEvent>[
        TimelineEvent(
          id: 'ev_dup',
          dayIndex: 0,
          title: '이미 추가된 카페',
          subtitle: '',
          category: EventCategory.cafe,
          startTime: monday,
          endTime: monday.add(const Duration(minutes: 40)),
          coord: center,
          address: '제주시',
          isLocked: false,
          isIndoor: true,
        ),
        TimelineEvent(
          id: 'ev_lock',
          dayIndex: 0,
          title: '렌터카 반납',
          subtitle: '',
          category: EventCategory.carRental,
          startTime: monday.add(const Duration(minutes: 60)),
          endTime: monday.add(const Duration(minutes: 90)),
          coord: center,
          address: '제주공항',
          isLocked: true,
          isIndoor: true,
        ),
      ];

      final candidates = <PlaceCandidate>[
        makePlace(id: 'ok', name: '제주 실내 전시관'),
        makePlace(id: 'dup', name: '이미 추가된 카페', category: EventCategory.cafe),
        makePlace(id: 'closed_now', name: '영업 종료 매장', isOpenNow: false),
        makePlace(id: 'closed_day', name: '월요일 휴무 박물관', closedDays: <String>['월']),
        makePlace(id: 'outdoor', name: '야외 공원', isIndoor: false),
        makePlace(
          id: 'no_suv',
          name: '경차 전용 갤러리',
          vehicles: <VehicleSizeClass>[VehicleSizeClass.compact],
        ),
        makePlace(id: 'far', name: '서귀포 먼 명소', coord: tooFar),
        makePlace(id: 'too_long', name: '체류 긴 테마파크', typicalStayMinutes: 120),
      ];

      final filtered = CandidatePreFilter.filterPlaces(
        candidates: candidates,
        dayEvents: dayEvents,
        referenceCoord: center,
        vehicleClass: VehicleSizeClass.suvLarge,
        searchRadiusKm: 10.0,
        triggers: const <TriggerVariableChip>{TriggerVariableChip.rain},
        referenceTime: monday,
      );

      expect(filtered.map((c) => c.id).toList(), <String>['ok']);
    });

    test('prioritizes cafe/rest when lowEnergy trigger is active', () {
      final candidates = <PlaceCandidate>[
        makePlace(id: 'museum', name: '박물관', category: EventCategory.attraction),
        makePlace(id: 'cafe', name: '힐링 카페', category: EventCategory.cafe),
      ];

      final filtered = CandidatePreFilter.filterPlaces(
        candidates: candidates,
        dayEvents: const <TimelineEvent>[],
        referenceCoord: center,
        vehicleClass: VehicleSizeClass.sedan,
        searchRadiusKm: 10.0,
        triggers: const <TriggerVariableChip>{TriggerVariableChip.lowEnergy},
        referenceTime: monday,
      );

      expect(filtered.map((c) => c.id).toList(), <String>['cafe', 'museum']);
    });
  });
}
