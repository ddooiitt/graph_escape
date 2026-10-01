# Graph Escape - UI / Domain / Stage Design Fix Plan

## 작업 순서

반드시 다음 순서로 진행한다.

A. UI / Visual / Item UX  
B. Formula 정책 / Domain  
C. Stage 1~12 Puzzle 조정

A와 B의 기반이 완료되기 전에 Stage Map을 대규모 수정하지 않는다.

---

# STEP 0 - 최소 조사

처음 한 번만 확인한다.

- git status
- current branch
- modified files

그다음 이번 작업 관련 파일만 찾는다.

예상 범위:

- graph_editor.gd
- graph_platform.gd
- math_formula.gd
- stage_data.gd
- Gameplay UI Scene / Script
- Clear UI Scene / Script
- Item Scripts / Scenes
- Hazard / Exit Scenes
- Stage 1~13 Scenes
- ui_theme.tres

실제 Repository 이름을 기준으로 한다.

프로젝트 전체 구조 보고서를 다시 만들지 않는다.

---

# Batch A - UI / Visual

## A-1. Stage 13 vs Stage 1~12 비교

UI 차이가 어디서 발생하는지만 조사한다.

확인:

- 공통 UI Scene 사용 여부
- graph_editor 공유 여부
- Stage 13 전용 조건
- Theme override
- Stage별 UI Node 차이

긴 분석 보고서는 필요 없다.

---

## A-2. 공통 UI 적용

가능하면 기존 공통 구조를 활용한다.

Stage 13 기준:

- Top HUD
- Right Context
- Bottom Workspace
- Inventory
- Help
- Pause
- Clear

Stage 1~12에 적용한다.

12개 Stage에 동일 Script 코드를 복붙하지 않는다.

---

## A-3. Assets

Stage 13에서 실제 사용하는 Kenney Asset 경로를 확인한다.

동일 Asset을 가능한 한 재사용한다.

적용:

- Coin
- Exit
- Hazard
- Moving Hazard
- Items
- Inventory Icons
- UI elements

Collision 관련 설정은 변경하지 않는다.

---

## A-4. Item Workspace

미분 / 적분 사용 흐름을 확인한다.

큰 중앙 UI가 Map을 가리는 부분을 찾는다.

Bottom Workspace로 이동 / 축소한다.

Preview Graph 가시성을 우선한다.

Gravity Overlay는 기존 Map 영역 Overlay 방식을 유지한다.

---

## A-5. Clear UI

기존 Clear 데이터와 Button signal을 유지한다.

Visual / Layout만 현재 Theme 기준으로 변경한다.

---

## A-6. DEL

Graph Delete Button Text:

X → DEL

Signal / Delete 처리 수정 금지.

---

# Batch B - Function Policy / Domain

## B-1. Function Restriction 검색

검색:

- allowed_functions
- allowed_operators
- formula validation
- StageData
- graph editor validation

실제 제한이 적용되는 위치를 찾는다.

---

## B-2. 자유 사용 전환

현재 Parser가 정상 지원하는 Formula는 Stage별 제한 없이 사용할 수 있도록 한다.

단:

Tutorial 등 반드시 제한이 필요한 구조가 실제로 있다면 제거 전에 이유를 확인한다.

가능하면 제한 데이터는 추천 정보로 남긴다.

---

## B-3. Domain 데이터 추가

GraphPlatform 또는 Graph 관련 기존 데이터 구조를 먼저 확인한다.

최소한 다음 정보가 필요하다.

- domain_enabled: bool
- domain_min: float
- domain_max: float

실제 프로젝트 naming convention을 따른다.

기존 Graph는 기본:

domain_enabled = false

---

## B-4. Editor UI

Formula Editor에:

[ ] 구간 설정

추가.

OFF:

- Min / Max 입력 숨김 또는 비활성

ON:

- Min / Max 표시

Formula 입력 영역을 지나치게 복잡하게 만들지 않는다.

---

## B-5. Validation

ON 상태에서:

- 숫자 입력
- min < max

검증.

잘못된 값:

- Apply 차단
- Item 소비 없음
- Graph 변경 없음

---

## B-6. Preview

기존 Graph sampling 코드를 재사용한다.

