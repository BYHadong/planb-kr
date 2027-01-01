<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/brand/logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/brand/logo-light.svg" />
    <img src="./assets/brand/logo-light.svg" alt="PlanB KR 로고" width="360" />
  </picture>

  <h1>PlanB KR</h1>

  <p><strong>한국(KR)과 일본(JP) 렌터카·자유여행 중 날씨·휴무·주차 변수가 생기면 자연어 한 마디를 고정 일정(LOCK) 보호·연쇄 시간 검증이 완료된 JSON Patch로 변환해 반영·길찾기까지 끝내고, 전체 여행 보관함·대화형 구글 지도 34곳 선택·무키 국내외 실시간 API·32종 오프라인 무드 타일·#태그 추억 아카이브까지 갖춘 온디바이스 모바일 리모컨.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50+" />
    <img src="https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart 3.14+" />
    <img src="https://img.shields.io/badge/Tests-127%2F127%20passed-16a34a?style=flat-square" alt="Tests 127/127 passed" />
    <img src="https://img.shields.io/badge/Regions-KR%20%C2%B7%20JP-0D9488?style=flat-square" alt="Regions KR · JP" />
    <img src="https://img.shields.io/badge/Mood%20Tiles-32%20offline-0EA5E9?style=flat-square" alt="Mood Tiles 32 offline" />
    <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-2563EB?style=flat-square" alt="License: MIT" /></a>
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

실제 Android 15 에뮬레이터(`Byc_device`, **v7 Round 9 무결점 수렴 완료** — `0` bugs, `127/127` tests, 전체 여행 보관함 `/trips` · 대화형 34곳 선택 · 연속 `전체` 일차 뷰 · `후보 장소 34곳` 시트 · 무키 `KR`/`JP` 실시간 API + 선택형 `data.go.kr`/Kakao 키 설정)에서 캡처한 **34종** 라이브 화면입니다.

### v7 전체 여행 보관함 · 대화형 34곳 선택 · 연속 `전체` 뷰 · 실시간 API 설정

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/trips-list-hub.png" alt="전체 여행 보관함 화면" width="66%" /><br/>
      <sub><b>전체 여행 보관함 (<code>/trips</code>)</b><br/>날짜 범위 · 지역 뱃지 · <code>전체 보기</code>/일차 퀵 점프 · <code>정보 수정</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/gmaps-place-selector.png" alt="대화형 34곳 장소 선택기" width="66%" /><br/>
      <sub><b>대화형 34곳 선택기</b><br/>체크박스 · <code>시작일</code>/일수 스테퍼 · <code>추천 18곳 프리셋</code></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/kyushu-all-days.png" alt="전체 일차 연속 보기 타임라인" width="66%" /><br/>
      <sub><b>연속 <code>전체</code> 다일차 뷰</b><br/><code>1일차 · 02/11</code> 헤더 · <code>후보 장소 34곳</code> 칩</sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/kr-jp-api-status.png" alt="공공데이터 및 카카오 API 설정 카드" width="66%" /><br/>
      <sub><b>공공데이터 &amp; 카카오 API (선택)</b><br/><code>무키 오픈 API 활성</code> · <code>연결 테스트</code> · 기기 로컬 저장</sub>
    </td>
  </tr>
</table>

### v6 일본(`JP`) 구글 지도 공유 리스트 연동 (`2027년 2월 일본 여행`, 34곳)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/gmaps-import-preview.png" alt="구글 지도 공유 리스트 미리보기" /><br/>
      <sub><b>공유 리스트 라이브 가져오기</b><br/>총 34곳 · <code>LOCK</code> 5 · 주차 연결 2</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/kyushu-home-day1.png" alt="규슈 1일차 타임라인" /><br/>
      <sub><b>규슈 1일차 (실시간 Open-Meteo)</b><br/><code>강수 71% | 3°C</code> · <code>반납 마감 여유 +30분</code></sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/kyushu-home-day2.png" alt="규슈 2일차 타임라인" /><br/>
      <sub><b>규슈 2일차 (나가사키)</b><br/>바이오 파크 · 코잔로 · 주차 대안</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/screenshots/kyushu-patch-review.png" alt="규슈 우천 플랜B 패치 미리보기" /><br/>
      <sub><b>우천 플랜B (<code>비 옴</code>)</b><br/>다자이후 텐만구 → 규슈국립박물관 (<code>0.5km</code>)</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/kyushu-nav-picker.png" alt="일본 내비게이션 앱 선택 시트" /><br/>
      <sub><b>일본 내비게이션 앱 선택</b><br/>구글 지도 · Yahoo! 카내비 · 애플 지도 · 네이버지도</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/screenshots/kyushu-gps-fukuoka.png" alt="후쿠오카공항 실제 GPS 역지오코딩" /><br/>
      <sub><b>후쿠오카공항 실제 GPS</b><br/>Nominatim JP 역지오코딩 + 주변 렌터카 칩</sub>
    </td>
  </tr>
