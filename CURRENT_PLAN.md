# Current Plan — Stage 1~13 Puzzle & Difficulty Refinement

## 작업 원칙

Stage를 바로 수정하기 전에 현재 배치를 먼저 분석한다.

현재 Scene과 실제 Gameplay를 Source of Truth로 사용한다.

과거 Stage 의도보다 현재 플레이 결과를 우선한다.

한 번에 Stage 13개를 무작정 수정하지 않는다.

분석 → 조정안 → 최소 수정 → 검증 순서로 진행한다.

---

## Batch A 잔여 — Stage 1 Difficulty Audit

**추천 모델: GPT-6.1 Sol Medium**

Stage 2~13은 사용자 지정 Audit 범위로 검토했고 결과는 [STATUS.md](STATUS.md)에 기록했다. Stage 1은 해당 요청에서 제외했으며 별도 요청이 있을 때만 분석한다. 현재 Scene/Physics를 기준으로 핵심 퍼즐, Coin 전체 수집 우회, 장애물 역할, 권장 Graph 수와 KEEP/MINOR/REWORK를 판단한다. 함수 제한이나 특정 정답 강제는 제안하지 않는다.

### 완료 조건

Stage 1의 별도 Difficulty Audit가 요청된 경우만 전체 진행 곡선과 대조한다. 2026-10-04 최종 Regression에서는 Stage 1 기존 동작·전체 Coin·Clear 경로만 확인했다. 현재는 Batch G 직접 플레이와 재현된 문제 처리가 남았으며 Audit를 자동 진행하지 않는다.

---

## Batch B — Early Stage Refinement

**추천 모델: GPT-6.1 Sol Medium**

초반 Stage들을 조정한다.

Stage 2/3/4의 지정 배치 조정과 물리 경로 검증은 완료했다. 사용자 직접 플레이 확인만 남았다. Stage 1은 별도 지정 없이는 수정하지 않는다.

목표:

- Graph 입력 방법 이해
- Graph가 실제 발판이라는 개념 학습
- Coin과 Exit 관계 이해
- 지나친 난이도 방지
- 단순하지만 퍼즐 의도는 존재

초반부터 복잡한 Hazard나 Item 조합을 억지로 추가하지 않는다.

필요한 경우에만 다음을 최소 수정한다.

- Coin 위치
- Exit 위치
- Hazard 위치
- Spawn
- Bounds
- recommended_graph_count

기존 정상 Scene 구조는 유지한다.

---

## Batch C — Middle Stage Refinement

**추천 모델: GPT-6.1 Sol Medium**

중반 Stage에서는 단순히 Exit에 도달하는 것보다 Graph 형태와 여러 경로를 고려하게 한다.

Stage 5/6/7/8의 지정 배치 조정과 물리 경로 검증은 완료했다. 사용자 직접 플레이 확인만 남았다. Stage 9는 KEEP 판단을 직접 플레이로 확인한다.

중점 검토:

- Graph 2개 활용 가치
- 경사
- 장애물 회피
- Coin 고득점 경로
- Domain의 선택적 활용
- Moving Hazard가 있는 경우 Graph 설계와의 관계

Graph 2개가 자연스럽게 필요한 Stage에서는:

- recommended_graph_count = 2를 기준으로 검토
- 2개 사용까지 정상 점수
- 3개 이상부터 Graph 수 감점

단, 기존 점수 시스템 구조를 먼저 확인하고 중복 시스템을 만들지 않는다.

---

## Batch D — Late Stage Refinement

**추천 모델: GPT-6.1 Sol Medium**

후반 Stage에서는 이미 배운 시스템을 조합하도록 한다.

Stage 10/11/12의 지정 배치 조정과 물리 경로 검증은 완료했다. Stage 11은 적분 사용/미사용, Stage 12는 Item 미사용/미분/적분 세 경로의 전체 Coin 수집·Clear를 확인했다. 사용자 직접 플레이 확인만 남았다. Stage 13은 KEEP 판단을 직접 플레이로 확인한다.

중점 검토:

- 미분 Item
- 적분 Item
- 방향/중력 관련 Item
- Moving Hazard
- 여러 Graph
- 좁은 공간
- 고난도 Coin 경로

Item을 사용하지 않으면 무조건 클리어 불가능하도록 만드는 것보다, Item 사용이 더 효율적인 전략이 되도록 우선 설계한다.

단, 해당 Stage의 핵심 기믹상 사용이 필요한 경우에는 실제 플레이 가능성을 기준으로 판단한다.

Stage 13까지 난이도가 갑자기 급증하거나 지나치게 쉬워지지 않도록 한다.

---

## Batch E — Graph Count / Score Validation

**추천 모델: GPT-6.1 Sol Medium**

현재 Graph 사용 수 기반 점수 계산 구조를 확인한다.

Stage 3/6/7/8/12의 계산식에서 2개까지 효율 점수 만점, 3개부터 감점을 확인했고 실제 두 Graph 전체 수집·Clear도 검증했다. Stage 2/4/5/10/11은 추천 1개를 유지하고 한 Graph 전체 수집·Clear를 확인했다. Stage 7 최대 Graph는 기존 2이므로 3개 결과는 계산식 검사다. EDIT Graph Count UI는 추천 수 재사용·추가/삭제 갱신·색상·H 연동을 검증했다. 나머지 Stage와 전체 진행 곡선에 맞춘 권장 수 검증이 남았다.

