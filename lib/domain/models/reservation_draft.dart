import 'enums.dart';
import 'geo_coord.dart';
import 'timeline_event.dart';

/// Parsed reservation candidate awaiting user confirmation to become a LOCK event.
class ReservationDraft {
  const ReservationDraft({
    required this.id,
    required this.source,
    required this.title,
    required this.category,
    required this.startTime,
    required this.endTime,
    required this.address,
    required this.coord,
    this.reservationCode,
    this.detectedVehicleClass,
    this.usedLlmFallbackParser = false,
    this.isDuplicate = false,
    this.duplicateOfEventId,
    this.selectedForLock = true,
    this.tags = const <String>[],
    this.moodTileId,
  });

  final String id;
  final ReservationSource source;
  final String title;
  final EventCategory category;
  final DateTime startTime;
  final DateTime endTime;
  final String address;
  final GeoCoord coord;
  final String? reservationCode;
  final VehicleSizeClass? detectedVehicleClass;
  final bool usedLlmFallbackParser;
  final bool isDuplicate;
  final String? duplicateOfEventId;
  final bool selectedForLock;
  final List<String> tags;
  final String? moodTileId;

  TimelineEvent toLockedEvent({required int dayIndex, String? idOverride}) {
    final subtitleParts = <String>[
      if (reservationCode != null && reservationCode!.isNotEmpty)
        '예약번호 $reservationCode',
      source.label,
    ];
    return TimelineEvent(
      id: idOverride ?? 'lock_$id',
      dayIndex: dayIndex,
      title: title,
      subtitle: subtitleParts.join(' · '),
      category: category,
      startTime: startTime,
      endTime: endTime,
      coord: coord,
      address: address,
      isLocked: true,
      isIndoor: category == EventCategory.accommodation ||
          category == EventCategory.carRental,
      priority: 5,
      source: source,
      reservationCode: reservationCode,
      tags: tags,
      moodTileId: moodTileId,
    );
  }

  ReservationDraft copyWith({
    String? id,
    ReservationSource? source,
    String? title,
    EventCategory? category,
    DateTime? startTime,
    DateTime? endTime,
    String? address,
    GeoCoord? coord,
    Object? reservationCode = _unset,
    Object? detectedVehicleClass = _unset,
    bool? usedLlmFallbackParser,
    bool? isDuplicate,
    Object? duplicateOfEventId = _unset,
    bool? selectedForLock,
    List<String>? tags,
    Object? moodTileId = _unset,
  }) {
    return ReservationDraft(
      id: id ?? this.id,
      source: source ?? this.source,
      title: title ?? this.title,
      category: category ?? this.category,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      address: address ?? this.address,
      coord: coord ?? this.coord,
      reservationCode: identical(reservationCode, _unset)
          ? this.reservationCode
          : reservationCode as String?,
      detectedVehicleClass: identical(detectedVehicleClass, _unset)
          ? this.detectedVehicleClass
          : detectedVehicleClass as VehicleSizeClass?,
      usedLlmFallbackParser:
          usedLlmFallbackParser ?? this.usedLlmFallbackParser,
      isDuplicate: isDuplicate ?? this.isDuplicate,
      duplicateOfEventId: identical(duplicateOfEventId, _unset)
          ? this.duplicateOfEventId
          : duplicateOfEventId as String?,
      selectedForLock: selectedForLock ?? this.selectedForLock,
      tags: tags ?? this.tags,
      moodTileId: identical(moodTileId, _unset)
          ? this.moodTileId
          : moodTileId as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'source': source.toJson(),
        'title': title,
        'category': category.toJson(),
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'address': address,
        'coord': coord.toJson(),
        if (reservationCode != null) 'reservationCode': reservationCode,
        if (detectedVehicleClass != null)
          'detectedVehicleClass': detectedVehicleClass!.toJson(),
        'usedLlmFallbackParser': usedLlmFallbackParser,
        'isDuplicate': isDuplicate,
        if (duplicateOfEventId != null)
          'duplicateOfEventId': duplicateOfEventId,
        'selectedForLock': selectedForLock,
        if (tags.isNotEmpty) 'tags': tags,
        if (moodTileId != null) 'moodTileId': moodTileId,
      };

  factory ReservationDraft.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    return ReservationDraft(
      id: json['id'] as String,
      source: ReservationSource.fromJson(json['source'] as String),
      title: json['title'] as String,
      category: EventCategory.fromJson(json['category'] as String),
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      address: json['address'] as String,
      coord: GeoCoord.fromJson(json['coord'] as Map<String, dynamic>),
      reservationCode: json['reservationCode'] as String?,
      detectedVehicleClass: json['detectedVehicleClass'] != null
          ? VehicleSizeClass.fromJson(json['detectedVehicleClass'] as String)
          : null,
      usedLlmFallbackParser: json['usedLlmFallbackParser'] as bool? ?? false,
      isDuplicate: json['isDuplicate'] as bool? ?? false,
      duplicateOfEventId: json['duplicateOfEventId'] as String?,
      selectedForLock: json['selectedForLock'] as bool? ?? true,
      tags: rawTags is List<dynamic>
          ? rawTags.map((e) => e.toString()).toList()
          : const <String>[],
      moodTileId: json['moodTileId'] as String?,
    );
  }

  static const Object _unset = Object();
}
