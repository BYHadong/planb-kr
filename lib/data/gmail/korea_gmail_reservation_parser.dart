import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/reservation_draft.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/korea_poi_directory.dart';
import '../demo/demo_gmail_samples.dart';

/// Patch returned by Stage 2 small-LLM extraction fallback for missing fields.
class Stage2FieldFallbackPatch {
  const Stage2FieldFallbackPatch({
    this.title,
    this.category,
    this.startTime,
    this.endTime,
    this.address,
    this.coord,
    this.vehicleClass,
  });

  final String? title;
  final EventCategory? category;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? address;
  final GeoCoord? coord;
  final VehicleSizeClass? vehicleClass;
}

/// Stage 1 deterministic extraction output passed to optional Stage 2 adapters.
class Stage1ParseResult {
  const Stage1ParseResult({
    required this.plainText,
    required this.looksLikeGmail,
    this.category,
    this.reservationCode,
    this.title,
    this.startTime,
    this.endTime,
    this.address,
    this.coord,
    this.vehicleClass,
    this.dateOnlyHint,
  });

  final String plainText;
  final bool looksLikeGmail;
  final EventCategory? category;
  final String? reservationCode;
  final String? title;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? address;
  final GeoCoord? coord;
  final VehicleSizeClass? vehicleClass;
  final DateTime? dateOnlyHint;
}

/// Optional adapter invoked only when Stage 1 leaves required fields missing.
typedef SmallLlmFieldFallbackAdapter = Future<Stage2FieldFallbackPatch> Function({
  required String plainText,
  required List<String> missingFields,
  required Stage1ParseResult stage1,
});

/// 2-stage on-device Korean reservation parser (Regex/Rules + Stage 2 fallback).
///
/// Pure Dart and Web-safe (never imports `dart:io`).
class KoreaGmailReservationParser implements GmailReservationParserService {
  KoreaGmailReservationParser({
    this.stage2FallbackAdapter,
  });

  final SmallLlmFieldFallbackAdapter? stage2FallbackAdapter;

  @override
  Future<List<ReservationDraft>> scanSampleInbox({
    required List<TimelineEvent> existingEvents,
  }) {
    return parseHtmlSamples(
      htmlSamples: DemoGmailSamples.all,
      existingEvents: existingEvents,
    );
  }

  /// Parses an arbitrary list of raw HTML email bodies with batch deduplication.
  Future<List<ReservationDraft>> parseHtmlSamples({
    required List<String> htmlSamples,
    required List<TimelineEvent> existingEvents,
  }) async {
    final drafts = <ReservationDraft>[];
    for (var i = 0; i < htmlSamples.length; i++) {
      final draft = await _parseSingle(
        rawInput: htmlSamples[i],
        idSeed: 'gmail_${i + 1}',
        existingEvents: existingEvents,
        priorDrafts: drafts,
      );
      if (draft != null) {
        drafts.add(draft);
      }
    }
    return drafts;
  }

