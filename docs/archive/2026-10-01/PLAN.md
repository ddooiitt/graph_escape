# Graph Escape — PLAN

## Current Position

PHASE 0~6 — DONE

이번 실행 대상:

PHASE 7  
PHASE 8

PHASE 9 이후는 수행하지 않는다.

---

# Execution Rule

반드시 다음 순서로 진행한다.

PHASE 7 분석

→ 필요한 최소 수정

→ PHASE 7 검증

→ CHECKPOINT

→ PHASE 8 Regression QA

→ 확인된 오류만 최소 수정

→ Final Validation

---

# Usage Control

불필요한 Codex 사용량을 줄이기 위해:

- 프로젝트 전체를 처음부터 반복해서 분석하지 않는다.
- Stage 관련 파일부터 확인한다.
- PHASE 7에서 확인한 구조를 PHASE 8에서도 재사용한다.
- 정상 기능을 다시 작성하지 않는다.
- 대규모 리팩터링 금지.
- 코드 스타일 정리 목적의 수정 금지.
- 명확한 이유 없는 Scene Tree 변경 금지.

---

# PHASE 7 — Stage Balance

## TASK 7.1 — Stage 1

확인:

- 기본 Graph 사용 필요성
- 상수함수 학습 흐름
- Coin 위치
- Exit 위치
- 단순 우회

명확한 문제만 최소 수정.

---

## TASK 7.2 — Stage 2

확인:

- 기울기 필요성
- 수평선 만능 해결 여부
- Coin 경로
- 추천 Graph 수

명확한 문제만 최소 수정.

---

## TASK 7.3 — Stage 3

확인:

- 다중 Graph 필요성
- 단일 Graph 우회
- max_graph_count
- recommended_graph_count

---

## TASK 7.4 — Stage 4

확인:

- 이차함수 활용 필요성
- 곡선 경로
- 경사
- Coin
- Exit

---

## TASK 7.5 — Stage 5

확인:

- MovingHazard 활용
- Differentiation 필요성
- Coin / Exit
- Death
- R
- Formula restoration

---

# PHASE 7 Rule

Stage 전체를 새로 만들지 않는다.

자동 분석으로 확신할 수 없는 난이도/재미 문제는 수정하지 않는다.

그 경우:

`사용자 직접 플레이 확인 필요`

로 보고한다.

---

# PHASE 7 CHECKPOINT

다음 형식으로 Stage별 결과를 정리한다.

Stage 1
- 변경 여부
- 발견 문제
- 수정 내용
- 사용자 확인 필요 항목

Stage 2
- ...

Stage 5
- ...

PHASE 7 검증 성공 후 PHASE 8로 진행한다.

---

# PHASE 8 — Regression QA

## TASK 8.1 — Navigation

확인:

Home

→ START

→ Stage Select

→ BACK

→ Stage Select

→ Stage

---

## TASK 8.2 — Stage Flow

확인:

Stage 선택

→ EDIT

→ PLAY

→ Exit

→ Result

→ Next Stage

→ Stage Select

---

## TASK 8.3 — Progress

확인:

- Stage 1 기본 상태
- Locked Stage
- Unlock
- Cleared
- Save
- Reload
- Stage 5 범위

---

## TASK 8.4 — Graph Regression

확인 가능한 범위:

- Add
- Edit
- Delete
- Reorder
- Preview
- Collision initialization
- EDIT/PLAY collision state

---

## TASK 8.5 — State Regression

확인:

- Death
- R
- Player reset
- Coin reset
- attempt reset
- Hazard reset

---

## TASK 8.6 — Stage 5 Regression

확인:

Differentiation
→ Death
→ Formula restoration

Differentiation
→ R
→ Formula restoration

---

## TASK 8.7 — Result Regression

확인:

- Coin count
- Total Coin
- Graph count
- Recommended Graph
- Next Stage
- Stage Select
- Stage 5 Next Stage 처리

---

# Regression Fix Rule

PHASE 8에서는 새로운 기능을 추가하지 않는다.

테스트에서 실제 오류가 발견된 경우에만 수정한다.

수정 범위는 해당 오류의 최소 범위로 제한한다.

하나의 오류를 해결하기 위해 전체 시스템을 다시 작성하지 않는다.

---

# Final Automated Validation

마지막에 한 번만 다음을 수행한다.

- Godot 4.7.2 Headless project load
- GDScript parse
- Main Scene load
- Home Scene load
- Stage Select Scene load
- Stage 1~5 load path
- Result UI load
- Save/Load path
- git diff
- 관련 없는 파일 수정 확인

---

# User Manual Test

Codex 자동 검증 후 사용자가 직접 Godot에서 다음을 확인해야 한다.

1. F5 → Home
2. START → Stage Select
3. Stage 1 시작
4. EDIT → PLAY
5. Coin 획득
6. Exit → Result
7. NEXT STAGE → Stage 2
8. STAGE SELECT 복귀
9. Locked Stage 선택 불가
10. Clear 후 Unlock
11. 재실행 후 Progress 유지
12. Death
13. R Restart
14. MovingHazard
15. Stage 5 Differentiation
16. Stage 5 Death 복원
17. Stage 5 R 복원

---

# STOP CONDITION

다음 조건에서 작업 종료.

- PHASE 7 완료
- PHASE 8 완료
- Headless 검증 완료
- 발견된 치명적 Regression 수정 완료
- 사용자 직접 확인 항목 정리 완료

PHASE 9 이후는 수행하지 않는다.

새로운 기능을 추가하지 않는다.