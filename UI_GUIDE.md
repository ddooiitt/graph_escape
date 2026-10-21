# Graph Escape — 유지할 UI/UX 규칙

2026-10-01의 Scene·Theme·공통 UI 코드를 기준으로 정리했다. 화면별 구현 상태는 [STATUS.md](STATUS.md), 작업 일정은 CURRENT 문서에서 관리한다.

## 2026-10-17 UI 전면 개편 (최신 — 아래 절과 다르면 이 절을 따른다)

- 상세 규칙은 프로젝트 스킬 [.claude/skills/graph-escape-ui/SKILL.md](.claude/skills/graph-escape-ui/SKILL.md)(팔레트·글자 크기·버튼/패널 값·배치·도트 아이콘), 공용 값은 [scripts/ui_style.gd](scripts/ui_style.gd).
- 모양: 평면 채움 + 남색 3px 테두리 + 아래만 두꺼운 테두리. glow·흐린 그림자 없음. 대화창 뒤는 남색 45% 덮개.
- 포커스: **모든 화면 노란 바깥 테두리 하나**로 통일(아래 "Clear/Pause는 민트 2px", "SP chrome gold 2px" 등 화면별 포커스 규칙을 대체).
- 글자: Godot 기준 20 미만 금지(적용한 화면부터).
- 아이콘: 도트 PNG(`assets/sprites/`), 단색은 흰색으로 만들고 색을 입힘, 도트 노드만 nearest 필터.
- 적용 범위(2026-10-17): 홈·설정·싱글 퍼즐(UI-0~UI-2), 튜토리얼·싱글 모험·멀티 접속·모드·선택·퍼즐·모험 화면(UI-3·UI-4) — 시안 S1~S17 전부. 아래 기존 절의 Focus·색·글자 규칙 중 이 절과 다른 것은 이 절이 대체한다(월드 안 그림·좌표 공간 규칙은 그대로).
- 공용 배치 도우미(`ui_style.gd`): `header()`(뒤로 아이콘 + 제목 + 보조 줄), `bottom_hints()`(왼쪽 아래 키 안내), `window_title()`(대화창 아이콘 제목), `icon_button()`, `flat_check()`. 새 화면은 이것부터 쓴다.

## 시각 체계

