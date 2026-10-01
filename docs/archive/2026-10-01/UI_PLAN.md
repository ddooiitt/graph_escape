# Graph Escape — UI Redesign Plan

## Scope

오늘 작업은 UI Redesign ONLY.

게임 기능 추가 금지.

---

# UI-0 — Audit

현재 UI 구조를 먼저 확인한다.

확인 대상:

- Home
- Stage Select
- Main Gameplay
- Graph Editor
- Graph List
- EDIT / PLAY controls
- Coin HUD
- Item UI
- Help Overlay
- Result / Clear

확인 목적:

어떤 Scene과 Script가 UI를 담당하는지만 파악한다.

기능 로직을 재설계하지 않는다.

---

# UI-1 — Shared Visual System

공통 스타일을 먼저 정의한다.

가능하면 Shared Theme Resource를 사용한다.

정의:

- Background color
- Primary
- Accent
- Text
- Disabled
- Button
- Button Hover
- Button Pressed
- Panel
- LineEdit
- Label hierarchy

이후 화면은 이 스타일을 재사용한다.

### CHECKPOINT

Theme/Style Resource parse 확인.

---

# UI-2 — Home

레퍼런스 Home 이미지 참고.

수정:

- Background
- GRAPH ESCAPE title
- 버튼
- spacing
- alignment

기존 START 동작은 유지한다.

기능 추가 금지.

### CHECKPOINT

Home Scene load.

START signal 연결 유지 확인.

---

# UI-3 — Stage Select

레퍼런스 Stage Select 이미지 참고.

Stage 버튼을 현대적인 Card/Grid 형태로 정리한다.

현재 실제 Stage 수만 표시한다.

향후 12 Stage까지 늘어날 수 있도록 Layout 확장성을 고려한다.

유지:

- Locked
- Unlocked
- Cleared
- Back
- Stage selection

동작 로직 수정 금지.

### CHECKPOINT

Stage Select Scene load.

기존 Stage 상태 코드 연결 유지 확인.

---

# UI-4 — Gameplay HUD

레퍼런스 Gameplay 이미지를 참고한다.

화면 가장자리에 최소 HUD를 배치한다.

우선:

- Stage information
- Coin
- 필요한 상태 정보

게임 공간을 가리는 Panel을 최소화한다.

### CHECKPOINT

Main Scene load.

---

# UI-5 — Graph Editor

가장 중요.

기존 Graph Editor 기능을 유지하면서 시각 구조를 정리한다.

정리 대상:

- Formula input
- Graph A/B/C 목록
- Add
- Edit
- Delete
- Game Start / Play
- EDIT 관련 안내

우선순위:

1. Formula Input
2. PLAY
3. Graph List
4. Secondary actions

가능하면 하단 Editor Bar 형태를 사용한다.

게임 화면을 과도하게 가리지 않는다.

### CHECKPOINT

관련 Scene/script parse 확인.

Graph 관련 Signal/Node path가 깨지지 않았는지 코드 기준 확인.

---

# UI-6 — Secondary UI

동일 Theme로 정리한다.

대상:

- Help Overlay
- Item UI
- 작은 안내 Text
- 기타 현재 사용자에게 노출되는 Panel

이번 단계에서 새로운 기능은 추가하지 않는다.

### CHECKPOINT

Scene load / parse.

---

# UI-7 — Result

레퍼런스 Clear 이미지를 참고한다.

정리:

CLEAR

Coins

Graphs Used

Recommended

NEXT STAGE

STAGE SELECT

기존 Result 데이터는 그대로 사용한다.

값 계산 코드 변경 금지.

### CHECKPOINT

Result 표시 코드 경로와 Scene parse 확인.

---

# UI-8 — Consistency Pass

모든 화면을 다시 비교한다.

확인:

- Button height 일관성
- Corner radius
- Border thickness
- Text hierarchy
- Cyan 사용 기준
- Yellow 사용 기준
- Padding
- Panel style
- Disabled appearance

화면마다 서로 다른 게임처럼 보이지 않게 한다.

---

# UI-9 — Regression Validation

이번 UI 수정으로 기능이 깨지지 않았는지 코드/Headless 기준 검증한다.

확인:

- Home Scene
- Stage Select Scene
- Main
- Result
- Help
- Graph Editor 관련 Node path
- Signal connection
- GDScript parse
- Scene parse

가능하면:

Godot 4.7.2 Headless project load.

---

# Functional Protection

기존 다음 기능의 로직은 변경하지 않는다.

- START
- BACK
- Stage Select
- Stage Unlock
- Stage Clear
- EDIT / PLAY
- Graph Add
- Graph Edit
- Graph Delete
- Coin
- Exit
- Death
- R Restart
- MovingHazard
- Differentiation
- Result
- Save

UI 때문에 Node를 이동해야 한다면 기존 NodePath / Signal 참조를 먼저 확인한다.

필요하면 기존 Script 참조가 깨지지 않는 가장 작은 방식으로 Layout만 변경한다.

---

# Reference Usage Rule

첨부 이미지는 Style Reference다.

절대:

- 이미지 자체를 게임 UI로 사용
- Screenshot을 Background로 사용
- 이미지 속 텍스트/버튼을 Texture로 잘라 사용

하지 않는다.

Godot의:

- Control
- Container
- Label
- Button
- PanelContainer
- StyleBox
- Theme

등으로 재현한다.

---

# Usage Control

UI와 직접 관계없는 파일은 읽거나 수정하지 않는다.

프로젝트 전체 리팩터링 금지.

기능 테스트를 반복하며 사용량을 낭비하지 않는다.

같은 Theme 값을 여러 파일에 복붙하기보다 안전하다면 공통 Theme를 재사용한다.

---

# Stop Condition

다음 조건에서 작업 종료.

- Home UI 개편
- Stage Select UI 개편
- Gameplay HUD 개편
- Graph Editor UI 개편
- Secondary UI 개편
- Result UI 개편
- 스타일 일관성 확인
- Headless/parse 검증 완료

그 이후 PHASE 8-EX는 수행하지 않는다.

적분 / 신규 Stage / Pause 기능 구현 금지.

---

# Final Report

UI REDESIGN 완료

변경 파일
- ...

추가 Resource
- ...

Home
- ...

Stage Select
- ...

Gameplay
- ...

Graph Editor
- ...

Result
- ...

검증
- ...

사용자 직접 확인
1. ...
2. ...

기능 추가는 수행하지 않음.