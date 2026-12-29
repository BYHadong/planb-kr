import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/place_candidate.dart';
import '../../domain/repositories/service_contracts.dart';
import '../demo/demo_trips_data.dart';

/// Korea Tourism Organization (TourAPI) place candidate service with offline fallback.
class TourApiPlaceService implements PlaceCandidateService {
  TourApiPlaceService({
    this.httpClient,
    this.serviceKey,
  });

  final http.Client? httpClient;
  final String? serviceKey;

  @override
  Future<List<PlaceCandidate>> fetchCandidates({
    required String regionCode,
  }) async {
    final normalized = regionCode.toUpperCase();

    if (httpClient != null &&
        serviceKey != null &&
        serviceKey!.trim().isNotEmpty) {
      try {
        final areaCode = normalized == 'GANGNEUNG' ? '32' : '39';
        final uri = Uri.https(
          'apis.data.go.kr',
          '/B551011/KorService1/areaBasedList1',
          <String, String>{
            'serviceKey': serviceKey!.trim(),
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
        // Fall through cleanly to offline curated regional dataset.
      }
    }

    return DemoTripsData.placeCandidatesForRegion(normalized);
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
}