- (2026-10-06 갱신) SP 메뉴·Gameplay chrome·Pause/Clear·Audio Settings는 Co-op과 같은 Warm Cream/Soft Beige 배경·패널, Navy 본문, Teal 제목, Coral 주요 행동, Mint 보조 강조를 쓴다. SP Gameplay 좌표 공간은 Co-op과 같은 Ivory `#F4EFE3`·Grid `#DDD6C8`·Axis `#8C928F`·좌표 글자 `#4D5654`를 쓴다. SP Player는 Ivory 대비를 위해 Cyan `#37CFC8`이다. 고정 지형은 Warm(`#C4895A`, 밟는 윗면 `#E9C290`), 위험물은 `#E0604F`, Coin은 Coin Yellow에 진한 테두리를 쓴다. PLAY에서는 좌표 격자·축·숫자를 숨기고 World를 지도 영역 중앙에 표시만 이동한다(Item Workspace가 열리면 그 위 영역 기준). EDIT는 격자와 원래 위치를 유지한다. Stage Select 미니 Preview도 같은 Ivory·격자·Warm 지형·Cyan Player 팔레트를 쓴다. Graph·Player·Coin이 배경보다 명확히 읽혀야 한다.
- 의미 색: Mint `#73E0CC`(정상/권장), Coin Yellow `#EDC76B`(Coin/초과 경고). Cream 위에서는 이 의미 색을 Navy chip 위에 표시해 대비를 유지한다. 본문 Navy `#21384F`, 보조 `#5F6B73`, 제목 Teal `#247B72`. 실제 값은 [stage_13_ui.gd](scripts/stage_13_ui.gd)와 [stage_13_entity_visual.gd](scripts/stage_13_entity_visual.gd)를 따른다.
- (2026-10-08, B3) 모험 PLAY: 왼쪽 아래 반투명 키 안내 틀(이동·점프·E·ASDF·ESC, B5에서 방어 키 추가), 아래 가운데 ASDF 4칸(선택 칸 Navy 3px, 편집창이 열리면 숨김). 모험 이동은 방향키 전용(A/D는 인벤토리).
- (2026-10-08) 멀티 화면 공용 [coop_ui_theme.tres](themes/coop_ui_theme.tres)의 Button·LineEdit Focus는 Navy 3px 테두리 + 밝은 채움이다(크림 배경에서 방향키·Tab 위치가 보이도록, 사용자 선택).
- Focus는 화면별 현행 스타일을 보존한다. **Clear/Pause는 민트 2px 외곽선**, Home과 공통 Theme의 기본 Focus는 노란 계열이며, SP Gameplay chrome 버튼은 2px gold(`#D9A42E`)다. 모든 화면이 Mint Focus라고 가정하지 않는다.
- Graph 수 등 **정상/권장 범위 상태는 기존 UI와 어울리는 초록·Mint 계열**, 점수 기준을 초과한 경고 상태는 Coin Yellow 계열을 사용한다. 위험/경고 의미가 아닌 상태에 불필요하게 빨간색을 사용하지 않는다.
- 얇은 테두리·둥근 모서리·낮은 대비 격자를 사용한다. 과한 glow/장식을 추가하지 않는다.
- [home_theme.tres](themes/home_theme.tres)는 Home 전용, [prototype_ui_theme.tres](themes/prototype_ui_theme.tres)는 Stage Select 및 Gameplay 스타일 기반이다. [ui_theme.tres](ui_theme.tres)도 기존 코드에서 사용하므로 임의 삭제/통합하지 않는다.
- Kenney Future는 영문 타이틀에 사용한다. 그 밖의 모든 글자(한글·영문 본문, 맵 위 글자)는 프로젝트 기본 글꼴 Pretendard Bold(`project.godot` `gui/theme/custom_font`, 2026-10-21, OFL)다. 화면마다 글꼴을 따로 지정하지 않는다.

## Asset과 World 표현

- 기존 [Kenney UI](assets/ui/kenney_ui) PNG/9-slice 스타일과 [Abstract Platformer](assets/world/kenney_abstract_platformer)를 재사용한다. 라이선스 원문은 각 폴더의 `License.txt`에 있다.
- Player/Coin/Exit/spikes/MovingHazard 시각과 미분·적분·중력 아이콘은 공통 Entity visual의 정의를 따른다. World·Inventory·Item Workspace의 식별을 일치시킨다.
- 시각 회전/반전과 Collision을 분리한다. Graph는 Sprite 발판으로 대체하지 않고 기존 Line/Color/Label을 유지한다.

## 화면 구성과 입력

