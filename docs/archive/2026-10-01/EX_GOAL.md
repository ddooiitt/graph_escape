# Graph Escape — PHASE 8-EX GOAL

## 1. Current Status

현재 다음 단계까지 완료된 상태다.

- PHASE 0~8 완료
- Home
- Stage Select
- Stage 1~5
- Stage Progress
- Locked / Unlocked / Cleared
- Result
- Next Stage
- Stage Select Return
- MovingHazard
- Differentiation Item
- UI 1차 Redesign
- Regression QA

현재 핵심 기능은 정상 작동하는 것으로 간주한다.

---

# 2. PHASE 8-EX 목표

PHASE 9 Build 전에 게임 콘텐츠와 퍼즐성을 확장한다.

이번 확장 목표:

1. 모든 Stage에서 Stage Select로 복귀 가능
2. 적분 아이템 추가
3. 적분 상수 C 사용자 입력
4. Graph Domain / 구간 제한 기능 추가
5. Stage 수를 5개에서 12개로 확장
6. Stage 6~12에 새로운 수학 개념과 기믹 적용
7. 기존 Progress / Result / Save 시스템을 Stage 12까지 확장
8. 전체 Stage 1~12 Regression QA

PHASE 8-EX 완료 후 UI 2차 개선을 진행한다.

PHASE 9 Build는 아직 수행하지 않는다.

---

# 3. UI Freeze Rule

현재 UI 디자인은 1차 Redesign 상태로 유지한다.

이번 작업에서는 UI를 다시 전면 개편하지 않는다.

새 기능 사용을 위해 반드시 필요한 UI만 최소 추가한다.

허용:

- Pause Menu
- Integration C Input
- Item Slot
- Graph Domain Input
- Stage 6~12 버튼
- 신규 Stage Mission 안내

금지:

- Home 디자인 재개편
- Stage Select 디자인 재개편
- Graph Editor 전체 재배치
- Result 디자인 재개편
- 새로운 색상 체계
- Theme 전면 수정

UI 2차 개선은 PHASE 8-EX 완료 이후 별도 작업으로 진행한다.

---

# 4. PHASE 8-EX1 — Pause / Stage Select Return

모든 Stage에서 ESC를 눌러 Pause Menu를 열 수 있게 한다.

기본 메뉴:

PAUSED

[ RESUME ]

[ RESTART ]

[ STAGE SELECT ]

기능:

RESUME
→ 현재 게임 계속

RESTART
→ 현재 Stage 초기 상태로 Restart

STAGE SELECT
→ 현재 attempt 종료
→ Stage Select 이동

ESC
→ Pause 열기 / 닫기

Pause 상태에서는:

- Player 정지
- MovingHazard 정지
- 게임 진행 정지

기존 R Restart 기능은 유지한다.

Pause 기능을 위해 Player / Hazard 코드를 대규모 수정하지 않는다.

Godot의 SceneTree paused 기능 등을 현재 프로젝트 구조에 맞게 최소한으로 사용한다.

---

# 5. PHASE 8-EX2 — Integration Item

기존 Differentiation Item과 유사한 방식의 Integration Item을 추가한다.

아이템은 획득 즉시 적용되지 않는다.

플레이어가 보유하고 있다가 필요할 때 사용한다.

기본 표시 예:

d/dx ×1

∫ ×1

---

# 6. Integration Flow

적분 아이템 사용 흐름:

Integration Item 획득

→ Item 보유

→ 사용

→ 적분 대상 Graph 선택

→ 적분 결과 계산

→ Integration Constant C 입력

→ Preview

→ Apply

예:

현재:

y = 2x

적분:

y = x^2 + C

사용자:

C = 3

최종:

y = x^2 + 3

---

# 7. Integration Constant C

적분 상수 C는 자동으로 결정하지 않는다.

사용자가 직접 입력한다.

첫 구현에서 C는 숫자 상수로 제한한다.

허용 예:

0

2

-3

4.5

C 입력은 기존 Math Formula 전체 표현식을 받는 방식이 아니라
단순 numeric constant 입력으로 구현한다.

목적:

적분 결과의 세로 위치를 퍼즐 요소로 사용한다.

---

# 8. Supported Integration Scope

졸업작품 범위를 고려하여 Symbolic Integration 전체 구현을 시도하지 않는다.