</table>

### 라이트 모드 · 트와일라잇 다크 모드 · 우천 무드 자동 전환 (`KR`)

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

### v5 스마트 주소 어시스턴트 (`KR` 실제 Android GPS · 검색 · 폴백 · 상호명 길찾기)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/smart-address-gps.png" alt="실제 Android GPS 현위치 주소 입력" width="66%" /><br/>
      <sub><b>실제 Android GPS (<code>현위치로 입력</code>)</b><br/><code>LocationManager</code> + Nominatim KR 역지오코딩 &amp; 주변 렌터카 칩</sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/smart-address-search.png" alt="차량 내 장소 및 업체 검색 패널" width="66%" /><br/>
      <sub><b>장소·업체 검색 (<code>오설록</code> → <code>내장 POI</code>)</b><br/>내장 POI 디렉터리 즉시 검색 + 도로명/좌표 자동 입력</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/smart-address-fallback.png" alt="GPS 타임아웃 및 권한 거부 폴백" width="66%" /><br/>
      <sub><b>GPS 예외 우아한 폴백</b><br/>타임아웃·권한 거부 시 안내 배너 + 지역 추천 칩</sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/approximate-location-card.png" alt="주소 미입력 상호명 검색 길찾기 카드" width="66%" /><br/>
      <sub><b>주소 미입력 예외 카드</b><br/><code>주소 미입력 · 상호명 검색 길찾기</code> + 검색 딥링크</sub>
    </td>
  </tr>
</table>

### 오프라인 내장 여행 무드 타일 32종 카탈로그 (`assets/mood_tiles/*.png`)

네트워크 없이 즉시 렌더링되는 `256×256` PNG **32종**(총 `3.28 MB`) 일러스트가 한국·일본 제목·`#태그`·카테고리·강수/야간 컨텍스트에 따라 자동 매칭되며, 일정 편집 시 직접 선택할 수도 있습니다.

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
      <sub><b>예약·고정 탭 (<code>/import</code>)</b><br/>문자 붙여넣기 → 도로명 주소 자동 보완</sub>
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
      <img src="./assets/screenshots/event-editor.png" alt="새 일정 추가 시트와 자동 인식 배너" width="62%" /><br/>
      <sub><b>제목 자동 인식 배너 (<code>롯데렌터카 제주</code>)</b><br/><code>자동 인식</code> + <code>주소 채우기</code> · 3종 스마트 칩</sub>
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
      <sub><b>추억 탭 (<code>/memories</code>)</b><br/>다중 여행 캐러셀 · 통합 검색</sub>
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

### 주차 대안 · 한국 내비게이션 선택 (`useRootNavigator: true`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./assets/screenshots/parking-sheet.png" alt="근처 주차장 후보 시트" width="62%" /><br/>
      <sub><b>근처 주차장 후보 시트</b><br/>하단 탭 위 오버레이 · 실시간 만차 미보장 안내</sub>
    </td>
    <td align="center" width="50%">
      <img src="./assets/screenshots/nav-picker.png" alt="한국 내비게이션 앱 선택 시트" width="62%" /><br/>
      <sub><b>한국 내비게이션 앱 선택</b><br/>카카오내비 · 티맵 · 네이버지도 커스텀 벡터</sub>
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

**PlanB KR**은 **대한민국(`KR`)과 일본(`JP`)** 렌터카·자유여행 중 갑작스러운 우천, 휴무/대기, 주차 난관 같은 현장 변수가 발생했을 때 여행자가 **운전·이동 중 한 손으로** 일정을 안전하게 재조정할 수 있도록 설계된 Flutter 모바일 우선 애플리케이션입니다.

v7에서는 **`전체 여행 보관함`(`/trips`)**과 **대화형 구글 지도 34곳 선택기**(체크박스·`추천 18곳 프리셋`·`시작일`/일수 스테퍼), **연속 `전체` 다일차 타임라인 & `후보 장소 (34곳)` 시트**, 그리고 API 키 없이도 바로 작동하는 **국내(`KR`) 실시간 Open-Meteo(`Asia/Seoul`) + OSM Overpass** 및 선택형 공식 **`data.go.kr` / `Kakao REST API`** 키 설정 카드를 추가했습니다.

### 한국(`KR`) & 일본(`JP`) 무키(Keyless) 실시간 공공 API + 선택형 키 우선순위

