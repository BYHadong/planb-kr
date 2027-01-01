# PlanB KR — Agent Engineering Guidelines (`AGENTS.md`)

This file is the authoritative rulebook for AI coding agents working in `d:\project\plan_b_trip` (PlanB KR). Read this together with the Korean product specs in [`docs/`](./docs/) and task-specific skills in [`.agents/skills/`](./.agents/skills/).

## 1. Product Summary

PlanB KR is a mobile-first Flutter app for domestic South Korean (`KR`) and Japan (`JP`) rental-car / free travel (v6 adds keyless Japan public APIs and on-device Google Maps shared-list Plan A import). When weather, closures, or parking issues happen mid-trip, it turns a single natural-language request into a validated `JSON Patch` respecting locked bookings (`LOCK`), vehicle constraints, and cascading travel times—then updates the local timeline, offers nearby parking alternatives, and launches navigation deep links.

Reference documents:
- [`docs/planb_kr_prd.md`](./docs/planb_kr_prd.md) — PRD v4.0 (Scope & Non-Goals)
- [`docs/planb_kr_screen_design.md`](./docs/planb_kr_screen_design.md) — Mobile MVP screen specification
- [`docs/planb_kr_workflow.md`](./docs/planb_kr_workflow.md) — End-to-end flow & error matrix
- [`docs/flutter_antigravity_guide.md`](./docs/flutter_antigravity_guide.md) — Flutter & Antigravity skill workflow

---

## 2. Non-Negotiable Engineering Rules

### 2.1 SDK, Null-Safety & Static Analysis Gate
- Target **Flutter stable** with **Dart strict null-safety**.
- Every change must pass:
  ```powershell
  flutter analyze --fatal-infos
  ```
  with **0 issues** (errors, warnings, and infos).
- Run targeted unit tests (`flutter test`) after every domain, parser, or patch change.
- Development loop: `apply skill -> generate code/tests -> flutter analyze --fatal-infos & flutter test -> review diff`.

### 2.2 Strict Layer Separation
Never mix business logic, time arithmetic, JSON validation, or parsing into UI widgets.
- `lib/domain/**` — **Pure Dart ONLY.** No `package:flutter/**`, no widgets, no platform plugins. Contains models, `PatchSchemaValidator`, `TimelinePatchValidator`, cascading travel-time solvers, and patch application logic (`applyPatch`).
- `lib/data/**` — Gmail parsers (stage-1 regex/rules + stage-2 small LLM fallback interface), local DB/cache, offline `pending_push` queue, public data clients (KMA short-term forecast, Korea Tourism TourAPI, national parking standard data), and deep-link URI builders.
- `lib/ui/**` — Flutter screens, bottom sheets, Riverpod providers/UI state wiring, GoRouter routes, and one-handed mobile components (`>= 54dp` touch targets).

### 2.3 LLM Output Gate (Never Trust Raw Model Text)
- **Never** mutate application state or persist timeline events directly from raw LLM text.
- Every LLM-produced reschedule output must be parsed into structured JSON and pass **both**:
  1. `PatchSchemaValidator` — validates allowed ops (`replace_event`, `shift_event`, `drop_event`, `attach_parking`), required fields, types, and referenced `candidate_id` existence in the pre-filtered candidate pool.
  2. `TimelinePatchValidator` — enforces `isLocked` immutability, checks cascading travel times, prevents time inversions, and verifies deadlines before surfacing a preview diff (`Patch Review`).
- On validation failure, attach the exact validation error and retry within the bounded retry budget (optional cloud fallback only if enabled by the user). If retries are exhausted, **keep the original timeline unchanged** and surface the fallback message.

### 2.4 `isLocked == true` (`LOCK`) Immutability Invariant
- Events where `isLocked == true` (displayed as `LOCK` with a lock icon and source badge such as Gmail accommodation/car rental) are **immutable** with respect to:
  - deletion (`drop_event` forbidden)
  - unauthorized replacement (`replace_event` forbidden)
  - shifting earlier/later or violating the deadline without explicit user confirmation (deadline overrun attaches `warnings` + `drop_event` suggestion on `FLEX` events instead of mutating `LOCK` events).
