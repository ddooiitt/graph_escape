# Graph Escape — 개발 규칙

## 문서와 작업 시작

Godot **4.7.2 Stable**, GDScript 프로젝트다. 현재 Repository의 코드·Scene·Resource가 구현 사실의 Source of Truth다. 과거 문서와 충돌하면 구현을 우선하고 문서의 불일치를 보고한다.

작업 전 [GOAL.md](GOAL.md), [PLAN.md](PLAN.md), [STATUS.md](STATUS.md), [CURRENT_GOAL.md](CURRENT_GOAL.md), [CURRENT_PLAN.md](CURRENT_PLAN.md)를 읽고, 지정 범위의 코드·Scene을 확인한다. UI 작업에는 [UI_GUIDE.md](UI_GUIDE.md)를 적용한다.

| 문서 | 역할 |
| --- | --- |
| AGENTS.md | 모든 Agent의 공용 장기 개발 규칙과 문서 진입점 |
| [CLAUDE.md](CLAUDE.md) | Claude 전용 분석·리뷰·구현 보조 규칙이며 AGENTS가 우선 |
| STATUS.md | 확인된 구현 상태·검증 결과·알려진 문제 |
| GOAL.md | 졸업작품의 최종 목표 |
| PLAN.md | 큰 개발 Roadmap |
| CURRENT_GOAL.md | 모든 Agent가 공유하는 현재 Cycle 목표 |
| CURRENT_PLAN.md | 공용 실행 계획; Batch별 Status / Implementation Owner / Review와 완료 기준 |
| UI_GUIDE.md | 유지할 UI/UX 규칙 |
| [AI_WORKLOG.md](AI_WORKLOG.md) | 근거 있는 작업 단위 AI 활용 기록 |

사용자 승인으로 AI_WORKLOG의 과거 항목을 내용·순서 변경 없이 docs/archive에 보관하고 루트에 링크를 남기는 것은 기존 항목 수정·삭제 금지의 예외이며, 보관분은 관련 이력 조사나 논문 근거 확인 시에만 읽는다.

[docs/archive/README.md](docs/archive/README.md)는 과거 문서의 분류표다. Archive 안의 명령·계획·완료 주장은 현재 작업 지침으로 사용하지 않는다. 기능별·Agent별 GOAL/PLAN이나 별도 지속형 PROMPT 문서를 추가하지 않는다.

기존 Online Co-op 모드는 git 태그 `coop-legacy`에 보관했다(2026-10-11 B10). `online_transport.gd` 안에 남은 Co-op 처리 코드와 `coop_graph_rules.gd`는 쓰이지 않으며, 사용자가 멀티 퍼즐 모드 작업을 지정하기 전까지 조사·리뷰·리팩터링 대상으로 다루지 않는다(`coop_player.gd`·`coop_palette.gd`는 모험이 쓰는 공용 코드).

## 범위와 변경 원칙

