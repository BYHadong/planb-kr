// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/models/enums.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/patch_models.dart';
import '../../domain/models/place_candidate.dart';
import '../../domain/models/public_api_config.dart';
import '../../domain/models/reservation_draft.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/travel_segment.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/models/weather_snapshot.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/timeline_segment_calculator.dart';

/// Flattened memory record displayed in the `추억` multi-trip search archive.
class MemoryEntry {
  const MemoryEntry({
    required this.tripId,
    required this.tripTitle,
    required this.regionCode,
    required this.event,
    required this.isFromActiveTrip,
  });

  final String tripId;
  final String tripTitle;
  final String regionCode;
  final TimelineEvent event;
  final bool isFromActiveTrip;
}

/// Immutable application state managed by [TripController].
class TripState {
  const TripState({
    this.activeTrip,
    this.archivedTrips = const <TripPlan>[],
    this.undoSnapshot,
    this.lastDeletedEvent,
    this.selectedDayIndex = 0,
    this.showAllDays = false,
    this.weather,
    this.forceRainSimulation = false,
    this.isOnline = true,
    this.isLoading = false,
    this.inferencePhase = InferencePhase.idle,
    this.selectedTriggers = const <TriggerVariableChip>{},
    this.pendingPatch,
    this.pendingValidation,
    this.filteredCandidates = const <PlaceCandidate>[],
    this.nearbyParkings = const <ParkingCandidate>[],
    this.reservationDrafts = const <ReservationDraft>[],
    this.importedGoogleMapsPreview,
    this.memorySearchQuery = '',
    this.selectedMemoryTags = const <String>{},
    this.apiConfig = const PublicApiConfig(),
    this.pendingSyncCount = 0,
    this.themeMode = ThemeMode.system,
    this.pendingNavEvent,
    this.statusMessage,
    this.errorMessage,
  });

  final TripPlan? activeTrip;
  final List<TripPlan> archivedTrips;
  final TripPlan? undoSnapshot;
  final TimelineEvent? lastDeletedEvent;
  final int selectedDayIndex;
  final bool showAllDays;
  final WeatherSnapshot? weather;
  final bool forceRainSimulation;
  final bool isOnline;
  final bool isLoading;
  final InferencePhase inferencePhase;
  final Set<TriggerVariableChip> selectedTriggers;
  final TimelinePatchDocument? pendingPatch;
  final PatchValidationResult? pendingValidation;
  final List<PlaceCandidate> filteredCandidates;
  final List<ParkingCandidate> nearbyParkings;
  final List<ReservationDraft> reservationDrafts;
  final GoogleMapsListImportPreview? importedGoogleMapsPreview;
  final String memorySearchQuery;
  final Set<String> selectedMemoryTags;
  final PublicApiConfig apiConfig;
  final int pendingSyncCount;
  final ThemeMode themeMode;
  final TimelineEvent? pendingNavEvent;
  final String? statusMessage;
  final String? errorMessage;

  List<TimelineEvent> get dayEvents =>
      activeTrip?.eventsForDay(selectedDayIndex) ?? const <TimelineEvent>[];

  List<TravelSegment> get daySegments =>
      TimelineSegmentCalculator.computeSegments(dayEvents);

  bool get canUndo => undoSnapshot != null;

  bool get hasPendingPatch =>
      pendingPatch != null && pendingValidation != null;

  /// Active trip followed by archived trips, deduplicated by `tripId`.
  List<TripPlan> get allSavedTrips {
    final seen = <String>{};
    final result = <TripPlan>[];
    if (activeTrip != null && seen.add(activeTrip!.tripId)) {
      result.add(activeTrip!);
    }
    for (final trip in archivedTrips) {
      if (seen.add(trip.tripId)) {
        result.add(trip);
      }
    }
    return List<TripPlan>.unmodifiable(result);
  }

  /// Distinct tags across all saved trips ordered by descending frequency.
  List<String> get allAvailableTags {
    final counts = <String, int>{};
    for (final trip in allSavedTrips) {
      for (final event in trip.events) {
        for (final tag in event.tags) {
          final cleaned = tag.trim();
          if (cleaned.isEmpty) continue;
          counts[cleaned] = (counts[cleaned] ?? 0) + 1;
        }
      }
    }
    final sorted = counts.keys.toList()
      ..sort((a, b) {
        final cmp = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
        if (cmp != 0) return cmp;
        return a.compareTo(b);
      });
    return List<String>.unmodifiable(sorted);
  }

