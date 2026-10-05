# Current Plan — Multiplayer Cycle / MP4 사용자 결정 반영

기준: **2026-10-05**. [AGENTS.md](AGENTS.md), [GOAL.md](GOAL.md), [CURRENT_GOAL.md](CURRENT_GOAL.md), [STATUS.md](STATUS.md), [UI_GUIDE.md](UI_GUIDE.md)를 따른다. MP3 기반 검증 완료. MP4는 **일부 규칙 사용자 확정 / 나머지 결정 대기**다. 이번 작업은 문서 정리이며 MP5 구현 승인 또는 착수가 아니다.

## MP3 확인 사실과 적용 범위

- localhost PASS. 사용자 보고로 같은 LAN 두 PC에서 Host/Client 역할 교환·Ping-Pong·Lobby/Ready PASS.
- 사용자 보고로 서로 다른 네트워크에서 공유기 UDP 7777 포트포워딩 + Host 공인 IP Direct Join 성공, 인터넷 Ping 약 82ms, Ready 동기화 정상.
- Codex가 원격 재실행/로그 원본을 확인한 결과가 아니다. 인터넷 퇴장/재입장·Host 종료·강제 종료·장시간/손실 검사는 이번 보고에 명시되지 않아 별도 PASS로 확장하지 않는다. 해당 정상 종료의 기존 localhost 증거는 STATUS에 보존한다. 가상 LAN 검증 사실도 추가하지 않는다.
- 현재 지원 기준은 일반 공유기 Host + Direct IP다. 휴대폰 핫스팟 Host는 공식 지원 대상에서 제외한다. 모든 NAT/방화벽 환경의 연결 보장은 없으며 Relay·Matchmaking·Steam·NAT Punch-through·전용 도구 코드는 범위 밖이다.

## 참고자료와 명세 우선순위

[사용자 스케치 PDF](docs/multiplayer/mp4_coop_concept_sketch_v1.pdf)는 아이디어 참고자료다. 3쪽을 시각 확인했다: 전체 맵의 설계 담당 영역, EDIT에서 상대 영역을 보는 화면, PLAY에서 자기 영역을 보는 화면. 스케치의 곡선·색·Coin·Exit·벽·좌표/비율을 최종 명세로 확정하지 않는다. **규칙의 텍스트 기준은 이 문서의 사용자 확정 절**이며 아래 후보는 별도 승인 전 미확정이다.

## MP4 — 이번 사용자 결정으로 확정된 규칙

