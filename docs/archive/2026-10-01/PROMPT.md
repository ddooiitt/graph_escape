# Graph Escape - Codex Execution Prompt

Godot 4.7.2 Stable / GDScript 기반 Graph Escape의 다음 작업을 진행한다.

이번 작업 Source of Truth:

- FIX_GOAL.md
- FIX_PLAN.md
- PROMPT.md

이번 범위는 세 Batch다.

A. Stage 1~12 UI / Visual / Item UX  
B. 지원 함수 자유 사용 + 선택형 Graph Domain  
C. Stage 1~12 Puzzle 유도 구조 조정

---

# 시작

먼저:

- git status
- current branch

를 확인한다.

그 다음 FIX_GOAL.md와 FIX_PLAN.md를 읽는다.

Repository 전체를 처음부터 다시 분석하지 마라.

이번 문제와 직접 관련된 파일만 조사한다.

---

# 공통 규칙

- 기존 정상 기능 유지
- 관련 없는 리팩터링 금지
- Godot 4.7.2 기준
- GDScript 타입 명시
- 사용자 기존 변경사항 revert 금지
- 임의 commit / push 금지
- Graph Physics 구조 유지
- Player Physics 수정 금지
- symbolic derivative / integration engine 전면 재작성 금지
- UI 변경 때문에 Stage Gameplay Data를 불필요하게 변경하지 않음

---

# Batch A - UI / Visual / Item UX

현재 Stage 1~12는 Stage 13에 비해 UI 적용이 불완전하다.

Stage 13을 기준으로 Stage 1~12 UI를 개선한다.

먼저 Stage 13과 Stage 1~12 UI 구조 차이만 짧게 조사한다.

다음 영역을 통일한다.

- Top HUD
- Right Context
- Graph Context
- Formula Help
- Gameplay Status
- Gameplay Help
- Bottom Workspace
- Formula Editor
- Inventory
- Pause UI
- Clear UI

12개 Stage에 동일 Script를 무조건 복붙하지 마라.

기존 공통 UI / graph_editor / Theme 구조를 우선 활용한다.

---

## Kenney Asset

현재 Repository의 실제 Asset을 확인한다.

UI:

assets/ui/kenney_ui/

World:

assets/world/kenney_abstract_platformer/

Stage 13에서 실제 사용 중인 Asset을 기준으로 Stage 1~12에도 적용한다.

대상:

- Coin
- Exit
- Hazard
- Moving Hazard
- Differentiation Item
- Integration Item
- Gravity Item
- Inventory Icon
- UI Button / Panel

Graph 자체는 Sprite Platform으로 변경하지 마라.

Graph는 Line / Color / Label 유지.

World Visual만 변경하고 Collision / Physics는 그대로 유지한다.

---

## Item 사용 UI

현재 Item 사용 UI가 Map을 가리는 부분을 찾는다.

미분 / 적분은 큰 중앙 Modal을 사용하지 않는다.

Bottom Workspace를 사용한다.

Map에서 Transform Preview Graph가 보여야 한다.

Preview에서는:

- 실제 Formula 변경 금지
- Collision 변경 금지
- Item 소비 금지

Gravity는 기존 Map Direction Overlay 방식을 유지한다.

Top / Right / Bottom UI를 덮지 않는다.

---

## Clear UI

기존 Clear 기능과 Result Data는 유지한다.

Stage 13 / Stage Select 디자인 시스템에 맞춰 Visual / Layout만 개선한다.

새 결과 기능을 임의로 추가하지 않는다.

---

## Delete

Graph 삭제 버튼 표시:

X → DEL

Signal / Delete Logic 변경 금지.

---

Batch A 완료 후 관련 UI 테스트만 수행하고 Batch B로 넘어간다.

---

# Batch B - Function Policy / Domain

현재 Stage별 Function restriction 때문에 사용자가 Stage마다 정해진 함수만 입력하는 느낌이 강하다.

Graph Escape는 자유로운 Graph 설계가 핵심이다.

현재 MathFormula Parser가 정상 지원하는 일반 함수는 Stage 1~12에서 기본적으로 사용할 수 있게 한다.

예:

- polynomial
- sin
- cos
- tan
- sqrt
- abs
- exp
- log
- pi
- e

실제 Parser가 지원하지 않는 Formula를 억지로 활성화하지 않는다.

---

## 기존 Restriction

실제 코드에서 다음과 유사한 구조를 찾아라.

- allowed_functions
- allowed_operators
- StageData restriction
- validation

가능하면 기존 데이터를 삭제하지 말고:

강제 제한 → 추천 / Hint

용도로 바꾼다.

대규모 StageData migration은 하지 않는다.

---

# Graph Domain

각 Graph에 선택형 Domain을 추가한다.