  /// Flattened chronological memory entries across [allSavedTrips] filtered by
  /// [memorySearchQuery] and ALL [selectedMemoryTags].
  List<MemoryEntry> get filteredMemoryEntries {
    final query = memorySearchQuery.trim().toLowerCase();
    final requiredTags = selectedMemoryTags
        .map((t) => t.trim().toLowerCase())
        .where((t) => t.isNotEmpty)
        .toSet();
    final activeId = activeTrip?.tripId;

    final entries = <MemoryEntry>[];
    for (final trip in allSavedTrips) {
      final isActive = trip.tripId == activeId;
      for (final event in trip.events) {
        if (requiredTags.isNotEmpty) {
          final eventTagsLower =
              event.tags.map((t) => t.trim().toLowerCase()).toSet();
          final matchesAllTags = requiredTags.every(eventTagsLower.contains);
          if (!matchesAllTags) continue;
        }

        if (query.isNotEmpty) {
          final haystack = <String>[
            trip.title,
            trip.regionCode,
            event.title,
            event.subtitle,
            event.notes ?? '',
            event.address,
            ...event.tags,
          ].join(' ').toLowerCase();
          if (!haystack.contains(query)) continue;
        }

        entries.add(
          MemoryEntry(
            tripId: trip.tripId,
            tripTitle: trip.title,
            regionCode: trip.regionCode,
            event: event,
            isFromActiveTrip: isActive,
          ),
        );
      }
    }

    entries.sort((a, b) => b.event.startTime.compareTo(a.event.startTime));
    return List<MemoryEntry>.unmodifiable(entries);
  }

  TripState copyWith({
    Object? activeTrip = _unset,
    List<TripPlan>? archivedTrips,
    Object? undoSnapshot = _unset,
    Object? lastDeletedEvent = _unset,
    int? selectedDayIndex,
    bool? showAllDays,
    Object? weather = _unset,
    bool? forceRainSimulation,
    bool? isOnline,
    bool? isLoading,
    InferencePhase? inferencePhase,
    Set<TriggerVariableChip>? selectedTriggers,
    Object? pendingPatch = _unset,
    Object? pendingValidation = _unset,
    List<PlaceCandidate>? filteredCandidates,
    List<ParkingCandidate>? nearbyParkings,
    List<ReservationDraft>? reservationDrafts,
    Object? importedGoogleMapsPreview = _unset,
    String? memorySearchQuery,
    Set<String>? selectedMemoryTags,
    PublicApiConfig? apiConfig,
    int? pendingSyncCount,
    ThemeMode? themeMode,
    Object? pendingNavEvent = _unset,
    Object? statusMessage = _unset,
    Object? errorMessage = _unset,
  }) {
    return TripState(
      activeTrip: identical(activeTrip, _unset)
          ? this.activeTrip
          : activeTrip as TripPlan?,
      archivedTrips: archivedTrips ?? this.archivedTrips,
      undoSnapshot: identical(undoSnapshot, _unset)
          ? this.undoSnapshot
          : undoSnapshot as TripPlan?,
      lastDeletedEvent: identical(lastDeletedEvent, _unset)
          ? this.lastDeletedEvent
          : lastDeletedEvent as TimelineEvent?,
      selectedDayIndex: selectedDayIndex ?? this.selectedDayIndex,
      showAllDays: showAllDays ?? this.showAllDays,
      weather: identical(weather, _unset)
          ? this.weather
          : weather as WeatherSnapshot?,
      forceRainSimulation: forceRainSimulation ?? this.forceRainSimulation,
      isOnline: isOnline ?? this.isOnline,
      isLoading: isLoading ?? this.isLoading,
      inferencePhase: inferencePhase ?? this.inferencePhase,
      selectedTriggers: selectedTriggers ?? this.selectedTriggers,
      pendingPatch: identical(pendingPatch, _unset)
          ? this.pendingPatch
          : pendingPatch as TimelinePatchDocument?,
      pendingValidation: identical(pendingValidation, _unset)
          ? this.pendingValidation
          : pendingValidation as PatchValidationResult?,
      filteredCandidates: filteredCandidates ?? this.filteredCandidates,
      nearbyParkings: nearbyParkings ?? this.nearbyParkings,
      reservationDrafts: reservationDrafts ?? this.reservationDrafts,
      importedGoogleMapsPreview: identical(importedGoogleMapsPreview, _unset)
          ? this.importedGoogleMapsPreview
          : importedGoogleMapsPreview as GoogleMapsListImportPreview?,
      memorySearchQuery: memorySearchQuery ?? this.memorySearchQuery,
      selectedMemoryTags: selectedMemoryTags ?? this.selectedMemoryTags,
      apiConfig: apiConfig ?? this.apiConfig,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      themeMode: themeMode ?? this.themeMode,
      pendingNavEvent: identical(pendingNavEvent, _unset)
          ? this.pendingNavEvent
          : pendingNavEvent as TimelineEvent?,
      statusMessage: identical(statusMessage, _unset)
          ? this.statusMessage
          : statusMessage as String?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }

  static const Object _unset = Object();
}
