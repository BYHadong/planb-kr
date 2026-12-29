import 'enums.dart';
import 'geo_coord.dart';

/// Place candidate returned by the place repository for pre-filtering and Plan B.
class PlaceCandidate {
  const PlaceCandidate({
    required this.id,
    required this.name,
    required this.category,
    required this.isIndoor,
    required this.isOpenNow,
    required this.operatingHoursText,
    required this.closedDays,
    required this.coord,
    required this.address,
    required this.typicalStayMinutes,
    required this.hasDedicatedParking,
    required this.supportedVehicles,
    required this.tags,
  });

  final String id;
  final String name;
  final EventCategory category;
  final bool isIndoor;
  final bool isOpenNow;
  final String operatingHoursText;

  /// Weekday indices (1 = Monday .. 7 = Sunday) or Korean labels (`'월'`, `'화'`, ...).
  final List<String> closedDays;
  final GeoCoord coord;
  final String address;
  final int typicalStayMinutes;
  final bool hasDedicatedParking;
  final List<VehicleSizeClass> supportedVehicles;
  final List<String> tags;

  bool supportsVehicle(VehicleSizeClass vehicleClass) =>
      supportedVehicles.contains(vehicleClass);

  PlaceCandidate copyWith({
    String? id,
    String? name,
    EventCategory? category,
    bool? isIndoor,
    bool? isOpenNow,
    String? operatingHoursText,
    List<String>? closedDays,
    GeoCoord? coord,
    String? address,
    int? typicalStayMinutes,
    bool? hasDedicatedParking,
    List<VehicleSizeClass>? supportedVehicles,
    List<String>? tags,
  }) {
    return PlaceCandidate(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      isIndoor: isIndoor ?? this.isIndoor,
      isOpenNow: isOpenNow ?? this.isOpenNow,
      operatingHoursText: operatingHoursText ?? this.operatingHoursText,
      closedDays: closedDays ?? this.closedDays,
      coord: coord ?? this.coord,
      address: address ?? this.address,
      typicalStayMinutes: typicalStayMinutes ?? this.typicalStayMinutes,
      hasDedicatedParking: hasDedicatedParking ?? this.hasDedicatedParking,
      supportedVehicles: supportedVehicles ?? this.supportedVehicles,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'category': category.toJson(),
        'isIndoor': isIndoor,
        'isOpenNow': isOpenNow,
        'operatingHoursText': operatingHoursText,
        'closedDays': closedDays,
        'coord': coord.toJson(),
        'address': address,
        'typicalStayMinutes': typicalStayMinutes,
        'hasDedicatedParking': hasDedicatedParking,
        'supportedVehicles': supportedVehicles.map((e) => e.toJson()).toList(),
        'tags': tags,
      };

  factory PlaceCandidate.fromJson(Map<String, dynamic> json) {
    final rawClosed = json['closedDays'] as List<dynamic>? ?? const [];
    final rawVehicles = json['supportedVehicles'] as List<dynamic>? ?? const [];
    final rawTags = json['tags'] as List<dynamic>? ?? const [];
    return PlaceCandidate(
      id: json['id'] as String,
      name: json['name'] as String,
      category: EventCategory.fromJson(json['category'] as String),
      isIndoor: json['isIndoor'] as bool,
      isOpenNow: json['isOpenNow'] as bool,
      operatingHoursText: json['operatingHoursText'] as String,
      closedDays: rawClosed.map((e) => e.toString()).toList(),
      coord: GeoCoord.fromJson(json['coord'] as Map<String, dynamic>),
      address: json['address'] as String,
      typicalStayMinutes: (json['typicalStayMinutes'] as num).toInt(),
      hasDedicatedParking: json['hasDedicatedParking'] as bool,
      supportedVehicles: rawVehicles
          .map((e) => VehicleSizeClass.fromJson(e as String))
          .toList(),
      tags: rawTags.map((e) => e.toString()).toList(),
    );
  }
}
