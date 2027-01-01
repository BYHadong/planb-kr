// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/google_maps/google_maps_list_import_service.dart';
import '../../data/location/hybrid_korea_address_resolver_service.dart';
import '../../data/location/platform_location_service.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/patch_models.dart';
import '../../domain/models/reservation_draft.dart';
import '../../domain/models/sync_queue_item.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/candidate_pre_filter.dart';
import '../../domain/services/korean_prompt_intent.dart';
import '../../domain/services/mood_tile_catalog.dart';
import '../../domain/services/patch_applier.dart';
import '../../domain/validators/patch_schema_validator.dart';
import '../../domain/validators/timeline_patch_validator.dart';
import 'trip_state.dart';

// ---------------------------------------------------------------------------
// Injectable Service Providers (overridden at app root or in tests)
// ---------------------------------------------------------------------------

final weatherServiceProvider = Provider<WeatherService>(
  (ref) => throw UnimplementedError('weatherServiceProvider must be overridden'),
);

final placeCandidateServiceProvider = Provider<PlaceCandidateService>(
  (ref) => throw UnimplementedError(
    'placeCandidateServiceProvider must be overridden',
  ),
);

final parkingCandidateServiceProvider = Provider<ParkingCandidateService>(
  (ref) => throw UnimplementedError(
    'parkingCandidateServiceProvider must be overridden',
  ),
);

final gmailReservationParserServiceProvider =
    Provider<GmailReservationParserService>(
  (ref) => throw UnimplementedError(
    'gmailReservationParserServiceProvider must be overridden',
  ),
);

final llmPatchGeneratorServiceProvider = Provider<LlmPatchGeneratorService>(
  (ref) => throw UnimplementedError(
    'llmPatchGeneratorServiceProvider must be overridden',
  ),
);

final timelineStorageServiceProvider = Provider<TimelineStorageService>(
  (ref) => throw UnimplementedError(
    'timelineStorageServiceProvider must be overridden',
  ),
);

final offlineSyncServiceProvider = Provider<OfflineSyncService>(
  (ref) =>
      throw UnimplementedError('offlineSyncServiceProvider must be overridden'),
);

final navigationLauncherServiceProvider = Provider<NavigationLauncherService>(
  (ref) => throw UnimplementedError(
    'navigationLauncherServiceProvider must be overridden',
  ),
);

final shareSnapshotCodecServiceProvider = Provider<ShareSnapshotCodecService>(
  (ref) => throw UnimplementedError(
    'shareSnapshotCodecServiceProvider must be overridden',
  ),
);

final deviceLocationServiceProvider = Provider<DeviceLocationService>(
  (ref) => PlatformLocationService(),
);

final addressResolverServiceProvider = Provider<AddressResolverService>(
  (ref) => HybridKoreaAddressResolverService(
    locationService: ref.watch(deviceLocationServiceProvider),
  ),
);

final googleMapsListImportServiceProvider =
    Provider<GoogleMapsListImportService>(
  (ref) => GoogleMapsListImportServiceImpl(),
);

// ---------------------------------------------------------------------------
// Trip Controller Provider
// ---------------------------------------------------------------------------

final tripControllerProvider = NotifierProvider<TripController, TripState>(
  TripController.new,
);

/// Authoritative Riverpod controller coordinating domain logic and UI state.
class TripController extends Notifier<TripState> {
  @override
  TripState build() => const TripState();

  WeatherService get _weatherService => ref.read(weatherServiceProvider);
  PlaceCandidateService get _placeService =>
      ref.read(placeCandidateServiceProvider);
  ParkingCandidateService get _parkingService =>
      ref.read(parkingCandidateServiceProvider);
  GmailReservationParserService get _gmailService =>
      ref.read(gmailReservationParserServiceProvider);
  LlmPatchGeneratorService get _llmService =>
      ref.read(llmPatchGeneratorServiceProvider);
  TimelineStorageService get _storageService =>
      ref.read(timelineStorageServiceProvider);
  OfflineSyncService get _syncService => ref.read(offlineSyncServiceProvider);
  NavigationLauncherService get _navService =>
      ref.read(navigationLauncherServiceProvider);
  ShareSnapshotCodecService get _shareCodec =>
      ref.read(shareSnapshotCodecServiceProvider);

  /// Loads persisted trip/archives/undo snapshot (or saves fallbacks) and refreshes weather.
  Future<void> initialize({
    TripPlan? fallbackTrip,
    List<TripPlan>? fallbackArchivedTrips,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      var trip = await _storageService.loadActiveTrip();
      if (trip == null && fallbackTrip != null) {
        trip = fallbackTrip;
        await _storageService.saveActiveTrip(trip);
      }
      var archives = await _storageService.loadArchivedTrips();
      if (archives.isEmpty &&
          fallbackArchivedTrips != null &&
          fallbackArchivedTrips.isNotEmpty) {
        archives = fallbackArchivedTrips
            .where((t) => trip == null || t.tripId != trip.tripId)
            .toList();
        if (archives.isNotEmpty) {
          await _storageService.saveArchivedTrips(archives);
        }
      }
      final undo = await _storageService.loadUndoSnapshot();
      final pendingItems = await _syncService.getPendingItems();

      state = state.copyWith(
        activeTrip: trip,
        archivedTrips: archives,
        undoSnapshot: undo,
        selectedDayIndex: 0,
        pendingSyncCount: pendingItems.length,
        isLoading: false,
      );

      if (trip != null) {
        await refreshWeather();
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: '여행 데이터를 불러오지 못했습니다: $e',
      );
    }
  }

