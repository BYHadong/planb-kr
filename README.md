<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/brand/logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/brand/logo-light.svg" />
    <img src="./assets/brand/logo-light.svg" alt="PlanB KR 로고" width="360" />
  </picture>

  <h1>PlanB KR</h1>

  <p><strong>국내 렌터카·자유여행 중 날씨·휴무·주차 변수가 생기면 자연어 한 마디를 고정 일정(LOCK) 보호·연쇄 시간 검증이 완료된 JSON Patch로 변환해 반영·길찾기까지 끝내고, 32종 오프라인 무드 타일과 #태그 추억 아카이브로 여행을 관리하는 온디바이스 모바일 리모컨.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50+" />
    <img src="https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart 3.14+" />
    <img src="https://img.shields.io/badge/Tests-84%2F84%20passed-16a34a?style=flat-square" alt="Tests 84/84 passed" />
    <img src="https://img.shields.io/badge/Mood%20Tiles-32%20offline-0EA5E9?style=flat-square" alt="Mood Tiles 32 offline" />
    <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-2563EB?style=flat-square" alt="License: MIT" /></a>
    <img src="https://img.shields.io/badge/Platforms-Android%20%C2%B7%20iOS%20%C2%B7%20Web%20%C2%B7%20Windows-1E293B?style=flat-square" alt="Platforms" />
  </p>

  <p>
    <a href="#미리보기">미리보기</a> ·
    <a href="#개요">개요</a> ·
    <a href="#핵심-차별점">핵심 차별점</a> ·
    <a href="#주요-기능">주요 기능</a> ·
    <a href="#동작-흐름">동작 흐름</a> ·
    <a href="#기술-스택">기술 스택</a> ·
    <a href="#아키텍처">아키텍처</a> ·
    <a href="#실행">실행</a> ·
    <a href="#테스트">테스트</a>
  </p>
</div>

---

## 미리보기

실제 Android 15 에뮬레이터(`Byc_device`, **v4 Round 6 수렴 완료** — 32종 오프라인 무드 타일 · `A+D` 하이브리드 카드 · Full CRUD · `추억` 아카이브 탭 · 5탭 `StatefulShellRoute.indexedStack`)에서 캡처한 **20종** 라이브 화면입니다.

### 라이트 모드 · 트와일라잇 다크 모드 · 우천 무드 자동 전환

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/home-light.png" alt="오늘 타임라인 라이트 모드" /><br/>
      <sub><b>일정 탭 — Light Mode</b><br/>A+D 무드 타일 · <code>#태그</code> · 5탭 바</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/home-dark.png" alt="오늘 타임라인 다크 모드" /><br/>
      <sub><b>일정 탭 — Dark Mode</b><br/>Twilight 다크 + <code>LOCK</code> 앰버 레일</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/rainy-mode.png" alt="우천 모드 무드 타일 전환" /><br/>
      <sub><b>우천 무드 자동 전환</b><br/><code>비 옴</code> 시 실내/드립 커피 타일 적용</sub>
    </td>
  </tr>
</table>

### 오프라인 내장 여행 무드 타일 32종 카탈로그 (`assets/mood_tiles/*.png`)

네트워크 없이 즉시 렌더링되는 `256×256` PNG **32종**(총 `3.28 MB`) 일러스트가 제목·`#태그`·카테고리·강수/야간 컨텍스트에 따라 자동 매칭되며, 일정 편집 시 직접 선택할 수도 있습니다.

<div align="center">
  <img src="./assets/screenshots/mood-tiles-catalog.png" alt="PlanB KR 오프라인 여행 무드 타일 32종 카탈로그" width="100%" />
</div>

### 5탭 메인 셸 (`플랜B` · `예약·고정` · `공유·설정`)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/plan-b-tab.png" alt="플랜B 도우미 탭" /><br/>
      <sub><b>플랜B 탭 (<code>/plan-b</code>)</b><br/>2×2 상황 카드 · 자연어 초안 작성</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/import-lock.png" alt="예약 가져오기 및 고정 탭" /><br/>
      <sub><b>예약·고정 탭 (<code>/import</code>)</b><br/>무드 타일 · 초안 인라인 수정/삭제</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/share-settings-tab.png" alt="공유 및 설정 탭" /><br/>
      <sub><b>공유·설정 탭 (<code>/trip-hub</code>)</b><br/>정보 수정 · 새 여행 · 차량/테마/동기화</sub>
    </td>
  </tr>
</table>

### Full CRUD 일정 편집기 (`EventEditorSheet`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/event-editor.png" alt="새 일정 추가 시트" width="62%" /><br/>
      <sub><b>새 일정 추가 (<code>일정 추가</code> FAB)</b><br/>실시간 무드 타일 미리보기 · 32종 가로 갤러리 · <code>#태그</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/event-editor-edit.png" alt="기존 일정 수정 시트" width="62%" /><br/>
      <sub><b>기존 일정 수정 (<code>⋯</code> CRUD 메뉴)</b><br/>수동 타일 선택 · <code>LOCK</code> 토글 · 삭제 및 <code>되돌리기</code></sub>
    </td>
  </tr>
