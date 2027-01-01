import '../models/enums.dart';
import '../models/geo_coord.dart';
import '../models/parking_candidate.dart';
import '../models/place_candidate.dart';
import '../models/public_api_config.dart';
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

/// Status returned by [DeviceLocationService.getCurrentPosition].
enum DeviceLocationStatus {
  ok,
  permissionDenied,
  serviceDisabled,
  timeout,
  unsupported,
}

/// Outcome returned by [DeviceLocationService.getCurrentPosition].
class DeviceLocationResult {
  const DeviceLocationResult({
    required this.status,
    this.coord,
    this.accuracyMeters,
    this.messageKo,
  });

  final DeviceLocationStatus status;
  final GeoCoord? coord;
  final double? accuracyMeters;
  final String? messageKo;

  bool get isOk => status == DeviceLocationStatus.ok && coord != null;
}

/// Platform-agnostic on-device GPS lookup contract.
abstract interface class DeviceLocationService {
  Future<DeviceLocationResult> getCurrentPosition();
}

/// Resolved Korean place/address suggestion returned by [AddressResolverService].
class ResolvedPlaceSuggestion {
  const ResolvedPlaceSuggestion({
    required this.title,
    required this.roadAddress,
    required this.coord,
    required this.sourceLabel,
    this.category,
    this.isIndoor,
    this.defaultTags = const <String>[],
    this.detectedVehicleHint,
    this.distanceKm,
  });

  final String title;
  final String roadAddress;
  final GeoCoord coord;
  final String sourceLabel;
  final EventCategory? category;
  final bool? isIndoor;
  final List<String> defaultTags;
  final VehicleSizeClass? detectedVehicleHint;
  final double? distanceKm;
}

/// Result returned by [AddressResolverService.resolveCurrentLocation].
class CurrentLocationAddressResult {
  const CurrentLocationAddressResult({
    required this.status,
    this.resolved,
    this.suggestions = const <ResolvedPlaceSuggestion>[],
    this.usedFallbackAnchor = false,
    this.noticeMessageKo,
  });

  final DeviceLocationStatus status;
  final ResolvedPlaceSuggestion? resolved;
  final List<ResolvedPlaceSuggestion> suggestions;
  final bool usedFallbackAnchor;
  final String? noticeMessageKo;
}

/// Hybrid offline-first POI + optional online geocoding address resolver.
abstract interface class AddressResolverService {
  Future<List<ResolvedPlaceSuggestion>> searchSuggestions({
    required String query,
    String? regionCode,
    GeoCoord? near,
    bool isOnline = true,
    int limit = 8,
  });

  Future<ResolvedPlaceSuggestion?> resolveFromFreeform({
    required String rawInput,
    String? titleHint,
    String? regionCode,
    GeoCoord? fallbackAnchor,
    bool isOnline = true,
  });

  Future<CurrentLocationAddressResult> resolveCurrentLocation({
    required String regionCode,
    GeoCoord? fallbackAnchor,
    bool isOnline = true,
  });
}

/// External Korean navigation app deep-link launcher contract.
abstract interface class NavigationLauncherService {
  Future<bool> launchNavigation({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  });

  Uri buildNavigationUri({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  });
}

/// Compact shareable snapshot codec contract (no backend required).
abstract interface class ShareSnapshotCodecService {
  String encodeTrip(TripPlan trip);

  TripPlan decodeTrip(String encodedToken);
}

/// PII-free single place item parsed from a Google Maps shared list.
class GoogleMapsListPlaceItem {
  const GoogleMapsListPlaceItem({
    required this.name,
    required this.address,
    required this.coord,
    required this.category,
    required this.isIndoor,
    this.isLocked = false,
    this.note,
    this.defaultTags = const <String>[],
  });

  final String name;
  final String address;
  final GeoCoord coord;
  final EventCategory category;
  final bool isIndoor;
  final bool isLocked;
  final String? note;
  final List<String> defaultTags;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'address': address,
        'coord': coord.toJson(),
        'category': category.toJson(),
        'isIndoor': isIndoor,
        if (isLocked) 'isLocked': true,
        if (note != null && note!.isNotEmpty) 'note': note,
        if (defaultTags.isNotEmpty) 'defaultTags': defaultTags,
      };

  factory GoogleMapsListPlaceItem.fromJson(Map<String, dynamic> json) {
    final rawTags = json['defaultTags'];
    return GoogleMapsListPlaceItem(
      name: json['name'] as String,
      address: json['address'] as String? ?? '',
      coord: GeoCoord.fromJson(json['coord'] as Map<String, dynamic>),
      category: EventCategory.fromJson(json['category'] as String),
      isIndoor: json['isIndoor'] as bool? ?? false,
      isLocked: json['isLocked'] as bool? ?? false,
      note: json['note'] as String?,
      defaultTags: rawTags is List<dynamic>
          ? rawTags.map((e) => e.toString()).toList()
          : const <String>[],
    );
  }
}

/// Preview produced by [GoogleMapsListImportService.parseSharedList].
class GoogleMapsListImportPreview {
  GoogleMapsListImportPreview({
    required this.listId,
    required this.title,
    required this.regionCode,
    required this.items,
    required this.draftPlan,
    Set<int>? selectedIndices,
    DateTime? customStartDate,
    int? customTotalDays,
    this.usedOfflineSeedFallback = false,
    this.noticeMessageKo,
  })  : selectedIndices = selectedIndices ??
            Set<int>.unmodifiable(
              List<int>.generate(items.length, (i) => i),
            ),
        customStartDate = customStartDate ?? draftPlan.startDate,
        customTotalDays = customTotalDays ?? draftPlan.totalDays;

  final String listId;
  final String title;
  final String regionCode;
  final List<GoogleMapsListPlaceItem> items;
  final TripPlan draftPlan;
  final Set<int> selectedIndices;
  final DateTime customStartDate;
  final int customTotalDays;
  final bool usedOfflineSeedFallback;
  final String? noticeMessageKo;

  GoogleMapsListImportPreview copyWith({
    Set<int>? selectedIndices,
    DateTime? customStartDate,
    int? customTotalDays,
    TripPlan? draftPlan,
  }) {
    return GoogleMapsListImportPreview(
      listId: listId,
      title: title,
      regionCode: regionCode,
      items: items,
      draftPlan: draftPlan ?? this.draftPlan,
      selectedIndices: selectedIndices ?? this.selectedIndices,
      customStartDate: customStartDate ?? this.customStartDate,
      customTotalDays: customTotalDays ?? this.customTotalDays,
      usedOfflineSeedFallback: usedOfflineSeedFallback,
      noticeMessageKo: noticeMessageKo,
    );
  }
}

/// On-device Google Maps shared-list to Plan A importer contract.
abstract interface class GoogleMapsListImportService {
  Future<GoogleMapsListImportPreview> parseSharedList({
    required String sharedUrlOrText,
    bool isOnline = true,
  });
}

/// Local on-device storage contract for optional public API keys.
abstract interface class ApiConfigStorageService {
  Future<PublicApiConfig> loadApiConfig();

  Future<void> saveApiConfig(PublicApiConfig config);
}
