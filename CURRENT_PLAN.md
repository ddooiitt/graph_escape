# Current Plan — Multiplayer Cycle / MP8B1.5 Presentation 정리 완료·MP8B2 미착수

기준: **2026-10-05**. [AGENTS.md](AGENTS.md), [GOAL.md](GOAL.md), [CURRENT_GOAL.md](CURRENT_GOAL.md), [STATUS.md](STATUS.md), [UI_GUIDE.md](UI_GUIDE.md)를 따른다. MP3 기반 검증 완료. MP4는 일부 규칙 확정/나머지 결정 대기다. 사용자 지정 **MP5 이름/Lobby 전환/Stage Select 기반 구현 및 필수 localhost 검증 완료**, MP5 실제 두 창 GUI 정상은 사용자 직접 확인으로 기록했다. MP5.1 Carousel/입력 정리와 localhost 검증 완료. 기존 자동 추가 창 cleanup 오류는 별도 제한으로 유지한다. MP6 Co-op 테스트 Stage 로드/공동 EDIT 기반과 localhost 검증 완료. 최신 사용자 요청의 MP7 수정과 실제 GUI 키 이벤트/신호 기반 localhost 검증을 완료했다. DRAFT·CONFIRMED·READY 분리와 Stage 1 고정 World 범위가 현재 기준이다. 사용자 확정 MP8A Host 공동 PLAY/barrier·표시/Camera·실제 Graph Collision 전환도 구현/localhost 검증 완료했다. 사용자 지정 MP8B1 Player Spawn/Host-authoritative Physics baseline은 구현·localhost(기본 UDP 7777/격리 테스트 17777) 검증 완료다. 초기 기본 포트 점유는 사용자 게임 창 종료 보고 뒤 원본 코드 pair로 재검증/PASS했다. MP8B1.5 EDIT/PLAY 표시·Ivory/ownership 색 정리와 두 해상도/localhost 회귀도 완료했다. MP8B2 prediction/reconciliation/interpolation은 미착수다. 상세는 STATUS 최신 기록을 따른다.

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
| 표시 이름 | Online Co-op 진입 전에 각 Player가 표시 이름 입력. 세션 표시용이며 P1/P2 slot·peer ID와 분리. MP5에서 trim 후 1~12자·빈 이름 금지·중복 허용·영구 저장 없음 구현. 연결 중 이름 입력은 잠금 |
| Lobby 이후 흐름 | 둘 다 Ready → Fade Out → Co-op Stage Select. EDIT/PLAY로 바로 이동하지 않는다. Fade In/Out의 확정 범위는 Lobby → Stage Select 전환뿐이며 EDIT↔PLAY Fade는 미확정 |
| Co-op Stage Select | 초기 버전은 좌우 스크롤의 큼직한 Stage 선택 UI. STAGE 1 / STAGE 2 같은 텍스트 중심, 맵 Preview 이미지 없음. Preview·난이도·기믹 표시는 후속 개선. MP5에서 Host만 좌우 선택 변경, Client는 확정 선택 표시. MP6 STAGE 1은 별도 최소 테스트 Scene/공동 EDIT UI 진입만 구현. STAGE 2는 미구현 placeholder/ENTER 잠금. MP8A Host PLAY/barrier는 아래 확정 정책이며 실제 맵 콘텐츠/개수·Player/HUD UX는 후속 미확정 |
| 첫 Stage Graph 수 | **Player당 정확히 1개**, 두 Player의 Graph가 모두 유효하게 확정되기 전 PLAY 불가. 한 명만 완료하면 상대 완료를 기다린다. 이 대기는 EDIT의 대기이며 아래 PLAY 중 R 요청과 구분 |
| 교차 설계 | P1은 P2가 플레이할 영역의 Graph 1개, P2는 P1이 플레이할 영역의 Graph 1개를 만든다. EDIT에서는 상대 플레이 영역을 보며 길을 설계한다. 임의 영역 자유 생성 후보를 이 기본안으로 대체 |
| EDIT UI | 첫 구현은 기존 Graph Editor UI 최대한 재사용. 실제 두 사람 사용 후 Co-op 전용 UI 개선. EDIT에서 Grid/축/눈금/좌표 정보 활용, PLAY에서는 좌표 배경을 숨기고 확정 Graph를 실제 지형으로 남기는 방향. Editor 재설계·애니메이션은 미확정, MP8B1.5의 World/ownership 색·PLAY 전체 창 표시는 아래 확정 정책 |
| PLAY 화면 | MP8A Stage 1은 P1 x0~14/P2 x14~28의 자기 영역 view, Editor/Grid/좌표/Preview 숨김으로 확정/구현. MP8B1.5는 자기 영역 중심/전체 창 Viewport와 균일 fit zoom만 사용한다. 추적/줌 UX·상대 위치 HUD·실제 Stage 경계 정책은 미확정. PDF의 시각 배치를 그대로 구현 명세로 삼지 않음 |
| PLAY 중 R | 자기 EDIT 복귀 요청 Toggle. R을 다시 누르면 자기 요청 취소. 한 명만 요청한 동안 **둘 다 이동/점프/Coin 수집 등 Gameplay 정상 지속**, 정지/reset/EDIT 전환 없음. 양쪽 요청이 모두 켜진 순간에만 Host가 공동 EDIT 전환 확정 |
| R 표시 | 각 화면 구석의 작은 P1/P2 아이콘과 각 slot의 R 요청 상태. 예: `[P1 icon] : R`, `[P2 icon] :`. 좌측 상단은 우선 후보이며 위치·세부 스타일 미확정. 표시 이름과 slot 표시는 구분 |
| 보존 범위 | 기존 Single Player Stage 1~16·Save·Physics·Graph Collision·Item 시스템 변경 없음. 위 R 정책은 별도 Online Co-op 설계이며 Single Player R 규칙을 바꾸지 않음. 실제 CharacterBody2D/45도 경사 및 Graph 물리 지형 원칙 유지 |