  /// Replaces the active trip in state and persists it locally.
  Future<void> loadTrip(TripPlan trip) async {
    await _storageService.saveActiveTrip(trip);
    state = state.copyWith(
      activeTrip: trip,
      selectedDayIndex: 0,
      pendingPatch: null,
      pendingValidation: null,
      reservationDrafts: const <ReservationDraft>[],
      nearbyParkings: const <ParkingCandidate>[],
      inferencePhase: InferencePhase.idle,
      statusMessage: '"${trip.title}" 일정을 불러왔습니다.',
      errorMessage: null,
    );
    await refreshWeather();
  }

  /// Switches the active demo itinerary (e.g., 제주 ↔ 강릉) cleanly.
  Future<void> switchDemoTrip(TripPlan trip) => loadTrip(trip);

  void selectDay(int dayIndex) {
    final trip = state.activeTrip;
    if (trip == null) return;
    final clamped = dayIndex.clamp(0, trip.totalDays - 1);
    state = state.copyWith(
      selectedDayIndex: clamped,
      pendingPatch: null,
      pendingValidation: null,
      nearbyParkings: const <ParkingCandidate>[],
    );
  }

  Future<void> refreshWeather() async {
    final trip = state.activeTrip;
    if (trip == null) return;
    try {
      final snapshot = await _weatherService.fetchCurrentWeather(
        regionCode: trip.regionCode,
        forceRainSimulation: state.forceRainSimulation,
      );
      final updatedTriggers = Set<TriggerVariableChip>.from(
        state.selectedTriggers,
      );
      if (snapshot.isRainy) {
        updatedTriggers.add(TriggerVariableChip.rain);
      }
      state = state.copyWith(
        weather: snapshot,
        selectedTriggers: updatedTriggers,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: '날씨 정보를 가져오지 못했습니다: $e',
      );
    }
  }

  Future<void> toggleRainSimulation() async {
    final nextRain = !state.forceRainSimulation;
    final nextTriggers = Set<TriggerVariableChip>.from(state.selectedTriggers);
    if (nextRain) {
      nextTriggers.add(TriggerVariableChip.rain);
    } else {
      nextTriggers.remove(TriggerVariableChip.rain);
    }
    state = state.copyWith(
      forceRainSimulation: nextRain,
      selectedTriggers: nextTriggers,
      statusMessage: nextRain ? '비 옴 시뮬레이션이 켜졌습니다.' : '비 옴 시뮬레이션이 해제되었습니다.',
    );
    await refreshWeather();
  }

  Future<void> toggleOnline() async {
    final nextOnline = !state.isOnline;
    state = state.copyWith(
      isOnline: nextOnline,
      statusMessage: nextOnline ? '온라인 모드로 전환되었습니다.' : '오프라인 모드로 전환되었습니다.',
    );
    if (nextOnline) {
      await flushSyncQueue();
    }
  }

  void toggleTrigger(TriggerVariableChip chip) {
    final next = Set<TriggerVariableChip>.from(state.selectedTriggers);
    if (!next.add(chip)) {
      next.remove(chip);
    }
    state = state.copyWith(selectedTriggers: next);
  }

  void setTriggers(Set<TriggerVariableChip> triggers) {
    state = state.copyWith(
      selectedTriggers: Set<TriggerVariableChip>.from(triggers),
    );
  }

  Future<void> updateVehicleClass(VehicleSizeClass vehicleClass) async {
    final trip = state.activeTrip;
    if (trip == null) return;
    final updated = trip.copyWith(
      vehicleClass: vehicleClass,
      updatedAt: DateTime.now(),
    );
    await _storageService.saveActiveTrip(updated);
    state = state.copyWith(
      activeTrip: updated,
      statusMessage: '차량 크기가 "${vehicleClass.label}"(으)로 변경되었습니다.',
    );
  }

  Future<void> updateSearchRadius(double radiusKm) async {
    final trip = state.activeTrip;
    if (trip == null) return;
    final clamped = radiusKm.clamp(1.0, 50.0);
    final updated = trip.copyWith(
      searchRadiusKm: clamped,
      updatedAt: DateTime.now(),
    );
    await _storageService.saveActiveTrip(updated);
    state = state.copyWith(
      activeTrip: updated,
      statusMessage: '탐색 반경이 ${clamped.toStringAsFixed(0)}km로 설정되었습니다.',
    );
  }