| 역할 | `KR` 우선순위 (키 없음 → 키 있음) | `JP` 우선순위 (무키 기본) | 폴백 |
| :--- | :--- | :--- | :--- |
| **날씨 예보** | Open-Meteo (`Asia/Seoul`) ← **`data.go.kr` 기상청 초단기실황 우선** | **Open-Meteo Forecast API** (`Asia/Tokyo`) → **JMA Bosai JSON** (`400000`/`410000`/`420000` 등) | 오프라인 스냅샷 |
| **주소 / 역지오코딩** | Nominatim KR ← **`Kakao Local API` (`keyword` / `coord2address`) 우선** | **OpenStreetMap Nominatim JP** (`countrycodes=jp`, `ko,ja`) | 내장 110종 POI 디렉터리 |
| **주차장 후보** | Overpass (`amenity=parking`, `900m`) ← **`data.go.kr` 전국주차장표준 우선** | **OpenStreetMap Overpass API** (`maxheight < 1.8m` → `compactAndSedan`) | 지역 시드 주차장 |
| **실내 대체 장소** | Overpass 실내 POI ← **`data.go.kr` TourAPI 우선** | **OpenStreetMap Overpass API** + 규슈 시드 대체지 | 지역 시드 후보 풀 |
| **구글 지도 리스트** | — | **Google Maps EntityList Parser** (PII `it[17]` 미수집, 34곳 선택) | 오프라인 시드 폴백 |
| **내비 딥링크** | 카카오내비 · 티맵 · 네이버지도 · 구글 지도 | Google Maps · Yahoo!カーナビ · Apple Maps · 네이버지도 | 웹 검색 Fallback |

> [!NOTE]
> - **별도 설정 없이 바로 동작 (Out-of-the-box):** API 키 없이도 `KR`(`Asia/Seoul`)·`JP`(`Asia/Tokyo`, JMA Bosai 폴백) 모두 실시간 `Open-Meteo Forecast API` + `OpenStreetMap Nominatim` + `OpenStreetMap Overpass`가 작동합니다.
> - **선택형 공식 API 키:** 앱 내 `공유·설정` → `공공데이터 & 카카오 API 설정 (선택)` 또는 `--dart-define=DATA_GO_KR_API_KEY=...` / `--dart-define=KAKAO_REST_API_KEY=...`로 주입하면 기상청·TourAPI·전국주차장표준 및 카카오 로컬 검색을 우선 사용합니다. 키는 기기 로컬 저장소(`planb_public_api_config_v1`)에만 저장되며 공유 스냅샷 링크에는 절대 포함되지 않습니다.

### 제품 범위 및 운영 모델 (Local-First · Serverless)

- **자체 백엔드 서버 없음 (Serverless / Local-First):** 여행 타임라인, `savedPoolPlaces` 후보 보관함, 다중 여행 아카이브, 오프라인 큐, Gmail/구글 지도 파싱, 32종 무드 타일, 110종 내장 POI는 모두 기기 내 로컬에서 처리됩니다.
- **프라이버시 보장:** 원문 메일 본문 미전송, 구글 지도 공유 리스트 작성자 PII(`it[17]`) 미수집, API 키 공유 토큰 미포함.
- **협업 모델:** **1인 편집 + `읽기 전용 스냅샷` 공유 링크** (`gzip` 압축 + 인코딩).
- **지원 플랫폼:** Android · iOS · Web · Windows (`lib/**` 전체에서 `dart:io` 미사용).

---

## 핵심 차별점

- **전체 여행 보관함(`/trips`) & 연속 `전체` 다일차 뷰:** 여러 한국·일본 여행을 날짜 범위·지역 뱃지로 한눈에 관리하고, `전체 보기` / `1일차`..`4일차` 퀵 점프, `정보 수정`(시작일 변경 시 전체 일정 날짜 자동 시프트), 연속 다일차 타임라인(`1일차 · 02/11`), `후보 장소 (34곳)` 시트에서 즉시 일정 추가가 가능합니다.
- **대화형 구글 지도 34곳 선택 → 플랜 A 생성:** `maps.app.goo.gl/nnkqYwTzZxi4S4616` 같은 공유 링크를 기기 내에서 파싱해 원하는 장소만 체크박스로 고르거나 **`추천 18곳 프리셋`**, **`전체 선택`/`전체 해제`**, **`시작일`/일수 스테퍼**를 조정해 충돌 없는 플랜 A를 만들고 나머지 장소는 `savedPoolPlaces`에 보관합니다.
- **API 키 0개로도 즉시 살아있는 `KR` + `JP` 실시간 연동:** 키를 넣지 않아도 한국 제주(`Asia/Seoul`)·일본 후쿠오카 실시간 Open-Meteo 날씨와 OSM Overpass 주차장/실내 POIs가 동작하며, 사용자가 원하면 **`공공데이터 & 카카오 API 설정 (선택)`**에서 공식 `data.go.kr`/`Kakao REST API` 키를 입력하고 **`연결 테스트`**로 즉시 확인할 수 있습니다.
- **v5 스마트 주소 어시스턴트 (실제 Android GPS + 110종 POI):** `MethodChannel("kr.planb.plan_b_trip/location")` 네이티브 `LocationManager` + 역지오코딩 + 4종 예외 폴백 + `isApproximateLocation` 상호명 검색 딥링크.
- **32종 오프라인 무드 타일 & 결정론적 `JSON Patch`:** 모든 LLM 패치는 `PatchSchemaValidator` + `TimelinePatchValidator`(`LOCK` 불변성·연쇄 이동 시간·마감 여유 검사) 통과 후에만 반영됩니다.