</table>

### 여행 추억 아카이브 & `#태그` 검색 (`추억` 탭)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/memories-tab.png" alt="여행 추억 및 검색 탭" /><br/>
      <sub><b>추억 탭 (<code>/memories</code>)</b><br/>제주·강릉 다중 여행 캐러셀 (17건)</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/memories-filtered.png" alt="오션뷰 태그 필터링 결과" /><br/>
      <sub><b><code>#오션뷰</code> 교차 필터링</b><br/>17건 → 5건 즉시 검색 (Light)</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/memories-dark.png" alt="추억 탭 다크 모드" /><br/>
      <sub><b>추억 탭 — Dark Mode</b><br/>필터 초기화 · 장소/메모/태그 통합 검색</sub>
    </td>
  </tr>
</table>

### 핵심 리스케줄링 워크플로우 (`Trigger → Patch Review → 마감 경고`)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/trigger-sheet.png" alt="자연어 및 변수 리스케줄 바텀시트" /><br/>
      <sub><b>자연어 &amp; 변수 리스케줄 시트</b><br/>루트 모달 오버레이 · 차종/반경 요약</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/patch-review.png" alt="패치 미리보기 화면" /><br/>
      <sub><b>패치 미리보기 (<code>/patch-review</code>)</b><br/>하단 탭 없는 풀스크린 Diff 검토</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/deadline-warning.png" alt="LOCK 반납 마감 초과 경고 화면" /><br/>
      <sub><b>LOCK 마감 초과 경고</b><br/><code>스킵</code> / <code>마감 연장 확인</code> 보호</sub>
    </td>
  </tr>
</table>

### 주차 대안 · 내비게이션 선택 (`useRootNavigator: true`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/parking-sheet.png" alt="근처 주차장 후보 시트" width="62%" /><br/>
      <sub><b>근처 주차장 후보 시트</b><br/>하단 탭 위 오버레이 · 실시간 만차 미보장 안내</sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/nav-picker.png" alt="내비게이션 앱 선택 시트" width="62%" /><br/>
      <sub><b>내비게이션 앱 선택</b><br/>카카오내비 · 티맵 · 네이버지도 커스텀 벡터</sub>
    </td>
  </tr>
</table>

### 읽기 전용 공유 스냅샷 & 폴더블 반응형 (`344dp @ 1.3x` / `720dp`)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/shared-readonly.png" alt="읽기 전용 공유 스냅샷 뷰" /><br/>
      <sub><b>읽기 전용 스냅샷 (<code>/share</code>)</b><br/>무드 타일 + <code>#태그</code> · 편집/하단 탭 숨김</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/foldable-cover.png" alt="폴더블 커버 화면 반응형 레이아웃" /><br/>
      <sub><b>폴더블 커버 (344×882dp @ 1.3x)</b><br/>5탭 라벨 한 줄 유지 · 오버플로 0건</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/unfolded-720dp.png" alt="폴더블 펼침 화면 반응형 레이아웃" /><br/>
      <sub><b>폴더블 펼침 (720×880dp)</b><br/>편집 중 접기↔펼침 초안 무손실 유지</sub>
    </td>
  </tr>
</table>

---

## 개요

**PlanB KR**은 국내 렌터카·자유여행 중 갑작스러운 우천, 휴무/대기, 주차 난관 같은 현장 변수가 발생했을 때 여행자가 **운전·이동 중 한 손으로** 일정을 안전하게 재조정하고, 여행 후에는 다중 여행 기록과 `#태그`로 추억을 다시 찾을 수 있도록 설계된 Flutter 모바일 우선 애플리케이션입니다.

긴 AI 추천 문장을 읽고 직접 일정을 옮기는 대신, **예약 확정 일정(`LOCK`)의 불변성을 코드로 보장**하면서 자연어 요청(예: *"비 오는데 반납 전까지 실내 밥집으로 바꿔줘"*)을 구조화된 `JSON Patch`로 변환·검증하고, 인근 대체 주차장 후보 확인과 국내 내비게이션 딥링크 실행까지 한 번에 이어줍니다.

### 제품 범위 및 운영 모델 (Local-First · Serverless)

- **자체 백엔드 서버 없음 (Serverless / Local-First):** 여행 타임라인, 다중 여행 아카이브, 오프라인 동기화 큐, Gmail 예약 파싱, 32종 무드 타일 에셋은 모두 기기 내 로컬에 저장됩니다. 원문 메일 본문은 어떤 서버에도 업로드하지 않습니다.
- **협업 모델:** **1인 편집 + `읽기 전용 스냅샷` 공유 링크** 방식만 지원합니다. 스냅샷 URL은 `gzip` 압축 + 인코딩으로 생성됩니다.
- **지원 플랫폼:** Android · iOS · Web · Windows (`lib/**` 전체에서 `dart:io` 미사용으로 웹 호환성 보장).

