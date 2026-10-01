# Graph Escape — GOAL

## Current Status

PHASE 0 — DONE  
PHASE 1 — DONE  
PHASE 2 — DONE  
PHASE 3 — DONE  
PHASE 4 — DONE  
PHASE 5 — DONE  
PHASE 6 — DONE

현재 주요 흐름은 완성된 상태다.

Home

→ Stage Select

→ Stage 선택

→ EDIT

→ PLAY

→ Clear / Result

→ Next Stage 또는 Stage Select

또한 다음 기능이 구현되어 있다.

- Stage 1~5
- Stage Progress
- Locked / Unlocked / Cleared 상태
- Result
- Coin 결과
- Graph 사용량 결과
- recommended_graph_count
- Next Stage
- Stage Select 복귀
- 개발용 Stage UI 정리

---

# Current Goal

이번 개발 목표는 PHASE 7과 PHASE 8을 완료하는 것이다.

## PHASE 7

Stage 1~5의 게임 플레이 구조와 퍼즐 밸런스를 검토한다.

목적:

각 Stage가 의도한 수학 개념을 실제 플레이에서 사용하게 만드는 것.

새로운 Stage를 만들거나 기존 Stage를 전면 재설계하는 것이 아니다.

## PHASE 8

PHASE 0~7 작업으로 기존 정상 기능이 깨지지 않았는지 전체 Regression QA를 수행한다.

실제로 확인되는 기술적 오류만 최소 수정한다.

---

# PHASE 7 — Stage Balance

## Stage 1

학습 목표:

기본 그래프 / 상수함수

확인:

- 처음 플레이하는 사용자가 게임 규칙을 이해할 수 있는가
- 그래프 생성이 실제로 필요한가
- Coin과 Exit가 자연스러운가
- 지나치게 쉬운 우회가 존재하는가

---

## Stage 2

학습 목표:

기울기

확인:

- 기울기를 실제로 고려해야 하는가
- 수평선 하나가 지나치게 강력하지 않은가
- Coin 획득을 위해 적절한 기울기가 필요한가

---

## Stage 3

학습 목표:

다중 그래프

확인:

- 여러 그래프를 사용할 이유가 있는가
- 단일 그래프로 모든 Coin + Exit가 너무 쉽게 가능한가
- max_graph_count와 recommended_graph_count가 적절한가

---

## Stage 4

학습 목표:

이차함수

확인:

- 이차함수의 곡선 형태를 이용할 이유가 있는가
- 단순 직선만으로 퍼즐 목적을 모두 달성하기 어려운가
- 경사 시스템과 충돌하지 않는가

---

## Stage 5

학습 목표:

MovingHazard + Differentiation

확인:

- MovingHazard가 단순 장식이 아닌 실제 퍼즐 요소인가
- 미분 기능을 사용할 이유가 있는가
- Death 후 상태 복원이 정상인가
- R 후 상태 복원이 정상인가

---

# Balance Principle

Graph Escape에서는 Exit 도달만으로 최적 플레이가 되면 안 된다.

플레이어는 다음을 동시에 고려해야 한다.

- Exit 도달
- Coin 획득
- Graph 사용량
- Graph 경사
- Player Collision 크기
- Graph 사이 공간
- Stage별 수학 개념

쉬운 함수로 Exit만 도달할 수 있는 것은 허용할 수 있지만,
모든 Coin을 획득하거나 좋은 결과를 얻기 위해서는 Stage의 핵심 수학 개념을 활용하는 구조를 우선한다.

---

# Balance Modification Rule

Codex는 자동 분석만으로 플레이 재미를 확정하지 않는다.

명확한 기술적 문제는 수정할 수 있다.

예:

- Coin이 Collision 내부에 있음
- Exit 도달 불가능
- Hazard 경로 오류
- Stage 설정값 오류
- max_graph_count 오류
- recommended_graph_count 오류
- 명백한 우회 경로

주관적인 문제는 자동으로 대규모 수정하지 않는다.

예:

- 재미없어 보임
- 조금 쉬워 보임
- 더 어려우면 좋을 것 같음

이 경우 사용자 직접 플레이 확인 항목으로 보고한다.

---

# PHASE 8 — Regression QA

다음 전체 흐름을 확인한다.

## Navigation

Home

→ START

→ Stage Select

→ BACK

→ Stage Select

→ Stage 1~5

---

## Stage Progress

- Stage Lock
- Stage Unlock
- Cleared 표시
- Progress Save
- Progress Load
- Stage 5 이후 범위 초과 없음

---

## Gameplay State

- EDIT
- PLAY
- Death
- R Restart
- Clear

---

## Graph

- Add
- Edit
- Delete
- A/B/C reorder
- Preview
- Collision
- PLAY 시 Collision 활성
- EDIT 시 Collision 비활성

---

## Coin

- 획득
- Death reset
- R reset
- Result count

---

## MovingHazard

- PLAY에서 이동
- EDIT에서 정지
- Death 시 초기 위치
- R 시 초기 위치

---

## Stage 5

Differentiation 사용

→ Death

→ PLAY 시작 당시 수식 복원

Differentiation 사용

→ R

→ 원래 수식 복원

---

# Existing Feature Protection

다음은 명확한 오류가 발견되지 않는 이상 수정하지 않는다.

- Math Formula Parser
- Graph collision generation
- Player physics
- Slope algorithm
- MovingHazard algorithm
- Differentiation calculation
- Stage loading architecture
- Save architecture

---

# PHASE 8 Completion Condition

다음 조건을 만족하면 PHASE 8 완료로 본다.

- 프로젝트 Headless 로딩 성공
- GDScript parse error 없음
- 주요 Scene loading error 없음
- Stage 1~5 진입 가능
- Clear flow 정상
- Progress 정상
- Result 정상
- Death/R 정상
- Graph 정상
- Coin 정상
- MovingHazard 정상
- Stage 5 복원 정상
- 치명적인 회귀 오류 없음

PHASE 8 이후에는 새로운 핵심 시스템을 자동 구현하지 않는다.