- 한 번에 사용자가 지정한 TASK 또는 Batch 하나만 수행한다. 별도로 명시한 문서 정리 등 요청은 그 요청의 범위를 따른다. 다음 Batch를 자동 진행하지 않는다.
- 한 Batch의 실제 Implementation Owner는 하나만 둔다. 작업 전 CURRENT_PLAN의 Batch / Status / Implementation Owner / Review를 확인하며, 분석·리뷰는 동시 구현으로 취급하지 않는다.
- Agent가 스스로 Batch / Owner / Status를 바꾸지 않는다. 사용자의 최신 명시 Batch / Owner 변경 지시는 최신 결정으로 취급하고 공용 CURRENT_PLAN에 반영한다. 완료 상태 갱신도 사용자가 지정한 범위와 완료 기준에 근거한다.
- 분석/리뷰-only 작업은 Repository 변경 없이 보고로 종료할 수 있다. 이때 CURRENT/STATUS/AI_WORKLOG 갱신을 의무로 요구하지 않는다.
- 정상 기능을 추측으로 교체하지 않는다. 관련 함수 재사용 → 기존 구조 최소 수정 → 작은 함수 추가 순서로 검토한다.
- 대규모 리팩터링, 파일 대량 변경, Scene Tree 재편, 새 Architecture/Manager, 요청하지 않은 기능·디자인 개편을 하지 않는다.
- Stage 배치와 퍼즐은 사용자가 해당 변경을 요청한 경우에만 수정한다. Stage별 임시 해결책보다 기존 공통 구조를 우선하되, 이를 이유로 범위를 확대하지 않는다.
- GDScript 변수 타입을 가능한 명시한다. 타입 추론 Warning이 Error가 되는 설정을 고려하고 Godot 4.7.2 API만 사용한다.
- 관련 파일부터 읽고 필요할 때만 검색을 넓힌다. 사용자 기존 변경을 되돌리지 않는다.
- 범위 밖 미커밋 변경은 보존하며, 미커밋 변경이 있다는 이유만으로 중단하지 않는다. 대상 파일·기능 영역에서 다른 Agent의 구현과 겹칠 때만 덮어쓰지 말고 사용자에게 확인한다.
- commit/push는 사용자의 명시 요청이 있을 때, 또는 사용자가 켠 Claude 자동 진행 모드([CLAUDE.md](CLAUDE.md) "자동 진행 모드", 소작업 단위)일 때만 수행한다. force push·history 재작성은 하지 않는다.

## 지켜야 할 게임 규칙

- Graph는 `Line2D + StaticBody2D + CollisionShape2D/SegmentShape2D` 기반의 실제 물리 지형이다. 좌표 기반 가짜 Collision으로 대체하지 않는다. Domain의 표시 범위와 Collision 범위를 일치시킨다.
- Player는 실제 `CharacterBody2D` Collision과 경사를 사용한다. 45도 이하 이동/초과 미끄러짐을 보호한다. 시각 요소 회전과 Player CollisionShape 회전을 혼동하지 않는다.
- EDIT에서는 Player 조작·Graph Collision을 끄고 편집을 허용한다. PLAY에서는 조작·Collision을 켜고 일반 Graph 편집을 막는다. Item 변형은 기존 별도 사용 흐름을 유지한다.
- R은 Graph를 유지하되 attempt 시작 수식으로 복원하고 EDIT로 돌아간다. Coin·Item·중력·위험물 등 attempt 상태를 초기화한다.
- Death는 PLAY를 유지하며 Respawn한다. attempt 상태와 MovingHazard 시작 위치를 초기화하고 변형된 수식을 attempt 시작 값으로 복원한다.
- Parser, 미분/적분, 이동·점프·경사, Progress/Save, Clear/Pause는 지정 작업에 필요한 경우만 수정한다. 지원하지 않는 수식을 잘못 계산하는 것보다 명확히 실패 처리한다.

## 온라인 멀티플레이 장기 규칙

