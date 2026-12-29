# PlanB KR — Round 1 Bugfix Report (`BUGFIX_REPORT_1.md`)

- **Date:** 2026-12-29
- **Logic Fixes Commit (`master`):** `82caa12`
- **UI/UX Branch:** `test/test-no-1` -> merged cleanly into `master` (`--no-ff`, branch deleted)
- **Watch Build Status:** `SKIPPED - No watch connected` (`ro.build.characteristics=emulator`)

---

## 1. Fixed Bugs

| ID | Class | Root Cause | Fix Summary | Regression Tests Added |
| :--- | :---: | :--- | :--- | :--- |
| `R1-01` | `[LOGIC]` | `_promptController.text` in `PlanBTriggerSheet` was never passed to `TripController.generatePlanBPatch` or `OnDeviceLlmPatchService.generatePatch`. | Added pure-Dart `KoreanPromptIntent` (control-char sanitization, 300-char cap, trigger extraction, category preference, shift clamping `5..180`, drop detection) and plumbed optional `String? userPrompt` through `PlanBTriggerSheet` -> `TripController` -> `LlmPatchGeneratorService` / `OnDeviceLlmPatchService`. | `test/regression_round1_logic_test.dart` (4 tests) |
| `R1-02` | `[LOGIC]` | `PatchReviewScreen._buildWarningBanner` `'스킵'` only toggled local `_skipSelected` and showed a snackbar without adding `drop_event` for `recommendedDropEvent`. | Added `TripController.applyRecommendedDropToPendingPatch()` (appends `drop_event`, refuses `LOCK` events, removes conflicting ops on the same target, re-validates via `TimelinePatchValidator.validate`) and wired `'스킵'` to call it. | `test/regression_round1_logic_test.dart` (2 tests) |
| `R1-03` | `[LOGIC]` | `KoreaGmailReservationParser` allowed rollover dates (`2026-02-31` -> `2026-03-03`), used `day + 1`, and fabricated `숙소 예약` drafts on garbage/XSS strings. | Added strict `_isValidCalendarDate` & `_containsInvalidCalendarDate` checks, switched `day + 1` to `.add(const Duration(days: 1))`, and returned `null` from `parseFreeformText` when no concrete reservation signal exists. | `test/regression_round1_logic_test.dart` (2 tests) |
| `R1-04` | `[UI/UX]` | `PlanBApp` lacked `darkTheme` / `themeMode` and UI widgets hardcoded daytime `AppTokens` colors. | Added `AppColors extends ThemeExtension<AppColors>` (`light`, `dark`, `of(context)`), `AppTheme.dark()`, `ThemeMode` state + `cycleThemeMode()` in `TripController`, AppBar theme toggle icon, and migrated all screens/sheets/widgets to `AppColors.of(context)`. | `test/regression_round1_ui_test.dart` |
| `R1-05` | `[UI/UX]` | Narrow `344×882` @ `1.3x` font squished `HomeTimelineScreen` header/day chips, clipped buttons in `ParkingAlternativesSheet` & `PatchReviewScreen`, and lacked `maxWidth` cap on unfolded `720dp` / desktop. | Added `ResponsiveCenter` (`maxWidth: 760`, `heightFactor: 1.0`), adaptive vertical button stacking (`LayoutBuilder` + `textScaler`) in `ParkingAlternativesSheet`, `PatchReviewScreen`, and `TimelineEventCard`, wrapped `SharedReadOnlyScreen` AppBar badge in `Flexible`, converted `SyncStatusBanner` inner rows to `Wrap`, compacted `HomeTimelineScreen` AppBar on `< 390dp`, and wrapped `TravelConnectorRow` / `ImportLockScreen` / `_MiniChip` text in `Flexible`. | `test/regression_round1_ui_test.dart` (Light & Dark `344×882` @ `1.3x` + `1280px` max-width) |
| `R1-06` | `[UI/UX]` | Applying a patch popped home without offering `NavAppPickerSheet`. | Added `pendingNavEvent` + `consumePendingNavEvent()` in `TripState`/`TripController`, selected the modified/next stop in `PatchReviewScreen._applyAndNavigate()`, and auto-opened `NavAppPickerSheet` in `HomeTimelineScreen`. | `test/regression_round1_ui_test.dart` |

