# Graph Escape — PHASE 8-EX PLAN

## Current Status

PHASE 0~8 — DONE

UI Redesign 1 — DONE

이번 작업:

PHASE 8-EX

PHASE 9 Build는 수행하지 않는다.

---

# Critical Rule

PHASE 8-EX를 한 번에 대규모 수정하지 않는다.

반드시 다음 순서로 진행한다.

EX-1

→ Validate

EX-2

→ Validate

EX-3

→ Validate

EX-4

→ Validate

EX-5

→ Validate

EX-6

→ Regression

---

# EX-1 — Pause / Stage Return

## 1.1 Analyze

현재:

- Main
- Input Map
- Restart
- Stage loading
- Stage Select transition

구조 확인.

---

## 1.2 Pause Menu

ESC:

Pause Toggle.

Menu:

RESUME

RESTART

STAGE SELECT

최소 UI만 구현한다.

현재 Theme 재사용.

---

## 1.3 Stage Select Return

모든 Stage에서:

Pause

→ Stage Select

가능.

현재 attempt는 종료.

Stage Progress는 유지.

---

## EX-1 Validation

확인:

- ESC open
- ESC close
- Resume
- Restart
- Stage Select
- MovingHazard pause
- Player pause
- parse
- Scene load

---

# EX-2 — Integration Core

## 2.1 Analyze Differentiation

현재 Differentiation Item의:

- Item acquisition
- Item storage
- Graph selection
- Formula transform
- Graph rebuild
- Death/R restoration

구조를 먼저 확인한다.

가능한 부분은 재사용한다.

---

## 2.2 Integration Math

지원 범위만 구현한다.

- constant
- polynomial power
- coefficient
- addition/subtraction
- sin
- cos
- exp

완전한 CAS/Symbolic Engine은 만들지 않는다.

---

## 2.3 Integration Item

Integration Item 획득 / 보유 / 사용 구현.

Differentiation Item과 비슷한 구조를 우선한다.

---

## 2.4 C Input

Integration Constant C 입력 UI.

C는 numeric constant.

잘못된 값:

적용 불가.

---

## 2.5 Preview

C 변경:

Integration Preview 갱신.

Apply:

실제 Graph 변경.

Cancel:

원래 Graph 유지.

---

## 2.6 Attempt Restoration

Integration

→ Death

→ Attempt start formula 복원.

Integration

→ R

→ 기존 Restart 규칙에 맞춰 복원.

기존 formula restoration 구조를 재사용한다.

---

## EX-2 Validation

테스트 식:

1. `x`
2. `2x`
3. `x^2`
4. `2x + 3`
5. `sin(x)`
6. `cos(x)`
7. `exp(x)`

확인:

- Transformation
- C
- Preview
- Apply
- Collision rebuild
- Death
- R
- unsupported expression

---

# EX-3 — Graph Domain

## 3.1 Data Structure

Graph마다 optional domain:

domain_min

domain_max

---

## 3.2 Editor

Domain 기능이 활성화된 Stage에서만 최소 UI 제공.

예:

X RANGE

[-3] to [4]

초기 Stage에서는 숨김.

---

## 3.3 Rendering

Line2D sampling:

Domain 적용.

---

## 3.4 Collision

Collision segment 생성:

동일 Domain 적용.

Preview / Line / Collision 범위는 반드시 일치.

---

## EX-3 Validation

확인:

- no domain = 기존 동작
- valid domain
- negative values
- min/max validation
- Preview
- Collision
- Graph edit
- Graph delete
- Restart

---

# EX-4 — Stage System Expansion

## 4.1 Stage Capacity

기존 Stage 데이터 시스템을 12 Stage까지 확장한다.

새 Stage Manager를 만들지 않는다.

---

## 4.2 Stage Select

Stage 1~12 지원.

기존 Grid 구조 확장.

Locked / Available / Cleared 유지.

UI polish는 하지 않는다.

---

## 4.3 Progress

Save / Unlock:

Stage 12까지 지원.

Stage 12 이후 unlock 금지.

---

## 4.4 Result

Stage 6~12 기존 Result 사용.

Stage 12:

Next Stage 없음.

---

## EX-4 Validation

확인:

Stage 1~12 selection

