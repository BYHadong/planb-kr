---
name: deeplink-offline-queue
description: Guides KakaoNavi, Tmap, and Naver Map navigation deep-link URI validation, offline pending_push queue with exponential backoff, and calendar loop-prevention metadata for PlanB KR.
---

# Deep Link & Offline Queue Skill (PlanB KR)

Use this skill when implementing navigation deep links (`길찾기`, `이 주차장으로 길찾기`), offline synchronization (`pending_push`), optional calendar export, or read-only snapshot link updates.

## 1. Navigation Deep-Link URI Validation
Supported Korean navigation apps: **KakaoNavi (`카카오내비`)**, **Tmap (`티맵`)**, and **Naver Map (`네이버지도`)**.

Before launching any external URI:
- Validate coordinates are finite and within plausible bounds (and South Korea range warnings when applicable: approx. lat `33.0..39.0`, lng `124.0..132.0`).
- URL-encode destination names (`name`, `rGoName`, `dname`) cleanly via `Uri` builders—never concatenate raw user text into URI strings.
- Support explicit destination selection for both event locations and backup parking lots (`주차 대안`).
- Always provide a graceful fallback if the target app is not installed (e.g., web map URL or inline error notice without crashing).
- Keep the parking sheet disclaimer visible before parking navigation:
  - `"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."`

Canonical URI shapes (double-check provider query keys when editing adapters):
- **Naver Map:** `nmap://route/car?dlat=<lat>&dlng=<lng>&dname=<encodedName>&appname=<appId>`
- **Tmap:** `tmap://route?goalname=<encodedName>&goalx=<lng>&goaly=<lat>`
- **KakaoNavi:** `kakaomap://route?ep=<lat>,<lng>&by=CAR` (or KakaoNavi app scheme wrapper)

## 2. Offline `pending_push` Queue & Exponential Backoff
Local timeline edits must **never** be blocked by poor connectivity.

- On atomic `Apply`, persist the updated timeline locally first, then enqueue outbound tasks into `pending_push`:
  - `calendar_sync` (optional user-enabled calendar push)
  - `snapshot_share_refresh` (read-only snapshot update)
- Surface clear UI status badges:
  - Queued offline: `대기 중`
  - Snapshot refresh failed: `스냅샷 미최신` (do not block local editing)
- Retry policy:
  - Use **exponential backoff with jitter** (e.g., base `2s`, factor `2x`, max delay cap `5m`, bounded max attempts per task before pausing for connectivity regain or manual retry).
  - Deduplicate superseded tasks for the same snapshot/event (keep the latest payload version).
  - Process queue FIFO per resource and remove an item only after confirmed success.

## 3. Calendar Loop-Prevention Metadata
When pushing timeline changes to an external calendar (and later reading them back during import), prevent infinite import/export echo loops:
- Stamp every app-written calendar event with deterministic metadata in extended properties / description trailer:
  - `source = "planb_kr"`
  - `planb_event_id = "<event_id>"`
  - `planb_revision = "<monotonic_int>"`
  - `planb_updated_at = "<iso8601_utc>"`
- During import, skip or reconcile events whose `source == "planb_kr"` and `planb_revision <= localRevision`.

## 4. Verification Checklist
- [ ] Zero `dart:io` imports in deep-link or queue code under `lib/**`.
- [ ] Invalid/NaN coordinates are rejected before launching any external URI.
- [ ] Unit tests cover exponential backoff progression, cap, deduplication, and queue draining.
- [ ] Unit tests cover calendar loop-prevention metadata matching.
- [ ] Failed snapshot refresh sets `스냅샷 미최신` without rolling back local timeline edits.
