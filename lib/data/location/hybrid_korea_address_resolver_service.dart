import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/geo_coord.dart';
import '../../domain/models/public_api_config.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/address_smart_parser.dart';
import '../../domain/services/korea_poi_directory.dart';
import '../../domain/services/region_catalog.dart';

/// Offline-first Korean/Japanese address resolver combining [KoreaPoiDirectory],
/// [AddressSmartParser], on-device GPS, optional Kakao Local REST API, and
/// optional Nominatim geocoding.
///
/// When [httpClient] is `null` or `isOnline` is `false`, performs zero network I/O.
class HybridKoreaAddressResolverService implements AddressResolverService {
  HybridKoreaAddressResolverService({
    required this.locationService,
    this.httpClient,
    this.apiConfigGetter,
    this.networkTimeout = const Duration(milliseconds: 2500),
  });

  final DeviceLocationService locationService;
  final http.Client? httpClient;
  final PublicApiConfig Function()? apiConfigGetter;
  final Duration networkTimeout;

  String get _kakaoKey => apiConfigGetter?.call().kakaoRestApiKey.trim() ?? '';

  static const Map<String, String> _nominatimHeaders = <String, String>{
    'User-Agent': 'PlanBKR/1.0',
    'Accept-Language': 'ko,ja',
  };

  @override
  Future<List<ResolvedPlaceSuggestion>> searchSuggestions({
    required String query,
    String? regionCode,
    GeoCoord? near,
    bool isOnline = true,
    int limit = 8,
  }) async {
    final trimmed = query.trim();
    final localPois = KoreaPoiDirectory.search(
      trimmed,
      regionCode: regionCode,
      near: near,
      limit: limit,
    );
    final results = localPois
        .map(
          (poi) => _fromPoi(poi, near: near),
        )
        .toList();

    if (trimmed.length >= 2 &&
        results.length < limit &&
        isOnline &&
        httpClient != null) {
      if (!RegionCatalog.isJapanRegionCode(regionCode) &&
          _kakaoKey.isNotEmpty) {
        final kakaoResults = await _searchKakaoLocal(
          query: trimmed,
          near: near,
          limit: limit - results.length,
        );
        final seenAddrs = results.map((e) => e.roadAddress).toSet();
        for (final item in kakaoResults) {
          if (seenAddrs.add(item.roadAddress)) {
            results.add(item);
          }
        }
      }
      if (results.length < limit) {
        final online = await _searchNominatim(
          query: trimmed,
          regionCode: regionCode,
          near: near,
          limit: limit - results.length,
        );
        final seenAddrs = results.map((e) => e.roadAddress).toSet();
        for (final item in online) {
          if (seenAddrs.add(item.roadAddress)) {
            results.add(item);
          }
        }
      }
    }

    return results.take(limit).toList();
  }

  @override
  Future<ResolvedPlaceSuggestion?> resolveFromFreeform({
    required String rawInput,
    String? titleHint,
    String? regionCode,
    GeoCoord? fallbackAnchor,
    bool isOnline = true,
  }) async {
    final parsed = AddressSmartParser.parse(
      rawInput,
      titleHint: titleHint,
      regionCode: regionCode,
      fallbackAnchor: fallbackAnchor,
    );

    if (parsed.matchedPoi != null) {
      final poi = parsed.matchedPoi!;
      return ResolvedPlaceSuggestion(
        title: poi.name,
        roadAddress: parsed.cleanAddress ?? poi.roadAddress,
        coord: parsed.coord ?? poi.coord,
        sourceLabel: parsed.sourceLabel,
        category: poi.category,
        isIndoor: poi.isIndoor,
        defaultTags: poi.defaultTags,
        detectedVehicleHint: poi.detectedVehicleHint,
      );
    }

    if (parsed.isVerifiedCoord &&
        parsed.coord != null &&
        parsed.cleanAddress != null) {
      return ResolvedPlaceSuggestion(
        title: parsed.extractedTitle ?? titleHint ?? '입력 위치',
        roadAddress: parsed.cleanAddress!,
        coord: parsed.coord!,
        sourceLabel: parsed.sourceLabel,
      );
    }

    if (isOnline && httpClient != null) {
      final query = parsed.cleanAddress ?? rawInput.trim();
      if (query.length >= 2) {
        final online = await _searchNominatim(
          query: query,
          regionCode: regionCode,
          limit: 1,
        );
        if (online.isNotEmpty) {
          return online.first;
        }
      }
    }

    if (parsed.cleanAddress != null && parsed.coord != null) {
      return ResolvedPlaceSuggestion(
        title: parsed.extractedTitle ?? titleHint ?? '입력 위치',
        roadAddress: parsed.cleanAddress!,
        coord: parsed.coord!,
        sourceLabel: parsed.sourceLabel,
      );
    }

    return null;
  }

