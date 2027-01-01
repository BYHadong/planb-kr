/// Core enumerations for the PlanB Trip domain layer.
///
/// This file is pure Dart (no Flutter imports and no `dart:io`).
library;

enum VehicleSizeClass {
  compact('경차·소형'),
  sedan('준중형·중형'),
  suvLarge('SUV·대형·승합');

  const VehicleSizeClass(this.label);

  final String label;

  String toJson() => name;

  static VehicleSizeClass fromJson(String value) {
    return VehicleSizeClass.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VehicleSizeClass.sedan,
    );
  }
}

enum WeatherCondition {
  sunny('맑음'),
  cloudy('흐림'),
  rain('비'),
  heavyRain('호우'),
  snow('눈');

  const WeatherCondition(this.label);

  final String label;

  bool get isPrecipitation =>
      this == WeatherCondition.rain ||
      this == WeatherCondition.heavyRain ||
      this == WeatherCondition.snow;

  String toJson() => name;

  static WeatherCondition fromJson(String value) {
    return WeatherCondition.values.firstWhere(
      (e) => e.name == value,
      orElse: () => WeatherCondition.sunny,
    );
  }
}

enum EventCategory {
  accommodation('숙소'),
  carRental('렌터카'),
  restaurant('식당'),
  cafe('카페'),
  attraction('명소'),
  shopping('쇼핑'),
  rest('휴식');

  const EventCategory(this.label);

  final String label;

  String toJson() => name;

  static EventCategory fromJson(String value) {
    return EventCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => EventCategory.attraction,
    );
  }
}

enum ReservationSource {
  manual('직접 입력'),
  gmailAccommodation('Gmail 숙소'),
  gmailCarRental('Gmail 렌터카'),
  calendarImport('캘린더 가져오기'),
  googleMapsList('구글 지도 리스트');

  const ReservationSource(this.label);

  final String label;

  String toJson() => name;

  static ReservationSource fromJson(String value) {
    return ReservationSource.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReservationSource.manual,
    );
  }
}

enum TriggerVariableChip {
  rain('비 옴'),
  closedOrWait('휴무/대기'),
  parkingAlternative('주차 대안'),
  lowEnergy('체력 방전');

  const TriggerVariableChip(this.label);

  final String label;

  String toJson() => name;

  static TriggerVariableChip fromJson(String value) {
    return TriggerVariableChip.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TriggerVariableChip.rain,
    );
  }
}

enum PatchOpType {
  replaceEvent('replace_event', '일정 교체'),
  shiftEvent('shift_event', '시간 이동'),
  dropEvent('drop_event', '일정 제외'),
  attachParking('attach_parking', '주차장 연결');

  const PatchOpType(this.wireName, this.label);

  final String wireName;
  final String label;

  String toJson() => wireName;

  static PatchOpType? tryFromWire(String? value) {
    if (value == null) return null;
    for (final op in PatchOpType.values) {
      if (op.wireName == value) return op;
    }
    return null;
  }

  static PatchOpType fromWire(String value) {
    final parsed = tryFromWire(value);
    if (parsed == null) {
      throw FormatException('Unknown PatchOpType wire value: $value');
    }
    return parsed;
  }
}

enum InferencePhase {
  idle('대기 중'),
  inferringOnDevice('온디바이스 AI 분석 중'),
  validatingConstraints('일정 제약 조건 검증 중'),
  usingFallback('로컬 규칙 대안 생성 중'),
  completed('대안 생성 완료'),
  failedSafeKeep('안전 모드로 기존 일정 유지');

  const InferencePhase(this.label);

  final String label;
}

enum NavAppType {
  kakaoNavi('카카오내비'),
  tmap('티맵'),
  naverMap('네이버지도'),
  googleMaps('구글 지도'),
  yahooCarNavi('Yahoo! 카내비'),
  appleMaps('애플 지도');

  const NavAppType(this.label);

  final String label;

  String toJson() => name;

  static NavAppType fromJson(String value) {
    return NavAppType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NavAppType.kakaoNavi,
    );
  }
}

enum DeadlineMarginLevel {
  safe('여유'),
  tight('빠듯함'),
  critical('위험');

  const DeadlineMarginLevel(this.label);

  final String label;

  static DeadlineMarginLevel fromBufferMinutes(int bufferMinutes) {
    if (bufferMinutes >= 30) return DeadlineMarginLevel.safe;
    if (bufferMinutes >= 10) return DeadlineMarginLevel.tight;
    return DeadlineMarginLevel.critical;
  }
}

enum SyncTaskType {
  calendarPush('calendar_push'),
  shareSnapshotRefresh('share_snapshot_refresh');

  const SyncTaskType(this.wireName);

  final String wireName;

  String toJson() => wireName;

  static SyncTaskType fromJson(String value) {
    return SyncTaskType.values.firstWhere(
      (e) => e.wireName == value || e.name == value,
      orElse: () => SyncTaskType.calendarPush,
    );
  }
}