## 기존 초안에서 폐기·변경된 내용

- Lobby에서 Host START로 Stage 로드/EDIT 직행하는 흐름 폐기. 둘 다 Ready 후 Stage Select로 전환하며 MP5/MP6 Host Stage 선택/확정·로드, MP8A Host PLAY/barrier로 단계별 확정했다.
- 첫 Stage 개인 최대 2개/팀 최대 4개 후보 폐기 → 각자 정확히 1개/둘 다 유효 확정 필수. 팀 권장 2개를 통한 기존 Graph 효율 점수 후보도 그대로 확정하지 않는다.
- 맵 전체 어느 곳이나 Graph 생성·같은 전체 맵 고정 view 후보 → 상대 플레이 영역 교차 설계 / EDIT 상대 영역·PLAY 자기 영역 view로 갱신.
- 한 명 R로 공동 reset 또는 Item 선택을 취소하고 즉시 EDIT 복귀하는 후보 폐기 → R 요청 Toggle/양쪽 요청 시 Host 전환. 한 명 R가 일반 Gameplay를 멈춘다는 문구를 사용하지 않는다.
- 중앙 공동 Exit/맵 전체 자유 이동·좌우 Spawn을 확정 사실로 사용하지 않는다. 새 영역 구성에 맞는 Spawn/이동 범위/Exit 정책은 재검토 대상이다.

## 여전히 승인 필요한 후보와 결정

| 항목 | 남은 후보 / 판단할 내용 |
| --- | --- |
| Stage 구성 | 별도 Co-op 맵부터 개발하는 기존 후보 유지. Stage Select 선택 권한은 MP5 Host 전용으로 확정. MP6 테스트 Stage 1 로드·실패 시 Stage Select 복귀, MP8A Host PLAY/barrier 구현. 첫 Stage 이후 개수·실제 콘텐츠 목록/잠금/해금은 미확정. MP5 Client 퇴장 시 Host는 Lobby 복귀/Ready 해제·Stage 선택 초기화, 재입장은 Not Ready부터 다시 시작. STAGE 1/2 표기는 2개 맵 제작 승인 아님 |
| Spawn·영역·물리 | MP8B1 테스트 Spawn/상호 비충돌 baseline은 아래 구현 정책. 실제 Stage Spawn 위치/물리 영역 경계·상대 영역 이동 가능 여부·Player 상호 Collision 후보는 후속 결정. Stage 1 EDIT의 고정 Graph X 범위는 아래 MP7 확정 정책이며 PLAY 물리 벽/Spawn 명세를 대신하지 않는다. PDF의 점선은 물리 벽 명세가 아님 |
| Graph 권한·완료 | MP7 완료: P1/P2 slot별 Graph 1개·자기 수식만 편집/Confirm, Stage 1 Domain 자동 고정. DRAFT/CONFIRMED/READY 분리, 새 변경본 Confirm 성공 시에만 해당 READY OFF, 두 confirmed/READY 시 PLAY_CAPABLE만 확정. 삭제 기능은 없음. 세부 정책/증거는 아래 MP7 절. MP8A Host PLAY/barrier는 구현 완료, 물리 맵 영역은 별도 결정 |
| Coin·Exit·Clear | 공유 Coin/Host 중복 수집 방지 후보 유지. 두 사람의 Exit 도달 요구, 같은 Exit/각 영역 Exit, 도달 이력/동시 점유·부분 Coin Clear는 영역 구조에 맞게 승인 필요 |
| Death·R 후 정리 | 공동 Respawn/PLAY 유지 후보와 개인 Respawn 비교 필요. 양쪽 R 확정 후 수식 복원·Coin/Item/중력 등 reset 범위, R 상태 초기화/Death·Clear·이탈·동시 사건의 우선순위는 미확정. Single Player의 기존 reset 의미는 그대로 보존 |
| Item·Pause | 개인 소유·자기 Graph 미분/적분·중력 사용자 본인·공동 선택 정지/공동 Pause는 기존 미승인 후보. 교차 설계에서 Graph 변형이 상대에게 미치는 영향과 선택 중 R 처리 검토 필요. R 요청 하나로 Pause/Item 취소를 확정하지 않음 |
| 점수·Save | 팀 점수/기존 70:30 식은 후보. 첫 Stage Graph 수가 팀 2개로 고정되므로 Graph 효율을 그대로 쓰면 차별성이 줄어듦. Coin 중심/기존 식 유지/점수 후속 도입 비교 필요. SP 저장 분리 후보 유지, 영구 Co-op 저장은 미확정 |
| UI·동기화 | MP5 이름 정책·MP8A 영역 view/좌표 배경 처리·공동 PLAY barrier 구현 완료. R 아이콘 배치/스타일, Host 물리+Client 예측/보정/상대 보간·지연 검증은 미승인 상세. 기존 Dark Navy/Mint는 재사용하며 새 세부 색을 결정하지 않음 |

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