| 구분 | 포함 (In-Scope / MVP + v4) | 제외 (Non-Goals) |
| :--- | :--- | :--- |
| **일정·추억 관리** | Gmail 읽기 전용 예약 파싱(`LOCK`), Full CRUD(`EventEditorSheet`·초안 수정/삭제·여행 생성/보관/삭제·`되돌리기`), 32종 오프라인 무드 타일, `#태그` 다중 여행 검색(`추억`) | 멀티유저 실시간 공동 편집 및 투표 |
| **리스케줄링** | 온디바이스 소형 LLM 기반 `JSON Patch` 생성 + 결정론적 검증기 + 폴백 | 범용 AI 잡담·관광 해설 챗봇 |
| **주차·이동** | 인근 대체 주차장 후보 목록 탐색 + 카카오내비/티맵/네이버지도 딥링크 | 민영·현장 실시간 주차장 만차율 자동 판정 |
| **대상 지역** | 대한민국 국내 렌터카·자유여행(기상청·TourAPI·전국주차장표준데이터 모델) | 다국가 동시 지원 |

---

## 핵심 차별점

- **32종 오프라인 내장 여행 무드 타일 & `A+D` 하이브리드 카드:** `assets/mood_tiles/*.png`(`256×256`, 총 `3.28 MB`) 일러스트가 제목·`#태그`·카테고리·우천/야간 컨텍스트에 따라 자동 매칭되며, `EventEditorSheet`에서 수동 지정(`moodTileId`)할 수 있습니다. 네트워크가 끊긴 터널·해안도로에서도 빈 이미지 없이 즉시 표시됩니다.
- **결정론적 `JSON Patch` 검증 게이트 & `LOCK` 불변성:** LLM 원문 응답을 절대 신뢰하지 않습니다. 모든 패치는 `PatchSchemaValidator`와 `TimelinePatchValidator`(`isLocked == true` 보호·연쇄 이동 시간·시간 역전·반납 마감 초과 검사)를 모두 통과해야만 미리보기 화면에 노출됩니다.
- **Full CRUD & 다중 여행 `추억` 아카이브:** 일정 추가/수정/삭제/`되돌리기` Undo, Gmail 초안 인라인 수정/삭제, 여행 생성·수정·보관 전환·삭제와 함께, `추억` 탭(`/memories`)에서 여러 여행에 걸친 장소·메모·`#태그`를 실시간으로 교차 필터링합니다.
- **상태 보존 5탭 하단 내비게이션 (`StatefulShellRoute.indexedStack`):** `일정`, `플랜B`, `예약·고정`, `추억`, `공유·설정` 탭 간 이동 시 스크롤 위치·초안·필터가 유지되며, `/patch-review`와 `/share?data=...`는 루트 풀스크린 라우트로 집중 뷰를 제공합니다.
- **여유로운 Travel Azure 레저 UI & 온디바이스 프라이버시:** 클라우드 캔버스(`#F7F8FA`) + **Travel Azure(`#2563EB`)**, 트와일라잇 다크 모드(`#0F141F` / `#60A5FA`), `tabularFigures`, 모바일 최소 **`54dp` 터치 타깃**, `CustomPainter` 벡터 아이콘, 원문 Gmail 본문 미전송 및 오프라인 `pending_push` 지수 백오프 큐를 갖췄습니다.

---

## 주요 기능

**5탭 영구 셸 화면**, **2개의 루트 풀스크린 화면**, **4개의 루트 모달 바텀시트(`useRootNavigator: true`)**로 구성됩니다.

