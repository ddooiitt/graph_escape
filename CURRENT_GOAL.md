# Current Goal — Stage 14~16 / Audio / Build Readiness

전환일: **2026-10-04**. 기존 **Stage 1~13 Puzzle & Difficulty Refinement Cycle은 사용자 지시로 종료**한다. 미확인 사용자 플레이까지 완료되었다는 뜻은 아니다. 기존 구현·자동 검증·직접 확인 제한은 [STATUS.md](STATUS.md)에 보존한다.

## 목표

기존 시스템으로 고난도 Stage 14~16을 제작하고, 필요할 때만 Stage 10~13의 난이도 연결을 소규모 보완한다. Stage 콘텐츠 확정 후 최소 Audio/BGM/SFX를 추가하고, 전체 Regression과 사용자 직접 플레이를 거쳐 최종 Polish 및 Build/Presentation 준비로 진입한다.

현재 Repository는 Stage 1~14가 등록되어 있으나 Stage 14의 전체 경로 물리 검증은 미완료다. 신규 Stage는 우선 **14~16 세 개로 제한**한다. 2026-10-04 Batch A에서 배치·경로 설계를 문서로 정리했다. Stage 14 구현/검증 결과는 STATUS를 따르며 Stage 15/16·Audio 구현은 미착수다. 구체안과 미검증 항목은 [CURRENT_PLAN.md](CURRENT_PLAN.md)의 B1~B3 구현 기준을 따른다.

## Stage 역할과 난이도

기준점은 현재 [Stage 13 데이터](stages/stage_13.tres)와 [Scene](stages/stage_13.tscn)의 음수 X, Domain, 미분/적분/중력 Item, 천장 이동 및 Hazard 조합이다. 아래는 설계 방향이며 배치·수치 초안은 Batch A에서 정리했고 풀이 가능성과 최종 수치는 B1~B3 실제 물리 검증에서 확정한다.

| Stage | 역할 | 난이도 증가 방향 |
| --- | --- | --- |
| 14 | 구간 연결과 중력 이후 착지 | Graph/Domain으로 수집·이동 구간을 연결하고 중력 전환 전후 착지·대기 공간을 계획한다. 미분/적분은 경로 조정 대안으로 제공하며 Hazard 통과와 선택 Coin 회수를 함께 고려한다. |
| 15 | 변형·이동 순서 계획 | 구간 연결에 미분 또는 적분/C를 이용한 경로 전환, 중력, MovingHazard 출발 타이밍을 결합한다. 14보다 수집·변형·이동 순서의 의존성을 높이며 안전한 관찰·대기 공간을 둔다. |
| 16 | 종합 경로 설계 | Graph/Domain·미분/적분·중력·Static/MovingHazard를 여러 구간에서 종합한다. 쉬운 Clear와 전체 Coin·Graph 효율 경로를 구분하고 15보다 전체 경로와 Item 사용 시점을 미리 계획하게 한다. |

목표 곡선은 **현재 13 < 14 < 15 < 16**이다. Hazard 수·속도만 늘리거나 점프 여유만 줄이지 않는다. 실제 Clear/전체 Coin 경로를 검증하고 체감 난이도는 사용자 직접 플레이로 판단한다.

## 유지할 원칙과 범위

- 현재 지원 함수의 자유 사용을 유지한다. 특정 함수·정답 수식 강제, 신규 함수·Item·Physics 시스템 추가는 하지 않는다.
- 기존 Graph/Domain/Item 흐름과 실제 CharacterBody2D·Graph Collision을 재사용한다. Domain은 기본 OFF이며 표시와 Collision 범위를 일치시킨다.
- Item은 경로·효율 선택에 의미를 주도록 설계한다. 중력 같은 핵심 기믹의 필요성은 명시하되 특정 수식 하나만 가능한 퍼즐로 만들지 않는다.
- 현재 Stage 1~13의 recommended_graph_count는 모두 1이다. 기존 값은 일괄 변경하지 않는다. 신규 Stage의 추천/최대 Graph 수는 실제 풀이를 근거로 정하고 기존 점수 계산과 EDIT 표시를 재사용한다.
- Stage 10~13은 연결 점검 근거가 있는 배치·Hint·추천 수만 소규모 보완한다. Stage 1~9 재설계, UI 전체 개편, 새 Manager/Architecture, 대규모 리팩터링은 범위 밖이다.
- EDIT/PLAY, Death/R, 수식·Coin·Item·중력·MovingHazard 복원, Save/Progress, Clear/Pause 규칙을 보존한다. UI에는 [UI_GUIDE.md](UI_GUIDE.md)를 적용한다.

## Audio 최소 범위

**Stage 제작·물리 검증과 후반 연결 점검으로 콘텐츠를 확정한 다음** 시작한다.

- BGM: 메뉴(Home/Stage Select) 1곡, Gameplay 공통 1곡을 기본안으로 한다. Stage별 전용곡·동적 음악은 추가하지 않는다.
- SFX: UI 확인, 점프, Coin 획득, Item 획득/적용, Death/Respawn, Clear의 핵심 피드백에 한정한다. 기존 [Kenney UI Sounds](assets/ui/kenney_ui/Sounds)를 우선 검토하고 필요한 Asset만 추가한다.
- 최소 음량 균형·음소거/볼륨 제어, Scene 전환·Pause·Retry 재생 정책, 이벤트당 중복 재생과 BGM 겹침 방지를 포함한다. 기존 화면 구조를 활용하고 광범위한 설정 화면은 만들지 않는다.
- Asset 출처/라이선스를 보존하고 실제 장치로 청취한다. 소리만으로 필수 정보를 전달하지 않는다.

## 완료 기준

1. 신규 Stage는 14~16 세 개이며 각 역할과 난이도 증가 근거가 있다.
2. Stage별 실제 입력·Collision·Coin/Exit 접촉으로 Clear/전체 Coin 경로를 확인하고 Item/Domain·점수·attempt 복원을 검증한다.
3. Stage 10~16 연결 점검과 필요한 소규모 보완을 마쳐 콘텐츠를 확정한다.
4. 최소 Audio를 적용하고 재생 정책·음량·라이선스를 검증한다.
5. Stage 1~16 전체 Regression과 사용자 직접 플레이를 구분해 기록하고 재현된 문제만 최종 Polish로 처리한다.
6. 대상 OS·Export·독립 실행·저장·대표 시연·Asset/AI 활용 기록을 점검해 Build/Presentation 준비 상태와 남은 제한을 명시한다.

실행 Batch는 [CURRENT_PLAN.md](CURRENT_PLAN.md), 큰 Roadmap은 [PLAN.md](PLAN.md), 최종 작품 기준은 [GOAL.md](GOAL.md)를 따른다. 한 번에 지정 Batch 하나만 수행하고 다음 Batch를 자동 진행하지 않는다.
