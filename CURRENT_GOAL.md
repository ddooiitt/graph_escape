# Current Goal — Multiplayer Cycle / MP9B 완료·직접 확인 잔여

기준: **2026-10-06**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 다음 남은 범위는 [CURRENT_PLAN.md](CURRENT_PLAN.md), 구현·실행 근거는 [STATUS.md](STATUS.md)를 따른다.

## 현재 남은 목표

MP9B 공통 Exit 1개 / 개인 낙사·Spawn Respawn / Local Player Follow Camera는 구현과 localhost 두 프로세스 검증을 완료했다. 사용자 보고의 **MP8B2 실제 두 PC LAN Gameplay 정상**은 반영하며, MP9A/MP9B의 LAN/인터넷 검증 결과로 확대하지 않는다.

- 실제 두 PC에서 공유 Exit의 두 탈출 순서/동시 진입·개인/동시 낙사·Coin 유지·P2 새 입력/점프·P1 Spawn 보간 초기화·로컬 Camera follow/bounds/탈출 후 정지/Respawn 정렬을 직접 확인한다. HUD 한글/ownership·OS 한글 IME 조합·12자 이름의 실사용 가독성도 직접 확인 대상이다.
- 인터넷 Gameplay·장시간 손실/backlog·예측 보정/보간 체감 검증은 남는다. SIMULATED RTT100ms 자동 PASS는 실제 인터넷 Gameplay PASS가 아니다.
- 후속 지정 방향은 **MP9C 공동 R Toggle/양쪽 요청 시 EDIT**다. 구현은 별도 실행 요청을 기다린다. Warm UI 시각 Batch는 완료했고, 활성 Formula Composer/EDIT 입력 UX는 후속 범위다.
- 이전 SP 전체 Regression/Stage 1~16 직접 플레이·Audio 청취·Polish/Build 잔여는 유지한다.

## 보존할 기반

Host=P1은 두 실제 CharacterBody2D와 Coin/공유 Exit/Clear/개인 Death·Respawn의 최종 authority다. Client P2는 기존 공통 Physics 예측/ACK replay, P1은 시각 보간을 사용하며 slot generation으로 이전 생명 입력/상태를 거부한다. Graph는 실제 StaticBody2D/SegmentShape2D이며 SP Stage 1~16·Save·45도/급경사·Parser/Editor를 보존한다. PLAY는 Ivory/자기 Player Follow Camera/전체 창, 최소 상태 HUD만 표시한다.

**MP9C 자동 진행 및 commit/push 없음.** Hazard Death/R/Pause/Score/Item/Stage 2/활성 Composer 입력 UX는 미구현이다.

- Warm UI 직접 확인 잔여: Home/Hosting·Join·2인 Lobby/Stage1 Preview/EDIT 비활성 Composer/PLAY 이름·상태 HUD의 실제 가독성·IME·마우스/Focus. 자동 두 해상도 렌더와 비-headless MP9B는 PASS, 추가 headless fresh EDIT 시점 검사는 실패 이력으로 STATUS에 유지한다.
