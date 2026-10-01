# Graph Escape — Codex Instructions

## Environment

Engine:

Godot 4.7.2 Stable

Language:

GDScript

Project:

Graph Escape

---

# Mandatory First Step

모든 작업을 시작하기 전에 다음 파일을 읽는다.

1. `GOAL.md`
2. `PLAN.md`
3. 관련 코드/Scene

사용자가 지정한 PLAN.md의 TASK만 수행한다.

---

# Scope Rule

가장 중요한 규칙:

**한 번의 작업에서 지정된 TASK 하나만 수행한다.**

예:

사용자가

`TASK 2.2를 수행해`

라고 하면 TASK 2.2만 수행한다.

TASK 2.3을 미리 구현하지 않는다.

작업이 빨리 끝나더라도 다음 작업으로 진행하지 않는다.

---

# Existing Working Features

다음 기능은 현재 정상 작동하는 것으로 간주한다.

* Player movement
* Jump
* Gravity
* Math formula parser
* Implicit multiplication
* Graph Preview
* Multiple Graphs
* Graph editing
* Graph deletion
* Graph A/B/C reorder
* Line2D graph rendering
* StaticBody2D graph collision
* EDIT / PLAY states
* Coin
* Exit
* Death
* Restart
* Slope system
* MovingHazard
* Stage 1~5
* Stage 5 differentiation mechanic
* Attempt state reset
* Formula restoration on Death/R

이 기능은 작업에 직접 필요한 경우가 아니면 변경하지 않는다.

---

# Coding Rules

Godot 4.7.2 API만 사용한다.

GDScript 변수 타입은 가능한 명시한다.

타입 추론 Warning이 Error가 될 가능성을 고려한다.

예:

좋음:

```gdscript
var stage_index: int = 0
var player: CharacterBody2D
```

필요 이상의 동적 타입 사용을 피한다.

---

# Modification Rules

기존 정상 구조를 최대한 유지한다.

우선순위:

1. 기존 함수 재사용
2. 기존 구조 최소 수정
3. 필요한 작은 함수 추가
4. 필요한 경우에만 새 Script
5. 필요한 경우에만 새 Scene

대규모 리팩터링은 금지한다.

---

# Do Not

다음 작업을 임의로 수행하지 않는다.

* 전체 프로젝트 리팩터링
* 파일 이름 대량 변경
* Scene Tree 대규모 변경
* 새로운 Architecture 도입
* 새로운 Manager 시스템 무단 추가
* 정상 작동하는 코드 재작성
* 사용자 요청에 없는 기능 추가
* 다음 PLAN Task 선행 구현
* 디자인 전면 개편

---

# Graph Physics Rule

그래프는 단순 이미지가 아니다.

실제 물리 지형이다.

기본 구조:

```text
Line2D
+
StaticBody2D
+
CollisionShape2D / SegmentShape2D
```

Collision을 좌표 기반 가짜 판정으로 대체하지 않는다.

---

# Player Physics Rule

그래프 경사와 실제 CharacterBody2D Collision을 이용한다.

45도 이하:

정상 이동.

45도 초과:

미끄러짐.

보이는 Player Polygon은 그래프 기울기에 따라 회전할 수 있다.

Player CollisionShape 자체는 회전시키지 않는다.

---

# State Rules

## EDIT

* Player control disabled
* Graph Collision disabled
* Graph editing enabled

## PLAY

* Player control enabled
* Graph Collision enabled
* 일반 Graph editing disabled

---

# Restart Rule

R:

그래프 관련 기존 규칙을 유지하면서 EDIT 상태 복귀.

Coin과 attempt 상태 초기화.

---

# Death Rule

Death:

PLAY 상태 유지.

Player Respawn.

Coin 초기화.

Attempt 상태 초기화.

MovingHazard 시작 위치 복원.

Stage 5 등의 변형된 Graph는 해당 attempt 시작 시 수식으로 복원.

---

# Stage Rule

현재 Stage 1~5의 퍼즐 내용은 사용자가 명확하게 Stage 변경 작업을 요청하지 않는 이상 변경하지 않는다.

---

# UI Rule

현재 개발 우선순위는 기능이다.

UI는:

* 읽기 쉬움
* 조작 가능
* 화면을 가리지 않음

을 우선한다.

과도한 그래픽 작업은 하지 않는다.

---

# File Reading Rule

Codex 사용량을 줄이기 위해 먼저 TASK와 직접 관련된 파일만 확인한다.

처음부터 프로젝트 전체 파일 내용을 반복해서 읽지 않는다.

관련 파일을 찾지 못한 경우에만 검색 범위를 확대한다.

---

# Testing Rule

수정한 기능과 관련된 테스트만 수행한다.

한 TASK를 구현하기 위해 전체 게임을 반복적으로 테스트하지 않는다.

가능하면 Godot CLI를 이용해:

* Script parse error
* Scene loading error

등을 확인한다.

게임 플레이 감각이 필요한 검증은 사용자에게 테스트 항목을 알려준다.

## Validation Limit

구현 후 반드시 검증한다.

검증 순서:

1. 변경 파일 확인
2. git diff 확인
3. 가능한 경우 Godot CLI로 프로젝트/Scene 로딩 검사
4. GDScript parse error 확인

검증에서 오류가 발견되면 해당 TASK 범위 안에서 수정하고 다시 검증한다.

자동 수정/재검증은 최대 2회까지만 수행한다.

2회 후에도 해결되지 않으면 추가적인 대규모 수정은 하지 않고 작업을 종료한다.

종료 보고에는 반드시 다음을 포함한다.

- 구현 완료 여부
- 실행한 검증 방법
- 검증 성공/실패
- 남아 있는 오류
- 사용자가 Godot에서 직접 확인해야 할 항목

게임 플레이, Collision 감각, UI 배치처럼 CLI로 확실히 검증할 수 없는 항목은 성공했다고 추측하지 말고
"사용자 직접 확인 필요"로 명시한다.

---

# Stop Condition

다음 조건을 만족하면 즉시 해당 작업을 종료한다.

1. 사용자가 지정한 TASK 구현 완료
2. 관련 Script/Scene parse 오류 없음
3. 기존 코드를 불필요하게 변경하지 않음
4. 변경 파일 목록 정리 완료
5. 사용자 테스트 항목 정리 완료

그 이후 PLAN의 다음 TASK로 진행하지 않는다.

---

# Completion Response

작업 완료 후 길게 설명하지 않는다.

다음 형식으로 간단히 보고한다.

```text
TASK X.X 완료

변경 파일
- ...
- ...

구현
- ...
- ...

직접 확인
1. ...
2. ...

다음 TASK는 수행하지 않음.
```

---

# Priority

1. 기존 정상 기능 유지
2. 현재 TASK 완료
3. 오류 방지
4. 최소 수정
5. 토큰/작업량 절약
6. 코드 정리

코드가 조금 더 예쁘더라도 기존 정상 기능을 위험하게 만드는 리팩터링은 하지 않는다.
