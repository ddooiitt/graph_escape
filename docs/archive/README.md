# 과거 문서 Archive — 현재 개발 지침 아님

보관일: 2026-10-01. 이 폴더의 문서는 당시 요청·계획·보고의 원문이다. 명령형 문장과 중단 조건을 현재 작업에 적용하지 않는다. 현재 진입점은 루트 [AGENTS.md](../../AGENTS.md)다.

기존 주요 Markdown은 총 **12개**였고 모두 루트에 있었으며 `.gitignore`로 Git 추적에서 제외되어 있었다. 원문 12개를 바이트 변경 없이 옮기고 SHA256 일치를 확인했다. 루트에서 계속 쓰는 AGENTS/GOAL/PLAN/STATUS도 이전 판을 보관한 후 다시 작성했다. 보관된 AGENTS는 하위 디렉터리 작업 규칙으로 오인되지 않도록 `AGENTS.legacy.md`로 이름만 바꿨다. 영구 삭제한 문서는 없다.

## 분류 및 정보 흡수

분류: 1 현재 유효 / 2 일부 유효 / 3 구현에 반영 / 4 중복 / 5 현재 코드와 불일치 / 6 향후 참고 / 7 불필요. 여러 성격이 있는 문서는 주 분류와 보조 분류를 함께 적었다. 7만으로 판단해 삭제한 문서는 없다.

| 기존 문서 / 원문 | 분류 | 내용 검토 및 현재 코드와의 차이 | 흡수한 활성 문서 |
| --- | --- | --- | --- |
| [AGENTS.md](2026-10-01/AGENTS.legacy.md) | 2 (1, 5) | 최소 변경·물리·검증 규칙은 유효. Stage 1~5 중심 보호 목록과 PLAN TASK 전용 시작 절차는 현재 범위를 담지 못함 | AGENTS |
| [GOAL.md](2026-10-01/GOAL.md) | 5 (2, 4) | 최종 목표 대신 Stage 1~5 PHASE 7/8 QA 계획을 기록. 현재 13개 Stage와 충돌 | GOAL의 퍼즐 원칙, PLAN의 Refinement/Regression |
| [PLAN.md](2026-10-01/PLAN.md) | 5 (2, 4) | Stage 5를 마지막으로 처리하는 검증 범위, 단기 QA와 장기 Roadmap 혼합 | PLAN, CURRENT_PLAN의 검증 원칙 |
| [FIX_GOAL.md](2026-10-01/FIX_GOAL.md) | 3 (2, 4) | 공통 UI/Domain/함수 정책은 구현됨. 모든 Stage 퍼즐 품질 목표는 자동 완료로 판단 불가 | STATUS, UI_GUIDE, CURRENT_GOAL |
| [FIX_PLAN.md](2026-10-01/FIX_PLAN.md) | 3 (2, 4) | A/B 기반과 C의 일부 Coin/hint 조정 반영. 전체 직접 플레이 근거는 없음. Domain 교집합 적용은 제안이었고 실제 구현은 범위 밖 입력 거부 | STATUS, CURRENT_PLAN |
| [UI_GOAL.md](2026-10-01/UI_GOAL.md) | 3 (5, 6) | 시각 원칙은 유효. 적분/Pause/확장 Stage가 미래라는 설명은 오래됨 | UI_GUIDE |
| [UI_PLAN.md](2026-10-01/UI_PLAN.md) | 3 (4, 5) | Home/선택/편집/결과 UI 작업 목록은 구현에 반영. 향후 12 Stage 확장/적분 금지 등은 당시 한정 범위 | UI_GUIDE, PLAN |
| [EX_GOAL.md](2026-10-01/EX_GOAL.md) | 5 (3, 6) | 적분/Pause/Stage 6~12는 구현됨. Domain 후반 해금과 Stage 12 최종/13 금지는 현재 코드와 불일치 | STATUS, GOAL의 확장 한계 |
| [EX_PLAN.md](2026-10-01/EX_PLAN.md) | 5 (3, 4) | 초기 Stage Domain 숨김·12개 상한 계획은 폐기된 상태. Item Preview·attempt 복원 검증 원칙은 유효 | STATUS, AGENTS |
| [STATUS.md](2026-10-01/STATUS.md) | 5 (2, 6) | Home 완료 보고만 최신이고 이전 Next=Gravity Item은 현재 구현과 충돌. Known issues=None도 전체 무오류 근거가 아님 | STATUS 재작성, AI_WORKLOG의 근거 제한 |
| [PROMPT.md](2026-10-01/PROMPT.md) | 4 (3) | FIX A/B/C 지침 반복. 이미 반영된 구현을 다시 요청하게 만듦 | 유효 규칙은 AGENTS/STATUS/CURRENT에 흡수, 활성 Prompt 제거 |
| [HOME_DESIGN.md](2026-10-01/HOME_DESIGN.md) | 6 (1, 2) | Home의 상세 인수인계·당시 검증 보고. Home 노란 Focus를 모든 화면의 Mint Focus로 덮어쓰면 안 됨 | UI_GUIDE, AI_WORKLOG |

GLITCH 관련 문구는 조사한 Markdown에서 발견되지 않았다. 파일명만으로 완료를 판정하지 않고 현재 코드, Stage Resource, 테스트 내용, `cb8d554`/`174a5e1`/`4384be4`의 변경 근거를 사용했다.

Archive 원문 안의 상대 경로나 당시 로컬 환경·Prompt 표현은 역사적 텍스트로 보존했다. 현재 유효한 문서 링크는 이 분류표와 루트 문서의 링크를 사용한다. 기능별 GOAL/PLAN을 다시 활성화하지 않는다.

## 추가 보관

| 보관일 | 문서 | 내용 |
| --- | --- | --- |
| 2026-10-19 | [STATUS_2026-10-01_to_10-16.md](STATUS_2026-10-01_to_10-16.md) | 루트 STATUS의 2026-10-16 이전 날짜별 절과 초기 요약 절. 내용 변경 없이 옮김(하네스 1단계) |
| 2026-10-19 | [CURRENT_GOAL_2026-10-07.md](CURRENT_GOAL_2026-10-07.md) | 2026-10-07 기준 CURRENT_GOAL 전체(Multiplayer Cycle·멀티 모험 1월드 베타 목표). 내용 변경 없이 옮김(R1 소작업 1) |
| 2026-10-19 | [CURRENT_PLAN_2026-10-07_to_10-19.md](CURRENT_PLAN_2026-10-07_to_10-19.md) | 2026-10-07~10-19 CURRENT_PLAN 전체(멀티 모험 B0~B10·W2·W3, UI 개편, 난이도 D, 오디오, Batch Queue, 옛 Co-op 확인 목록·확정 경계). 내용 변경 없이 옮김(R1 소작업 1) |
| 2026-10-24 | [STATUS_2026-10-17_to_10-20.md](STATUS_2026-10-17_to_10-20.md) | 루트 STATUS의 10-17~10-20 절 중 사용자 피드백 T1·T2와 UI/UX 세션 게임 코드 목록을 뺀 나머지(자동 진행 R1~R5, UI 전면 개편, 10-17~10-19 구현). 내용 변경 없이 옮김(사용자 지시) |
| 2026-10-24 | [AI_WORKLOG_2026-09-26_to_10-16.md](AI_WORKLOG_2026-09-26_to_10-16.md) | 루트 AI_WORKLOG의 2026-09-26~10-16 항목 110개. 내용·순서 변경 없이 옮김(사용자 승인, Codex 의견 확인). "다음 기록 형식" 절은 루트에 남김 |
