import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/data/gmail/korea_gmail_reservation_parser.dart';
import 'package:plan_b_trip/data/location/hybrid_korea_address_resolver_service.dart';
import 'package:plan_b_trip/data/navigation/korea_navigation_launcher.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/repositories/service_contracts.dart';
import 'package:plan_b_trip/domain/services/address_smart_parser.dart';
import 'package:plan_b_trip/domain/services/korea_poi_directory.dart';

class _StubLocationService implements DeviceLocationService {
  _StubLocationService(this.result);
  final DeviceLocationResult result;

  @override
  Future<DeviceLocationResult> getCurrentPosition() async => result;
}

void main() {
  group('KoreaPoiDirectory', () {
    test('contains 60+ unique curated Korean POI entries', () {
      expect(KoreaPoiDirectory.entries.length, greaterThanOrEqualTo(60));
      final ids = KoreaPoiDirectory.entries.map((e) => e.id).toSet();
      expect(ids.length, KoreaPoiDirectory.entries.length);
    });

    test('auto-resolves major rental-car companies and branches', () {
      expect(
        KoreaPoiDirectory.matchBestFromText('쏘카 제주')?.name,
        '쏘카 제주공항 스테이션',
      );
      expect(
        KoreaPoiDirectory.matchBestFromText('롯데렌터카 제주')?.name,
        '롯데렌터카 제주오토하우스',
      );
      expect(
        KoreaPoiDirectory.matchBestFromText('SK렌터카 강릉')?.name,
        'SK렌터카 강릉지점',
      );
      expect(
        KoreaPoiDirectory.matchBestFromText('제주스타렌터카')?.name,
        '제주스타렌터카 본사',
      );
      expect(KoreaPoiDirectory.matchBestFromText('!'), isNull);
      expect(KoreaPoiDirectory.matchBestFromText('   '), isNull);
    });
  });

  group('AddressSmartParser', () {
    test('strips noisy SMS/Kakao headers, URLs, phones and resolves POI', () {
      const noisy =
          '[웹발신] 주소: 제주특별자치도 제주시 공항로 2 (롯데렌터카 제주오토하우스) 문의 1588-1234 https://example.com/map';
      final parsed = AddressSmartParser.parse(noisy, regionCode: 'JEJU');
      expect(parsed.matchedPoi?.id, 'rental_lotte_jeju');
      expect(parsed.cleanAddress, contains('공항로 2'));
      expect(parsed.isVerifiedCoord, isTrue);
    });

    test('extracts @lat,lng decimal coords from pasted map URLs', () {
      const urlText =
          'https://maps.google.com/?q=제주+@33.4581,126.9425 성산일출봉';
      final parsed = AddressSmartParser.parse(urlText, regionCode: 'JEJU');
      expect(parsed.isVerifiedCoord, isTrue);
      expect(parsed.coord?.lat, closeTo(33.4581, 0.0001));
      expect(parsed.coord?.lng, closeTo(126.9425, 0.0001));
      expect(parsed.matchedPoi?.id, 'jeju_seongsan_ilchulbong');
    });

    test('extracts short road-name address cleanly', () {
      final parsed = AddressSmartParser.parse(
        '위치: 서귀포시 중문관광로72번길 75 체크인',
        regionCode: 'JEJU',
      );
      expect(parsed.cleanAddress, contains('중문관광로72번길 75'));
      expect(parsed.coord, isNotNull);
    });
  });

  group('KoreaGmailReservationParser upgrades', () {
    final parser = KoreaGmailReservationParser();

    test('auto-fills rental hub address for 롯데렌터카 ... 제주공항', () async {
      final draft = await parser.parseFreeformText(
        rawText: '롯데렌터카 예약번호 LR-2026-9901 2026-05-15 10:00 제주공항',
        existingEvents: const <TimelineEvent>[],
      );
      expect(draft, isNotNull);
      expect(draft!.category, EventCategory.carRental);
      expect(draft.address, contains('공항로 2'));
      expect(draft.coord.lat, closeTo(33.5042, 0.01));
    });

    test('parses short MM/DD HH:mm date-time and rejects invalid 02/31',
        () async {
      final valid = await parser.parseFreeformText(
        rawText: '렌터카 반납 10/18 17:00 제주공항',
        existingEvents: const <TimelineEvent>[],
      );
      expect(valid, isNotNull);
      expect(valid!.endTime.month, 10);
      expect(valid.endTime.day, 18);
      expect(valid.endTime.hour, 17);

      final invalid = await parser.parseFreeformText(
        rawText: '렌터카 반납 02/31 17:00 제주공항',
        existingEvents: const <TimelineEvent>[],
      );
      expect(invalid, isNull);
    });

    test('preserves R1-03 garbage input guards', () async {
      for (final garbage in <String>[
        '<script>alert(1)</script>',
        '가나다라마바사',
        '99999999',
        'hello world',
      ]) {
        final draft = await parser.parseFreeformText(
          rawText: garbage,
          existingEvents: const <TimelineEvent>[],
        );
        expect(draft, isNull, reason: 'Expected null for garbage: $garbage');
      }
    });
  });

  group('HybridKoreaAddressResolverService', () {
    test('resolves GPS ok position to nearby POI label', () async {
      final resolver = HybridKoreaAddressResolverService(
        locationService: _StubLocationService(
          const DeviceLocationResult(
            status: DeviceLocationStatus.ok,
            coord: GeoCoord(lat: 33.5071, lng: 126.4930),
          ),
        ),
      );
      final result = await resolver.resolveCurrentLocation(
        regionCode: 'JEJU',
        isOnline: false,
      );
      expect(result.status, DeviceLocationStatus.ok);
      expect(result.usedFallbackAnchor, isFalse);
      expect(result.resolved?.title, contains('제주'));
      expect(result.suggestions, isNotEmpty);
    });

    test('handles all 4 GPS failure statuses with graceful fallback', () async {
      for (final status in <DeviceLocationStatus>[
        DeviceLocationStatus.permissionDenied,
        DeviceLocationStatus.serviceDisabled,
        DeviceLocationStatus.timeout,
        DeviceLocationStatus.unsupported,
      ]) {
        final resolver = HybridKoreaAddressResolverService(
          locationService: _StubLocationService(
            DeviceLocationResult(
              status: status,
              messageKo: '안내: ${status.name}',
            ),
          ),
        );
        final result = await resolver.resolveCurrentLocation(
          regionCode: 'GANGNEUNG',
          isOnline: false,
        );
        expect(result.status, status);
        expect(result.usedFallbackAnchor, isTrue);
        expect(result.suggestions, isNotEmpty);
        expect(result.noticeMessageKo, isNotNull);
      }
    });
  });

  group('KoreaNavigationLauncher search URIs', () {
    final launcher = KoreaNavigationLauncher();
    const coord = GeoCoord(lat: 33.4996, lng: 126.5312);

    test('builds search URIs when preferQuerySearch is true', () {
      final kakao = launcher.buildNavigationUri(
        appType: NavAppType.kakaoNavi,
        destination: coord,
        destinationName: '협재해수욕장',
        preferQuerySearch: true,
        searchQuery: '제주 협재해수욕장',
      );
      expect(kakao.scheme, 'kakaomap');
      expect(kakao.host, 'search');
      expect(kakao.queryParameters['q'], '제주 협재해수욕장');

      final tmap = launcher.buildNavigationUri(
        appType: NavAppType.tmap,
        destination: coord,
        destinationName: '협재해수욕장',
        preferQuerySearch: true,
        searchQuery: '제주 협재해수욕장',
      );
      expect(tmap.scheme, 'tmap');
      expect(tmap.host, 'search');
      expect(tmap.queryParameters['name'], '제주 협재해수욕장');

      final naver = launcher.buildNavigationUri(
        appType: NavAppType.naverMap,
        destination: coord,
        destinationName: '협재해수욕장',
        preferQuerySearch: true,
        searchQuery: '제주 협재해수욕장',
      );
      expect(naver.scheme, 'nmap');
      expect(naver.host, 'search');
      expect(naver.queryParameters['query'], '제주 협재해수욕장');

      final webKakao = launcher.buildWebFallbackUri(
        appType: NavAppType.kakaoNavi,
        destination: coord,
        destinationName: '협재해수욕장',
        preferQuerySearch: true,
        searchQuery: '제주 협재해수욕장',
      );
      expect(webKakao.toString(), contains('https://map.kakao.com/link/search/'));

      final webNaver = launcher.buildWebFallbackUri(
        appType: NavAppType.naverMap,
        destination: coord,
        destinationName: '협재해수욕장',
        preferQuerySearch: true,
        searchQuery: '제주 협재해수욕장',
      );
      expect(webNaver.toString(), contains('https://map.naver.com/p/search/'));
    });

    test('serializes isApproximateLocation only when true', () {
      final base = TimelineEvent(
        id: 't1',
        dayIndex: 0,
        title: '테스트',
        subtitle: '',
        category: EventCategory.attraction,
        startTime: DateTime(2026, 5, 15, 10),
        endTime: DateTime(2026, 5, 15, 11),
        coord: coord,
        address: '제주시',
        isLocked: false,
        isIndoor: false,
      );
      expect(base.toJson().containsKey('isApproximateLocation'), isFalse);
      final approx = base.copyWith(isApproximateLocation: true);
      expect(approx.toJson()['isApproximateLocation'], isTrue);
      expect(
        TimelineEvent.fromJson(approx.toJson()).isApproximateLocation,
        isTrue,
      );
    });
  });
}