- 기존 Single Player Stage 1~16, 저장/진행도와 게임플레이에 회귀를 만들지 않는다. Online Co-op은 별도 모드로 개발한다.
- (2026-10-07 합의) Single Player는 **퍼즐 모드**(현 그래프 탈출 모드, 이름 변경 예정)로 계속 보존·보완하고, Online Co-op에는 **멀티 모험 모드**를 추가한다. 싱글 모험은 정발 후 목표이며 규칙은 미정이다. 새 모드의 확정·가정·미정은 [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md)를 근거로 CURRENT_PLAN이 관리하며, 새 모드의 입력은 별도 action으로 두어 퍼즐 모드 키 배치를 바꾸지 않는다. 기존 Co-op 맵·규칙은 새 모드 검증이 끝나기 전에 삭제하지 않는다.
- 공유 상태는 Host authority를 우선한다. Client 요청과 Host가 검증·확정한 상태를 구분하고 Client 요청을 확정 상태로 곧바로 신뢰하지 않는다.
- 네트워크 작업은 Transport → Lobby → Gameplay 순서로 진행하며 한 번에 지정 Batch 하나만 수행한다.
- 멀티 전용 게임 규칙·맵·Graph 공유·EDIT/PLAY 정책은 설계와 사용자 승인 후 구현한다. 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.
- 네트워크 편의를 위해 기존 Player Physics/Graph Collision을 좌표 기반 가짜 판정으로 대체하지 않는다.
- 멀티 관련 실패는 localhost / LAN / 인터넷 환경별로 재현하고 게임 로직 오류와 방화벽/NAT·연결 환경 문제를 구분해 기록한다. 제한 환경을 모두 우회하는 것을 목표로 삼지 않는다.
- (2026-10-07 사용자 지침) 멀티플레이 개발의 기본 검증은 **localhost(한 PC의 두 인스턴스)**로 한다. 기존 네트워크 코드(Transport 패킷·phase·Host authority·예측/보정/보간·session/load/transition 검사)를 바꾸면 문제가 생길 수 있다고 판단되는 변경은 Agent가 작업을 멈추고 사용자에게 알려 **두 PC(LAN) 검증을 요청**한다. 사용자가 확인하기 전에는 LAN/인터넷 동작을 검증했다고 쓰지 않는다. 네트워크 코드를 건드리지 않은 모험 규칙(Stage 데이터·편집점·UI 등)은 localhost 자동 검증으로 진행한다.
- (2026-10-19 사용자 지침) 리뷰는 구현 Agent와 다른 리뷰어가 한다(Claude 구현은 Claude 리뷰 서브에이전트, 사용자가 요청하면 Codex). commit/push는 사용자가 하거나 Claude 자동 진행 모드에서 Claude가 한다. 그 밖의 Agent는 임의로 commit/push 하지 않고, 작업을 마치면 사용자가 실행할 파일별 git 명령을 준다.

## AI 실행 프롬프트 작성

- 사용자가 Claude Code 또는 Codex용 프롬프트를 요청하면 전체를 한 번에 복사할 수 있도록 단일 코드 블록으로 작성한다. 이미 문서에 있는 프로젝트 역사는 반복하지 않고 실행에 필요한 내용만 넣는다.
- 프롬프트에 대상 Agent, 해당 Agent에서 실제 사용할 모델, 추론 수준, 선택 이유를 짧게 적는다. Claude 모델명(Opus / Sonnet 등)과 Codex 모델명을 서로 혼용하지 않으며, 알 수 없는 모델 ID를 만들어내지 않는다.
- 일반 구현·리뷰는 해당 Agent의 기본 코딩 모델과 **Medium** 추론을 우선한다. 단순 검색·반복 작업에만 Low를 쓰고, 복잡하거나 회귀 위험이 큰 작업에만 High 이상을 고려한다. 토큰 사용을 아끼되 작업에 부족할 정도로 추론을 낮추지 않는다.
- 같은 장기 세션에서 모델 전환 시 전체 맥락 재처리 경고가 있다면 전환 이득이 분명하지 않은 한 현재 모델을 유지한다. 모델·추론을 선택한 이유는 한 문장으로 설명한다.
- 실행 프롬프트는 목표·완료 기준, 확인할 문서와 코드, 현재 Batch / Status / Implementation Owner / Review, 수정 허용·금지 범위, 검증, 기록, commit/push 여부, 완료 보고 순으로 필요한 항목만 포함한다. 리뷰-only는 읽기 전용임을 명시한다.
- 기본 형식:

  ```text
  대상 Agent: [Claude Code / Codex]
  모델 / 추론: [해당 Agent의 모델] / [Low·Medium·High 등]
  선택 이유: [작업 난이도와 토큰 사용을 고려한 한 문장]

  목표 및 완료 기준:
  [이번 작업의 결과]

  먼저 확인:
  [필요한 문서·코드와 현재 Batch / Status / Owner / Review]

  범위:
  [허용 변경] / [금지 범위]

  검증 및 기록:
  [기존 검증 절차와 기록 문서]

  Git:
  [commit/push 허용 여부]

  완료 보고:
  [변경 파일, 결과, 검증, 남은 이슈]
  ```

