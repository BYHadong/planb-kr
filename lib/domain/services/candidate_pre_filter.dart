import '../models/enums.dart';
import '../models/geo_coord.dart';
import '../models/place_candidate.dart';
import '../models/timeline_event.dart';

/// Deterministic rule-based filter run BEFORE any LLM inference.
class CandidatePreFilter {
  const CandidatePreFilter._();

  static const Map<int, String> _weekdayKorean = <int, String>{
    DateTime.monday: '월',
    DateTime.tuesday: '화',
    DateTime.wednesday: '수',
    DateTime.thursday: '목',
    DateTime.friday: '금',
    DateTime.saturday: '토',
    DateTime.sunday: '일',
  };

  /// Filters [candidates] by active duplicates, open hours/weekday, weather/energy
  /// triggers, vehicle size compatibility, search radius, and LOCK feasibility.
  static List<PlaceCandidate> filterPlaces({
    required List<PlaceCandidate> candidates,
    required List<TimelineEvent> dayEvents,
    required GeoCoord referenceCoord,
    required VehicleSizeClass vehicleClass,
    required double searchRadiusKm,
    required Set<TriggerVariableChip> triggers,
    required DateTime referenceTime,
    TimelineEvent? targetEvent,
  }) {
    final activeTitles = dayEvents
        .where((e) => targetEvent == null || e.id != targetEvent.id)
        .map((e) => e.title.trim().toLowerCase())
        .toSet();

    final weekdayNumber = referenceTime.weekday.toString();
    final weekdayLabel = _weekdayKorean[referenceTime.weekday] ?? '';

    final requiresIndoor = triggers.contains(TriggerVariableChip.rain);
    final prefersLowEnergy = triggers.contains(TriggerVariableChip.lowEnergy);

    final nextLock = _findNextLockEvent(
      dayEvents: dayEvents,
      afterTime: targetEvent?.startTime ?? referenceTime,
    );

    final filtered = candidates.where((candidate) {
      // 1. Exclude active duplicate names.
      if (activeTitles.contains(candidate.name.trim().toLowerCase())) {
        return false;
      }

      // 2. Exclude closed places or closed on active weekday.
      if (!candidate.isOpenNow) {
        return false;
      }
      if (candidate.closedDays.contains(weekdayNumber) ||
          (weekdayLabel.isNotEmpty &&
              candidate.closedDays.contains(weekdayLabel))) {
        return false;
      }

      // 3. Rain -> indoor only.
      if (requiresIndoor && !candidate.isIndoor) {
        return false;
      }

      // 4. Low energy -> cafe / rest / indoor preference.
      if (prefersLowEnergy &&
          !candidate.isIndoor &&
          candidate.category != EventCategory.cafe &&
          candidate.category != EventCategory.rest) {
        return false;
      }

      // 5. Vehicle class compatibility.
      if (!candidate.supportsVehicle(vehicleClass)) {
        return false;
      }

      // 6. Search radius.
      final distanceKm = referenceCoord.distanceKmTo(candidate.coord);
      if (distanceKm > searchRadiusKm) {
        return false;
      }

      // 7. Round-trip + stay feasibility before next LOCK event.
      if (nextLock != null) {
        final anchorStart = targetEvent?.startTime ?? referenceTime;
        final travelToCandidate =
            referenceCoord.estimateDriveMinutesTo(candidate.coord);
        final travelToLock =
            candidate.coord.estimateDriveMinutesTo(nextLock.coord);
        final totalRequired =
            travelToCandidate + candidate.typicalStayMinutes + travelToLock;
        final availableMinutes =
            nextLock.startTime.difference(anchorStart).inMinutes;
        if (totalRequired > availableMinutes) {
          return false;
        }
      }

      return true;
    }).toList();

    // Sort deterministically: indoor/energy preference first, then nearest.
    filtered.sort((a, b) {
      if (prefersLowEnergy) {
        final aScore = _lowEnergyRank(a);
        final bScore = _lowEnergyRank(b);
        if (aScore != bScore) return aScore.compareTo(bScore);
      }
      final distA = referenceCoord.distanceKmTo(a.coord);
      final distB = referenceCoord.distanceKmTo(b.coord);
      return distA.compareTo(distB);
    });

    return filtered;
  }

  static int _lowEnergyRank(PlaceCandidate c) {
    if (c.category == EventCategory.cafe || c.category == EventCategory.rest) {
      return 0;
    }
    if (c.isIndoor) return 1;
    return 2;
  }

  static TimelineEvent? _findNextLockEvent({
    required List<TimelineEvent> dayEvents,
    required DateTime afterTime,
  }) {
    final locks = dayEvents
        .where((e) => e.isLocked && e.startTime.isAfter(afterTime))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return locks.isEmpty ? null : locks.first;
  }
}
