import '../models/enums.dart';
import '../models/timeline_event.dart';
import '../models/travel_segment.dart';

/// Computes inter-event travel segments and slack margins before next LOCK.
class TimelineSegmentCalculator {
  const TimelineSegmentCalculator._();

  static List<TravelSegment> computeSegments(List<TimelineEvent> dayEvents) {
    if (dayEvents.length < 2) {
      return const <TravelSegment>[];
    }

    final sorted = List<TimelineEvent>.from(dayEvents)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    final segments = <TravelSegment>[];
    for (var i = 0; i < sorted.length - 1; i++) {
      final from = sorted[i];
      final to = sorted[i + 1];

      final fromCoord = from.navigationTargetCoord;
      final toCoord = to.navigationTargetCoord;

      final distanceKm = fromCoord.distanceKmTo(toCoord);
      final driveMinutes = fromCoord.estimateDriveMinutesTo(toCoord);
      final walkBufferMinutes = to.attachedParking?.walkingMinutesToTarget ?? 0;
      final arrivalTime = from.endTime.add(
        Duration(minutes: driveMinutes + walkBufferMinutes),
      );

      final directGapMinutes = to.startTime.difference(arrivalTime).inMinutes;

      int? nextLockBufferMinutes;
      for (var j = i + 1; j < sorted.length; j++) {
        if (sorted[j].isLocked) {
          final lock = sorted[j];
          if (j == i + 1) {
            nextLockBufferMinutes =
                lock.startTime.difference(arrivalTime).inMinutes;
          } else {
            // Estimate cumulative remaining slack to next lock.
            final est = _estimateBufferToLock(
              fromEvent: from,
              eventsBetween: sorted.sublist(i + 1, j),
              lockEvent: lock,
            );
            nextLockBufferMinutes = est;
          }
          break;
        }
      }

      final marginSource = nextLockBufferMinutes ?? directGapMinutes;
      segments.add(
        TravelSegment(
          fromEventId: from.id,
          toEventId: to.id,
          distanceKm: distanceKm,
          driveMinutes: driveMinutes,
          walkBufferMinutes: walkBufferMinutes,
          nextLockBufferMinutes: nextLockBufferMinutes,
          marginLevel: DeadlineMarginLevel.fromBufferMinutes(marginSource),
        ),
      );
    }

    return segments;
  }

  static int _estimateBufferToLock({
    required TimelineEvent fromEvent,
    required List<TimelineEvent> eventsBetween,
    required TimelineEvent lockEvent,
  }) {
    var cursorTime = fromEvent.endTime;
    var cursorCoord = fromEvent.navigationTargetCoord;

    for (final ev in eventsBetween) {
      final drive = cursorCoord.estimateDriveMinutesTo(ev.navigationTargetCoord);
      final walk = ev.attachedParking?.walkingMinutesToTarget ?? 0;
      final arrive = cursorTime.add(Duration(minutes: drive + walk));
      final actualStart = arrive.isAfter(ev.startTime) ? arrive : ev.startTime;
      final duration = ev.durationMinutes > 0 ? ev.durationMinutes : 30;
      cursorTime = actualStart.add(Duration(minutes: duration));
      cursorCoord = ev.navigationTargetCoord;
    }

    final finalDrive =
        cursorCoord.estimateDriveMinutesTo(lockEvent.navigationTargetCoord);
    final finalWalk = lockEvent.attachedParking?.walkingMinutesToTarget ?? 0;
    final arriveLock =
        cursorTime.add(Duration(minutes: finalDrive + finalWalk));
    return lockEvent.startTime.difference(arriveLock).inMinutes;
  }
}
