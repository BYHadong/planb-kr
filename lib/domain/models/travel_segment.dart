import 'enums.dart';

/// Calculated travel leg and slack buffer between two consecutive timeline events.
class TravelSegment {
  const TravelSegment({
    required this.fromEventId,
    required this.toEventId,
    required this.distanceKm,
    required this.driveMinutes,
    required this.walkBufferMinutes,
    required this.nextLockBufferMinutes,
    required this.marginLevel,
  });

  final String fromEventId;
  final String toEventId;
  final double distanceKm;
  final int driveMinutes;
  final int walkBufferMinutes;
  final int? nextLockBufferMinutes;
  final DeadlineMarginLevel marginLevel;

  int get totalTravelMinutes => driveMinutes + walkBufferMinutes;
}