---

## 주요 기능

**5탭 영구 셸 화면**, **3개의 루트 풀스크린 화면**, **5개의 루트 모달 바텀시트(`useRootNavigator: true`)**로 구성됩니다.

| 구분 | 경로 / 컴포넌트 | 주요 역할 및 사용자 경험 |
| :--- | :--- | :--- |
| **탭 0 (`일정`)** | `HomeTimelineScreen` (`/`) | **`전체`** + 가로 스크롤 일차 선택기, 실시간 날씨 뱃지(`KR`/`JP`), **`후보 장소 N곳`** 칩, `공유 링크`, 원터치 칩(`비 옴`, `휴무/대기`, `주차 대안`, `체력 방전`), `말로 수정하기`, `A+D` 무드 타일(`68×68` + `#태그`), `⋯` CRUD 메뉴, `일정 추가` FAB, 우천 무드 전환, 오프라인 배너 및 `Undo` |
| **탭 1 (`플랜B`)** | `PlanBStudioScreen` (`/plan-b`) | `일정 플랜B 도우미` — 검토 중 패치 이어보기 배너, 보존되는 자연어 입력 카드, 2×2 상황 카드, 차종·반경·다음 `LOCK` 요약, `패치 초안 만들기` CTA |
| **탭 2 (`예약·고정`)** | `ImportLockScreen` (`/import`) | **`구글 지도 공유 리스트로 플랜 A 가져오기`**(대화형 34곳 체크박스, `전체 선택`/`전체 해제`/`추천 18곳 프리셋`, `시작일`/일수 스테퍼, `플랜 A 여정으로 가져오기`) + 읽기 전용 Gmail 파싱 + 문자 붙여넣기 도로명 주소 자동 보완 + 초안 인라인 `수정`·`삭제` (`tooltip: '가져오기'`) |
| **탭 3 (`추억`)** | `MemoriesArchiveScreen` (`/memories`) | `여행 추억 & 검색` — 통합 검색창(장소·메모·`#태그`·여행 제목), 빈도순 `#태그` 필터 클라우드(`필터 초기화`), 저장된 여행 캐러셀, `MemoryEntry` 탭 시 `EventEditorSheet` 즉시 편집 |
| **탭 4 (`공유·설정`)** | `TripShareSettingsScreen` (`/trip-hub`) | `동행자 일정 공유`, `내 여행 & 차량 설정`(제주/강릉/규슈 전환, 차량 프로필, 탐색 반경), `화면 테마 & 오프라인 동기화`, **`공공데이터 & 카카오 API 설정 (선택)`**(`무키 오픈 API 활성` 뱃지, `data.go.kr`/`Kakao REST API` 입력, **`연결 테스트`**, **`API 키 저장`**) |
| **풀스크린 1** | `TripsHubScreen` (`/trips`) | **`전체 여행 보관함`** — 저장된 전체 여행 날짜 범위·지역 뱃지, `전체 보기`/일차 퀵 점프, `정보 수정`(시작일 변경 시 이벤트 날짜 자동 시프트), 삭제, `+ 새 여행` |
| **풀스크린 2** | `PatchReviewScreen` (`/patch-review`) | 하단 탭 없는 Diff 검토 뷰 — `REPLACE` / `SHIFT` / `DROP` 비교, `LOCK` 마감 초과 경고(`스킵` / `마감 연장 확인`), `적용 & 다음 일정 길찾기`, `수정 요청` |
| **풀스크린 3** | `SharedReadOnlyScreen` (`/share?data=...`) | 하단 탭·편집 컨트롤을 숨긴 `읽기 전용 스냅샷` 뷰 — `52×52` 무드 타일 + 읽기 전용 `#태그`, 국가별 내비/지도 열기, `공유 링크 복사` |
| **모달 시트 1** | `EventEditorSheet` (`useRootNavigator: true`) | 일정 CRUD + 스마트 주소 어시스턴트(`자동 인식`, `현위치로 입력`, `장소·업체 검색`, `텍스트 주소 추출`) + 32종 무드 타일 가로 갤러리 + `#태그` + `LOCK` 토글 + 삭제/`되돌리기` |
| **모달 시트 2** | `SavedPoolPlacesSheet` (`useRootNavigator: true`) | **`후보 장소 (34곳)`** 검색·필터 및 빈 시간대 **`일정에 추가`** |
| **모달 시트 3** | `PlanBTriggerSheet` (`useRootNavigator: true`) | 빠른 자연어/변수 리스케줄 시트, 상태 뱃지(`온디바이스 모델 추론 중` / `제약 조건 검증 중` / `폴백 사용`), `패치 초안 만들기` |
| **모달 시트 4** | `ParkingAlternativesSheet` (`useRootNavigator: true`) | 한국·일본 공영/코인주차장 후보, 도보 거리, `이 주차장으로 길찾기` 및 연결 버튼, 필수 면책 문구(*"실시간 만차 여부는 보장되지 않으며, 인근 후보 목록입니다."*) |
| **모달 시트 5** | `NavAppPickerSheet` (`useRootNavigator: true`) | 목적지 좌표/지역 자동 판별 — **`JP`**: `구글 지도` · `Yahoo! 카내비` · `애플 지도` · `네이버지도` / **`KR`**: `카카오내비` · `티맵` · `네이버지도` · `구글 지도` |

