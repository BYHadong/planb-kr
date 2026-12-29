---
name: flutter-architecture-state
description: Guides Riverpod Notifier state management, GoRouter navigation, strict lib/domain-data-ui boundaries, and one-handed >=54dp mobile touch layout rules for PlanB KR.
---

# Flutter Architecture & State Skill (PlanB KR)

Use this skill when building or refactoring Flutter screens, bottom sheets, Riverpod providers, GoRouter routes, or layout components in `lib/ui/**`.

## 1. Layer Boundaries
- `lib/domain/**`: Pure Dart only. Zero Flutter imports, zero `dart:io`. Holds entities, `PatchSchemaValidator`, `TimelinePatchValidator`, and `applyPatch`.
- `lib/data/**`: Repositories, Gmail parser pipeline, local cache/DB, offline queue, public-data clients, deep-link launcher wrappers. Zero `dart:io`.
- `lib/ui/**`: Screens, bottom sheets, Riverpod `Notifier`/`AsyncNotifier` controllers, GoRouter configuration, theme & widgets. Always import `package:flutter/material.dart` (never `package:material_ui/material_ui.dart`).

## 2. State Management (Riverpod Notifier)
- Prefer modern `Notifier` / `AsyncNotifier` over legacy `StateNotifier` or `ChangeNotifier`.
- Keep UI state immutable (explicit `copyWith` or sealed state classes).
- Enforce the **LLM Output Gate** in controllers:
  1. Controller calls the patch generator (on-device LLM or optional cloud fallback).
  2. Raw output is validated by `PatchSchemaValidator` then `TimelinePatchValidator` in `lib/domain`.
  3. Only validated `PatchProposal` objects enter preview state (`Patch Review`).
  4. On `apply`, run an atomic transaction updating local state, saving an Undo snapshot, and enqueueing optional sync items into `pending_push`.
- Never allow a widget callback to mutate `events` directly without passing through the controller + validator.

## 3. Navigation (GoRouter)
Map the 4 core screens + 2 bottom sheets from `docs/planb_kr_screen_design.md`:
1. **Home / Timeline** (`오늘 타임라인`) — route `/`
2. **Plan B Trigger Sheet** (`자연어 & 변수 리스케줄 바텀시트`) — modal bottom sheet triggered by chips (`비 옴`, `휴무/대기`, `주차 대안`, `체력 방전`) or `말로 수정하기`
3. **Patch Review** (`패치 미리보기 & 적용 화면`) — route `/patch-review`
4. **Parking Alternatives Sheet** (`근처 주차장 후보 시트`) — modal bottom sheet with mandatory disclaimer: `"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."`
5. **Import & Lock Manager** (`예약 메일 가져오기 & 플랜 A 설정`) — route `/import`
6. **Shared Read-Only View** (`읽기 전용 공유 뷰`) — route `/share/:snapshot` (hides edit controls, trigger bar, and Gmail buttons; displays `읽기 전용 스냅샷` badge and map open actions only)

## 4. One-Handed Mobile Touch Layout Rules
- Designed for quick operation while traveling/parked:
  - Minimum interactive touch target height: **`>= 54dp`** for primary CTAs, condition chips, navigation buttons, and sheet actions.
  - Place primary CTAs (`패치 초안 만들기`, `적용 & 다음 일정 길찾기`, `이 주차장으로 길찾기`) in the **bottom thumb zone** inside `SafeArea`.
  - Keep `LOCK` cards visually distinct (lock icon, source badge, restricted-edit cue) from `FLEX` cards (indoor/outdoor tag, `길찾기` button, quick replace affordance).
  - Use **Before/After patch diff cards** (`REPLACE`, `SHIFT`, `DROP`) instead of chat message bubbles.
  - Surface transient status badges clearly: `온디바이스 모델 추론 중`, `제약 조건 검증 중`, `폴백 사용`, `대기 중`, `스냅샷 미최신`.

## 5. Verification Checklist
- [ ] Zero `package:flutter/**` imports inside `lib/domain/**`.
- [ ] Zero `dart:io` imports inside `lib/**`.
- [ ] Zero `package:material_ui/material_ui.dart` imports.
- [ ] Primary interactive targets verified `>= 54dp` height.
- [ ] Read-only share route hides all mutating actions and Gmail controls.
- [ ] `flutter analyze --fatal-infos` reports 0 issues.
