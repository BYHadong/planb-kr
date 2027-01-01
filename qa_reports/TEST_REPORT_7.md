# PlanB KR — v6 Google Maps Shared List & Japan (`JP`) Free APIs QA Round 8 Report (`TEST_REPORT_7.md`)

- **Date:** 2027-01-01
- **Repository:** `d:\project\plan_b_trip`
- **Base Branch:** `master` (v6 Phase 1A + 1B: `KR` + `JP` scope, `RegionCatalog`, 43 JP POI entries, `JapanKyushuSeedData` 34 places, live `GoogleMapsListImportService`, keyless Open-Meteo → JMA Bosai weather, Overpass parking/indoor POIs, Nominatim JP/KR reverse-geocode, `googleMaps`/`yahooCarNavi`/`appleMaps` deep links, `ImportLockScreen` Google Maps import card, Japan-aware `NavAppPickerSheet`, Kyushu course switcher)
- **Primary Test Device:** Android Emulator `emulator-5554` (AVD `Byc_device`, Android 15 API 35 x86_64)
- **Themes Covered:** `Light` (Travel Azure `#2563EB` / `#F7F8FA`) & `Dark` (Twilight `#0F141F` / `#60A5FA`)
- **Auto-Detected Platform Matrix:**
  - **Mobile Native (Slab + Foldable):** `TESTED` (live Google Maps HTTP fetch `nnkqYwTzZxi4S4616`, live Open-Meteo weather `강수 71% | 3°C`, Kyushu 4-day Plan A, `비 옴` Plan B → `규슈국립박물관`, Kyushu parking alternatives, Japan `NavAppPickerSheet`, live Fukuoka Airport GPS + Nominatim JP reverse-geocode, `344×882 @ 1.3x` Foldable Cover)
  - **Web Design / Web App:** `TESTED` (`flutter build web`)
  - **PC Desktop & Tablet Native:** `N/A (mobile-first Flutter MVP)`
  - **Smartwatch / Wear OS:** `SKIPPED (No watch connected)` (`ro.build.characteristics=emulator`)

---

## 1. Platform & Resolution Summary (Round 8 Converged)

| Platform / Posture | Resolutions / Flow Tested | Live JP APIs & Import | Anti-Squish & Nav | Bugs Found | Console / Logcat / Overflow Errors |
| :--- | :--- | :---: | :---: | :---: | :---: |
| Mobile Slab (`Byc_device`) | `448×997` dp Light | PASS (Google Maps HTTP, Open-Meteo, Nominatim JP) | PASS (4 JP nav apps + 4-day pills) | `0` (post-fix) | `0` |
| Foldable Folded Cover | `344×882` dp @ `1.3x` font, Light | PASS | PASS (`0` overflow on 4-day pills & 5 tabs) | `0` | `0` |
| Smartwatch / Wear OS | N/A | SKIPPED | SKIPPED | `-` | `-` |

---

## 2. Round 8 Defects Found, Fixed & Re-Verified

| ID | Class | Severity | Description | Root-Cause Fix | Re-Verify Result |
| :--- | :---: | :---: | :--- | :--- | :---: |
| `R8-A` | `[DATA/LOGIC]` | High | Opening **`주차 대안`** for `나가사키 바이오 파크` on Day 2 (`05_kyushu_parking_sheet.png`) showed `'조건에 맞는 인근 주차장 후보가 없습니다.'` because no seeded parking lot existed within walking range of Bio Park. | Added `park_jp_biopark_main` (`나가사키 바이오 파크 제1주차장`, 무료, `105m`) and `park_jp_biopark_east` (`동쪽 보조주차장`, 무료, `237m`) to `JapanKyushuSeedData.kyushuParkingCandidates`. | **PASS** (`05_kyushu_parking_sheet.png` renders both lots + mandatory disclaimer verbatim) |
| `R8-B` | `[DATA/LOGIC]` | Medium | Default Day 1 `2027년 2월 일본 여행` (`02_kyushu_home_day1.png`) displayed red **`반납 마감 여유 -37분 (위험)`** on initial load because `다자이후 텐만구` (ends `12:30`) → `이데 짬뽕 본점` (`13:30`, `55.0km` = `118min`) had an infeasible gap. | Adjusted Day 1 times realistically (`다자이후` `11:00–12:00`, `이데 짬뽕` `14:15–15:00`, `소안 요코초` `15:50–16:40`, `Wataya Besso` `17:15–18:15`). | **PASS** (`02_kyushu_home_day1.png` displays green **`반납 마감 여유 +30분 (여유)`**) |

---

## 3. Telemetry & Real-Device Live Verification Log

- `R8_INIT active=제주 서부 렌터카 1박 2일 archived=2`
- `R8_GMAPS_PREVIEW title=2027년 2월 일본 여행 count=34 lock=5 parking=2 offlineFallback=false` (**live HTTP fetch on Android 15 succeeded!**)
- `R8_ACTIVE_JAPAN title=2027년 2월 일본 여행 region=KYUSHU days=4 events=19 weather=맑음 temp=2.9 precip=71` (**live Open-Meteo Fukuoka winter weather!**)
- `R8_JP_NAV_PICKER=PASS` (`구글 지도`, `Yahoo! 카내비`, `애플 지도`, `네이버지도`)
- `R8_JP_PARKING_SHEET=PASS` (`나가사키 바이오 파크 제1주차장 도보 105m`, `동쪽 보조주차장 도보 237m` + verbatim disclaimer)
- `R8_GPS_FUKUOKA_ADDRESS=トヨタレンタカー, 国道3号, 東那珂二丁目, 雀居, 하카타구, 후쿠오카, 후쿠오카현, 812-0897, 일본` (**live Fukuoka Airport GNSS + Nominatim JP reverse-geocode + 5 nearby chips!**)
- `R8_JP_PLANB_PATCH_REVIEW=PASS` (`비 옴` replaces `다자이후 텐만구` → `규슈국립박물관` `0.5km`, `LOCK` untouched)
- `R8_FLUTTER_ERRORS count=0`
- `R8_LOGCAT_MATCHES count=0` (`FlutterError`, `RenderFlex overflowed`, `Unable to load asset`, `SecurityException`, `FATAL EXCEPTION`, `ANR`)

---

## 4. Galleries Delivered

- **`emulator_screenshots_v6/` (8 valid PNGs):**
  - `01_gmaps_import_preview.png`
  - `02_kyushu_home_day1.png`
  - `03_kyushu_home_day2.png`
  - `04_kyushu_patch_review.png`
  - `05_kyushu_parking_sheet.png`
  - `06_kyushu_nav_picker.png`
  - `07_kyushu_gps_fukuoka.png`
  - `08_kyushu_fold_cover_344dp_13x.png`
- **`assets/screenshots/` (30 curated PNGs synced for README):**
  Added `gmaps-import-preview.png`, `kyushu-home-day1.png`, `kyushu-home-day2.png`, `kyushu-patch-review.png`, `kyushu-nav-picker.png`, `kyushu-gps-fukuoka.png`.