## MP5 구현 결과 / 잔여 검증

- 이름 입력 trim/1~12자/빈 이름 금지/중복 허용, 세션 참가 이름의 Host 검증/양쪽 표시. P1/P2·peer ID 기반 식별은 유지하고 파일 저장 없음.
- 양쪽 Ready 시 Host가 `fade_out → select_loading → fade_in → stage_select` 확정. 각 단계 양쪽 완료 ack 및 transition ID로 barrier를 진행, 두 화면 Fade Out 완료 전 선택 UI 공개 없음·둘 다 Fade In 완료 전 선택 입력 잠금. 전환 중단/Client 퇴장은 Lobby 정리, 단계 ack 10초 timeout 시 방 종료. 네트워크 전달 시점의 완전 동시성을 보장한다는 뜻은 아님.
- 새 coop_stage_select Scene를 기존 Transport 화면의 자식으로 재사용해 ENet/SceneMultiplayer 연결 수명을 유지. 0.25초 Fade Out/In, 텍스트 STAGE 1/2와 Host 좌우 선택/ENTER 입력 신호만 제공. Player/Stage/EDIT 로딩 없음.
- 실제 두 localhost 프로세스 이름/Ready/공동 전환/선택 동기화/Client 권한 거부·3번째 거부·퇴장/재입장·Host 종료 PASS. MP1 pair/실패 경로, Home/UI/fix 회귀·parse/두 Scene 로딩 PASS.
- 추가 `online_coop_entry_validation.gd -- --render`는 이미지 생성 후 Home Scene 교체를 한 프레임만 기다려 null 접근/해제된 screen 정리 오류로 종료 실패. headless 무인자는 PASS, 창 실행 검사 전체 PASS가 아님. 자동 보완 2회 소진으로 재수정하지 않음. 이후 사용자 직접 확인으로 MP5 두 창 이름/Host/Join·Ready/Fade·Stage Select·Host 선택 동기화 정상, 실제 조작에서 이전 종료 메모리 오류 미재현. 자동 추가 창 cleanup 오류의 해결 증거는 아니며 LAN/인터넷 MP5 변경 회귀도 추가 PASS로 추정하지 않는다.

## MP5.1 — Carousel / 메뉴 입력 정리 완료

- Co-op Stage Select는 텍스트 STAGE 1/2의 가로 Carousel: 중앙 선택 카드 강조/확대, 인접 카드 일부 표시, 0.24초 가로 이동·중앙 스냅. Preview/난이도/기믹/실제 맵 개수는 확정하지 않았다.
- Host Left/Right만 선택 변경, Client는 Host 확정 index로 같은 이동 애니메이션. Enter/Space는 Host 선택 신호/입력 횟수 기록만 제공한다. A/D와 key echo는 선택/확인 입력에서 제외한다.
- ESC는 양쪽 모두 요청 가능하며 Host가 연결·이름을 유지한 공동 Lobby 복귀/양쪽 Not Ready·선택/ENTER 초기화를 확정한다. Lobby의 기존 ESC Home 복귀/연결 종료는 유지한다. 복귀 Fade와 Stage/EDIT 로드는 구현하지 않는다.
- Single Player Stage Select는 원래 방향키 전용이라 수정 없음. A/D 탐색 없음·방향키/Enter/Space·기존 마우스 검증 PASS, 실제 Player A/D 이동 PASS. InputMap/Player/Save/Graph/Physics/Item 및 Stage 1~16 변경 없음.
- Godot 4.7.2 별도 localhost 두 창 입력/선택/Ready/Fade/ESC/Host 종료 PASS; 기존 MP5 별도 프로세스 퇴장/재입장·2인 제한·양방향 Ping/Pong PASS. parse/Scene 로딩·Home/UI/fix 회귀 PASS. 초기 카드 배치 실패를 자동 보완 1회 후 통과. 이번 두 창 종료에서는 cleanup 오류 미재현이나 기존 추가 창 검사 한계는 그대로 남긴다.