  /// Runs pre-filtering -> LLM/fallback patch generation -> schema & constraint validation.
  Future<void> generatePlanBPatch({
    TimelineEvent? focusEvent,
    String? userPrompt,
  }) async {
    final trip = state.activeTrip;
    if (trip == null) return;

    final intent = KoreanPromptIntent.parse(userPrompt);
    final triggers = <TriggerVariableChip>{
      ...state.selectedTriggers,
      ...intent.triggers,
    };
    if (triggers.isEmpty) {
      if (state.forceRainSimulation || (state.weather?.isRainy ?? false)) {
        triggers.add(TriggerVariableChip.rain);
      } else if (!intent.requestsDrop &&
          intent.shiftMinutes == null &&
          intent.preferredCategory == null) {
        triggers.add(TriggerVariableChip.closedOrWait);
      }
    }

    final dayEvents = trip.eventsForDay(state.selectedDayIndex);
    final targetEvent = focusEvent ??
        dayEvents.cast<TimelineEvent?>().firstWhere(
              (e) => e != null && !e.isLocked,
              orElse: () => null,
            );
    final referenceCoord = targetEvent?.coord ??
        (dayEvents.isNotEmpty
            ? dayEvents.first.coord
            : const GeoCoord(lat: 33.4996, lng: 126.5312));
    final referenceTime = targetEvent?.startTime ??
        (dayEvents.isNotEmpty ? dayEvents.first.startTime : DateTime.now());

    state = state.copyWith(
      isLoading: true,
      inferencePhase: InferencePhase.inferringOnDevice,
      errorMessage: null,
      statusMessage: null,
      pendingPatch: null,
      pendingValidation: null,
    );

    try {
      final allPlaces =
          await _placeService.fetchCandidates(regionCode: trip.regionCode);
      final filteredPlaces = CandidatePreFilter.filterPlaces(
        candidates: allPlaces,
        dayEvents: dayEvents,
        referenceCoord: referenceCoord,
        vehicleClass: trip.vehicleClass,
        searchRadiusKm: trip.searchRadiusKm,
        triggers: triggers,
        referenceTime: referenceTime,
        targetEvent: targetEvent,
      );

      final nearbyParkings = await _parkingService.fetchParkingsNear(
        targetCoord: filteredPlaces.isNotEmpty
            ? filteredPlaces.first.coord
            : referenceCoord,
        vehicleClass: trip.vehicleClass,
      );

      final attempt = await _llmService.generatePatch(
        trip: trip,
        dayIndex: state.selectedDayIndex,
        triggers: triggers,
        filteredCandidates: filteredPlaces,
        nearbyParkings: nearbyParkings,
        focusEvent: targetEvent,
        userPrompt: intent.isEmpty ? null : intent.sanitizedPrompt,
      );

      state = state.copyWith(
        inferencePhase: InferencePhase.validatingConstraints,
      );

      final schemaResult = PatchSchemaValidator.validateRawJson(
        attempt.rawJson,
        fallbackTripId: trip.tripId,
        fallbackDayIndex: state.selectedDayIndex,
        fallbackTriggers: triggers.toList(),
        usedFallback: attempt.usedFallback,
      );

      if (!schemaResult.isValid || schemaResult.document == null) {
        state = state.copyWith(
          isLoading: false,
          inferencePhase: InferencePhase.failedSafeKeep,
          filteredCandidates: filteredPlaces,
          nearbyParkings: nearbyParkings,
          errorMessage:
              '대안 형식이 올바르지 않아 기존 일정을 유지합니다: ${schemaResult.errors.join(', ')}',
        );
        return;
      }

      final patchDoc = schemaResult.document!;
      final validation = TimelinePatchValidator.validate(
        dayEvents: dayEvents,
        patch: patchDoc,
        allowedCandidates: filteredPlaces,
        allowedParkings: nearbyParkings,
      );

      if (!validation.isValid) {
        state = state.copyWith(
          isLoading: false,
          inferencePhase: InferencePhase.failedSafeKeep,
          filteredCandidates: filteredPlaces,
          nearbyParkings: nearbyParkings,
          pendingPatch: patchDoc,
          pendingValidation: validation,
          errorMessage:
              '일정 제약 검증에 실패하여 기존 일정을 유지합니다: ${validation.errors.join(', ')}',
        );
        return;
      }

      state = state.copyWith(
        isLoading: false,
        inferencePhase: attempt.usedFallback
            ? InferencePhase.usingFallback
            : InferencePhase.completed,
        selectedTriggers: triggers,
        filteredCandidates: filteredPlaces,
        nearbyParkings: nearbyParkings,
        pendingPatch: patchDoc,
        pendingValidation: validation,
        statusMessage: attempt.usedFallback
            ? '로컬 규칙 기반으로 Plan B 대안을 준비했습니다.'
            : 'Plan B 대안 검토가 준비되었습니다.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        inferencePhase: InferencePhase.failedSafeKeep,
        errorMessage: '대안 생성 중 오류가 발생해 기존 일정을 유지합니다: $e',
      );
    }
  }

