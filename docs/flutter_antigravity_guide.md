# Flutter 최신 개발 & Antigravity 활용·스킬 가이드

> **문서 네비게이션:** [통합 기획서](./planb_kr_prd.md) | [화면 설계서](./planb_kr_screen_design.md) | [기능 흐름 및 워크플로우](./planb_kr_workflow.md) | **Flutter & Antigravity 가이드 (현재)** | [AGENTS.md](../AGENTS.md)
>
> **전제:** Flutter 최신 안정 버전(stable) 기반 모바일 개발, 에이전트/IDE 워크플로우(Antigravity)에서 반복 품질을 높이기 위한 스킬·규칙 운용 안내.

---

## 1. 프로젝트 기본 규칙 (에이전트 컨텍스트에 고정)
* **SDK/언어:** Flutter 최신 stable 및 Dart null-safety 준수, `flutter analyze --fatal-infos` 경고 0건 유지.
* **아키텍처 경계:** UI 위젯에 비즈니스 로직·시간 계산·JSON 검증을 섞지 말고 `lib/domain`(Validator/Solver, 순수 Dart), `lib/data`(Parsers/Cache), `lib/ui`(Screens/Sheets)로 분리.
* **LLM 출력 신뢰성:** 모델 응답을 직접 `state`에 넣지 말고 반드시 스키마 검증기(`PatchSchemaValidator` + `TimelinePatchValidator`)를 거친 뒤 적용.
* **웹 호환성:** `lib/**` 내부에서 `dart:io` 직접 임포트 금지.
* **Material 패키지:** `package:material_ui/material_ui.dart` 금지, 항상 `package:flutter/material.dart` 사용.

> 전체 프로젝트 규칙 정본은 [AGENTS.md](../AGENTS.md)에 정의되어 있습니다.

---

## 2. 추천 스킬(Skills / Workflows) 구성
Antigravity 환경에서 아래 역할의 스킬·프롬프트 모듈을 분리해 두면 PlanB KR 개발 속도와 안정성이 올라갑니다. 본 저장소의 `.agents/skills/` 경로에 아래 5개 스킬이 구현되어 있습니다.

1. **Flutter Architecture & State Skill** ([`flutter-architecture-state`](../.agents/skills/flutter-architecture-state/SKILL.md)): Riverpod Notifier 패턴, GoRouter, 반응형/한 손 조작(`>=54dp`) 레이아웃 점검.
2. **Deterministic Patch & Schema Skill** ([`deterministic-patch-schema`](../.agents/skills/deterministic-patch-schema/SKILL.md)): `JSON Patch` 스키마 정의(`replace_event`, `shift_event`, `drop_event`, `attach_parking`), `is_locked` 불변식 및 연쇄 이동 시간 단위 테스트 생성.
3. **On-Device LLM & Fallback Skill** ([`on-device-llm-fallback`](../.agents/skills/on-device-llm-fallback/SKILL.md)): 1B~4B 양자화 모델 메모리/지연 체크, 구조화 출력 재시도 및 클라우드 폴백 규칙 작성.
4. **Parser & Fixture Skill** ([`parser-fixture`](../.agents/skills/parser-fixture/SKILL.md)): Gmail HTML 샘플 기반 2단계 정규식/LLM 파서 및 단위 테스트 픽스처 생성(개인정보 마스킹 포함).
5. **Deep Link & Offline Queue Skill** ([`deeplink-offline-queue`](../.agents/skills/deeplink-offline-queue/SKILL.md)): 카카오내비/티맵/네이버지도 딥링크 파라미터 검증, 오프라인 `pending_push` 재시도 큐·백오프 및 캘린더 루프 방지 메타데이터 구현.

---

## 3. 스킬·확장 설치 및 관리 방법 (일반 절차)
도구별 마켓플레이스/리포지토리 정책이나 업데이트 주기에 따라 세부 메뉴명이 달라질 수 있으므로, 아래 순서로 관리하는 것을 권장합니다.

1. **공식/내장 확인:** Antigravity 내 스킬/플러그인·워크플로우 패널 또는 설정에서 기본 제공 템플릿·레지스트리 연결 상태를 먼저 확인.
2. **저장소 기반 도입:** 신뢰할 수 있는 팀/커뮤니티 스킬 저장소를 클론하거나 지정 경로(`.agents/skills` 또는 프로젝트 규칙 디렉터리 등 환경이 지원하는 위치)에 추가.
3. **버전 고정 & 검증:** 외부 스킬을 그대로 쓰지 말고 **프로젝트의 `is_locked` 규칙·무서버 정책과 충돌하는 지침이 없는지 검토** 후 커밋.
4. **실행 루프:** `스킬 적용 → 코드/테스트 생성 → flutter analyze --fatal-infos & 단위 테스트 → diff 검토` 순서로만 반영.

---

## 4. 개발 착수 체크리스트
* [x] `planb_kr_prd.md`, `planb_kr_screen_design.md`, `planb_kr_workflow.md`, `flutter_antigravity_guide.md`를 `docs/` 폴더에 배치
* [x] `AGENTS.md` 및 `.agents/skills/` 5종 작성
* [ ] `Validator` 단위 테스트(Lock 보호, 연쇄 지연, 마감 초과)를 LLM 연동보다 먼저 통과
* [x] Gmail 테스트 픽스처는 실제 개인정보를 제거한 샘플 HTML로만 구성 ([`test/fixtures/gmail/`](../test/fixtures/gmail/))