- Home: 현재 시작 버튼 하나와 Stage Select 전환, AUDIO SETTINGS 버튼, 왼쪽 메뉴/오른쪽 그래프 장식, 초기 시작 Focus를 유지한다. ESC 종료 확인은 기존 Home 패널/노란 Focus를 재사용하고 종료는 빨간색, 계속하기는 Mint로 표시한다. 초기 Focus는 계속하기이며 Dialog 안에서 탐색하고 배경 입력을 차단한다. 계속하기/ESC로 닫으면 시작 버튼 Focus를 복원한다.
- Stage Select: Card Grid + 지도/정보 Preview + PLAY/BACK. 잠긴 Card도 정보를 볼 수 있으나 실행은 차단한다. 방향키로 Card와 PLAY/BACK을 왕복하고 Enter/Space로 확인한다. ESC는 Home으로 돌아간다.
- Gameplay: Top HUD, Right Context, EDIT Bottom Workspace를 공통 구조로 사용한다. PLAY에서는 편집 영역을 접고 이동 공간과 최소 HUD를 우선한다.
- 수식 입력과 Graph 목록/선택/EDIT/DEL/PLAY의 구분을 유지한다. Domain은 선택 체크를 켰을 때 입력을 표시하며 기본은 OFF다.
- **일반 EDIT 화면에서는 현재 Graph 수와 해당 Stage의 100점 허용 Graph 수를 `Graphs 현재 / 기준` 형태로 표시한다.** 예: `Graphs 0 / 2`, `Graphs 2 / 2`, `Graphs 3 / 2`.
- Graph 수 표시는 기존 점수 시스템의 `recommended_graph_count` 등 실제 100점 기준 데이터를 재사용하고, UI만을 위한 별도 기준값을 중복 생성하지 않는다.
- 현재 구현은 일반 EDIT의 우측 정보 영역에서 `recommended_graph_count`를 재사용한다. 이는 전체 Coin 수집 시 효율 만점 기준이며, 추가 가능한 최대 Graph 수와는 별개다.
- 현재 Graph 수가 100점 허용 수 이하이면 초록·Mint 계열을 유지하고, 초과하면 Coin Yellow 계열로 변경해 감점 가능성을 즉시 알린다.
- Graph 추가·삭제·Stage 변경 시 Graph 수 표시는 즉시 갱신한다.
- H 함수 도움말 Overlay가 열려 있는 동안 Graph 수 표시가 도움말을 가리거나 시선을 분산시키지 않도록 숨기거나 적절히 비활성화한다. Overlay를 닫으면 일반 EDIT 표시로 복원한다.
- Graph 수 표시는 **Graph 개수 제한을 의미하지 않는다.** 기준을 넘어도 Graph 추가는 가능하며, 높은 점수 기준을 알려주는 정보 UI로만 사용한다.
- 미분·적분은 Bottom Item Workspace에서 대상을 선택하고 Map에서 Preview를 확인한다. 적분 C와 Apply/Cancel이 분명해야 한다. 중력 선택은 Map 영역 Overlay를 사용한다.
- Clear: 결과 Card와 Retry/Next/Stage Select, 초기 Retry Focus. 마지막 Stage에서는 Next를 제외한 탐색 순서를 구성한다.
- Pause: Resume/Restart/Audio Settings/Stage Select, 초기 Resume Focus. ESC 재개와 방향키 순환을 유지한다. Home/Pause 공용 Audio Settings는 BACK/ESC로 닫고 호출 버튼 Focus를 복원하며 Pause에서 닫아도 일시정지를 유지한다.
- 키보드와 마우스 모두 지원한다. 입력창 편집, Item 선택, 메뉴 확인, PLAY 이동의 입력 문맥을 혼동하지 않는다. 메뉴의 Space 확인과 PLAY의 Space 점프는 서로 다른 문맥이다.

## Online Co-op 최소 UI 원칙

- 현재 독립 Scene 흐름은 **Player Name → HOST/JOIN → LOBBY → Fade → Co-op Stage Select**다. 기존 Single Player 진입 흐름을 보존하고 별도 모드로 연결한다. 기존 독립 [online_transport.tscn](scenes/online_transport.tscn)을 재사용한다. MP2에서 HOST 생성 또는 JOIN 성공 시 같은 패널에 LOBBY를 표시하며 Host/Client 역할·Host 확정 Ready/Not Ready·자기 Ready 변경을 제공한다. Host에는 방 종료, Client에는 연결 해제를 표시하고 해제 후 HOST/JOIN으로 복귀한다. MP5에서 세션 이름(trim/1~12자/빈 이름 금지/중복 허용)을 역할/Ready와 함께 표시한다. 둘 다 Ready이면 입력 잠금과 Host 확정/양쪽 완료 확인으로 Fade Out/In 후 [Co-op Stage Select](scenes/coop_stage_select.tscn)를 표시한다. 텍스트 STAGE 1/2·Host 좌우 선택, Stage 1 ENTER/Space 로드와 Stage 2 placeholder 진입 잠금을 제공한다. 맵 Preview는 없다. MP6에서 테스트 Stage 1 로드/공동 EDIT UI까지 연결했다. Ready 완료에 따른 PLAY/게임 시작도 없다. Home 메뉴 연결은 현재 미구현이다.
- 기존 Dark Navy/Mint, Theme·패널·버튼·Focus와 키보드/마우스 입력 규칙을 재사용한다. HOST/JOIN의 IP 입력·연결 상태와 LOBBY의 Host/Client·Ready 상태를 명확히 구분한다.
- MP4의 미승인 UI 후보는 [CURRENT_PLAN.md](CURRENT_PLAN.md)를 따른다: 작은 맵 전체 고정 view·P1/P2 색/이름표·공동 phase/Ready·공유 Coin/팀 Graph 수·개인 Item과 요청자 표시 정도로 제한한다. Dark Navy/Mint와 기존 패널/Focus를 재사용한다. 완성형 Gameplay HUD는 미구현이며 PLAY는 MP8A/MP8B1의 승인 범위로만 구현했다. 나머지 규칙 승인 후 필요한 범위만 추가한다.