Domain ON이면 sample range를 Domain과 Stage Graph Range의 교집합으로 제한하는 방식을 우선 검토한다.

Stage 범위 밖까지 불필요하게 Graph를 생성하지 않는다.

---

## B-7. Collision

Line과 동일한 sample 범위를 사용하도록 한다.

Line은 Domain이 적용됐는데 Collision은 전체 Range로 남는 버그가 발생하지 않도록 한다.

---

## B-8. Edit

기존 Graph Edit 시:

- 기존 Domain 표시
- Checkbox 상태 복원
- Min / Max 값 복원

Apply:
- 새 값 저장

Cancel:
- 기존 값 유지

---

## B-9. Add

새 Graph:

- Domain OFF
- 기본 Min / Max 값은 Stage 범위를 사용하거나 기존 편집기에 적합한 안전한 값 사용
- OFF이므로 실제 Graph에는 영향 없음

---

# Batch C - Stage Puzzle

## C-1. Stage Data 제한 제거

Stage 1~12의 Function / Operator 제한을 현재 새 정책에 맞춘다.

가능하면 Data 삭제보다 제한 적용 로직만 Hint 방향으로 변경한다.

---

## C-2. Stage별 빠른 플레이 분석

각 Stage에서 다음만 확인한다.

- horizontal constant Graph 하나로 쉽게 Exit 가능?
- Coin 전부 쉽게 획득 가능?
- Hazard 의미가 사라졌는가?
- Graph Count가 의미 있는가?
- 추천 함수 사용 시 유리한가?

전면 재설계를 목표로 하지 않는다.

---

## C-3. 수정 필요 Stage만 조정

문제가 없는 Stage는 건드리지 않는다.

너무 쉬운 Stage만 최소 수정.

가능한 수정 우선순위:

1. Coin 위치
2. Hazard 위치
3. Exit 높이 / 위치
4. Platform / Ground
5. Graph recommended count

Player Spawn은 필요하지 않으면 유지.

Stage Bounds는 불필요하게 변경하지 않는다.

---

## C-4. Domain 유도

후반 Stage에서 Domain이 의미 있게 사용될 수 있는 구조를 일부 만들 수 있다.

예:

긴 Graph를 만들면 Hazard에 닿는 구조

Domain을 사용하면 필요한 부분만 연결 가능

하지만 Domain 사용을 정답으로 강제하지 않는다.

---

# 테스트 전략

## Batch A 완료 후

UI / Asset만 확인.

- Stage 1
- Stage 5
- Stage 12
- Stage 13

대표 Stage에서 확인.

---

## Batch B 완료 후

Formula / Domain 테스트.

최소:

Domain OFF:
- x
- x^2
- sin(x)

Domain ON:
- x, -5~5
- sin(x), 0~10
- x^2, negative range

Invalid:
- min == max
- min > max
- text invalid

Edit:
- Domain Graph 다시 수정

---

## Batch C 완료 후

Stage 1~12 전체 Scene Load.

대표 Stage 직접 검증.

필요하면 기존 자동 테스트 확장.

거대한 새 테스트 Framework를 만들지 않는다.

---

# Token 절약

- Repository 전체 재조사 금지
- 관련 파일만 읽기
- 동일 Scene 반복 출력 금지
- Stage 12개 Scene 내용을 장황하게 보고하지 않음
- 수정 없는 Stage는 보고 한 줄
- 기존 Test 재사용
- 각 Batch마다 전체 Regression 실행하지 않음
- 마지막 한 번 전체 Regression

---

# Git

- 기존 사용자 변경사항 revert 금지
- 관련 없는 파일 수정 금지
- 임의 commit / push 금지

완료 시:

- git status
- git diff --check
- diff summary

---

# 최종 보고

## Batch A

- UI 적용 방식
- Asset 적용
- Item UX
- Clear UI
- DEL
- 수정 파일

## Batch B

- Function restriction 변경
- Domain 구현 방식
- Preview / Collision
- Validation
- 수정 파일

## Batch C

- 수정한 Stage
- 수정하지 않은 Stage
- 각 수정 이유
- Regression

## Final

- Test 결과
- git diff summary
- 사용자 직접 플레이 필요 항목
- 남은 문제