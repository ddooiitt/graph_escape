# Graph Escape — UI Redesign Goal

## 1. 목적

현재 Graph Escape의 기능은 유지하면서 전체 UI를 현대적이고 일관된 스타일로 개편한다.

이번 작업은 기능 개발이 아니다.

**UI / Layout / Theme / Style만 변경한다.**

기존 게임 로직, Stage 로직, Graph 물리, Player, Coin, Progress, Result 계산 등의 동작은 그대로 유지한다.

---

# 2. Reference Images

Codex에 첨부된 다음 이미지를 디자인 레퍼런스로 사용한다.

1. Home 화면 레퍼런스
2. Stage Select 레퍼런스
3. 실제 Gameplay / Graph Editor 레퍼런스
4. Clear / Result 레퍼런스
5. Pause 레퍼런스

중요:

레퍼런스 이미지를 그대로 게임 배경으로 사용하지 않는다.

이미지 내부의 UI를 픽셀 단위로 복제하지 않는다.

다음 디자인 원칙만 참고하여 Godot Control UI로 재구현한다.

- 색상 체계
- 여백
- 버튼 스타일
- Panel 스타일
- Typography hierarchy
- HUD 배치
- 전체적인 분위기

Pause 기능은 이번 작업에서 구현하지 않는다.

---

# 3. Design Direction

목표 스타일:

**Simple + Modern + Mathematical + Game UI**

지나치게 미래적이거나 화려한 사이버펑크 UI는 피한다.

단순하지만 세련된 느낌을 우선한다.

---

# 4. Color System

## Background

매우 어두운 Navy / Charcoal 계열.

예시 방향:

`#0B1620`

`#0E1C27`

정확한 값은 현재 Godot UI 가독성을 고려해 조정 가능하다.

---

## Primary

Cyan / Teal.

주요 기능:

- Primary Button
- 선택 상태
- Graph 관련 강조
- Stage 활성 상태

예:

`#2ED8D3`

---

## Accent

Yellow / Gold.

사용 위치:

- Coin
- Exit
- 특별한 강조

Cyan과 경쟁하도록 남용하지 않는다.

---

## Text

Primary:

거의 흰색.

Secondary:

회색이 섞인 밝은 Blue Gray.

Disabled:

명도가 낮은 Gray Blue.

---

# 5. Background Style

기본 배경은 매우 어두운 단색 기반으로 유지한다.

가능하면 매우 약한:

- Coordinate Grid
- Graph line
- Mathematical visual motif

를 사용할 수 있다.

하지만 게임 화면을 방해하면 안 된다.

배경 요소의 Contrast는 매우 낮게 유지한다.

---

# 6. Panel Style

현재처럼 투박한 기본 Godot Panel 느낌을 피한다.

Panel은:

- Dark translucent background
- Thin border
- 적당한 corner radius
- 충분한 padding

을 사용한다.

과도한:

- Glow
- Gradient
- Shadow
- Glass effect

는 사용하지 않는다.

---

# 7. Button Style

모든 주요 버튼의 디자인 언어를 통일한다.

## Primary Button

예:

START

PLAY

NEXT STAGE

특징:

- Cyan/Teal 강조
- 충분한 크기
- 높은 가독성
- 적당한 corner radius

## Secondary Button

예:

BACK

STAGE SELECT

EDIT

특징:

- Dark background
- Thin outline
- Primary보다 시각적 우선순위가 낮음

## Interaction

Hover:

약간 밝아짐.

Pressed:

조금 어두워지거나 눌린 느낌.

Disabled:

명도 감소.

과도한 애니메이션은 사용하지 않는다.

---

# 8. Typography

화면에는 명확한 시각적 계층이 있어야 한다.

예:

TITLE

큰 크기.

SECTION TITLE

중간 크기.

BODY

기본 크기.

HELP / SECONDARY

작은 크기.

현재 사용 가능한 Godot Font를 우선 사용한다.

외부 폰트 추가가 반드시 필요한 것은 아니다.

---

# 9. HOME

목표:

매우 단순하게 유지한다.

구조:

GRAPH ESCAPE

간단한 Subtitle 또는 작은 장식

START

필요한 경우:

STAGE SELECT

하지만 기존 기능 흐름은 변경하지 않는다.

버튼과 타이틀이 화면 중심에 명확하게 배치되어야 한다.

---

# 10. STAGE SELECT

현재 Stage 시스템 동작을 유지한다.

Stage 버튼은 Card 형태로 표현한다.

Card에 최소한 다음 정보가 명확해야 한다.

- Stage number
- Locked
- Cleared
- Available

Cleared:

Check 또는 명확한 완료 표시.

Locked:

Lock icon 또는 Disabled style.

Available:

일반 Card.