| 구분 | 경로 / 컴포넌트 | 주요 역할 및 사용자 경험 |
| :--- | :--- | :--- |
| **탭 0 (`일정`)** | `HomeTimelineScreen` (`/`) | 일차 선택기, 날씨 뱃지(강수확률·기온·`SIM`), `공유 링크` 버튼, 원터치 변수 칩(`비 옴`, `휴무/대기`, `주차 대안`, `체력 방전`), `말로 수정하기` 바, `A+D` 무드 타일(`68×68` + 최대 3개 `#태그` + `+N`) 카드, `⋯` CRUD 메뉴(`일정 수정`·`LOCK 고정/해제`·`일정 삭제`), `일정 추가` FAB, 우천 무드 자동 전환, 오프라인 배너 및 `Undo` |
| **탭 1 (`플랜B`)** | `PlanBStudioScreen` (`/plan-b`) | `일정 플랜B 도우미` — 검토 중 패치 이어보기 배너, 보존되는 자연어 입력 카드, 2×2 상황 카드, 차종·반경·다음 `LOCK` 요약, `패치 초안 만들기` CTA (미검토 패치 존재 시 점 뱃지) |
| **탭 2 (`예약·고정`)** | `ImportLockScreen` (`/import`) | 읽기 전용 Gmail 예약 메일 스캔(숙소·렌터카), `42×42` 무드 타일, 중복 감지, `폴백 사용` 뱃지, 초안 인라인 `수정`·`삭제`, `LOCK` 확정 토글 (`tooltip: '가져오기'`, 미확정 초안 건수 뱃지) |
| **탭 3 (`추억`)** | `MemoriesArchiveScreen` (`/memories`) | `여행 추억 & 검색` — 통합 검색창(장소·메모·`#태그`·여행 제목), 빈도순 `#태그` 필터 클라우드(`필터 초기화`), 저장된 여행 캐러셀(`진행 중`/`보관됨`, 열기/삭제/`새 여행`), 시간순 `MemoryEntry` 카드 탭 시 `EventEditorSheet` 즉시 편집 |
| **탭 4 (`공유·설정`)** | `TripShareSettingsScreen` (`/trip-hub`) | `동행자 일정 공유`(`공유 링크 복사` + `읽기 전용 스냅샷 보기`), `내 여행 & 차량 설정`(`정보 수정`, `새 여행 만들기`, 제주/강릉 전환, 차량 프로필, 탐색 반경), `화면 테마 & 오프라인 동기화`(시스템/라이트/다크, 온라인/오프라인 토글, `대기 중 N건` + `지금 동기화`) |
| **풀스크린 1** | `PatchReviewScreen` (`/patch-review`) | 하단 탭 없는 Diff 검토 뷰 — `REPLACE` / `SHIFT` / `DROP` 비교, `LOCK` 마감 초과 경고(`스킵` / `마감 연장 확인`), `적용 & 다음 일정 길찾기`, `수정 요청` |
| **풀스크린 2** | `SharedReadOnlyScreen` (`/share?data=...`) | 하단 탭·편집 컨트롤을 숨긴 `읽기 전용 스냅샷` 뷰 — `52×52` 무드 타일 + 읽기 전용 `#태그`, 지도/길찾기 열기, `공유 링크 복사` |
| **모달 시트 1** | `EventEditorSheet` (`useRootNavigator: true`) | 일정 생성/수정/삭제 — 실시간 무드 타일 미리보기, 32종 가로 갤러리(`자동` 리셋), 제목·부제·주소·메모, 일차/카테고리, `showTimePicker`, 실내/야외 & `LOCK` 토글, `#태그` 편집·추천 태그, 삭제 확인 및 `되돌리기` Undo |
| **모달 시트 2** | `PlanBTriggerSheet` (`useRootNavigator: true`) | 빠른 자연어/변수 리스케줄 시트, 상태 뱃지(`온디바이스 모델 추론 중` / `제약 조건 검증 중` / `폴백 사용`), `패치 초안 만들기` |
| **모달 시트 3** | `ParkingAlternativesSheet` (`useRootNavigator: true`) | 공영/유료 구분, 도보 거리, `이 주차장으로 길찾기` 및 연결 버튼, 필수 면책 문구(*"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."*) |
| **모달 시트 4** | `NavAppPickerSheet` (`useRootNavigator: true`) | 카카오내비 · 티맵 · 네이버지도 딥링크 URI 검증 후 실행 (`url_launcher`) |
| **데이터 / 복원력** | `MoodTileCatalog` · Gmail 2단계 파서 · 오프라인 큐 | 순수 Dart 32종 타일 매칭 & 태그 정규화, 1차 정규식 + 2차 LLM 보완 파서, 기상청·TourAPI·전국주차장 계약, 실패 시 *"조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다"* 롤백 (`원래 일정 유지`) 및 `pending_push` 지수 백오프 큐 |

---

## 동작 흐름

### 1. 5탭 내비게이션 셸 & 리스케줄링 · 추억 파이프라인

```mermaid
flowchart LR
    Shell["5탭 Shell (일정 / 플랜B / 예약·고정 / 추억 / 공유·설정)"] --> CRUD["EventEditorSheet (CRUD & #태그)"]
    Shell --> Import["Gmail 파싱 (LOCK 태깅)"]
    CRUD --> Mood["MoodTileCatalog (32종 자동/수동 매칭)"]
    Import --> LocalDB["로컬 저장소 (active + archivedTrips)"]
    Mood --> LocalDB
    LocalDB --> Memories["추억 탭 (#태그 / 검색 교차 필터)"]
    Shell --> Trigger["변수 트리거 (칩 / 자연어)"]
    Trigger --> PreFilter["제약 풀 선필터링 (날씨·반경·마감)"]
    PreFilter --> LLM["온디바이스 LLM (JSON Patch)"]
    LLM --> Validator["결정론적 Validator (Schema & Timeline)"]
    Validator --> Review["풀스크린 PatchReview (/patch-review)"]
    Validator --> Rollback["재시도 초과 시 원래 일정 유지"]
    Review --> Apply["원자적 적용 & 오프라인 큐"]
    Apply --> Out["읽기 전용 공유 (/share) & 내비 딥링크"]
```

### 2. 패치 생성·검증·적용 시퀀스

