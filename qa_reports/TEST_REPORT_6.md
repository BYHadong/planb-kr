# PlanB KR — v5 Smart Address Assistant Exhaustive QA Round 7 Report (`TEST_REPORT_6.md`)

- **Date:** 2026-12-29
- **Repository:** `d:\project\plan_b_trip`
- **Base Branch:** `master` (v5 Phase 1A + 1B: 67-entry pure-Dart `KoreaPoiDirectory`, `AddressSmartParser`, real Android `MethodChannel("kr.planb.plan_b_trip/location")`, offline-first `HybridKoreaAddressResolverService`, `EventEditorSheet` smart helpers, `ImportLockScreen` auto-address fill, `TimelineEventCard` search-fallback badge)
- **Primary Test Device:** Android Emulator `emulator-5554` (AVD `Byc_device`, Android 15 API 35 x86_64)
- **Themes Covered:** `Light` (Travel Azure `#2563EB` / `#F7F8FA`) & `Dark` (Twilight `#0F141F` / `#60A5FA`)
- **Auto-Detected Platform Matrix:**
  - **Mobile Native (Slab + Foldable):** `TESTED` (real Android GNSS `geo fix 126.4929 33.5070`, live Nominatim KR reverse-geocode, real Android GPS timeout fallback, rental-car auto-detection banner, in-car POI search, manual paste auto-fill, blank-address search-fallback card, `344×882 @ 1.3x` font, Dark Mode modal backdrop reactivity)
  - **Web Design / Web App:** `TESTED` (`flutter build web`)
  - **PC Desktop & Tablet Native:** `N/A (mobile-first Flutter MVP)`
  - **Smartwatch / Wear OS:** `SKIPPED (No watch connected)` (`ro.build.characteristics=emulator`)

---

## 1. Platform & Resolution Summary (Round 7 Converged)

| Platform / Posture | Resolutions / Flow Tested | GPS & Smart Address | Anti-Squish & Dark Mode | Bugs Found | Console / Logcat / Overflow Errors |
| :--- | :--- | :---: | :---: | :---: | :---: |
| Mobile Slab (`Byc_device`) | `448×997` dp Light & Dark | PASS (real GNSS + Nominatim KR + timeout fallback) | PASS (`R7-A` dark modal sheet fixed) | `0` (post-fix) | `0` |
| Foldable Folded Cover | `344×882` dp @ `1.3x` font, Light | PASS (3 helper chips + search + 5 quick-picks) | PASS (`0` overflow) | `0` | `0` |
| `예약·고정` Manual Paste | `'롯데렌터카 05/15 10:00 제주공항'` | PASS (auto-filled `제주특별자치도 제주시 공항로 2 (롯데렌터카 제주오토하우스)`) | PASS | `0` | `0` |
| Smartwatch / Wear OS | N/A | SKIPPED | SKIPPED | `-` | `-` |

---

## 2. Round 7 Defect Found, Fixed & Re-Verified

| ID | Class | Severity | Description | Root-Cause Fix | Re-Verify Result |
| :--- | :---: | :---: | :--- | :--- | :---: |
| `R7-A` | `[UI/UX]` | High | When Dark Mode was toggled while a modal bottom sheet was open (`08_editor_dark_mode.png`), the sheet's outer rounded container stayed pure white (`#FFFFFF`) because all 4 sheets passed a snapshot `backgroundColor: colors.surface` into `showModalBottomSheet(...)`. | Removed hardcoded `backgroundColor: colors.surface` from `EventEditorSheet.show`, `ParkingAlternativesSheet.show`, `PlanBTriggerSheet.show`, and `NavAppPickerSheet.show` so all 4 modals inherit the live reactive `BottomSheetThemeData.backgroundColor` from `AppTheme.light()` / `AppTheme.dark()`. | **PASS** (`08_editor_dark_mode.png` renders true twilight dark backdrop with crisp contrast) |

---

## 3. Telemetry & Real-Device Verification Log

- `R7_AUTO_DETECT_LOTTE=PASS` (`'롯데렌터카 제주'` -> `'자동 인식: 롯데렌터카 제주오토하우스'` + `'주소 채우기'`)
- `R7_GPS_OK_ADDRESS=2, 공항로, 용담이동, 용담2동, 제주시, 제주특별자치도, 63115, 대한민국` (real Android `LocationManager` + live `geo fix 126.4929 33.5070` + Nominatim KR reverse-geocode + 5 nearby rental-car chips!)
- `R7_DENIED_BANNER_TEXTS=[..., GPS 응답 시간이 초과되어 여행 지역 추천 장소를 표시합니다.]` (real Android 3.5s `timeout` graceful fallback captured cleanly in `03_editor_gps_permission_denied_fallback.png` — note `flutter drive` auto-grants runtime permissions via `-g`, while `permissionDenied` is additionally verified in `test/domain/address_smart_parser_and_poi_test.dart` & `test/ui/smart_address_editor_test.dart` with zero `SecurityException`!)
- `R7_PLACE_SEARCH_OSULLOC=PASS` (`'오설록'` -> `'오설록 티뮤지엄'`, `내장 POI`)
- `R7_APPROX_LOCATION_CARD=PASS` (`'우도 숨은 땅콩아이스크림'` -> `'주소 미입력 · 상호명 검색 길찾기'`)
- `R7_PASTE_DRAFTS count=1 first=롯데렌터카 렌터카 예약 | 제주특별자치도 제주시 공항로 2 (롯데렌터카 제주오토하우스)`
- `R7_IMPORT_AUTO_ADDRESS=PASS`
- `R7_FLUTTER_ERRORS count=0`
- `R7_LOGCAT_MATCHES count=0` (checked `FlutterError`, `RenderFlex overflowed`, `Unable to load asset`, `SecurityException`, `FATAL EXCEPTION`, `ANR in kr.planb.plan_b_trip`)

---

## 4. Galleries Delivered

- **`emulator_screenshots_v5/` (8 valid PNGs):**
  - `01_editor_smart_address_auto_detect.png`
  - `02_editor_gps_jeju_airport_ok.png`
  - `03_editor_gps_permission_denied_fallback.png`
  - `04_editor_place_search_panel.png`
  - `05_import_lock_manual_paste_autofill.png`
  - `06_home_approximate_location_card.png`
  - `07_editor_fold_cover_344dp_13x.png`
  - `08_editor_dark_mode.png`
- **`assets/screenshots/` (24 curated PNGs synced for README):**
  Updated `event-editor.png`, `import-lock.png`; added `smart-address-gps.png`, `smart-address-search.png`, `smart-address-fallback.png`, `approximate-location-card.png`.
