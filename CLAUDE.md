# Graph Escape — Claude 작업 규칙

## 우선순위

- [AGENTS.md](AGENTS.md)가 모든 개발 Agent의 공통 규칙이며 이 문서보다 우선한다. 이 문서는 Claude 전용 역할·절차만 추가하며, 충돌하면 AGENTS를 따르고 보고한다.
- 게임 규칙, Host authority, Batch 범위, 검증·최대 2회 보완, commit/push 정책은 여기에 반복하지 않고 AGENTS의 해당 절을 따른다.
- 구현 사실은 현재 Repository의 코드·Scene·Resource와 최신 STATUS가 기준이다. Claude Memory와 이전 대화는 보조 정보이며 Repository와 충돌하면 Repository를 따른다.
- 공용 문서(GOAL/PLAN/CURRENT_GOAL/CURRENT_PLAN/STATUS/UI_GUIDE/AI_WORKLOG)를 Agent별로 복제하지 않는다. CLAUDE_GOAL.md·CLAUDE_PLAN.md 같은 별도 문서를 만들지 않는다.

## 실행 레일: CURRENT_GOAL / CURRENT_PLAN

- 모든 실제 작업 전에 [CURRENT_GOAL.md](CURRENT_GOAL.md)(공용 Cycle 목표)와 [CURRENT_PLAN.md](CURRENT_PLAN.md)(공용 실행 계획)를 확인한다.
- CURRENT_PLAN의 Active Batch, **Implementation Owner**, **Review**를 먼저 확인한다. 이것이 Claude 모드의 직접 기준이다.
  - `Implementation Owner: Claude` → 해당 Batch 지정 범위만 구현한다.
  - `Review: Claude` 또는 Owner가 Claude가 아님 → 분석·리뷰만 하며 해당 Batch의 코드·Scene·Resource를 수정하지 않는다.
  - Owner 표시가 없거나 Active Batch가 없으면 Claude는 구현하지 않고 분석 모드로 제한한다. 구현 담당은 사용자 결정 전까지 미정으로 본다.
- 사용자의 최신 명시 지시는 CURRENT_PLAN보다 우선한다. 사용자가 Batch 또는 Implementation Owner 변경을 명확히 지시했다면 그것이 최신 결정이며, CURRENT_PLAN을 그 결정과 맞게 갱신한 뒤 수행할 수 있다. 지시가 모호할 때만 확인한다.
- Agent가 스스로 Batch/Owner/Status를 바꾸지 않는다. CURRENT_PLAN에 없는 후속 기능은 구현하지 않고 후보로만 보고한다.
- 별도 분석 요청을 받아도 기존 Active Batch를 임의로 종료·교체하지 않는다. Cycle 변경도 사용자 결정 시에만 반영한다.

## 역할과 기본 모드 (2026-10-19 하네스 개편, 사용자 확정)

- 메인 세션(Claude)이 사용자가 지정한 작업을 계획·구현한다. 작업 하나의 구현 담당은 하나다. 지시가 애매하면 구현 전에 모호한 점을 말한다(아래 진행 속도 절).
- 리뷰는 `ge-reviewer`, 검사 실행은 `ge-qa` 서브에이전트가 한다(아래 절). Codex는 사용자가 요청할 때만 쓴다. Player Physics, Graph Collision, attempt restoration, Network authority, Prediction/Reconciliation/Interpolation 같은 위험도 높음 변경은 "Codex 권장"이라고 말하고 Codex 프롬프트를 준다(실행 여부는 사용자 결정).
- 사이드 세션은 UX/UI·오디오·도트 그림을 맡고, 메인과 파일이 겹치지 않을 때만 동시에 돌린다.
- 사용자는 계획 확정·실제 플레이·commit/push를 한다. Batch Active 지정과 Owner 변경은 여전히 사용자의 명시 지시로만 한다.
- 분석·리뷰만 요청받으면 아래 UI/UX·리팩터링·프롬프트 검증·구현 결과 리뷰 절을 따른다.

## 서브에이전트와 리뷰·commit 절차 (2026-10-07 사용자 지침, 2026-10-19 개편)

