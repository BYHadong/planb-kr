---
name: on-device-llm-fallback
description: Defines the 1B-4B quantized on-device LLM structured JSON contract, bounded retry loop with validation error feedback, optional cloud fallback, and safe rollback behavior for PlanB KR.
---

# On-Device LLM & Fallback Skill (PlanB KR)

Use this skill when implementing or tuning prompt builders, on-device small LLM inference adapters (1B–4B quantized Instruct models such as Gemma/Qwen), retry loops, or optional cloud fallbacks.

## 1. Role of the LLM (Intent Translator Only)
- The LLM is **not** a free-form tourism chatbot.
- Pre-filter the candidate pool deterministically **before** calling the model (open status, indoor/outdoor tag, vehicle size compatibility, distance radius, and margin before the next `LOCK` deadline).
- Pass only compact, structured context to stay within 1B–4B memory and latency budgets:
  - Current time & location
  - Remaining timeline events (`id`, `title`, `start`, `end`, `is_locked`, `priority`)
  - Next `LOCK` deadline & `반납 마감 여유`
  - Pre-filtered `candidates` (id, category, indoor/outdoor, parking flag, ETA)
  - User chip or natural-language request (e.g., `"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"`)

## 2. Structured JSON Output Contract
- Instruct the model to output **raw JSON only** (no markdown prose, no conversational filler).
- Enforce the exact schema defined in [`deterministic-patch-schema`](../deterministic-patch-schema/SKILL.md).
- Strip accidental code fences only at the transport parser boundary; never "guess" missing `candidate_id` or `event_id`.
- Surface inference state badges accurately in the UI:
  - `온디바이스 모델 추론 중`
  - `제약 조건 검증 중`
  - `폴백 사용`

## 3. Bounded Retry Loop with Error Feedback
1. **Attempt 1 (On-device):** Run the quantized model and validate with `PatchSchemaValidator` -> `TimelinePatchValidator`.
2. **Retry (Max N = 1 by default on mobile):** If parsing or validation fails, append the **exact validator error message** (e.g., `"candidate_id 'x' not in pool"`, `"event 'evt_return' is locked"`) to the prompt and regenerate once.
3. **Optional Cloud Fallback:** Only invoke if the user explicitly opted into cloud fallback **and** network is available **and** local retries failed. Show the `폴백 사용` badge when used. Never transmit raw Gmail message bodies or PII to the cloud fallback.
4. **Safe Rollback:** If all attempts fail (or no candidate satisfies constraints), return a safe no-op result leaving the original timeline intact and show:
   - `"조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다"`
   - Offer `원래 일정 유지` and manual replacement UI.

## 4. Memory, Latency & Reliability Checklist
- [ ] On-device inference is cancellable when the user dismisses `Plan B Trigger Sheet`.
- [ ] Prompt payload excludes full descriptions/HTML and respects tight token budgets.
- [ ] Retry count is strictly bounded (no infinite retry loops).
- [ ] Cloud fallback is opt-in and sends zero raw Gmail content / zero PII.
- [ ] Zero raw LLM text ever bypasses `PatchSchemaValidator` + `TimelinePatchValidator`.