우선 다음 범위를 지원한다.

## Constant

a

→ ax + C

## Power

x

→ x^2 / 2 + C

x^2

→ x^3 / 3 + C

x^n

→ x^(n+1) / (n+1) + C

단 n = -1은 우선 지원하지 않아도 된다.

## Coefficient

2x

→ x^2 + C

3x^2

→ x^3 + C

## Addition / Subtraction

2x + 3

→ x^2 + 3x + C

## Trigonometric

sin(x)

→ -cos(x) + C

cos(x)

→ sin(x) + C

## Exponential

exp(x)

→ exp(x) + C

지원하지 않는 식은 잘못 계산하지 않는다.

다음과 같이 명확하게 처리한다.

"This formula cannot be integrated with the current item."

과도한 Symbolic Math Engine을 만들지 않는다.

---

# 9. Integration Preview

적분 적용 전 결과를 Preview한다.

C 값을 변경하면 Preview Graph가 즉시 업데이트되는 구조를 우선한다.

Apply 후 실제 Graph가 변경된다.

기존 Graph Collision 생성 구조를 그대로 재사용한다.

Integration Item이 별도의 가짜 발판을 생성해서는 안 된다.

---

# 10. Death / Restart Integration Rule

Differentiation과 동일하게 Integration으로 변경된 Graph도 attempt 상태에 포함된다.

PLAY 시작:

원래 Graph 저장

Integration 사용:

Graph 변형

Death:

PLAY 시작 당시 Graph로 복원

R:

기존 Restart 규칙에 따라 Graph 복원

Integration 때문에 기존:

`attempt_start_formulas`

등의 복원 구조가 있다면 최대한 재사용한다.

별도의 중복 복원 시스템을 만들지 않는다.

---

# 11. PHASE 8-EX3 — Graph Domain

후반 Stage에서 Graph의 사용 구간을 설정할 수 있게 한다.

예:

y = x^2

Domain:

x = -3 to 4

그래프와 Collision은 해당 x 구간에서만 생성된다.

---

# 12. Domain Rules

초기 Stage에서는 사용하지 않는다.

후반 Stage에서 해금한다.

Graph별로:

- domain_min
- domain_max

값을 가질 수 있다.

Domain이 설정되지 않은 경우 현재 기존 Graph 범위를 그대로 사용한다.

Domain은:

Preview
Line2D
Collision

모두 동일한 범위를 사용해야 한다.

시각적 Graph와 실제 Collision 범위가 달라지면 안 된다.

---

# 13. PHASE 8-EX4 — Stage Expansion

현재 Stage 1~5를 유지한다.

새로운 Stage 6~12를 추가한다.

총 Stage 수:

12

기존 Stage 1~5는 명확한 문제 없이는 다시 설계하지 않는다.

---

# 14. Stage 6

Theme:

Absolute Value / Square Root

핵심 함수:

abs(x)

sqrt(x)

목표:

새로운 Graph 형태를 이용한 이동.

Exit까지 단순 도달하는 것보다 Coin 획득에서 함수 형태 활용이 중요하도록 구성한다.

---

# 15. Stage 7

Theme:

Trigonometric Functions

핵심:

sin(x)

cos(x)

목표:

파동 형태 Graph를 이동 경로로 사용한다.

Coin을 파동 높낮이와 연관되게 배치한다.

단순 수평선만으로 모든 Coin과 Exit를 쉽게 해결할 수 없도록 한다.

---

# 16. Stage 8

Theme:

Graph Domain

Graph Domain 기능을 처음 소개한다.

목표:

짧은 Graph 여러 개를 연결하여 이동 경로를 설계한다.

기존 Stage 3의 Multiple Graph 개념을 확장한다.

---

# 17. Stage 9

Theme:

Exponential / Gaussian

핵심 후보:

exp(x)

e^(-x^2)

목표:

기존 직선/이차함수와 다른 형태의 Graph를 실제 발판으로 활용한다.

Gaussian 지원 여부는 현재 MathFormula parser를 먼저 확인하고
이미 지원 가능하거나 작은 범위 수정으로 가능한 경우에만 사용한다.

Parser 전체를 재작성하지 않는다.

---

# 18. Stage 10

Theme:

Integration Tutorial

