import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/region_catalog.dart';
import '../demo/japan_kyushu_seed_data.dart';

/// On-device Google Maps shared-list parser producing a PII-free Plan A preview.
///
/// Never reads author/avatar PII (e.g. `it[17]`). Zero `dart:io` imports.
class GoogleMapsListImportServiceImpl implements GoogleMapsListImportService {
  GoogleMapsListImportServiceImpl({
    this.httpClient,
    this.networkTimeout = const Duration(seconds: 6),
  });

  final http.Client? httpClient;
  final Duration networkTimeout;

  static final RegExp _getListPathRegex = RegExp(
    r"/maps/preview/entitylist/getlist\?[^" "'" r'"\\>]+',
  );
  static final RegExp _urlRegex = RegExp(r'https?://\S+');

  @override
  Future<GoogleMapsListImportPreview> parseSharedList({
    required String sharedUrlOrText,
    bool isOnline = true,
  }) async {
    final trimmed = sharedUrlOrText.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('구글 지도 공유 리스트 링크를 입력해 주세요.');
    }

    final isKnownKyushuSeed =
        trimmed.contains(JapanKyushuSeedData.shortShareCode) ||
            trimmed.contains(JapanKyushuSeedData.listId);

    final urlMatch = _urlRegex.firstMatch(trimmed);
    final urlString = urlMatch?.group(0);

    if (isOnline && httpClient != null && urlString != null) {
      try {
        final preview = await _fetchAndParseLive(urlString);
        if (preview != null) {
          return preview;
        }
      } catch (_) {
        // Fall through cleanly to offline seed fallback if recognized.
      }
    }

    if (isKnownKyushuSeed) {
      return JapanKyushuSeedData.buildPreview(
        usedOfflineSeedFallback: true,
        noticeMessageKo: '오프라인 시드로 2027년 2월 일본 여행(34곳)을 불러왔습니다.',
      );
    }

