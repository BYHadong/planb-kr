// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/core/theme/app_theme.dart';
import 'package:plan_b_trip/core/theme/app_tokens.dart';
import 'package:plan_b_trip/domain/models/enums.dart';
import 'package:plan_b_trip/domain/models/geo_coord.dart';
import 'package:plan_b_trip/domain/models/parking_candidate.dart';
import 'package:plan_b_trip/domain/models/place_candidate.dart';
import 'package:plan_b_trip/domain/models/reservation_draft.dart';
import 'package:plan_b_trip/domain/models/sync_queue_item.dart';
import 'package:plan_b_trip/domain/models/timeline_event.dart';
import 'package:plan_b_trip/domain/models/trip_plan.dart';
import 'package:plan_b_trip/domain/models/weather_snapshot.dart';
import 'package:plan_b_trip/domain/repositories/service_contracts.dart';
import 'package:plan_b_trip/ui/sheets/parking_alternatives_sheet.dart';
import 'package:plan_b_trip/ui/sheets/plan_b_trigger_sheet.dart';
import 'package:plan_b_trip/ui/timeline/home_timeline_screen.dart';
import 'package:plan_b_trip/ui/widgets/nav_app_picker_sheet.dart';
import 'package:plan_b_trip/ui/widgets/sync_status_banner.dart';
import 'package:plan_b_trip/ui/widgets/timeline_event_card.dart';

final _sampleLockEvent = TimelineEvent(
  id: 'ev_lock_rental',
  dayIndex: 0,
  title: '제주공항 렌터카 반납',
  subtitle: '롯데렌터카 제주오토하우스',
  category: EventCategory.carRental,
  startTime: DateTime(2026, 5, 1, 18, 0),
  endTime: DateTime(2026, 5, 1, 18, 30),
  coord: const GeoCoord(lat: 33.4970, lng: 126.4926),
  address: '제주시 용담이동 200',
  isLocked: true,
  isIndoor: true,
  source: ReservationSource.gmailCarRental,
  reservationCode: 'RC-98765',
);

final _sampleFlexEvent = TimelineEvent(
  id: 'ev_flex_lunch',
  dayIndex: 0,
  title: '애월 해안 전망 식당',
  subtitle: '야외 테라스 좌석',
  category: EventCategory.restaurant,
  startTime: DateTime(2026, 5, 1, 12, 30),
  endTime: DateTime(2026, 5, 1, 14, 0),
  coord: const GeoCoord(lat: 33.4628, lng: 126.3105),
  address: '제주시 애월읍 애월로 11',
  isLocked: false,
  isIndoor: false,
  source: ReservationSource.manual,
);

final _sampleParking = ParkingCandidate(
  id: 'pk_01',
  name: '애월 공영주차장',
  isPublic: true,
  address: '제주시 애월읍 애월로 19',
  coord: const GeoCoord(lat: 33.4631, lng: 126.3112),
  feeSummary: '최초 30분 무료 · 이후 15분당 300원',
  supportedVehicles: const <VehicleSizeClass>[
    VehicleSizeClass.compact,
    VehicleSizeClass.sedan,
    VehicleSizeClass.suvLarge,
  ],
  walkingMetersToTarget: 240,
  walkingMinutesToTarget: 4,
);

final _sampleTrip = TripPlan(
  tripId: 'trip_jeju_test',
  title: '제주 2박 3일 드라이브',
  regionCode: 'jeju',
  startDate: DateTime(2026, 5, 1),
  totalDays: 2,
  vehicleClass: VehicleSizeClass.sedan,
  searchRadiusKm: 10,
  events: <TimelineEvent>[_sampleFlexEvent, _sampleLockEvent],
  updatedAt: DateTime(2026, 5, 1, 9, 0),
);

class _FakeWeatherService implements WeatherService {
  @override
  Future<WeatherSnapshot> fetchCurrentWeather({
    required String regionCode,
    required bool forceRainSimulation,
  }) async {
    return WeatherSnapshot(
      condition:
          forceRainSimulation ? WeatherCondition.rain : WeatherCondition.cloudy,
      precipitationProb: forceRainSimulation ? 80 : 20,
      tempCelsius: 18,
      regionLabel: '제주',
      updatedAt: DateTime(2026, 5, 1, 9, 0),
    );
  }
}

class _FakePlaceService implements PlaceCandidateService {
  @override
  Future<List<PlaceCandidate>> fetchCandidates({
    required String regionCode,
  }) async {
    return const <PlaceCandidate>[];
  }
}

