import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/data/gmail/korea_gmail_reservation_parser.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';

String _loadFixture(String filename) {
  return File('test/fixtures/gmail/$filename').readAsStringSync();
}

void main() {
  late KoreaGmailReservationParser parser;

  setUp(() {
    parser = KoreaGmailReservationParser();
  });

  group('KoreaGmailReservationParser - Stage 1 & Stage 2 fixtures', () {
    test('parses full accommodation & rental HTML fixtures via Stage 1 only',
        () async {
      final htmlSamples = <String>[
        _loadFixture('accommodation_jeju_stay.html'),
        _loadFixture('car_rental_jeju_socar.html'),
        _loadFixture('accommodation_gangneung_hotel.html'),
      ];

      final drafts = await parser.parseHtmlSamples(
        htmlSamples: htmlSamples,
        existingEvents: const <TimelineEvent>[],
      );

      expect(drafts, hasLength(3));

      final jejuStay = drafts[0];
      expect(jejuStay.category, EventCategory.accommodation);
      expect(jejuStay.source, ReservationSource.gmailAccommodation);
      expect(jejuStay.reservationCode, 'JEJU-STAY-2026-0001');
      expect(jejuStay.title, '제주 애월 오션뷰 스테이');
      expect(jejuStay.startTime, DateTime(2026, 5, 15, 15, 0));
      expect(jejuStay.endTime, DateTime(2026, 5, 16, 11, 0));
      expect(jejuStay.address, contains('애월해안로 274'));
      expect(jejuStay.coord.lat, closeTo(33.4628, 0.001));
      expect(jejuStay.coord.lng, closeTo(126.3292, 0.001));
      expect(jejuStay.usedLlmFallbackParser, isFalse);
      expect(jejuStay.isDuplicate, isFalse);
      // PII-free check: no raw unmasked phone/email in parsed output
      expect(jejuStay.title, isNot(contains('010-')));
      expect(jejuStay.address, isNot(contains('@')));

      final socar = drafts[1];
      expect(socar.category, EventCategory.carRental);
      expect(socar.source, ReservationSource.gmailCarRental);
      expect(socar.reservationCode, 'SC-JEJU-2026-0412');
      expect(socar.title, contains('쏘카 제주공항 스테이션'));
      expect(socar.detectedVehicleClass, VehicleSizeClass.suvLarge);
      expect(socar.startTime, DateTime(2026, 5, 15, 10, 30));
      expect(socar.endTime, DateTime(2026, 5, 16, 18, 0));
      expect(socar.usedLlmFallbackParser, isFalse);
      expect(socar.isDuplicate, isFalse);

      final gnHotel = drafts[2];
      expect(gnHotel.category, EventCategory.accommodation);
      expect(gnHotel.reservationCode, 'GN-HOTEL-2026-0891');
      expect(gnHotel.title, contains('강릉 경포 레이크 호텔'));
      expect(gnHotel.startTime, DateTime(2026, 6, 20, 15, 0));
      expect(gnHotel.endTime, DateTime(2026, 6, 21, 11, 0));
      expect(gnHotel.usedLlmFallbackParser, isFalse);
      expect(gnHotel.isDuplicate, isFalse);
    });

    test('triggers Stage 2 fallback on car_rental_missing_fields.html',
        () async {
      final partialHtml = _loadFixture('car_rental_missing_fields.html');

      final drafts = await parser.parseHtmlSamples(
        htmlSamples: <String>[partialHtml],
        existingEvents: const <TimelineEvent>[],
      );

      expect(drafts, hasLength(1));
      final draft = drafts.first;
      expect(draft.category, EventCategory.carRental);
      expect(draft.reservationCode, 'RC-PARTIAL-2026-0077');
      expect(draft.usedLlmFallbackParser, isTrue);
      expect(draft.endTime.isAfter(draft.startTime), isTrue);
      expect(draft.detectedVehicleClass, isNotNull);
      expect(draft.address, contains('공항서로 10'));
    });

    test('calls injected Stage 2 adapter when required fields are missing',
        () async {
      var adapterCalled = false;
      final customParser = KoreaGmailReservationParser(
        stage2FallbackAdapter: ({
          required plainText,
          required missingFields,
          required stage1,
        }) async {
          adapterCalled = true;
          expect(missingFields, contains('vehicleClass'));
          return Stage2FieldFallbackPatch(
            title: '커스텀 LLM 보완 렌터카',
            startTime: DateTime(2026, 5, 15, 9, 30),
            endTime: DateTime(2026, 5, 16, 17, 30),
            vehicleClass: VehicleSizeClass.compact,
          );
        },
      );

      final drafts = await customParser.parseHtmlSamples(
        htmlSamples: <String>[_loadFixture('car_rental_missing_fields.html')],
        existingEvents: const <TimelineEvent>[],
      );

      expect(adapterCalled, isTrue);
      expect(drafts.first.title, '커스텀 LLM 보완 렌터카');
      expect(drafts.first.detectedVehicleClass, VehicleSizeClass.compact);
      expect(drafts.first.usedLlmFallbackParser, isTrue);
    });
  });

  group('KoreaGmailReservationParser - Deduplication & Freeform', () {
    test('marks duplicate by exact reservationCode and by time+coord proximity',
        () async {
      final existing = <TimelineEvent>[
        TimelineEvent(
          id: 'ev_code_match',
          dayIndex: 0,
          title: '기존 숙소 예약',
          subtitle: '',
          category: EventCategory.accommodation,
          startTime: DateTime(2026, 5, 15, 15, 0),
          endTime: DateTime(2026, 5, 16, 11, 0),
          coord: const GeoCoord(lat: 33.4628, lng: 126.3292),
          address: '제주 애월',
          isLocked: true,
          isIndoor: true,
          reservationCode: 'JEJU-STAY-2026-0001',
        ),
        TimelineEvent(
          id: 'ev_proximity_match',
          dayIndex: 0,
          title: '기존 제주공항 대여',
          subtitle: '',
          category: EventCategory.carRental,
          startTime: DateTime(2026, 5, 15, 10, 45), // 15 min delta
          endTime: DateTime(2026, 5, 16, 18, 0),
          coord: const GeoCoord(lat: 33.5075, lng: 126.4932), // < 0.3 km
          address: '제주공항',
          isLocked: true,
          isIndoor: true,
          reservationCode: 'OTHER-CODE-999',
        ),
      ];

      final drafts = await parser.parseHtmlSamples(
        htmlSamples: <String>[
          _loadFixture('accommodation_jeju_stay.html'),
          _loadFixture('car_rental_jeju_socar.html'),
          _loadFixture('accommodation_gangneung_hotel.html'),
        ],
        existingEvents: existing,
      );

      expect(drafts[0].isDuplicate, isTrue);
      expect(drafts[0].duplicateOfEventId, 'ev_code_match');
      expect(drafts[0].selectedForLock, isFalse);

      expect(drafts[1].isDuplicate, isTrue);
      expect(drafts[1].duplicateOfEventId, 'ev_proximity_match');
      expect(drafts[1].selectedForLock, isFalse);

      expect(drafts[2].isDuplicate, isFalse);
      expect(drafts[2].selectedForLock, isTrue);
    });

    test('deduplicates repeated emails inside the same scan batch', () async {
      final stayHtml = _loadFixture('accommodation_jeju_stay.html');
      final drafts = await parser.parseHtmlSamples(
        htmlSamples: <String>[stayHtml, stayHtml],
        existingEvents: const <TimelineEvent>[],
      );

      expect(drafts, hasLength(2));
      expect(drafts[0].isDuplicate, isFalse);
      expect(drafts[1].isDuplicate, isTrue);
    });

    test('scanSampleInbox returns all 4 demo samples', () async {
      final drafts = await parser.scanSampleInbox(
        existingEvents: const <TimelineEvent>[],
      );

      expect(drafts, hasLength(4));
      expect(drafts.any((d) => d.usedLlmFallbackParser), isTrue);
    });

    test('parseFreeformText parses manual vehicle and rental details',
        () async {
      final draft = await parser.parseFreeformText(
        rawText:
            '롯데렌터카 예약번호 LT-2026-1004 / 차종 레이 경차 / 대여 2026-05-15 09:00 / 반납 2026-05-16 17:00 / 제주공항',
        existingEvents: const <TimelineEvent>[],
      );

      expect(draft, isNotNull);
      expect(draft!.category, EventCategory.carRental);
      expect(draft.reservationCode, 'LT-2026-1004');
      expect(draft.detectedVehicleClass, VehicleSizeClass.compact);
      expect(draft.startTime, DateTime(2026, 5, 15, 9, 0));
      expect(draft.endTime, DateTime(2026, 5, 16, 17, 0));
    });

    test('parseFreeformText detects sedan class and returns null on empty text',
        () async {
      final empty = await parser.parseFreeformText(
        rawText: '   ',
        existingEvents: const <TimelineEvent>[],
      );
      expect(empty, isNull);

      final draft = await parser.parseFreeformText(
        rawText: '쏘나타 예약 2026-05-15 10:00 제주공항 렌터카',
        existingEvents: const <TimelineEvent>[],
      );
      expect(draft, isNotNull);
      expect(draft!.detectedVehicleClass, VehicleSizeClass.sedan);
    });
  });
}
