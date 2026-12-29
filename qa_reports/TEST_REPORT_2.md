# PlanB KR — Exhaustive QA Round 2 Test Report (`TEST_REPORT_2.md`)

- **Date:** 2026-12-29
- **Repository:** `d:\project\plan_b_trip`
- **Base Branch:** `master` (Round 1 fixes merged at `07b5009`)
- **Primary Test Device:** Android Emulator `emulator-5554` (AVD `Byc_device`, Android 15 API 35 x86_64)
- **Themes Covered:** `Light` & `Dark` (`cmd uimode night yes/no`)
- **Auto-Detected Platform Matrix:**
  - **Mobile Native (Slab + Foldable):** `TESTED` (`448×997` dp, `344×882` dp Cover @ `1.3x` font, `720×880` dp Unfolded @ `1.0x` font, live Fold ↔ Unfold mid-form transition)
  - **Web Design / Web App:** `TESTED` (`flutter build web` + Wasm dry run succeeded; `1280px` max-width `760dp` cap tested)
  - **PC Desktop & Tablet Native:** `N/A (mobile-first Flutter MVP)`
  - **Smartwatch / Wear OS:** `SKIPPED (No watch connected)` (`ro.build.characteristics=emulator`)

---

## 1. Platform & Resolution Summary

| Platform / Posture | Resolutions / Zoom Tested | KO/EN & Fuzzing | Anti-Squish Check | Fault / Race Chaos | Bugs Found | Console / Logcat / Overflow Errors |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| Mobile Slab (`Byc_device`) | `448×997` dp (`1344×2992` @ `480`), Light & Dark | PASS | PASS | PASS | `0` | `0` |
| Foldable Folded Cover | `344×882` dp (`1032×2646` @ `480`), `1.3x` font, Dark & Light | PASS | PASS | PASS | `0` | `0` |
| Foldable Unfolded Inner | `720×880` dp (`2160×2640` @ `480`), `1.0x` font | PASS | PASS | PASS | `0` | `0` |
| Live Fold ↔ Unfold Mid-Form | `1032×2646` ↔ `2160×2640` inside `PlanBTriggerSheet` (`124`-char KO/EN/XSS draft) | PASS | PASS | PASS | `0` | `0` |
| Smartwatch / Wear OS | N/A | SKIPPED | SKIPPED | SKIPPED | `-` | `-` |

---

## 2. Previous-Round Re-Break Verification

| Bug ID | Original Defect | Re-Break Attack Attempted (Adjacent Input / Resolution) | Result |
| :--- | :--- | :--- | :---: |
| `R1-01` | Prompt ignored in `PlanBTriggerSheet` | Typed Korean prompt `"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"`, clamped shifts (`1분`, `999분`), control chars (`\x00\x07`), 300-char cap, and 124-char mixed KO/EN/XSS string | **PASS** |
| `R1-02` | `'스킵'` did not append `drop_event` | Tapped `'스킵'` on deadline overrun warning -> verified `DROP` added, overrun resolved, and `LOCK` refusal guard | **PASS** |
| `R1-03` | Invalid calendar dates & garbage drafts | Probed `2026-02-29` (invalid -> `null`), `2028-02-29` (valid leap -> `2028-02-29T15:00`..`2028-03-01T11:00`), `2026-04-31` (invalid -> `null`), XSS/Hangul/digits (`null`) | **PASS** |
| `R1-04` | Missing Dark Mode theme | Verified `cmd uimode night yes`, manual `cycleThemeMode()` toggle (`system -> light -> dark`), and contrast on Home/Trigger/Parking/Review/Import/Share | **PASS** |
| `R1-05` | Narrow `344dp` squishing & `720dp` stretch | Compound stress (`344×882` + Dark + `1.3x` font + offline + stale + Undo + 124-char string), `ParkingAlternativesSheet` button threshold tuned to `< 430dp` (no truncation on `448dp`), `760dp` max-width cap | **PASS** |
| `R1-06` | No post-apply nav picker | Applied rain patch -> verified `NavAppPickerSheet` opens targeting modified stop with KakaoNavi / Tmap / Naver Map | **PASS** |

---

## 3. Discovered Bugs Table

**0 bugs found.** (Visual inspection during gallery QA tightened `ParkingAlternativesSheet`'s vertical-stack breakpoint from `< 390` to `< 430` so `"이 주차장 연결"` never truncates on `448dp` phones; all gates and Round 2 re-verification passed cleanly afterwards.)

---

## 4. Telemetry & Build Gate Verification

- `flutter analyze --fatal-infos`: **0 issues**
- `flutter test`: **70 / 70 passed**
- `flutter build web`: **Succeeded** (`Built build\web`, Wasm dry run succeeded)
- `flutter drive` Round 2 (`integration_test/round2_gallery_test.dart`): **PASS**
  - `R2_REBREAK_R103=PASS`
  - `R2_LIVE_FOLD_DRAFT_LEN=124`
  - `R2_LIVE_UNFOLD_DRAFT_PRESERVED=true`
  - `R2_FLUTTER_ERRORS count=0`
  - `R2_LOGCAT_MATCHES count=0`

---

## 5. Complete 16-Screen Mobile Showcase Gallery

All 16 PNGs saved identically in `qa_reports/screenshots/` and parent `emulator_screenshots/`:

1. `01_home_timeline_day1_light.png`
2. `02_home_timeline_rain_sim_bottom.png`
3. `03_sheet_plan_b_trigger.png`
4. `04_patch_review_replace_diff.png`
5. `05_patch_review_deadline_warning.png`
6. `06_patch_review_safe_rollback.png`
7. `07_home_applied_offline_undo.png`
8. `08_sheet_parking_alternatives.png`
9. `09_sheet_nav_app_picker.png`
10. `10_import_lock_gmail_scanned.png`
11. `11_import_lock_manual_paste.png`
12. `12_shared_read_only_view.png`
13. `13_dark_mode_home_timeline.png`
14. `14_dark_mode_trigger_and_patch.png`
15. `15_foldable_cover_344dp_130font.png`
16. `16_foldable_unfolded_720dp.png`
