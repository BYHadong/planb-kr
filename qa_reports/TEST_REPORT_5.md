# PlanB KR — v4 Exhaustive QA Round 6 Report (`TEST_REPORT_5.md`)

- **Date:** 2026-12-29
- **Repository:** `d:\project\plan_b_trip`
- **Base Branch:** `master` (v4 Phase 1A + 1B: 32 offline mood tiles, `A+D` cards with `#tags`, Full CRUD `EventEditorSheet`, `추억` multi-trip archive & tag search tab, 5-tab `NavigationBar`)
- **Primary Test Device:** Android Emulator `emulator-5554` (AVD `Byc_device`, Android 15 API 35 x86_64)
- **Themes Covered:** `Light` (Travel Azure `#2563EB` / `#F7F8FA`) & `Dark` (Twilight `#0F141F` / `#60A5FA`)
- **Auto-Detected Platform Matrix:**
  - **Mobile Native (Slab + Foldable):** `TESTED` (5-tab shell, 32-tile offline asset bundle check, Full CRUD + Delete/Undo, Rainy mode dynamic tile switch, `추억` cross-trip `#오션뷰` filter, root-navigator modal sheets, `344×882 @ 1.3x` font, `720×880` unfolded, live Fold ↔ Unfold mid-CRUD retention)
  - **Web Design / Web App:** `TESTED` (`flutter build web`)
  - **PC Desktop & Tablet Native:** `N/A (mobile-first Flutter MVP)`
  - **Smartwatch / Wear OS:** `SKIPPED (No watch connected)` (`ro.build.characteristics=emulator`)

---

## 1. Platform & Resolution Summary (Round 6 Converged)

| Platform / Posture | Resolutions / Zoom Tested | KO/EN & Assets | Anti-Squish & 5-Tab Nav | CRUD & State | Bugs Found | Console / Logcat / Overflow Errors |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| Mobile Slab (`Byc_device`) | `448×997` dp Light, Dark & Rainy | PASS (`32/32` PNGs loaded) | PASS (`5` tabs crisp, modals above bar) | PASS (Create/Edit/Delete/Undo) | `0` (post-fix) | `0` |
| Foldable Folded Cover | `344×882` dp @ `1.3x` font, Light | PASS | PASS (`일정`, `플랜B`, `예약·고정`, `추억`, `공유·설정` single-line) | PASS | `0` | `0` |
| Foldable Unfolded Inner | `720×880` dp @ `1.0x` font | PASS | PASS (`760dp` cap + bottom nav) | PASS | `0` | `0` |
| Live Fold ↔ Unfold Mid-CRUD | `1032×2646` ↔ `2160×2640` in `EventEditorSheet` | PASS (auto-picked `말차·티 하우스`) | PASS | PASS (draft retained) | `0` | `0` |
| Smartwatch / Wear OS | N/A | SKIPPED | SKIPPED | SKIPPED | `-` | `-` |

---

## 2. Round 6 Defects Found, Fixed & Re-Verified

| ID | Class | Severity | Description | Root-Cause Fix | Re-Verify Result |
| :--- | :---: | :---: | :--- | :--- | :---: |
| `R6-A` | `[LOGIC]` | Medium | In `15_shared_readonly_mood.png`, beach-located restaurant `협재 해변 노천 식당` (`EventCategory.restaurant`, `#해물라면`) resolved to `09_spot_emerald_beach` (beach keywords summed `4` > food keyword + category `+1` = `3`). | Raised category-hint bonus in `MoodTileCatalog.resolveForEvent` from `+1` to `+4` and added regression test in `test/domain/mood_tile_and_crud_test.dart`. | **PASS** (renders `05_food_warm_noodle` steaming bowl tile in `15_shared_readonly_mood.png`) |
| `R6-B` | `[UI/UX]` | Low | Inside `EventEditorSheet` (`04`, `05`, `18`), the floating label `'일정 제목'` sat ~1px from the bottom of the horizontal 32-tile gallery captions. | Increased horizontal strip height `82 -> 88` and bottom spacing `spaceMd -> spaceLg + 4` in `lib/ui/sheets/event_editor_sheet.dart`. | **PASS** (clean breathing room in `04` and `18`) |
| `R6-C` | `[UI/UX]` | Low | Trip summary cards in `MemoriesArchiveScreen` wrapped `'제주 서부 렌터카 1박 2\n일'` on `232dp` width; `round6_v4_gallery_test.dart` tapped off-screen `#실내` chip so `12` captured unfiltered list. | Widened `_TripSummaryCard` from `232` to `264`, fixed `12` to tap visible `#오션뷰` and assert `17 -> 5` cross-trip filtering, and cleared `SnackBar`s / matched button labels & tooltips (`일정 메뉴`, `FloatingActionButton`). | **PASS** (`11`, `12`, `13` crisp; `R6_MEMORY_TAG_FILTER #오션뷰 17 -> 5`) |

---

## 3. Telemetry & Asset Verification

- `R6_INIT active=제주 서부 렌터카 1박 2일 archived=1`
- `R6_ALL_32_MOOD_TILES_VERIFIED=PASS` (`32/32` bundled PNGs > 1KB, `0` `Unable to load asset`)
- `R6_MID_CRUD_FOLD_RETENTION=PASS` (`성산일출봉 비 오는 날 티하우스` preserved + live mood-tile preview switched to `말차·티 하우스`)
- `R6_CRUD_CREATE_PRESENT=true` & `R6_CRUD_DELETE_UNDO=PASS`
- `R6_MEMORY_TAG_FILTER #오션뷰 17 -> 5` (spans **강릉** & **제주**)
- `R6_FLUTTER_ERRORS count=0`
- `R6_LOGCAT_MATCHES count=0` (checked `FlutterError`, `RenderFlex overflowed`, `Unable to load asset`, `FATAL EXCEPTION`, `ANR in kr.planb.plan_b_trip`)
- Rainy dynamic switching verified on Day 2 (`03_home_timeline_rainy_mode.png`): `한담해안산책로 루프탑 카페` switches cleanly to `08_cafe_rainy_drip`.

---

## 4. Galleries Delivered

- **`emulator_screenshots_v4/` (18 fresh PNGs + existing `00_mood_tiles_32_catalog.png` = 19 PNGs, all valid headers):**
  `01_home_timeline_ad_mood_light.png` through `18_mid_crud_fold_retention.png`
- **`assets/screenshots/` (20 curated PNGs synced for README):**
  Updated `home-light.png`, `home-dark.png`, `plan-b-tab.png`, `patch-review.png`, `parking-sheet.png`, `import-lock.png`, `share-settings-tab.png`, `shared-readonly.png`, `foldable-cover.png`, plus added `rainy-mode.png`, `event-editor.png`, `event-editor-edit.png`, `memories-tab.png`, `memories-filtered.png`, `memories-dark.png`, `unfolded-720dp.png`, `mood-tiles-catalog.png` (existing `deadline-warning.png`, `nav-picker.png`, `trigger-sheet.png` preserved).