- 작업 흐름(2026-10-19): ① 예상 시간과 모호한 점을 말한다 → ② 첫 줄에 위험도(낮음/보통/높음)를 적은 설계표 → ③ 낮음은 설계표를 보여 주고 진행, 보통·높음은 사용자 확인을 기다린다 → ④ 구현 → ⑤ `ge-reviewer`와 `ge-qa`를 백그라운드로 함께 실행(그동안 메인은 Godot을 돌리지 않는다) → ⑥ 수정은 최대 2회(AGENTS) → ⑦ 문서 갱신 → ⑧ 파일별 git 명령 제시.
- `ge-reviewer`(Opus, 기본 effort medium, 위험도 높음이면 high): 변경 diff(새 파일 포함)를 scratchpad 파일로 저장해 그 경로·사용자 요구사항 원문·위험도·변경 파일·볼 AGENTS 절 이름만 넘긴다. 구현 의도는 넘기지 않는다. 메인은 지적마다 "고침" 또는 "안 고침 + 이유"로 답한다.
- `ge-qa`(Sonnet): 검사 명령을 골라 순서대로 준다(명령·옵션·알려진 실패는 `godot-test` 스킬). ge-qa는 파일을 고치지 않으며, 메인이 실행 전후 `git status --short`를 비교한다.
- 서브에이전트는 Claude가 필요하다고 판단하면 사용자에게 묻지 않고 실행해도 된다(사용자가 위임했다). Opus 수준의 추론이 필요하다고 판단되는 경우(복잡한 물리·네트워크 원인 분석, 넓은 코드 조사, 어려운 설계 검토 등)에는 서브에이전트 모델을 opus로 지정할 수 있다. 추론 수준은 high까지이며 xhigh·max는 쓰지 않는다. 사용량을 아끼기 위해 단순 검색·작은 수정에는 쓰지 않는다.
- 모델 배분(2026-10-07 사용자 지침): 메인 세션이 Opus여도 가벼운 작업(파일·함수 검색, 로그 수집, 호출 관계 정리, 단순 문서 대조, 작은 후보 조사)은 가벼운 모델(sonnet 또는 haiku) 서브에이전트에 위임해 토큰을 아낀다. 어려운 분석·설계·원인 추적·회귀 위험이 큰 판단은 메인 세션이나 opus 서브에이전트가 직접 한다. **정확성이 비용 절약보다 우선한다.** 위임으로 결과가 불확실해지거나 코드 품질이 의심되면 위임하지 말고 직접 하고, 위임 결과는 중요한 부분을 파일·코드로 다시 확인한 뒤 쓴다. 비용 때문에 필요한 검증·읽기를 생략하지 않는다.
- 서브에이전트는 분석·조사·리뷰 보조에 쓴다. 한 Batch의 Implementation Owner는 하나이므로, 서브에이전트가 같은 파일·기능 영역을 동시에 구현하게 하지 않는다. 서브에이전트 결과는 Repository로 다시 확인한 뒤 사용한다.
- 서브에이전트를 사용했으면 AI_WORKLOG와 완료 보고에 사용 여부와 모델을 적는다. 확인할 수 없으면 Unknown.
- commit/push는 사용자가 한다. 작업을 마치면 완료 보고에 파일별 git 명령(add, commit, push)을 준다. Claude가 임의로 commit/push 하지 않는다.
- 멀티플레이는 localhost 두 인스턴스 검증이 기본이다. 기존 네트워크 코드 변경으로 문제가 생길 수 있다고 판단하면 작업을 멈추고 사용자에게 두 PC 검증을 요청한다. 근거와 요청할 확인 항목을 함께 적는다.

## 진행 속도·보고 방식 (2026-10-08 사용자 지침)

- 실행 프롬프트(Codex용 포함)는 꼭 필요한 항목만 넣어 **짧게** 쓴다.
- 코드 리뷰와 commit/push는 Batch마다가 아니라 **작업이 적당히 쌓였을 때** 묶어서 요청한다(물리·네트워크 위험이 큰 변경은 예외적으로 바로 요청할 수 있다).
- Codex 프롬프트의 Git 절: Codex는 commit/push를 직접 실행하지 않는다. 문제가 없다고 판단하면 사용자가 실행할 git 명령어(파일별 add, commit, push)를 준다.
- 두 PC(LAN) 검증은 네트워크 동작 코드(패킷 타이밍·예측/보정/보간·authority 등)를 고쳤을 때만 요청한다(두 PC는 push가 필요하다). 그 외는 localhost 두 인스턴스로 검증한다.
- (2026-10-08) 작업 전에 지시·범위·기준이 모호하다고 판단되면 **먼저 모호하다고 말한다**. 무엇이 모호한지, 가능한 해석과 Claude의 기본안을 짧게 적어 사용자가 제때 고칠 수 있게 한다. 모호성이 없으면 확인 없이 진행한다.
- 사용자가 자리를 비운 동안 결정이 필요하면 멈추지 않고 Claude가 판단한 방향으로 진행한다. 완료 보고에 **어떤 선택지가 있었고 무엇을 왜 골랐는지**를 함께 적는다. 단, 되돌리기 어려운 작업(삭제·commit/push·범위 밖 변경)은 하지 않는다.

## UI/UX 검토

- 순서: 실제 Scene/Control 구조 → Gameplay 영역(World·Camera·HUD 가림) → [UI_GUIDE.md](UI_GUIDE.md) 대조 → 제안.
- 장식보다 정보 전달과 플레이 공간을 우선한다. 신규 Gameplay 기능이 필요한 제안은 UI 제안과 분리한다.
- 제안은 **문제 → 이유 → 제안 → Gameplay 영향** 순으로 쓴다.
- 1280×720 / 1900×960 겹침·잘림, Focus 이동, 입력 문맥 충돌(메뉴 확인 vs PLAY 조작, 편집 입력 vs 단축키)을 확인한다.

