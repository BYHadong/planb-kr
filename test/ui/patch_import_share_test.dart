import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/state/trip_state.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/parking_candidate.dart';
import 'package:plan_b_trip/domain/models/patch_models.dart';
import 'package:plan_b_trip/domain/models/place_candidate.dart';
import 'package:plan_b_trip/domain/models/reservation_draft.dart';
import 'package:plan_b_trip/domain/models/sync_queue_item.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:plan_b_trip/domain/models/weather_snapshot.dart';
import 'package:plan_b_trip/domain/repositories/service_contracts.dart';
import 'package:plan_b_trip/ui/import_lock/import_lock_screen.dart';
import 'package:plan_b_trip/ui/patch_review/patch_review_screen.dart';
import 'package:plan_b_trip/ui/shared_view/shared_read_only_screen.dart';

// ---------------------------------------------------------------------------
// Minimal fake services for widget tests
// ---------------------------------------------------------------------------

class _FakeWeatherService implements WeatherService {
  @override
  Future<WeatherSnapshot> fetchCurrentWeather({
    required String regionCode,
    required bool forceRainSimulation,
  }) async {
    return WeatherSnapshot(
      condition: forceRainSimulation
          ? WeatherCondition.rain
          : WeatherCondition.sunny,
      precipitationProb: forceRainSimulation ? 80 : 10,
      tempCelsius: 19,
      regionLabel: '제주',
      updatedAt: DateTime(2026, 10, 18, 9, 0),
    );
  }
}

class _FakePlaceService implements PlaceCandidateService {
  @override
  Future<List<PlaceCandidate>> fetchCandidates({
    required String regionCode,
  }) async =>
      const <PlaceCandidate>[];
}

class _FakeParkingService implements ParkingCandidateService {
  @override
  Future<List<ParkingCandidate>> fetchParkingsNear({
    required GeoCoord targetCoord,
    required VehicleSizeClass vehicleClass,
    double maxWalkMeters = 1000,
  }) async =>
      const <ParkingCandidate>[];
}

class _FakeGmailService implements GmailReservationParserService {
  _FakeGmailService({this.drafts = const <ReservationDraft>[]});

  final List<ReservationDraft> drafts;

  @override
  Future<List<ReservationDraft>> scanSampleInbox({
    required List<TimelineEvent> existingEvents,
  }) async =>
      drafts;

  @override
  Future<ReservationDraft?> parseFreeformText({
    required String rawText,
    required List<TimelineEvent> existingEvents,
  }) async {
    if (rawText.trim().isEmpty) return null;
    return ReservationDraft(
      id: 'draft_manual',
      source: ReservationSource.manual,
      title: '수동 등록 숙소',
      category: EventCategory.accommodation,
      startTime: DateTime(2026, 10, 18, 15, 0),
      endTime: DateTime(2026, 10, 19, 11, 0),
      address: '제주시 연동 123',
      coord: const GeoCoord(lat: 33.489, lng: 126.498),
      reservationCode: 'MAN-001',
      usedLlmFallbackParser: true,
    );
  }
}

class _FakeLlmService implements LlmPatchGeneratorService {
  @override
  Future<LlmPatchAttemptResult> generatePatch({
    required TripPlan trip,
    required int dayIndex,
    required Set<TriggerVariableChip> triggers,
    required List<PlaceCandidate> filteredCandidates,
    required List<ParkingCandidate> nearbyParkings,
    TimelineEvent? focusEvent,
    String? userPrompt,
  }) async {
    return const LlmPatchAttemptResult(
      rawJson: '{}',
      usedFallback: true,
      phase: InferencePhase.failedSafeKeep,
    );
  }
}

class _FakeStorageService implements TimelineStorageService {
  TripPlan? savedTrip;
  TripPlan? savedUndo;
  List<TripPlan> savedArchives = <TripPlan>[];

  @override
  Future<TripPlan?> loadActiveTrip() async => savedTrip;

  @override
  Future<void> saveActiveTrip(TripPlan trip) async {
    savedTrip = trip;
  }

  @override
  Future<TripPlan?> loadUndoSnapshot() async => savedUndo;

