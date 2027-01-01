import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/place_candidate.dart';
import '../../domain/models/public_api_config.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/region_catalog.dart';
import '../demo/demo_trips_data.dart';

/// Korea Tourism Organization (TourAPI) place candidate service with keyless
/// Overpass indoor POI enrichment and offline fallback.
class TourApiPlaceService implements PlaceCandidateService {
  TourApiPlaceService({
    this.httpClient,
    this.serviceKey,
    this.apiConfigGetter,
  });

  final http.Client? httpClient;
  final String? serviceKey;
  final PublicApiConfig Function()? apiConfigGetter;

  String get _effectiveServiceKey {
    final direct = serviceKey?.trim() ?? '';
    if (direct.isNotEmpty) return direct;
    return apiConfigGetter?.call().dataGoKrServiceKey.trim() ?? '';
  }

  @override
  Future<List<PlaceCandidate>> fetchCandidates({
    required String regionCode,
  }) async {
    final normalized = regionCode.toUpperCase();

    if (RegionCatalog.isJapanRegionCode(normalized)) {
      final seed = DemoTripsData.placeCandidatesForRegion(normalized);
      if (httpClient != null) {
        final live = await _fetchOverpassJapanIndoor(normalized);
        if (live.isNotEmpty) {
          final seen = seed.map((e) => e.name).toSet();
          return <PlaceCandidate>[
            ...seed,
            ...live.where((e) => seen.add(e.name)),
          ];
        }
      }
      return seed;
    }

    final effectiveKey = _effectiveServiceKey;
    if (httpClient != null && effectiveKey.isNotEmpty) {
      try {
        final areaCode = normalized == 'GANGNEUNG' ? '32' : '39';
        final uri = Uri.https(
          'apis.data.go.kr',
          '/B551011/KorService1/areaBasedList1',
          <String, String>{
            'serviceKey': effectiveKey,
            'numOfRows': '20',
            'pageNo': '1',
            'MobileOS': 'ETC',
            'MobileApp': 'PlanBKR',
            '_type': 'json',
            'areaCode': areaCode,
          },
        );
        final response = await httpClient!.get(uri).timeout(
              const Duration(seconds: 4),
            );
        if (response.statusCode == 200) {
          final parsed = _parseTourApiResponse(response.body);
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (_) {
        // Fall through cleanly to Overpass / offline curated regional dataset.
      }
    }

    final seed = DemoTripsData.placeCandidatesForRegion(normalized);
    if (httpClient != null) {
      final liveOsm = await _fetchOverpassJapanIndoor(normalized);
      if (liveOsm.isNotEmpty) {
        final seen = seed.map((e) => e.name).toSet();
        return <PlaceCandidate>[
          ...seed,
          ...liveOsm.where((e) => seen.add(e.name)),
        ];
      }
    }

    return seed;
  }

  List<PlaceCandidate> _parseTourApiResponse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return const <PlaceCandidate>[];
    final response = decoded['response'];
    if (response is! Map<String, dynamic>) return const <PlaceCandidate>[];
    final respBody = response['body'];
    if (respBody is! Map<String, dynamic>) return const <PlaceCandidate>[];
    final items = respBody['items'];
    if (items is! Map<String, dynamic>) return const <PlaceCandidate>[];
    final list = items['item'];
    if (list is! List<dynamic>) return const <PlaceCandidate>[];

    final results = <PlaceCandidate>[];
    for (final raw in list) {
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['contentid']?.toString();
      final title = raw['title']?.toString();
      final mapY = double.tryParse(raw['mapy']?.toString() ?? '');
      final mapX = double.tryParse(raw['mapx']?.toString() ?? '');
      if (id == null || title == null || mapY == null || mapX == null) {
        continue;
      }
      final contentTypeId = raw['contenttypeid']?.toString() ?? '12';
      final category = switch (contentTypeId) {
        '39' => EventCategory.restaurant,
        '38' => EventCategory.shopping,
        '14' => EventCategory.attraction,
        _ => EventCategory.attraction,
      };
      results.add(
        PlaceCandidate(
          id: 'tour_$id',
          name: title,
          category: category,
          isIndoor: contentTypeId == '14' || contentTypeId == '38' || contentTypeId == '39',
          isOpenNow: true,
          operatingHoursText: '09:00 - 19:00',
          closedDays: const <String>[],
          coord: GeoCoord(lat: mapY, lng: mapX),
          address: raw['addr1']?.toString() ?? '',
          typicalStayMinutes: 60,
          hasDedicatedParking: true,
          supportedVehicles: VehicleSizeClass.values,
          tags: const <String>['TourAPI'],
        ),
      );
    }
    return results;
  }

  Future<List<PlaceCandidate>> _fetchOverpassJapanIndoor(
    String regionCode,
  ) async {
    try {
      final anchor = RegionCatalog.defaultCoordForRegion(regionCode);
      final query = '''
[out:json][timeout:6];
(
  node["tourism"~"museum|aquarium|gallery"](around:6000,${anchor.lat},${anchor.lng});
  node["amenity"="cafe"](around:3000,${anchor.lat},${anchor.lng});
);
out 12;
''';
      final response = await httpClient!
          .post(
            Uri.https('overpass-api.de', '/api/interpreter'),
            body: <String, String>{'data': query},
          )
          .timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return const <PlaceCandidate>[];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const <PlaceCandidate>[];
      final elements = decoded['elements'];
      if (elements is! List<dynamic>) return const <PlaceCandidate>[];

      final results = <PlaceCandidate>[];
      for (final raw in elements) {
        if (raw is! Map<String, dynamic>) continue;
        final lat = (raw['lat'] as num?)?.toDouble();
        final lon = (raw['lon'] as num?)?.toDouble();
        final tags = raw['tags'];
        if (lat == null || lon == null || tags is! Map<String, dynamic>) {
          continue;
        }
        final name = (tags['name:ko'] ?? tags['name:ja'] ?? tags['name'])
            ?.toString()
            .trim();
        if (name == null || name.isEmpty) continue;
        final isCafe = tags['amenity'] == 'cafe';
        results.add(
          PlaceCandidate(
            id: 'osm_${raw['id']}',
            name: name,
            category: isCafe ? EventCategory.cafe : EventCategory.attraction,
            isIndoor: true,
            isOpenNow: true,
            operatingHoursText: tags['opening_hours']?.toString() ?? '운영시간 확인',
            closedDays: const <String>[],
            coord: GeoCoord(lat: lat, lng: lon),
            address: tags['addr:full']?.toString() ?? '일본 현지 장소',
            typicalStayMinutes: isCafe ? 45 : 70,
            hasDedicatedParking: false,
            supportedVehicles: VehicleSizeClass.values,
            tags: <String>['실내', if (isCafe) '카페' else '전시'],
          ),
        );
      }
      return results;
    } catch (_) {
      return const <PlaceCandidate>[];
    }
  }
}