```mermaid
sequenceDiagram
    actor User as "여행자"
    participant UI as "PlanB UI / Root Modal"
    participant Pool as "CandidatePreFilter"
    participant LLM as "OnDeviceLlmPatchService"
    participant Val as "Schema & Timeline Validator"
    participant Store as "PatchApplier & OfflineQueue"
    participant Nav as "KoreaNavigationLauncher"

    User->>UI: "변수 칩 선택 또는 자연어 요청"
    UI->>Pool: "현재 일정·차종·반경·마감 전달"
    Pool-->>UI: "제약 통과 후보 풀 반환"
    UI->>LLM: "후보 풀 + 의도 프롬프트 전달"
    LLM-->>Val: "구조화 JSON Patch 출력"
    alt "검증 실패 (재시도 가능)"
        Val-->>LLM: "오류 사유 첨부 후 재생성 요청"
    else "재시도 소진"
        Val-->>UI: "원래 일정 유지 안내 및 롤백"
    else "검증 통과 (LOCK 보호 확인)"
        Val-->>UI: "루트 /patch-review Diff 반환"
        User->>UI: "적용 & 다음 일정 길찾기"
        UI->>Store: "원자적 반영 및 pending_push 적재"
        Store->>Nav: "useRootNavigator 내비 시트 호출"
    end
```

1. **플랜 A 확보 및 CRUD 관리:** `예약·고정` 탭의 읽기 전용 Gmail 파싱(인라인 수정/삭제 지원) 또는 `일정 추가` FAB(`EventEditorSheet`)로 일정을 등록하고, 32종 오프라인 무드 타일과 `#태그`를 자동/수동 연결해 `active` 및 `archivedTrips`에 저장합니다.
2. **변수 트리거 및 후보 선필터링:** `일정` 탭의 원터치 칩·모달 시트 또는 `플랜B` 탭에서 요청을 입력하면 날씨·영업·실내외·반경·마감 여유 조건으로 후보 풀을 먼저 압축합니다.
3. **JSON Patch 생성 및 이중 검증:** 온디바이스 LLM이 출력한 `replace_event`, `shift_event`, `drop_event`, `attach_parking` 패치를 `PatchSchemaValidator`와 `TimelinePatchValidator`로 검증하며, 실패 시 에러 피드백을 첨부해 제한된 횟수만큼 재시도합니다.
4. **안전한 적용 및 추억 검색:** 검증 통과 패치를 루트 풀스크린 `/patch-review`에서 승인하면 타임라인을 원자적으로 갱신(`Undo` 백업)하고 내비 딥링크를 실행하며, 모든 여행 기록은 `추억` 탭에서 `#태그`·검색어로 즉시 탐색할 수 있습니다.

---

## 기술 스택

버전은 [`pubspec.yaml`](./pubspec.yaml) 및 로컬 SDK(`flutter --version`)에서 직접 확인한 값입니다.

| 계층 | 기술 / 패키지 | 버전 | 역할 |
| :--- | :--- | :---: | :--- |
| **SDK** | Flutter (stable) / Dart | `3.50.3` / `3.14.3` | 크로스플랫폼 클라이언트 (Strict Null-Safety) |
| **상태 관리** | `flutter_riverpod` | `^3.5.0` | `NotifierProvider<TripController, TripState>`, `appRouterProvider`, DI |
| **라우팅** | `go_router` | `^18.2.1` | `StatefulShellRoute.indexedStack` 5탭 셸 + 루트 풀스크린 (`/patch-review`, `/share`) |
| **로컬 저장** | `shared_preferences` | `^2.5.6` | 활성 여행 · 아카이브(`planb_archived_trips_v1`) · 오프라인 큐 로컬 영속화 |
| **공유 코덱** | `archive` | `^4.8.3` | 읽기 전용 공유 스냅샷 `gzip` 압축/해제 |
| **네트워크** | `http` | `^1.7.0` | 공공데이터 API(기상청·TourAPI·주차장) 클라이언트 |
| **딥링크** | `url_launcher` | `^6.3.3` | 카카오내비 · 티맵 · 네이버지도 외부 앱 실행 |
| **국제화 / 유틸** | `intl` · `collection` | `^0.20.3` · `^1.19.1` | 한국어 날짜/시간 포맷 및 컬렉션 헬퍼 |
| **오프라인 에셋** | `assets/mood_tiles/*.png` | 32종 (`3.28 MB`) | `256×256` 여행 무드 타일 일러스트 번들 |
| **테스트 / 린트** | `flutter_test` · `integration_test` · `flutter_lints` | SDK · `^6.0.0` | 단위/위젯/통합 테스트 및 정적 분석 게이트 |
| **아이콘 도구** | Python (`tool/generate_app_icons.py`) | — | 브랜드 SVG 및 멀티 플랫폼 앱 아이콘 생성 |

> [!NOTE]
> PlanB KR은 **무서버(Serverless / Local-First)** 정책을 따르므로 별도의 백엔드 서버 프레임워크나 자체 REST API 엔드포인트는 포함하지 않습니다.

---

## 아키텍처

엄격한 계층 분리를 통해 UI·데이터·순수 도메인 로직을 분리합니다. (`lib/**` 전체에서 `dart:io` 임포트 0건, `package:material_ui/material_ui.dart` 임포트 0건)

### 라우팅 & 상태 관리 구조

