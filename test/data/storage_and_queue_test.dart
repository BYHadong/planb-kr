import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/data/storage/offline_sync_service_impl.dart';
import 'package:plan_b_trip/data/storage/shared_prefs_timeline_storage.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/sync_queue_item.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

TripPlan _sampleTrip(String title) {
  final day = DateTime(2026, 6, 1);
  return TripPlan(
    tripId: 'trip_busan_01',
    title: title,
    regionCode: 'busan',
    startDate: day,
    totalDays: 2,
    vehicleClass: VehicleSizeClass.sedan,
    searchRadiusKm: 3.0,
    events: <TimelineEvent>[
      TimelineEvent(
        id: 'evt_1',
        dayIndex: 0,
        title: '광안리 해수욕장',
        subtitle: '산책',
        category: EventCategory.attraction,
        startTime: DateTime(2026, 6, 1, 14, 0),
        endTime: DateTime(2026, 6, 1, 15, 30),
        coord: const GeoCoord(lat: 35.1532, lng: 129.1186),
        address: '부산 수영구 광안해변로',
        isLocked: false,
        isIndoor: false,
      ),
    ],
    updatedAt: day,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SharedPrefsTimelineStorage', () {
    test('saves, loads, and clears active trip and undo snapshot', () async {
      final storage = SharedPrefsTimelineStorage();
      final tripV1 = _sampleTrip('부산 여행 V1');
      final tripV2 = _sampleTrip('부산 여행 V2');

      expect(await storage.loadActiveTrip(), isNull);
      expect(await storage.loadUndoSnapshot(), isNull);

      await storage.saveActiveTrip(tripV1);
      await storage.saveUndoSnapshot(tripV1);
      await storage.saveActiveTrip(tripV2);

      final loadedActive = await storage.loadActiveTrip();
      final loadedUndo = await storage.loadUndoSnapshot();
      expect(loadedActive?.title, '부산 여행 V2');
      expect(loadedUndo?.title, '부산 여행 V1');

      await storage.saveUndoSnapshot(null);
      expect(await storage.loadUndoSnapshot(), isNull);

      await storage.clearAll();
      expect(await storage.loadActiveTrip(), isNull);
    });

    test('returns null safely when stored JSON is corrupted', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(SharedPrefsTimelineStorage.activeTripKey, '{broken');
      final storage = SharedPrefsTimelineStorage(prefs: prefs);

      expect(await storage.loadActiveTrip(), isNull);
    });
  });

  group('OfflineSyncServiceImpl', () {
    test('stamps loop-prevention metadata and deduplicates by patch_id', () async {
      final now = DateTime(2026, 6, 1, 12, 0);
      final service = OfflineSyncServiceImpl(clock: () => now);

      await service.enqueue(
        SyncQueueItem(
          id: 'sync_1',
          type: SyncTaskType.calendarPush,
          payload: const <String, dynamic>{'patch_id': 'p_100', 'rev': 1},
          nextRetryAt: now,
          createdAt: now,
        ),
      );
      await service.enqueue(
        SyncQueueItem(
          id: 'sync_2',
          type: SyncTaskType.calendarPush,
          payload: const <String, dynamic>{'patch_id': 'p_100', 'rev': 2},
          nextRetryAt: now,
          createdAt: now,
        ),
      );

      final pending = await service.getPendingItems();
      expect(pending.length, 1);
      expect(pending.first.payload['x_planb_source'], 'planb_kr');
      expect(pending.first.payload['patch_id'], 'p_100');
      expect(pending.first.payload['sync_hash'], isA<String>());
      expect((pending.first.payload['sync_hash'] as String).length, 8);
      expect(pending.first.payload['rev'], 2);
    });

    test('keeps items queued while offline', () async {
      final now = DateTime(2026, 6, 1, 12, 0);
      final service = OfflineSyncServiceImpl(clock: () => now);

      await service.enqueue(
        SyncQueueItem(
          id: 'sync_offline',
          type: SyncTaskType.shareSnapshotRefresh,
          payload: const <String, dynamic>{'patch_id': 'p_off'},
          nextRetryAt: now,
          createdAt: now,
        ),
      );

      final result = await service.flushQueue(isOnline: false);
      expect(result.flushedCount, 0);
      expect(result.failedCount, 0);
      expect(result.remainingCount, 1);
    });

    test('computes exponential backoff 2^attempt * 15s capped at 300s', () {
      final service = OfflineSyncServiceImpl();
      expect(service.computeBackoffDelay(0), const Duration(seconds: 15));
      expect(service.computeBackoffDelay(1), const Duration(seconds: 30));
      expect(service.computeBackoffDelay(2), const Duration(seconds: 60));
      expect(service.computeBackoffDelay(3), const Duration(seconds: 120));
      expect(service.computeBackoffDelay(4), const Duration(seconds: 240));
      expect(service.computeBackoffDelay(5), const Duration(seconds: 300));
    });

    test('applies backoff on failure and flushes once eligible online', () async {
      var now = DateTime(2026, 6, 1, 12, 0);
      var shouldSucceed = false;

      final service = OfflineSyncServiceImpl(
        clock: () => now,
        remoteHandler: (_) async => shouldSucceed,
      );

      await service.enqueue(
        SyncQueueItem(
          id: 'sync_retry',
          type: SyncTaskType.calendarPush,
          payload: const <String, dynamic>{'patch_id': 'p_retry'},
          nextRetryAt: now,
          createdAt: now,
        ),
      );

      final firstAttempt = await service.flushQueue(isOnline: true);
      expect(firstAttempt.flushedCount, 0);
      expect(firstAttempt.failedCount, 1);
      expect(firstAttempt.remainingCount, 1);

      // Before 15s backoff elapses, item should not be retried yet.
      shouldSucceed = true;
      now = now.add(const Duration(seconds: 10));
      final tooEarly = await service.flushQueue(isOnline: true);
      expect(tooEarly.flushedCount, 0);
      expect(tooEarly.remainingCount, 1);

      // After 15s backoff elapses, item flushes cleanly.
      now = now.add(const Duration(seconds: 10));
      final recovered = await service.flushQueue(isOnline: true);
      expect(recovered.flushedCount, 1);
      expect(recovered.failedCount, 0);
      expect(recovered.remainingCount, 0);
    });
  });
}
