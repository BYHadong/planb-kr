import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/public_api_config.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/region_catalog.dart';
import '../demo/demo_trips_data.dart';

/// Korean national parking standard data service with dynamic distance sorting,
/// keyless Overpass parking enrichment, and vehicle-class filtering.
class PublicParkingService implements ParkingCandidateService {
  PublicParkingService({
    this.httpClient,
    this.serviceKey,
    this.apiConfigGetter,
    List<ParkingCandidate>? seedParkings,
  }) : _seedParkings = seedParkings ?? DemoTripsData.parkingCandidates;

  final http.Client? httpClient;
  final String? serviceKey;
  final PublicApiConfig Function()? apiConfigGetter;
  final List<ParkingCandidate> _seedParkings;

  String get _effectiveServiceKey {
    final direct = serviceKey?.trim() ?? '';
    if (direct.isNotEmpty) return direct;
    return apiConfigGetter?.call().dataGoKrServiceKey.trim() ?? '';
  }

  @override
  Future<List<ParkingCandidate>> fetchParkingsNear({
    required GeoCoord targetCoord,
    required VehicleSizeClass vehicleClass,
    double maxWalkMeters = 1000,
  }) async {
    var pool = _seedParkings;

    final isJp = RegionCatalog.isJapanCoord(targetCoord);
    final effectiveKey = _effectiveServiceKey;
    if (isJp && httpClient != null) {
      final liveJp = await _fetchOverpassJapanParkings(targetCoord);
      if (liveJp.isNotEmpty) {
        final seen = _seedParkings.map((e) => e.id).toSet();
        pool = <ParkingCandidate>[
          ..._seedParkings,
          ...liveJp.where((e) => seen.add(e.id)),
        ];
      }
    } else if (httpClient != null && effectiveKey.isNotEmpty) {
      try {
        final uri = Uri.https(
          'api.data.go.kr',
          '/openapi/tn_pubr_prkplce_info_api',
          <String, String>{
            'serviceKey': effectiveKey,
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
    } else if (httpClient != null) {
      final liveKr = await _fetchOverpassJapanParkings(
        targetCoord,
        fallbackLabel: '인근 주차장 (OSM)',
      );
      if (liveKr.isNotEmpty) {
        final seen = _seedParkings.map((e) => e.id).toSet();
        pool = <ParkingCandidate>[
          ..._seedParkings,
          ...liveKr.where((e) => seen.add(e.id)),
        ];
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

  Future<List<ParkingCandidate>> _fetchOverpassJapanParkings(
    GeoCoord targetCoord, {
    String fallbackLabel = '인근 코인주차장',
  }) async {
    try {
      final query = '''
[out:json][timeout:6];
(
  node["amenity"="parking"](around:900,${targetCoord.lat},${targetCoord.lng});
  way["amenity"="parking"](around:900,${targetCoord.lat},${targetCoord.lng});
);
out center 15;
''';
      final response = await httpClient!
          .post(
            Uri.https('overpass-api.de', '/api/interpreter'),
            body: <String, String>{'data': query},
          )
          .timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return const <ParkingCandidate>[];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const <ParkingCandidate>[];
      final elements = decoded['elements'];
      if (elements is! List<dynamic>) return const <ParkingCandidate>[];

      final results = <ParkingCandidate>[];
      for (final raw in elements) {
        if (raw is! Map<String, dynamic>) continue;
        final center = raw['center'] is Map<String, dynamic>
            ? raw['center'] as Map<String, dynamic>
            : null;
        final lat =
            ((raw['lat'] ?? center?['lat']) as num?)?.toDouble();
        final lon =
            ((raw['lon'] ?? center?['lon']) as num?)?.toDouble();
        if (lat == null || lon == null) continue;
        final tags = raw['tags'] is Map<String, dynamic>
            ? raw['tags'] as Map<String, dynamic>
            : const <String, dynamic>{};
        final name = (tags['name:ko'] ?? tags['name:ja'] ?? tags['name'])
                ?.toString()
                .trim() ??
            fallbackLabel;
        final feeTag = tags['fee']?.toString().toLowerCase();
        final feeSummary = feeTag == 'no'
            ? '무료 (OSM)'
            : (feeTag == 'yes' ? '유료 코인주차장' : '요금 현장 확인');
        final maxHeightRaw = tags['maxheight']?.toString() ?? '';
        final maxHeightNum =
            double.tryParse(maxHeightRaw.replaceAll(RegExp(r'[^0-9.]'), ''));
        final vehicles = (maxHeightNum != null && maxHeightNum < 1.8)
            ? const <VehicleSizeClass>[
                VehicleSizeClass.compact,
                VehicleSizeClass.sedan,
              ]
            : VehicleSizeClass.values;
        final isPublic =
            (tags['access']?.toString().toLowerCase() ?? 'yes') == 'yes';

        results.add(
          ParkingCandidate(
            id: 'osm_park_${raw['id']}',
            name: name,
            isPublic: isPublic,
            address: tags['addr:full']?.toString() ?? '일본 현지 주차장',
            coord: GeoCoord(lat: lat, lng: lon),
            feeSummary: feeSummary,
            supportedVehicles: vehicles,
            walkingMetersToTarget: 0,
            walkingMinutesToTarget: 0,
          ),
        );
      }
      return results;
    } catch (_) {
      return const <ParkingCandidate>[];
    }
  }
}
