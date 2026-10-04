# Current Goal — Multiplayer Cycle / Transport & Lobby

전환일: **2026-10-05**. 사용자 승인으로 다음 개발 사이클을 온라인 2인 멀티플레이 기반 구축으로 전환한다. 기존 Stage 14~16 및 Audio 구현·검증 이력은 [STATUS.md](STATUS.md)에 보존한다. 이전 사이클의 전체 Regression·사용자 직접 플레이/청취·최종 Polish/Build 잔여는 [PLAN.md](PLAN.md)에 유지하며 완료로 선언하지 않는다.

## 당장 목표

**두 사람이 방을 만들고 참가하고 Ready 상태까지 안정적으로 도달하는 것.** 먼저 최소 ENet 통신과 2인 Lobby를 구축하고 실제 네트워크에서 검증한다. Gameplay 상태 동기화 완료는 현재 사이클의 완료 목표가 아니다.

## 기본 방향

- 기존 Single Player Stage 1~16과 저장/게임플레이를 보존한다. Online Co-op은 별도 모드다.
- Godot **4.7.2 Stable**의 ENet 기반 Host/Join, **2인 Listen Server**를 사용한다. Host PC가 서버이자 Player 1, Client가 Player 2다.
- 공유 상태는 **Host authoritative** 원칙으로 처리하고 Client 요청과 Host 확정 상태를 구분한다.
- MP1 기본 포트는 **UDP 7777**이며 Join은 **IP 직접 입력**으로 시작한다. localhost / LAN / 공인 IP / 가상 LAN IP를 동일 Join 구조로 취급한다.
- Hamachi/Tailscale 전용 코드는 만들지 않는다. 전용 서버, Relay, Matchmaking, Room Code 서버, NAT Punch-through는 현재 범위 밖이다. 모든 네트워크 제한을 게임이 우회하는 것은 목표가 아니다.
- 멀티 전용 규칙/맵·Graph 공유 방식·EDIT/PLAY 정책은 미확정이다. MP4 설계와 사용자 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.
- 기존 실제 Player Physics/Graph Collision, Single Player EDIT/PLAY·Death/R·Item·Save/Progress·Clear/Pause 규칙을 보존한다. UI는 [UI_GUIDE.md](UI_GUIDE.md)를 따른다.

## 현재 사이클 완료 기준

1. Host 생성, Join, 연결·해제와 Ping-Pong을 localhost `127.0.0.1` 두 프로세스로 검증한다.
2. Host와 Player 2가 같은 Lobby에서 Host/Client 표시와 양쪽 Ready 상태를 일관되게 확인한다. Ready는 Lobby 준비 상태이며 Gameplay 시작 규칙은 아직 정하지 않는다.
3. 방 전체 종료는 Host만 수행한다. Client 퇴장, Host 종료 및 예기치 않은 연결 해제를 안전하게 처리하고 남은 연결/Ready 상태를 정리한다.
4. 같은 LAN에서 검증하고 가능하면 서로 다른 네트워크에서 직접 IP 연결을 확인한다. localhost/LAN/인터넷 결과, 게임 로직 오류, 방화벽/NAT·환경 제한과 미실행 범위를 구분해 기록한다.
5. 변경 영향 범위의 Single Player 회귀를 확인하고 기존 저장을 보호한다. 두 PC의 실제 화면/Ready/연결 해제 경험은 자동 검증과 구분한다.

MP1 Transport와 MP2 2인 Lobby/Ready 구현·localhost 두 프로세스 검증을 완료했다. 방 생성·참가·양쪽 Ready 변경·퇴장/재입장·Host 종료 및 3번째 접속 거부를 확인했다. **MP3 로컬 회귀/환경 조사 완료, LAN/인터넷/가상 LAN 검증은 미실행으로 MP3는 미완료**다. 두 PC LAN 및 가능하면 다른 네트워크 직접 IP 검증이 남았다. 실행은 [CURRENT_PLAN.md](CURRENT_PLAN.md)의 MP3부터 한 Batch씩 별도 요청으로 수행한다. 실제 결과·실행 방법·localhost 한계는 [STATUS.md](STATUS.md)의 MP1/MP2 및 최신 MP3 기록을 따른다. MP4와 MP5 이후는 기반 검증 뒤의 후속 단계이며 현재 완료 목표에 포함하지 않는다. 큰 Roadmap은 [PLAN.md](PLAN.md), 최종 목표는 [GOAL.md](GOAL.md)를 따른다.