  @override
  Future<void> saveUndoSnapshot(TripPlan? snapshot) async {
    savedUndo = snapshot;
  }

  @override
  Future<List<TripPlan>> loadArchivedTrips() async => savedArchives;

  @override
  Future<void> saveArchivedTrips(List<TripPlan> trips) async {
    savedArchives = List<TripPlan>.from(trips);
  }

  @override
  Future<void> clearAll() async {
    savedTrip = null;
    savedUndo = null;
    savedArchives = <TripPlan>[];
  }
}

class _FakeOfflineSyncService implements OfflineSyncService {
  final List<SyncQueueItem> items = <SyncQueueItem>[];

  @override
  Future<List<SyncQueueItem>> getPendingItems() async =>
      List<SyncQueueItem>.unmodifiable(items);

  @override
  Future<void> enqueue(SyncQueueItem item) async {
    items.add(item);
  }

  @override
  Future<SyncFlushResult> flushQueue({required bool isOnline}) async {
    if (isOnline) {
      final count = items.length;
      items.clear();
      return SyncFlushResult(
        flushedCount: count,
        remainingCount: 0,
        failedCount: 0,
      );
    }
    return SyncFlushResult(
      flushedCount: 0,
      remainingCount: items.length,
      failedCount: 0,
    );
  }
}

class _FakeNavService implements NavigationLauncherService {
  NavAppType? lastLaunchedApp;
  String? lastDestinationName;

