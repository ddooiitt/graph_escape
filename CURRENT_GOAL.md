# Current Goal — Stage 1~13 Puzzle & Difficulty Refinement

## 목표

현재 구현된 Stage 1~13을 실제 플레이 기준으로 검토하고, 각 Stage가 Graph Escape의 핵심인 **함수 그래프를 이용한 경로 설계 퍼즐**로 작동하도록 난이도와 배치를 조정한다.

이번 사이클에서는 신규 Stage를 추가하지 않는다.

기존 Stage 1~13의 완성도를 먼저 높인 뒤 신규 Stage 제작으로 넘어간다.

## 핵심 설계 원칙

### 1. 함수 사용 제한 없음

Stage별 함수/연산자 강제 제한을 사용하지 않는다.

플레이어는 현재 지원되는 함수를 자유롭게 사용할 수 있다.

특정 함수를 입력해야만 클리어되는 수학 문제 형태로 설계하지 않는다.

대신 다음 요소를 이용해 자연스럽게 다양한 그래프 사용을 유도한다.

- Coin 위치
- 장애물 위치
- Graph 개수
- 경사
- 플레이어 크기
- Graph 사이 통과 공간
- 이동 거리
- 위험 구간
- 고득점 경로

### 2. 클리어와 고득점 경로를 구분

단순한 직선이나 쉬운 함수 하나로 Exit까지 도달하는 것은 반드시 막지 않아도 된다.

하지만 지나치게 단순한 Graph만 사용하면 모든 Coin을 획득하기 어렵도록 배치한다.

플레이어가 다음을 선택할 수 있게 한다.

- 쉬운 클리어
- 일부 Coin 획득
- 여러 Graph를 활용한 고득점 클리어

### 3. Graph 개수와 점수

Stage가 현실적으로 Graph 2개 사용을 요구하거나 2개 사용이 가장 자연스러운 경우:

- Graph 2개까지는 정상 점수
- Graph 3개부터 Graph 사용 수에 따른 감점

즉 2개 Graph가 필요한 퍼즐에서 2개 사용 자체를 불이익으로 만들지 않는다.

Stage별 권장 Graph 개수는 실제 퍼즐 구조를 기준으로 설정한다.

Graph 1개가 자연스러운 Stage는 기존 난이도와 진행 목적을 고려해 별도로 판단한다.

### 4. 장애물은 함수 선택에 의미를 부여

장애물은 단순히 Player를 죽이기 위한 배치가 아니라 Graph 경로 설계에 영향을 주도록 한다.

검토 대상:

- Ground
- Static Hazard
- Moving Hazard
- 낙사 영역
- 좁은 통로
- 높은/낮은 Coin
- Exit 접근 경로
- Graph와 장애물 사이 공간

장애물이 특정 수식 하나만 강요하지 않도록 한다.

### 5. 실제 Physics를 기준으로 한다

퍼즐의 가능 여부는 단순 좌표 계산이 아니라 실제 Player Physics와 Collision을 기준으로 판단한다.

특히 다음을 고려한다.

- 45도 경사
- 급경사 미끄러짐
- Player Collision 크기
- Graph 사이 간격
- Jump 가능 거리
- Moving Hazard
- Graph Collision
- 낙사 Bounds

Player Physics 자체는 명확한 버그가 없는 한 이번 사이클에서 변경하지 않는다.

## Stage 진행 곡선

Stage 1~13 전체가 점진적으로 복잡해져야 한다.

초반:
- Graph 입력과 기본 이동 이해
- Coin과 Exit 이해
- 단순 경로 설계

중반:
- 여러 Graph 활용
- 장애물 회피
- 경사와 Graph 형태 고려
- Domain 활용 선택지
- Item 활용

후반:
- 여러 시스템의 조합
- 미분/적분
- Moving Hazard
- 공간 제약
- 고득점을 위한 복합 경로 설계

단순히 Stage 번호가 높다는 이유로 장애물 수만 늘리지 않는다.

## 이번 사이클 완료 기준

2026-10-04 Batch H에서 Human Playtest 결과를 반영해 기존 2개 추천 Stage 6개의 추천 수를 1로 낮췄다. 변경/점수/회귀 결과와 남은 직접 확인 항목은 [STATUS.md](STATUS.md)에 기록했다.

현재 남은 범위는 사용자 직접 플레이의 난이도·진행 곡선·UI 가독성 확인과 재현된 문제 처리다. 2026-10-04 최종 자동 Regression에서 Stage 1~13 전체 Coin·실제 Clear 경로, 주요 공통 시스템·Item·UI·Progress·추천 Graph 수/점수를 확인했다. [STATUS.md](STATUS.md)에 증거와 Stage별 직접 확인 항목을 기록했다. Stage 1은 기존 동작 회귀만 검증했으며 별도 Difficulty Audit는 요청이 있을 때만 수행한다. 자동 PASS로 전체 사이클 또는 사용자 직접 플레이 완료를 선언하지 않는다.

- Stage 1~13을 모두 검토
- 각 Stage의 역할과 난이도를 설명할 수 있음
- 지나치게 쉬운 Coin 획득 경로 검토
- 직선 하나로 모든 Coin을 쉽게 획득할 수 있는 Stage 최소화
- 장애물 배치가 Graph 설계와 연결됨
- 필요한 Stage의 Coin / Hazard / Exit / Spawn / Bounds 조정
- 필요한 Stage의 권장 Graph 개수 재설정
- 2 Graph가 필요한 Stage는 3개부터 감점되도록 점수 기준 확인
- 함수 강제 제한 없음
- 기존 Item / Domain / Graph Editor 기능 유지
- Stage 1~13 전부 클리어 가능
- 주요 자동 Regression 통과
- 사용자 직접 플레이 검증 완료

ESC Navigation / Home 종료 확인의 구현·자동 검증은 2026-10-04 완료했다. 해당 UI의 남은 범위는 실제 색상·배치·한글/Focus 가독성과 사용자 입력 경험 확인이다. 증거는 [STATUS.md](STATUS.md)를 따른다.

## 이번 사이클에서 하지 않는 것

- 신규 Stage 생성
- 신규 함수 추가
- 신규 Item 추가
- Player Physics 재설계
- Graph Collision 구조 재설계
- UI 전체 리디자인
- Audio 작업
- Steam/GitHub 배포 작업
- 대규모 코드 리팩터링
