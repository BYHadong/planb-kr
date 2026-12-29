import 'enums.dart';
import 'geo_coord.dart';
import 'parking_candidate.dart';

/// A single scheduled event on a trip day's timeline.
class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.dayIndex,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.startTime,
    required this.endTime,
    required this.coord,
    required this.address,
    required this.isLocked,
    required this.isIndoor,
    this.priority = 3,
    this.source = ReservationSource.manual,
    this.reservationCode,
    this.attachedParking,
    this.notes,
    this.tags = const <String>[],
    this.moodTileId,
    this.isApproximateLocation = false,
  });

  final String id;
  final int dayIndex;
  final String title;
  final String subtitle;
  final EventCategory category;
  final DateTime startTime;
  final DateTime endTime;
  final GeoCoord coord;
  final String address;
  final bool isLocked;
  final bool isIndoor;
  final int priority;
  final ReservationSource source;
  final String? reservationCode;
  final ParkingCandidate? attachedParking;
  final String? notes;
  final List<String> tags;
  final String? moodTileId;
  final bool isApproximateLocation;

  int get durationMinutes => endTime.difference(startTime).inMinutes;

  /// Coordinates sent to external navigation apps (prefers attached parking).
  GeoCoord get navigationTargetCoord => attachedParking?.coord ?? coord;

  /// Display name sent to external navigation apps (prefers attached parking).
  String get navigationTargetName => attachedParking?.name ?? title;

  TimelineEvent copyWith({
    String? id,
    int? dayIndex,
    String? title,
    String? subtitle,
    EventCategory? category,
    DateTime? startTime,
    DateTime? endTime,
    GeoCoord? coord,
    String? address,
    bool? isLocked,
    bool? isIndoor,
    int? priority,
    ReservationSource? source,
    Object? reservationCode = _unset,
    Object? attachedParking = _unset,
    Object? notes = _unset,
    List<String>? tags,
    Object? moodTileId = _unset,
    bool? isApproximateLocation,
  }) {
    return TimelineEvent(
      id: id ?? this.id,
      dayIndex: dayIndex ?? this.dayIndex,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      coord: coord ?? this.coord,
      address: address ?? this.address,
      isLocked: isLocked ?? this.isLocked,
      isIndoor: isIndoor ?? this.isIndoor,
      priority: priority ?? this.priority,
      source: source ?? this.source,
      reservationCode: identical(reservationCode, _unset)
          ? this.reservationCode
          : reservationCode as String?,
      attachedParking: identical(attachedParking, _unset)
          ? this.attachedParking
          : attachedParking as ParkingCandidate?,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
      tags: tags ?? this.tags,
      moodTileId: identical(moodTileId, _unset)
          ? this.moodTileId
          : moodTileId as String?,
      isApproximateLocation:
          isApproximateLocation ?? this.isApproximateLocation,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'dayIndex': dayIndex,
        'title': title,
        'subtitle': subtitle,
        'category': category.toJson(),
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'coord': coord.toJson(),
        'address': address,
        'isLocked': isLocked,
        'isIndoor': isIndoor,
        'priority': priority,
        'source': source.toJson(),
        if (reservationCode != null) 'reservationCode': reservationCode,
        if (attachedParking != null)
          'attachedParking': attachedParking!.toJson(),
        if (notes != null) 'notes': notes,
        if (tags.isNotEmpty) 'tags': tags,
        if (moodTileId != null) 'moodTileId': moodTileId,
        if (isApproximateLocation) 'isApproximateLocation': true,
      };

  factory TimelineEvent.fromJson(Map<String, dynamic> json) {
    final rawParking = json['attachedParking'];
    final rawTags = json['tags'];
    return TimelineEvent(
      id: json['id'] as String,
      dayIndex: (json['dayIndex'] as num).toInt(),
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      category: EventCategory.fromJson(json['category'] as String),
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      coord: GeoCoord.fromJson(json['coord'] as Map<String, dynamic>),
      address: json['address'] as String? ?? '',
      isLocked: json['isLocked'] as bool,
      isIndoor: json['isIndoor'] as bool? ?? false,
      priority: (json['priority'] as num?)?.toInt() ?? 3,
      source: json['source'] != null
          ? ReservationSource.fromJson(json['source'] as String)
          : ReservationSource.manual,
      reservationCode: json['reservationCode'] as String?,
      attachedParking: rawParking is Map<String, dynamic>
          ? ParkingCandidate.fromJson(rawParking)
          : null,
      notes: json['notes'] as String?,
      tags: rawTags is List<dynamic>
          ? rawTags.map((e) => e.toString()).toList()
          : const <String>[],
      moodTileId: json['moodTileId'] as String?,
      isApproximateLocation: json['isApproximateLocation'] as bool? ?? false,
    );
  }

  static const Object _unset = Object();
}
