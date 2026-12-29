import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/data/public_data/kma_weather_service.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/reservation_draft.dart';
import 'package:plan_b_trip/domain/models/sync_queue_item.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:plan_b_trip/domain/repositories/service_contracts.dart';
import 'package:plan_b_trip/domain/services/mood_tile_catalog.dart';

class _InMemoryStorage implements TimelineStorageService {
  TripPlan? active;
  TripPlan? undo;
  List<TripPlan> archives = <TripPlan>[];

  @override
  Future<TripPlan?> loadActiveTrip() async => active;

  @override
  Future<void> saveActiveTrip(TripPlan trip) async {
    active = trip;
  }

  @override
  Future<TripPlan?> loadUndoSnapshot() async => undo;

  @override
  Future<void> saveUndoSnapshot(TripPlan? snapshot) async {
    undo = snapshot;
  }

  @override
  Future<List<TripPlan>> loadArchivedTrips() async =>
      List<TripPlan>.from(archives);

  @override
  Future<void> saveArchivedTrips(List<TripPlan> trips) async {
    archives = List<TripPlan>.from(trips);
  }

  @override
  Future<void> clearAll() async {
    active = null;
    undo = null;
    archives = <TripPlan>[];
  }
}

class _NoOpSync implements OfflineSyncService {
  @override
  Future<void> enqueue(SyncQueueItem item) async {}

  @override
  Future<SyncFlushResult> flushQueue({required bool isOnline}) async =>
      const SyncFlushResult(flushedCount: 0, remainingCount: 0, failedCount: 0);

  @override
  Future<List<SyncQueueItem>> getPendingItems() async =>
      const <SyncQueueItem>[];
}