class _FakeParkingService implements ParkingCandidateService {
  @override
  Future<List<ParkingCandidate>> fetchParkingsNear({
    required GeoCoord targetCoord,
    required VehicleSizeClass vehicleClass,
    double maxWalkMeters = 1000,
  }) async {
    return <ParkingCandidate>[_sampleParking];
  }
}

class _FakeGmailService implements GmailReservationParserService {
  @override
  Future<List<ReservationDraft>> scanSampleInbox({
    required List<TimelineEvent> existingEvents,
  }) async {
    return const <ReservationDraft>[];
  }

  @override
  Future<ReservationDraft?> parseFreeformText({
    required String rawText,
    required List<TimelineEvent> existingEvents,
  }) async {
    return null;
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
      rawJson: '{"ops":[]}',
      usedFallback: true,
      phase: InferencePhase.usingFallback,
    );
  }
}

class _FakeStorageService implements TimelineStorageService {
  TripPlan? _active = _sampleTrip;
  TripPlan? _undo;
  List<TripPlan> _archives = <TripPlan>[];

  @override
  Future<TripPlan?> loadActiveTrip() async => _active;

  @override
  Future<void> saveActiveTrip(TripPlan trip) async {
    _active = trip;
  }

  @override
  Future<TripPlan?> loadUndoSnapshot() async => _undo;

  @override
  Future<void> saveUndoSnapshot(TripPlan? snapshot) async {
    _undo = snapshot;
  }

  @override
  Future<List<TripPlan>> loadArchivedTrips() async => _archives;

  @override
  Future<void> saveArchivedTrips(List<TripPlan> trips) async {
    _archives = List<TripPlan>.from(trips);
  }

  @override
  Future<void> clearAll() async {
    _active = null;
    _undo = null;
    _archives = <TripPlan>[];
  }
}

class _FakeSyncService implements OfflineSyncService {
  @override
  Future<List<SyncQueueItem>> getPendingItems() async =>
      const <SyncQueueItem>[];

  @override
  Future<void> enqueue(SyncQueueItem item) async {}

  @override
  Future<SyncFlushResult> flushQueue({required bool isOnline}) async {
    return const SyncFlushResult(
      flushedCount: 0,
      remainingCount: 0,
      failedCount: 0,
    );
  }
}

class _FakeNavService implements NavigationLauncherService {
  @override
  Uri buildNavigationUri({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) {
    return Uri.parse('kakaonavi://navigate?name=$destinationName');
  }

  @override
  Future<bool> launchNavigation({
    required NavAppType appType,
    required GeoCoord destination,
    required String destinationName,
    bool preferQuerySearch = false,
    String? searchQuery,
  }) async {
    return true;
  }
}

class _FakeShareCodec implements ShareSnapshotCodecService {
  @override
  String encodeTrip(TripPlan trip) => 'token_test';

