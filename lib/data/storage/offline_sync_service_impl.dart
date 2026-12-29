import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/sync_queue_item.dart';
import '../../domain/repositories/service_contracts.dart';

/// Optional remote sync handler used to deliver outbound queue items.
/// Return `true` when acknowledged by the remote target, `false` to retry.
typedef SyncRemoteHandler = Future<bool> Function(SyncQueueItem item);

/// Offline-first `pending_push` sync queue backed by [SharedPreferences] with
/// exponential backoff (`2^attempt * 15s`) and loop-prevention metadata.
class OfflineSyncServiceImpl implements OfflineSyncService {
  OfflineSyncServiceImpl({
    this.prefs,
    Future<SharedPreferences> Function()? prefsProvider,
    this.remoteHandler,
    DateTime Function()? clock,
    this.maxBackoffSeconds = defaultMaxBackoffSeconds,
    this.maxAttempts = defaultMaxAttempts,
  })  : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
        _clock = clock ?? DateTime.now;

  static const String queueStorageKey = 'planb_pending_push_queue_v1';
  static const int baseBackoffSeconds = 15;
  static const int defaultMaxBackoffSeconds = 300;
  static const int defaultMaxAttempts = 8;

  final SharedPreferences? prefs;
  final Future<SharedPreferences> Function() _prefsProvider;
  final SyncRemoteHandler? remoteHandler;
  final DateTime Function() _clock;
  final int maxBackoffSeconds;
  final int maxAttempts;

  Future<SharedPreferences> _instance() async => prefs ?? _prefsProvider();

  /// Computes deterministic exponential backoff: `2^attemptCount * 15s`,
  /// capped at [maxBackoffSeconds].
  Duration computeBackoffDelay(int attemptCount) {
    final safeAttempt = math.max(0, math.min(attemptCount, 20));
    final seconds = math.min(maxBackoffSeconds, (1 << safeAttempt) * baseBackoffSeconds);
    return Duration(seconds: seconds);
  }

  @override
  Future<List<SyncQueueItem>> getPendingItems() async {
    final prefs = await _instance();
    final raw = prefs.getString(queueStorageKey);
    if (raw == null || raw.trim().isEmpty) return const <SyncQueueItem>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const <SyncQueueItem>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(SyncQueueItem.fromJson)
          .toList();
    } on FormatException {
      return const <SyncQueueItem>[];
    } on TypeError {
      return const <SyncQueueItem>[];
    }
  }

  @override
  Future<void> enqueue(SyncQueueItem item) async {
    final current = List<SyncQueueItem>.from(await getPendingItems());
    final stamped = _stampLoopPreventionMetadata(item);
    final patchId = stamped.payload['patch_id'] as String;

    // Deduplicate superseded tasks targeting the same type + patch_id.
    current.removeWhere(
      (existing) =>
          existing.id == stamped.id ||
          (existing.type == stamped.type &&
              existing.payload['patch_id'] == patchId),
    );
    current.add(stamped);
    await _persistItems(current);
  }

  @override
  Future<SyncFlushResult> flushQueue({required bool isOnline}) async {
    final items = List<SyncQueueItem>.from(await getPendingItems());
    if (!isOnline || items.isEmpty) {
      return SyncFlushResult(
        flushedCount: 0,
        remainingCount: items.length,
        failedCount: 0,
      );
    }

    final now = _clock();
    final handler = remoteHandler ?? (SyncQueueItem _) async => true;
    final remaining = <SyncQueueItem>[];
    var flushedCount = 0;
    var failedCount = 0;

    for (final item in items) {
      if (item.attemptCount >= maxAttempts || item.nextRetryAt.isAfter(now)) {
        remaining.add(item);
        continue;
      }

      var succeeded = false;
      String? errorMessage;
      try {
        succeeded = await handler(item);
        if (!succeeded) {
          errorMessage = '동기화 대상 응답 실패';
        }
      } catch (e) {
        succeeded = false;
        errorMessage = e.toString();
      }

      if (succeeded) {
        flushedCount++;
      } else {
        failedCount++;
        final nextDelay = computeBackoffDelay(item.attemptCount);
        remaining.add(
          item.copyWith(
            attemptCount: item.attemptCount + 1,
            nextRetryAt: now.add(nextDelay),
            lastError: errorMessage,
          ),
        );
      }
    }

    await _persistItems(remaining);
    return SyncFlushResult(
      flushedCount: flushedCount,
      remainingCount: remaining.length,
      failedCount: failedCount,
    );
  }

  SyncQueueItem _stampLoopPreventionMetadata(SyncQueueItem item) {
    final patchIdRaw = item.payload['patch_id'];
    final patchId = (patchIdRaw is String && patchIdRaw.trim().isNotEmpty)
        ? patchIdRaw.trim()
        : item.id;
    final basePayload = <String, dynamic>{
      ...item.payload,
      SyncQueueItem.loopPreventionKey: SyncQueueItem.loopPreventionValue,
      'patch_id': patchId,
    };
    basePayload['sync_hash'] = _computeSyncHash(item.type.wireName, basePayload);
    return item.copyWith(payload: basePayload);
  }

  String _computeSyncHash(String typeWire, Map<String, dynamic> payload) {
    final keys = payload.keys.where((k) => k != 'sync_hash').toList()..sort();
    final canonical = StringBuffer('$typeWire|');
    for (final key in keys) {
      canonical.write('$key=${jsonEncode(payload[key])};');
    }
    // Pure-Dart FNV-1a 32-bit hash (web-compatible, no dart:io).
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(canonical.toString())) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  Future<void> _persistItems(List<SyncQueueItem> items) async {
    final prefs = await _instance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(queueStorageKey, encoded);
  }
}
