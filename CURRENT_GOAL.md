# Current Goal — Multiplayer Cycle / MP8B2 완료·직접 확인 잔여

기준: **2026-10-05**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 확정 규칙/남은 범위는 [CURRENT_PLAN.md](CURRENT_PLAN.md), 구현·실행 근거는 [STATUS.md](STATUS.md)를 따른다.

## 현재 남은 목표

MP8B2의 Client P2 실제 물리 예측·Host ACK/reconciliation/replay·Client P1 시각 보간을 실제 두 PC에서 확인한다. localhost와 **SIMULATED LATENCY** RTT80/100ms·jitter/순서 역전 자동 검증은 실제 인터넷 Gameplay 검증을 대신하지 않는다. MP8B1.5 Ivory/ownership 색·PLAY presentation과 조작감의 사용자 확인도 남는다.

- 실제 두 PC LAN/인터넷에서 A/D·방향키·Space/Up, 양쪽 Graph 착지/경사·중앙 통과, 작은 보정의 화면 체감/P1 보간·입력 끊김 후 Host 정지, disconnect/Host 종료·새 session을 확인한다.
- 연속 입력은 reliable channel1이므로 장시간 손실 시 backlog 가능성이 있다. Host 250ms expiry와 Client 120-step history 한도/명시적 session 종료를 확인하며 제한 환경 우회를 목표로 삼지 않는다.
- 실제 장치 Audio 청취·전체 SP Regression/직접 Stage 1~16 플레이·Polish/Build의 이전 잔여를 유지한다. 이미 실행한 영향 범위 회귀를 전체 Stage Clear로 확대하지 않는다.

## 보존할 기반과 범위 경계

Host=P1 listen server가 두 CharacterBody2D의 최종 권한을 갖는다. Client는 P2 input intent만 제출하고 동일 공통 Physics로 예측한다. Graph는 실제 StaticBody2D/SegmentShape2D, SP 45도/급경사/끼임·Save/Stage 1~16을 보존한다. MP3의 인터넷 Ping 약 82ms는 Transport/Lobby 사용자 보고이며 최신 Gameplay 직접 검증 결과가 아니다.

이번 구현 범위는 MP8B2까지다. EDIT UI redesign/Formula Composer/Stage 2/Coin/Exit/Clear/Death/Respawn/R/Item/Co-op Pause/상호 Collision/Camera follow/새 맵은 시작하지 않는다. 후속 규칙·Batch는 별도 요청을 따른다. commit/push·다음 Batch 자동 진행 없음.
