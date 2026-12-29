# PlanB KR — Post-Shell Exhaustive QA Round 4 & 5 Report (`TEST_REPORT_4.md`)

- **Date:** 2026-12-29
- **Repository:** `d:\project\plan_b_trip`
- **Base Branch & Commit:** `master` (`06523d6`, 4-tab `StatefulShellRoute.indexedStack` Bottom `NavigationBar` + airy consumer travel UI)
- **Primary Test Device:** Android Emulator `emulator-5554` (AVD `Byc_device`, Android 15 API 35 x86_64)
- **Themes Covered:** `Light` (Travel Azure `#2563EB` / `#F7F8FA` cloud canvas) & `Dark` (Twilight `#0F141F` / `#60A5FA` primary)
- **Auto-Detected Platform Matrix:**
  - **Mobile Native (Slab + Foldable):** `TESTED` (4-tab shell, modal sheets, full-screen `/patch-review` & `/share?data=...`, `344×882 @ 1.3x` font, `720×880` unfolded, live Fold ↔ Unfold mid-tab draft preservation)
  - **Web Design / Web App:** `TESTED` (`flutter build web` + Wasm dry run)
  - **PC Desktop & Tablet Native:** `N/A (mobile-first Flutter MVP)`
  - **Smartwatch / Wear OS:** `SKIPPED (No watch connected)` (`ro.build.characteristics=emulator`)

---

## 1. Platform & Resolution Summary (Round 5 Converged)

| Platform / Posture | Resolutions / Zoom Tested | KO/EN & Fuzzing | Anti-Squish & Shell Nav | Fault / Race Chaos | Bugs Found | Console / Logcat / Overflow Errors |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| Mobile Slab (`Byc_device`) | `448×997` dp Light & Dark | PASS | PASS (`4` tabs crisp, modals above bar) | PASS | `0` | `0` |
| Foldable Folded Cover | `344×882` dp @ `1.3x` font, Light | PASS | PASS (`일정`, `플랜B`, `예약·고정`, `공유·설정` single-line) | PASS | `0` | `0` |
| Foldable Unfolded Inner | `720×880` dp @ `1.0x` font | PASS | PASS (`760dp` cap + bottom nav) | PASS | `0` | `0` |
| Live Fold ↔ Unfold Mid-Tab | `1032×2646` ↔ `2160×2640` in `플랜B` (`124`-char KO/EN/XSS) | PASS | PASS | PASS | `0` | `0` |
| Smartwatch / Wear OS | N/A | SKIPPED | SKIPPED | SKIPPED | `-` | `-` |

---

## 2. Round 4 Defect Found & Fixed -> Round 5 Converged

| ID | Class | Severity | Description | Root-Cause Fix | Round 5 Result |
| :--- | :---: | :---: | :--- | :--- | :---: |
| `R4-01` | `[UI/UX]` | Medium | Modal bottom sheets (`PlanBTriggerSheet`, `ParkingAlternativesSheet`, `NavAppPickerSheet`) opened inside the nested `StatefulShellRoute` tab navigator, leaving the bottom `NavigationBar` exposed underneath and letting a snackbar cover `네이버지도` in `11_sheet_nav_app_picker.png`. | Added `useRootNavigator: true` to `showModalBottomSheet` in `nav_app_picker_sheet.dart`, `plan_b_trigger_sheet.dart`, and `parking_alternatives_sheet.dart`. | **PASS** (`06`, `10`, `11` float cleanly above the bottom nav bar) |

---

## 3. Telemetry & Verification Checks

- `R4_PARSER_GUARDS=PASS` (`2026-02-29` -> `null`, `2028-02-29` -> valid leap, XSS -> `null`)
- `R4_LIVE_FOLD_DRAFT_LEN=124` / `R4_LIVE_UNFOLD_TAB_DRAFT_PRESERVED=true`
- `R4_FLUTTER_ERRORS count=0`
- `R4_LOGCAT_MATCHES count=0`
- `flutter analyze --fatal-infos`: **0 issues**
- `flutter test`: **75 / 75 passed**
- `flutter build web` & `flutter build apk --debug`: **Succeeded**

---

## 4. Fresh v3 Gallery (`emulator_screenshots_v3/`) & Updated README Assets (`assets/screenshots/`)

- **16 fresh PNGs in `emulator_screenshots_v3/`:** `01_tab1_home_timeline_light.png` through `16_foldable_unfolded_720dp.png`.
- **12 curated README PNGs in `assets/screenshots/`:** `home-light.png`, `home-dark.png`, `plan-b-tab.png`, `trigger-sheet.png`, `patch-review.png`, `deadline-warning.png`, `parking-sheet.png`, `nav-picker.png`, `import-lock.png`, `share-settings-tab.png`, `shared-readonly.png`, `foldable-cover.png`.
