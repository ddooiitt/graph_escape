# Graph Escape — 개발 규칙

## 문서와 작업 시작

Godot **4.7.2 Stable**, GDScript 프로젝트다. 현재 Repository의 코드·Scene·Resource가 구현 사실의 Source of Truth다. 과거 문서와 충돌하면 구현을 우선하고 문서의 불일치를 보고한다.

작업 전 [GOAL.md](GOAL.md), [PLAN.md](PLAN.md), [STATUS.md](STATUS.md), [CURRENT_GOAL.md](CURRENT_GOAL.md), [CURRENT_PLAN.md](CURRENT_PLAN.md)를 읽고, 지정 범위의 코드·Scene을 확인한다. UI 작업에는 [UI_GUIDE.md](UI_GUIDE.md)를 적용한다.

| 문서 | 역할 |
| --- | --- |
| AGENTS.md | 장기 개발 규칙과 문서 진입점 |
| STATUS.md | 확인된 구현 상태·검증 결과·알려진 문제 |
| GOAL.md | 졸업작품의 최종 목표 |
| PLAN.md | 큰 개발 Roadmap |
| CURRENT_GOAL.md | 현재 개발 사이클 목표 |
| CURRENT_PLAN.md | 실행할 Batch와 완료 기준 |
| UI_GUIDE.md | 유지할 UI/UX 규칙 |
| [AI_WORKLOG.md](AI_WORKLOG.md) | 근거 있는 작업 단위 AI 활용 기록 |

[docs/archive/README.md](docs/archive/README.md)는 과거 문서의 분류표다. Archive 안의 명령·계획·완료 주장은 현재 작업 지침으로 사용하지 않는다. 기능별 GOAL/PLAN이나 지속형 PROMPT 문서를 추가하지 않는다.

## 범위와 변경 원칙

- 한 번에 사용자가 지정한 TASK 또는 Batch 하나만 수행한다. 별도로 명시한 문서 정리 등 요청은 그 요청의 범위를 따른다. 다음 Batch를 자동 진행하지 않는다.
- 정상 기능을 추측으로 교체하지 않는다. 관련 함수 재사용 → 기존 구조 최소 수정 → 작은 함수 추가 순서로 검토한다.
- 대규모 리팩터링, 파일 대량 변경, Scene Tree 재편, 새 Architecture/Manager, 요청하지 않은 기능·디자인 개편을 하지 않는다.
- Stage 배치와 퍼즐은 사용자가 해당 변경을 요청한 경우에만 수정한다. Stage별 임시 해결책보다 기존 공통 구조를 우선하되, 이를 이유로 범위를 확대하지 않는다.
- GDScript 변수 타입을 가능한 명시한다. 타입 추론 Warning이 Error가 되는 설정을 고려하고 Godot 4.7.2 API만 사용한다.
- 관련 파일부터 읽고 필요할 때만 검색을 넓힌다. 사용자 기존 변경을 되돌리지 않는다.
- commit/push는 사용자의 명시 요청이 있을 때만 수행한다.

## 지켜야 할 게임 규칙

- Graph는 `Line2D + StaticBody2D + CollisionShape2D/SegmentShape2D` 기반의 실제 물리 지형이다. 좌표 기반 가짜 Collision으로 대체하지 않는다. Domain의 표시 범위와 Collision 범위를 일치시킨다.
- Player는 실제 `CharacterBody2D` Collision과 경사를 사용한다. 45도 이하 이동/초과 미끄러짐을 보호한다. 시각 요소 회전과 Player CollisionShape 회전을 혼동하지 않는다.
- EDIT에서는 Player 조작·Graph Collision을 끄고 편집을 허용한다. PLAY에서는 조작·Collision을 켜고 일반 Graph 편집을 막는다. Item 변형은 기존 별도 사용 흐름을 유지한다.
- R은 Graph를 유지하되 attempt 시작 수식으로 복원하고 EDIT로 돌아간다. Coin·Item·중력·위험물 등 attempt 상태를 초기화한다.
- Death는 PLAY를 유지하며 Respawn한다. attempt 상태와 MovingHazard 시작 위치를 초기화하고 변형된 수식을 attempt 시작 값으로 복원한다.
- Parser, 미분/적분, 이동·점프·경사, Progress/Save, Clear/Pause는 지정 작업에 필요한 경우만 수정한다. 지원하지 않는 수식을 잘못 계산하는 것보다 명확히 실패 처리한다.

## 온라인 멀티플레이 장기 규칙

- 기존 Single Player Stage 1~16, 저장/진행도와 게임플레이에 회귀를 만들지 않는다. Online Co-op은 별도 모드로 개발한다.
- 공유 상태는 Host authority를 우선한다. Client 요청과 Host가 검증·확정한 상태를 구분하고 Client 요청을 확정 상태로 곧바로 신뢰하지 않는다.
- 네트워크 작업은 Transport → Lobby → Gameplay 순서로 진행하며 한 번에 지정 Batch 하나만 수행한다.
- 멀티 전용 게임 규칙·맵·Graph 공유·EDIT/PLAY 정책은 설계와 사용자 승인 후 구현한다. 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.
- 네트워크 편의를 위해 기존 Player Physics/Graph Collision을 좌표 기반 가짜 판정으로 대체하지 않는다.
- 멀티 관련 실패는 localhost / LAN / 인터넷 환경별로 재현하고 게임 로직 오류와 방화벽/NAT·연결 환경 문제를 구분해 기록한다. 제한 환경을 모두 우회하는 것을 목표로 삼지 않는다.

## 검증과 종료

1. 변경 파일과 `git diff`를 확인한다. untracked 문서는 별도로 내용과 링크를 검사한다.
2. `git diff --check`를 실행한다.
3. 코드/Scene 변경 시 가능한 Godot CLI로 관련 parse·Scene 로딩·기존 테스트를 수행한다. 문서만 변경하면 링크·경로·기술 내용 대조를 우선한다.
4. 오류는 지정 범위 안에서만 수정한다. 자동 수정/재검증은 최대 2회이며 이후에도 실패하면 남은 오류와 재현 방법을 보고한다.
5. 구현 확인, 실제 실행 성공, 사용자 직접 확인 필요를 구분한다. 플레이 감각·Collision 체감·UI 배치·난이도를 CLI 성공만으로 보증하지 않는다.

범위 완료와 검증 결과 정리가 끝나면 종료한다. 보고에는 변경 파일, 완료 여부, 실행한 검증 및 성공/실패, 남은 오류, 사용자 직접 확인 항목을 간단히 적는다. 완료된 Batch의 사실은 STATUS, 작업 요약은 AI_WORKLOG에 반영하고 CURRENT 문서에는 다음에 실제로 남은 범위만 둔다.