## MP6 — Co-op Stage 로드 / 공동 EDIT 기반 완료

- Host의 STAGE 1 Enter/Space만 `session_id / load_id / transition_id / selected_stage`를 확정한다. STAGE 2는 계속 선택/표시 가능한 미구현 placeholder이며 ENTER 버튼/키 진입은 차단한다. 실제 콘텐츠 2개 제작 승인이 아니다.
- 흐름: `stage_fade_out → stage_loading → edit_fade_in → edit`. 양쪽 Fade Out ack 후 같은 [coop_stage_1.tscn](scenes/coop_stage_1.tscn) 로드 요청, Host/Client loaded 모두 확인 후 Host가 EDIT 준비/Fade In을 확정, 양쪽 Fade In ack 후에만 로컬 draft 입력/EDIT 버튼 활성. 완전한 동일 프레임 도달 보장은 아니다.
- Transport/SceneMultiplayer는 기존 화면에 유지하고 Co-op Scene를 자식으로 로드/제거한다. SP main/Stage/Player 인스턴스 없음. 기존 Graph Editor의 `create_editor_ui()` 패널 생성만 재사용하며 SP lifecycle/Graph 처리 callback은 연결하지 않는다. 수식/Domain은 로컬 draft 표시만, Graph 생성·확정/READY/PLAY는 없음. 기존 StageData/Grid 그리기 재사용, 좌표 Grid/축/눈금 표시.
- session·load·transition·phase·Stage 검사로 이전 완료 메시지/콜백 무시. 로드 실패/10초 로드·Fade timeout은 Stage Select 복귀/오류 표시·부분 Scene 정리/완료 토큰 무효화. Client 해제 시 Host Lobby/Ready 해제, Host 종료 시 Client 초기 화면. EDIT/로드 중 ESC 또는 EDIT LOBBY는 Host 확정 공동 Lobby 복귀, 연결·이름 유지. 기존 Lobby→Stage Select 흐름은 보존.
- 실제 localhost 비-headless 두 프로세스 동일 Scene·한쪽 loaded 대기/입력 잠금·공동 EDIT/Fade·Editor 표시·Client 시작 거부·로딩 중 Client 퇴장/재입장·Host/Client 로드 실패 주입/Stage Select 재시도·오래된 session/load/phase 거부·EDIT ESC/Host 종료 PASS. 1280×720 렌더/패널 rect PASS. UI 하단 잘림 1차/EDIT Fade 마우스 차단 2차 보완 후 패널 rect·마우스 Focus 포함 통과. 자동 보완 2/2회 사용.
- MP5.1 Carousel/MP5 이름·Ready/Fade·2인 제한·퇴장/재입장·Ping, MP1 세 session/역할 교환, MP2 Ready/Not Ready 요청→Host 확정 별도 pair PASS. SP Home/UI(마우스/Stage/Gameplay)/fix 및 메뉴·실제 Player A/D, parse/Scene 로딩 PASS. 기존 MP5/5.1 검사에서 STAGE 2 ENTER가 이제 차단되는 기대값만 갱신; 기존 추가 창 cleanup 검사/오류는 수정하지 않았다.
- Player/Graph/Coin/Death/Exit/Item/Physics 네트워크화, Spawn/맵 영역 확정, PLAY/좌표 숨김은 미구현. LAN/인터넷 MP6 및 실제 파일 손상·10초 timeout·장시간 검사는 미실행. 기존 인증서/editor settings 환경 오류·SP 테스트 종료 리소스 경고와 자동 추가 창 cleanup 제한 유지.

## MP7 — 교차 Graph EDIT 수정/완료 (localhost PASS)

| 상태 | 사용자 확정 / 구현 정책 |
| --- | --- |
| DRAFT | 로컬 수식 타이핑·Preview만 갱신. 문자열 전송·revision 변경·READY 해제 없음. snapshot 적용은 입력란을 덮어쓰지 않음 |
| CONFIRMED | Enter/GRAPH CONFIRM으로 Host에 제출. session/load/transition·sender→slot·owner·expected Graph revision·기존 MathFormula/Domain 검증 후 변경된 유효 확정본만 Graph revision 증가. 잘못된 수식/범위는 거부하고 기존 정상 Graph/READY 보존. 동일 수식 재확정은 Graph revision/READY 유지 |
| READY | 별도 READY 버튼 Toggle(READY 상태에서 버튼은 NOT READY). Enter는 기본 Confirm이며 READY에 Focus를 둔 GUI 입력만 별도 READY 동작. 새 변경본 Confirm 성공 때 해당 slot만 자동 OFF. typing/Preview·상대/동일 snapshot·Ready Toggle은 Graph revision을 바꾸지 않음 |
| PLAY_CAPABLE | 두 slot confirmed Graph 존재 + 양쪽 READY일 때 Host만 true 확정. `play_available`로 표시하며 phase는 EDIT 유지. MP7 당시 PLAY 버튼 없음; MP8A에서 Host 명시 PLAY/barrier 추가. Player·Coin/Exit/Death/R/Item 없음 |

