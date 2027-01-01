import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/demo/japan_kyushu_seed_data.dart';
import 'package:plan_b_trip/data/google_maps/google_maps_list_import_service.dart';
import 'package:plan_b_trip/data/navigation/korea_navigation_launcher.dart';
import 'package:plan_b_trip/data/public_data/kma_weather_service.dart';
import 'package:plan_b_trip/data/public_data/public_parking_service.dart';
import 'package:plan_b_trip/data/public_data/tour_api_place_service.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/services/address_smart_parser.dart';
import 'package:plan_b_trip/domain/services/korea_poi_directory.dart';
import 'package:plan_b_trip/domain/services/region_catalog.dart';

void main() {
  group('RegionCatalog & Japan seed integrity', () {
    test('detects Japan region codes and coordinates accurately', () {
      expect(RegionCatalog.isJapanRegionCode('KYUSHU'), isTrue);
      expect(RegionCatalog.isJapanRegionCode('JP_NAGASAKI'), isTrue);
      expect(RegionCatalog.isJapanRegionCode('JEJU'), isFalse);
      expect(
        RegionCatalog.isJapanCoord(const GeoCoord(lat: 33.5902, lng: 130.4017)),
        isTrue,
      );
      expect(
        RegionCatalog.isJapanCoord(const GeoCoord(lat: 33.4996, lng: 126.5312)),
        isFalse,
      );
      expect(RegionCatalog.jmaBosaiOfficeCode('NAGASAKI'), '420000');
      expect(RegionCatalog.jmaBosaiOfficeCode('SAGA'), '410000');
      expect(RegionCatalog.jmaBosaiOfficeCode('KYUSHU'), '400000');
    });

    test('JapanKyushuSeedData has 34 saved places and non-overlapping 4-day Plan A', () {
      expect(JapanKyushuSeedData.savedPlaces, hasLength(34));
      expect(JapanKyushuSeedData.kyushuPlaceCandidates.length, greaterThanOrEqualTo(18));
      expect(JapanKyushuSeedData.kyushuParkingCandidates.length, greaterThanOrEqualTo(14));
      expect(DemoTripsData.defaultArchivedTrips().any((t) => t.regionCode == 'KYUSHU'), isTrue);

      final trip = JapanKyushuSeedData.kyushuTrip();
      expect(trip.totalDays, 4);
      expect(trip.regionCode, 'KYUSHU');
      for (var d = 0; d < trip.totalDays; d++) {
        final events = trip.eventsForDay(d);
        expect(events, isNotEmpty);
        for (var i = 0; i < events.length - 1; i++) {
          expect(
            events[i].endTime.isBefore(events[i + 1].startTime) ||
                events[i].endTime.isAtSameMomentAs(events[i + 1].startTime),
            isTrue,
            reason: 'Overlap on day $d between ${events[i].title} and ${events[i + 1].title}',
          );
        }
      }
    });

    test('KoreaPoiDirectory & AddressSmartParser resolve Japanese addresses', () {
      final parsed = AddressSmartParser.parse(
        '福岡県福岡市博多区青木739 福岡空港国際線 토요타렌터카',
        regionCode: 'KYUSHU',
      );
      expect(parsed.matchedPoi?.id, 'jp_toyota_fuk_intl');
      expect(parsed.isVerifiedCoord, isTrue);
      expect(
        KoreaPoiDirectory.search('우레시노', regionCode: 'KYUSHU'),
        isNotEmpty,
      );
    });
  });

  group('GoogleMapsListImportServiceImpl', () {
    test('parses mocked HTML + )]}\' JSON and ignores raw[17] PII', () async {
      final mockPayload = jsonEncode(<dynamic>[
        <dynamic>[
          null,
          null,
          null,
          null,
          '테스트 규슈 리스트',
          null,
          null,
          null,
          <dynamic>[
            <dynamic>[
              null,
              <dynamic>[
                null,
                null,
                '福岡県福岡市博多区青木739',
                null,
                '福岡県福岡市博多区青木739',
                <dynamic>[null, null, 33.5815, 130.4436],
              ],
              '토요타렌터카 후쿠오카공항',
              '픽업 지점',
              null, null, null, null, null, null,
              null, null, null, null, null, null, null,
              'SECRET_AUTHOR_PII_NAME',
            ],
            <dynamic>[
              null,
              <dynamic>[
                null,
                null,
                '長崎県長崎市稲佐町364',
                null,
                '長崎県長崎市稲佐町364',
                <dynamic>[null, null, 32.7526, 129.8495],
              ],
              '이나사산 전망대',
              '야경',
            ],
            <dynamic>[
              null,
              <dynamic>[
                null,
                null,
                '長崎県長崎市稲佐町364',
                null,
                '長崎県長崎市稲佐町364',
                <dynamic>[null, null, 32.7532, 129.8494],
              ],
              '이나사야마 산정주차장',
              '주차',
            ],
          ],
        ],
      ]);

      final client = MockClient((req) async {
        if (req.url.path.contains('getlist')) {
          return http.Response(
            ")]}'\n$mockPayload",
            200,
            headers: const <String, String>{
              'content-type': 'application/json; charset=utf-8',
            },
          );
        }
        return http.Response(
          '<script>var x="/maps/preview/entitylist/getlist?authuser=0&id=TEST123";</script>',
          200,
          headers: const <String, String>{
            'content-type': 'text/html; charset=utf-8',
          },
        );
      });

      final service = GoogleMapsListImportServiceImpl(httpClient: client);
      final preview = await service.parseSharedList(
        sharedUrlOrText: 'https://maps.app.goo.gl/TEST123',
        isOnline: true,
      );

      expect(preview.title, '테스트 규슈 리스트');
      expect(preview.items, hasLength(3));
      expect(preview.usedOfflineSeedFallback, isFalse);
      // Author PII never leaks into preview or TripPlan.
      expect(jsonEncode(preview.draftPlan.toJson()), isNot(contains('SECRET_AUTHOR_PII_NAME')));
      // Rental hub marked LOCK, parking attached to viewpoint.
      expect(preview.draftPlan.events.first.isLocked, isTrue);
      final obs = preview.draftPlan.events.firstWhere((e) => e.title == '이나사산 전망대');
      expect(obs.attachedParking?.name, '이나사야마 산정주차장');
    });

    test('falls back to 34-item offline Kyushu seed for known shared link', () async {
      final service = GoogleMapsListImportServiceImpl();
      final preview = await service.parseSharedList(
        sharedUrlOrText: 'https://maps.app.goo.gl/nnkqYwTzZxi4S4616',
        isOnline: false,
      );
      expect(preview.usedOfflineSeedFallback, isTrue);
      expect(preview.items, hasLength(34));
      expect(preview.title, '2027년 2월 일본 여행');
    });
  });

  group('Japan keyless public APIs (Open-Meteo, JMA Bosai, Overpass)', () {
    test('KmaWeatherService parses Open-Meteo and falls back to JMA Bosai', () async {
      final openMeteoClient = MockClient((req) async {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'current': <String, dynamic>{
              'temperature_2m': 9.4,
              'precipitation': 1.8,
              'weather_code': 61,
            },
            'hourly': <String, dynamic>{
              'precipitation_probability': <int>[80],
            },
          }),
          200,
        );
      });
      final meteoSvc = KmaWeatherService(
        httpClient: openMeteoClient,
        enableLiveJapanWeather: true,
      );
      final w1 = await meteoSvc.fetchCurrentWeather(
        regionCode: 'KYUSHU',
        forceRainSimulation: false,
      );
      expect(w1.condition, WeatherCondition.rain);
      expect(w1.precipitationProb, 80);

      final jmaClient = MockClient((req) async {
        if (req.url.host.contains('open-meteo')) {
          return http.Response('err', 500);
        }
        return http.Response(
          jsonEncode(<dynamic>[
            <String, dynamic>{
              'timeSeries': <dynamic>[
                <String, dynamic>{
                  'areas': <dynamic>[
                    <String, dynamic>{
                      'weathers': <String>['くもり 時々 雨'],
                    },
                  ],
                },
              ],
            },
          ]),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });
      final jmaSvc = KmaWeatherService(
        httpClient: jmaClient,
        enableLiveJapanWeather: true,
      );
      final w2 = await jmaSvc.fetchCurrentWeather(
        regionCode: 'NAGASAKI',
        forceRainSimulation: false,
      );
      expect(w2.condition, WeatherCondition.rain);
    });

    test('PublicParkingService filters Overpass maxheight=1.55 for SUV', () async {
      final overpassClient = MockClient((req) async {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'elements': <dynamic>[
              <String, dynamic>{
                'id': 101,
                'lat': 33.5900,
                'lon': 130.4085,
                'tags': <String, dynamic>{
                  'name': '낮은 기계식 코인주차',
                  'fee': 'yes',
                  'maxheight': '1.55',
                },
              },
              <String, dynamic>{
                'id': 102,
                'lat': 33.5901,
                'lon': 130.4086,
                'tags': <String, dynamic>{
                  'name': '평면 오픈 주차장',
                  'fee': 'no',
                },
              },
            ],
          }),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final service = PublicParkingService(httpClient: overpassClient);
      final suvResults = await service.fetchParkingsNear(
        targetCoord: const GeoCoord(lat: 33.5900, lng: 130.4085),
        vehicleClass: VehicleSizeClass.suvLarge,
      );
      expect(suvResults.any((p) => p.name == '낮은 기계식 코인주차'), isFalse);
      expect(suvResults.any((p) => p.name == '평면 오픈 주차장'), isTrue);

      final compactResults = await service.fetchParkingsNear(
        targetCoord: const GeoCoord(lat: 33.5900, lng: 130.4085),
        vehicleClass: VehicleSizeClass.compact,
      );
      expect(compactResults.any((p) => p.name == '낮은 기계식 코인주차'), isTrue);
    });

    test('TourApiPlaceService returns merged Kyushu seed + Overpass indoor POIs', () async {
      final client = MockClient((req) async {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'elements': <dynamic>[
              <String, dynamic>{
                'id': 202,
                'lat': 33.591,
                'lon': 130.409,
                'tags': <String, dynamic>{
                  'name:ko': '하카타 실내 카페 테스트',
                  'amenity': 'cafe',
                },
              },
            ],
          }),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });
      final service = TourApiPlaceService(httpClient: client);
      final places = await service.fetchCandidates(regionCode: 'KYUSHU');
      expect(places.length, greaterThan(18));
      expect(places.any((p) => p.name == '하카타 실내 카페 테스트'), isTrue);
    });
  });

  group('KoreaNavigationLauncher Japan navigation apps', () {
    final launcher = KoreaNavigationLauncher();
    const fuk = GeoCoord(lat: 33.5902, lng: 130.4017);

    test('builds coord & query-search URIs for Google Maps, Yahoo! CarNavi, Apple Maps', () {
      final gmDir = launcher.buildNavigationUri(
        appType: NavAppType.googleMaps,
        destination: fuk,
        destinationName: '하카타역',
      );
      expect(gmDir.host, 'www.google.com');
      expect(gmDir.path, '/maps/dir/');
      expect(gmDir.queryParameters['destination'], '33.5902,130.4017');

      final gmSearch = launcher.buildNavigationUri(
        appType: NavAppType.googleMaps,
        destination: fuk,
        destinationName: '하카타역',
        preferQuerySearch: true,
        searchQuery: '福岡 하카타역',
      );
      expect(gmSearch.path, '/maps/search/');
      expect(gmSearch.queryParameters['query'], '福岡 하카타역');

      final yahooDir = launcher.buildNavigationUri(
        appType: NavAppType.yahooCarNavi,
        destination: fuk,
        destinationName: '하카타역',
      );
      expect(yahooDir.scheme, 'yjcarnavi');
      expect(yahooDir.queryParameters['lat'], '33.5902');

      final yahooSearch = launcher.buildNavigationUri(
        appType: NavAppType.yahooCarNavi,
        destination: fuk,
        destinationName: '하카타역',
        preferQuerySearch: true,
        searchQuery: '福岡 하카타역',
      );
      expect(yahooSearch.scheme, 'yjcarnavi');
      expect(yahooSearch.queryParameters['q'], '福岡 하카타역');

      final appleDir = launcher.buildNavigationUri(
        appType: NavAppType.appleMaps,
        destination: fuk,
        destinationName: '하카타역',
      );
      expect(appleDir.host, 'maps.apple.com');
      expect(appleDir.queryParameters['daddr'], '33.5902,130.4017');

      final appleSearch = launcher.buildNavigationUri(
        appType: NavAppType.appleMaps,
        destination: fuk,
        destinationName: '하카타역',
        preferQuerySearch: true,
        searchQuery: '福岡 하카타역',
      );
      expect(appleSearch.queryParameters['q'], '福岡 하카타역');
    });
  });
}