- Only flexible events (`isLocked == false`, `FLEX`) may be delayed, replaced, or dropped by automated patches.

### 2.5 Serverless / No Custom Backend Policy
- **Do not** introduce a custom backend server or require deploying server infrastructure.
- Core data, itinerary state, and Gmail parsing stay **on-device** (local storage). Raw Gmail message bodies must **never** be uploaded to any server.
- Collaboration scope is strictly **1-editor + read-only snapshot share** (`읽기 전용 스냅샷`). Multi-user voting, live co-editing, global multi-country expansion beyond `KR` + `JP`, real-time parking occupancy APIs, and general tourism chatbots are **Non-Goals** (MVP cut list).

### 2.6 Web Compatibility Rule
- **Never import `dart:io`** anywhere inside `lib/**`. Use platform-agnostic abstractions or conditional imports only when strictly required outside pure domain logic.

### 2.7 Material Package Rule
- **Never** use `package:material_ui/material_ui.dart`.
- Always import `package:flutter/material.dart`.

---

## 3. Canonical Korean UI Copy & Domain Strings (Preserve Verbatim)

Use these exact strings when building UI widgets, test assertions, or prompts:

- **One-touch condition chips (Home / Timeline):**
  - `비 옴`
  - `휴무/대기`
  - `주차 대안`
  - `체력 방전`
- **Action triggers & CTAs:**
  - `공유 링크`
  - `가져오기`
  - `말로 수정하기`
  - `길찾기`
  - `패치 초안 만들기`
  - `적용 & 다음 일정 길찾기`
  - `수정 요청`
  - `이 주차장으로 길찾기`
- **Model & pipeline status badges:**
  - `온디바이스 모델 추론 중`
  - `제약 조건 검증 중`
  - `폴백 사용`
  - `대기 중`
  - `스냅샷 미최신`
  - `읽기 전용 스냅샷`
- **Card / tag labels:**
  - `LOCK`
  - `FLEX`
  - `REPLACE`
  - `SHIFT`
  - `DROP`
  - `반납 마감 여유`
- **Mandatory disclaimers & feedback copy:**
  - Parking sheet disclaimer: `"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."`
  - Validation failure rollback message: `"조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다"`
  - Example natural-language prompt: `"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"`
  - Fallback action label: `원래 일정 유지`
  - Deadline conflict choices: `스킵`, `마감 연장 확인`

---

## 4. Test Fixtures & PII Safety
- Gmail HTML parser fixtures live in [`test/fixtures/gmail/`](./test/fixtures/gmail/).
- Fixtures must contain **zero real PII**—always use synthetic/masked names (e.g., `홍*동`), fake reservation IDs, and non-sensitive sample addresses.

---

## 5. Project Skills (`.agents/skills/`)

Load the relevant skill before implementing or reviewing its area:
1. [`flutter-architecture-state`](./.agents/skills/flutter-architecture-state/SKILL.md) — Riverpod Notifier, GoRouter, one-handed `>=54dp` touch layout
2. [`deterministic-patch-schema`](./.agents/skills/deterministic-patch-schema/SKILL.md) — JSON Patch ops, `PatchSchemaValidator`, `TimelinePatchValidator`, `is_locked` & cascading travel-time tests
3. [`on-device-llm-fallback`](./.agents/skills/on-device-llm-fallback/SKILL.md) — 1B–4B quantized LLM JSON contract, retry with error feedback, optional cloud fallback, safe rollback
4. [`parser-fixture`](./.agents/skills/parser-fixture/SKILL.md) — 2-stage regex/rule + LLM fallback Gmail HTML parser & PII-masked fixtures
5. [`deeplink-offline-queue`](./.agents/skills/deeplink-offline-queue/SKILL.md) — KakaoNavi/Tmap/Naver Map URI validation, offline `pending_push` queue with exponential backoff, calendar loop-prevention metadata
