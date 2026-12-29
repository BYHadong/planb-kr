# PlanB KR — Exhaustive QA Round 1 Test Report (`TEST_REPORT_1.md`)

- **Date:** 2026-12-29
- **Repository:** `d:\project\plan_b_trip`
- **Base Branch & Baseline SHA:** `master` (`2a16f4a`)
- **Primary Test Device:** Android Emulator `emulator-5554` (AVD `Byc_device`, Android 15 API 35 x86_64, `1344×2992` @ `480` dpi = `448×997` dp)
- **Themes Covered:** `Light` & `Dark` (`cmd uimode night yes/no`)
- **Auto-Detected Platform Matrix:**
  - **Mobile Native (Slab + Foldable):** `TESTED` (`emulator-5554`, `1344×2992`, `1032×2646` Cover `344×882` dp, `2160×2640` Unfolded `720×880` dp, font scales `1.0x` / `1.3x`)
  - **Web Design / Web App:** `TESTED (build gate + responsive constraints scheduled in fix verification)`
  - **PC Desktop & Tablet Native:** `N/A (mobile-first Flutter MVP; max-width cap verified via wide unfolded posture)`
  - **Smartwatch / Wear OS:** `SKIPPED (No watch connected)` (`ro.build.characteristics=emulator`)

---

## 1. Platform & Resolution Summary

| Platform / Posture | Resolutions / Zoom Tested | KO/EN & Fuzzing | Anti-Squish Check | Fault / Race Chaos | Bugs Found | Console / Logcat / Overflow Errors |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| Mobile Slab (`Byc_device`) | `448×997` dp (`1344×2992` @ `480`), Light & Dark | FAIL (`R1-01`, `R1-03`) | PASS | FAIL (`R1-02`, `R1-06`) | 4 | `0` |
| Foldable Folded Cover | `344×882` dp (`1032×2646` @ `480`), `1.3x` font | PASS | FAIL (`R1-05a/b/c/e`) | PASS | 1 (multi-surface) | `0` (silent UI squishing!) |
| Foldable Unfolded Inner | `720×880` dp (`2160×2640` @ `480`), `1.0x` font | PASS | FAIL (`R1-05d`) | PASS | included in `R1-05` | `0` |
| Dark Mode (`cmd uimode night yes`) | `448×997` dp | PASS | FAIL (`R1-04`) | PASS | 1 | `0` |
| Smartwatch / Wear OS | N/A | SKIPPED | SKIPPED | SKIPPED | - | - |

---

## 2. Live Emulator Probes (Round 1)

- **`R1-01_PROBE`**: Typed `"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"` without tapping a chip -> `triggers=[TriggerVariableChip.closedOrWait] summary=[휴무/대기] 조건 반영 대안 1건 ops=[replace_event:cand_jeju_indoor_food_02]` (user prompt completely ignored!).
- **`R1-02_PROBE`**: Tapped `'스킵'` on deadline overrun warning banner, then `'적용 & 다음 일정 길찾기'` -> `afterSkipHasDrop=false stillHasOverrun=true` (warning not resolved, apply blocked!).
- **`R1-03_PROBE`**:
  - `invalidDate`: `"호텔 체크인 2026-02-31 15:00 제주시 애월해안로 274"` -> `2026-03-03T15:00:00.000` (silent calendar rollover!).
  - `xss`: `"<script>alert(1)</script>"` -> `"숙소 예약 (세부 확인 필요)@2026-05-15T15:00:00.000"` (fabricated draft!).
  - `garbage`: `"가나다라마바사"` -> `"숙소 예약 (세부 확인 필요)@2026-05-15T15:00:00.000"` (fabricated draft!).
  - `digits`: `"99999999"` -> `"숙소 예약 (세부 확인 필요)@2026-05-15T15:00:00.000"` (fabricated draft!).
- **`R1-06_PROBE`**: Tapped `'적용 & 다음 일정 길찾기'` -> `navSheetVisible=false` (`NavAppPickerSheet` never surfaced!).
- **Telemetry**: `FlutterError=0`, `RenderFlex overflowed=0`, `FATAL EXCEPTION=0`, `ANR=0` (yet visual inspection proved severe silent UI squishing!).

---

## 3. Discovered Bugs Table

| ID | Class | Severity | Platform / Resolution & Theme | Screen / Component | Triggering Payload / Action | Description | Before Screenshot | Status |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- | :--- | :---: |
| `R1-01` | `[LOGIC]` | High | Android `448×997` dp, Light | `PlanBTriggerSheet` -> `TripController` -> `OnDeviceLlmPatchService` | Type `"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"` without tapping chip | `_promptController.text` is ignored; defaults to `closedOrWait` instead of parsing Korean intent (`rain`, category, shift, skip). | `round1__R1-01__before.png` | Open |
| `R1-02` | `[LOGIC]` | High | Android `448×997` dp, Light | `PatchReviewScreen._buildWarningBanner` | Tap `'스킵'` then `'적용 & 다음 일정 길찾기'` | `'스킵'` only sets `_skipSelected = true` and shows a snackbar without appending `drop_event` for `recommendedDropEvent`; overrun persists. | `round1__R1-02__before.png` | Open |
| `R1-03` | `[LOGIC]` | Medium | Pure Dart / Android | `KoreaGmailReservationParser` | `"2026-02-31 15:00"`, `"<script>alert(1)</script>"`, `"가나다라마바사"`, `"99999999"` | `_parseDateTime` silently rolls over invalid calendar dates; `_defaultStage2Heuristic` uses `day + 1`; `parseFreeformText` fabricates fake drafts on garbage/XSS text. | Probe log (`R1-03_PROBE`) | Open |
| `R1-04` | `[UI/UX]` | High | Android `448×997` dp, OS Dark Mode | `PlanBApp`, `AppTheme`, all screens/sheets | `cmd uimode night yes` | `PlanBApp` lacks `darkTheme` and widgets hardcode daytime `AppTokens` colors; renders blinding white UI in OS Dark Mode. | `round1__R1-04__before.png` | Open |
| `R1-05` | `[UI/UX]` | High | Foldable Cover `344×882` dp @ `1.3x` font & Unfolded `720×880` dp | `HomeTimelineScreen`, `ParkingAlternativesSheet`, `SharedReadOnlyScreen`, `PatchReviewScreen`, `SyncStatusBanner` | Switch to `1032×2646` @ `480` + `1.3x` font / `2160×2640` @ `480` | `HomeTimelineScreen` AppBar crushes title to `"제주 서..."` and clips `2일차` chip to `"2"`; `ParkingAlternativesSheet` wraps `"이 주차장 연결"` vertically to `"이 주\n차장"` (clipped) and truncates `"이 주차장으..."`; `PatchReviewScreen` clips `"적용 & 다음\n일정 길찾기"` inside 54dp button; `SharedReadOnlyScreen` AppBar badge lacks `Flexible`; Unfolded stretches cards edge-to-edge with no max-width cap. | `round1__R1-05a__before.png`, `round1__R1-05b__before.png`, `round1__R1-05c__before.png`, `round1__R1-05d__before.png`, `round1__R1-05e__before.png` | Open |
| `R1-06` | `[UI/UX]` | Medium | Android `448×997` dp, Light | `PatchReviewScreen` -> `HomeTimelineScreen` | Tap `'적용 & 다음 일정 길찾기'` | Applies patch and pops home without surfacing `NavAppPickerSheet` for the next/modified stop. | `round1__R1-06__before.png` | Open |