## 2026-10-06 Co-op 규칙 확장 UI (Stage 2 기능 테스트)

위 Co-op 절의 “Stage 2 placeholder 진입 잠금”, “EDIT/로드 중 ESC는 공동 Lobby”, “개인 낙사 Spawn 복귀”, “Retry/Next/Stage Select 없음”은 당시 이력이며 아래가 현재 정책이다.

- Stage Select: 카드 1장에 확정된 Stage(1·2)를 표시하고 `← 이전 STAGE / 다음 STAGE →`로 실제 Stage 사이만 이동한다. Host 입력은 바로 확정하고, Client의 ←/→/Enter는 요청이며 Host가 확정한다는 안내를 표시한다. BACK/ESC는 연결을 유지한 공동 Lobby 복귀, `방 종료`/`연결 해제`는 별도 버튼이다.
- EDIT: 상단 action은 `STAGE SELECT`·`PING`·`방 나가기`다. ESC와 STAGE SELECT는 확인 Dialog(초기 Focus는 취소) 뒤 공동 Stage Select로 돌아간다. 실제 Spawn 위치에 P1/P2 색 사각형과 `P# 이름 시작`을 표시하며 PLAY와 같은 계산을 쓴다. 계산할 수 없으면 상태 카드에 `시작 위치 미정`을 표시하고 Graph 변경·확정·Stage 변경 때 갱신한다.
- PLAY Item: 좌측 HUD 각 행 아래에 인벤토리를 `ITEM  [1] d/dx×1` 형태로 표시하고(상대 행은 번호 없이 개수만) 자기 Item만 숫자키 1~9로 사용한다. 미분·적분 UI는 하단 중앙 패널(대상 P1/P2 Graph ←/→, 적분 C 입력, Enter 적용, ESC 취소), 중력 UI는 방향 선택 패널이다. Item UI가 열리면 **사용자 자신의 Camera만** 전체 맵으로 균일 줌아웃하고, 상대 화면은 Follow Camera를 유지하며 UI·Focus를 강제하지 않는다. World는 정지하지 않는다.
- 미리보기: Host가 계산·확정한 미리보기를 두 화면에 요청자 색 alpha0.5 선과 `P# 미리보기` label로 표시하며 Collision은 없다. 원래 Graph(소유자 색 alpha1)와 구분한다. 취소·적용·Death·EDIT 복귀·Pause·Scene 종료 때 미리보기와 줌아웃을 정리한다.
- ESC 우선순위: 확인 Dialog 닫기 → Item 취소 → 공동 Pause/재개. Pause는 두 화면에 반투명 Cream overlay, `PAUSED · 두 플레이어 공통`, `RESUME [Esc]`(초기 Focus)·`STAGE SELECT`·`방 나가기`(둘 다 확인 후)를 표시한다.
- Clear: STAGE CLEAR 아래 `RETRY`(초기 Focus)·`NEXT STAGE`·`STAGE SELECT`. 마지막 Stage에서는 NEXT를 숨긴다. Client 선택은 Host 확정 요청이다.
- 공동 Death·리셋은 별도 Death 화면 없이 두 Player를 즉시 Spawn에 되돌리고 HUD(Coin·인벤토리·탈출 표시)를 함께 초기화한다.