새 점수 시스템을 무작정 만들지 않는다.

Stage별 권장 Graph 개수를 실제 퍼즐 구조와 맞춘다.

특히 Graph 2개가 자연스러운 Stage에서:

- 1개: 가능하면 높은 효율 플레이로 인정 가능
- 2개: 정상 점수
- 3개 이상: Graph 개수 감점 시작

이라는 정책이 실제 결과 계산에 반영되는지 확인한다.

Stage마다 무조건 recommended_graph_count = 2로 설정하지 않는다.

퍼즐 설계에 따라 1 또는 2 이상을 결정한다.

---

## Batch F — Full Stage Regression

**추천 모델: GPT-6.1 Sol Medium**

2026-10-04 지정 최종 자동 Regression을 완료했다. Stage 1~13 모두 실제 물리 이동으로 전체 Coin 수집·Clear·100점 경로를 확인했다. 최근 수정 Stage의 Item 사용/미사용 경로와 Stage 13 Domain/중력/천장 이동도 검증했다.

기존 주요 테스트에서 Parser/미분/적분/중력, Graph Add/Edit/Delete·Domain, Hazard·Death/R/Pause/Clear, Home/Stage Select/Progress, 키보드/마우스/Focus, Physics/World visual을 확인했다. EDIT Graph Count·색상·H 도움말, 전 Stage 추천 수/점수, parse 및 diff --check도 PASS다. 실행 명령과 제한은 [STATUS.md](STATUS.md)를 따른다.

게임 코드·Scene의 추가 수정은 없었다. 기존 테스트의 EDIT 높이 기준을 Graph Count 행에 맞추고 Stage 1/9/13 실제 경로 테스트를 보완했다. 실제 화면 가독성·체감 난이도·진행 곡선은 Batch G가 남았다. 이후 재현된 문제를 수정하면 관련 검사만 다시 실행한다.

---

## Batch G — Human Playtest

**담당: 사용자 직접 플레이**

자동 테스트로 판단할 수 없는 부분을 직접 확인한다.

ESC Navigation / Home 종료 확인 UI는 구현·자동 검증을 완료했다. 남은 직접 확인은 평소 창 크기/전체 화면의 Overlay 배치·명암·한글 가독성·빨간 종료/Mint 계속하기·노란 Focus 식별 및 실제 키보드/마우스 왕복이다. 결과 근거는 [STATUS.md](STATUS.md)를 따른다.

각 Stage에서 기록:

- 클리어 난이도
- Coin 전체 획득 난이도
- 가장 쉽게 떠오른 함수
- Graph 몇 개를 사용했는지
- 의도치 않은 쉬운 우회 경로
- 지나치게 어려운 Coin
- Hazard가 의미 있게 작동하는지
- 경사/점프 조작감
- 재미없는 구간
- 불합리한 구간

특히 모든 Coin을 단순 직선이나 상수함수 하나로 쉽게 획득할 수 있는지 확인한다.

발견한 문제를 Stage별로 기록한다.

---

## Batch H — Playtest Fixes

**기본 추천 모델: GPT-6.1 Sol Medium**

2026-10-04 Batch H: 직접 플레이에서 Stage 대부분이 Graph 1개로 클리어되는 결과를 반영해 추천 수를 조정했다. Stage 3/6/7/8/12/13은 2→1, 기존 1개 추천은 유지했다. max_graph_count, 배치·Physics, Score 구조는 그대로다. 전 Stage 점수, EDIT Graph Count 및 Stage 경로 회귀를 재검증했다. 자세한 결과와 직접 확인 항목은 [STATUS.md](STATUS.md)를 따른다.

Human Playtest에서 실제로 확인된 문제만 수정한다.

단순 위치/수치 조정만 반복되는 경우:

**GPT-6 Luna Medium 사용 가능**

Physics / Collision / 상태 전환 문제인 경우에만:

**GPT-6.1 Sol High**

를 사용한다.

추측으로 대규모 수정하지 않는다.

---

# 모델 사용 원칙

이번 사이클에서는 Astra를 사용하지 않는다.

기본:
- Stage 분석 / 퍼즐 판단 → GPT-6.1 Sol Medium
- Stage Scene 및 배치 수정 → GPT-6.1 Sol Medium
- 반복적인 좌표/텍스트/소규모 배치 조정 → GPT-6 Luna Medium
- 실제 Physics / Collision 버그 → GPT-6.1 Sol High

GPT-6.1 Sol Extra High 및 GPT-6 Astra는 사용하지 않는다.

---

# 최종 완료 조건

Stage 1~13이 다음 조건을 만족하면 이번 Current Cycle을 종료한다.

1. 모든 Stage 클리어 가능
2. 함수 강제 제한 없음
3. 각 Stage에 분명한 퍼즐 역할 존재
4. Coin 배치가 고득점 전략을 만들어냄
5. 여러 Graph가 필요한 Stage에서는 2개 사용을 불필요하게 감점하지 않음
6. 3개 이상의 Graph 남용에는 적절한 점수 불이익 존재
7. 장애물이 단순 방해물이 아니라 Graph 설계에 영향을 줌
8. Stage 난이도가 전체적으로 점진적으로 상승
9. 기존 Item / Domain / UI / Physics 정상
10. 자동 Regression 통과
11. 사용자 직접 플레이 검증 완료
