import 'enums.dart';
import 'geo_coord.dart';

/// Parking lot candidate associated with a destination or timeline event.
class ParkingCandidate {
  const ParkingCandidate({
    required this.id,
    required this.name,
    required this.isPublic,
    required this.address,
    required this.coord,
    required this.feeSummary,
    required this.supportedVehicles,
    required this.walkingMetersToTarget,
    required this.walkingMinutesToTarget,
  });

  static const String occupancyDisclaimer =
      '실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다.';

  final String id;
  final String name;
  final bool isPublic;
  final String address;
  final GeoCoord coord;
  final String feeSummary;
  final List<VehicleSizeClass> supportedVehicles;
  final int walkingMetersToTarget;
  final int walkingMinutesToTarget;

  bool supportsVehicle(VehicleSizeClass vehicleClass) =>
      supportedVehicles.contains(vehicleClass);

  ParkingCandidate copyWith({
    String? id,
    String? name,
    bool? isPublic,
    String? address,
    GeoCoord? coord,
    String? feeSummary,
    List<VehicleSizeClass>? supportedVehicles,
    int? walkingMetersToTarget,
    int? walkingMinutesToTarget,
  }) {
    return ParkingCandidate(
      id: id ?? this.id,
      name: name ?? this.name,
      isPublic: isPublic ?? this.isPublic,
      address: address ?? this.address,
      coord: coord ?? this.coord,
      feeSummary: feeSummary ?? this.feeSummary,
      supportedVehicles: supportedVehicles ?? this.supportedVehicles,
      walkingMetersToTarget:
          walkingMetersToTarget ?? this.walkingMetersToTarget,
      walkingMinutesToTarget:
          walkingMinutesToTarget ?? this.walkingMinutesToTarget,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'isPublic': isPublic,
        'address': address,
        'coord': coord.toJson(),
        'feeSummary': feeSummary,
        'supportedVehicles': supportedVehicles.map((e) => e.toJson()).toList(),
        'walkingMetersToTarget': walkingMetersToTarget,
        'walkingMinutesToTarget': walkingMinutesToTarget,
      };

  factory ParkingCandidate.fromJson(Map<String, dynamic> json) {
    final rawVehicles = json['supportedVehicles'] as List<dynamic>? ?? const [];
    return ParkingCandidate(
      id: json['id'] as String,
      name: json['name'] as String,
      isPublic: json['isPublic'] as bool,
      address: json['address'] as String,
      coord: GeoCoord.fromJson(json['coord'] as Map<String, dynamic>),
      feeSummary: json['feeSummary'] as String,
      supportedVehicles: rawVehicles
          .map((e) => VehicleSizeClass.fromJson(e as String))
          .toList(),
      walkingMetersToTarget: (json['walkingMetersToTarget'] as num).toInt(),
      walkingMinutesToTarget: (json['walkingMinutesToTarget'] as num).toInt(),
    );
  }
}
