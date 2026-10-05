# Current Goal — Multiplayer Cycle / MP6 공동 EDIT 기반 완료·MP7 잔여

기준: **2026-10-05**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 확인 이력은 [STATUS.md](STATUS.md)를 따른다. 이전 Stage 14~16/Audio·전체 Regression·직접 플레이/청취·Polish/Build 잔여는 그대로 보존한다.

## 현재 목표

**검증된 2인 Transport/Lobby 위에 구현할 작은 Online Co-op Gameplay 규칙을 비교하고 사용자 승인을 받는 것.** MP4 사용자 결정은 [CURRENT_PLAN.md](CURRENT_PLAN.md)에 텍스트로 확정했고 MP5 이름/Host 선택·Lobby Fade 전환 범위는 사용자 승인으로 구현했다. MP6 별도 테스트 Stage 로드·양쪽 loaded/Fade 확인 후 공동 EDIT UI 기반을 구현/localhost 검증했다. 다음 MP7 Graph 범위와 나머지 Gameplay 규칙은 결정 대기다. PDF는 참고자료이며 최종 명세가 아니다. Gameplay 구현 완료나 기존 Player/Graph/Stage 네트워크화가 이번 목표가 아니다.

## 확인된 기반 / 보존할 원칙

- MP1/MP2 localhost 구현/회귀 PASS. 사용자 직접 보고로 MP3 localhost·같은 LAN 두 PC 역할 교환/Ping-Pong/Lobby/Ready·서로 다른 네트워크 공인 IP Direct Join/Ready PASS, 인터넷 Ping 약 82ms 확인. **MP3 네트워크 기반 검증 완료**, Gameplay 지연/물리 검증 완료는 아님.
- 일반 공유기 Host + UDP 7777 포트포워딩/Direct IP를 현재 기준으로 유지한다. 휴대폰 핫스팟 Host는 공식 지원 대상에서 제외한다. 모든 방화벽/NAT 환경 성공을 보장하지 않으며 가상 LAN/원격 종료·장시간 검사 결과를 추가 추정하지 않는다.
- Godot 4.7.2 Stable ENet 2인 Listen Server(Host = 서버 + P1), Host authority, Client 요청/확정 상태 구분을 유지한다. Relay·Matchmaking·Steam·NAT Punch-through·전용 서버·Hamachi/Tailscale 전용 코드 제외.
- 기존 Single Player Stage 1~16·Save·실제 CharacterBody2D/45도 경사·Graph Collision·EDIT/PLAY·Death/R·Item 규칙을 보존한다. Online Co-op은 별도 모드이며 차이는 승인할 설계로만 명시한다.

## MP4 완료 조건

1. Stage/Spawn·Graph 권한·공동 phase/Ready·카메라·Coin/Exit·Death/R·Item·Graph 수/점수 후보와 장단점을 비교한다.
2. Host 확정 상태와 로컬 UI/이동 예측을 구분하고 약 80~100ms 지연 대응의 검증 범위를 정한다.
3. MP5 이후를 작은 Batch로 나누고 **사용자가 기본 규칙과 구현 순서를 승인한다**.

MP5/MP5.1 완료 기반 위에 MP6를 구현했다. Host STAGE 1 확정 → 양쪽 Fade Out/동일 별도 테스트 Scene 로드 → 양쪽 loaded → 공동 EDIT 준비/Fade In → 양쪽 완료 후 입력 활성. Editor UI/좌표 Grid만 재사용하며 수식/Domain은 로컬 draft, Graph 생성/확정·PLAY·Player 없음. STAGE 2는 미구현 placeholder/진입 잠금이다. localhost 두 창·로드 실패 주입/로딩 중 Client 해제/재시도·기존 영향 범위 회귀 통과, UI 크기/Fade 마우스 보완 2/2회 사용. MP6 LAN/인터넷/장시간/실제 파일 손상·timeout 검사는 미실행이다.

현재 남은 범위는 MP7 각자 1개 교차 Graph·수식/Domain/완료 상태 동기화의 권한·유효성·수정 처리와 실제 영역/PLAY UX를 작은 Batch로 확정하는 것이다. Player 이동/Physics·Coin/Death/Exit/Item 규칙은 별도 후속 범위다. MP7은 요청 전 시작하지 않는다. 기존 자동 추가 창 cleanup 오류는 이번 두 창 검사에서 미재현했지만 미해결 제한으로 유지한다. Fade/Editor 가독성·로컬 draft/ESC/재입장은 사용자 직접 확인 대상이다. SP 1~16/Save/Physics/Graph/Item은 보존한다.
