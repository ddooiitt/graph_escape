# Graph Escape - UI / Domain / Stage Design Fix Goal

## 목적

Godot 4.7.2 Stable / GDScript 기반 Graph Escape의 Stage 1~12 UI/Visual 완성도를 Stage 13 수준으로 끌어올리고, Graph 입력 자유도를 높이기 위해 Stage별 함수 강제 제한을 완화하며 Graph별 선택형 Domain 기능을 추가한다.

이번 작업은 다음 세 가지 Batch로 나눈다.

A. Stage 1~12 UI / Visual / Item UX 개선  
B. 전체 함수 사용 정책 + 선택형 Graph Domain 구현  
C. Stage 1~12 퍼즐 유도 구조 조정 + 전체 Regression

---

# 공통 원칙

- Godot 4.7.2 Stable / GDScript 기준
- 기존 정상 기능 최대한 유지
- 관련 없는 리팩터링 금지
- Scene / Node / Signal 구조를 불필요하게 갈아엎지 않음
- Graph는 Line2D + 실제 Collision을 가진 물리 지형이라는 핵심 규칙 유지
- Player Physics는 이번 작업 범위가 아님
- 미분 / 적분 symbolic engine 전체 재작성 금지
- Stage 13에서 이미 검증한 UI / UX를 재사용
- Stage 1~12의 Gameplay 구조는 최대한 유지
- World Visual 변경 시 Collision / Physics는 변경하지 않음
- 자동 테스트와 실제 플레이 검증을 구분
- 잘못된 결과를 만들기보다 기능을 제한하는 쪽을 우선

---

# Batch A - Stage 1~12 UI / Visual / Item UX

## A-1. Stage 1~12 UI 적용 불완전 수정

현재 Stage 1~12는 Stage 13 기준 UI가 충분히 적용되지 않았다.

특히 다음을 다시 확인한다.

- Top HUD
- Right Context
- Graph Context
- Formula Help
- Gameplay Status
- Gameplay Help
- Bottom Graph Workspace
- Formula Editor
- Inventory
- Coin / Graph / Score 표시
- Objective 표시
- Pause UI
- Clear UI

Stage 13 UI 구조를 기준으로 하되 Stage별 기능 제한은 유지한다.

12개 Scene에 동일 코드를 단순 복붙하지 않는다.

먼저 공통 UI Scene / Theme / Script / graph_editor 공유 구조를 확인한다.

---

# A-2. Kenney Asset 적극 활용

현재 Asset:

UI:
assets/ui/kenney_ui/

World:
assets/world/kenney_abstract_platformer/

Stage 13에서 사용 중인 방향을 Stage 1~12에도 적용한다.

적용 대상:

- Player Visual
- Coin
- Exit
- Hazard
- Moving Hazard
- Item Visual
- Inventory Item Icon
- UI Button / Panel

Graph 자체는 Asset으로 바꾸지 않는다.

Graph는 기존 Line / Color / Label 구조를 유지한다.

World Visual만 교체하고 Collision / Physics는 유지한다.

Directional Asset은 배치 방향에 맞춰 Visual만 회전 / 반전한다.

---

# A-3. Item Visual 개선

Differentiation / Integration / Gravity Item에 각각 식별 가능한 Texture를 적용한다.

다음 영역의 Item 표시가 서로 일치해야 한다.

- World Item
- Inventory
- Item 사용 UI
- Help

Item Texture 변경 때문에 Item 획득 / 소비 / Collision 로직은 변경하지 않는다.

---

# A-4. Exit / Hazard Visual

Stage 1~12에서도 Stage 13과 동일한 Visual 기준을 적용한다.

예:

Exit:
- doorOpen 계열

Hazard:
- spikesLow 또는 현재 Stage 13 기준 Asset

Moving Hazard:
- enemySpikey 계열

기존 CollisionShape는 유지한다.

---

# A-5. Item 사용 UI가 Map을 가리는 문제

현재 미분 / 적분 / 기타 Item 사용 UI가 Gameplay Map을 과도하게 가리는 문제가 있다.

원칙:

미분 / 적분:
- 큰 중앙 Modal 금지
- Bottom Item Workspace 사용
- Map을 보면서 Graph Preview를 확인할 수 있어야 함

Preview:
- Map에 반투명 Transform Preview Graph 표시
- 실제 Graph / Collision 변경 없음

Gravity:
- Map 영역에 필요한 최소 Direction Overlay
- Top / Right / Bottom UI는 가리지 않음

