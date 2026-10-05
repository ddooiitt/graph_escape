# Current Goal — Multiplayer Cycle / MP5.1 입력 정리 완료·후속 범위

기준: **2026-10-05**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 확인 이력은 [STATUS.md](STATUS.md)를 따른다. 이전 Stage 14~16/Audio·전체 Regression·직접 플레이/청취·Polish/Build 잔여는 그대로 보존한다.

## 현재 목표

**검증된 2인 Transport/Lobby 위에 구현할 작은 Online Co-op Gameplay 규칙을 비교하고 사용자 승인을 받는 것.** MP4 사용자 결정은 [CURRENT_PLAN.md](CURRENT_PLAN.md)에 텍스트로 확정했고 MP5 이름/Host 선택·Lobby Fade 전환 범위는 사용자 승인으로 구현했다. 나머지 Gameplay 규칙과 MP6 범위는 결정 대기다. PDF는 참고자료이며 최종 명세가 아니다. Gameplay 구현 완료나 기존 Player/Graph/Stage 네트워크화가 이번 목표가 아니다.

## 확인된 기반 / 보존할 원칙

- MP1/MP2 localhost 구현/회귀 PASS. 사용자 직접 보고로 MP3 localhost·같은 LAN 두 PC 역할 교환/Ping-Pong/Lobby/Ready·서로 다른 네트워크 공인 IP Direct Join/Ready PASS, 인터넷 Ping 약 82ms 확인. **MP3 네트워크 기반 검증 완료**, Gameplay 지연/물리 검증 완료는 아님.
- 일반 공유기 Host + UDP 7777 포트포워딩/Direct IP를 현재 기준으로 유지한다. 휴대폰 핫스팟 Host는 공식 지원 대상에서 제외한다. 모든 방화벽/NAT 환경 성공을 보장하지 않으며 가상 LAN/원격 종료·장시간 검사 결과를 추가 추정하지 않는다.
- Godot 4.7.2 Stable ENet 2인 Listen Server(Host = 서버 + P1), Host authority, Client 요청/확정 상태 구분을 유지한다. Relay·Matchmaking·Steam·NAT Punch-through·전용 서버·Hamachi/Tailscale 전용 코드 제외.
- 기존 Single Player Stage 1~16·Save·실제 CharacterBody2D/45도 경사·Graph Collision·EDIT/PLAY·Death/R·Item 규칙을 보존한다. Online Co-op은 별도 모드이며 차이는 승인할 설계로만 명시한다.

## MP4 완료 조건

1. Stage/Spawn·Graph 권한·공동 phase/Ready·카메라·Coin/Exit·Death/R·Item·Graph 수/점수 후보와 장단점을 비교한다.
2. Host 확정 상태와 로컬 UI/이동 예측을 구분하고 약 80~100ms 지연 대응의 검증 범위를 정한다.
3. MP5 이후를 작은 Batch로 나누고 **사용자가 기본 규칙과 구현 순서를 승인한다**.

MP5 이름(trim/1~12자/빈 이름 금지/중복 허용·세션용)·양쪽 Ready/Fade Stage Select·Host 선택/Client 동기화·ENTER 입력 기록만 구현했다. 필수 localhost pair/기존 영향 범위 회귀/parse/Scene 검증 PASS. 추가 창 렌더 검사의 Home 복귀 테스트 종료 오류는 남아 있으며 MP5 실제 두 창 GUI/Fade/입력 정상과 종료 메모리 오류 미재현은 사용자 직접 보고로 확인했다. 자동 추가 창 cleanup 오류는 해결 완료가 아니다. MP5.1 Carousel/입력·localhost 회귀 완료, 새 Carousel 조작감/가독성은 직접 확인 대상이다. **MP5 자동 보완 2회 / MP5.1 1회 사용, MP6 미착수**다. 다음 후보는 실제 Co-op Stage 로딩 확인/공동 EDIT 진입이며 영역/Spawn·Graph 유효성/PLAY UX·reset/점수/Item/UI 상세는 별도 승인/작은 Batch가 필요하다. SP 1~16/Save/Physics/Graph/Item은 그대로 보존한다.