## 수정 시 확인

공통 Script/Theme를 우선 재사용하고 Stage마다 별도 디자인 규칙을 늘리지 않는다. 기존 NodePath·Signal·상태 전환을 보존한다. 프로젝트 기준 viewport는 1900×960, `canvas_items/expand`이며 1280×720과 실제 사용 화면에서도 겹침·잘림·Focus·마우스 조작을 확인한다. Headless rect 검사만으로 시각 품질을 확정하지 않는다.

- MP5.1 Co-op Stage Select: 중앙 선택 카드가 가장 큰 가로 Carousel, 좌우 인접 카드 일부 표시/0.24초 이동·중앙 스냅. Host Left/Right, Enter/Space 선택 신호, Client는 확정 index의 애니메이션만 표시한다. A/D/키 반복은 메뉴 선택에서 제외하며 ESC는 Host 확정 공동 Lobby 복귀/Ready 해제(연결 유지). SP Stage Select도 방향키 탐색을 유지하고 Gameplay A/D는 그대로 보존한다. STAGE 1/2는 UI 검증 항목이며 실제 맵 수 승인 아님.

- MP6 당시 범위: Co-op Stage 1은 Grid/축/눈금과 기존 Graph Editor 입력 패널 생성 함수를 재사용한다. 양쪽 loaded/Fade In 완료 후에만 로컬 수식/Domain draft 입력을 허용하며 Graph 확정/PLAY 버튼은 활성화하지 않는다. EDIT/로드 중 ESC는 공동 Lobby 복귀 요청, EDIT의 LOBBY/PING/연결 종료는 기존 Transport에 연결한다. STAGE 2는 placeholder/ENTER 잠금. 새 Co-op Editor 디자인·PLAY 화면/좌표 제거는 후속 범위다.

- MP7 당시 범위: 기존 Editor 패널을 재사용하고 **GRAPH CONFIRM / READY**를 분리한다. 기본 Enter는 Confirm, READY Focus의 Enter/Space 또는 버튼은 별도 Toggle. 타이핑/Preview는 READY를 해제하지 않으며 새 변경본 Confirm 성공만 해당 slot READY OFF. Stage 1 X RANGE는 숨김/잠금(P1 Graph 14~28, P2 Graph 0~14). 양쪽 동일 World/확정 Graph, Camera만 상대 플레이 영역을 본다. 두 slot CONFIRMED/READY/revision·PLAY_CAPABLE을 표시하고 Graph Collision/PLAY/Player는 OFF/미구현. localhost 입력/동기화 검증 PASS이며 실제 가독성/Focus는 사용자 확인 필요. Stage 2 수동 X Range, 버튼식 Formula Composer(방향키 이동/Enter 삽입), 숫자키 Item slot/Stage 3 Item은 후속 방향만 기록하고 이번에 구현하지 않는다.

- MP8A 당시 범위: 기존 Co-op EDIT header에 Host PLAY 버튼을 최소 추가한다. 두 confirmed/READY + EDIT/2 peer 연결 때만 활성, 누르는 순간 Host 재검증. Client는 HOST PLAY 비활성 표시. 준비 중 Editor/Confirm/READY 잠금, 양쪽 준비 ACK 뒤 PLAY 확정. Editor/수식/Domain/Preview·Grid/축/눈금/숫자·Graph 수식 label/reference 숨김, confirmed Graph만 유지. 기존 header의 phase/이름/Ping/Lobby/종료 재사용하며 새 PLAY HUD 없음. Camera는 EDIT 상대 영역/PLAY 자기 영역으로 최소 변경, World 좌표/Graph 위치는 동일. Collision은 준비 중 OFF/최종 PLAY ON. EDIT→PLAY Fade/추적/줌 애니메이션·Player UI는 추가하지 않는다. 이탈은 기존 Lobby/session 정리이며 R/Pause UI 없음.