---

## 동작 흐름

### 1. 5탭 셸 · 여행 보관함 · 대화형 선택 · 무키 `KR`/`JP` API 파이프라인

```mermaid
flowchart LR
    Shell["5탭 Shell (일정 / 플랜B / 예약·고정 / 추억 / 공유·설정)"] --> Trips["전체 여행 보관함 (/trips)"]
    Shell --> GMap["GoogleMapsListImport (34곳 대화형 선택)"]
    GMap --> Builder["buildPlanFromSelection (시작일·일수·savedPoolPlaces)"]
    Builder --> LocalDB["로컬 저장소 (active + archivedTrips)"]
    Trips --> LocalDB
    Shell --> ApiCfg["ApiKeyBox (무키 기본 / data.go.kr·Kakao 선택)"]
    ApiCfg --> LiveAPI["Open-Meteo (KR/JP) · JMA · Overpass · Nominatim"]
    LiveAPI --> PreFilter["제약 풀 선필터링 & LLM JSON Patch"]
    PreFilter --> Validator["결정론적 Validator (Schema & Timeline)"]
    Validator --> Review["풀스크린 PatchReview (/patch-review)"]
    Review --> Apply["원자적 적용 & KR/JP 내비 딥링크"]
```

### 2. 대화형 구글 지도 가져오기 & 라이브 국내외 API 시퀀스

```mermaid
sequenceDiagram
    actor User as "여행자"
    participant Import as "ImportLockScreen"
    participant GMap as "GoogleMapsListImportService"
    participant Store as "TripController (Riverpod)"
    participant API as "Open-Meteo / Overpass / Kakao"
    participant Nav as "NavAppPickerSheet (KR/JP)"

    User->>Import: "URL 불러오기 & 34곳 중 선택 / 시작일 지정"
    Import->>GMap: "buildPlanFromSelection(preview)"
    GMap-->>Store: "선택 일정 Plan A + savedPoolPlaces(34곳)"
    Store->>API: "무키 실시간 날씨·주차장·실내 POI 조회 (키 설정 시 공식 API 우선)"
    User->>Store: "전체 일차 보기 또는 후보 장소 시트에서 일정에 추가"
    Store-->>Nav: "목적지 국가별 내비 시트 실행 (좌표/상호명 검색)"
```

---

## 기술 스택

버전은 [`pubspec.yaml`](./pubspec.yaml) 및 로컬 SDK(`flutter --version`)에서 직접 확인한 값입니다.