Integration Item을 처음 본격적으로 사용한다.

목표:

적분 결과와 Integration Constant C가 Graph 위치를 바꾼다는 것을 이해하게 한다.

예시 구조:

y = 2x

Integration:

y = x^2 + C

Coin / Exit 높이에 맞춰 적절한 C 선택.

복잡한 Hazard는 최소화한다.

Stage 10은 Integration 자체 학습에 집중한다.

---

# 19. Stage 11

Theme:

Integration + MovingHazard

목표:

Integration Constant C와 Hazard를 동시에 고려한다.

예:

C가 너무 낮음
→ Hazard 경로와 겹침

C가 너무 높음
→ Coin 획득 어려움

적절한 C
→ Coin + Exit 가능

Integration을 실제 퍼즐 선택으로 사용한다.

---

# 20. Stage 12

Theme:

Final Mixed Puzzle

최종 Stage.

다음 시스템 중 적절한 조합을 사용한다.

- Multiple Graphs
- MovingHazard
- Differentiation
- Integration
- Graph Domain
- Coin
- Slope

모든 기능을 무조건 사용하게 만들지는 않는다.

플레이어에게 선택을 준다.

예:

- Differentiation Item ×1
- Integration Item ×1

어느 Graph에 어떤 변형을 사용할지 결정하게 한다.

목표:

현재까지 배운 시스템을 조합하여 해결하는 최종 퍼즐.

---

# 21. Stage Difficulty Flow

전체 Stage 흐름:

Stage 1
Basic Graph

Stage 2
Slope

Stage 3
Multiple Graphs

Stage 4
Quadratic

Stage 5
Differentiation + Hazard

Stage 6
abs / sqrt

Stage 7
sin / cos

Stage 8
Domain

Stage 9
Exponential / Gaussian

Stage 10
Integration

Stage 11
Integration + Hazard

Stage 12
Final Mixed Puzzle

---

# 22. Stage Progress Extension

기존 Stage Progress 시스템을 그대로 확장한다.

Stage 1부터 순차적으로 해금.

Stage N Clear:

Stage N+1 Unlock.

Stage 12가 마지막이다.

Stage 12 Clear 후 Stage 13을 만들지 않는다.

Stage Select:

Stage 1~12 표시.

기존 Cleared / Locked / Available 상태 유지.

---

# 23. Result Extension

Stage 6~12도 기존 Result 시스템 사용.

표시:

Coins

Graphs Used

Recommended

Next Stage

Stage Select

Stage 12:

Next Stage 없음.

---

# 24. Mission Intro

새로운 개념이 처음 등장하는 Stage에는 매우 간단한 Mission / New Mechanic 안내를 허용한다.

예:

STAGE 10

INTEGRATION

NEW

∫ Integration Item

C changes the vertical position of the integrated graph.

과도한 Tutorial 시스템은 만들지 않는다.

---

# 25. Item UI

현재 Differentiation Item UI를 확장할 수 있는 구조로 정리한다.

예:

ITEMS

d/dx  ×1

∫     ×1

이번 Phase에서는 기능 사용에 필요한 정도만 구현한다.

UI 디자인 마무리는 이후 UI 2차 개선에서 진행한다.

---

# 26. Existing System Protection

다음은 명확한 필요가 없는 한 대규모 수정하지 않는다.

- Player Physics
- Slope System
- Coin
- Exit
- MathFormula Parser
- Graph Collision Architecture
- MovingHazard Internal Algorithm
- Stage Progress Architecture
- Result Architecture
- Save Architecture
- UI Theme

---

# 27. Completion Condition

PHASE 8-EX 완료 조건:

- ESC Pause 정상
- Stage Select 복귀 정상
- Restart 정상
- Integration Item 정상
- C 직접 입력 정상
- Integration Preview 정상
- Integration Apply 정상
- Death Integration 복원 정상
- R Integration 복원 정상
- Graph Domain 정상
- Preview/Collision Domain 일치
- Stage 6~12 존재
- Stage 1~12 선택 가능
- Progress Stage 12까지 정상
- Result Stage 12까지 정상
- Stage 12 Next Stage 없음
- 전체 Headless Parse 성공
- Stage 1~12 주요 Regression 이상 없음

PHASE 9는 수행하지 않는다.