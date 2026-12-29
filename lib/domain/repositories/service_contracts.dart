import '../models/enums.dart';
import '../models/geo_coord.dart';
import '../models/parking_candidate.dart';
import '../models/place_candidate.dart';
import '../models/reservation_draft.dart';
import '../models/sync_queue_item.dart';
import '../models/timeline_event.dart';
import '../models/trip_plan.dart';
import '../models/weather_snapshot.dart';

/// Weather lookup contract.
abstract interface class WeatherService {
  Future<WeatherSnapshot> fetchCurrentWeather({
    required String regionCode,
    required bool forceRainSimulation,
  });
}

/// Place candidate lookup contract.
abstract interface class PlaceCandidateService {
  Future<List<PlaceCandidate>> fetchCandidates({
    required String regionCode,
  });
}

/// Parking candidate lookup contract.
abstract interface class ParkingCandidateService {
  Future<List<ParkingCandidate>> fetchParkingsNear({
    required GeoCoord targetCoord,
    required VehicleSizeClass vehicleClass,
    double maxWalkMeters = 1000,
  });
}

/// Reservation email/text parser contract.
abstract interface class GmailReservationParserService {
  Future<List<ReservationDraft>> scanSampleInbox({
    required List<TimelineEvent> existingEvents,
  });

  Future<ReservationDraft?> parseFreeformText({
    required String rawText,
    required List<TimelineEvent> existingEvents,
  });
}

/// Outcome returned by [LlmPatchGeneratorService].
class LlmPatchAttemptResult {
  const LlmPatchAttemptResult({
    required this.rawJson,
    required this.usedFallback,
    required this.phase,
    this.fallbackReason,
  });

  final String rawJson;
  final bool usedFallback;
  final InferencePhase phase;
  final String? fallbackReason;
}

/// Plan B patch generator contract (on-device LLM or deterministic fallback).
abstract interface class LlmPatchGeneratorService {
  Future<LlmPatchAttemptResult> generatePatch({
    required TripPlan trip,
    required int dayIndex,
    required Set<TriggerVariableChip> triggers,
    required List<PlaceCandidate> filteredCandidates,
    required List<ParkingCandidate> nearbyParkings,
    TimelineEvent? focusEvent,
    String? userPrompt,
  });
}

/// Local persistence contract for trips, undo snapshot, and preferences.
abstract interface class TimelineStorageService {
  Future<TripPlan?> loadActiveTrip();

  Future<void> saveActiveTrip(TripPlan trip);

  Future<TripPlan?> loadUndoSnapshot();

  Future<void> saveUndoSnapshot(TripPlan? snapshot);

  Future<List<TripPlan>> loadArchivedTrips();

  Future<void> saveArchivedTrips(List<TripPlan> trips);

  Future<void> clearAll();
}

/// Result of flushing outbound sync queue items.
class SyncFlushResult {
  const SyncFlushResult({
    required this.flushedCount,
    required this.remainingCount,
    required this.failedCount,
  });

  final int flushedCount;
  final int remainingCount;
  final int failedCount;
}

/// Offline-first sync queue contract.
abstract interface class OfflineSyncService {
  Future<List<SyncQueueItem>> getPendingItems();

  Future<void> enqueue(SyncQueueItem item);

  Future<SyncFlushResult> flushQueue({required bool isOnline});
}

/// External Korean navigation app deep-link launcher contract.
abstract interface class NavigationLauncherService {
  Future<bool> launchNavigation({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
  });

  Uri buildNavigationUri({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
  });
}

/// Compact shareable snapshot codec contract (no backend required).
abstract interface class ShareSnapshotCodecService {
  String encodeTrip(TripPlan trip);

  TripPlan decodeTrip(String encodedToken);
}