| 계층 | 기술 / 패키지 | 버전 | 역할 |
| :--- | :--- | :---: | :--- |
| **SDK** | Flutter (stable) / Dart | `3.50.3` / `3.14.3` | 크로스플랫폼 클라이언트 (Strict Null-Safety) |
| **상태 관리** | `flutter_riverpod` | `^3.5.0` | `NotifierProvider<TripController, TripState>`, `appRouterProvider`, `apiKeyBoxProvider` |
| **라우팅** | `go_router` | `^18.2.1` | `StatefulShellRoute.indexedStack` 5탭 셸 + 루트 풀스크린 (`/trips`, `/patch-review`, `/share`) |
| **로컬 저장** | `shared_preferences` | `^2.5.6` | 활성 여행 · 아카이브 · 오프라인 큐 · 선택형 API 키(`planb_public_api_config_v1`) |
| **위치 / 네이티브** | Android `LocationManager` + `MethodChannel` | Native API 30+ | `kr.planb.plan_b_trip/location` 실제 GPS 측정 및 권한/타임아웃 처리 |
| **실시간 API / HTTP** | `http` + Open-Meteo · JMA · Nominatim · Overpass · (선택) `data.go.kr` / Kakao | `^1.7.0` | 무키 실시간 `KR`/`JP` 날씨·역지오코딩·주차/실내 POI & Google Maps 리스트 파싱 |
| **공유 코덱** | `archive` | `^4.8.3` | 읽기 전용 공유 스냅샷 `gzip` 압축/해제 (API 키 제외) |
| **딥링크** | `url_launcher` | `^6.3.3` | 카카오내비 · 티맵 · 네이버지도 · 구글 지도 · Yahoo! 카내비 · 애플 지도 URI 실행 |
| **국제화 / 유틸** | `intl` · `collection` | `^0.20.3` · `^1.19.1` | 한국어 날짜/시간 포맷 및 컬렉션 헬퍼 |
| **오프라인 에셋** | `assets/mood_tiles/*.png` | 32종 (`3.28 MB`) | `256×256` 여행 무드 타일 일러스트 번들 |
| **테스트 / 린트** | `flutter_test` · `integration_test` · `flutter_lints` | SDK · `^6.0.0` | 단위/위젯/통합 테스트 및 정적 분석 게이트 |
| **아이콘 도구** | Python (`tool/generate_app_icons.py`) | — | 브랜드 SVG 및 멀티 플랫폼 앱 아이콘 생성 |

> [!NOTE]
> PlanB KR은 **무서버(Serverless / Local-First)** 정책을 따르므로 별도의 백엔드 서버 프레임워크나 자체 REST API 엔드포인트는 포함하지 않습니다.

---

## 아키텍처

엄격한 계층 분리를 통해 UI·데이터·순수 도메인 로직을 분리합니다. (`lib/**` 전체에서 `dart:io` 임포트 0건, `lib/domain/**` 내 `package:flutter/` 임포트 0건, `package:material_ui/material_ui.dart` 임포트 0건)

### 라우팅 & 상태 관리 구조

- **`appRouterProvider` (`lib/router/app_router.dart`):** Riverpod 스코프가 관리·해제(`ref.onDispose(router.dispose)`)하며 `createAppRouter()`마다 고유 `rootNavigatorKey`를 생성합니다.
- **5탭 `StatefulShellRoute.indexedStack` (`PlanBShellScaffold`):** `일정`(`/`), `플랜B`(`/plan-b`), `예약·고정`(`/import`, `tooltip: '가져오기'`), `추억`(`/memories`), `공유·설정`(`/trip-hub`).
- **루트 풀스크린:** `/trips`(`TripsHubScreen`), `/patch-review`(`PatchReviewScreen`), `/share?data=...`(`SharedReadOnlyScreen`).
- **선택형 API 키 주입 (`ApiKeyBox`):** `trip_controller.dart` 기본값은 네트워크 I/O 0건을 유지하며, `lib/di/app_providers.dart`가 `SharedPrefsApiConfigStorage` + `ApiKeyBox` + `http.Client()` + `enableLiveKeylessWeather: true`를 연결합니다.

### 디자인 시스템 & 반응형 기준

| 항목 | 사양 |
| :--- | :--- |
| **Light 팔레트 (Travel Azure)** | Background `#F7F8FA` · Surface `#FFFFFF` · Border `#E6ECF2` · Primary `#2563EB` · LOCK `#FAFBFD` / `#475569` 레일 + Amber Seal `#FEF3C7` / `#B45309` |
| **Dark 팔레트 (Twilight)** | Background `#0F141F` · Surface `#171E2E` · Border `#253047` · Primary `#60A5FA` · Amber LOCK Rail `#FBBF24` |
| **Critical 컬러** | Crimson `#DC2626` (Light) / `#EF4444` (Dark) — `< 10분` 마감 초과·충돌 경고에만 제한 사용 |
| **타이포 / 터치 / 하단 탭** | 숫자 `FontFeature.tabularFigures()` · 주요 버튼 최소 높이 **`54dp`** · `NavigationBar` 높이 **`68dp`** |
| **반응형 브레이크포인트** | 폴더블 커버 `344dp @ 1.3x` (`/trips`, 4일차+ 가로 스크롤, 5탭 한 줄 유지) · 좁은 폭 `< 430dp` · 와이드/웹 최대 폭 **`760dp`** (`ResponsiveCenter`) |

### 디렉터리 구조