- 각 slot Graph 정확히 1개. peer ID는 전송 참가자를 slot에 대응시키는 데만 사용. P1 Graph는 P2용 **x=14~28**, P2 Graph는 P1용 **x=0~14**. Stage 1 X RANGE UI 숨김/비활성, Host도 이 범위만 수용한다. 전체 World x=0~28, 공통 origin=(120,560)/unit=50이며 양쪽 Graph transform/sample/Domain 동일. SubViewport의 Camera만 상대 플레이 영역을 중심으로 보고 Graph 위치/scale을 바꾸지 않는다. 상대 확정 Graph 역시 같은 World에 존재하며 화면 밖 상태는 수식/범위 표시로 확인한다. Graph Collision은 EDIT에서 OFF.
- Graph별 `revision`은 확정 내용의 버전이다. 전체 `graph_revision`은 reliable snapshot 순서 번호로, READY 변경/동일 내용 응답에도 증가할 수 있다. 중복/오래된 snapshot 및 낮은 Graph revision은 적용하지 않는다. Client 요청은 로컬 확정 상태가 아니다.
- 실제 기존 실패 재현 trace: Host 4128ms Confirm/READY=true/rev1 → 4140ms 같은 `2x`의 지연된 native `text_changed` → 4144ms 강제 READY 해제 → 4145ms unready/rev2. snapshot의 programmatic text 대입이나 Enter 중복을 원인으로 추측하지 않는다. 새 구현은 text_changed/Preview/snapshot에서 READY 요청을 보내지 않는다. `--graph-trace`로 text/Preview/request/Host validation/confirmed revision/snapshot/READY/play-capable/OFF 원인을 기록한다.
- 이전 빈 Dictionary 오류는 검사 timeout 후에도 coroutine이 계속되고 Host 종료가 정상적으로 상태를 비운 뒤 `[1]`을 읽었던 오류다. 실패 검사는 quit 후 frame 경계에서 중단. reset/Client 첫 snapshot 대기에는 안전하게 잠그고, Host의 활성 EDIT slot 초기화 누락은 오류/Stage Select 정리로 처리한다. 새 EDIT는 두 initial slot/rev0/NOT READY, 이탈은 PLAY_CAPABLE false/Graph 상태 제거.
- 최종 비-headless localhost 두 프로세스 **native GUI 키/마우스 이벤트 주입**과 별도 신호 기반 검사 모두 exit 0/PASS. 두 플레이어 typing/Preview/Enter·버튼 Confirm, READY Toggle/유지·해제 정책, 고정 영역 samples/World 좌표, invalid/owner/stale revision/snapshot 거부, Disconnect/Rejoin clean reset, Ping/EDIT 유지 통과. OS 물리 키보드를 사람이 조작한 확인은 별도이며 단순 API/신호 검사를 실제 키 검사로 대체하지 않았다.
- MP6 load barrier/재시도·MP5.1 Carousel·MP5 이름/Lobby/3번째 거부·MP1 Transport, SP Home/Editor/Parser/Domain/fix/current_fix(phase 6), parse/Scene 로딩 회귀 PASS. 이번 요청 보완/재검증 **2/2회**: 1차 TypedArray Focus 비교와 검사 fractional revision 전달 수정, 2차 Dark Navy 투명 World 배경/실제 Confirm 마우스·역행 snapshot 검사 보완. 이전 실패/보완 이력은 STATUS/AI_WORKLOG에 보존.
- 기존 추가 창 cleanup 오류는 이번 pair에서 미재현이지만 미해결 제한 유지. 인증서/editor settings/일부 log 경로 권한 및 SP 종료 ObjectDB/resource 경고는 기능 결과와 분리. MP7 LAN/인터넷·80~100ms·손실·장시간은 이번 미실행. 실제 UI/Focus 가독성은 사용자 직접 확인 필요.

### 후속 UX 방향 (문서만, 구현 없음)

- Stage 2부터 수동 X Range를 사용자가 지정하는 설계 방향. Stage 2는 현재 placeholder이며 이번에 기능/맵 콘텐츠를 만들지 않는다.
- 직접 수식 입력을 유지하고 버튼식 Formula Composer를 후속 추가할 예정. 방향키로 버튼 이동/Enter 삽입 방향만 기록하며 기존 Composer 버튼 UI를 재설계하지 않는다.
- Item은 숫자키 slot 방식, Co-op Stage 3부터 도입하는 방향. Item 구현/맵 개수 확정은 이번 범위 밖이다.

## MP8A — 당시 공동 PLAY phase / 전환 barrier (localhost PASS)