- MP8B1 당시 UI(현재 정책은 아래 MP8B1.5): PLAY를 상단에서 제거하고 하단 GRAPH CONFIRM/READY 행의 READY 옆에 둔다. Host만 조건 만족 시 사용, Client는 비조작 `HOST가 시작합니다` 안내. 최종 PLAY에서 세 조작부/Editor 전체 숨김, 상단 LOBBY/PING/연결 종료 유지. P1 Mint/P2 청회색의 기존 사각 Player와 작은 P1/P2 label만 사용한다. 두 Player는 공통 World에 존재하고 Camera는 자기 영역 고정; 화면 밖 상대를 별도 HUD/추적으로 표시하지 않는다. 추적/줌/완성형 이름표·새 HUD 디자인 없음.

- MP8B1.5 현재 Co-op presentation: 메뉴는 기존 Dark Navy/Mint, EDIT/PLAY World는 Ivory `#F4EFE3`. Grid `#DDD6C8`, Axis `#8C928F`, Coordinate/slot text `#4D5654`. P1 Player·P1-owned Graph `#37CFC8`, P2 `#FF946B`; 교차 담당 영역과 색 소유권을 혼동하지 않는다. Draft는 같은 owner 색 alpha0.5, confirmed alpha1. Co-op palette/grid script만 사용하며 SP Theme/World 표현은 변경하지 않는다.
- EDIT는 기존 상대 영역 view와 수식/하단 Confirm·Ready·Host PLAY(Client 비조작 안내)·좌표/네트워크 header를 유지한다. PLAY 준비/PLAY는 Editor/Domain/Preview/reference/Grid/축/눈금/숫자·상단 LOBBY/PING/연결 종료/phase debug 표시를 완전히 숨긴다. 연결 기능과 기존 ESC/Lobby 흐름은 보존하며 새 HUD/Pause/Fade 없음.
- PLAY World/배경은 같은 Scene에서 창 전체(position0/size=Stage size), 고정 자기 영역 Camera 중심과 700×500 원래 영역의 높이를 보존하는 균일 fit zoom만 사용한다. World/body transform·Physics는 변경하지 않으며 추적/경계 벽 없음. 1280×720·1900×960 양쪽 렌더/입력 rect 검사 PASS; 최종 색감·작은 좌표·반투명 Preview 대비는 사용자 화면 확인 대상이다.

- MP9A 최신 PLAY HUD: 좌측 상단 screen-space (20,20)의 작은 세로 VBox에 **P1 Lobby 이름/상태 → P2 Lobby 이름/상태 → Coin n/3**. 이름은 한글 Unicode 1~12자/trim/blank 금지/중복 허용/저장 없음, identity는 기존 slot/peer/session이다. ownership marker는 P1 Cyan/Mint·P2 Coral/Orange를 항상 유지하며 탈출 상태는 **✓ + 탈출 완료 + 초록 테두리**로 표시한다. PLAY Player 이름표도 실제 display name을 사용한다. 기존 World/Editor/palette/고정 Camera 정책은 유지하고, 두 Exit 완료의 결과는 상단 중앙 **STAGE CLEAR**만 표시한다. R placeholder·Retry/Next/Stage Select·Score·EDIT redesign 없음. 이전 절의 새 HUD 없음은 당시 MP8B1.5 범위다.

- **MP9B 최신 PLAY Camera 정책**: Host P1/Client P2 자기 실제 body만 Camera2D follow, smoothing speed12.0. 기존 균일 fit zoom은 창 resize에만 적용한다. limit은 StageData grid bounds World `(120,110)~(1520,610)`이며 물리 벽/Player 제한이 아니다. viewport 높이가 bounds 높이와 같아 표시 중심 Y는360으로 clamp되며 수평 follow는 중앙을 넘어 이어진다. 자기 Exit 후 마지막 유효 화면 중심으로 정지, spectator 없음. Respawn은 Camera target을 Spawn에 즉시 정렬/reset_smoothing 후 follow 재개. EDIT/준비는 기존 영역 Camera다. 위 MP8B1.5/MP9A의 고정 PLAY Camera는 당시 이력이다.
- MP9B Stage 1에는 공통 Exit가 `(820,310)`에 정확히 하나다. 두 slot 실제 Area 접촉을 독립 확정하며 두 번째에서 Joint Clear 한 번. 개인 낙사는 즉시 자기 Spawn 복귀만 표시하고 Coin/HUD/한글 이름/ownership을 유지한다. Death UI/새 아트/R 아이콘은 추가하지 않는다. 1280×720·1900×960 자동 렌더와 bounds/World transform 검사를 수행하며 실사용 체감은 직접 확인한다.


