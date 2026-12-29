import 'dart:math' as math;

/// Immutable geographic coordinate with deterministic distance/ETA helpers.
class GeoCoord {
  const GeoCoord({
    required this.lat,
    required this.lng,
  });

  final double lat;
  final double lng;

  static const double _earthRadiusKm = 6371.0;

  /// Great-circle Haversine distance in kilometers.
  double distanceKmTo(GeoCoord other) {
    final dLat = _degToRad(other.lat - lat);
    final dLng = _degToRad(other.lng - lng);
    final lat1 = _degToRad(lat);
    final lat2 = _degToRad(other.lat);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Estimates driving minutes with detour and average speed factors.
  ///
  /// Returns at least 5 minutes when straight-line distance is > 0.2 km.
  int estimateDriveMinutesTo(
    GeoCoord other, {
    double detourFactor = 1.35,
    double avgSpeedKmh = 38.0,
  }) {
    final directKm = distanceKmTo(other);
    if (directKm <= 0.0) return 0;
    final roadKm = directKm * detourFactor;
    final minutes = (roadKm / avgSpeedKmh * 60.0).ceil();
    if (directKm > 0.2 && minutes < 5) {
      return 5;
    }
    return math.max(1, minutes);
  }

  /// Estimates walking distance in meters.
  int estimateWalkMetersTo(
    GeoCoord other, {
    double detourFactor = 1.2,
  }) {
    final directMeters = distanceKmTo(other) * 1000.0;
    return (directMeters * detourFactor).round();
  }

  /// Estimates walking time in minutes at ~75 m/min (4.5 km/h).
  int estimateWalkMinutesTo(
    GeoCoord other, {
    double detourFactor = 1.2,
    double metersPerMinute = 75.0,
  }) {
    final meters = estimateWalkMetersTo(other, detourFactor: detourFactor);
    if (meters <= 0) return 0;
    return math.max(1, (meters / metersPerMinute).ceil());
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'lat': lat,
        'lng': lng,
      };

  factory GeoCoord.fromJson(Map<String, dynamic> json) {
    return GeoCoord(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }

  static double _degToRad(double degrees) => degrees * (math.pi / 180.0);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoCoord &&
          runtimeType == other.runtimeType &&
          lat == other.lat &&
          lng == other.lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoCoord(${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})';
}