```text
android/app/src/main/
└── kotlin/kr/planb/plan_b_trip/MainActivity.kt   # MethodChannel("kr.planb.plan_b_trip/location")
assets/
├── brand/                # 다크/라이트 SVG 로고 & 앱 아이콘 원본
├── mood_tiles/           # 오프라인 내장 256×256 여행 무드 타일 PNG 32종 (3.28 MB)
└── screenshots/          # README 라이브 스크린샷 갤러리 (34종)
lib/
├── core/
│   ├── routes/           # GoRouter 경로 상수 (/trips 포함)
│   ├── state/            # TripController & TripState (showAllDays, apiConfig, savedPoolPlaces)
│   └── theme/            # AppColors, AppTokens, AppTheme (Light / Twilight Dark)
├── data/
│   ├── demo/             # DemoTripsData & JapanKyushuSeedData (PII-free 34곳)
│   ├── gmail/            # 2단계 예약 메일 파서
│   ├── google_maps/      # GoogleMapsListImportServiceImpl (buildPlanFromSelection)
│   ├── llm/              # 온디바이스 LLM JSON Patch 서비스 및 재시도
│   ├── location/         # PlatformLocationService & HybridKoreaAddressResolverService (Kakao 우선)
│   ├── navigation/       # KR/JP 6종 내비 앱 좌표·검색 딥링크 URI 빌더
│   ├── public_data/      # ApiKeyBox, KMA/Open-Meteo/JMA, TourAPI/Overpass, PublicParking/Overpass
│   ├── share/            # gzip 읽기 전용 스냅샷 코덱 (API 키 제외)
│   └── storage/          # SharedPreferences(활성/아카이브/큐/API 키)
├── di/                   # Riverpod 의존성 주입 프로바이더 (app_providers.dart)
├── domain/               # 순수 Dart 전용 계층 (Flutter 의존 금지)
│   ├── models/           # PublicApiConfig, TripPlan(savedPoolPlaces), TimelineEvent 등
│   ├── repositories/     # ApiConfigStorageService, GoogleMaps, 위치·주소, 파서 계약
│   ├── services/         # RegionCatalog(KR 7도시+JP), KoreaPoiDirectory(110종), AddressSmartParser, MoodTileCatalog
│   └── validators/       # PatchSchemaValidator & TimelinePatchValidator
├── router/               # appRouterProvider & 5탭 StatefulShellRoute + /trips
├── ui/
│   ├── import_lock/      # 탭 2: 대화형 구글 지도 34곳 선택 & 예약/LOCK 설정 (/import)
│   ├── memories/         # 탭 3: 여행 추억 & #태그 검색 아카이브 (/memories)
│   ├── patch_review/     # 루트 풀스크린: 패치 미리보기 & 마감 경고 (/patch-review)
│   ├── plan_b/           # 탭 1: 일정 플랜B 도우미 (/plan-b)
│   ├── settings/         # 탭 4: 공유·설정 & 공공데이터/카카오 API 카드 (/trip-hub)
│   ├── shared_view/      # 루트 풀스크린: 읽기 전용 스냅샷 (/share)
│   ├── sheets/           # 루트 모달: EventEditorSheet, SavedPool, Trigger, Parking 시트
│   ├── shell/            # PlanBShellScaffold (5탭 Material 3 NavigationBar)
│   ├── timeline/         # 탭 0: 전체/일차 타임라인 & 후보 장소 칩 (/)
│   ├── trips/            # 루트 풀스크린: 전체 여행 보관함 TripsHubScreen (/trips)
│   └── widgets/          # MoodTileImage, KR/JP 내비 엠블럼 & 선택 시트, 카드
└── main.dart             # 앱 진입점 (appRouterProvider & 아카이브/API 설정 초기화)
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

# 3. 앱 실행 (선택: --dart-define으로 공식 API 키 사전 주입 가능)
flutter run -d android     # Android 디바이스 / 에뮬레이터 (실제 GPS & 무키 라이브 API)
flutter run -d chrome      # Web (Chrome)
flutter run -d windows     # Windows 데스크톱

# 공식 data.go.kr / Kakao REST API 키를 빌드 시 주입할 경우 (선택)
flutter run -d android --dart-define=DATA_GO_KR_API_KEY=YOUR_KEY --dart-define=KAKAO_REST_API_KEY=YOUR_KEY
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

# 2. 전체 단위 · 위젯 · 회귀 · 셸 · CRUD · 스마트 주소 · 일본/구글 지도 · v7 테스트 (127/127)
flutter test

# 3. Android 에뮬레이터 통합 테스트 (v7 TripsHub · 34곳 선택기 · 전체 뷰 · 무키 KR Open-Meteo)
flutter drive --driver=test_driver/qa_emulator_driver.dart --target=integration_test/round9_v7_trips_kr_test.dart -d emulator-5554

# 4. 크로스플랫폼 빌드 확인
flutter build web
flutter build apk --debug
```

### QA 수렴 결과 요약 ([`qa_reports/SUMMARY.md`](./qa_reports/SUMMARY.md))

