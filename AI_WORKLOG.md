# Graph Escape — AI 활용 및 주요 작업 기록

대화나 Prompt 전문을 누적하지 않고 작업 단위로 기록한다. Git commit은 변경 사실의 근거이며, 그것만으로 AI 사용 도구·모델·검증 통과를 확정하지 않는다. 확인할 수 없는 정보는 Unknown으로 남긴다.

## 2026-09-26 — Gameplay 시스템 및 UI 확장

- Tool: Unknown (Git history만으로 AI 사용 여부/도구 확인 불가)
- Model: Unknown
- Role: 구현 이력 요약; AI의 구체적 역할은 미기록
- Scope: commit `cb8d554`, Gameplay/UI와 Stage 확장.
- Main Changes: Home/Stage Select/Progress, 적분, Stage 6~13 Resource/Scene, 관련 테스트가 해당 commit에 포함됨.
- Validation: commit의 파일 변경과 현재 구현 대조. 당시 테스트 실행 결과는 확인 불가.
- Human Verification: 실제 퍼즐 풀이 및 조작 감각의 당시 확인 여부는 미기록.
- Notes: 과거 EX 문서의 마지막 Stage 12 주장을 현재 상태로 인용하지 않음.

## 2026-09-27 — Stage 13 UI와 Gameplay 개선

- Tool: Unknown (과거 Home 문서는 Codex 작업 맥락을 갖지만 commit 전체의 도구 귀속은 확정하지 않음)
- Model: Unknown
- Role: UI/구현/테스트 이력 정리; 개인별·AI별 기여 분리는 확인 불가
- Scope: commit `174a5e1`, Home 및 Stage 13 관련 UI/Gameplay.
- Main Changes: 현재 Home Theme/그래프 장식과 Stage 13 UI/World 시각 코드, 관련 검증 파일이 포함됨.
- Validation: Git 변경 목록과 현재 파일 확인. Archive의 HOME_DESIGN은 당시 parse·렌더 검토 성공을 보고하나, 이를 이번 재실행 결과로 취급하지 않음.
- Human Verification: 당시 문서에는 모니터 가독성·마우스/키보드·창 크기 직접 확인이 남아 있음.
- Notes: 세부 작업 시각은 확인할 수 없어 commit 날짜로 묶음.

## 2026-10-01 — UI / Domain / Item / Navigation 수정

- Tool: Unknown
- Model: Unknown
- Role: 구현·디버깅·테스트 변경 이력 요약; AI 귀속은 미확인
- Scope: commit `4384be4`.
- Main Changes: Stage 1~12 공통 UI/Entity visual, Domain 기본 OFF와 Edit Preview 분리, 함수 제한의 추천 정보화, Stage 7 Coin 조정, Stage 8/10/11/12 hint 수정, Clear/Pause/BACK Focus, Stage 5/12 미분 Apply 후 재개 코드 및 회귀 테스트.
- Validation: commit diff와 현재 코드 대조. 당시 전체 테스트 성공은 추정하지 않음. 이번에 다시 실행한 검사 결과는 아래 문서 정리 기록 및 STATUS에 있음.
- Human Verification: 실제 Stage 경로·난이도·화면·중력 이동 체감은 별도 확인 필요.
- Notes: 적분/방향 Item은 이미 있는 기능이며 다음 개발 TODO로 되돌리지 않음.

## 2026-10-01 — 프로젝트 문서 체계 정리

- Tool: OpenAI Codex
- Model: Unknown (현재 실행 모델의 정확한 식별자는 기록하지 않음)
- Role: Repository 분석, 문서화, 기존 테스트 실행
- Scope: 기존 Markdown 12개, 관련 코드/Scene/Resource 및 Git history 읽기. 게임 구현 변경 없음.
- Main Changes: 활성 문서 8개로 역할 분리, 기존 원문 12개 Archive 보존·분류, 문서 Git 제외 규칙 제거, 다음 사이클을 직접 플레이 검증과 재현 문제 처리로 제안.
- Validation: Archive 이동 전후 SHA256 일치. Godot 4.7.2 editor headless exit 0/parse 오류 없음; UI validation, current fix phase 6, Stage 5/12 item-resume 검사 PASS. Markdown 경로/링크, 문서 중복, git diff 및 diff --check 검사.
- Human Verification: 플레이와 실제 UI 렌더는 수행하지 않음. 구체적 목록은 [STATUS.md](STATUS.md).
- Notes: 인증서 읽기 및 editor settings 저장 권한 ERROR는 게임 assertion/parse 결과와 별도 기록. commit/push 하지 않음. 과거 모델명을 추측하지 않음. Batch 추천은 사용자 역할 기준과 OpenAI 공식 모델 선택 안내를 참고한 권고임.

## 다음 기록 형식

`YYYY-MM-DD — 작업 제목` 아래 Tool, Model, Role, Scope, Main Changes, Validation, Human Verification, Notes를 적는다. 모델을 모르면 Unknown, 테스트를 실행하지 않았으면 미실행이라고 명시한다. 상세 현재 상태를 반복 복사하지 말고 STATUS를 연결한다.