기본:

Domain OFF

UI:

[ ] 구간 설정

OFF:
- 기존처럼 전체 Stage Graph Range
- Domain 입력 숨김 / 비활성

ON:
- Min X
- Max X

입력 가능

예:

x = -5 ~ 8

Graph별 독립 설정이다.

---

## Domain validation

Domain ON:

min_x < max_x

필수.

Invalid:

- Apply 차단
- 실제 Graph 유지
- Item 소비 없음

적절한 오류 표시.

---

## Preview

EDIT Preview에도 Domain을 적용한다.

Checkbox / Min / Max 변경 시 Preview 즉시 갱신한다.

실제 Graph / Collision은 Apply 전까지 수정하지 않는다.

---

## Apply

Apply 시:

- Formula 저장
- Domain 저장
- Line rebuild
- Collision rebuild

Domain 밖에는 SegmentShape2D Collision을 생성하지 않는다.

Line과 Collision 범위가 반드시 일치해야 한다.

---

## Cancel

기존 Formula / Domain 모두 유지.

---

## Edit

기존 Domain Graph를 Edit하면:

- Checkbox 상태
- Min
- Max

를 복원한다.

---

## 기존 Graph

Domain Data가 없는 기존 Scene / Graph는:

Domain OFF

로 처리한다.

Backward compatibility 유지.

---

# Batch C - Stage 1~12 Puzzle Design

Function restriction을 제거한 뒤 Stage가 너무 쉽게 해결되지 않는지 확인한다.

핵심:

특정 함수를 입력하지 못하게 막는 방식이 아니라 Map / Coin / Hazard / Graph Count가 자연스럽게 함수를 유도해야 한다.

---

## 모든 Stage 확인

각 Stage에서 다음을 빠르게 확인한다.

- 단순 수평 Graph 하나로 Exit 직행 가능한가
- Coin 획득까지 너무 쉬운가
- Hazard가 무의미해지는가
- Graph Count 제한이 의미가 있는가
- 추천 함수 사용 시 확실한 이점이 있는가

---

## Stage 수정 원칙

문제가 없는 Stage는 수정하지 않는다.

필요한 Stage만 최소 수정한다.

우선순위:

1. Coin
2. Hazard
3. Exit
4. Platform / Ground
5. Recommended Graph Count

World Bounds / Spawn은 필요하지 않으면 건드리지 않는다.

---

## Function 유도 예

Linear:
기본 경로에 유리

Quadratic:
높이가 다른 Coin 연결

sin / cos:
반복 높낮이 구조

sqrt:
완만한 단방향 상승

abs:
V자 연결

exp:
급격한 높이 변화

Domain:
필요한 Graph 구간만 생성하여 Hazard 회피

정답 하나만 존재하도록 만들지 않는다.

---

## Domain

모든 Stage에서 사용 가능.

기본 OFF.

초반 Stage:
Domain 없이도 충분히 플레이 가능

후반 Stage:
Domain을 사용하면 Coin / Hazard / Graph 배치에서 이점을 얻도록 설계 가능

Domain 사용을 강제로 요구하지 않는다.

---

# Regression

최종적으로 Stage 1~13 확인.

자동:

- Parse
- Scene Load
- UI Node
- Graph Add/Edit/Delete
- Domain Data
- EDIT / PLAY

대표 Gameplay:

- Stage 1
- Stage 3
- Stage 5
- 중간 Stage
- Stage 12
- Stage 13

실제 Stage 기능에 맞는 대표 Stage를 선택한다.

---

# Token 절약

- 이전 완료 Batch를 다시 조사하지 않는다.
- Player Physics 전체 읽기 금지
- derivative / integration 전체 분석 금지
- Stage Select 전체 분석 금지
- 관련 파일만 읽는다.
- 12개 Stage Scene 내용을 출력하지 않는다.
- 변경 없는 Stage는 간단히 표시한다.
- 기존 tests 재사용
- 각 Batch마다 전체 Regression 금지
- 마지막에 한 번 전체 Regression

---

# 최종 확인

마지막에:

- git status
- git diff --check
- 수정 파일
- 관련 Test

를 확인한다.

---

# 최종 보고

## Batch A
- UI 적용 방식
- Asset 적용
- Item UI
- Clear UI
- DEL
- 수정 파일

## Batch B
- Function restriction 변경
- Domain 데이터
- Domain UI
- Preview / Collision
- Validation
- 수정 파일

## Batch C
- 수정 Stage
- 변경 이유
- 수정하지 않은 Stage
- Regression 결과

## Manual Test
사용자가 Godot에서 직접 확인해야 할 항목만 정리한다.

자동 테스트로 UI 체감 / Puzzle 재미까지 정상이라고 단정하지 마라.