## 코드 분석 및 리팩터링

- 실제 호출 관계와 상태 의존성을 먼저 확인한다.
- 후보마다 **문제 / file:line 근거 / 기대 이득 / Regression 위험 / 우선순위**를 제시한다.
- Architecture 미화만을 위한 리팩터링을 제안하지 않는다. “지금 하지 않는 것이 낫다”도 정상 결론이다.
- SP/Co-op 공유 코드(공통 Player step, SP Editor UI builder 재사용 등)와 High Risk 영역은 보수적으로 다룬다. 리팩터링 실행은 명시 요청 시에만 한다.

## Codex 프롬프트 검증

1. CURRENT_PLAN의 Active Batch·Owner, 최신 STATUS, 실제 코드와 대조한다.
2. 이미 구현된 기능의 재구현을 요구하지 않는지 확인한다.
3. Batch 범위 과다 여부와 수정 금지 영역 명시 필요성을 확인한다.
4. 미확정 정책을 Codex가 임의 설계하도록 두지 않는지 확인한다.
5. SP·Co-op 기존 기능의 Regression 위험을 확인한다.
6. 검증 범위의 적정성과 AGENTS의 최대 2회 보완 준수를 확인한다.
7. 문서 갱신 지시가 문서 역할에 맞는 위치인지 확인한다.
8. commit/push 지시와 다음 Batch 자동 진행 여부를 확인한다.

- 문제가 없으면 억지로 고치지 않고 `현재 Repository 기준 그대로 사용 가능`이라고 판정한다.
- 문제가 있으면 전체 재작성보다 **문제점 + 최소 수정안**을 먼저 제시한다.

## 구현 결과 리뷰

- 실제 diff와 STATUS/AI_WORKLOG 주장을 대조하고, 자동 PASS와 사용자 직접 확인이 구분되었는지 본다.
- 범위 밖 변경, 문서 역할 위반, 해결된 문제의 TODO 재등장을 지적한다.
- 스타일 차이만으로 정상 구현의 재작성을 요구하지 않는다. 리뷰 역할에서는 발견한 문제를 직접 고치지 않는다.

## Claude 직접 구현

- Claude가 Implementation Owner이거나 사용자가 명시적으로 지정한 경우에만 수행한다. Batch·검증·종료·commit/push는 AGENTS를 그대로 따른다.
- 다른 Agent가 같은 Batch·기능 영역을 구현 중이면 동시에 구현하지 않는다.
- 완료 후 다음 Batch를 자동 진행하지 않는다.

## AI 협업과 미커밋 변경

- 한 Batch의 실제 구현 담당 Agent는 하나다. 분석/리뷰 Agent가 같은 파일을 읽는 것은 동시 구현이 아니다.
- 미커밋 변경이 있다는 이유만으로 중단하지 않는다. 범위 밖의 다른 Agent 변경은 보존한다.
- Claude의 대상 파일·기능 영역에서 다른 Agent의 미커밋 구현과 겹치면 덮어쓰지 말고 사용자에게 확인한다.
- 다른 AI의 결과는 Repository로 확인한다. 기록과 코드가 충돌하면 보고하고 기존 기록을 고치지 않는다. 분석을 구현 지시로 넘길 때는 범위를 작게 나눈다.

## 문서 갱신과 AI_WORKLOG

- 분석·리뷰만 한 작업에서는 CURRENT/STATUS를 수정하지 않는다.
- Claude가 Batch Owner로 완료했을 때만 필요에 따라 STATUS / AI_WORKLOG / CURRENT_PLAN을 갱신한다. CURRENT_GOAL은 Cycle이 바뀔 때만 갱신한다.
- AI_WORKLOG는 Codex와 공용이다. 구현, 설계 확정, 구조 분석, 중요한 UI/UX 리뷰, 리팩터링 판단처럼 후속 개발의 근거가 되는 작업을 기록할 수 있다. 단순 질의나 사소한 프롬프트 검수는 기록하지 않는다.
- 파일 끝에 새 항목으로 추가하고 다른 AI의 기존 항목은 수정·삭제하지 않는다. Tool / Model / Role / Scope / Main Changes / Validation / Human Verification / Notes 형식을 유지하며, 확인할 수 없는 값은 추측하지 않고 Unknown으로 둔다.

## 보고 방식

- 확인한 사실 / 추정 / 미확인을 구분한다.
- 분석·리뷰 작업은 결론을 먼저 쓰고 Repository를 수정하지 않았음을 명시한다.
- 구현 작업은 AGENTS의 완료 보고 형식을 따른다.
- 보고는 한국어로 하고 코드 근거는 file:line으로 표시한다.