  @override
  Future<ReservationDraft?> parseFreeformText({
    required String rawText,
    required List<TimelineEvent> existingEvents,
  }) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return Future<ReservationDraft?>.value(null);
    }
    return _parseSingle(
      rawInput: trimmed,
      idSeed: 'freeform_${DateTime.now().millisecondsSinceEpoch}',
      existingEvents: existingEvents,
      priorDrafts: const <ReservationDraft>[],
      isFreeform: true,
    );
  }

  Future<ReservationDraft?> _parseSingle({
    required String rawInput,
    required String idSeed,
    required List<TimelineEvent> existingEvents,
    required List<ReservationDraft> priorDrafts,
    bool isFreeform = false,
  }) async {
    final stage1 = _runStage1(rawInput);

    // Reject freeform inputs containing explicitly invalid calendar dates
    // (e.g. "2026-02-31", "2026-04-31") or zero concrete reservation signals.
    if (isFreeform) {
      if (_containsInvalidCalendarDate(stage1.plainText)) {
        return null;
      }
      final hasConcreteSignal = stage1.category != null ||
          stage1.startTime != null ||
          stage1.endTime != null ||
          stage1.address != null ||
          stage1.reservationCode != null ||
          stage1.dateOnlyHint != null;
      if (!hasConcreteSignal) {
        return null;
      }
    }

    final missingFields = _computeMissingFields(stage1);

    var title = stage1.title;
    var category = stage1.category;
    var startTime = stage1.startTime;
    var endTime = stage1.endTime;
    var address = stage1.address;
    var coord = stage1.coord;
    var vehicleClass = stage1.vehicleClass;
    var usedLlmFallback = false;

    if (missingFields.isNotEmpty) {
      usedLlmFallback = true;
      final patch = stage2FallbackAdapter != null
          ? await stage2FallbackAdapter!(
              plainText: stage1.plainText,
              missingFields: missingFields,
              stage1: stage1,
            )
          : _defaultStage2Heuristic(stage1, missingFields);

      title ??= patch.title;
      category ??= patch.category;
      startTime ??= patch.startTime;
      endTime ??= patch.endTime;
      address ??= patch.address;
      coord ??= patch.coord;
      vehicleClass ??= patch.vehicleClass;
    }

    final resolvedCategory = category ?? EventCategory.accommodation;
    final resolvedStart = startTime ?? DateTime(2026, 5, 15, 10, 0);
    var resolvedEnd = endTime ??
        (resolvedCategory == EventCategory.accommodation
            ? resolvedStart.add(const Duration(hours: 20))
            : resolvedStart.add(const Duration(hours: 2)));
    if (!resolvedEnd.isAfter(resolvedStart)) {
      resolvedEnd = resolvedStart.add(const Duration(hours: 2));
    }

    final resolvedAddress = address ?? '주소 미확인 (상세 확인 필요)';
    final resolvedCoord = coord ?? _inferCoordFromText('$resolvedAddress ${stage1.plainText}');
    final resolvedTitle = title ??
        (resolvedCategory == EventCategory.carRental ? '렌터카 예약' : '숙소 예약');
    final source = isFreeform && !stage1.looksLikeGmail
        ? ReservationSource.calendarImport
        : (resolvedCategory == EventCategory.carRental
            ? ReservationSource.gmailCarRental
            : ReservationSource.gmailAccommodation);

    final draftId = stage1.reservationCode != null
        ? 'draft_${stage1.reservationCode}'
        : 'draft_$idSeed';

    final dupEventId = _findDuplicateEventId(
      reservationCode: stage1.reservationCode,
      startTime: resolvedStart,
      coord: resolvedCoord,
      existingEvents: existingEvents,
      priorDrafts: priorDrafts,
    );

    final isDuplicate = dupEventId != null;

    return ReservationDraft(
      id: draftId,
      source: source,
      title: resolvedTitle,
      category: resolvedCategory,
      startTime: resolvedStart,
      endTime: resolvedEnd,
      address: resolvedAddress,
      coord: resolvedCoord,
      reservationCode: stage1.reservationCode,
      detectedVehicleClass:
          resolvedCategory == EventCategory.carRental ? vehicleClass : null,
      usedLlmFallbackParser: usedLlmFallback,
      isDuplicate: isDuplicate,
      duplicateOfEventId: dupEventId,
      selectedForLock: !isDuplicate,
    );
  }

  Stage1ParseResult _runStage1(String rawInput) {
    final fields = _extractTableFields(rawInput);
    final htmlTitle = RegExp(r'<title[^>]*>(.*?)</title>', caseSensitive: false, dotAll: true)
        .firstMatch(rawInput)
        ?.group(1);
    final dataTypeAttr = RegExp(r'data-reservation-type=["\x27]([^"\x27]+)["\x27]', caseSensitive: false)
        .firstMatch(rawInput)
        ?.group(1)
        ?.toLowerCase();

    final plainText = _stripHtml(rawInput);
    final lowerAll = plainText.toLowerCase();

    final category = _detectCategory(
      dataTypeAttr: dataTypeAttr,
      text: plainText,
    );
    final reservationCode = _extractReservationCode(fields, plainText);
    final title = _extractTitle(fields, htmlTitle, plainText, category);
    final startTime = _extractDateTimeFromLabels(
      fields,
      plainText,
      const <String>['체크인 일시', '체크인', '대여 일시', '인수 일시', '대여일시', '대여', '픽업'],
    );
    final endTime = _extractDateTimeFromLabels(
      fields,
      plainText,
      const <String>['체크아웃 일시', '체크아웃', '반납 마감 일시', '반납 일시', '반납 마감', '반납일시', '반납'],
    );
    final address = _extractAddress(fields, plainText);
    final coord = _extractExplicitCoord(plainText);
    final vehicleClass = _detectVehicleClass(fields['차종'] ?? plainText);
    final dateOnlyHint = _extractKoreanDateOnly(plainText);
    final looksLikeGmail = lowerAll.contains('예약번호') ||
        rawInput.contains('<table') ||
        rawInput.contains('<!DOCTYPE');

    return Stage1ParseResult(
      plainText: plainText,
      category: category,
      reservationCode: reservationCode,
      title: title,
      startTime: startTime,
      endTime: endTime,
      address: address,
      coord: coord,
      vehicleClass: vehicleClass,
      dateOnlyHint: dateOnlyHint,
      looksLikeGmail: looksLikeGmail,
    );
  }

  List<String> _computeMissingFields(Stage1ParseResult s1) {
    final missing = <String>[];
    if (s1.category == null) missing.add('category');
    if (s1.title == null || s1.title!.trim().isEmpty) missing.add('title');
    if (s1.startTime == null) missing.add('startTime');
    if (s1.endTime == null) missing.add('endTime');
    if (s1.address == null || s1.address!.trim().isEmpty) missing.add('address');
    if (s1.category == EventCategory.carRental && s1.vehicleClass == null) {
      missing.add('vehicleClass');
    }
    return missing;
  }

  Stage2FieldFallbackPatch _defaultStage2Heuristic(
    Stage1ParseResult s1,
    List<String> missingFields,
  ) {
    final text = s1.plainText;
    final category = s1.category ??
        (text.contains('렌터카') || text.contains('차량') || text.contains('배차')
            ? EventCategory.carRental
            : EventCategory.accommodation);

    DateTime? startTime;
    DateTime? endTime;
    final baseDate = s1.dateOnlyHint ?? DateTime(2026, 5, 15);

    if (missingFields.contains('startTime')) {
      final hour = text.contains('오전')
          ? 10
          : (text.contains('오후') ? 14 : (category == EventCategory.carRental ? 10 : 15));
      startTime = DateTime(baseDate.year, baseDate.month, baseDate.day, hour, 0);
    }

    if (missingFields.contains('endTime')) {
      final resolvedStart = s1.startTime ?? startTime ?? baseDate;
      if (text.contains('다음 날') || text.contains('익일')) {
        final nextDay = resolvedStart.add(const Duration(days: 1));
        final hour = text.contains('저녁') ? 18 : 11;
        endTime = DateTime(nextDay.year, nextDay.month, nextDay.day, hour, 0);
      } else {
        final nextDay = resolvedStart.add(const Duration(days: 1));
        endTime = category == EventCategory.accommodation
            ? DateTime(nextDay.year, nextDay.month, nextDay.day, 11, 0)
            : DateTime(resolvedStart.year, resolvedStart.month, resolvedStart.day, 18, 0);
      }
    }

    VehicleSizeClass? vehicleClass;
    if (missingFields.contains('vehicleClass')) {
      // Safe default when rental confirmation omits exact car model.
      vehicleClass = VehicleSizeClass.sedan;
    }

    String? title;
    if (missingFields.contains('title')) {
      if (text.contains('제주공항') && category == EventCategory.carRental) {
        title = '제주공항 렌터카 배차 (차종 확인 필요)';
      } else if (category == EventCategory.carRental) {
        title = '렌터카 예약 (세부 확인 필요)';
      } else {
        title = '숙소 예약 (세부 확인 필요)';
      }
    }

    String? address;
    GeoCoord? coord;
    if (missingFields.contains('address')) {
      address = _extractRoadAddressFromText(text);
      if (address == null) {
        final poi = KoreaPoiDirectory.matchBestFromText(text);
        if (poi != null) {
          address = poi.roadAddress;
          coord = poi.coord;
          if (title != null && title.contains('확인 필요')) {
            title = poi.name;
          }
        }
      }
    }

    return Stage2FieldFallbackPatch(
      title: title,
      category: category,
      startTime: startTime,
      endTime: endTime,
      address: address,
      coord: coord ?? _inferCoordFromText(address ?? text),
      vehicleClass: vehicleClass,
    );
  }

  Map<String, String> _extractTableFields(String html) {
    final fields = <String, String>{};
    final rowRegex = RegExp(
      r'<th[^>]*>(.*?)</th>\s*<td[^>]*>(.*?)</td>',
      caseSensitive: false,
      dotAll: true,
    );
    for (final match in rowRegex.allMatches(html)) {
      final key = _normalizeWhitespace(_stripHtml(match.group(1) ?? ''));
      final value = _normalizeWhitespace(_stripHtml(match.group(2) ?? ''));
      if (key.isNotEmpty && value.isNotEmpty) {
        fields[key] = value;
      }
    }
    return fields;
  }

  EventCategory? _detectCategory({
    required String? dataTypeAttr,
    required String text,
  }) {
    if (dataTypeAttr == 'car_rental' || dataTypeAttr == 'rental') {
      return EventCategory.carRental;
    }
    if (dataTypeAttr == 'accommodation' || dataTypeAttr == 'hotel') {
      return EventCategory.accommodation;
    }
    final rentalKeywords = <String>[
      '렌터카',
      '쏘카',
      '롯데렌터카',
      'SK렌터카',
      'sk렌터카',
      '그린카',
      '제주스타렌터카',
      '돌하루팡',
      '엔젤렌터카',
      '카모아',
      '토요타렌터카',
      '타임즈카',
      '닛폰렌터카',
      '카셰어링',
      '차량 대여',
      '배차',
      '반납 마감',
      '인수/반납',
    ];
    if (rentalKeywords.any(text.contains)) {
      return EventCategory.carRental;
    }
    final stayKeywords = <String>[
      '숙소',
      '호텔',
      '스테이',
      '리조트',
      '펜션',
      '료칸',
      '와타야',
      '체크인',
      '체크아웃',
      '야놀자',
      '여기어때',
    ];
    if (stayKeywords.any(text.contains)) {
      return EventCategory.accommodation;
    }
    return null;
  }

  String? _extractReservationCode(Map<String, String> fields, String text) {
    for (final entry in fields.entries) {
      if (entry.key.contains('예약번호') || entry.key.contains('예약 코드')) {
        return entry.value.trim();
      }
    }
    final patterns = <RegExp>[
      RegExp(r'예약번호(?:는|:|\s)*([A-Z0-9][A-Z0-9-]{4,})'),
      RegExp(r'\b([A-Z]{2,5}-[A-Z0-9]{2,8}-\d{4}-\d{3,6})\b'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m != null) {
        return m.group(1)?.trim();
      }
    }
    return null;
  }

  String? _extractTitle(
    Map<String, String> fields,
    String? htmlTitle,
    String plainText,
    EventCategory? category,
  ) {
    const labelPriority = <String>['숙소명', '업체명', '호텔명', '지점명', '시설명'];
    for (final label in labelPriority) {
      for (final entry in fields.entries) {
        if (entry.key.contains(label)) {
          return entry.value.replaceAll(RegExp(r'\s*\(샘플\)\s*$'), '').trim();
        }
      }
    }
    // Check well-known Korean booking providers in freeform text.
    const providers = <String>[
      '쏘카',
      '롯데렌터카',
      'SK렌터카',
      '그린카',
      '제주스타렌터카',
      '돌하루팡',
      '엔젤렌터카',
      '카모아',
      '야놀자',
      '여기어때',
    ];
    for (final provider in providers) {
      if (plainText.contains(provider)) {
        return category == EventCategory.carRental
            ? '$provider 렌터카 예약'
            : '$provider 숙소 예약';
      }
    }
    if (htmlTitle != null && htmlTitle.trim().isNotEmpty) {
      final cleaned = _normalizeWhitespace(_stripHtml(htmlTitle))
          .replaceAll(RegExp(r'^\[[^\]]+\]\s*'), '')
          .replaceAll(RegExp(r'\s*예약\s*(확인|완료|안내).*$'), '')
          .trim();
      if (cleaned.isNotEmpty && !cleaned.contains('배차 안내')) {
        return cleaned;
      }
    }
    return null;
  }

  DateTime? _extractDateTimeFromLabels(
    Map<String, String> fields,
    String plainText,
    List<String> labels,
  ) {
    for (final label in labels) {
      for (final entry in fields.entries) {
        if (entry.key.contains(label)) {
          final parsed = _parseDateTime(entry.value);
          if (parsed != null) return parsed;
        }
      }
    }
    for (final label in labels) {
      final m = RegExp('$label[^\\d]{0,12}(\\d{4}[-./년]\\s*\\d{1,2}[-./월]\\s*\\d{1,2}일?\\s*\\d{1,2}:\\d{2})')
          .firstMatch(plainText);
      if (m != null) {
        final parsed = _parseDateTime(m.group(1)!);
        if (parsed != null) return parsed;
      }
    }
    // Support short month/day date-times (e.g., "10/18 17:00", "10월 18일 17:00").
    for (final label in labels) {
      final shortSlash = RegExp(
        '$label[^\\d]{0,12}(\\d{1,2})\\s*[-./월]\\s*(\\d{1,2})일?\\s+(\\d{1,2}):(\\d{2})',
      ).firstMatch(plainText);
      if (shortSlash != null) {
        final month = int.parse(shortSlash.group(1)!);
        final day = int.parse(shortSlash.group(2)!);
        final hour = int.parse(shortSlash.group(3)!);
        final minute = int.parse(shortSlash.group(4)!);
        if (_isValidCalendarDate(2026, month, day) &&
            hour <= 23 &&
            minute <= 59) {
          return DateTime(2026, month, day, hour, minute);
        }
      }
    }
    return null;
  }

  bool _isValidCalendarDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return false;
    final dt = DateTime(year, month, day);
    return dt.year == year && dt.month == month && dt.day == day;
  }

  bool _containsInvalidCalendarDate(String text) {
    final normalized = text
        .replaceAll('년', '-')
        .replaceAll('월', '-')
        .replaceAll('일', ' ')
        .replaceAll('.', '-')
        .replaceAll('/', '-');
    final dateMatches = RegExp(r'\b(\d{4})\s*-\s*(\d{1,2})\s*-\s*(\d{1,2})\b')
        .allMatches(normalized);
    for (final m in dateMatches) {
      final year = int.parse(m.group(1)!);
      final month = int.parse(m.group(2)!);
      final day = int.parse(m.group(3)!);
      if (!_isValidCalendarDate(year, month, day)) {
        return true;
      }
    }
    // Check standalone short MM/DD or MM-DD tokens (avoiding years and times).
    final shortMatches = RegExp(r'(?<!\d[-])\b(\d{1,2})/(\d{1,2})\b')
        .allMatches(text);
    for (final m in shortMatches) {
      final month = int.parse(m.group(1)!);
      final day = int.parse(m.group(2)!);
      if (!_isValidCalendarDate(2026, month, day)) {
        return true;
      }
    }
    return false;
  }

  DateTime? _parseDateTime(String input) {
    final normalized = input
        .replaceAll('년', '-')
        .replaceAll('월', '-')
        .replaceAll('일', ' ')
        .replaceAll('.', '-')
        .replaceAll('/', '-');
    final m = RegExp(r'(\d{4})\s*-\s*(\d{1,2})\s*-\s*(\d{1,2})\s+(\d{1,2}):(\d{2})')
        .firstMatch(normalized);
    if (m == null) return null;
    final year = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final day = int.parse(m.group(3)!);
    final hour = int.parse(m.group(4)!);
    final minute = int.parse(m.group(5)!);
    if (!_isValidCalendarDate(year, month, day) || hour > 23 || minute > 59) {
      return null;
    }
    return DateTime(year, month, day, hour, minute);
  }

  DateTime? _extractKoreanDateOnly(String text) {
    final m = RegExp(r'(\d{4})\s*[-./년]\s*(\d{1,2})\s*[-./월]\s*(\d{1,2})일?')
        .firstMatch(text);
    if (m == null) return null;
    final year = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final day = int.parse(m.group(3)!);
    if (!_isValidCalendarDate(year, month, day)) return null;
    return DateTime(year, month, day);
  }

  String? _extractAddress(Map<String, String> fields, String text) {
    for (final entry in fields.entries) {
      if (entry.key.contains('도로명 주소') ||
          entry.key.contains('위치 주소') ||
          entry.key.contains('주소')) {
        return entry.value.replaceAll(RegExp(r'\s*\(예시 주소\)\s*'), '').trim();
      }
    }
    return _extractRoadAddressFromText(text);
  }

  String? _extractRoadAddressFromText(String text) {
    final m = RegExp(
      r'((?:제주특별자치도|강원특별자치도|서울특별시|부산광역시|인천광역시|경기도|전라남도|전북특별자치도|경상북도|경상남도|충청북도|충청남도)[^(),\n]{6,60}(?:로|길)\s*\d+(?:-\d+)?)',
    ).firstMatch(text);
    if (m != null) {
      return _normalizeWhitespace(m.group(1)!);
    }
    return null;
  }

  GeoCoord? _extractExplicitCoord(String text) {
    final m = RegExp(r'좌표\s*(-?\d{2}\.\d{3,})\s*,\s*(-?\d{3}\.\d{3,})')
        .firstMatch(text);
    if (m == null) return null;
    final lat = double.tryParse(m.group(1)!);
    final lng = double.tryParse(m.group(2)!);
    if (lat == null || lng == null) return null;
    return GeoCoord(lat: lat, lng: lng);
  }

  VehicleSizeClass? _detectVehicleClass(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('suv') ||
        text.contains('쏘렌토') ||
        text.contains('카니발') ||
        text.contains('팰리세이드') ||
        text.contains('싼타페') ||
        text.contains('승합')) {
      return VehicleSizeClass.suvLarge;
    }
    if (text.contains('경차') ||
        text.contains('모닝') ||
        text.contains('레이') ||
        text.contains('캐스퍼') ||
        text.contains('스파크')) {
      return VehicleSizeClass.compact;
    }
    if (text.contains('아반떼') ||
        text.contains('쏘나타') ||
        lower.contains('k5') ||
        text.contains('그랜저') ||
        text.contains('준중형') ||
        text.contains('중형')) {
      return VehicleSizeClass.sedan;
    }
    return null;
  }

  GeoCoord _inferCoordFromText(String text) {
    final poi = KoreaPoiDirectory.matchBestFromText(text);
    if (poi != null) {
      return poi.coord;
    }
    final regionCode = text.contains('강릉') || text.contains('경포')
        ? 'GANGNEUNG'
        : 'JEJU';
    return KoreaPoiDirectory.inferSubRegionAnchor(
      text,
      regionCode: regionCode,
    );
  }

  String? _findDuplicateEventId({
    required String? reservationCode,
    required DateTime startTime,
    required GeoCoord coord,
    required List<TimelineEvent> existingEvents,
    required List<ReservationDraft> priorDrafts,
  }) {
    final code = reservationCode?.trim();
    for (final ev in existingEvents) {
      if (code != null &&
          code.isNotEmpty &&
          ev.reservationCode != null &&
          ev.reservationCode!.trim() == code) {
        return ev.id;
      }
      final timeDiff = ev.startTime.difference(startTime).inMinutes.abs();
      final distKm = ev.coord.distanceKmTo(coord);
      if (timeDiff <= 30 && distKm <= 0.3) {
        return ev.id;
      }
    }
    for (final d in priorDrafts) {
      if (code != null &&
          code.isNotEmpty &&
          d.reservationCode != null &&
          d.reservationCode!.trim() == code) {
        return d.id;
      }
      final timeDiff = d.startTime.difference(startTime).inMinutes.abs();
      final distKm = d.coord.distanceKmTo(coord);
      if (timeDiff <= 30 && distKm <= 0.3) {
        return d.id;
      }
    }
    return null;
  }

  String _stripHtml(String input) {
    final withoutComments =
        input.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ');
    final withoutStyleScript = withoutComments
        .replaceAll(RegExp(r'<style[^>]*>.*?</style>', caseSensitive: false, dotAll: true), ' ')
        .replaceAll(RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false, dotAll: true), ' ');
    final withLineBreaks = withoutStyleScript.replaceAll(
      RegExp(r'<(?:br|/?p|/?div|/?tr|/?li|/?h[1-6])[^>]*>', caseSensitive: false),
      '\n',
    );
    final stripped = withLineBreaks.replaceAll(RegExp(r'<[^>]+>'), ' ');
    final decoded = stripped
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    return _normalizeWhitespace(decoded);
  }

  String _normalizeWhitespace(String input) {
    return input.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