선택 가능한 Stage가 가장 명확하게 보여야 한다.

현재 Stage 수를 유지한다.

향후 Stage 6~12 추가를 고려하여 Grid가 확장 가능하도록 Layout을 구성한다.

이번 UI 작업에서는 Stage 6~12를 추가하지 않는다.

---

# 11. GAMEPLAY HUD

게임 화면을 가리지 않는 것이 가장 중요하다.

HUD는 가능한 한 화면 가장자리를 이용한다.

추천 구조:

## Top Left

Stage 정보

예:

STAGE 4

PARABOLA

## Top Right

Coin

예:

● 2 / 4

필요한 최소 상태.

---

# 12. GRAPH EDITOR

Graph Escape의 핵심 UI이므로 가장 중요하다.

기존 기능은 모두 유지한다.

하단 영역에 정돈된 Editor Bar 형태를 우선 고려한다.

예:

Graph Input

`y = [ x² + 2 ]`

[ ADD GRAPH ]

[ EDIT ]

[ PLAY ]

기존 Graph A / Graph B 목록도 동일한 디자인 시스템 안에서 정리한다.

중요:

- 게임 영역을 과도하게 가리지 않는다.
- 수식 Input이 가장 명확해야 한다.
- PLAY는 Primary Action으로 보여야 한다.
- ADD / EDIT / DELETE의 시각적 우선순위를 구분한다.
- EDIT 상태와 PLAY 상태 차이가 명확해야 한다.

기존 Graph 관련 모든 기능은 유지한다.

---

# 13. ITEM UI

현재 존재하는 Item UI가 있다면 전체 Theme에 맞춰 외관만 정리한다.

미분 등의 기능 로직은 수정하지 않는다.

향후 적분 아이템이 추가될 예정이므로 Item 영역은:

`d/dx ×1`

`∫ ×1`

같은 슬롯을 나중에 확장할 수 있는 디자인을 고려한다.

이번 작업에서 적분 기능은 구현하지 않는다.

---

# 14. RESULT UI

Clear 결과 화면은 레퍼런스를 참고한다.

구조:

CLEAR

Coins  
X / Y

Graphs Used  
N

Recommended  
N

NEXT STAGE

STAGE SELECT

정보가 카드 하나 안에서 명확하게 정리되도록 한다.

기존 Result 값과 로직은 변경하지 않는다.

---

# 15. HELP UI

H 도움말 Overlay가 있다면 기능을 유지하면서 Theme에 맞게 정리한다.

반투명 Dark Panel을 사용한다.

수식 목록의 가독성을 우선한다.

도움말 내용 자체는 변경하지 않는다.

---

# 16. Pause Reference

Pause 레퍼런스 이미지는 오늘 디자인 방향 참고용이다.

이번 UI 작업에서는:

- Pause 기능 추가
- ESC 메뉴 추가
- Restart 메뉴 추가
- Stage Select 복귀 기능 추가

를 하지 않는다.

이는 이후 PHASE 8-EX에서 구현한다.

---

# 17. Responsive Layout

Control Anchor / Container를 사용해 가능한 범위에서 창 크기 변화에 대응한다.

하드코딩된 픽셀 위치를 불필요하게 늘리지 않는다.

하지만 기존 Scene 구조를 대규모로 재작성해서는 안 된다.

---

# 18. Shared Theme

가능하다면 공통 Godot Theme Resource를 만든다.

목적:

- Button
- Panel
- Label
- LineEdit
- Option/other controls

의 스타일을 여러 Scene에서 재사용.

예:

`ui_theme.tres`

단 현재 프로젝트 구조에 적합한 위치와 이름은 분석 후 결정한다.

공통 Theme 생성이 기존 기능을 위험하게 만든다면 억지로 적용하지 않는다.

---

# 19. Forbidden Changes

이번 작업에서 절대 하지 않는다.

- Stage 6~12 추가
- 적분 구현
- Graph Range 구현
- Pause 기능 구현
- 새로운 게임 기믹
- Stage Balance 수정
- Coin 위치 수정
- Exit 위치 수정
- Player Physics 수정
- Graph Collision 수정
- Math Parser 수정
- Save 시스템 수정
- Stage Progress 로직 수정
- Result 계산 방식 수정
- 대규모 코드 리팩터링

---

# 20. Success Condition

UI 작업 완료 후 다음 기존 기능이 동일하게 작동해야 한다.

Home

→ START

→ Stage Select

→ Stage

→ EDIT

→ Graph 생성/수정

→ PLAY

→ Clear

→ Result

→ Next Stage / Stage Select

UI가 달라졌다는 이유로 게임 동작이 바뀌어서는 안 된다.

최종 목표:

**Simple, clean, modern, readable, consistent.**