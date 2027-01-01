import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/demo/japan_kyushu_seed_data.dart';
import 'package:plan_b_trip/data/google_maps/google_maps_list_import_service.dart';
import 'package:plan_b_trip/data/location/hybrid_korea_address_resolver_service.dart';
import 'package:plan_b_trip/data/public_data/kma_weather_service.dart';
import 'package:plan_b_trip/data/storage/offline_sync_service_impl.dart';
import 'package:plan_b_trip/data/storage/shared_prefs_api_config_storage.dart';
import 'package:plan_b_trip/data/storage/shared_prefs_timeline_storage.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/public_api_config.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:plan_b_trip/domain/repositories/service_contracts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedLocationService implements DeviceLocationService {
  const _FixedLocationService(this.coord);
  final GeoCoord coord;

  @override
  Future<DeviceLocationResult> getCurrentPosition() async {
    return DeviceLocationResult(
      status: DeviceLocationStatus.ok,
      coord: coord,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('KmaWeatherService live KR keyless Open-Meteo & KMA priority', () {
    test('uses Open-Meteo Asia/Seoul when dataGoKrServiceKey is empty', () async {
      Uri? capturedUri;
      final client = MockClient((req) async {
        capturedUri = req.url;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'current': <String, dynamic>{
              'temperature_2m': 18.5,
              'precipitation': 0.0,
              'weather_code': 1,
            },
            'hourly': <String, dynamic>{
              'precipitation_probability': <int>[20],
            },
          }),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final svc = KmaWeatherService(
        httpClient: client,
        enableLiveKeylessWeather: true,
        apiConfigGetter: () => const PublicApiConfig(),
      );
      final w = await svc.fetchCurrentWeather(
        regionCode: 'JEJU',
        forceRainSimulation: false,
      );
      expect(capturedUri?.host, 'api.open-meteo.com');
      expect(capturedUri?.queryParameters['timezone'], 'Asia/Seoul');
      expect(w.condition, WeatherCondition.sunny);
      expect(w.tempCelsius, 18.5);
    });

    test('prefers official KMA API when dataGoKrServiceKey is set', () async {
      Uri? capturedUri;
      final client = MockClient((req) async {
        capturedUri = req.url;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'response': <String, dynamic>{
              'body': <String, dynamic>{
                'items': <String, dynamic>{
                  'item': <dynamic>[
                    <String, dynamic>{'category': 'T1H', 'obsrValue': '21.3'},
                    <String, dynamic>{'category': 'PTY', 'obsrValue': '1'},
                  ],
                },
              },
            },
          }),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final svc = KmaWeatherService(
        httpClient: client,
        enableLiveKeylessWeather: true,
        apiConfigGetter: () =>
            const PublicApiConfig(dataGoKrServiceKey: 'TEST_KEY'),
      );
      final w = await svc.fetchCurrentWeather(
        regionCode: 'GANGNEUNG',
        forceRainSimulation: false,
      );
      expect(capturedUri?.host, 'apis.data.go.kr');
      expect(w.condition, WeatherCondition.rain);
      expect(w.tempCelsius, 21.3);
    });
  });

  group('HybridKoreaAddressResolverService Kakao Local & fallback', () {
    test('uses Kakao Local keyword search and coord2address when key set', () async {
      final client = MockClient((req) async {
        if (req.url.path.contains('keyword.json')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'documents': <dynamic>[
                <String, dynamic>{
                  'place_name': '카카오 테스트 카페',
                  'road_address_name': '제주특별자치도 제주시 애월읍 애월로 1',
                  'y': '33.4628',
                  'x': '126.3292',
                },
              ],
            }),
            200,
            headers: const <String, String>{
              'content-type': 'application/json; charset=utf-8',
            },
          );
        }
        if (req.url.path.contains('coord2address.json')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'documents': <dynamic>[
                <String, dynamic>{
                  'road_address': <String, dynamic>{
                    'address_name': '제주특별자치도 제주시 공항로 2',
                    'building_name': '제주국제공항',
                  },
                },
              ],
            }),
            200,
            headers: const <String, String>{
              'content-type': 'application/json; charset=utf-8',
            },
          );
        }
        return http.Response('[]', 200);
      });

      final resolver = HybridKoreaAddressResolverService(
        locationService:
            const _FixedLocationService(GeoCoord(lat: 33.5070, lng: 126.4929)),
        httpClient: client,
        apiConfigGetter: () =>
            const PublicApiConfig(kakaoRestApiKey: 'KAKAO_KEY'),
      );

      final search = await resolver.searchSuggestions(
        query: '카카오 테스트',
        regionCode: 'JEJU',
        isOnline: true,
      );
      expect(search.any((s) => s.title == '카카오 테스트 카페'), isTrue);

      final gps = await resolver.resolveCurrentLocation(
        regionCode: 'JEJU',
        isOnline: true,
      );
      expect(gps.resolved?.title, '제주국제공항');
      expect(gps.resolved?.sourceLabel, contains('카카오'));
    });

    test('falls back cleanly to Nominatim when Kakao returns 401', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'dapi.kakao.com') {
          return http.Response('unauthorized', 401);
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'name': '노미나팀 위치',
            'display_name': '제주특별자치도 제주시 노미나팀길 1',
          }),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final resolver = HybridKoreaAddressResolverService(
        locationService:
            const _FixedLocationService(GeoCoord(lat: 33.5070, lng: 126.4929)),
        httpClient: client,
        apiConfigGetter: () =>
            const PublicApiConfig(kakaoRestApiKey: 'BAD_KEY'),
      );

      final gps = await resolver.resolveCurrentLocation(
        regionCode: 'JEJU',
        isOnline: true,
      );
      expect(gps.resolved?.title, '노미나팀 위치');
      expect(gps.resolved?.sourceLabel, contains('온라인 주소 변환'));
    });
  });

  group('GoogleMapsListImportServiceImpl interactive selection & TripController v7', () {
    test('builds custom subset Plan A with shifted dates and preserves savedPoolPlaces', () {
      final svc = GoogleMapsListImportServiceImpl();
      final basePreview = JapanKyushuSeedData.buildPreview();
      final customPreview = basePreview.copyWith(
        selectedIndices: <int>{0, 1, 2, 30, 33}, // rental, stay, 3 spots
        customStartDate: DateTime(2027, 2, 12),
        customTotalDays: 3,
      );

      final built = svc.buildPlanFromSelection(preview: customPreview);
      expect(built.startDate, DateTime(2027, 2, 12));
      expect(built.totalDays, 3);
      expect(built.endDate, DateTime(2027, 2, 14));
      expect(built.savedPoolPlaces, hasLength(34));
      expect(built.events.any((e) => e.isLocked && e.category == EventCategory.carRental), isTrue);
      expect(built.events.any((e) => e.isLocked && e.category == EventCategory.accommodation), isTrue);

      // JSON round-trip preserves savedPoolPlaces.
      final roundTrip = TripPlan.fromJson(built.toJson());
      expect(roundTrip.savedPoolPlaces, hasLength(34));
    });

    test('controller persists apiConfig, shifts dates on updateTripMetadataById, and adds pool place', () async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: <Override>[
          weatherServiceProvider.overrideWithValue(KmaWeatherService()),
          timelineStorageServiceProvider
              .overrideWithValue(SharedPrefsTimelineStorage(prefs: prefs)),
          offlineSyncServiceProvider
              .overrideWithValue(OfflineSyncServiceImpl(prefs: prefs)),
          apiConfigStorageServiceProvider
              .overrideWithValue(SharedPrefsApiConfigStorage(prefs: prefs)),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(tripControllerProvider.notifier);
      await ctrl.initialize(
        fallbackTrip: DemoTripsData.jejuTrip(),
        fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
      );

      // Save API config and verify persistence.
      await ctrl.updatePublicApiConfig(
        const PublicApiConfig(
          dataGoKrServiceKey: 'MY_DATA_KEY',
          kakaoRestApiKey: 'MY_KAKAO_KEY',
        ),
      );
      final reloaded =
          await SharedPrefsApiConfigStorage(prefs: prefs).loadApiConfig();
      expect(reloaded.dataGoKrServiceKey, 'MY_DATA_KEY');
      expect(reloaded.kakaoRestApiKey, 'MY_KAKAO_KEY');

      // Shift active trip dates by +5 days.
      final beforeStart =
          container.read(tripControllerProvider).activeTrip!.events.first.startTime;
      final shifted = await ctrl.updateTripMetadataById(
        DemoTripsData.jejuTrip().tripId,
        title: '제주 수정된 일정',
        startDate: DateTime(2026, 5, 20),
        totalDays: 3,
      );
      expect(shifted, isTrue);
      final updatedTrip = container.read(tripControllerProvider).activeTrip!;
      expect(updatedTrip.title, '제주 수정된 일정');
      expect(updatedTrip.totalDays, 3);
      expect(
        updatedTrip.events.first.startTime.difference(beforeStart).inDays,
        5,
      );

      // Add saved pool place onto Day 0.
      final beforeEvents = updatedTrip.events.length;
      await ctrl.addSavedPoolPlaceToTimeline(
        JapanKyushuSeedData.savedPlaces.first,
        dayIndex: 0,
      );
      expect(
        container.read(tripControllerProvider).activeTrip!.events.length,
        beforeEvents + 1,
      );
    });
  });
}