- Host PLAY 버튼 조건: EDIT + 정상 연결된 2 peer + P1/P2 confirmed/valid + 양쪽 Graph READY. 조건을 누르는 순간 다시 검증한다. 둘 다 READY여도 자동 PLAY하지 않는다. Client는 `HOST PLAY` 비활성 상태만 표시하며 시작 권한이 없다.
- `request_play()`가 session/load·두 confirmed Graph 내용/revision·Graph snapshot 번호를 고정하고 새 transition ID로 `play_preparing`을 확정한다. 기존 Transport의 phase snapshot revision/ACK Dictionary를 재사용하며 새 Manager/Autoload 없음.
- 양쪽 local presentation 준비 → session/load/transition + frozen Graph snapshot/revisions의 전용 `play_ready` ACK → Host 두 ACK 확인/상태 재검증 → 최종 `play` 확정. legacy Fade ACK로 이 barrier를 우회하지 못한다. JSON revision 배열은 숫자를 검증해 비교한다. 중복 PLAY 상태 snapshot은 현재 phase를 유지한다.
- 준비 중 수식 입력/Confirm/READY/PLAY 버튼 잠금, network Graph 요청 거부. 준비 중에도 Graph Collision OFF. 최종 PLAY 수신 후 양쪽 기존 GraphPlatform `StaticBody2D/CollisionShape2D/SegmentShape2D` Collision ON. Player가 없으므로 실제 이동/접촉/경사는 이번에 검증하지 않는다.
- 준비/PLAY presentation: 기존 Editor/수식/Domain/X RANGE·로컬 Preview·Grid/축/눈금/숫자와 Graph 수식/Domain label/reference 숨김, confirmed Graph만 유지. 당시 header/phase/종료/Ping/Lobby만 재사용했고 새 PLAY HUD 없음(현재 header 표시 정책은 MP8B1.5 참조). **EDIT→PLAY Fade/Camera 추적/줌 애니메이션 없음**.
- EDIT Camera는 교차 영역(MP7 그대로), 준비/PLAY Camera는 자기 영역: P1 x0~14(centre 470,360), P2 x14~28(centre 1170,360). Graph 소유/Domain/공통 World origin=(120,560)/unit50/transform은 그대로. 두 PC 모두 두 confirmed Graph를 갖고 자기 영역 밖 Graph도 같은 World에 존재한다.
- 준비 실패/10초 ACK timeout·고정 상태와 revision 불일치는 transition 취소 후 EDIT/Camera/Grid/Editor/Collision OFF 복원, 이전 ACK 무효화. session 자체 불일치는 연결 종료. 전환/PLAY 중 Peer 이탈은 기존 Lobby/session 정리로 Graph/READY/PLAY context/ACK 제거. 재접속 Gameplay 이어하기 없음. R/Death/Exit/Coin/Item/Pause/Player 없음.
- 최종 127.0.0.1 별도 두 비-headless 프로세스 GUI key/mouse 검사 **양쪽 exit0/PASS**: Host 조건/button/Client 권한·한 ACK 대기·두 ACK PLAY, 준비 실패/의도적 revision 변경 취소, stale session/transition/snapshot/legacy ACK 거부·Confirm/READY 잠금·presentation/Camera·두 실제 Segment Collision·전환/PLAY 이탈·새 session 초기화/Ping. 준비 실패/revision 변경은 test fixture 주입이며 실제 환경 실패로 확대하지 않는다. 네트워크 전달의 같은 프레임 완전 동시성을 보증하지 않지만 두 준비 ACK 전에 PLAY를 확정하지 않으며 Player/Gameplay 입력은 없다.
- MP7 native/signal pair·MP6 load barrier·MP5.1 Carousel·MP5 Lobby/2인 제한·MP1 Transport·SP Home/Editor/Parser/Domain/basic Gameplay/fix/current_fix6·parse/3 Scene·git diff/check 및 문서 경로/보존 파일 검사 PASS. 자동 보완 **2/2회**: ACK JSON 숫자 배열 비교, 검사 이름 13자→허용 이름/PLAY 제목 표시 수정. 기존 cleanup 오류 최종 pair 미재현/미해결 제한 유지. LAN/인터넷·지연/손실/장시간과 사용자 물리 키보드/실제 화면 체감은 미확인. 상세는 STATUS.

## MP8B1 — Player Spawn / Host-authoritative Physics baseline