---

## 2. Error Gate & Build Results

- `flutter analyze --fatal-infos`: **0 issues** (`No issues found!`)
- `flutter test`: **70 / 70 passed**
- `flutter build web`: **Succeeded** (`Built build\web`, Wasm dry run succeeded)
- `flutter drive` on `Byc_device` (`emulator-5554`): **All Round 1 After checks passed** (`FlutterError=0`, `RenderFlex overflowed=0`, `FATAL EXCEPTION=0`, `ANR=0`)

---

## 3. UI/UX Before vs. After Comparison

| Bug ID | Screen / Posture | Before (`master` `2a16f4a`) | After (`test/test-no-1`) | Change & User Outcome |
| :--- | :--- | :--- | :--- | :--- |
| `R1-01` | `PlanBTriggerSheet` (`448×997` dp) | `round1__R1-01__before.png` (`closedOrWait` fallback) | `round1__R1-01__after.png` (`rain` + indoor restaurant) | Typed Korean prompt now drives triggers & category selection. |
| `R1-02` | `PatchReviewScreen` warning banner | `round1__R1-02__before.png` (`afterSkipHasDrop=false`, overrun persisted) | `round1__R1-02__after.png` (`DROP` card added, overrun resolved) | `'스킵'` cleanly drops the recommended `FLEX` stop and protects `LOCK` events. |
| `R1-04` | `HomeTimelineScreen` (OS Dark Mode) | `round1__R1-04__before.png` (blinding white daytime UI) | `round1__R1-04__after.png` (high-contrast `#0B1220` dark theme) | Full night-driving Dark Mode respecting OS & manual toggle. |
| `R1-05a` | `HomeTimelineScreen` (`344×882` @ `1.3x`) | `round1__R1-05a__before.png` (`2일차` clipped to `"2"`, crushed title) | `round1__R1-05a__after.png` (full `2일차` chip, wrapped weather badge) | Readable header & full day chips on narrow foldable covers. |
| `R1-05b` | `ParkingAlternativesSheet` (`344×882` @ `1.3x`) | `round1__R1-05b__before.png` (`"이 주\n차장"` clipped, `"이 주차장으..."`) | `round1__R1-05b__after.png` (stacked full-width `>= 54dp` CTAs) | Zero truncation or vertical Korean wrapping. |
| `R1-05c` | `SharedReadOnlyScreen` (`344×882` @ `1.3x`) | `round1__R1-05c__before.png` (rigid AppBar badge) | `round1__R1-05c__after.png` (`Flexible` badge with ellipsis) | Clean read-only header without squeeze. |
| `R1-05d` | `HomeTimelineScreen` (`720×880` dp Unfolded) | `round1__R1-05d__before.png` (edge-to-edge stretched cards) | `round1__R1-05d__after.png` (`ResponsiveCenter` `760dp` cap) | Balanced margins on unfolded foldables, tablets, and desktop/web. |
| `R1-05e` | `PatchReviewScreen` (`344×882` @ `1.3x`) | `round1__R1-05e__before.png` (bottom CTA vertically clipped) | `round1__R1-05e__after.png` (stacked full-width `>= 54dp` CTAs) | Both primary CTAs remain crisp and easy to tap. |
| `R1-06` | Post-apply `HomeTimelineScreen` | `round1__R1-06__before.png` (`navSheetVisible=false`) | `round1__R1-06__after.png` (`NavAppPickerSheet` visible with KakaoNavi/Tmap/Naver) | Immediate 1-tap navigation handoff after applying Plan B. |