| 항목 | 확정 내용 |
| --- | --- |
| 표시 이름 | Online Co-op 진입 전에 각 Player가 표시 이름 입력. 세션 표시용이며 P1/P2 slot·peer ID와 분리. 길이·중복·빈 이름·변경 정책은 미확정 |
| Lobby 이후 흐름 | 둘 다 Ready → Fade Out → Co-op Stage Select. EDIT/PLAY로 바로 이동하지 않는다. Fade In/Out의 확정 범위는 Lobby → Stage Select 전환뿐이며 EDIT↔PLAY Fade는 미확정 |
| Co-op Stage Select | 초기 버전은 좌우 스크롤의 큼직한 Stage 선택 UI. STAGE 1 / STAGE 2 같은 텍스트 중심, 맵 Preview 이미지 없음. Preview·난이도·기믹 표시는 후속 개선. Stage 선택 권한/START UX와 실제 Stage 개수는 미확정 |
| 첫 Stage Graph 수 | **Player당 정확히 1개**, 두 Player의 Graph가 모두 유효하게 확정되기 전 PLAY 불가. 한 명만 완료하면 상대 완료를 기다린다. 이 대기는 EDIT의 대기이며 아래 PLAY 중 R 요청과 구분 |
| 교차 설계 | P1은 P2가 플레이할 영역의 Graph 1개, P2는 P1이 플레이할 영역의 Graph 1개를 만든다. EDIT에서는 상대 플레이 영역을 보며 길을 설계한다. 임의 영역 자유 생성 후보를 이 기본안으로 대체 |
| EDIT UI | 첫 구현은 기존 Graph Editor UI 최대한 재사용. 실제 두 사람 사용 후 Co-op 전용 UI 개선. EDIT에서 Grid/축/눈금/좌표 정보 활용, PLAY에서는 좌표 배경을 숨기고 확정 Graph를 실제 지형으로 남기는 방향. 구체 배치·애니메이션·색상 미확정 |
| PLAY 화면 | 각자 자신의 플레이 영역을 보는 방향. 영역 크기·경계·고정/추적/줌·상대 위치 확인 상세는 미확정. PDF의 시각 배치를 그대로 구현 명세로 삼지 않음 |
| PLAY 중 R | 자기 EDIT 복귀 요청 Toggle. R을 다시 누르면 자기 요청 취소. 한 명만 요청한 동안 **둘 다 이동/점프/Coin 수집 등 Gameplay 정상 지속**, 정지/reset/EDIT 전환 없음. 양쪽 요청이 모두 켜진 순간에만 Host가 공동 EDIT 전환 확정 |
| R 표시 | 각 화면 구석의 작은 P1/P2 아이콘과 각 slot의 R 요청 상태. 예: `[P1 icon] : R`, `[P2 icon] :`. 좌측 상단은 우선 후보이며 위치·세부 스타일 미확정. 표시 이름과 slot 표시는 구분 |
| 보존 범위 | 기존 Single Player Stage 1~16·Save·Physics·Graph Collision·Item 시스템 변경 없음. 위 R 정책은 별도 Online Co-op 설계이며 Single Player R 규칙을 바꾸지 않음. 실제 CharacterBody2D/45도 경사 및 Graph 물리 지형 원칙 유지 |

## 기존 초안에서 폐기·변경된 내용

- Lobby에서 Host START로 Stage 로드/EDIT 직행하는 흐름 폐기. 둘 다 Ready 후 Stage Select로 전환하되 그 이후 선택/시작은 미확정이다.
- 첫 Stage 개인 최대 2개/팀 최대 4개 후보 폐기 → 각자 정확히 1개/둘 다 유효 확정 필수. 팀 권장 2개를 통한 기존 Graph 효율 점수 후보도 그대로 확정하지 않는다.
- 맵 전체 어느 곳이나 Graph 생성·같은 전체 맵 고정 view 후보 → 상대 플레이 영역 교차 설계 / EDIT 상대 영역·PLAY 자기 영역 view로 갱신.
- 한 명 R로 공동 reset 또는 Item 선택을 취소하고 즉시 EDIT 복귀하는 후보 폐기 → R 요청 Toggle/양쪽 요청 시 Host 전환. 한 명 R가 일반 Gameplay를 멈춘다는 문구를 사용하지 않는다.
- 중앙 공동 Exit/맵 전체 자유 이동·좌우 Spawn을 확정 사실로 사용하지 않는다. 새 영역 구성에 맞는 Spawn/이동 범위/Exit 정책은 재검토 대상이다.

## 여전히 승인 필요한 후보와 결정

