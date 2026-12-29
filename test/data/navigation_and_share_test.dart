import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/data/navigation/korea_navigation_launcher.dart';
import 'package:plan_b_trip/data/share/gzip_share_snapshot_codec.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/parking_candidate.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';

void main() {
  const dest = GeoCoord(lat: 33.3943, lng: 126.2397);
  const name = '협재 해수욕장 주차장';

  group('KoreaNavigationLauncher', () {
    test('builds properly encoded URIs for KakaoNavi, Tmap, and Naver Map', () {
      final launcher = KoreaNavigationLauncher();

      final kakaoUri = launcher.buildNavigationUri(
        appType: NavAppType.kakaoNavi,
        destination: dest,
        destinationName: name,
      );
      expect(kakaoUri.scheme, 'kakaonavi');
      expect(kakaoUri.host, 'navigate');
      expect(kakaoUri.queryParameters['name'], name);
      expect(kakaoUri.queryParameters['x'], dest.lng.toString());
      expect(kakaoUri.queryParameters['y'], dest.lat.toString());
      expect(kakaoUri.queryParameters['coord_type'], 'wgs84');

      final tmapUri = launcher.buildNavigationUri(
        appType: NavAppType.tmap,
        destination: dest,
        destinationName: name,
      );
      expect(tmapUri.scheme, 'tmap');
      expect(tmapUri.host, 'route');
      expect(tmapUri.queryParameters['goalname'], name);
      expect(tmapUri.queryParameters['goalx'], dest.lng.toString());
      expect(tmapUri.queryParameters['goaly'], dest.lat.toString());

      final naverUri = launcher.buildNavigationUri(
        appType: NavAppType.naverMap,
        destination: dest,
        destinationName: name,
      );
      expect(naverUri.scheme, 'nmap');
      expect(naverUri.host, 'route');
      expect(naverUri.path, '/car');
      expect(naverUri.queryParameters['dlat'], dest.lat.toString());
      expect(naverUri.queryParameters['dlng'], dest.lng.toString());
      expect(naverUri.queryParameters['dname'], name);
      expect(naverUri.queryParameters['appname'], 'kr.planb.plan_b_trip');
    });

    test('rejects NaN or out-of-range coordinates', () {
      final launcher = KoreaNavigationLauncher();
      expect(
        () => launcher.buildNavigationUri(
          appType: NavAppType.kakaoNavi,
          destination: const GeoCoord(lat: double.nan, lng: 126.5),
          destinationName: '잘못된 좌표',
        ),
        throwsArgumentError,
      );
      expect(
        () => launcher.buildNavigationUri(
          appType: NavAppType.tmap,
          destination: const GeoCoord(lat: 95.0, lng: 126.5),
          destinationName: '범위 초과',
        ),
        throwsArgumentError,
      );
    });

    test('falls back to HTTPS web map URL when native launch fails', () async {
      final attemptedUris = <Uri>[];
      final launcher = KoreaNavigationLauncher(
        launchHandler: (uri) async {
          attemptedUris.add(uri);
          return uri.scheme == 'https';
        },
      );

      final launched = await launcher.launchNavigation(
        appType: NavAppType.naverMap,
        destination: dest,
        destinationName: name,
      );

      expect(launched, isTrue);
      expect(attemptedUris.length, 2);
      expect(attemptedUris.first.scheme, 'nmap');
      expect(attemptedUris.last.scheme, 'https');
      expect(attemptedUris.last.host, 'map.naver.com');
    });
  });

  group('GzipShareSnapshotCodec', () {
    test('encodes and decodes TripPlan losslessly with GZip + base64Url', () {
      const codec = GzipShareSnapshotCodec();
      final day = DateTime(2026, 7, 15);
      final trip = TripPlan(
        tripId: 'trip_share_001',
        title: '강릉 당일치기 드라이브',
        regionCode: 'gangneung',
        startDate: day,
        totalDays: 1,
        vehicleClass: VehicleSizeClass.compact,
        searchRadiusKm: 4.5,
        events: <TimelineEvent>[
          TimelineEvent(
            id: 'evt_lock_hotel',
            dayIndex: 0,
            title: '세인트존스 호텔 체크인',
            subtitle: '확정 예약',
            category: EventCategory.accommodation,
            startTime: DateTime(2026, 7, 15, 15, 0),
            endTime: DateTime(2026, 7, 15, 16, 0),
            coord: const GeoCoord(lat: 37.7915, lng: 128.9182),
            address: '강원 강릉시 창해로 307',
            isLocked: true,
            isIndoor: true,
            source: ReservationSource.gmailAccommodation,
            attachedParking: const ParkingCandidate(
              id: 'park_sj',
              name: '강문 공영주차장',
              isPublic: true,
              address: '강원 강릉시 강문동',
              coord: GeoCoord(lat: 37.7921, lng: 128.9175),
              feeSummary: '최초 30분 무료',
              supportedVehicles: VehicleSizeClass.values,
              walkingMetersToTarget: 220,
              walkingMinutesToTarget: 3,
            ),
          ),
        ],
        updatedAt: day,
      );

      final token = codec.encodeTrip(trip);
      expect(token, isNotEmpty);
      expect(token.contains('+'), isFalse);
      expect(token.contains('/'), isFalse);

      final decoded = codec.decodeTrip(token);
      expect(decoded.tripId, trip.tripId);
      expect(decoded.title, trip.title);
      expect(decoded.vehicleClass, VehicleSizeClass.compact);
      expect(decoded.searchRadiusKm, 4.5);
      expect(decoded.events.length, 1);
      expect(decoded.events.first.isLocked, isTrue);
      expect(decoded.events.first.attachedParking?.name, '강문 공영주차장');
    });

    test('throws FormatException on empty or corrupted tokens', () {
      const codec = GzipShareSnapshotCodec();
      expect(() => codec.decodeTrip('   '), throwsFormatException);
      expect(() => codec.decodeTrip('not-a-valid-gzip-token'), throwsFormatException);
    });
  });
}