Progress

Save

Reload

Result

Stage 12 bounds

---

# EX-5 — Stage Creation

각 Stage를 순서대로 만든다.

한 Stage 완료 후 간단히 검증하고 다음 Stage로 진행한다.

---

## Stage 6

Theme:

abs / sqrt

필수:

- Coin
- Exit
- 함수 형태 활용

---

## Stage 7

Theme:

sin / cos

필수:

- wave path
- Coin placement
- horizontal-line shortcut 검토

---

## Stage 8

Theme:

Graph Domain

필수:

- domain 활용 필요
- multiple graph connection

---

## Stage 9

Theme:

exp / Gaussian

Parser가 안전하게 지원하는 기능만 사용한다.

---

## Stage 10

Theme:

Integration Tutorial

Integration Item 제공.

C 조절 필요.

Hazard 최소화.

---

## Stage 11

Theme:

Integration + Hazard

C 선택과 Hazard 경로를 결합.

---

## Stage 12

Theme:

Final Mixed

후보:

- Multiple Graph
- Differentiation
- Integration
- Domain
- Hazard

복잡성을 과도하게 높이지 않는다.

---

# Stage Creation Rule

Codex가 코드만 보고 "재미있다"고 판단하지 않는다.

기술적으로 검증 가능한 항목만 자동 수정한다.

예:

- Exit 도달 불가
- Coin Collision 문제
- Hazard 오류
- Graph limit 설정 오류

난이도 / 재미:

사용자 직접 플레이 확인 목록으로 남긴다.

---

# EX-6 — Minimal Mechanic Communication

새 기능에 필요한 최소 안내만 추가.

후보:

- NEW MECHANIC label
- Integration Item 설명
- Domain 설명

기존 UI Theme 사용.

과도한 Tutorial 시스템 금지.

UI 2차 Redesign 금지.

---

# EX-7 — Regression QA

전체 Stage 1~12 확인.

## Navigation

Home

→ Stage Select

→ Stage

→ Pause

→ Stage Select

---

## Graph

- Add
- Edit
- Delete
- Preview
- Collision
- Domain

---

## Items

- Differentiation
- Integration

---

## State

- EDIT
- PLAY
- Death
- R
- Pause
- Restart

---

## Special

Differentiation

→ Death/R Restore

Integration

→ Death/R Restore

---

## Progress

- Lock
- Unlock
- Cleared
- Save
- Load
- Stage 12 bounds

---

# Final Automated Validation

최종:

- Godot 4.7.2 Headless
- GDScript parse
- Main load
- Home load
- Stage Select load
- Stage 1~12 data load
- Save path
- Result path
- Item scripts
- Graph Domain
- git diff
- git diff --check

---

# User Manual Test Report

작업 완료 후 Codex는 Stage별 사용자 테스트 목록을 제공한다.

특히:

Stage 6

Stage 7

Stage 8

Stage 9

Stage 10

Stage 11

Stage 12

각각:

- 목표
- 의도한 풀이
- 직접 확인할 것

을 간단하게 정리한다.

---

# Usage Control

프로젝트 전체를 단계마다 다시 읽지 않는다.

이미 확인한 구조를 재사용한다.

관련 파일만 우선 확인한다.

UI 디자인 개선 작업 금지.

기존 정상 시스템 리팩터링 금지.

---

# Stop Condition

다음이 완료되면 종료.

- EX-1 완료
- EX-2 완료
- EX-3 완료
- EX-4 완료
- EX-5 완료
- EX-6 완료
- EX-7 완료
- Headless validation 완료

PHASE 9 수행 금지.

UI 2차 Redesign 수행 금지.

---

# Final Report Format

PHASE 8-EX 완료

EX-1 Pause
- ...

EX-2 Integration
- ...

EX-3 Domain
- ...

EX-4 Stage Expansion
- ...

Stage 6
- ...

Stage 7
- ...

Stage 8
- ...

Stage 9
- ...

Stage 10
- ...

Stage 11
- ...

Stage 12
- ...

Regression
- ...

변경 파일
- ...

사용자 직접 확인
1. ...
2. ...

PHASE 9는 수행하지 않음.
UI 2차 Redesign은 수행하지 않음.