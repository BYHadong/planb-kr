import 'enums.dart';
import 'timeline_event.dart';

/// Top-level persisted trip document containing all day events and settings.
class TripPlan {
  const TripPlan({
    required this.tripId,
    required this.title,
    required this.regionCode,
    required this.startDate,
    required this.totalDays,
    required this.vehicleClass,
    required this.searchRadiusKm,
    this.calendarSyncEnabled = true,
    required this.events,
    required this.updatedAt,
  });

  final String tripId;
  final String title;
  final String regionCode;
  final DateTime startDate;
  final int totalDays;
  final VehicleSizeClass vehicleClass;
  final double searchRadiusKm;
  final bool calendarSyncEnabled;
  final List<TimelineEvent> events;
  final DateTime updatedAt;

  /// Returns events for [dayIndex] sorted chronologically by `startTime`.
  List<TimelineEvent> eventsForDay(int dayIndex) {
    final filtered = events.where((e) => e.dayIndex == dayIndex).toList();
    filtered.sort((a, b) => a.startTime.compareTo(b.startTime));
    return filtered;
  }

  TripPlan copyWith({
    String? tripId,
    String? title,
    String? regionCode,
    DateTime? startDate,
    int? totalDays,
    VehicleSizeClass? vehicleClass,
    double? searchRadiusKm,
    bool? calendarSyncEnabled,
    List<TimelineEvent>? events,
    DateTime? updatedAt,
  }) {
    return TripPlan(
      tripId: tripId ?? this.tripId,
      title: title ?? this.title,
      regionCode: regionCode ?? this.regionCode,
      startDate: startDate ?? this.startDate,
      totalDays: totalDays ?? this.totalDays,
      vehicleClass: vehicleClass ?? this.vehicleClass,
      searchRadiusKm: searchRadiusKm ?? this.searchRadiusKm,
      calendarSyncEnabled: calendarSyncEnabled ?? this.calendarSyncEnabled,
      events: events ?? this.events,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tripId': tripId,
        'title': title,
        'regionCode': regionCode,
        'startDate': startDate.toIso8601String(),
        'totalDays': totalDays,
        'vehicleClass': vehicleClass.toJson(),
        'searchRadiusKm': searchRadiusKm,
        'calendarSyncEnabled': calendarSyncEnabled,
        'events': events.map((e) => e.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TripPlan.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'] as List<dynamic>? ?? const [];
    return TripPlan(
      tripId: json['tripId'] as String,
      title: json['title'] as String,
      regionCode: json['regionCode'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      totalDays: (json['totalDays'] as num).toInt(),
      vehicleClass: VehicleSizeClass.fromJson(json['vehicleClass'] as String),
      searchRadiusKm: (json['searchRadiusKm'] as num).toDouble(),
      calendarSyncEnabled: json['calendarSyncEnabled'] as bool? ?? true,
      events: rawEvents
          .map((e) => TimelineEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