| 항목 | 남은 후보 / 판단할 내용 |
| --- | --- |
| Stage 구성 | 별도 Co-op 맵부터 개발하는 기존 후보 유지. 첫 Stage 이후 개수, Stage Select 목록/잠금/해금·선택 권한·동시 선택 충돌·START UX/Stage 로딩 실패·이탈 복귀 정책 미확정. STAGE 1/2 표기는 2개 맵 제작 승인 아님 |
| Spawn·영역·물리 | 각 Player Spawn 위치/영역 경계·상대 영역 이동 가능 여부·Graph Domain과 영역 제한·Player 상호 Collision 후보 재검토. PDF의 점선은 물리 벽 명세가 아님 |
| Graph 권한·완료 | 생성자 소유/자기 Graph 수정·상대 Graph 열람 후보 유지. 정확한 소유/삭제·재확정 흐름, 유효성 정의, 수정 시 완료 상태 해제, 두 Graph 완료 후 자동 PLAY 또는 Host/공동 버튼 UX 미확정. 둘 다 유효 확정은 필수 조건이지 자동 시작 승인 아님 |
| Coin·Exit·Clear | 공유 Coin/Host 중복 수집 방지 후보 유지. 두 사람의 Exit 도달 요구, 같은 Exit/각 영역 Exit, 도달 이력/동시 점유·부분 Coin Clear는 영역 구조에 맞게 승인 필요 |
| Death·R 후 정리 | 공동 Respawn/PLAY 유지 후보와 개인 Respawn 비교 필요. 양쪽 R 확정 후 수식 복원·Coin/Item/중력 등 reset 범위, R 상태 초기화/Death·Clear·이탈·동시 사건의 우선순위는 미확정. Single Player의 기존 reset 의미는 그대로 보존 |
| Item·Pause | 개인 소유·자기 Graph 미분/적분·중력 사용자 본인·공동 선택 정지/공동 Pause는 기존 미승인 후보. 교차 설계에서 Graph 변형이 상대에게 미치는 영향과 선택 중 R 처리 검토 필요. R 요청 하나로 Pause/Item 취소를 확정하지 않음 |
| 점수·Save | 팀 점수/기존 70:30 식은 후보. 첫 Stage Graph 수가 팀 2개로 고정되므로 Graph 효율을 그대로 쓰면 차별성이 줄어듦. Coin 중심/기존 식 유지/점수 후속 도입 비교 필요. SP 저장 분리 후보 유지, 영구 Co-op 저장은 미확정 |
| UI·동기화 | 이름 입력 세부 정책, 화면별 view/좌표 배경 처리·R 아이콘 배치/스타일, Host 물리+Client 예측/보정/상대 보간·지연 검증은 미승인 상세. 기존 Dark Navy/Mint는 재사용하며 새 세부 색을 결정하지 않음 |

## Host authority와 약 80~100ms 지연 대응 (설계 후보)

| Host가 확정할 상태 | 각 PC가 즉시 처리할 수 있는 상태 |
| --- | --- |
| 참가 slot·Stage/version·공동 phase/Ready·R 요청 상태·로드 완료·attempt ID·Graph 소유/수식/Domain/revision·권한/수 제한 | 키보드/마우스 입력 읽기, 수식 입력 draft·로컬 Preview/도움말·Focus·Audio 설정·EDIT/PLAY 영역 view |
| 두 Player의 실제 이동/속도/접지/중력·Coin/Item 접촉과 중복 방지·Item 소비/Apply·Death/Respawn·R·Pause·Exit/Clear·팀 점수 | 본인 Player 이동의 **임시 예측**과 시각/입력 피드백, 상대 Player의 보간 표시. 예측만으로 수집/사망/Clear/지형 변경을 확정하지 않음 |

- 추천은 Host 물리 확정 + Client 본인 입력 예측/Host 보정 + 상대 위치 보간이다. Host가 입력을 받은 뒤 되돌려 줄 때까지 Client 이동을 기다리는 방식은 구현은 쉽지만 왕복 지연이 조작에 직접 나타난다. Client 위치를 무조건 신뢰하는 방식은 반응은 빠르지만 Host 물리·접촉 정합성이 약해진다. 전체 World rollback/결정론 lockstep은 1인 개발 규모에서 제외한다.
- Client 예측도 같은 확정 Graph·실제 CharacterBody2D Collision/경사 규칙을 사용한다. Host는 해당 slot의 순서가 있는 입력만 수용해 실제 물리를 수행한다. ack한 입력 번호 이후 미확정 입력을 소규모 buffer로 재적용하는 후보를 검증한다. Godot 물리의 완전 결정론을 가정하지 않으며 작은 오차는 시각 보정, 큰 오차/Respawn/중력 변경은 확정 상태로 즉시 재설정한다. Physics 상태를 화면 보간 값으로 바꾸거나 가짜 Collision을 쓰지 않는다.
- 이동 snapshot은 최초 후보 20~30Hz, 입력은 sequence/tick과 제한된 최신 입력 묶음으로 누락에 대비한다. 상대 위치는 짧은 buffer(초기 후보 50~100ms)로 보간한다. 이는 조정할 실험값이며 82ms 관측 하나로 최적값을 확정하지 않는다. jump는 edge 번호를 중복 처리하지 않고 입력이 끊기면 이동/점프를 무한 유지하지 않는다.
- Graph/phase/Item/Reset/Clear 같은 필수 사건은 reliable, 연속 이동은 별도 채널의 unreliable ordered 후보로 분리해 오래된 위치 재전송을 기다리지 않는다. 메시지에 session/attempt ID·revision·sequence를 붙여 이전 attempt의 입력/수집/snapshot을 폐기한다. 정지/재시작/중력·Graph 변경 후에는 예측 buffer를 정리하고 양쪽 확정 revision 준비 후 simulation을 재개한다. 전송 모드/채널 기능 근거는 [Godot 4.7 공식 문서](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html)이며 위 동기화 정책은 프로젝트 설계 제안이다.
- 첫 맵은 작은 정적 지형/Graph로 범위를 줄이고 80/100ms RTT 및 jitter/손실 조건에서 Client 이동·점프·45도 경사/미끄러짐·착지·보정·수집 중복·Reset 후 오래된 packet 무시를 따로 검증한다. 합격 기준은 조작감 직접 확인까지 포함하며 아직 실행/보증하지 않았다. 지원하지 않는 수식은 기존처럼 명확히 실패한다.

