// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/models/enums.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/patch_models.dart';
import '../../domain/models/place_candidate.dart';
import '../../domain/models/reservation_draft.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/travel_segment.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/models/weather_snapshot.dart';
import '../../domain/services/timeline_segment_calculator.dart';

/// Immutable application state managed by [TripController].
class TripState {
  const TripState({
    this.activeTrip,
    this.undoSnapshot,
    this.selectedDayIndex = 0,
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
    this.pendingSyncCount = 0,
    this.themeMode = ThemeMode.system,
    this.pendingNavEvent,
    this.statusMessage,
    this.errorMessage,
  });

  final TripPlan? activeTrip;
  final TripPlan? undoSnapshot;
  final int selectedDayIndex;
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

  TripState copyWith({
    Object? activeTrip = _unset,
    Object? undoSnapshot = _unset,
    int? selectedDayIndex,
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
      undoSnapshot: identical(undoSnapshot, _unset)
          ? this.undoSnapshot
          : undoSnapshot as TripPlan?,
      selectedDayIndex: selectedDayIndex ?? this.selectedDayIndex,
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