- **`appRouterProvider` (`lib/router/app_router.dart`):** Riverpod 스코프가 관리·해제(`ref.onDispose(router.dispose)`)하며 `createAppRouter()`마다 고유 `rootNavigatorKey`를 생성합니다.
- **5탭 `StatefulShellRoute.indexedStack` (`PlanBShellScaffold`):** 탭 0(`일정`, `/`), 탭 1(`플랜B`, `/plan-b`), 탭 2(`예약·고정`, `/import`, `tooltip: '가져오기'`), 탭 3(`추억`, `/memories`), 탭 4(`공유·설정`, `/trip-hub`).
- **루트 풀스크린 & 모달 오버레이:** `/patch-review`와 `/share?data=...`는 `parentNavigatorKey: rootNavigatorKey`로 하단 탭 없이 열리며, 4개의 모달 시트(`EventEditorSheet`, `PlanBTriggerSheet`, `ParkingAlternativesSheet`, `NavAppPickerSheet`) 모두 `useRootNavigator: true`로 하단 탭 위에 깔끔하게 뜹니다.
- **다중 여행 & 추억 상태 (`TripState` / `TripController`):** `archivedTrips`, `lastDeletedEvent`, `memorySearchQuery`, `selectedMemoryTags` 및 파생 게터(`allSavedTrips`, `allAvailableTags`, `filteredMemoryEntries`), 이벤트·초안·여행 풀 CRUD와 `undoLastDeleteEvent()`를 제공합니다.

### 계층 경계

- **`lib/domain/` (Pure Dart Only):** `package:flutter` 미의존. `TimelineEvent`/`ReservationDraft`(`tags`, `moodTileId` 하위 호환 JSON), `MoodTileCatalog`(32종 프리셋, `sanitizeTags`, `resolveForEvent`, `suggestedTagsForEvent`), `CandidatePreFilter`, `PatchApplier`, `PatchSchemaValidator`, `TimelinePatchValidator`, 서비스 인터페이스 계약.
- **`lib/data/`:** Gmail 2단계 예약 파서, 온디바이스 LLM 패치 서비스, 국내 내비게이션 딥링크 런처, 공공데이터 서비스, `gzip` 공유 스냅샷 코덱, `SharedPreferences` 저장소(`loadArchivedTrips` / `saveArchivedTrips`) 및 오프라인 `pending_push` 큐.
- **`lib/core/`:** `AppRoutes`, `TripController` & `TripState`, `AppColors`, `AppTokens`, `AppTheme` (Light / Twilight Dark).
- **`lib/ui/`:** `PlanBShellScaffold`, 5탭 화면(`timeline`, `plan_b`, `import_lock`, `memories`, `settings`), 루트 풀스크린(`patch_review`, `shared_view`), 루트 모달(`sheets`), `MoodTileImage` · `CustomPainter` 아이콘 및 카드(`widgets`).

### 디자인 시스템 & 반응형 기준

| 항목 | 사양 |
| :--- | :--- |
| **Light 팔레트 (Travel Azure)** | Background `#F7F8FA` · Surface `#FFFFFF` · Border `#E6ECF2` · Primary `#2563EB` · LOCK `#FAFBFD` / `#475569` 레일 + Amber Seal `#FEF3C7` / `#B45309` |
| **Dark 팔레트 (Twilight)** | Background `#0F141F` · Surface `#171E2E` · Border `#253047` · Primary `#60A5FA` · Amber LOCK Rail `#FBBF24` |
| **Critical 컬러** | Crimson `#DC2626` (Light) / `#EF4444` (Dark) — `< 10분` 마감 초과·충돌 경고에만 제한 사용 |
| **타이포 / 터치 / 하단 탭** | 숫자 `FontFeature.tabularFigures()` · 주요 버튼 최소 높이 **`54dp`** (`kMinDriverTouchHeight`) · `NavigationBar` 높이 **`68dp`** (`kBottomNavHeight`) |
| **반응형 브레이크포인트** | 폴더블 커버 `344dp @ 1.3x` 글꼴 대응 (`5탭` 라벨 축소로 한 줄 유지) · 좁은 폭 임계치 `< 430dp` · 와이드/웹 최대 폭 **`760dp`** (`ResponsiveCenter`) |

### 디렉터리 구조

