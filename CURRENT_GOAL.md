# Current Goal — Multiplayer Cycle / MP9A 완료·직접 확인 잔여

기준: **2026-10-05**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 다음 남은 범위는 [CURRENT_PLAN.md](CURRENT_PLAN.md), 구현·실행 근거는 [STATUS.md](STATUS.md)를 따른다.

## 현재 남은 목표

MP9A Shared Coin / Individual Exit / Joint Clear / Status HUD는 구현과 localhost 두 프로세스 검증을 완료했다. 사용자 보고의 **MP8B2 실제 두 PC LAN Gameplay 정상**은 반영하며, MP9A의 LAN/인터넷 검증 결과로 확대하지 않는다.

- 실제 두 PC에서 팀 Coin 동기화·두 탈출 순서·탈출한 Player 숨김·남은 Player 조작·공동 Clear와 HUD 한글/ownership 표시를 직접 확인한다. OS 한글 IME 조합·12자 이름의 실사용 가독성도 직접 확인 대상이다.
- 인터넷 Gameplay·장시간 손실/backlog·예측 보정/보간 체감 검증은 남는다. SIMULATED RTT80/100ms 자동 PASS는 실제 인터넷 Gameplay PASS가 아니다.
- 후속 MP9B의 지정 방향은 **개인 낙사/Spawn Respawn + Follow Camera**다. 구현은 이번 범위 밖이며 별도 실행 요청을 기다린다. MP9C 공동 R Toggle/양쪽 요청 시 EDIT, Formula Composer/EDIT UX도 후속 범위다.
- 이전 SP 전체 Regression/Stage 1~16 직접 플레이·Audio 청취·Polish/Build 잔여는 유지한다.

## 보존할 기반

Host=P1은 두 실제 CharacterBody2D와 Coin/Exit/Clear의 최종 authority다. Client P2는 기존 공통 Physics 예측/ACK replay, P1은 시각 보간을 사용한다. Graph는 실제 StaticBody2D/SegmentShape2D이며 SP Stage 1~16·Save·45도/급경사·Parser/Editor를 보존한다. PLAY는 Ivory/고정 자기 영역 Camera/전체 창, 최소 상태 HUD만 표시한다.

**MP9B 자동 진행 및 commit/push 없음.** Death/Hazard/R/Pause/Score/Item/Stage 2/Composer/EDIT redesign은 미구현이다.
