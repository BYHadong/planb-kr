# PlanB KR 화면 설계서 (모바일 MVP)

> **문서 네비게이션:** [통합 기획서](./planb_kr_prd.md) | **화면 설계서 (현재)** | [기능 흐름 및 워크플로우](./planb_kr_workflow.md) | [Flutter & Antigravity 가이드](./flutter_antigravity_guide.md) | [AGENTS.md](../AGENTS.md)
>
> **디자인 원칙:** 운전 중·이동 중 한 손 조작을 고려한 큰 터치 영역(모바일 `>=54dp`), 채팅 로그 대신 **패치 카드(Before/After)** 중심, 고정 일정(`LOCK`) 시각적 구분.

---

## 1. 내비게이션 구조 (4개 핵심 화면 + 2개 바텀시트)

1. **오늘 타임라인 (Home / Timeline)**
2. **자연어 & 변수 리스케줄 바텀시트 (Plan B Trigger Sheet)**
3. **패치 미리보기 & 적용 화면 (Patch Review)**
4. **근처 주차장 후보 시트 (Parking Alternatives Sheet)**
5. **예약 메일 가져오기 & 플랜 A 설정 (Import & Lock Manager)**
6. **읽기 전용 공유 뷰 (Shared Read-Only View)**

> 아키텍처 및 상태 관리(Riverpod Notifier + GoRouter) 구현 규칙은 [`.agents/skills/flutter-architecture-state/SKILL.md`](../.agents/skills/flutter-architecture-state/SKILL.md)를 참조하세요.

---

## 2. 화면별 상세 명세

### 2.1 오늘 타임라인 (Home / Timeline)
* **상단 영역:** 여행 날짜/일차 선택기, 날씨 뱃지(강수확률·기온), `공유 링크` 버튼, `가져오기` 아이콘.
* **고정 상단 액션 바:** 원터치 변수 칩(`비 옴`, `휴무/대기`, `주차 대안`, `체력 방전`) + `말로 수정하기` 입력 트리거.
* **타임라인 리스트:**
  * `LOCK` 카드: 자물쇠 아이콘, 예약 출처(예: Gmail·숙소/렌터카), 시간 수정 제한 표시.
  * `FLEX` 카드: 예상 도착/출발 시각, 실내/야외 태그, `길찾기` 딥링크 버튼, 스와이프/탭으로 개별 교체.
  * 이동 구간 커넥터: 예상 이동 시간·거리 및 `반납 마감 여유` 경고 색상.

### 2.2 자연어 & 변수 리스케줄 바텀시트
* **입력 요소:** 음성/텍스트 입력창 (예: *"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"*), 최근 제약 요약(차종·반경).
* **상태 표시:** `온디바이스 모델 추론 중` / `제약 조건 검증 중` / `폴백 사용` 뱃지.
* **하단 CTA:** `패치 초안 만들기` (취소 시 즉시 닫힘).
* **관련 워크플로우:** [기능 흐름 §2.2 자연어 리스케줄링 & 패치 검증](./planb_kr_workflow.md#22-자연어-리스케줄링--패치-검증)

### 2.3 패치 미리보기 & 적용 화면 (Patch Review)
* **경고 배너:** `is_locked` 충돌 또는 반납 마감 임박 시 `drop_event` 권장 사유 표시.
* **Diff 카드 목록:**
  * `REPLACE`: 기존 장소 → 대체 장소(영업 중·실내·거리 표시)
  * `SHIFT`: `+35분` 연쇄 이동 안내
  * `DROP`: 우선순위 낮은 일정 제외 제안
* **하단 CTA:** `적용 & 다음 일정 길찾기` / `수정 요청`.
* **관련 스킬:** [`.agents/skills/deterministic-patch-schema/SKILL.md`](../.agents/skills/deterministic-patch-schema/SKILL.md)

### 2.4 근처 주차장 후보 시트 (실시간 만차 미보장 명시)
* **안내 문구:** *"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."*
* **리스트 항목:** 주차장명, 공영/유료 구분, 목적지까지 도보 거리, `이 주차장으로 길찾기` 버튼.
* **참고:** MVP 제외 항목에 따라 실시간 만차율 API 연동은 하지 않습니다([통합 기획서 §2](./planb_kr_prd.md#2-확정된-핵심-결정사항-scope--non-goals)).

### 2.5 예약 메일 가져오기 & 플랜 A 설정
* **Gmail 연동 카드:** 연결 상태, 최근 파싱된 숙소/렌터카 항목 검토 및 `LOCK` 확정 토글.
* **수동/캘린더 Import:** 텍스트 붙여넣기 또는 일정 블록 추가, 차량 크기 프로필 선택.
* **관련 스킬:** [`.agents/skills/parser-fixture/SKILL.md`](../.agents/skills/parser-fixture/SKILL.md)

### 2.6 읽기 전용 공유 뷰 (1인 편집 원칙 반영)
* **특징:** 편집·트리거·Gmail 버튼 숨김, `읽기 전용 스냅샷` 뱃지, 각 장소의 지도 열기만 제공.

---

## 3. 상태 피드백 규칙
* **검증 실패 시:** "조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다" 안내 후 롤백 안전 보장.
* **오프라인 시:** 로컬 큐 적재 표시(`대기 중`) 및 재연결 시 자동 반영.
  * 큐 재시도/백오프 정책: [`.agents/skills/deeplink-offline-queue/SKILL.md`](../.agents/skills/deeplink-offline-queue/SKILL.md)
