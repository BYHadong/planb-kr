---
name: deterministic-patch-schema
description: Defines the PlanB KR JSON Patch schema (replace_event, shift_event, drop_event, attach_parking), PatchSchemaValidator and TimelinePatchValidator rules, is_locked immutability, and cascading travel-time unit tests.
---

# Deterministic Patch & Schema Skill (PlanB KR)

Use this skill whenever designing, modifying, or testing `lib/domain` patch models, `PatchSchemaValidator`, `TimelinePatchValidator`, or `applyPatch`.

## 1. Allowed Patch Operations
Every LLM or user-assisted reschedule proposal must serialize into a JSON object containing an `ops` array using **only** these 4 operation types:

| `op` | Required Fields | Purpose |
| --- | --- | --- |
| `replace_event` | `event_id`, `candidate_id`, `reason` | Replaces a `FLEX` event with a pre-filtered candidate from the candidate pool. |
| `shift_event` | `event_id`, `delta_minutes` (int, non-zero), `reason` | Delays or advances a `FLEX` event by `delta_minutes`. |
| `drop_event` | `event_id`, `reason` | Removes a low-priority `FLEX` event (typically to protect a `LOCK` deadline). |
| `attach_parking` | `event_id`, `parking_id`, `reason` | Attaches a nearby alternative parking candidate to an event. |

Optional top-level fields: `summary` (short Korean label for the diff header) and `warnings` (validator-populated list of constraint warnings).

```json
{
  "summary": "비 예보로 점심 일정을 실내 후보로 교체",
  "ops": [
    {
      "op": "replace_event",
      "event_id": "evt_lunch",
      "candidate_id": "cand_indoor_01",
      "reason": "비 옴 - 반납 전 실내 식당"
    },
    {
      "op": "shift_event",
      "event_id": "evt_cafe",
      "delta_minutes": 35,
      "reason": "앞 일정 이동 시간 반영"
    }
  ]
}
```

## 2. Two-Stage Deterministic Validation Gate

### Stage A: `PatchSchemaValidator`
Reject immediately if:
- Top-level JSON is malformed or missing `ops` list.
- Any entry has an unknown `op` value outside `{replace_event, shift_event, drop_event, attach_parking}`.
- Required fields are missing, empty, or wrong type (e.g. `delta_minutes` is a string or `0`).
- `replace_event.candidate_id` does **not** exist in the pre-filtered candidate pool passed to the model.
- `attach_parking.parking_id` does **not** exist in the pre-filtered parking pool.
- `event_id` does not exist in the current timeline.

### Stage B: `TimelinePatchValidator`
Enforce timeline invariants after simulating `ops` on a cloned timeline:
1. **`isLocked == true` (`LOCK`) immutability:**
   - Reject `drop_event` targeting a locked event.
   - Reject `replace_event` targeting a locked event.
   - Reject `shift_event` targeting a locked event (unless explicitly confirmed via a dedicated user override flow outside auto-patching).
2. **Cascading travel-time calculation:**
   - Recompute arrival/departure times sequentially across remaining events using inter-event travel durations.
   - Flag **time inversions** (`end < start` or overlapping events).
3. **`LOCK` deadline protection:**
   - Compute `반납 마감 여유` (margin minutes before the next `LOCK` event such as rental-car return or hotel check-in).
   - Never silently push a `LOCK` event; emit a structured warning and recommend `drop_event` on the lowest-priority `FLEX` event (or let the user choose `스킵` / `마감 연장 확인`).
4. **Atomic `applyPatch`:**
   - Only run `applyPatch` on a patch that passed both validators.
   - Return a new immutable timeline + previous snapshot for Undo.

## 3. Required Unit Tests (Write Before LLM Integration)
Keep tests pure Dart in `test/domain/`:
- Rejects unknown `op`, missing fields, non-existent `candidate_id`, and unknown `event_id`.
- Rejects `replace_event`, `shift_event`, and `drop_event` on any `isLocked == true` (`LOCK`) event.
- Allows `attach_parking` only with a valid `parking_id` from the candidate pool.
- Cascades `shift_event` (`+35분`) through downstream `FLEX` events and detects `LOCK` deadline overrun.
- Verifies time-inversion detection and warning generation suggesting `drop_event`.
- Verifies `applyPatch` does not mutate the original timeline on failure (atomic rollback safety).
- Runs cleanly with `dart test` / `flutter test` and `flutter analyze --fatal-infos`.