- 사용자 확정 범위 구현·localhost 두 비-headless 프로세스 GUI/Gameplay 키 이벤트 검증 PASS. **production UDP 7777 유지**. 기존 에디터 실행 Host(PID 41112)가 7777을 점유해 최초 Host 생성/Join 실패. 기존 창을 종료하지 않고 프로세스 안에서만 PORT=17777인 테스트 fixture로 검증했다. 이후 사용자 게임 창 종료 보고 뒤 fixture 없는 원본 코드/기본 UDP 7777도 양쪽 exit0/PASS. 초기 실패와 최종 성공 환경을 구분한다.
- PLAY는 MP8A 두 준비 ACK/최종 Host phase 뒤에만 두 slot Player 생성. EDIT/preparing에는 없음. P1/P2는 같은 World의 두 body, 각 화면 Camera는 자기 영역 그대로. 상대 body가 Camera 밖이어도 World 위치/상태는 양쪽 동일하며 minimap/추적 HUD 없음.
- `coop_player.tscn`은 기존 player Scene을 상속, wrapper는 기존 player.gd의 공통 물리 step/상수/45도 경사·실제 CharacterBody2D를 재사용한다. SP의 R/death/Input lifecycle은 유지, Co-op은 그 lifecycle을 실행하지 않는다. Host body layer2/mask1, Client replica layer/mask0/물리 비활성. Player 상호 충돌·영역 벽 없음(임시 baseline, 실제 Stage 경계 규칙 미확정).
- P1 Spawn은 P2-owned Graph x0~14 중앙 x7, P2는 P1-owned x14~28 중앙 x21. 실제 SegmentShape2D에서 유효 segment를 찾고 그 위 105px에 배치한다. 중앙이 끊긴 Graph는 가장 가까운 실제 segment 사용, segment가 없으면 준비 실패/EDIT 복귀. y=2 검사 Graph에서 World P1=(470,355), P2=(1170,355); Y는 확정 Graph에 따라 바뀌며 착지는 수식/좌표 판정이 아닌 `move_and_slide` contact로만 확정.
- Host는 local P1 input과 검증된 P2 intent로 60Hz 기존 Physics 실행. Client는 InputMap A/D·방향키/Space·기존 Up jump edge를 전송하고 자체 물리/예측을 하지 않는다. input은 session/load/transition/PLAY·slot2·증가 sequence·axis[-1,1]/jump bool 검증; position/velocity 제출·상대 slot·stale packet 거부. 최신 axis + 누적 jump edge 1회 소비, 250ms 입력 없으면 정지 intent.
- snapshot은 Host authoritative tick + 두 slot position/velocity/grounded/visual rotation/적용 input sequence만 전송. 60Hz 기준 3 tick마다 20Hz, 기존 reliable control transport 재사용. Client는 Host-only/session/phase/load/transition·증가 tick·유한 숫자/두 slot을 검증해 즉시 표시. prediction/reconciliation/interpolation/lag compensation 없음; 인터넷 지연·reliable backlog/보이는 끊김은 이번 미검증/MP8B2 후속.
- 당시 UI(현재 MP8B1.5 참조): PLAY를 header에서 제거하고 기존 하단 Graph Confirm/Ready 행에 배치. Client는 버튼 대신 `HOST가 시작합니다`, PLAY에서는 전체 Editor/세 조작부 숨김. 상단 Lobby/Ping/종료 유지. 기존 Dark Navy/Mint + P1 Mint/P2 청회색/작은 slot label, 이름표/HUD 재설계 없음.
- 실제 검사: 양쪽 ACK 전 body 없음, Host/Client 입력 자기 slot만 이동, 두 실제 Graph contact 착지/좌우/점프/공중 중력/끝 낙하, EDIT Collision-OFF probe의 실제 통과, 양쪽 snapshot 동일·authority/slot/stale input/session/tick 거부, PLAY 이탈·새 session Spawn/tick/queue 초기화 PASS. Peer 이탈/Host 종료는 기존 Lobby/session 수명 사용; 이어하기/Death/Respawn 없음.
- MP8A barrier·MP7 native/signal·MP6 load·Carousel·Lobby/3번째 제한·Transport/Ping pair, SP Home/Editor/Parser/Domain/fix/current_fix6·기존 wedged/slope/jump 32 fixtures, parse/관련 Scene PASS. 격리 wrapper 때문에 MP7 harness의 출력 label은 resource_path 분기에 따라 MP6이나 실행은 MP7 전체이다. 자동 보완 2/2회(테스트 포트 wrapper init, JSON slot 숫자 검증), 기능 최종 pair exit0. 기본 UDP 7777 pair도 동일 최종 코드로 PASS. 직접 GUI·LAN/인터넷·지연/손실/장시간·모든 Stage Clear는 미검증. cleanup/환경 종료 경고는 STATUS 참조.

## MP8B1.5 — EDIT/PLAY Presentation·색 체계 정리 완료