  /// Appends a `drop_event` for the validator's recommended FLEX event and re-validates.
  ///
  /// Never mutates `isLocked == true` (`LOCK`) events.
  bool applyRecommendedDropToPendingPatch() {
    final patch = state.pendingPatch;
    final validation = state.pendingValidation;
    final dropTarget = validation?.recommendedDropEvent;
    if (patch == null ||
        validation == null ||
        dropTarget == null ||
        dropTarget.isLocked) {
      return false;
    }

    final remainingOps = patch.operations
        .where((op) =>
            !(op.targetEventId == dropTarget.id &&
                op.op != PatchOpType.attachParking))
        .toList();
    final updatedOps = <PatchOperation>[
      ...remainingOps,
      PatchOperation(
        op: PatchOpType.dropEvent,
        targetEventId: dropTarget.id,
        reason: '고정 일정 마감 준수를 위해 권장 스킵 반영',
      ),
    ];

    final updatedPatch = patch.copyWith(
      operations: updatedOps,
      summary: '${patch.summary} · "${dropTarget.title}" 스킵 반영',
    );
    final revalidated = TimelinePatchValidator.validate(
      dayEvents: state.dayEvents,
      patch: updatedPatch,
      allowedCandidates: state.filteredCandidates,
      allowedParkings: state.nearbyParkings,
    );

    state = state.copyWith(
      pendingPatch: updatedPatch,
      pendingValidation: revalidated,
      statusMessage: revalidated.hasDeadlineOverrun
          ? '"${dropTarget.title}" 스킵이 반영되었지만 마감 초과가 남아 있습니다.'
          : '"${dropTarget.title}" 스킵이 반영되어 마감 충돌이 해소되었습니다.',
      errorMessage: null,
    );
    return true;
  }