```text
assets/
├── brand/                # 다크/라이트 SVG 로고 & 앱 아이콘 원본
├── mood_tiles/           # 오프라인 내장 256×256 여행 무드 타일 PNG 32종 (3.28 MB)
└── screenshots/          # README 라이브 스크린샷 갤러리 (20종)
lib/
├── core/
│   ├── routes/           # GoRouter 경로 상수 (app_routes.dart)
│   ├── state/            # TripController & TripState (CRUD, 아카이브, #태그 검색)
│   └── theme/            # AppColors, AppTokens, AppTheme (Light / Twilight Dark)
├── data/
│   ├── demo/             # 제주·강릉 합성 여행 데이터 및 PII 마스킹 Gmail 샘플
│   ├── gmail/            # 2단계 예약 메일 파서 (정규식 + LLM 폴백)
│   ├── llm/              # 온디바이스 LLM JSON Patch 서비스 및 재시도
│   ├── navigation/       # 카카오내비·티맵·네이버지도 딥링크 URI 빌더
│   ├── public_data/      # 기상청·TourAPI·전국주차장 클라이언트
│   ├── share/            # gzip 읽기 전용 스냅샷 코덱
│   └── storage/          # SharedPreferences(활성/아카이브) 및 pending_push 큐
├── di/                   # Riverpod 의존성 주입 프로바이더 (app_providers.dart)
├── domain/               # 순수 Dart 전용 계층 (Flutter 의존 금지)
│   ├── models/           # TimelineEvent, ReservationDraft(tags/moodTileId) 등
│   ├── repositories/     # 데이터/파서/LLM/동기화 계약 인터페이스
│   ├── services/         # MoodTileCatalog(32종), CandidatePreFilter, PatchApplier
│   └── validators/       # PatchSchemaValidator & TimelinePatchValidator
├── router/               # appRouterProvider & 5탭 StatefulShellRoute 설정
├── ui/
│   ├── import_lock/      # 탭 2: 예약 가져오기 & LOCK 설정 (/import)
│   ├── memories/         # 탭 3: 여행 추억 & #태그 검색 아카이브 (/memories)
│   ├── patch_review/     # 루트 풀스크린: 패치 미리보기 & 마감 경고 (/patch-review)
│   ├── plan_b/           # 탭 1: 일정 플랜B 도우미 (/plan-b)
│   ├── settings/         # 탭 4: 공유·설정 허브 (/trip-hub)
│   ├── shared_view/      # 루트 풀스크린: 읽기 전용 스냅샷 (/share)
│   ├── sheets/           # 루트 모달: EventEditorSheet, Trigger, Parking 시트
│   ├── shell/            # PlanBShellScaffold (5탭 Material 3 NavigationBar)
│   ├── timeline/         # 탭 0: 오늘 타임라인 홈 & 일정 추가 FAB (/)
│   └── widgets/          # MoodTileImage, PlanB 커스텀 벡터 아이콘, 카드, 내비 시트
└── main.dart             # 앱 진입점 (appRouterProvider & 아카이브 초기화)
```

---

## 실행

### 사전 요구사항

- **Flutter SDK** `3.50.3` 이상 (stable 채널, Dart `3.14.3` 이상)
- 타깃별 환경: Android SDK / 에뮬레이터, Chrome (Web), 또는 Visual Studio Desktop C++ 워크로드 (Windows)
- *(선택)* 앱 아이콘 재생성 시 Python 3

### 빠른 시작 (3분 이내)

```powershell
# 1. 저장소 클론
git clone https://github.com/BYHadong/planb-kr.git
cd planb-kr

# 2. 의존성 설치
flutter pub get

# 3. 앱 실행 (원하는 디바이스 선택)
flutter run -d android     # Android 디바이스 / 에뮬레이터
flutter run -d chrome      # Web (Chrome)
flutter run -d windows     # Windows 데스크톱
```

### 빌드 & 아이콘 재생성

```powershell
# Web 프로덕션 빌드 (Wasm dry run 포함)
flutter build web

# Android 디버그 APK 빌드
flutter build apk --debug

# Android 릴리스 APK 빌드
flutter build apk --release

# 브랜드 SVG 및 플랫폼 앱 아이콘 재생성 (선택)
python tool/generate_app_icons.py
```

---

## 테스트

모든 변경 사항은 정적 분석 0건 및 전체 테스트 통과를 기준으로 검증합니다.

```powershell
# 1. 정적 분석 게이트 (0 issues 필수)
flutter analyze --fatal-infos

# 2. 전체 단위 · 위젯 · 회귀 · 셸 내비게이션 · CRUD 테스트 (84/84)
flutter test

# 3. Android 에뮬레이터 통합 테스트 & v4 갤러리 캡처
flutter drive --driver=test_driver/qa_emulator_driver.dart --target=integration_test/round6_v4_gallery_test.dart -d emulator-5554

# 4. 크로스플랫폼 빌드 확인
flutter build web
flutter build apk --debug
```

### QA 수렴 결과 요약 ([`qa_reports/SUMMARY.md`](./qa_reports/SUMMARY.md))

`Byc_device` (`emulator-5554`, Android 15 API 35)에서 **6라운드 전수 QA 루프**를 완료하여 **0건 수렴**을 확인했습니다. (`FlutterError=0`, `RenderFlex overflowed=0`, `Unable to load asset=0`, `FATAL EXCEPTION=0`, `ANR=0`)