- 같은 Co-op Stage/World 인스턴스를 유지한다. EDIT는 기존 상대 영역 view/700×500 패널과 Editor·Confirm/Ready/Host PLAY 및 네트워크 header, 좌표 Grid/축/눈금을 표시한다. PLAY 준비/PLAY는 header/Ready debug text·Editor/수식/Domain/좌표/Preview/reference를 숨기고 confirmed Graph·두 Player를 표시한다. 새 HUD/Pause/EDIT↔PLAY Fade 없음. ESC의 기존 공동 Lobby 복귀 유지.
- PLAY의 SubViewportContainer와 Ivory 배경은 창의 전체 사용 영역(position0/size=Stage size)이다. 기존 자기 영역 Camera 중심 P1=(470,360)/P2=(1170,360)은 그대로, zoom=min(width/700,height/500)로 기존 영역 높이를 보존한다. 1280×720은 canvas_items/expand 논리 크기1900×1068/zoom2.136, 1900×960은 zoom1.92. World/Graph/body transform·Spawn·이동 범위는 변경하지 않으며 추적 Camera/중앙 벽 없음.
- Co-op 전용 palette: World #F4EFE3, Grid #DDD6C8, Axis #8C928F, Coordinate/slot text #4D5654. Menu Dark Navy·Single Player Theme 유지. P1 Player/소유 Graph #37CFC8, P2 #FF946B; P1 Graph는 P2 영역에서도 Cyan, P2 Graph는 P1 영역에서도 Coral. Draft는 같은 owner 색 alpha0.5, confirmed alpha1. 기존 GraphPlatform draft alpha0.35와 별도 modulate의 이중 감쇠 대신 Co-op 표시만 지정한다.
- 원본 UDP7777/127.0.0.1 두 비-headless 프로세스: 양쪽 EDIT/PLAY·두 해상도 총8 PNG 렌더/rect·동일 World/owner color·Spawn 불변 PASS. 실제 InputMap 이벤트로 두 Player의 x14 경계 통과/Graph 지지 확인. MP8B1 착지/이동/점프/중력/끝 낙하·authority/stale 입력/snapshot·이탈/새 session, MP8A/MP7 native+signal/MP6/Carousel/Lobby·3번째/Transport/Ping, SP Home/Editor/Parser/Domain/Player/경사·Graph 영향 범위 회귀 PASS. 색 취향과 실제 사용자 키보드 체감은 자동 PASS 범위 밖이다.
- 자동 표시 보완1/2회: Preview 이중 alpha와 가장자리 좌표 숫자 배치/크기. 최종 parse/7 Scene 로딩·git diff/check·변경 전 파일 hash/물리 함수 대조 PASS. 기존 자동 추가 창 cleanup 오류 이번 pair 미재현/해결 선언 없음; 환경 certificate/editor settings·SP 종료 잔여 경고 유지. LAN/인터넷·80~100ms/손실/장시간은 이번 미실행. MP8B2·다른 Gameplay 없음.

## 다음 Batch 후보 — MP8B2 (미착수)

| 범위 | 착수 전 필요한 결정 / 검증 |
| --- | --- |
| Client prediction / reconciliation / 상대 interpolation | Host authority/slot/session/tick/현재 물리 step 보존. Client 자기 입력 sequence별 history → 같은 실제 Physics로 임시 예측 → Host가 적용한 input ACK/transform으로 보정·미확정 입력 재적용을 작은 범위로 결정. 상대는 Host snapshot buffer를 통한 시각 보간만 사용하고 실제 물리/접촉 판정을 화면 보간으로 대체하지 않음. 전송 방식/주기·80~100ms/손실 검사도 별도 범위 확정 후 구현 |
| 이후 별도 Batch | Coin/Exit/Death/R/Item/점수·reset/Pause·실제 맵·지연/LAN/인터넷/SP 회귀. Stage 2 X Range/Formula Composer는 기존 후속 방향이며 이번에 구현 없음 |

## 현재 남은 검증 / 후속 결정

1. MP5 실제 GUI는 사용자 확인 완료. 기존 자동 추가 창 Scene 교체/cleanup 오류는 미해결 제한으로 유지하며 별도 요청 전 수정하지 않는다. MP5.1 Carousel 조작감/가독성은 사용자 직접 확인 대상이다.
2. MP7의 실제 사용자 두 창 입력/Confirm·READY Focus/가독성과 최신 Graph 동기화의 LAN/인터넷·지연 검증. 자동 localhost PASS를 원격/사람의 UI 확인으로 확대하지 않는다. MP6 Fade/ESC/재입장은 보존한다.
3. MP8B1 baseline과 MP8B1.5 presentation의 기본 UDP7777 localhost 회귀 PASS. 최신 두 해상도에서 Ivory/ownership 색·Preview 대비/좌표·전체 창 PLAY와 직접 조작감 확인은 남는다. MP8B2 예측/보정/보간은 별도 요청 대기이며 기존 승인 규칙은 재승인 대상이 아니다.
4. 이후 Batch에 남길 Death/Exit/Coin/Item·점수/reset·R 사건 경계와 카메라/UI 상세를 구분하고 구현 순서를 승인.

**이번에 명시된 규칙은 사용자 확정이며 재승인을 요구하지 않는다. 나머지는 후보/미확정으로 유지한다. MP7 EDIT Graph 범위는 구현/localhost 검증 완료다. 후속 UX 방향은 문서에만 기록한다. MP8B1과 MP8B1.5는 구현/기본 포트 localhost·두 해상도 검증 완료, 직접 확인 잔여를 구분한다. MP8B2는 별도 요청 전 구현하지 않는다.** 기록은 [STATUS.md](STATUS.md), [AI_WORKLOG.md](AI_WORKLOG.md)에 남긴다. commit/push 없음.