`Byc_device` (`emulator-5554`, Android 15 API 35)에서 **9라운드 전수 QA 루프**를 완료하여 **0건 수렴**을 확인했습니다. (`FlutterError=0`, `RenderFlex overflowed=0`, `Unable to load asset=0`, `SecurityException=0`, `FATAL EXCEPTION=0`, `ANR=0`)

| 라운드 | 발견 버그 | 정적 분석 / 테스트 | 빌드 / 에뮬레이터 드라이브 | 결과 |
| :---: | :---: | :---: | :---: | :---: |
| **Round 1** | 6건 (`R1-01`..`R1-06`: 로직 3 + UI/UX 3) | `analyze` 0 · `test` 70/70 | `web` OK · `drive` PASS | 수정 및 검증 완료 |
| **Round 2** | **0건** | `analyze` 0 · `test` 70/70 | `web` OK · `drive` PASS | **CONVERGED** |
| **Round 3 (디자인 개편 후)** | **0건** | `analyze` 0 · `test` 70/70 | `web` + `apk` OK · `drive` PASS | **CONVERGED** |
| **Round 4 (4탭 셸 도입 후)** | 1건 (`R4-01`: 모달 시트 하단 탭 노출) | — | `useRootNavigator: true` 적용 | 수정 적용 |
| **Round 5 (셸 수렴)** | **0건** | `analyze` 0 · `test` 75/75 | `web` + `apk` OK · `drive` PASS (16 v3 PNG) | **CONVERGED** |
| **Round 6 (v4 무드/CRUD/추억/5탭)** | 3건 (`R6-A`..`R6-C`) | `analyze` 0 · `test` 84/84 | `web` + `apk` OK · `drive` PASS (18 v4 PNG, `#오션뷰 17→5`) | **CONVERGED** |
| **Round 7 (v5 스마트 주소 & 실제 GPS)** | 1건 (`R7-A`: 열린 모달 다크 모드 배경) | `analyze` 0 · `test` 101/101 | `web` + `apk` OK · `drive` PASS (8 v5 PNG, 제주공항 GPS) | **CONVERGED** |
| **Round 8 (v6 JP & 구글 지도 리스트)** | 2건 (`R8-A` 바이오 파크 주차장 · `R8-B` 규슈 1일차 여유 `+30분`) | `analyze` 0 · `test` 115/115 | `web` + `apk` OK · `drive` PASS (8 v6 PNG, 라이브 34곳·후쿠오카 GPS) | **CONVERGED** |
| **Round 9 (v7 보관함·선택기·무키 KR API)** | **0건** | `analyze` 0 · `test` **127/127** | `web` + `apk` OK · `drive` PASS (8 v7 PNG, 제주 Open-Meteo `강수 100% \| 2°C`) | **CONVERGED** |

> SmartWatch / Wear OS는 Round 9 기준 모바일 전용 캠페인으로 `SKIPPED` 처리되었습니다. 상세 보고서는 [`qa_reports/TEST_REPORT_8.md`](./qa_reports/TEST_REPORT_8.md)에서 확인할 수 있습니다.

---

## 문제 해결 (Troubleshooting)

<details>
<summary><strong>Flutter 3.50.3에서 <code>material.dart</code> deprecation 안내가 표시되는 경우</strong></summary>

본 저장소는 [`AGENTS.md`](./AGENTS.md) 규칙에 따라 `package:material_ui/material_ui.dart`를 사용하지 않고 `package:flutter/material.dart`만 사용하며, 필요한 파일 상단에 `// ignore: deprecated_member_use`를 명시해 `flutter analyze --fatal-infos` 0건을 유지합니다. 임의로 임포트 패키지를 변경하지 마세요.

</details>

<details>
<summary><strong>Web에서 구글 지도 공유 리스트 라이브 fetch가 CORS로 차단되는 경우</strong></summary>

웹 브라우저 보안 정책(CORS)으로 외부 `maps.app.goo.gl` 직접 요청이 차단되면, 등록된 샘플 리스트(`nnkqYwTzZxi4S4616`)는 오프라인 시드 폴백으로 34곳을 즉시 로드합니다. Android/iOS/Windows 네이티브에서는 라이브 HTTP fetch가 정상 동작합니다.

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
- **구글 지도 공유 리스트 PII 차단:** EntityList JSON 파싱 시 작성자 정보/아바타/계정 ID 필드(`it[17]`)를 절대 읽거나 저장하지 않습니다.
- **API 키 로컬 격리:** 선택형 `data.go.kr` / `Kakao REST API` 키는 기기 로컬(`planb_public_api_config_v1`)에만 저장되며, 읽기 전용 공유 스냅샷 URL에는 절대 포함되지 않습니다.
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