| 라운드 | 발견 버그 | 정적 분석 / 테스트 | 빌드 / 에뮬레이터 드라이브 | 결과 |
| :---: | :---: | :---: | :---: | :---: |
| **Round 1** | 6건 (`R1-01`..`R1-06`: 로직 3 + UI/UX 3) | `analyze` 0 · `test` 70/70 | `web` OK · `drive` PASS | 수정 및 검증 완료 |
| **Round 2** | **0건** | `analyze` 0 · `test` 70/70 | `web` OK · `drive` PASS | **CONVERGED** |
| **Round 3 (디자인 개편 후)** | **0건** | `analyze` 0 · `test` 70/70 | `web` + `apk` OK · `drive` PASS | **CONVERGED** |
| **Round 4 (4탭 셸 도입 후)** | 1건 (`R4-01`: 모달 시트 하단 탭 노출) | — | `useRootNavigator: true` 적용 | 수정 적용 |
| **Round 5 (셸 수렴)** | **0건** | `analyze` 0 · `test` 75/75 | `web` + `apk` OK · `drive` PASS (16 v3 PNG) | **CONVERGED** |
| **Round 6 (v4 무드/CRUD/추억/5탭)** | 3건 (`R6-A` 카테고리 가중치 `+4` · `R6-B` 편집기 타일 간격 · `R6-C` 추억 카드 폭) | `analyze` 0 · `test` 84/84 | `web` + `apk` OK · `drive` PASS (18 v4 PNG, 32/32 에셋 검증, `#오션뷰 17→5`) | **CONVERGED** |

> SmartWatch / Wear OS는 연결 기기 없음으로 `SKIPPED (No watch connected)` 처리되었습니다. 상세 보고서는 [`qa_reports/TEST_REPORT_5.md`](./qa_reports/TEST_REPORT_5.md)에서 확인할 수 있습니다.

---

## 문제 해결 (Troubleshooting)

<details>
<summary><strong>Flutter 3.50.3에서 <code>material.dart</code> deprecation 안내가 표시되는 경우</strong></summary>

본 저장소는 [`AGENTS.md`](./AGENTS.md) 규칙에 따라 `package:material_ui/material_ui.dart`를 사용하지 않고 `package:flutter/material.dart`만 사용하며, 필요한 파일 상단에 `// ignore: deprecated_member_use`를 명시해 `flutter analyze --fatal-infos` 0건을 유지합니다. 임의로 임포트 패키지를 변경하지 마세요.

</details>

<details>
<summary><strong>Android <code>usesCleartextTraffic="true"</code> 설정 위치</strong></summary>

`android/app/src/debug/AndroidManifest.xml`의 `usesCleartextTraffic="true"`는 로컬 개발·디버그 연결 전용입니다. 릴리스 매니페스트(`src/main`)에는 적용되지 않으며, 외부 연동은 HTTPS 기반 딥링크/API를 사용합니다.

</details>

<details>
<summary><strong>Windows PowerShell 5.1에서 <code>adb exec-out screencap</code> PNG가 깨지는 경우</strong></summary>

Windows PowerShell 5.1의 `>` 리다이렉션은 바이너리 스트림을 텍스트 인코딩/CRLF로 변형해 PNG 헤더를 손상시킬 수 있습니다. 기기 내부에 먼저 저장한 뒤 `adb pull`을 사용하세요.

```powershell
adb shell screencap -p /sdcard/screen.png; adb pull /sdcard/screen.png .\screen.png
```

</details>

---

## 보안 및 개인정보

- **원문 메일 본문 서버 미저장:** Gmail 예약 메일은 기기 내에서만 파싱되며, 원문 HTML/텍스트는 외부 서버로 전송되지 않습니다.
- **PII 마스킹 픽스처:** [`test/fixtures/gmail/`](./test/fixtures/gmail/)의 모든 테스트 픽스처는 합성 데이터(예: `홍*동`, 가상 예약번호·주소)만 사용합니다.
- **LLM 출력 차단 게이트:** 검증되지 않은 모델 응답은 절대 앱 상태나 로컬 저장소를 직접 변경할 수 없습니다.

## 문서 및 에이전트 스킬

- 제품 기획서: [`docs/planb_kr_prd.md`](./docs/planb_kr_prd.md)
- 화면 설계서: [`docs/planb_kr_screen_design.md`](./docs/planb_kr_screen_design.md)
- 기능 흐름 및 워크플로우: [`docs/planb_kr_workflow.md`](./docs/planb_kr_workflow.md)
- Flutter & Antigravity 가이드: [`docs/flutter_antigravity_guide.md`](./docs/flutter_antigravity_guide.md)
- 에이전트 규칙 및 불변식: [`AGENTS.md`](./AGENTS.md)
- 도메인 스킬 디렉터리: [`.agents/skills/`](./.agents/skills/) (`flutter-architecture-state`, `deterministic-patch-schema`, `on-device-llm-fallback`, `parser-fixture`, `deeplink-offline-queue`)

## 기여하기

이슈 제보와 Pull Request를 환영합니다. 기여 전 [`AGENTS.md`](./AGENTS.md)의 계층 경계 및 `LOCK` 불변식 규칙을 확인하고, 변경 후 `flutter analyze --fatal-infos`와 `flutter test`가 모두 통과하는지 검증해 주세요.

## 라이선스

본 프로젝트는 **MIT License**로 배포됩니다. 자세한 내용은 [`LICENSE`](./LICENSE) 파일을 참조하세요.
