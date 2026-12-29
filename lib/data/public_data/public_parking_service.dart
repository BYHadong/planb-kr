import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/repositories/service_contracts.dart';
import '../demo/demo_trips_data.dart';

/// Korean national parking standard data service with dynamic distance sorting
/// and vehicle-class filtering.
class PublicParkingService implements ParkingCandidateService {
  PublicParkingService({
    this.httpClient,
    this.serviceKey,
    List<ParkingCandidate>? seedParkings,
  }) : _seedParkings = seedParkings ?? DemoTripsData.parkingCandidates;

  final http.Client? httpClient;
  final String? serviceKey;
  final List<ParkingCandidate> _seedParkings;

  @override
  Future<List<ParkingCandidate>> fetchParkingsNear({
    required GeoCoord targetCoord,
    required VehicleSizeClass vehicleClass,
    double maxWalkMeters = 1000,
  }) async {
    var pool = _seedParkings;

    if (httpClient != null &&
        serviceKey != null &&
        serviceKey!.trim().isNotEmpty) {
      try {
        final uri = Uri.https(
          'api.data.go.kr',
          '/openapi/tn_pubr_prkplce_info_api',
          <String, String>{
            'serviceKey': serviceKey!.trim(),
            'pageNo': '1',
            'numOfRows': '30',
            'type': 'json',
          },
        );
        final response = await httpClient!.get(uri).timeout(
              const Duration(seconds: 4),
            );
        if (response.statusCode == 200) {
          final parsed = _parseParkingResponse(response.body);
          if (parsed.isNotEmpty) {
            pool = parsed;
          }
        }
      } catch (_) {
        // Fall through cleanly to offline regional dataset.
      }
    }

    final enriched = <ParkingCandidate>[];
    for (final lot in pool) {
      if (!lot.supportsVehicle(vehicleClass)) {
        continue;
      }
      final walkMeters = targetCoord.estimateWalkMetersTo(lot.coord);
      if (walkMeters > maxWalkMeters) {
        continue;
      }
      final walkMinutes = targetCoord.estimateWalkMinutesTo(lot.coord);
      enriched.add(
        lot.copyWith(
          walkingMetersToTarget: walkMeters,
          walkingMinutesToTarget: walkMinutes,
        ),
      );
    }

    enriched.sort(
      (a, b) => a.walkingMetersToTarget.compareTo(b.walkingMetersToTarget),
    );
    return enriched;
  }

  List<ParkingCandidate> _parseParkingResponse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return const <ParkingCandidate>[];
    final response = decoded['response'];
    if (response is! Map<String, dynamic>) return const <ParkingCandidate>[];
    final respBody = response['body'];
    if (respBody is! Map<String, dynamic>) return const <ParkingCandidate>[];
    final list = respBody['items'];
    if (list is! List<dynamic>) return const <ParkingCandidate>[];

    final results = <ParkingCandidate>[];
    for (var i = 0; i < list.length; i++) {
      final raw = list[i];
      if (raw is! Map<String, dynamic>) continue;
      final name = raw['prkplceNm']?.toString();
      final lat = double.tryParse(raw['latitude']?.toString() ?? '');
      final lng = double.tryParse(raw['longitude']?.toString() ?? '');
      if (name == null || lat == null || lng == null) continue;
      final isPublic = (raw['prkplceSe']?.toString() ?? '').contains('공영');
      final fee = raw['basicCharge']?.toString();
      final feeSummary = (fee == null || fee == '0' || fee.isEmpty)
          ? '무료/현장 확인'
          : '기본요금 $fee원';
      results.add(
        ParkingCandidate(
          id: 'pub_park_${raw['prkplceNo'] ?? i}',
          name: name,
          isPublic: isPublic,
          address: raw['rdnmadr']?.toString() ?? raw['lnmadr']?.toString() ?? '',
          coord: GeoCoord(lat: lat, lng: lng),
          feeSummary: feeSummary,
          supportedVehicles: VehicleSizeClass.values,
          walkingMetersToTarget: 0,
          walkingMinutesToTarget: 0,
        ),
      );
    }
    return results;
  }
}
