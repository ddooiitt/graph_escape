# Current Goal — Multiplayer Cycle / MP8A 완료·MP8B 범위 결정 대기

기준: **2026-10-05**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 확인 이력은 [STATUS.md](STATUS.md)를 따른다. 이전 Stage 14~16/Audio·전체 Regression·직접 플레이/청취·Polish/Build 잔여는 그대로 보존한다.

## 현재 목표

**MP8A 공동 PLAY 기반 위에 MP8B Player Spawn/Physics/동기화의 작은 범위를 정하고 승인받는 것.** MP4 사용자 결정은 [CURRENT_PLAN.md](CURRENT_PLAN.md)에 텍스트로 확정했고 MP5 이름/Host 선택·Lobby Fade 전환 범위는 사용자 승인으로 구현했다. MP6 별도 테스트 Stage 로드·양쪽 loaded/Fade 확인 후 공동 EDIT UI 기반을 구현/localhost 검증했다. MP7 수정 요청에서 DRAFT/CONFIRMED/READY와 Stage 1 고정 World X 범위를 구현하고 실제 GUI 키/마우스 이벤트 및 신호 기반 localhost 검증을 완료했다. MP8A Host PLAY 조건/전용 양쪽 준비 ACK barrier·presentation/Camera·실제 Graph Collision ON 전환도 사용자 확정으로 구현/localhost 검증했다. Player와 나머지 Gameplay 규칙은 후속 범위다. PDF는 참고자료이며 최종 명세가 아니다. Gameplay 구현 완료나 기존 Player/Graph/Stage 네트워크화가 이번 목표가 아니다.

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

MP7의 기존 READY 오류는 Confirm 뒤 같은 수식의 지연 text_changed가 unready/revision 변경을 보내던 경로로 재현/확인했다. DRAFT는 로컬 Preview, CONFIRMED는 Host 검증 후 새 변경본 revision 갱신, READY는 별도 Toggle이다. 타이핑은 READY를 유지하고 새 변경본 Confirm 성공만 해당 READY를 끈다. P1 Graph x=14~28/P2 Graph x=0~14, Stage 1 X RANGE 숨김/잠금, 양쪽 공통 World 좌표/Camera view만 분리. 두 confirmed/READY 시 PLAY_CAPABLE만 계산하고 EDIT를 유지한다. 상세 구현/검증은 CURRENT_PLAN/STATUS에 기록했다.

MP8A는 둘 다 READY여도 자동 PLAY하지 않고 Host 명시 버튼/현재 상태 재검증으로 전환한다. frozen session/load/Graph snapshot/revisions + transition ID에 맞는 두 준비 ACK 뒤에만 PLAY 확정, 준비 중 Graph 편집/READY 잠금. Editor/Grid/좌표/Preview 숨김, 같은 World에서 자기 영역 Camera view, confirmed Graph의 실제 Collision ON. EDIT→PLAY Fade/Player Spawn/이동은 없다. 준비 실패·revision 변경은 EDIT 복원, 이탈은 기존 session/Lobby 정리. 두 localhost 프로세스 key/mouse 검증·기존 영향 범위 회귀 통과. 상세는 CURRENT_PLAN/STATUS.

다음 MP8B는 미착수다. Spawn/영역/Player 상호 Collision·Host 실제 Physics/입력·Client 반응/보정/상대 표시와 PLAY 조작 허용·이탈 수명을 작은 범위로 결정한 후 별도 요청을 따른다. Coin/Exit/Death/R/Item/Pause/Formula Composer는 별도 후속이다. LAN/인터넷·지연/손실/장시간과 사용자 직접 UI 확인은 남아 있다. 기존 cleanup 제한 유지, SP 1~16/Save/Physics/GraphPlatform/Parser/Item 보존, commit/push·다음 Batch 자동 실행 없음.
