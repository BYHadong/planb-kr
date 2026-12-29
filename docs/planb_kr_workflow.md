# PlanB KR 기능 흐름 및 워크플로우

> **문서 네비게이션:** [통합 기획서](./planb_kr_prd.md) | [화면 설계서](./planb_kr_screen_design.md) | **기능 흐름 및 워크플로우 (현재)** | [Flutter & Antigravity 가이드](./flutter_antigravity_guide.md) | [AGENTS.md](../AGENTS.md)

---

## 1. End-to-End 플로우 개요

```text
[플랜 A 확보: Gmail 파싱 / 수동·캘린더 입력]
        │
        ▼
[정규화 & Lock 태깅 (로컬 DB 저장)]
        │
        ▼
[현장 변수 발생: 칩 탭 또는 자연어 입력]
        │
        ▼
[제약 풀 필터링 (날씨·영업·반경·마감 여유)]
        │
        ▼
[온디바이스 소형 LLM → JSON Patch 생성]
        │
        ▼
[결정론적 Validator (Lock 보호·연쇄 시간 계산)]
        ├── 실패 (최대 N회) ─▶ [재시도 / 클라우드 폴백(선택) / 안전 유지]
        ▼ 통과
[사용자 패치 검토 & 원자적 적용(Apply)]
        ├── 로컬 타임라인 갱신 + 오프라인 큐 기록
        ├── 선택적 캘린더 반영 (루프 방지 메타데이터)
        └── 근처 주차장 선택 & 내비 딥링크 실행
```

---

## 2. 핵심 워크플로우 상세

### 2.1 Gmail 예약 파싱 → Lock 등록
1. 사용자가 OAuth 읽기 전용으로 숙소/렌터카 관련 메일 조회를 요청.
2. 기기 내 1차 룰/정규식으로 날짜·시간·주소·차종 추출; 누락 시 2차 소형 LLM으로 보완.
3. 중복 매칭(예약번호 또는 시간+좌표 근접도) 후 `is_locked = true` 이벤트로 로컬 저장.
4. 사용자가 최종 확인한 항목만 타임라인에 고정.

* **관련 스킬:** [`.agents/skills/parser-fixture/SKILL.md`](../.agents/skills/parser-fixture/SKILL.md)
* **테스트 픽스처:** [test/fixtures/gmail/](../test/fixtures/gmail/)

### 2.2 자연어 리스케줄링 & 패치 검증
1. 현재 위치·시각·남은 `events`·다음 `LOCK` 마감 시각을 컨텍스트로 수집.
2. 공공데이터/로컬 캐시 후보 풀에서 조건 불충족 항목을 사전 제거.
3. 온디바이스 소형 LLM이 `JSON Patch`(`replace_event`, `shift_event`, `drop_event`, `attach_parking`) 출력.
4. **Validator 검증 단계 (`PatchSchemaValidator` + `TimelinePatchValidator`):**
   * `is_locked` 항목 삭제/조기화 여부 검사
   * 존재하지 않는 `candidate_id` 참조 차단
   * 연쇄 이동 시간 합산 후 `LOCK` 마감 초과 여부 계산
   * 초과 시 `warnings` 및 `drop_event` 제안 부착

* **관련 스킬:** [`.agents/skills/deterministic-patch-schema/SKILL.md`](../.agents/skills/deterministic-patch-schema/SKILL.md), [`.agents/skills/on-device-llm-fallback/SKILL.md`](../.agents/skills/on-device-llm-fallback/SKILL.md)

### 2.3 원자적 적용 & 오프라인 동기화
1. `Apply` 클릭 시 트랜잭션으로 로컬 DB 업데이트 및 이전 스냅샷 백업(Undo 지원).
2. 네트워크 가능 시 선택적 캘린더 푸시 및 읽기 전용 공유 스냅샷 갱신; 실패 시 `pending_push` 큐에 적재.
3. 선택된 목적지 또는 백업 주차장 좌표로 외부 내비 앱 딥링크 호출.

* **관련 스킬:** [`.agents/skills/deeplink-offline-queue/SKILL.md`](../.agents/skills/deeplink-offline-queue/SKILL.md)

---

## 3. 예외 처리 매트릭스
* **파싱/스키마 오류:** 에러 사유를 첨부해 1회 재생성 → 그래도 실패 시 `원래 일정 유지` + 수동 교체 UI 제공.
* **시간 역전/마감 초과:** 자동 덮어쓰기 금지, 사용자에게 `스킵` 또는 `마감 연장 확인` 선택 요구.
* **공유 링크 갱신 실패:** 로컬 편집은 차단하지 않고 `스냅샷 미최신` 배지만 표시.

> 관련 화면 피드백 문구는 [화면 설계서 §3](./planb_kr_screen_design.md#3-상태-피드백-규칙)을 참조하세요.