void main() {
  const sampleCoord = GeoCoord(lat: 33.4996, lng: 126.5312);

  TimelineEvent makeEvent({
    required String id,
    required String title,
    EventCategory category = EventCategory.attraction,
    int hour = 11,
    bool isLocked = false,
    bool isIndoor = false,
    List<String> tags = const <String>[],
    String? moodTileId,
    String? notes,
  }) {
    final start = DateTime(2026, 5, 15, hour, 0);
    return TimelineEvent(
      id: id,
      dayIndex: 0,
      title: title,
      subtitle: '',
      category: category,
      startTime: start,
      endTime: start.add(const Duration(hours: 1)),
      coord: sampleCoord,
      address: '제주시 애월읍',
      isLocked: isLocked,
      isIndoor: isIndoor,
      notes: notes,
      tags: tags,
      moodTileId: moodTileId,
    );
  }

  group('MoodTileCatalog', () {
    test('contains exactly 32 unique presets with matching asset paths', () {
      expect(MoodTileCatalog.all, hasLength(32));
      final ids = MoodTileCatalog.all.map((p) => p.id).toSet();
      final paths = MoodTileCatalog.all.map((p) => p.assetPath).toSet();
      expect(ids, hasLength(32));
      expect(paths, hasLength(32));
      expect(
        MoodTileCatalog.all.first.assetPath,
        'assets/mood_tiles/01_rental_pickup.png',
      );
      expect(
        MoodTileCatalog.all.last.assetPath,
        'assets/mood_tiles/32_rainy_car_windshield.png',
      );
      expect(MoodTileCatalog.byId('11_spot_art_museum')?.labelKo, '미술관·전시관');
      expect(MoodTileCatalog.byId('missing_tile'), isNull);
    });

    test('sanitizeTags strips #, trims, dedupes, and enforces caps', () {
      final raw = <String>[
        ' #실내 ',
        '##오션뷰',
        '실내',
        '  ',
        '#',
        '아주긴태그이름이들어왔을때스무글자까지만잘려야한다테스트',
        for (var i = 0; i < 15; i++) '태그$i',
      ];
      final sanitized = MoodTileCatalog.sanitizeTags(raw);
      expect(sanitized.first, '실내');
      expect(sanitized[1], '오션뷰');
      expect(sanitized[2].length, lessThanOrEqualTo(20));
      expect(sanitized.length, MoodTileCatalog.maxTagCount);
    });

    test('resolveForEvent honors manual override, rain, evening, and keywords',
        () {
      // Manual override always wins.
      final manual = makeEvent(
        id: 'e1',
        title: '협재해수욕장',
        moodTileId: '24_spot_botanical_glasshouse',
      );
      expect(
        MoodTileCatalog.resolveForEvent(manual, isRainyContext: true).id,
        '24_spot_botanical_glasshouse',
      );

      // Rain context shifts cafe -> rainy drip.
      final cafe = makeEvent(
        id: 'e2',
        title: '한담 루프탑 카페',
        category: EventCategory.cafe,
      );
      expect(
        MoodTileCatalog.resolveForEvent(cafe, isRainyContext: true).id,
        '08_cafe_rainy_drip',
      );

      // Rain context shifts rest -> rainy car windshield.
      final rest = makeEvent(
        id: 'e3',
        title: '잠시 휴식',
        category: EventCategory.rest,
      );
      expect(
        MoodTileCatalog.resolveForEvent(rest, isRainyContext: true).id,
        '32_rainy_car_windshield',
      );

      // Evening (>= 19:00) attraction -> night harbor drive.
      final night = makeEvent(
        id: 'e4',
        title: '포구 드라이브',
        hour: 20,
      );
      expect(
        MoodTileCatalog.resolveForEvent(night).id,
        '16_night_harbor_drive',
      );

      // R6-A: restaurant at a beach prioritizes food category over beach keyword.
      final beachRestaurant = DemoTripsData.jejuTrip()
          .events
          .firstWhere((e) => e.id == 'jeju_d0_lunch');
      expect(
        MoodTileCatalog.resolveForEvent(beachRestaurant).id,
        '05_food_warm_noodle',
      );

      // Keyword match across title/tags.
      final museum = makeEvent(
        id: 'e5',
        title: '제주 도립 미술관',
        isIndoor: true,
      );
      expect(
        MoodTileCatalog.resolveForEvent(museum).id,
        '11_spot_art_museum',
      );

      final suggested = MoodTileCatalog.suggestedTagsForEvent(museum);
      expect(suggested, contains('실내'));
    });

    test('backward-compatible JSON serialization for tags and moodTileId', () {
      final legacyJson = <String, dynamic>{
        'id': 'legacy_1',
        'dayIndex': 0,
        'title': '옛날 일정',
        'subtitle': '',
        'category': 'attraction',
        'startTime': DateTime(2026, 5, 15, 10).toIso8601String(),
        'endTime': DateTime(2026, 5, 15, 11).toIso8601String(),
        'coord': sampleCoord.toJson(),
        'address': '제주시',
        'isLocked': false,
        'isIndoor': false,
      };
      final parsed = TimelineEvent.fromJson(legacyJson);
      expect(parsed.tags, isEmpty);
      expect(parsed.moodTileId, isNull);

      final draft = ReservationDraft(
        id: 'd1',
        source: ReservationSource.gmailAccommodation,
        title: '감성 한옥',
        category: EventCategory.accommodation,
        startTime: DateTime(2026, 5, 15, 15),
        endTime: DateTime(2026, 5, 15, 16),
        address: '제주시',
        coord: sampleCoord,
        tags: const <String>['한옥', '감성'],
        moodTileId: '17_stay_hanok_courtyard',
      );
      final roundTrip = ReservationDraft.fromJson(draft.toJson());
      expect(roundTrip.tags, <String>['한옥', '감성']);
      expect(roundTrip.moodTileId, '17_stay_hanok_courtyard');

      final locked = roundTrip.toLockedEvent(dayIndex: 0);
      expect(locked.isLocked, isTrue);
      expect(locked.tags, <String>['한옥', '감성']);
      expect(locked.moodTileId, '17_stay_hanok_courtyard');
    });
  });

  group('TripController CRUD, Multi-Trip Archive & Memory Search', () {
    late _InMemoryStorage storage;
    late ProviderContainer container;

    setUp(() async {
      storage = _InMemoryStorage();
      container = ProviderContainer(
        overrides: <Override>[
          weatherServiceProvider.overrideWithValue(KmaWeatherService()),
          timelineStorageServiceProvider.overrideWithValue(storage),
          offlineSyncServiceProvider.overrideWithValue(_NoOpSync()),
        ],
      );
      await container.read(tripControllerProvider.notifier).initialize(
            fallbackTrip: DemoTripsData.jejuTrip(),
            fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
          );
    });

    tearDown(() => container.dispose());

    test('supports full event CRUD, lock toggle, and delete undo', () async {
      final ctrl = container.read(tripControllerProvider.notifier);
      final beforeCount =
          container.read(tripControllerProvider).activeTrip!.events.length;

      final added = makeEvent(
        id: 'custom_1',
        title: '애월 독립서점',
        category: EventCategory.shopping,
        tags: const <String>['#독립서점', '실내'],
      );
      await ctrl.addTimelineEvent(added);
      var state = container.read(tripControllerProvider);
      expect(state.activeTrip!.events.length, beforeCount + 1);
      final savedAdded =
          state.activeTrip!.events.firstWhere((e) => e.id == 'custom_1');
      expect(savedAdded.tags, <String>['독립서점', '실내']);

      await ctrl.updateTimelineEvent(
        savedAdded.copyWith(title: '애월 작은 책방', notes: '조용한 북카페'),
      );
      state = container.read(tripControllerProvider);
      expect(
        state.activeTrip!.events
            .firstWhere((e) => e.id == 'custom_1')
            .title,
        '애월 작은 책방',
      );

      await ctrl.toggleEventLock('custom_1');
      expect(
        container
            .read(tripControllerProvider)
            .activeTrip!
            .events
            .firstWhere((e) => e.id == 'custom_1')
            .isLocked,
        isTrue,
      );

      final deleted = await ctrl.deleteTimelineEvent('custom_1');
      expect(deleted, isTrue);
      expect(
        container
            .read(tripControllerProvider)
            .activeTrip!
            .events
            .any((e) => e.id == 'custom_1'),
        isFalse,
      );

      await ctrl.undoLastDeleteEvent();
      expect(
        container
            .read(tripControllerProvider)
            .activeTrip!
            .events
            .any((e) => e.id == 'custom_1'),
        isTrue,
      );
    });

    test('archives active trip on createNewTrip and swaps via activateArchivedTrip',
        () async {
      final ctrl = container.read(tripControllerProvider.notifier);
      final initialActiveId =
          container.read(tripControllerProvider).activeTrip!.tripId;
      expect(
        container.read(tripControllerProvider).archivedTrips,
        hasLength(1),
      );

      final created = await ctrl.createNewTrip(
        title: '부산 해운대 주말 여행',
        regionCode: 'BUSAN',
        startDate: DateTime(2026, 7, 10),
        totalDays: 2,
      );
      var state = container.read(tripControllerProvider);
      expect(state.activeTrip!.tripId, created.tripId);
      expect(
        state.archivedTrips.any((t) => t.tripId == initialActiveId),
        isTrue,
      );

      await ctrl.updateActiveTripMetadata(title: '부산 광안리 드라이브', totalDays: 3);
      state = container.read(tripControllerProvider);
      expect(state.activeTrip!.title, '부산 광안리 드라이브');
      expect(state.activeTrip!.totalDays, 3);

      final switched = await ctrl.activateArchivedTrip(initialActiveId);
      expect(switched, isTrue);
      state = container.read(tripControllerProvider);
      expect(state.activeTrip!.tripId, initialActiveId);
      expect(
        state.archivedTrips.any((t) => t.tripId == created.tripId),
        isTrue,
      );

      final removed = await ctrl.deleteArchivedTrip(created.tripId);
      expect(removed, isTrue);
      expect(
        container
            .read(tripControllerProvider)
            .archivedTrips
            .any((t) => t.tripId == created.tripId),
        isFalse,
      );
    });

    test('filters memory entries across active and archived trips by query and tags',
        () {
      final ctrl = container.read(tripControllerProvider.notifier);
      final state0 = container.read(tripControllerProvider);
      expect(state0.allSavedTrips, hasLength(2));
      expect(state0.allAvailableTags, contains('오션뷰'));
      expect(state0.allAvailableTags, contains('강릉'));

      ctrl.toggleMemoryTag('강릉');
      var filtered =
          container.read(tripControllerProvider).filteredMemoryEntries;
      expect(filtered, isNotEmpty);
      expect(
        filtered.every((e) => e.regionCode == 'GANGNEUNG'),
        isTrue,
      );

      ctrl.setMemorySearchQuery('순두부');
      filtered = container.read(tripControllerProvider).filteredMemoryEntries;
      expect(filtered, hasLength(1));
      expect(filtered.first.event.title, contains('순두부'));

      ctrl.clearMemoryFilters();
      expect(
        container.read(tripControllerProvider).filteredMemoryEntries.length,
        greaterThan(10),
      );
    });
  });
}