  @override
  Future<CurrentLocationAddressResult> resolveCurrentLocation({
    required String regionCode,
    GeoCoord? fallbackAnchor,
    bool isOnline = true,
  }) async {
    final loc = await locationService.getCurrentPosition();
    if (!loc.isOk || loc.coord == null) {
      final fallbackSuggestions = KoreaPoiDirectory.search(
        '',
        regionCode: regionCode,
        near: fallbackAnchor,
        limit: 5,
      ).map((poi) => _fromPoi(poi, near: fallbackAnchor)).toList();

      return CurrentLocationAddressResult(
        status: loc.status,
        suggestions: fallbackSuggestions,
        usedFallbackAnchor: true,
        noticeMessageKo: loc.messageKo ?? '현재 위치를 확인하지 못해 여행 지역 추천 장소를 표시합니다.',
      );
    }

    final coord = loc.coord!;
    final nearest = KoreaPoiDirectory.nearestTo(
      coord,
      maxDistanceKm: 50.0,
      limit: 5,
    );
    final suggestions =
        nearest.map((poi) => _fromPoi(poi, near: coord)).toList();

    // 1. Optional online reverse geocoding when enabled (Kakao first for KR).
    if (isOnline && httpClient != null) {
      if (!RegionCatalog.isJapanRegionCode(regionCode) &&
          _kakaoKey.isNotEmpty) {
        final kakaoReverse = await _reverseGeocodeKakao(coord);
        if (kakaoReverse != null) {
          return CurrentLocationAddressResult(
            status: DeviceLocationStatus.ok,
            resolved: kakaoReverse,
            suggestions: suggestions,
          );
        }
      }
      final reverse = await _reverseGeocodeNominatim(coord);
      if (reverse != null) {
        return CurrentLocationAddressResult(
          status: DeviceLocationStatus.ok,
          resolved: reverse,
          suggestions: suggestions,
        );
      }
    }

    // 2. Nearest offline POI label (<= 0.45 km exact, <= 5.0 km nearby).
    if (nearest.isNotEmpty) {
      final closest = nearest.first;
      final distKm = coord.distanceKmTo(closest.coord);
      if (distKm <= 0.45) {
        return CurrentLocationAddressResult(
          status: DeviceLocationStatus.ok,
          resolved: ResolvedPlaceSuggestion(
            title: closest.name,
            roadAddress: closest.roadAddress,
            coord: coord,
            sourceLabel: '현재 위치 (인근 장소)',
            category: closest.category,
            isIndoor: closest.isIndoor,
            defaultTags: closest.defaultTags,
            distanceKm: distKm,
          ),
          suggestions: suggestions,
        );
      }
      if (distKm <= 5.0) {
        return CurrentLocationAddressResult(
          status: DeviceLocationStatus.ok,
          resolved: ResolvedPlaceSuggestion(
            title: '${closest.name} 인근',
            roadAddress: '${closest.roadAddress} 인근',
            coord: coord,
            sourceLabel: '현재 위치 (${distKm.toStringAsFixed(1)}km 이내)',
            category: closest.category,
            isIndoor: closest.isIndoor,
            defaultTags: closest.defaultTags,
            distanceKm: distKm,
          ),
          suggestions: suggestions,
        );
      }
    }

    // 3. Raw GPS coordinate fallback.
    final coordLabel =
        '${coord.lat.toStringAsFixed(5)}, ${coord.lng.toStringAsFixed(5)}';
    return CurrentLocationAddressResult(
      status: DeviceLocationStatus.ok,
      resolved: ResolvedPlaceSuggestion(
        title: '현재 위치',
        roadAddress: 'GPS 좌표 ($coordLabel)',
        coord: coord,
        sourceLabel: 'GPS 좌표',
      ),
      suggestions: suggestions,
    );
  }