    throw const FormatException(
      '공유 리스트를 불러오지 못했습니다. 네트워크 상태와 공개 공유 링크 여부를 확인해 주세요.',
    );
  }

  Future<GoogleMapsListImportPreview?> _fetchAndParseLive(
    String shareUrl,
  ) async {
    final client = httpClient!;
    final htmlResp = await client
        .get(Uri.parse(shareUrl))
        .timeout(networkTimeout);
    if (htmlResp.statusCode < 200 || htmlResp.statusCode >= 400) {
      return null;
    }

    final pathMatch = _getListPathRegex.firstMatch(htmlResp.body);
    if (pathMatch == null) {
      return null;
    }
    final rawPath = pathMatch.group(0)!.replaceAll('&amp;', '&');
    final listUri = Uri.parse('https://www.google.com$rawPath');
    final listResp = await client.get(listUri).timeout(networkTimeout);
    if (listResp.statusCode != 200) {
      return null;
    }

    return parseEntityListJson(listResp.body, fallbackListId: listUri.queryParameters['id']);
  }

  /// Parses the raw `entitylist/getlist` response body (stripping `)]}'\n`).
  ///
  /// Strictly ignores `it[17]` and any author/avatar/account metadata.
  GoogleMapsListImportPreview? parseEntityListJson(
    String rawBody, {
    String? fallbackListId,
  }) {
    var body = rawBody.trimLeft();
    if (body.startsWith(")]}'")) {
      final newlineIdx = body.indexOf('\n');
      body = newlineIdx >= 0 ? body.substring(newlineIdx + 1) : body.substring(4);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (decoded is! List<dynamic> || decoded.isEmpty) {
      return null;
    }
    final root = decoded[0];
    if (root is! List<dynamic>) {
      return null;
    }

    final title = (root.length > 4 && root[4] is String && (root[4] as String).trim().isNotEmpty)
        ? (root[4] as String).trim()
        : '구글 지도 공유 리스트';
    final rawItems = (root.length > 8 && root[8] is List<dynamic>)
        ? root[8] as List<dynamic>
        : const <dynamic>[];

    final items = <GoogleMapsListPlaceItem>[];
    for (final raw in rawItems) {
      if (raw is! List<dynamic>) continue;
      // NEVER read raw[17] (author/avatar/Google account PII).
      final name = (raw.length > 2 && raw[2] is String)
          ? (raw[2] as String).trim()
          : '';
      if (name.isEmpty) continue;

      final note = (raw.length > 3 && raw[3] is String && (raw[3] as String).trim().isNotEmpty)
          ? (raw[3] as String).trim()
          : null;

      String address = '';
      GeoCoord? coord;
      if (raw.length > 1 && raw[1] is List<dynamic>) {
        final loc = raw[1] as List<dynamic>;
        if (loc.length > 4 && loc[4] is String && (loc[4] as String).trim().isNotEmpty) {
          address = (loc[4] as String).trim();
        } else if (loc.length > 2 && loc[2] is String) {
          address = (loc[2] as String).trim();
        }
        if (loc.length > 5 && loc[5] is List<dynamic>) {
          final latLngArr = loc[5] as List<dynamic>;
          if (latLngArr.length > 3 &&
              latLngArr[2] is num &&
              latLngArr[3] is num) {
            coord = GeoCoord(
              lat: (latLngArr[2] as num).toDouble(),
              lng: (latLngArr[3] as num).toDouble(),
            );
          }
        }
      }
      if (coord == null) continue;

      final classified = _classifyItem(name: name, note: note, address: address);
      items.add(
        GoogleMapsListPlaceItem(
          name: name,
          address: address,
          coord: coord,
          category: classified.category,
          isIndoor: classified.isIndoor,
          isLocked: classified.isLocked,
          note: note,
          defaultTags: classified.tags,
        ),
      );
    }

    if (items.isEmpty) return null;

    final listId = fallbackListId ?? 'gmaps_${title.hashCode.abs()}';
    final isKnownKyushu = listId == JapanKyushuSeedData.listId ||
        title == JapanKyushuSeedData.listTitle;

    if (isKnownKyushu) {
      // Use curated 34-item preview + Kyushu TripPlan, preserving any extra live items.
      final seedNames =
          JapanKyushuSeedData.savedPlaces.map((p) => p.name).toSet();
      final extras = items.where((p) => !seedNames.contains(p.name)).toList();
      final mergedItems = <GoogleMapsListPlaceItem>[
        ...JapanKyushuSeedData.savedPlaces,
        ...extras,
      ];
      return GoogleMapsListImportPreview(
        listId: listId,
        title: JapanKyushuSeedData.listTitle,
        regionCode: 'KYUSHU',
        items: mergedItems,
        draftPlan: JapanKyushuSeedData.kyushuTrip(),
        usedOfflineSeedFallback: false,
      );
    }

    final regionCode = RegionCatalog.isJapanCoord(items.first.coord)
        ? 'KYUSHU'
        : 'JEJU';
    final draftPlan = _buildDynamicPlanA(
      listId: listId,
      title: title,
      regionCode: regionCode,
      items: items,
    );

    return GoogleMapsListImportPreview(
      listId: listId,
      title: title,
      regionCode: regionCode,
      items: items,
      draftPlan: draftPlan,
      usedOfflineSeedFallback: false,
    );
  }

  /// Builds a conflict-free [TripPlan] from the user's selected subset,
  /// custom start date, and custom trip duration.
  ///
  /// Always attaches the full saved place list to `savedPoolPlaces` so
  /// unselected items remain one-tap addable inside the trip editor.
  TripPlan buildPlanFromSelection({
    required GoogleMapsListImportPreview preview,
    bool preferCuratedKyushu = false,
  }) {
    final startDate = DateTime(
      preview.customStartDate.year,
      preview.customStartDate.month,
      preview.customStartDate.day,
    );
    final totalDays = preview.customTotalDays.clamp(1, 30);
    final isKnownKyushu = preview.listId == JapanKyushuSeedData.listId ||
        preview.title == JapanKyushuSeedData.listTitle;
    final allSelected = preview.selectedIndices.length == preview.items.length;

    if (isKnownKyushu &&
        (preferCuratedKyushu || (allSelected && totalDays == 4))) {
      final basePlan = JapanKyushuSeedData.kyushuTrip();
      final delta = startDate.difference(
        DateTime(
          basePlan.startDate.year,
          basePlan.startDate.month,
          basePlan.startDate.day,
        ),
      );
      final shiftedEvents = basePlan.events
          .map(
            (e) => e.copyWith(
              startTime: e.startTime.add(delta),
              endTime: e.endTime.add(delta),
            ),
          )
          .toList();
      return basePlan.copyWith(
        startDate: startDate,
        totalDays: 4,
        events: shiftedEvents,
        savedPoolPlaces: preview.items,
        updatedAt: DateTime.now(),
      );
    }

    final selectedItems = <GoogleMapsListPlaceItem>[];
    final sortedIndices = preview.selectedIndices.toList()..sort();
    for (final idx in sortedIndices) {
      if (idx >= 0 && idx < preview.items.length) {
        selectedItems.add(preview.items[idx]);
      }
    }

    final parkingItems = <GoogleMapsListPlaceItem>[];
    final rentalItems = <GoogleMapsListPlaceItem>[];
    final stayItems = <GoogleMapsListPlaceItem>[];
    final flexItems = <GoogleMapsListPlaceItem>[];

    for (final item in selectedItems) {
      final lower = item.name.toLowerCase();
      if (lower.contains('주차장') || lower.contains('駐車場')) {
        parkingItems.add(item);
      } else if (item.category == EventCategory.carRental) {
        rentalItems.add(item);
      } else if (item.category == EventCategory.accommodation) {
        stayItems.add(item);
      } else {
        flexItems.add(item);
      }
    }

    ParkingCandidate? findParking(GoogleMapsListPlaceItem target) {
      for (final p in parkingItems) {
        if (target.coord.distanceKmTo(p.coord) <= 1.2) {
          return ParkingCandidate(
            id: 'gmaps_park_${p.name.hashCode.abs()}',
            name: p.name,
            isPublic: true,
            address: p.address,
            coord: p.coord,
            feeSummary: '현장 확인',
            supportedVehicles: VehicleSizeClass.values,
            walkingMetersToTarget: target.coord.estimateWalkMetersTo(p.coord),
            walkingMinutesToTarget: target.coord.estimateWalkMinutesTo(p.coord),
          );
        }
      }
      return null;
    }

    final events = <TimelineEvent>[];
    final flexSlots = <(int hour, int minute, int duration)>[
      (10, 0, 60),
      (11, 30, 60),
      (13, 30, 75),
      (15, 15, 75),
      (18, 30, 60),
      (20, 0, 60),
    ];

    // 1. Rental pickup on Day 0 (09:30 - 10:00) & return on last day (17:15 - 18:00).
    if (rentalItems.isNotEmpty) {
      final hub = rentalItems.first;
      events.add(
        TimelineEvent(
          id: 'gmaps_pickup_${preview.listId}',
          dayIndex: 0,
          title: '${hub.name} 인수',
          subtitle: '구글 지도 리스트 · 고정 예약',
          category: EventCategory.carRental,
          startTime: DateTime(startDate.year, startDate.month, startDate.day, 9, 30),
          endTime: DateTime(startDate.year, startDate.month, startDate.day, 10, 0),
          coord: hub.coord,
          address: hub.address,
          isLocked: true,
          isIndoor: hub.isIndoor,
          priority: 5,
          source: ReservationSource.googleMapsList,
          tags: hub.defaultTags,
        ),
      );
      final lastDayIdx = totalDays - 1;
      final lastDate = startDate.add(Duration(days: lastDayIdx));
      events.add(
        TimelineEvent(
          id: 'gmaps_return_${preview.listId}',
          dayIndex: lastDayIdx,
          title: '${hub.name} 반납 마감',
          subtitle: '구글 지도 리스트 · 반납 마감',
          category: EventCategory.carRental,
          startTime: DateTime(lastDate.year, lastDate.month, lastDate.day, 17, 15),
          endTime: DateTime(lastDate.year, lastDate.month, lastDate.day, 18, 0),
          coord: hub.coord,
          address: hub.address,
          isLocked: true,
          isIndoor: hub.isIndoor,
          priority: 5,
          source: ReservationSource.googleMapsList,
          tags: hub.defaultTags,
        ),
      );
    }

    // 2. Accommodation LOCK check-ins (17:00 - 18:00, shifted on last day if rental return exists).
    for (var i = 0; i < stayItems.length; i++) {
      final stay = stayItems[i];
      final dayIdx = i.clamp(0, totalDays - 1);
      final dayDate = startDate.add(Duration(days: dayIdx));
      final hasReturnConflict =
          rentalItems.isNotEmpty && dayIdx == totalDays - 1;
      final startHour = hasReturnConflict ? 16 : 17;
      final endHour = hasReturnConflict ? 17 : 18;
      events.add(
        TimelineEvent(
          id: 'gmaps_stay_${preview.listId}_$i',
          dayIndex: dayIdx,
          title: stay.name,
          subtitle: stay.note ?? '구글 지도 리스트 · 숙소 체크인',
          category: EventCategory.accommodation,
          startTime: DateTime(dayDate.year, dayDate.month, dayDate.day, startHour, 0),
          endTime: DateTime(dayDate.year, dayDate.month, dayDate.day, endHour, 0),
          coord: stay.coord,
          address: stay.address,
          isLocked: true,
          isIndoor: true,
          priority: 5,
          source: ReservationSource.googleMapsList,
          attachedParking: findParking(stay),
          notes: stay.note,
          tags: stay.defaultTags,
        ),
      );
    }

    // 3. Distribute FLEX places across available non-overlapping slots.
    var slotCounter = 0;
    for (var i = 0; i < flexItems.length; i++) {
      final item = flexItems[i];
      final maxSlotsTotal = totalDays * flexSlots.length;
      if (slotCounter >= maxSlotsTotal) break;

      final dayIdx = (slotCounter ~/ flexSlots.length).clamp(0, totalDays - 1);
      final slotIdx = slotCounter % flexSlots.length;
      slotCounter++;
      final dayDate = startDate.add(Duration(days: dayIdx));
      final (hour, minute, duration) = flexSlots[slotIdx];
      final start = DateTime(dayDate.year, dayDate.month, dayDate.day, hour, minute);
      final end = start.add(Duration(minutes: duration));

      events.add(
        TimelineEvent(
          id: 'gmaps_flex_${preview.listId}_$i',
          dayIndex: dayIdx,
          title: item.name,
          subtitle: item.note ?? '구글 지도 리스트',
          category: item.category,
          startTime: start,
          endTime: end,
          coord: item.coord,
          address: item.address,
          isLocked: item.isLocked,
          isIndoor: item.isIndoor,
          priority: item.isLocked ? 5 : 3,
          source: ReservationSource.googleMapsList,
          attachedParking: findParking(item),
          notes: item.note,
          tags: item.defaultTags,
        ),
      );
    }

    events.sort((a, b) {
      final dayCmp = a.dayIndex.compareTo(b.dayIndex);
      if (dayCmp != 0) return dayCmp;
      return a.startTime.compareTo(b.startTime);
    });

    return TripPlan(
      tripId: 'trip_${preview.listId}',
      title: preview.title,
      regionCode: preview.regionCode,
      startDate: startDate,
      totalDays: totalDays,
      vehicleClass: RegionCatalog.isJapanRegionCode(preview.regionCode)
          ? VehicleSizeClass.compact
          : VehicleSizeClass.sedan,
      searchRadiusKm: RegionCatalog.isJapanRegionCode(preview.regionCode)
          ? 12.0
          : 8.0,
      events: events,
      savedPoolPlaces: preview.items,
      updatedAt: DateTime.now(),
    );
  }

  ({EventCategory category, bool isIndoor, bool isLocked, List<String> tags})
      _classifyItem({
    required String name,
    String? note,
    required String address,
  }) {
    final text = '$name ${note ?? ''} $address'.toLowerCase();
    if (text.contains('렌터카') ||
        text.contains('토요타') ||
        text.contains('타임즈카') ||
        text.contains('닛폰렌터카') ||
        text.contains('쏘카')) {
      return (
        category: EventCategory.carRental,
        isIndoor: true,
        isLocked: true,
        tags: const <String>['렌터카', '고정예약'],
      );
    }
    if (text.contains('호텔') ||
        text.contains('besso') ||
        text.contains('료칸') ||
        text.contains('부라부라') ||
        text.contains('위베이스') ||
        text.contains('스테이') ||
        text.contains('리조트')) {
      return (
        category: EventCategory.accommodation,
        isIndoor: true,
        isLocked: true,
        tags: const <String>['숙소', '고정예약'],
      );
    }
    if (text.contains('라멘') ||
        text.contains('짬뽕') ||
        text.contains('모츠나베') ||
        text.contains('텐푸라') ||
        text.contains('식당') ||
        text.contains('쇼쿠도') ||
        text.contains('욧소') ||
        text.contains('츠루찬')) {
      return (
        category: EventCategory.restaurant,
        isIndoor: true,
        isLocked: false,
        tags: const <String>['맛집', '실내'],
      );
    }
    if (text.contains('카페') || text.contains('베이글') || text.contains('뉴욕도')) {
      return (
        category: EventCategory.cafe,
        isIndoor: true,
        isLocked: false,
        tags: const <String>['카페'],
      );
    }
    if (text.contains('시장') ||
        text.contains('캐널시티') ||
        text.contains('라라포트') ||
        text.contains('카스테라') ||
        text.contains('분메이도') ||
        text.contains('후쿠사야') ||
        text.contains('쇼오켄')) {
      return (
        category: EventCategory.shopping,
        isIndoor: true,
        isLocked: false,
        tags: const <String>['쇼핑', '실내'],
      );
    }
    final indoorSpot = text.contains('박물관') ||
        text.contains('미술관') ||
        text.contains('teamlab') ||
        text.contains('타워');
    return (
      category: EventCategory.attraction,
      isIndoor: indoorSpot,
      isLocked: false,
      tags: indoorSpot ? const <String>['실내', '명소'] : const <String>['명소'],
    );
  }

  TripPlan _buildDynamicPlanA({
    required String listId,
    required String title,
    required String regionCode,
    required List<GoogleMapsListPlaceItem> items,
  }) {
    final parkingItems = <GoogleMapsListPlaceItem>[];
    final spotItems = <GoogleMapsListPlaceItem>[];
    for (final item in items) {
      final lower = item.name.toLowerCase();
      if (lower.contains('주차장') || lower.contains('駐車場')) {
        parkingItems.add(item);
      } else {
        spotItems.add(item);
      }
    }

    final totalDays = (spotItems.length / 4).ceil().clamp(2, 7);
    final startDate = DateTime(2027, 2, 11);
    final events = <TimelineEvent>[];
    final perDay = (spotItems.length / totalDays).ceil();

    for (var i = 0; i < spotItems.length; i++) {
      final item = spotItems[i];
      final dayIndex = (i ~/ perDay).clamp(0, totalDays - 1);
      final slot = i % perDay;
      final startHour = (10 + slot * 2).clamp(9, 20);
      final dayDate = startDate.add(Duration(days: dayIndex));
      final start = DateTime(dayDate.year, dayDate.month, dayDate.day, startHour, 0);
      final end = start.add(const Duration(minutes: 60));

      ParkingCandidate? attached;
      for (final p in parkingItems) {
        final distKm = item.coord.distanceKmTo(p.coord);
        if (distKm <= 1.2) {
          attached = ParkingCandidate(
            id: 'gmaps_park_${p.name.hashCode.abs()}',
            name: p.name,
            isPublic: true,
            address: p.address,
            coord: p.coord,
            feeSummary: '현장 확인',
            supportedVehicles: VehicleSizeClass.values,
            walkingMetersToTarget: item.coord.estimateWalkMetersTo(p.coord),
            walkingMinutesToTarget: item.coord.estimateWalkMinutesTo(p.coord),
          );
          break;
        }
      }

      events.add(
        TimelineEvent(
          id: 'gmaps_ev_${listId}_$i',
          dayIndex: dayIndex,
          title: item.name,
          subtitle: item.note ?? '구글 지도 리스트',
          category: item.category,
          startTime: start,
          endTime: end,
          coord: item.coord,
          address: item.address,
          isLocked: item.isLocked,
          isIndoor: item.isIndoor,
          priority: item.isLocked ? 5 : 3,
          source: ReservationSource.googleMapsList,
          attachedParking: attached,
          notes: item.note,
          tags: item.defaultTags,
        ),
      );
    }

    return TripPlan(
      tripId: 'trip_$listId',
      title: title,
      regionCode: regionCode,
      startDate: startDate,
      totalDays: totalDays,
      vehicleClass: VehicleSizeClass.compact,
      searchRadiusKm: 12.0,
      events: events,
      updatedAt: DateTime.now(),
    );
  }
}