## 2026-10-06 현재 Home / Multiplayer Warm UI

이 절은 위 Home/Co-op의 Dark Navy 메뉴·두 placeholder Carousel·EDIT 고정 view에 대한 최신 변경이며 SP Stage/PLAY/Pause/Audio의 기존 정책은 유지한다.

- Home·Online Co-op 메뉴는 Warm Cream/Soft Beige 배경과 Navy text/얇은 border, Coral 시작/Confirm/Host PLAY, Mint Online Co-op/Ready, 기존 Kenney texture를 사용한다. Home theme는 전용, Co-op은 themes/coop_ui_theme.tres 공용이며 SP prototype_ui_theme은 보존한다. 참고 이미지의 맵/장식/추가 Slot/Stage는 복제하지 않는다.
- Lobby는 연결 입력 왼쪽/정확히2인 이름·Ready text 오른쪽이다. 기존 양쪽 Ready 자동 Fade/Stage Select 흐름을 보존하고 독립 START를 추가하지 않는다. Ready 색만으로 상태를 전달하지 않는다.
- Stage Select에는 실제 Stage1만 표시하며 detached 실제 Scene의 Coin/Exit 위치 Preview를 재사용한다. Graph/Spawn은 수식 확정 전 미정이므로 가짜 발판/Player를 그리지 않는다. Host의 진입 action은 EDIT를 명시하고 Client 대기/Back은 연결을 유지한다.
- EDIT는 Viewport의 화면 크기/Camera 표시 zoom만 조정해 Preview와 하단 입력 영역을 분리한다. World/Graph 좌표·고정 Domain·Collision은 유지한다. 직접 타이핑/Confirm/Ready/Host PLAY는 작동하며 Composer 후보 버튼은 ‘준비 중’으로 명시한 disabled UI다. 기능이 존재하는 것처럼 표시하지 않는다.
- PLAY는 기존 Ivory 전체 World/MP9B Follow Camera와 소형 좌측 HUD를 유지한다. P1/P2 marker+실제 이름+플레이 중/탈출 완료 text, TEAM COIN, 완료 시 ✓·초록 border. MP9C용 R 표시는 구현할 때 추가하며 현재는 이름 아래 status 행/여백만 준비한다. 우측 대형 패널 없음.
- 1280×720/1900×960 실제 PNG/rect 확인은 STATUS에 기록하며 LAN/OS IME/실사용 가독성·조작감은 별도 직접 확인한다.
- (2026-10-06 갱신) Co-op EDIT Preview는 원래 700×500 비율과 균일 zoom을 유지한다. Graph 기울기가 왜곡되는 축별 zoom을 쓰지 않으며, 바로 위 EDIT 항목의 “화면 크기/Camera 표시 zoom만 조정” 원칙은 그대로다. Stage Select의 Host 진입 버튼은 실제 동작대로 `EDIT 시작`으로 표기한다. 참가자 이름/Ready와 담당 영역 표시는 실제 Transport·규칙 데이터만 쓴다.
- Co-op ownership은 Player 이름표 pill, EDIT 상태 카드, Stage Select 칩의 테두리에도 P1 Cyan/P2 Coral로 유지한다. 이름표가 겹치면 표시 offset만 조정하고 body/Collision은 건드리지 않는다. PLAY HUD는 이름·상태 한 줄 행과 Team Coin 행으로 구성한다. Co-op 전용 시각 변경(Exit 등)은 Co-op wrapper/instance에만 적용하고 SP Scene은 바꾸지 않는다.

## 2026-10-07 멀티 모험 모드 UI 방향 (계획, 미구현)