## 검증과 종료

1. 변경 파일과 `git diff`를 확인한다. untracked 문서는 별도로 내용과 링크를 검사한다.
2. `git diff --check`를 실행한다.
3. 코드/Scene 변경 시 가능한 Godot CLI로 관련 parse·Scene 로딩·테스트를 아래 선택적 회귀검사 정책에 따라 수행한다(실행 명령·Godot 하나만 돌리는 잠금 래퍼·알려진 실패: [.claude/skills/godot-test/SKILL.md](.claude/skills/godot-test/SKILL.md)). 문서만 변경하면 링크·경로·기술 내용 대조를 우선한다.
4. 오류는 지정 범위 안에서만 수정한다. 자동 수정/재검증은 최대 2회이며 이후에도 실패하면 남은 오류와 재현 방법을 보고한다.
5. 구현 확인, 실제 실행 성공, 사용자 직접 확인 필요를 구분한다. 플레이 감각·Collision 체감·UI 배치·난이도를 CLI 성공만으로 보증하지 않는다.

### 기본 정책: 선택적 회귀검사 (2026-10-14 사용자 지침)

1. 변경 파일과 호출 관계를 먼저 분석한다.
2. 직접 관련된 검사를 우선 실행한다. 같은 파일 안이라도 바뀐 함수·기능에 해당하는 검사만 고른다(예: 검사 스크립트의 단계 선택 옵션 `--only=...`).
3. 공통 시스템에 영향이 있다면 검사를 확장한다. 공통 함수를 변경한 경우 대표 맵 하나를 우선 검증한다. 검증하지 않은 다른 맵과 모드는 통과로 간주하지 않고 **미검증**으로 기록한다. 변경 영향이나 위험도가 높다면 필요한 검사를 추가한다.
4. 실패 시 원인을 분석하고 필요한 범위만 추가 검사한다.
5. 전체 회귀검사는 대규모 변경, 공통 핵심 시스템 수정, 출시·발표 전 등에 실행한다. 리뷰 쪽 검사(Claude의 검사 서브에이전트, 사용자가 요청한 Codex 리뷰)는 바뀐 코드에 대한 전체 회귀를 **변경당 1차 리뷰에서 한 번만** 실행하고, 수정 확인 리뷰에서는 수정된 부분의 검사만 실행한다. 단, 후속 수정이 새로운 공통 시스템에 영향을 주면 그 범위까지 검사를 확대한다.
6. 생략한 검사와 검증되지 않은 범위를 STATUS에 기록한다.

### 검증 대상: 버그성 문제와 코드 오류 (2026-10-19 사용자 지침)

실제 플레이(난이도·클리어 가능 여부·조작감)는 사용자가 직접 확인한다. Claude·Codex 자동 검증과 리뷰는 아래만 본다. 맵 전체를 입력으로 끝까지 깨는 새 경로 검사는 만들지 않는다(기존 검사는 바뀐 배치에 맞게 고치거나 정리).
- 힌트 예시 답(그래프)대로 했을 때 위험물·발판에 막히는 등 플레이에 지장이 있는지.
- 장애물·오브젝트가 이상하게 보이는지(맵 밖·HUD 위로 그려짐, 겹침, 잘못된 방향 등).
- 키 조작 오류(입력이 안 먹음, 다른 창·입력과 충돌).
- 모험 모드는 장치가 규칙대로 작동하는지.
- 코드 오류(parse·Scene 로딩·런타임 오류·저장 호환).

범위 완료와 검증 결과 정리가 끝나면 종료한다. 보고에는 변경 파일, 완료 여부, 실행한 검증 및 성공/실패, 남은 오류, 사용자 직접 확인 항목을 간단히 적는다. 구현 완료된 Batch의 사실은 STATUS, 의미 있는 작업 요약은 AI_WORKLOG에 반영하고 CURRENT 문서에는 다음에 실제로 남은 범위만 둔다. 문서 하네스 정리만으로 STATUS에 새 Gameplay 구현 완료 기록을 만들지 않는다.