Item 사용 UI 때문에 Puzzle 정보를 확인하기 어려우면 안 된다.

---

# A-6. Delete Button 표기

Graph 관리 UI의 삭제 버튼 표기를 변경한다.

기존:
X

변경:
DEL

기능은 그대로 유지한다.

예:

EDIT / DEL

버튼 텍스트 / 스타일만 변경하고 삭제 로직은 수정하지 않는다.

---

# A-7. Clear 화면 UI 개선

Clear 화면을 현재 Stage 13 / Stage Select 디자인 시스템과 통일한다.

스타일:

- Dark Navy
- Cyan / Mint Accent
- Near White
- Yellow Coin Accent
- Minimal
- 과한 Glow 금지

기존 결과 기능은 유지한다.

예:

- Stage Clear
- Coins
- Graph Count
- Score
- Best Score
- Retry
- Next Stage
- Stage Select

실제 존재하는 메뉴 항목만 유지한다.

새로운 결과 시스템을 임의로 추가하지 않는다.

---

# Batch B - Formula 자유도 + Graph Domain

## B-1. Stage별 함수 강제 제한 완화

현재 Stage별로 특정 함수 / 연산자만 허용해서 풀이를 강제하는 구조를 완화한다.

Graph Escape의 기본 방향:

사용자가 자신이 원하는 함수를 사용하여 실제 이동 경로를 설계한다.

따라서 일반 Stage에서는 현재 MathFormula가 정상 지원하는 함수를 최대한 사용할 수 있도록 한다.

예:

- x
- Polynomial
- sin
- cos
- tan
- sqrt
- abs
- exp
- log
- pi
- e

실제 Parser가 정상 지원하지 않는 기능을 UI에서 허용하지 않는다.

---

# B-2. allowed_functions 역할 변경

기존 Stage별 allowed_functions / allowed_operators 또는 유사 구조가 존재하면 실제 코드를 먼저 확인한다.

가능하면:

기존:
강제 입력 제한

변경:
추천 / Hint / Stage Guide

방향으로 전환한다.

기존 Stage Data 구조를 완전히 제거하지 않는다.

향후 Stage Tutorial / 추천 함수 표시 등에 재사용할 수 있도록 최소 수정한다.

---

# B-3. Graph별 선택형 Domain

각 Graph마다 Domain을 선택적으로 설정할 수 있도록 한다.

기본값:

Domain 사용 OFF

기본 상태에서는 기존처럼 Stage 전체 Graph X 범위를 사용한다.

UI 예:

[ ] 구간 설정

체크 OFF:
- Domain 입력 UI 숨김
- 전체 범위 Graph

체크 ON:
- Domain 입력 표시

예:

x = [ -5 ] ~ [ 8 ]

---

# B-4. Domain 규칙

각 Graph는 독립 Domain을 가진다.

예:

Graph A:
Domain OFF

Graph B:
-3 <= x <= 5

Graph C:
7 <= x <= 12

Domain ON일 때:

min_x < max_x

이어야 한다.

잘못된 값이면 Apply하지 않고 입력 오류를 표시한다.

---

# B-5. Preview

EDIT Preview에도 Domain을 즉시 적용한다.

Domain 변경:

- Line Preview 범위 변경
- 실제 Formula 변경 없음
- 실제 Collision 변경 없음

Apply 시:

- Domain 저장
- Line 갱신
- Collision 갱신

Cancel:

- 기존 Domain 유지

---

# B-6. Collision

Domain은 시각적 Line뿐 아니라 실제 Graph Collision 생성 범위에도 적용한다.

Domain 밖에서는 Graph Collision을 만들지 않는다.

기존 GraphPlatform / sampling / SegmentShape2D 구조를 유지한다.

새 Physics 구조를 만들지 않는다.

---

# B-7. Function 자체의 정의역

sqrt / log 등 Formula 자체가 일부 X에서 정의되지 않는 경우는 기존 invalid sample 처리 방식을 유지한다.

Domain은 사용자가 Graph 생성 범위를 제한하는 추가 조건이다.

Formula Domain과 사용자 Domain을 억지로 하나의 새로운 시스템으로 합치지 않는다.

---

# B-8. 기존 Graph 호환

기존 Stage와 기존 Graph 데이터에 Domain 정보가 없으면:

Domain OFF

로 처리해야 한다.

기존 Scene / Resource가 깨지면 안 된다.

---

