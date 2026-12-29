---
name: parser-fixture
description: Guides the 2-stage regex/rule + small LLM fallback Gmail HTML reservation parser and PII-masked synthetic HTML test fixture authoring for PlanB KR.
---

# Parser & Fixture Skill (PlanB KR)

Use this skill when building or testing Gmail reservation email parsers (`lib/data/parsers/**`) or adding sample HTML fixtures in `test/fixtures/gmail/`.

## 1. Two-Stage On-Device Parsing Pipeline
All Gmail parsing runs **on-device** using read-only OAuth access. Raw email bodies must **never** be sent to or stored on any server.

1. **Stage 1 — Deterministic Rules / Regex:**
   - Detect reservation type: accommodation (`숙소`) or car rental / car-sharing (`렌터카` / `카셰어링`).
   - Extract high-confidence structured fields first:
     - `reservation_id` (예약번호)
     - `start_at` / `end_at` (체크인·체크아웃 or 대여·반납 마감 일시)
     - `address` (도로명 주소) & optional lat/lng or region hint
     - `vehicle_type` (차종, e.g. `SUV (쏘렌토)`) for rentals
     - `provider` / `place_name`
     - `masked_guest_name` (if present, keep masked)
   - Track which required fields are missing or low-confidence (`missingFields`).
2. **Stage 2 — Small LLM Fallback (Only When Needed):**
   - Trigger **only** when Stage 1 leaves required fields missing or ambiguous (e.g., unstructured body text like `car_rental_missing_fields.html`).
   - Restrict the model output to a strict JSON patch of the missing fields only; validate dates (`end_at > start_at`) before accepting.
3. **Deduplication & Lock Tagging:**
   - Deduplicate against existing events by `reservation_id` first, then by time + coordinate proximity.
   - Save parsed reservations as candidates for user review in `예약 메일 가져오기 & 플랜 A 설정`.
   - Only user-confirmed items are marked `isLocked = true` (`LOCK`) on the timeline.

## 2. PII-Free Fixture Authoring Rules
Every fixture in `test/fixtures/gmail/` must follow these rules:
- **Zero real PII:** Use clearly synthetic/masked names (e.g., `홍*동`, `김*영`), fictional emails (`noreply@example-stay.test`), placeholder phone numbers (`010-0000-0000` or masked `010-****-1234`), and synthetic reservation IDs (e.g., `JEJU-STAY-2026-0001`).
- Use realistic Korean HTML layout patterns (tables, bold labels, whitespace variations) to stress-test regex normalization.
- Include at least one partial/unstructured fixture where Stage 1 leaves time or vehicle fields blank so Stage 2 LLM fallback triggers are explicitly tested.
- Never copy real personal emails, booking screenshots, credit-card digits, or real customer contact details into git.

## 3. Existing Fixtures
- `test/fixtures/gmail/accommodation_jeju_stay.html` — Jeju Aewol oceanview stay booking (full fields)
- `test/fixtures/gmail/car_rental_jeju_socar.html` — Jeju Airport rental/car-sharing booking (full fields)
- `test/fixtures/gmail/accommodation_gangneung_hotel.html` — Gangneung Gyeongpo hotel booking (full fields)
- `test/fixtures/gmail/car_rental_missing_fields.html` — Unstructured rental email missing exact return time & vehicle type (exercises Stage 2 fallback)