## MP5 이후 — 구현 순서 후보 재정리 (전부 미착수)

| Batch 후보 | 남은 범위 / 착수 전 조건 |
| --- | --- |
| MP5 | 표시 이름의 최소 정책·Lobby 양쪽 Ready → Fade/Co-op Stage Select·좌우 텍스트 선택 화면 기반을 작은 Batch로 구체화할 후보. Stage 선택 권한/START UX가 미확정이므로 Stage 로드/EDIT 직행을 완료 기준에 넣지 않음. 사용자 결정과 MP5 범위/실행 요청 전 착수 금지 |
| MP6 | Stage 선택/START·로드 확인·두 영역/Spawn·Player 실제 물리/Client 예측·PLAY view 후보. Stage Select에서 EDIT 진입 및 첫 Stage 범위 승인 후 작은 Batch로 재분할 |
| MP7 | 각자 1개 교차 Graph·기존 Editor UI/EDIT view 재사용·양쪽 유효 확정 대기·공동 PLAY 조건. 권한/Domain/유효성 및 PLAY UX 승인 필요 |
| MP8 | R 요청 Toggle·P1/P2 상태 표시·한 명 요청 시 계속 플레이·양쪽 요청 시 Host 공동 EDIT. Coin/Death/Exit/Clear/점수는 정책 승인 후 별도 작은 Batch로 나눔 |
| MP9 이후 | 승인된 Item 정책·맵 완성·전체 loop/지연/LAN/인터넷/SP 회귀·실제 두 사람 사용 후 UI 개선. 맵 Preview/난이도/기믹 표시는 후속 개선이며 지금 구현하지 않음 |

## MP5 시작 전 남은 결정

1. 표시 이름의 최소 입력/검증·중복/빈 이름 정책과 MP5에서 다룰 정확한 진입 범위.
2. Co-op Stage Select의 Stage 목록/선택 권한/START UX, 선택 → Stage 로드 → EDIT 진입의 확정 흐름.
3. 첫 Stage 영역·Spawn·Graph 적용 범위, 두 Graph 유효 확정 기준/변경 처리와 PLAY 확정 UX.
4. 이후 Batch에 남길 Death/Exit/Coin/Item·점수/reset·R 사건 경계와 카메라/UI 상세를 구분하고 구현 순서를 승인.

**이번에 명시된 규칙은 사용자 확정이며 재승인을 요구하지 않는다. 나머지는 후보/미확정으로 유지한다. MP4 전체 설계/MP5 범위 승인 및 실행 요청 전 Gameplay 코드·Scene·Resource 구현과 기존 Player/Graph/Stage 네트워크화는 시작하지 않는다.** 기록은 [STATUS.md](STATUS.md), [AI_WORKLOG.md](AI_WORKLOG.md)에 남긴다. commit/push 없음.