사용자 합의 방향이며 구현 사실이 아니다. 근거와 확정 항목은 [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md) U01~U43. 위 SP·Co-op 현행 정책은 새 모드가 검증되기 전까지 유지한다. 아래 중 “미정”은 확정으로 읽지 않는다.

- **Home(B1 구현, 2026-10-07)**: 싱글플레이 / 멀티플레이 / 설정 순서. 싱글 → 종료 Dialog와 같은 패널의 모드 창(퍼즐 모드 / 뒤로, 초기 Focus 퍼즐 모드, ESC=Home) → 기존 SP Stage Select. 멀티 → 기존 온라인 화면 → Lobby READY 후 Host 전용 모드 창(모험 모드 / 기존 Co-op (검증용), Client는 보기만) → 모험 스테이지 선택(카드 3장 열림·잠김·준비 중, Host만 ←/→·Enter, ESC=모드 창). 기존 Co-op 버튼은 B10에서 제거한다. 위 23행 Home 서술은 이전 이력이다.
- **구조**: 월드 > 스테이지 > 체크포인트(1-1, 1-2, 1-3). 체크포인트 구역 크기는 2800×700(56×14 단위, 2026-10-07 사용자 확정, 공통 고정값). 구역 전환은 둘 다 탈출한 뒤 페이드 + 다음 구역에서 벽에서 튀어나오는 등장. 1-1 시작 시 “1-1” 제목이 나타났다 페이드아웃. 좌상단 P1/P2는 플레이어 이름, 우상단 톱니바퀴(설정), 키 조작 시 마우스 커서 숨김, 상대가 화면 밖이면 방향 표시, 화면 끝에서 카메라 고정.
- **편집점**: 맵의 연필 아이콘 위에 서면 반투명 “G 수정하기”(편집 키 G, 2026-10-11 E에서 변경), 사용 중이면 “편집 사용 중입니다”. 편집 중 두 플레이어 모두 전체 맵으로 줌아웃했다가 끝나면 복귀. 편집자만 좌표 그리드(원점 (0,0)=영역 왼쪽 끝)를 보고, 상대는 확정 전 예시 그래프를 본다. 편집창은 수식 입력줄 + 숫자·함수·연산자 버튼(마우스 또는 방향키+Enter, 직접 입력), 확정은 `\` 키, 불완전한 식은 확정하지 않고 안내.
- **3-2 대포**: 대포 왼쪽 편집 아이콘, 오른쪽 막대사탕형 회전 아이콘(Shift+←/→, 90°/초, 그 위에 서면 반투명 키 설명). 대포 편집창은 타이핑 없는 버튼식(x, x², x³, sin, cos, log 등)이며 누르면 즉시 확정. 3-2·3-3은 줌 없는 한 화면 고정.
- **키(모험 모드 한정)**: 이동 방향키만, 인벤토리 A·S·D·F, 방어 Q W E R(한 번에 1방향, 먼저 누른 키 유지, 경계 195·142.5·90·37.5·−15°, 2026-10-11), 편집 G, 공격 1·2·3(보스전만). 점프는 누르고 있으면 착지마다 다시 뛰고, 코요테·점프 예약 각 0.1초(퍼즐과 같음, 2026-10-11). 방어 키 설명은 맵에 반투명 표시. 멀티 로비: 방이 없으면 ESC = 홈, 호스팅·참가 중에는 ESC 무시(2026-10-11). 퍼즐·튜토리얼 편집: G 추가·E 수정·D 삭제(수식 창이 닫혀 있을 때만), 추가 줄에 수정·삭제 버튼(2026-10-11). 멀티플레이에는 재시작 기능 없음. 퍼즐 모드(SP) 키 배치는 변경하지 않는 것으로 가정한다.
- **시각**: 피코파크 방향(맵 환경은 테두리 없는 형식 가능). 에셋·글꼴·스타일 선택은 기능 구현 후 사용자 결정. UI 문구는 2주차까지 전체 한글, 키 이름(QWERTYU, Shift)은 영어. 언어 선택 항목은 만들지 않는다.