  @override
  Uri buildNavigationUri({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) {
    return Uri.parse('https://example.com/nav?name=$destinationName');
  }

  @override
  Future<bool> launchNavigation({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) async {
    lastLaunchedApp = appType;
    lastDestinationName = destinationName;
    return true;
  }
}

class _FakeShareCodecService implements ShareSnapshotCodecService {
  @override
  String encodeTrip(TripPlan trip) {
    return base64UrlEncode(utf8.encode(jsonEncode(trip.toJson())));
  }

  @override
  TripPlan decodeTrip(String encodedToken) {
    final decoded = utf8.decode(base64Url.decode(encodedToken));
    return TripPlan.fromJson(jsonDecode(decoded) as Map<String, dynamic>);
  }
}

class _PreloadedTripController extends TripController {
  _PreloadedTripController(this._initial);

  final TripState _initial;

  @override
  TripState build() => _initial;
}

// ---------------------------------------------------------------------------
// Fixtures
// ---------------------------------------------------------------------------

TripPlan _buildSampleTrip() {
  final day = DateTime(2026, 10, 18);
  return TripPlan(
    tripId: 'trip_jeju_1',
    title: '제주 가을 렌터카 여행',
    regionCode: 'jeju',
    startDate: day,
    totalDays: 2,
    vehicleClass: VehicleSizeClass.sedan,
    searchRadiusKm: 10.0,
    updatedAt: day,
    events: <TimelineEvent>[
      TimelineEvent(
        id: 'ev_outdoor',
        dayIndex: 0,
        title: '애월 해안도로 산책',
        subtitle: '야외 명소',
        category: EventCategory.attraction,
        startTime: DateTime(2026, 10, 18, 12, 0),
        endTime: DateTime(2026, 10, 18, 13, 30),
        coord: const GeoCoord(lat: 33.462, lng: 126.310),
        address: '제주시 애월읍 해안로',
        isLocked: false,
        isIndoor: false,
        priority: 3,
      ),
      TimelineEvent(
        id: 'ev_cafe',
        dayIndex: 0,
        title: '노을 전망 카페',
        subtitle: '여유 일정',
        category: EventCategory.cafe,
        startTime: DateTime(2026, 10, 18, 14, 0),
        endTime: DateTime(2026, 10, 18, 15, 0),
        coord: const GeoCoord(lat: 33.470, lng: 126.340),
        address: '제주시 애월읍 카페거리',
        isLocked: false,
        isIndoor: true,
        priority: 1,
      ),
      TimelineEvent(
        id: 'ev_lock_return',
        dayIndex: 0,
        title: '렌터카 반납',
        subtitle: '예약번호 RENT-999 · Gmail 렌터카',
        category: EventCategory.carRental,
        startTime: DateTime(2026, 10, 18, 17, 0),
        endTime: DateTime(2026, 10, 18, 17, 30),
        coord: const GeoCoord(lat: 33.506, lng: 126.493),
        address: '제주공항 렌터카 하우스',
        isLocked: true,
        isIndoor: true,
        priority: 5,
        source: ReservationSource.gmailCarRental,
        reservationCode: 'RENT-999',
      ),
    ],
  );
}

PlaceCandidate _buildIndoorCandidate() {
  return const PlaceCandidate(
    id: 'cand_indoor_1',
    name: '제주 실내 향토 밥집',
    category: EventCategory.restaurant,
    isIndoor: true,
    isOpenNow: true,
    operatingHoursText: '11:00 - 20:00',
    closedDays: <String>[],
    coord: GeoCoord(lat: 33.468, lng: 126.322),
    address: '제주시 애월읍 중앙로 12',
    typicalStayMinutes: 60,
    hasDedicatedParking: true,
    supportedVehicles: VehicleSizeClass.values,
    tags: <String>['실내', '주차 가능'],
  );
}

Widget _wrapScreen({
  required Widget child,
  required TripState initialState,
  GmailReservationParserService? gmailService,
  _FakeStorageService? storageService,
}) {
  return ProviderScope(
    overrides: [
      weatherServiceProvider.overrideWithValue(_FakeWeatherService()),
      placeCandidateServiceProvider.overrideWithValue(_FakePlaceService()),
      parkingCandidateServiceProvider.overrideWithValue(_FakeParkingService()),
      gmailReservationParserServiceProvider.overrideWithValue(
        gmailService ?? _FakeGmailService(),
      ),
      llmPatchGeneratorServiceProvider.overrideWithValue(_FakeLlmService()),
      timelineStorageServiceProvider.overrideWithValue(
        storageService ?? _FakeStorageService(),
      ),
      offlineSyncServiceProvider.overrideWithValue(_FakeOfflineSyncService()),
      navigationLauncherServiceProvider.overrideWithValue(_FakeNavService()),
      shareSnapshotCodecServiceProvider.overrideWithValue(
        _FakeShareCodecService(),
      ),
      tripControllerProvider.overrideWith(
        () => _PreloadedTripController(initialState),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: child,
    ),
  );
}

void main() {
  group('PatchReviewScreen', () {
    testWidgets('renders REPLACE, SHIFT, DROP diff cards and applies patch',
        (tester) async {
      final trip = _buildSampleTrip();
      final candidate = _buildIndoorCandidate();
      final storage = _FakeStorageService()..savedTrip = trip;

      final patch = TimelinePatchDocument(
        patchId: 'patch_1',
        tripId: trip.tripId,
        dayIndex: 0,
        triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
        summary: '비 예보로 야외 일정을 실내 식당으로 교체합니다.',
        operations: const <PatchOperation>[
          PatchOperation(
            op: PatchOpType.replaceEvent,
            targetEventId: 'ev_outdoor',
            candidateId: 'cand_indoor_1',
            reason: '우천 대비 실내 식당 대체',
          ),
          PatchOperation(
            op: PatchOpType.shiftEvent,
            targetEventId: 'ev_cafe',
            deltaMinutes: 35,
            reason: '이전 일정 이동 시간 반영',
          ),
          PatchOperation(
            op: PatchOpType.dropEvent,
            targetEventId: 'ev_cafe',
            reason: '우선순위 낮은 카페 스킵 제안',
          ),
        ],
        createdAt: DateTime(2026, 10, 18, 11, 0),
      );

      final validation = PatchValidationResult(
        isValid: true,
        diffItems: const <PatchDiffItem>[
          PatchDiffItem(
            opType: PatchOpType.replaceEvent,
            targetEventId: 'ev_outdoor',
            beforeLabel: '애월 해안도로 산책',
            afterLabel: '제주 실내 향토 밥집',
            reason: '우천 대비 실내 식당 대체',
          ),
          PatchDiffItem(
            opType: PatchOpType.shiftEvent,
            targetEventId: 'ev_cafe',
            beforeLabel: '노을 전망 카페 (14:00)',
            afterLabel: '노을 전망 카페 (14:35)',
            reason: '이전 일정 이동 시간 반영',
          ),
          PatchDiffItem(
            opType: PatchOpType.dropEvent,
            targetEventId: 'ev_cafe',
            beforeLabel: '노을 전망 카페',
            afterLabel: '일정 제외 제안',
            reason: '우선순위 낮은 카페 스킵 제안',
          ),
        ],
        previewEvents: <TimelineEvent>[
          trip.events.first.copyWith(title: candidate.name, isIndoor: true),
          trip.events.last,
        ],
      );

      await tester.pumpWidget(
        _wrapScreen(
          storageService: storage,
          initialState: TripState(
            activeTrip: trip,
            pendingPatch: patch,
            pendingValidation: validation,
            filteredCandidates: <PlaceCandidate>[candidate],
          ),
          child: const PatchReviewScreen(),
        ),
      );

      expect(find.text('REPLACE'), findsOneWidget);
      expect(find.text('SHIFT'), findsOneWidget);
      expect(find.text('+35분'), findsOneWidget);
      expect(find.text('영업 중'), findsOneWidget);
      expect(find.text('실내'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('DROP'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('DROP'), findsOneWidget);
      expect(find.text('적용 & 다음 일정 길찾기'), findsOneWidget);

      await tester.tap(find.text('적용 & 다음 일정 길찾기'));
      await tester.pumpAndSettle();

      expect(storage.savedTrip, isNotNull);
      expect(
        storage.savedTrip!.events.any((e) => e.title == candidate.name),
        isTrue,
      );
    });

    testWidgets(
        'shows deadline overrun warning banner with 스킵 and 마감 연장 확인 choices',
        (tester) async {
      final trip = _buildSampleTrip();
      final storage = _FakeStorageService()..savedTrip = trip;

      final patch = TimelinePatchDocument(
        patchId: 'patch_warn',
        tripId: trip.tripId,
        dayIndex: 0,
        triggerChips: const <TriggerVariableChip>[TriggerVariableChip.rain],
        summary: '마감 시간 초과 주의가 필요한 패치',
        operations: const <PatchOperation>[
          PatchOperation(
            op: PatchOpType.shiftEvent,
            targetEventId: 'ev_cafe',
            deltaMinutes: 40,
            reason: '이동 시간 지연',
          ),
        ],
        createdAt: DateTime(2026, 10, 18, 11, 0),
      );

      final validation = PatchValidationResult(
        isValid: true,
        hasDeadlineOverrun: true,
        overrunMinutes: 25,
        conflictingLockEvent: trip.events.last,
        recommendedDropEvent: trip.events[1],
        warnings: const <String>['렌터카 반납 시각보다 25분 늦어집니다.'],
        diffItems: const <PatchDiffItem>[
          PatchDiffItem(
            opType: PatchOpType.shiftEvent,
            targetEventId: 'ev_cafe',
            beforeLabel: '노을 전망 카페',
            afterLabel: '노을 전망 카페 (+40분)',
            reason: '이동 시간 지연',
          ),
        ],
        previewEvents: trip.events,
      );

      await tester.pumpWidget(
        _wrapScreen(
          storageService: storage,
          initialState: TripState(
            activeTrip: trip,
            pendingPatch: patch,
            pendingValidation: validation,
          ),
          child: const PatchReviewScreen(),
        ),
      );

      expect(find.text('스킵'), findsOneWidget);
      expect(find.text('마감 연장 확인'), findsOneWidget);
      expect(find.textContaining('25분'), findsWidgets);

      await tester.tap(find.text('마감 연장 확인'));
      await tester.pumpAndSettle();

      expect(find.text('마감 연장 확인됨'), findsOneWidget);
    });

    testWidgets('shows safe rollback message when validation fails or empty',
        (tester) async {
      final trip = _buildSampleTrip();

      await tester.pumpWidget(
        _wrapScreen(
          initialState: TripState(
            activeTrip: trip,
            pendingPatch: null,
            pendingValidation: null,
          ),
          child: const PatchReviewScreen(),
        ),
      );

      expect(
        find.text('조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다'),
        findsOneWidget,
      );
      expect(find.text('반경 넓혀 다시 시도 (+5km)'), findsOneWidget);
      expect(find.text('원래 일정 유지'), findsOneWidget);
    });
  });

  group('ImportLockScreen', () {
    testWidgets(
        'selects vehicle class, scans Gmail samples, toggles LOCK, and confirms',
        (tester) async {
      final trip = _buildSampleTrip();
      final storage = _FakeStorageService()..savedTrip = trip;
      final fakeGmail = _FakeGmailService(
        drafts: <ReservationDraft>[
          ReservationDraft(
            id: 'd1',
            source: ReservationSource.gmailAccommodation,
            title: '신라스테이 제주',
            category: EventCategory.accommodation,
            startTime: DateTime(2026, 10, 18, 15, 0),
            endTime: DateTime(2026, 10, 19, 11, 0),
            address: '제주시 노연로 100',
            coord: const GeoCoord(lat: 33.485, lng: 126.490),
            reservationCode: 'ACC-101',
            usedLlmFallbackParser: true,
          ),
          ReservationDraft(
            id: 'd2',
            source: ReservationSource.gmailCarRental,
            title: '렌터카 반납',
            category: EventCategory.carRental,
            startTime: DateTime(2026, 10, 18, 17, 0),
            endTime: DateTime(2026, 10, 18, 17, 30),
            address: '제주공항 렌터카 하우스',
            coord: const GeoCoord(lat: 33.506, lng: 126.493),
            reservationCode: 'RENT-999',
            isDuplicate: true,
            duplicateOfEventId: 'ev_lock_return',
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapScreen(
          gmailService: fakeGmail,
          storageService: storage,
          initialState: TripState(activeTrip: trip),
          child: const ImportLockScreen(),
        ),
      );

      // Select SUV vehicle profile
      final suvChip = find.text('SUV·대형·승합');
      await tester.ensureVisible(suvChip);
      await tester.pumpAndSettle();
      await tester.tap(suvChip);
      await tester.pumpAndSettle();
      expect(storage.savedTrip!.vehicleClass, VehicleSizeClass.suvLarge);

      // Scan sample Gmail inbox
      final scanBtn = find.text('샘플 예약 메일 스캔하기');
      await tester.ensureVisible(scanBtn);
      await tester.pumpAndSettle();
      await tester.tap(scanBtn);
      await tester.pumpAndSettle();

      expect(find.text('신라스테이 제주'), findsOneWidget);
      expect(find.text('중복 감지됨'), findsOneWidget);
      expect(find.text('폴백 사용'), findsOneWidget);

      // Confirm selected draft as LOCK
      final confirmBtn = find.text('선택 항목 LOCK 확정 반영');
      await tester.scrollUntilVisible(
        confirmBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(
        storage.savedTrip!.events
            .any((e) => e.title == '신라스테이 제주' && e.isLocked),
        isTrue,
      );
    });
  });

  group('SharedReadOnlyScreen', () {
    testWidgets(
        'displays 읽기 전용 스냅샷 and hides all edit and trigger buttons',
        (tester) async {
      final trip = _buildSampleTrip();
      final codec = _FakeShareCodecService();
      final token = codec.encodeTrip(trip);

      await tester.pumpWidget(
        _wrapScreen(
          initialState: TripState(
            activeTrip: trip,
            weather: WeatherSnapshot(
              condition: WeatherCondition.rain,
              precipitationProb: 80,
              tempCelsius: 18,
              regionLabel: '제주',
              updatedAt: DateTime(2026, 10, 18, 9, 0),
            ),
          ),
          child: SharedReadOnlyScreen(encodedToken: token),
        ),
      );

      expect(find.text('읽기 전용 스냅샷'), findsOneWidget);
      expect(find.text('공유 링크 복사'), findsOneWidget);
      expect(find.text('길찾기 / 지도 열기'), findsWidgets);

      // Strictly absent edit/trigger controls (1-editor principle)
      expect(find.text('말로 수정하기'), findsNothing);
      expect(find.text('비 옴'), findsNothing);
      expect(find.text('휴무/대기'), findsNothing);
      expect(find.text('주차 대안'), findsNothing);
      expect(find.text('체력 방전'), findsNothing);
      expect(find.text('가져오기'), findsNothing);
    });
  });
}