# Batch C - Stage 1~12 퍼즐 유도 구조

## 목표

함수를 입력 단계에서 강제로 막는 대신 Stage Map 자체가 특정 함수 활용을 자연스럽게 유도하도록 한다.

정답 함수 하나를 맞히는 방식으로 만들지 않는다.

플레이어가 다음을 동시에 고려하도록 한다.

- Exit 도달
- Coin 획득
- Graph 수
- 경사
- Hazard
- Player 크기
- Graph 사이 간격
- Domain 활용

---

# C-1. 모든 Stage에서 자유로운 함수 사용

Stage 1~12는 기본적으로 현재 지원 가능한 일반 함수를 사용할 수 있도록 한다.

특정 Stage에서 함수 제한이 반드시 필요한 Tutorial 목적이 아니라면 강제 제한을 제거한다.

---

# C-2. 함수 유도 방식

함수 선택을 다음 요소로 유도한다.

예:

직선:
- 기본 이동에는 편리
- 모든 Coin 획득은 어려움

이차함수:
- 높낮이가 다른 Coin 연결

sin / cos:
- 반복적인 지형
- 여러 Coin 연결

sqrt:
- 한 방향 완만한 상승

abs:
- V자 구조

exp:
- 급격한 높이 변화

Domain:
- 필요한 구간만 발판 생성
- Hazard를 피하기 위한 짧은 발판 생성

특정 함수를 사용하지 않아도 Clear 가능할 수 있다.

대신 좋은 Score / Coin 획득에는 더 적절한 Graph 설계가 필요하도록 한다.

---

# C-3. Stage별 기존 구조 보존

Stage 1~12를 전부 새로 만들지 않는다.

먼저 기존 Map / Coin / Hazard 배치를 분석한다.

현재 배치를 살릴 수 있으면 유지한다.

함수 강제 제한만 제거해도 Puzzle이 성립하면 Map은 수정하지 않는다.

지나치게 쉬워지거나 모든 Stage가 y=constant 하나로 해결되는 경우에만 최소한의 Stage 배치를 조정한다.

---

# C-4. Domain 활용

모든 Stage에서 Domain 기능은 사용할 수 있도록 한다.

하지만 Domain 사용을 강제하지 않는다.

기본 OFF.

초반 Stage에서는 Domain 없이도 충분히 Clear 가능하도록 한다.

후반 Stage에서:

- Hazard 회피
- Coin 획득
- Graph 겹침 방지
- 필요한 구간만 발판 생성

등을 통해 Domain의 장점을 자연스럽게 활용할 수 있게 한다.

---

# C-5. Stage별 추천

Stage Data에 추천 함수 정보를 유지할 수 있다.

예:

Recommended:
- Linear
- Quadratic
- Trigonometric

하지만 입력을 제한하지 않는다.

UI에 반드시 표시할 필요는 없으며 기존 Objective / Help 구조와 자연스럽게 연결될 때만 사용한다.

---

# Regression

전체 작업 후 Stage 1~13 확인.

필수:

- Scene Load
- EDIT
- Add Graph
- Edit Graph
- Delete Graph
- Domain OFF
- Domain ON
- Preview
- PLAY
- Graph Collision
- Item
- Exit
- Hazard
- Death
- Clear
- Pause
- H Help

Stage 1~12의 기존 Clear Flow가 깨지면 안 된다.

Stage 13도 Regression 확인한다.

---

# 완료 기준

## A

- Stage 1~12 UI가 Stage 13 디자인 시스템과 통일
- Kenney Asset이 실제 World / Item / UI에 적용
- Clear UI 개선
- Item 사용 UI가 Map을 과도하게 가리지 않음
- 삭제 버튼 DEL 표시
- 기존 Physics 유지

## B

- 일반 Stage에서 지원 함수 자유 사용
- Stage별 함수 제한이 강제 풀이 방해 요소가 아님
- Domain 기본 OFF
- Checkbox ON일 때만 Domain 입력 표시
- Preview / Line / Collision 모두 Domain 반영
- 기존 Graph / Stage 데이터 호환

## C

- Stage 1~12가 특정 함수 강제 입력이 아닌 Map 구조로 풀이를 유도
- 단순 수평 Graph 하나로 모든 Stage를 쉽게 해결하지 못함
- Coin / Hazard / Graph Count 등이 Puzzle 선택에 의미를 가짐
- 기존 Stage를 불필요하게 전면 재작성하지 않음