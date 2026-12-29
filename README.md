# PlanB KR (`plan_b_trip`)

국내 렌터카·자유여행 중 **비 옴 / 휴무·대기 / 주차 대안 / 체력 방전** 같은 돌발 변수가 생겼을 때, 고정 예약(`LOCK`)과 반납 마감을 지키며 **검증된 JSON Patch**로 일정을 즉시 재조정하는 온디바이스·서버리스 Flutter MVP 앱입니다.

## 아키텍처

엄격한 계층 분리 원칙을 따르며, `lib/**` 전역에서 `dart:io` 사용을 금지해 웹(Web)과 모바일(Android/iOS/Windows)에서 동일하게 동작합니다.

- `lib/domain/` — 순수 Dart 도메인 계층 (Flutter 의존성 없음)
  - 모델: `TripPlan`, `TimelineEvent`, `PlaceCandidate`, `ParkingCandidate`, `WeatherSnapshot`, `ReservationDraft`, `TimelinePatchDocument`, `SyncQueueItem`
  - 검증기: `PatchSchemaValidator`, `TimelinePatchValidator` (`LOCK` 불변성, 허용 후보 ID 검증, 연쇄 이동 시간 계산, 마감 초과 경고 및 `DROP` 추천)
  - 서비스: `CandidatePreFilter`, `TimelineSegmentCalculator`, `PatchApplier`
  - 계약: `lib/domain/repositories/service_contracts.dart`
- `lib/data/` — 데이터·파서·오프라인 동기화·딥링크 계층
  - `gmail/`: 2단계(정규식/규칙 + 소형 LLM 폴백) 예약 HTML/텍스트 파서
  - `public_data/`: 기상청 단기예보(`KmaWeatherService`), TourAPI(`TourApiPlaceService`), 전국 주차장 표준데이터(`PublicParkingService`) 클라이언트 및 오프라인 폴백
  - `llm/`: `OnDeviceLlmPatchService` (제한된 재시도 루프, 검증 오류 피드백, 선택적 클라우드 폴백, 안전 롤백)
  - `storage/`: `SharedPrefsTimelineStorage`, `OfflineSyncServiceImpl` (`pending_push` 지수 백오프 큐, `x_planb_source: 'planb_kr'` 루프 방지 메타데이터)
  - `navigation/`: `KoreaNavigationLauncher` (카카오내비·티맵·네이버지도 딥링크 검증 및 웹 폴백)
  - `share/`: `GzipShareSnapshotCodec` (UTF-8 JSON → GZip → URL-safe Base64 서버리스 스냅샷)
- `lib/core/` — `AppRoutes`, `AppTokens` / `AppTheme` (`kMinDriverTouchHeight = 54.0`), Riverpod `TripController` / `TripState`
- `lib/di/` — `appServiceOverrides(SharedPreferences prefs)` 의존성 주입 설정
- `lib/router/` — `GoRouter` 라우트 매핑
- `lib/ui/` — 한 손 조작 친화(`>= 54dp`) 모바일 화면 및 바텀시트

## 화면 구성 (4 Screens + 2 Bottom Sheets)

1. **`HomeTimelineScreen` (`/`)**: 날짜 선택, 날씨 배지(비 옴 시뮬레이션), 온라인/오프라인 토글, 고정 변수 칩(`비 옴`, `휴무/대기`, `주차 대안`, `체력 방전`), `말로 수정하기`, `LOCK`/`FLEX` 타임라인, `공유 링크`, `가져오기`
2. **`PlanBTriggerSheet`**: 자연어 요청 입력, 제약 조건 칩, 추론 상태 배지, `패치 초안 만들기`
3. **`PatchReviewScreen` (`/patch-review`)**: `REPLACE`/`SHIFT`/`DROP`/`ATTACH_PARKING` 전후 비교(Diff), 마감 초과 경고(`스킵` / `마감 연장 확인`), 실패 시 안전 롤백(`원래 일정 유지`), `적용 & 다음 일정 길찾기`
4. **`ParkingAlternativesSheet`**: 면책 문구(`"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."`), 공영/유료 배지, 도보 거리/시간, `이 주차장으로 길찾기`
5. **`ImportLockScreen` (`/import`)**: 차량 크기/탐색 반경 설정, 샘플 Gmail 스캔 및 중복 감지/폴백 배지, 자유 텍스트 파싱, `LOCK` 확정 반영
6. **`SharedReadOnlyScreen` (`/share?data=...`)**: 1-에디터 정책 기반 `읽기 전용 스냅샷` (편집 버튼 비노출, 길찾기만 허용)

## 문서 및 에이전트 스킬

- 기획/설계 문서
  - [docs/planb_kr_prd.md](docs/planb_kr_prd.md)
  - [docs/planb_kr_screen_design.md](docs/planb_kr_screen_design.md)
  - [docs/planb_kr_workflow.md](docs/planb_kr_workflow.md)
  - [docs/flutter_antigravity_guide.md](docs/flutter_antigravity_guide.md)
  - [AGENTS.md](AGENTS.md)
- `.agents/skills/` (5종)
  - `flutter-architecture-state`
  - `deterministic-patch-schema`
  - `on-device-llm-fallback`
  - `parser-fixture`
  - `deeplink-offline-queue`

## 실행, 분석, 테스트 및 빌드

```powershell
# 의존성 설치
flutter pub get

# 정적 분석 (info 포함 0건 필수)
flutter analyze --fatal-infos

# 전체 단위/위젯/통합 테스트
flutter test

# 웹 빌드 검증
flutter build web

# 앱 실행
flutter run
```