  ResolvedPlaceSuggestion _fromPoi(KoreaPoiEntry poi, {GeoCoord? near}) {
    final dist = near?.distanceKmTo(poi.coord);
    return ResolvedPlaceSuggestion(
      title: poi.name,
      roadAddress: poi.roadAddress,
      coord: poi.coord,
      sourceLabel: '오프라인 POI',
      category: poi.category,
      isIndoor: poi.isIndoor,
      defaultTags: poi.defaultTags,
      detectedVehicleHint: poi.detectedVehicleHint,
      distanceKm: dist,
    );
  }

  Future<List<ResolvedPlaceSuggestion>> _searchNominatim({
    required String query,
    String? regionCode,
    GeoCoord? near,
    int limit = 5,
  }) async {
    final client = httpClient;
    if (client == null) return const <ResolvedPlaceSuggestion>[];
    try {
      final countryCodes =
          RegionCatalog.isJapanRegionCode(regionCode) ? 'jp' : 'kr,jp';
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        <String, String>{
          'q': query,
          'format': 'jsonv2',
          'countrycodes': countryCodes,
          'accept-language': 'ko,ja',
          'limit': limit.toString(),
        },
      );
      final response = await client
          .get(uri, headers: _nominatimHeaders)
          .timeout(networkTimeout);
      if (response.statusCode != 200) {
        return const <ResolvedPlaceSuggestion>[];
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! List<dynamic>) {
        return const <ResolvedPlaceSuggestion>[];
      }
      final results = <ResolvedPlaceSuggestion>[];
      for (final raw in decoded) {
        if (raw is! Map<String, dynamic>) continue;
        final lat = double.tryParse(raw['lat']?.toString() ?? '');
        final lng = double.tryParse(raw['lon']?.toString() ?? '');
        final displayName = raw['display_name']?.toString().trim();
        if (lat == null || lng == null || displayName == null) continue;
        final coord = GeoCoord(lat: lat, lng: lng);
        final shortName = raw['name']?.toString().trim();
        results.add(
          ResolvedPlaceSuggestion(
            title: (shortName != null && shortName.isNotEmpty)
                ? shortName
                : displayName.split(',').first.trim(),
            roadAddress: displayName,
            coord: coord,
            sourceLabel: '온라인 주소 검색',
            distanceKm: near?.distanceKmTo(coord),
          ),
        );
      }
      return results;
    } catch (_) {
      return const <ResolvedPlaceSuggestion>[];
    }
  }

  Future<ResolvedPlaceSuggestion?> _reverseGeocodeNominatim(
    GeoCoord coord,
  ) async {
    final client = httpClient;
    if (client == null) return null;
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        <String, String>{
          'lat': coord.lat.toString(),
          'lon': coord.lng.toString(),
          'format': 'jsonv2',
          'accept-language': 'ko',
        },
      );
      final response = await client
          .get(uri, headers: _nominatimHeaders)
          .timeout(networkTimeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final displayName = decoded['display_name']?.toString().trim();
      if (displayName == null || displayName.isEmpty) return null;
      final shortName = decoded['name']?.toString().trim();
      return ResolvedPlaceSuggestion(
        title: (shortName != null && shortName.isNotEmpty)
            ? shortName
            : '현재 위치',
        roadAddress: displayName,
        coord: coord,
        sourceLabel: '현재 위치 (온라인 주소 변환)',
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<ResolvedPlaceSuggestion>> _searchKakaoLocal({
    required String query,
    GeoCoord? near,
    int limit = 6,
  }) async {
    final client = httpClient;
    final key = _kakaoKey;
    if (client == null || key.isEmpty) return const <ResolvedPlaceSuggestion>[];
    try {
      final uri = Uri.https(
        'dapi.kakao.com',
        '/v2/local/search/keyword.json',
        <String, String>{
          'query': query,
          'size': limit.clamp(1, 15).toString(),
        },
      );
      final response = await client
          .get(uri, headers: <String, String>{'Authorization': 'KakaoAK $key'})
          .timeout(networkTimeout);
      if (response.statusCode != 200) return const <ResolvedPlaceSuggestion>[];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const <ResolvedPlaceSuggestion>[];
      final docs = decoded['documents'];
      if (docs is! List<dynamic>) return const <ResolvedPlaceSuggestion>[];

      final results = <ResolvedPlaceSuggestion>[];
      for (final raw in docs) {
        if (raw is! Map<String, dynamic>) continue;
        final name = raw['place_name']?.toString().trim() ?? '';
        final road = raw['road_address_name']?.toString().trim() ?? '';
        final jibun = raw['address_name']?.toString().trim() ?? '';
        final lat = double.tryParse(raw['y']?.toString() ?? '');
        final lng = double.tryParse(raw['x']?.toString() ?? '');
        if (name.isEmpty || lat == null || lng == null) continue;
        final coord = GeoCoord(lat: lat, lng: lng);
        results.add(
          ResolvedPlaceSuggestion(
            title: name,
            roadAddress: road.isNotEmpty ? road : jibun,
            coord: coord,
            sourceLabel: '카카오 로컬 검색',
            distanceKm: near?.distanceKmTo(coord),
          ),
        );
      }
      return results;
    } catch (_) {
      return const <ResolvedPlaceSuggestion>[];
    }
  }

  Future<ResolvedPlaceSuggestion?> _reverseGeocodeKakao(GeoCoord coord) async {
    final client = httpClient;
    final key = _kakaoKey;
    if (client == null || key.isEmpty) return null;
    try {
      final uri = Uri.https(
        'dapi.kakao.com',
        '/v2/local/geo/coord2address.json',
        <String, String>{
          'x': coord.lng.toString(),
          'y': coord.lat.toString(),
        },
      );
      final response = await client
          .get(uri, headers: <String, String>{'Authorization': 'KakaoAK $key'})
          .timeout(networkTimeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final docs = decoded['documents'];
      if (docs is! List<dynamic> || docs.isEmpty) return null;
      final first = docs.first;
      if (first is! Map<String, dynamic>) return null;
      final road = first['road_address'] is Map<String, dynamic>
          ? (first['road_address'] as Map<String, dynamic>)
          : null;
      final addr = first['address'] is Map<String, dynamic>
          ? (first['address'] as Map<String, dynamic>)
          : null;
      final roadName = road?['address_name']?.toString().trim() ?? '';
      final jibunName = addr?['address_name']?.toString().trim() ?? '';
      final resolvedAddr = roadName.isNotEmpty ? roadName : jibunName;
      if (resolvedAddr.isEmpty) return null;
      final buildingName = road?['building_name']?.toString().trim() ?? '';
      return ResolvedPlaceSuggestion(
        title: buildingName.isNotEmpty ? buildingName : '현재 위치',
        roadAddress: resolvedAddr,
        coord: coord,
        sourceLabel: '현재 위치 (카카오 주소 변환)',
      );
    } catch (_) {
      return null;
    }
  }
}