  void clearPendingPatch() {
    state = state.copyWith(
      pendingPatch: null,
      pendingValidation: null,
      inferencePhase: InferencePhase.idle,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void cycleThemeMode() {
    final next = switch (state.themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    state = state.copyWith(themeMode: next);
  }

  TimelineEvent? consumePendingNavEvent() {
    final event = state.pendingNavEvent;
    if (event != null) {
      state = state.copyWith(pendingNavEvent: null);
    }
    return event;
  }

  Future<bool> applyPendingPatch({
    bool allowDeadlineOverrun = false,
    TimelineEvent? nextNavEvent,
  }) async {
    final trip = state.activeTrip;
    final validation = state.pendingValidation;
    if (trip == null || validation == null) return false;

    try {
      final result = PatchApplier.applyValidatedPatch(
        currentPlan: trip,
        dayIndex: state.selectedDayIndex,
        validation: validation,
        allowDeadlineOverrun: allowDeadlineOverrun,
      );

      await _storageService.saveUndoSnapshot(result.undoSnapshot);
      await _storageService.saveActiveTrip(result.updatedPlan);

      await _enqueueSyncTask(
        SyncTaskType.calendarPush,
        <String, dynamic>{
          'tripId': result.updatedPlan.tripId,
          'dayIndex': state.selectedDayIndex,
          'patchId': state.pendingPatch?.patchId ?? '',
        },
      );

      state = state.copyWith(
        activeTrip: result.updatedPlan,
        undoSnapshot: result.undoSnapshot,
        pendingPatch: null,
        pendingValidation: null,
        pendingNavEvent: nextNavEvent,
        inferencePhase: InferencePhase.idle,
        statusMessage: 'Plan B 일정이 적용되었습니다.',
        errorMessage: null,
      );
      return true;
    } on StateError catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  Future<void> undoLastPatch() async {
    final snapshot = state.undoSnapshot;
    if (snapshot == null) return;
    await _storageService.saveActiveTrip(snapshot);
    await _storageService.saveUndoSnapshot(null);
    state = state.copyWith(
      activeTrip: snapshot,
      undoSnapshot: null,
      statusMessage: '이전 일정으로 되돌렸습니다.',
      errorMessage: null,
    );
  }

  Future<void> scanGmailSamples() async {
    final existing = state.activeTrip?.events ?? const <TimelineEvent>[];
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final drafts =
          await _gmailService.scanSampleInbox(existingEvents: existing);
      state = state.copyWith(
        isLoading: false,
        reservationDrafts: drafts,
        statusMessage: '예약 메일 ${drafts.length}건을 불러왔습니다.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: '예약 메일 스캔에 실패했습니다: $e',
      );
    }
  }

  Future<ReservationDraft?> parseFreeformReservation(String rawText) async {
    final existing = state.activeTrip?.events ?? const <TimelineEvent>[];
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final draft = await _gmailService.parseFreeformText(
        rawText: rawText,
        existingEvents: existing,
      );
      if (draft != null) {
        state = state.copyWith(
          isLoading: false,
          reservationDrafts: <ReservationDraft>[
            draft,
            ...state.reservationDrafts,
          ],
          statusMessage: '"${draft.title}" 예약 초안을 추가했습니다.',
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: '텍스트에서 예약 정보를 추출하지 못했습니다.',
        );
      }
      return draft;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: '예약 텍스트 분석에 실패했습니다: $e',
      );
      return null;
    }
  }

  void toggleDraftSelection(String draftId) {
    final updated = state.reservationDrafts.map((draft) {
      if (draft.id != draftId) return draft;
      return draft.copyWith(selectedForLock: !draft.selectedForLock);
    }).toList();
    state = state.copyWith(reservationDrafts: updated);
  }

  Future<int> confirmSelectedDraftsAsLocks() async {
    final trip = state.activeTrip;
    if (trip == null) return 0;

    final selected = state.reservationDrafts
        .where((d) => d.selectedForLock && !d.isDuplicate)
        .toList();
    if (selected.isEmpty) return 0;

    final newEvents = List<TimelineEvent>.from(trip.events);
    VehicleSizeClass nextVehicleClass = trip.vehicleClass;

    for (final draft in selected) {
      final dayOffset = draft.startTime
          .difference(
            DateTime(
              trip.startDate.year,
              trip.startDate.month,
              trip.startDate.day,
            ),
          )
          .inDays;
      final clampedDay = dayOffset.clamp(0, trip.totalDays - 1);
      newEvents.add(draft.toLockedEvent(dayIndex: clampedDay));
      if (draft.detectedVehicleClass != null) {
        nextVehicleClass = draft.detectedVehicleClass!;
      }
    }

    newEvents.sort((a, b) {
      final dayCmp = a.dayIndex.compareTo(b.dayIndex);
      if (dayCmp != 0) return dayCmp;
      return a.startTime.compareTo(b.startTime);
    });

    final updatedTrip = trip.copyWith(
      events: newEvents,
      vehicleClass: nextVehicleClass,
      updatedAt: DateTime.now(),
    );

    await _storageService.saveUndoSnapshot(trip);
    await _storageService.saveActiveTrip(updatedTrip);

    state = state.copyWith(
      activeTrip: updatedTrip,
      undoSnapshot: trip,
      reservationDrafts: const <ReservationDraft>[],
      statusMessage: '선택한 예약 ${selected.length}건을 LOCK 일정으로 고정했습니다.',
    );
    return selected.length;
  }

  Future<List<ParkingCandidate>> fetchParkingsForEvent(
    TimelineEvent event,
  ) async {
    final trip = state.activeTrip;
    final vehicleClass = trip?.vehicleClass ?? VehicleSizeClass.sedan;
    try {
      final list = await _parkingService.fetchParkingsNear(
        targetCoord: event.coord,
        vehicleClass: vehicleClass,
      );
      state = state.copyWith(nearbyParkings: list);
      return list;
    } catch (e) {
      state = state.copyWith(
        errorMessage: '인근 주차장 정보를 불러오지 못했습니다: $e',
      );
      return const <ParkingCandidate>[];
    }
  }

  Future<void> attachParkingToEvent({
    required String eventId,
    required ParkingCandidate parking,
  }) async {
    final trip = state.activeTrip;
    if (trip == null) return;

    final updatedEvents = trip.events.map((e) {
      if (e.id != eventId) return e;
      return e.copyWith(attachedParking: parking);
    }).toList();

    final updatedTrip = trip.copyWith(
      events: updatedEvents,
      updatedAt: DateTime.now(),
    );
    await _storageService.saveUndoSnapshot(trip);
    await _storageService.saveActiveTrip(updatedTrip);

    state = state.copyWith(
      activeTrip: updatedTrip,
      undoSnapshot: trip,
      statusMessage: '"${parking.name}" 주차장을 연결했습니다.',
    );
  }

  Future<bool> launchNavigation({
    required NavAppType appType,
    required TimelineEvent event,
  }) async {
    final useQuerySearch =
        event.isApproximateLocation && event.attachedParking == null;
    final regionCode = state.activeTrip?.regionCode.toUpperCase() ?? '';
    final regionPrefix = switch (regionCode) {
      'JEJU' => '제주',
      'GANGNEUNG' => '강릉',
      'KYUSHU' || 'FUKUOKA' => '福岡',
      'NAGASAKI' => '長崎',
      'SAGA' => '佐賀',
      _ => '',
    };
    final searchQuery = useQuerySearch
        ? '$regionPrefix ${event.title}'.trim()
        : null;

    final launched = await _navService.launchNavigation(
      appType: appType,
      destination: event.navigationTargetCoord,
      destinationName: event.navigationTargetName,
      preferQuerySearch: useQuerySearch,
      searchQuery: searchQuery,
    );
    if (!launched) {
      state = state.copyWith(
        errorMessage: '${appType.label} 앱을 열지 못했습니다. 설치 여부를 확인해 주세요.',
      );
    }
    return launched;
  }

  String encodeActiveTripShareToken() {
    final trip = state.activeTrip;
    if (trip == null) {
      throw StateError('공유할 활성 여행 일정이 없습니다.');
    }
    return _shareCodec.encodeTrip(trip);
  }

  TripPlan decodeShareToken(String token) {
    return _shareCodec.decodeTrip(token);
  }

  Future<SyncFlushResult> flushSyncQueue() async {
    final result = await _syncService.flushQueue(isOnline: state.isOnline);
    state = state.copyWith(pendingSyncCount: result.remainingCount);
    return result;
  }

  void clearMessages() {
    state = state.copyWith(statusMessage: null, errorMessage: null);
  }

  // ---------------------------------------------------------------------------
  // Full Event, Draft, Multi-Trip Archive CRUD & Memory Search
  // ---------------------------------------------------------------------------

  Future<void> addTimelineEvent(TimelineEvent event) async {
    final trip = state.activeTrip;
    if (trip == null) return;

    final clampedDay = event.dayIndex.clamp(0, trip.totalDays - 1);
    final sanitized = event.copyWith(
      dayIndex: clampedDay,
      tags: MoodTileCatalog.sanitizeTags(event.tags),
    );
    final updatedEvents = <TimelineEvent>[...trip.events, sanitized]
      ..sort(_compareEvents);
    final updatedTrip = trip.copyWith(
      events: updatedEvents,
      updatedAt: DateTime.now(),
    );

    await _storageService.saveUndoSnapshot(trip);
    await _storageService.saveActiveTrip(updatedTrip);

    state = state.copyWith(
      activeTrip: updatedTrip,
      undoSnapshot: trip,
      statusMessage: '"${sanitized.title}" 일정을 추가했습니다.',
      errorMessage: null,
    );
  }

  Future<void> updateTimelineEvent(TimelineEvent event) async {
    final trip = state.activeTrip;
    if (trip == null) return;
    if (!trip.events.any((e) => e.id == event.id)) return;

    final clampedDay = event.dayIndex.clamp(0, trip.totalDays - 1);
    final sanitized = event.copyWith(
      dayIndex: clampedDay,
      tags: MoodTileCatalog.sanitizeTags(event.tags),
    );
    final updatedEvents = trip.events
        .map((e) => e.id == sanitized.id ? sanitized : e)
        .toList()
      ..sort(_compareEvents);
    final updatedTrip = trip.copyWith(
      events: updatedEvents,
      updatedAt: DateTime.now(),
    );

    await _storageService.saveUndoSnapshot(trip);
    await _storageService.saveActiveTrip(updatedTrip);

    state = state.copyWith(
      activeTrip: updatedTrip,
      undoSnapshot: trip,
      statusMessage: '"${sanitized.title}" 일정을 수정했습니다.',
      errorMessage: null,
    );
  }

  Future<bool> deleteTimelineEvent(String eventId) async {
    final trip = state.activeTrip;
    if (trip == null) return false;
    final idx = trip.events.indexWhere((e) => e.id == eventId);
    if (idx == -1) return false;

    final removed = trip.events[idx];
    final updatedEvents = List<TimelineEvent>.from(trip.events)..removeAt(idx);
    final updatedTrip = trip.copyWith(
      events: updatedEvents,
      updatedAt: DateTime.now(),
    );

    await _storageService.saveUndoSnapshot(trip);
    await _storageService.saveActiveTrip(updatedTrip);

    state = state.copyWith(
      activeTrip: updatedTrip,
      undoSnapshot: trip,
      lastDeletedEvent: removed,
      statusMessage: '"${removed.title}" 일정을 삭제했습니다.',
      errorMessage: null,
    );
    return true;
  }

  Future<void> undoLastDeleteEvent() async {
    final deleted = state.lastDeletedEvent;
    final snapshot = state.undoSnapshot;
    if (deleted != null && snapshot != null) {
      await _storageService.saveActiveTrip(snapshot);
      await _storageService.saveUndoSnapshot(null);
      state = state.copyWith(
        activeTrip: snapshot,
        undoSnapshot: null,
        lastDeletedEvent: null,
        statusMessage: '"${deleted.title}" 일정을 복원했습니다.',
        errorMessage: null,
      );
      return;
    }
    await undoLastPatch();
  }

  Future<void> toggleEventLock(String eventId) async {
    final trip = state.activeTrip;
    if (trip == null) return;
    final idx = trip.events.indexWhere((e) => e.id == eventId);
    if (idx == -1) return;

    final current = trip.events[idx];
    final toggled = current.copyWith(isLocked: !current.isLocked);
    final updatedEvents = List<TimelineEvent>.from(trip.events);
    updatedEvents[idx] = toggled;
    final updatedTrip = trip.copyWith(
      events: updatedEvents,
      updatedAt: DateTime.now(),
    );

    await _storageService.saveUndoSnapshot(trip);
    await _storageService.saveActiveTrip(updatedTrip);

    state = state.copyWith(
      activeTrip: updatedTrip,
      undoSnapshot: trip,
      statusMessage: toggled.isLocked
          ? '"${toggled.title}"을(를) LOCK으로 고정했습니다.'
          : '"${toggled.title}"의 LOCK을 해제했습니다.',
      errorMessage: null,
    );
  }

  void updateReservationDraft(ReservationDraft draft) {
    final sanitized = draft.copyWith(
      tags: MoodTileCatalog.sanitizeTags(draft.tags),
    );
    final updated = state.reservationDrafts
        .map((d) => d.id == sanitized.id ? sanitized : d)
        .toList();
    state = state.copyWith(reservationDrafts: updated);
  }

  void deleteReservationDraft(String draftId) {
    final updated =
        state.reservationDrafts.where((d) => d.id != draftId).toList();
    state = state.copyWith(reservationDrafts: updated);
  }

  /// Creates a new trip and archives the current active trip so nothing is lost.
  Future<TripPlan> createNewTrip({
    required String title,
    required String regionCode,
    required DateTime startDate,
    required int totalDays,
    VehicleSizeClass vehicleClass = VehicleSizeClass.sedan,
    double searchRadiusKm = 8.0,
  }) async {
    final now = DateTime.now();
    final safeTitle = title.trim().isEmpty ? '새 여행 일정' : title.trim();
    final safeDays = totalDays.clamp(1, 30);
    final newTrip = TripPlan(
      tripId: 'trip_${now.microsecondsSinceEpoch}',
      title: safeTitle,
      regionCode: regionCode.trim().isEmpty ? 'JEJU' : regionCode.trim(),
      startDate: DateTime(startDate.year, startDate.month, startDate.day),
      totalDays: safeDays,
      vehicleClass: vehicleClass,
      searchRadiusKm: searchRadiusKm.clamp(1.0, 50.0),
      events: const <TimelineEvent>[],
      updatedAt: now,
    );

    final nextArchives = List<TripPlan>.from(state.archivedTrips);
    final prevActive = state.activeTrip;
    if (prevActive != null &&
        !nextArchives.any((t) => t.tripId == prevActive.tripId)) {
      nextArchives.insert(0, prevActive);
    }

    await _storageService.saveArchivedTrips(nextArchives);
    await _storageService.saveActiveTrip(newTrip);
    await _storageService.saveUndoSnapshot(null);

    state = state.copyWith(
      activeTrip: newTrip,
      archivedTrips: nextArchives,
      undoSnapshot: null,
      lastDeletedEvent: null,
      selectedDayIndex: 0,
      pendingPatch: null,
      pendingValidation: null,
      reservationDrafts: const <ReservationDraft>[],
      nearbyParkings: const <ParkingCandidate>[],
      inferencePhase: InferencePhase.idle,
      statusMessage: '"$safeTitle" 새 여행을 만들었습니다.',
      errorMessage: null,
    );
    await refreshWeather();
    return newTrip;
  }

  Future<void> updateActiveTripMetadata({
    String? title,
    String? regionCode,
    DateTime? startDate,
    int? totalDays,
    VehicleSizeClass? vehicleClass,
    double? searchRadiusKm,
  }) async {
    final trip = state.activeTrip;
    if (trip == null) return;

    final nextDays = (totalDays ?? trip.totalDays).clamp(1, 30);
    final clampedDayIndex = state.selectedDayIndex.clamp(0, nextDays - 1);
    final updated = trip.copyWith(
      title: title != null && title.trim().isNotEmpty
          ? title.trim()
          : trip.title,
      regionCode: regionCode != null && regionCode.trim().isNotEmpty
          ? regionCode.trim()
          : trip.regionCode,
      startDate: startDate != null
          ? DateTime(startDate.year, startDate.month, startDate.day)
          : trip.startDate,
      totalDays: nextDays,
      vehicleClass: vehicleClass ?? trip.vehicleClass,
      searchRadiusKm:
          (searchRadiusKm ?? trip.searchRadiusKm).clamp(1.0, 50.0),
      updatedAt: DateTime.now(),
    );

    await _storageService.saveActiveTrip(updated);
    state = state.copyWith(
      activeTrip: updated,
      selectedDayIndex: clampedDayIndex,
      statusMessage: '여행 정보를 수정했습니다.',
      errorMessage: null,
    );
    if (regionCode != null && regionCode != trip.regionCode) {
      await refreshWeather();
    }
  }

  /// Swaps the current active trip into [archivedTrips] and activates [tripId].
  Future<bool> activateArchivedTrip(String tripId) async {
    final idx = state.archivedTrips.indexWhere((t) => t.tripId == tripId);
    if (idx == -1) return false;

    final target = state.archivedTrips[idx];
    final nextArchives = List<TripPlan>.from(state.archivedTrips)
      ..removeAt(idx);
    final prevActive = state.activeTrip;
    if (prevActive != null &&
        prevActive.tripId != target.tripId &&
        !nextArchives.any((t) => t.tripId == prevActive.tripId)) {
      nextArchives.insert(0, prevActive);
    }

    await _storageService.saveArchivedTrips(nextArchives);
    await _storageService.saveActiveTrip(target);
    await _storageService.saveUndoSnapshot(null);

    state = state.copyWith(
      activeTrip: target,
      archivedTrips: nextArchives,
      undoSnapshot: null,
      lastDeletedEvent: null,
      selectedDayIndex: 0,
      pendingPatch: null,
      pendingValidation: null,
      reservationDrafts: const <ReservationDraft>[],
      nearbyParkings: const <ParkingCandidate>[],
      inferencePhase: InferencePhase.idle,
      statusMessage: '"${target.title}" 일정을 열었습니다.',
      errorMessage: null,
    );
    await refreshWeather();
    return true;
  }

  Future<bool> deleteArchivedTrip(String tripId) async {
    final exists = state.archivedTrips.any((t) => t.tripId == tripId);
    if (!exists) return false;

    final nextArchives =
        state.archivedTrips.where((t) => t.tripId != tripId).toList();
    await _storageService.saveArchivedTrips(nextArchives);
    state = state.copyWith(
      archivedTrips: nextArchives,
      statusMessage: '보관된 여행 일정을 삭제했습니다.',
      errorMessage: null,
    );
    return true;
  }

  void setMemorySearchQuery(String query) {
    state = state.copyWith(memorySearchQuery: query);
  }

  void toggleMemoryTag(String tag) {
    final cleaned = tag.trim();
    if (cleaned.isEmpty) return;
    final next = Set<String>.from(state.selectedMemoryTags);
    if (!next.add(cleaned)) {
      next.remove(cleaned);
    }
    state = state.copyWith(selectedMemoryTags: next);
  }

  void clearMemoryFilters() {
    state = state.copyWith(
      memorySearchQuery: '',
      selectedMemoryTags: const <String>{},
    );
  }

  /// Parses a Google Maps shared list link and stages its preview in state.
  Future<GoogleMapsListImportPreview?> previewGoogleMapsSharedList(
    String sharedUrlOrText,
  ) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final service = ref.read(googleMapsListImportServiceProvider);
      final preview = await service.parseSharedList(
        sharedUrlOrText: sharedUrlOrText,
        isOnline: state.isOnline,
      );
      state = state.copyWith(
        isLoading: false,
        importedGoogleMapsPreview: preview,
        statusMessage: preview.noticeMessageKo ??
            '"${preview.title}" (${preview.items.length}곳) 미리보기가 준비되었습니다.',
        errorMessage: null,
      );
      return preview;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: '구글 지도 리스트 불러오기 실패: $e',
      );
      return null;
    }
  }

  /// Applies the staged Google Maps Plan A preview as the active trip and
  /// archives the outgoing active trip so nothing is lost.
  Future<bool> applyImportedGoogleMapsPlanA() async {
    final preview = state.importedGoogleMapsPreview;
    if (preview == null) return false;

    final nextTrip = preview.draftPlan.copyWith(updatedAt: DateTime.now());
    final nextArchives = List<TripPlan>.from(state.archivedTrips);
    nextArchives.removeWhere((t) => t.tripId == nextTrip.tripId);
    final prevActive = state.activeTrip;
    if (prevActive != null &&
        prevActive.tripId != nextTrip.tripId &&
        !nextArchives.any((t) => t.tripId == prevActive.tripId)) {
      nextArchives.insert(0, prevActive);
    }

    await _storageService.saveArchivedTrips(nextArchives);
    await _storageService.saveActiveTrip(nextTrip);
    await _storageService.saveUndoSnapshot(null);

    state = state.copyWith(
      activeTrip: nextTrip,
      archivedTrips: nextArchives,
      undoSnapshot: null,
      lastDeletedEvent: null,
      selectedDayIndex: 0,
      importedGoogleMapsPreview: null,
      pendingPatch: null,
      pendingValidation: null,
      reservationDrafts: const <ReservationDraft>[],
      nearbyParkings: const <ParkingCandidate>[],
      inferencePhase: InferencePhase.idle,
      statusMessage: '"${nextTrip.title}" 일정을 Plan A로 적용했습니다.',
      errorMessage: null,
    );
    await refreshWeather();
    return true;
  }

  void clearGoogleMapsPreview() {
    state = state.copyWith(importedGoogleMapsPreview: null);
  }

  static int _compareEvents(TimelineEvent a, TimelineEvent b) {
    final dayCmp = a.dayIndex.compareTo(b.dayIndex);
    if (dayCmp != 0) return dayCmp;
    return a.startTime.compareTo(b.startTime);
  }

  Future<void> _enqueueSyncTask(
    SyncTaskType type,
    Map<String, dynamic> payload,
  ) async {
    final now = DateTime.now();
    await _syncService.enqueue(
      SyncQueueItem(
        id: 'sync_${now.microsecondsSinceEpoch}',
        type: type,
        payload: payload,
        nextRetryAt: now,
        createdAt: now,
      ),
    );
    final result = await _syncService.flushQueue(isOnline: state.isOnline);
    state = state.copyWith(pendingSyncCount: result.remainingCount);
  }
}
