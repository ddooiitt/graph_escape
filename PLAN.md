# Graph Escape — Roadmap

기준: **2026-10-05 현재 Repository**. DONE은 해당 기반 구현이 있음을 뜻하며 모든 직접 플레이 검증이 끝났다는 뜻은 아니다. 세부 실행은 [CURRENT_PLAN.md](CURRENT_PLAN.md), 증거와 제한은 [STATUS.md](STATUS.md)를 따른다.

| Phase | 상태 | 도달점 / 남은 범위 |
| --- | --- | --- |
| Core System | DONE | 함수 Parser, 실제 Graph Collision, 편집/Preview/Domain, Player 이동·경사, Item 변형과 attempt 복원 기반 |
| Stage System | DONE | Stage 1~16 등록, 선택·잠금·해금·Clear·Progress 저장 기반 |
| UI/UX | DONE | Home, Stage Select, 공통 Gameplay Workspace, Clear/Pause 및 입력 탐색, Home/Pause 공용 Audio Settings 구현 |
| Puzzle / Stage Refinement | CYCLE CLOSED | Stage 1~13 Cycle은 사용자 지시로 종료. 검증 이력과 미확인 플레이 항목 보존 |
| Remaining Content | DONE (IMPLEMENTATION / AUTOMATED) | Stage 14~16 구현·물리 경로 검증 및 후반 연결 점검 완료. 체감 난이도는 사용자 확인 필요 |
| Audio | DONE (IMPLEMENTATION / AUTOMATED) | BGM 2곡/SFX 8종·Audio Settings 구현 및 관련 자동 검증 완료. 실제 청취·종료 잔여 로그 영향 확인 필요 |
| Multiplayer Prototype / Online Co-op 확장 | CURRENT (MP1/MP2 COMPLETE / MP3 LOCAL CHECKS PASS / LAN-INTERNET PENDING) | 별도 모드의 ENet 2인 Listen Server. MP1 Transport → MP2 Lobby → MP3 실제 네트워크 검증으로 방 생성·참가·Ready 안정화. MP4 규칙 설계·사용자 승인 뒤 MP5 이후 상태 동기화 |
| Polish / Final Polish | TODO | 실제 사용 환경에서 확인된 가독성·조작 불편만 선별하여 마무리. 미확인 직접 플레이·Audio 청취 포함 |
| Regression | TODO | 기존 자동 검증 이력 보존. Stage 1~16·Audio 전체 회귀와 사용자 직접 플레이 잔여 유지. 멀티 변경마다 Single Player 영향 범위 회귀 |
| Build / Presentation | TODO | Export 설정·독립 실행 검증·대표 시연 흐름 준비. 기존 로컬 Build 산출물 존재를 검증 완료로 간주하지 않음 |

현재 사이클은 **Multiplayer Cycle**이다. 사용자 승인으로 기존 Single Player Stage 1~16과 저장/게임플레이를 보존하면서 Online Co-op을 별도 모드로 확장한다. 당장 목표는 두 사람이 방 생성·참가·Ready까지 안정적으로 도달하는 것이며 Gameplay 동기화 완료는 현재 목표가 아니다. MP0 문서 전환, MP1 Transport와 MP2 2인 Lobby/Ready 구현·localhost 검증을 완료했다. **MP3 로컬 회귀/환경 조사만 완료했으며 MP3는 미완료**다. 실제 두 PC LAN 및 가능하면 서로 다른 네트워크 직접 IP 검증이 남았다. 다음 실행 범위는 **MP3 잔여 실제 네트워크 검증**이며 MP4로 넘어가지 않는다. Ready 완료는 Gameplay 시작을 의미하지 않는다.

기본 방향은 Godot 4.7.2 Stable ENet, Host authoritative, Host PC가 서버이자 Player 1인 2인 Listen Server, MP1 기본 UDP 7777과 IP 직접 입력 Join이다. localhost/LAN/공인 IP/가상 LAN IP를 동일 Join 구조로 취급한다. Hamachi/Tailscale 전용 코드, 전용 서버·Relay·Matchmaking·Room Code 서버·NAT Punch-through 및 모든 제한 환경 우회는 현재 범위 밖이다. 멀티 전용 규칙/맵·Graph 공유·EDIT/PLAY는 MP4에서 처음 결정하고 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.

기존 마무리 흐름인 **전체 Regression → 사용자 직접 플레이/청취 → 재현 문제의 최종 Polish → Build Readiness / Presentation**은 유지한다. 이전 Cycle의 F 전체 Regression, G 직접 플레이/청취, H 최종 Polish/Build 잔여는 완료로 바꾸지 않고 이 Roadmap에서 관리한다. 새 기능 범위와 실행 순서는 사용자 지정 Batch를 따르며 자동 진행하지 않는다. 이전 PHASE/TASK 및 종료된 Cycle Batch 번호는 이력이며 현재 실행 명령으로 사용하지 않는다.