  @override
  TripPlan decodeTrip(String encodedToken) => _sampleTrip;
}

Widget _wrapWithProviders(
  Widget child, {
  bool initializeTrip = false,
}) {
  return ProviderScope(
    overrides: [
      weatherServiceProvider.overrideWithValue(_FakeWeatherService()),
      placeCandidateServiceProvider.overrideWithValue(_FakePlaceService()),
      parkingCandidateServiceProvider.overrideWithValue(_FakeParkingService()),
      gmailReservationParserServiceProvider
          .overrideWithValue(_FakeGmailService()),
      llmPatchGeneratorServiceProvider.overrideWithValue(_FakeLlmService()),
      timelineStorageServiceProvider.overrideWithValue(_FakeStorageService()),
      offlineSyncServiceProvider.overrideWithValue(_FakeSyncService()),
      navigationLauncherServiceProvider.overrideWithValue(_FakeNavService()),
      shareSnapshotCodecServiceProvider.overrideWithValue(_FakeShareCodec()),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: initializeTrip
          ? _AutoInitHost(child: child)
          : Scaffold(body: child),
    ),
  );
}

class _AutoInitHost extends ConsumerStatefulWidget {
  const _AutoInitHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_AutoInitHost> createState() => _AutoInitHostState();
}

class _AutoInitHostState extends ConsumerState<_AutoInitHost> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      ref.read(tripControllerProvider.notifier).initialize(
            fallbackTrip: _sampleTrip,
          );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  testWidgets('LOCK vs FLEX TimelineEventCard rendering and 길찾기 button',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithProviders(
        ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            TimelineEventCard(event: _sampleLockEvent, onNavigate: () {}),
            const SizedBox(height: 12),
            TimelineEventCard(
              event: _sampleFlexEvent.copyWith(attachedParking: _sampleParking),
              onNavigate: () {},
              onOpenParking: () {},
              onQuickReplace: () {},
            ),
          ],
        ),
      ),
    );

    expect(find.text('LOCK'), findsOneWidget);
    expect(find.text('Gmail·렌터카'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
    expect(find.textContaining('시간 고정 · 자동 변경 불가'), findsOneWidget);

    expect(find.text('FLEX'), findsOneWidget);
    expect(find.text('야외'), findsOneWidget);
    expect(find.textContaining('연결 주차장: 애월 공영주차장'), findsOneWidget);
    expect(find.text('길찾기'), findsNWidgets(2));
    expect(find.text('주차 대안'), findsOneWidget);

    final navButtonSize = tester.getSize(find.text('길찾기').first);
    expect(navButtonSize.height, lessThanOrEqualTo(AppTokens.kMinDriverTouchHeight));
    final navElevatedSize = tester.getSize(
      find.ancestor(
        of: find.text('길찾기').first,
        matching: find.byType(SizedBox),
      ).first,
    );
    expect(
      navElevatedSize.height,
      greaterThanOrEqualTo(AppTokens.kMinDriverTouchHeight),
    );
  });

  testWidgets('HomeTimelineScreen renders variable chips, 공유 링크, 말로 수정하기',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithProviders(const HomeTimelineScreen(), initializeTrip: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('제주 2박 3일 드라이브'), findsOneWidget);
    expect(find.text('1일차'), findsOneWidget);
    expect(find.text('2일차'), findsOneWidget);
    expect(find.text('비 옴'), findsOneWidget);
    expect(find.text('휴무/대기'), findsOneWidget);
    expect(find.text('주차 대안'), findsWidgets);
    expect(find.text('체력 방전'), findsOneWidget);
    expect(find.text('공유 링크'), findsOneWidget);
    expect(find.text('말로 수정하기'), findsOneWidget);
    expect(find.text('제주공항 렌터카 반납'), findsOneWidget);
    expect(find.text('애월 해안 전망 식당'), findsOneWidget);
    expect(find.textContaining('반납 마감 여유'), findsOneWidget);
  });

  testWidgets('PlanBTriggerSheet renders example prompt and 패치 초안 만들기',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithProviders(
        const Scaffold(
          body: PlanBTriggerSheet(),
        ),
        initializeTrip: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('비 오는데 반납 전까지 실내 밥집으로 바꿔줘'),
      findsWidgets,
    );
    expect(find.text('패치 초안 만들기'), findsOneWidget);
  });

  testWidgets(
      'ParkingAlternativesSheet renders mandatory disclaimer and 이 주차장으로 길찾기',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithProviders(
        Scaffold(
          body: ParkingAlternativesSheet(
            targetEvent: _sampleFlexEvent,
            initialCandidates: <ParkingCandidate>[_sampleParking],
          ),
        ),
        initializeTrip: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다.'),
      findsOneWidget,
    );
    expect(find.text('애월 공영주차장'), findsOneWidget);
    expect(find.text('공영'), findsOneWidget);
    expect(find.text('도보 240m · 약 4분'), findsOneWidget);
    expect(find.text('이 주차장 연결'), findsOneWidget);
    expect(find.text('이 주차장으로 길찾기'), findsOneWidget);
  });

  testWidgets('SyncStatusBanner shows offline 대기 중, 스냅샷 미최신, and Undo',
      (tester) async {
    var undoPressed = false;
    await tester.pumpWidget(
      _wrapWithProviders(
        SyncStatusBanner(
          isOnline: false,
          pendingSyncCount: 2,
          canUndo: true,
          onUndo: () => undoPressed = true,
        ),
      ),
    );

    expect(find.text('오프라인'), findsOneWidget);
    expect(find.text('대기 중 2건'), findsOneWidget);
    expect(find.text('스냅샷 미최신'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    expect(undoPressed, isTrue);
  });

  testWidgets('NavAppPickerSheet lists KakaoNavi, Tmap, and Naver Map',
      (tester) async {
    NavAppType? selected;
    await tester.pumpWidget(
      _wrapWithProviders(
        NavAppPickerSheet(
          destinationName: '애월 공영주차장',
          onSelectApp: (app) => selected = app,
        ),
      ),
    );

    expect(find.text('카카오내비'), findsOneWidget);
    expect(find.text('티맵'), findsOneWidget);
    expect(find.text('네이버지도'), findsOneWidget);

    await tester.tap(find.text('티맵'));
    expect(selected, NavAppType.tmap);
  });
}
