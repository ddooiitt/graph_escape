# Graph Escape — 현재 상태

날짜별 절이 위에서부터 최신순이다. **구현 확인**과 **당시 자동 실행**, **직접 확인 필요**를 구분한다. 2026-10-16 이전 절과 초기 요약(2026-10-01 기준 `4384be4`)은 [docs/archive/STATUS_2026-10-01_to_10-16.md](docs/archive/STATUS_2026-10-01_to_10-16.md)로 옮겼다(2026-10-19). 자동 검사의 알려진 실패는 [.claude/skills/godot-test/known-failures.md](.claude/skills/godot-test/known-failures.md)에만 둔다.

## 2026-10-23 — T4-E4 천장 화살 발사대를 천장 아래에 매달기 (Claude, 개발 세션)

- 메인 지시(CURRENT_PLAN T4, 위험도 낮음). 사용자: 천장 발사대가 천장 블록과 겹쳐 보임(T3-F1 뒤에도 남음).
- `adventure_stage.gd` `_add_launcher`: 천장 발사대(y ≤ 20)는 조준 방향으로 돌린 몸통의 윗면이 천장 판(y 0~20) 아랫면에 닿도록 내려 붙임(y 8 → 약 38~43). 화살도 그 자리에서 나가고, 조준형은 새 자리에서 다시 조준. 코드는 UXUI E3 commit `7c55294`에 같이 들어감(같은 파일).
- 해당: 멀티 모험 천장 발사대 24개 — 2-1(6), 2-2(2), 2-3, 4-2, 5-1(2), 5-2(3), 6-1(3), 7-2, 8-1, 8-3, 9-1(2), 9-2. 싱글 모험은 천장 발사대 없음(개발용 z2 하나, 겹침 없음).
- 확인: 임시 스캔(지움 안 함, `.godot/`)으로 화살 경로가 받침·땅·다른 발사대와 새로 겹치지 않고 조준형은 같은 목표에 닿음. 2-1 캡처로 판 아래 매달림 확인. `-Online adventure`는 27초 만에 E3 쪽 검사("Editor: own grid, whole-zone view…" — E3가 없앤 `_overview`를 아직 기대)에서 멈춰, 발사대가 있는 뒤 구역은 이 실행으로 확인 못 함(추후 검증 필요).
- 직접 확인 필요: 실제 플레이에서 천장 발사대 모양과 화살 타이밍(발사 위치가 약 30 px 내려감).

## 2026-10-23 — T4-E3 멀티 모험 편집 중 평소 카메라 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN T4, 위험도 낮음). T4-E1(6a2b64e)의 확대를 사용자가 거절("축소는 하지 마, 위가 다 잘린다") → 사용자가 고른 B안.
- `adventure_stage.gd`(UI 세션이 건드린 게임 파일): 편집 중에도 두 화면 모두 **평소 플레이 카메라**(배율·세로 범위 그대로). 구역 전체 보기(U11)와 E1 확대(`_apply_edit_view`, `EDIT_VIEW_*`)를 없앰. 편집하는 사람은 편집 격자가 화면 가로보다 넓을 때만 카메라를 격자 가운데로 가로 이동, 좁으면 그대로. 판단 기준은 ±5가 아니라 **격자 자체의 가로**(0~x_max). 편집이 끝나면 평소처럼 플레이어를 따라감. 한 화면 고정 구역은 그대로. 판정·네트워크 그대로.
- 지금 맵에서는 x_max 36인 1-3·2-3·3-1 첫 편집점(1800 px)만 가로 이동하고, 나머지(최대 20칸 = 1000 px)는 평소 화면 너비(1900×960에서 약 1385 px)보다 좁아 카메라가 움직이지 않음.
- 확인: 임시 캡처(지움, 연결 없이 플레이어 자리 카메라를 흉내 냄) 6-1·1-3 1900×960. static_check·parse_all PASS. 리뷰·회귀 생략(위험도 낮음).
- 주의(사용자 확인): x축이 낮은 편집점(예: 6-1 origin y 640)은 아래 편집 창이 화면 아래 약 3분의 1을 덮어 격자 x축 근처가 가려짐.

## 2026-10-23 — T4-E1 멀티 모험 편집 화면 확대 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN T4, 위험도 낮음). 사용자: 편집 창에 들어가면 맵 전체가 보여 너무 작다 → 편집 격자 양옆 5좌표만 보이게(격자·그래프 영역은 그대로, 보이는 범위만 확대).
- `adventure_stage.gd`(UI 세션이 건드린 게임 파일): 편집점마다 격자 x 범위 [−5, x_max+5]를 `edit_spans`에 저장. **편집하는 사람 화면**은 그 범위가 화면 너비를 채우는 배율로(`_apply_edit_view`), 세로는 같은 배율로 x축 1칸 위를 가운데에 두고 구역 안으로 맞춤. 지켜보는 상대 화면은 지금처럼 구역 전체(U11), 한 화면 고정 구역(3-2·3-3 등)과 대포 창은 그대로. 편집이 끝나면 원래 카메라. 화면 표시만 — 판정·네트워크 변경 없음.
- 선택: 메인 지시의 "세로는 격자 전체가 보이는 배율"은 격자 세로가 구역 높이 전체(약 15칸)라 2800 px 구역에서 지금과 배율이 거의 같아져 확대가 안 됨 → 사용자 요청(양옆 5좌표)을 우선. 세로로 격자 위아래 끝은 잘릴 수 있음.
- 확인: 임시 캡처(지움) 1-1·2-1 편집점, 1900×960·1280×720 — 격자 양옆 5칸까지 화면을 채우고 편집 창 위로 축·격자가 보임. static_check·parse_all PASS. 위험도 낮음이라 리뷰·회귀 생략. 실제 두 인스턴스 편집 흐름은 미검증.
- 사용자 확인: 편집 중 확대 체감, 그래프가 위로 높이 그려질 때 잘리는지.

## 2026-10-23 — T4-E2 멀티 감전 죽음 그림 (Claude, 도트 에셋 세션)

- 원인: R4-12D(073fbcb)에서 멀티는 죽음 종류가 부활 패킷에 없어 `adventure_stage.gd` `_show_death`가 늘 가시(부서짐) 그림을 그렸다. 감전 그림 파일은 있었으나 쓰이지 않음.
- 분류: 멀티 모험의 감전 = 살아 있는 전선(전기 그래프·맵 전선, 전기탑으로 켜진 것) 닿음(`_touches_live_wire`, 6-3 발전기 싸움 중 둘 다 쓰러짐 포함). 보스 레이저·화살·창·가시·덫·추락은 부서짐. 멀티 퍼즐(`coop_hazard`)은 가시 기둥·톱만 있어 감전 원인이 없음 → 부서짐 그대로 맞음.
- 수정: `_show_death`가 부활 직전 몸 자리에서 `_touches_live_wire`를 각 피어가 직접 보고 감전이면 `shock` 그림. 판정·네트워크 그대로(패킷 변경 없음). 같이 부활하는 다른 사람은 부서짐 그대로.
- 당시 자동 실행: static_check, parse_all PASS. 위험도 낮음, 리뷰 생략.
- 추후 검증: 멀티 모험 월드 2 전선 감전 화면(Host·Client 양쪽 그림).

## 2026-10-22 — T3 Codex 리뷰(c74fa25)·F3 Host Client 입력 소비 수정

- 사용자 직접 지정: 1단계는 무수정 리뷰를 먼저 보고한 뒤, P1이 없어 2단계 F3 구현. 리뷰 결과 P1 없음, P2 1건(늦은 `adv_restart`가 새 시도를 다시 초기화), P3 2건(옛 Backspace 키 설정이면 모드 전체 기본값 복원, 쓰러진 P2의 F 유지 기록 소실).
- F3(`online_transport.gd`, `coop_stage.gd`, `adventure_stage.gd`): `take_client_input()`의 `step=1`은 번호 있는 입력을 소비한 경우뿐. 큐가 비거나 250ms 조용하면 `step=0`, 퍼즐·모험 모두 P2 `simulate`를 건너뛴다. 빈 틱 axis=0으로 물체·상대 밀기도 지어내지 않는다. backlog 두 입력 소비는 각각 한 틱, 편집·쓰러짐 덮어쓰기도 step 표식을 보존한다. Client 예측·reconcile(`coop_player.gd`) 변경 없음.
- 250ms 정책: 0 입력으로 추가 물리 틱을 실행하는 부분은 제거(중력·감속도 Client 이력에 없는 한 틱이므로 같은 불일치). reliable 대기 입력·ACK 보존 및 shield/turn/grab 해제는 유지한다. 짧은 빈 틱은 shield/turn/grab 유지. 모험은 몸을 움직이지 않고 `carry_step`으로 잡기 해제를 처리하되 편집 중 유지하는 물체는 놓지 않는다.
- 함께 수정: P2 재시도 요청에 `adventure_deaths`를 넣고 Host가 현재 횟수와 비교해 지난 사망/재시도 전 요청을 거부한다(같은 틱 중복은 기존 `_death_pending`으로 합침). P3 쓰러진 P2의 원래 grab을 `carry_step`까지 전달해 F 유지 기록을 보존한다. 옛 Backspace 키 설정의 모드 전체 초기화(`key_bindings.gd:100`)는 미수정. 6-3의 끊긴 전선 유지와 보스전 Backspace 허용도 기존 정책 그대로.
- 자동 검증: static_check·parse_all(197개)·online_prediction_replay·`-Online puzzle`(83초)·`-Online adventure` 전체(466초)·실제 Client Backspace 경로인 `-Online adventure -Only w1`(31초) PASS, SCRIPT ERROR 0. 새 replay 검사: 정지 입력 도착을 12틱 지연시킨 실제 SegmentShape2D 발판에서 입력 60개 = Host 물리 60틱, 빈 소비 46회, Host/Client 최종 좌표 모두 (75.00001, -15.0209), 발판 끝 x=100 안·바닥 접촉 유지. 재시도 중복·지난 사망·session/load/transition·로딩·클리어 거부도 PASS.
- 실행 환경: 첫 퍼즐 검사는 샌드박스 안에서 localhost 연결 시간 초과(PLAY 미진입) → 제한 밖 같은 잠금 래퍼에서 PASS(83초). 단일 스크립트 검사의 샌드박스 `user://logs/godot.log` 쓰기 오류는 별도 캡처 로그 생성·종료 코드 0·SCRIPT ERROR 0과 구분. 종료 시 기존 ObjectDB/resource 경고는 known-failures 참고.
- 미검증/남은 일: F3 변경의 별도 리뷰어 확인, 두 PC(LAN)/인터넷, 패킷 손실·장시간 실행, 실제 플레이 체감·UI 배치. 전체 싱글 회귀·빌드·새 전체 클리어 경로 검사는 범위 밖으로 생략. commit/push 없음. 기존 미추적 `tools/capture_maps.gd.uid` 보존.
- 두 PC 사용자 확인 요청: 역할을 바꿔 퍼즐·모험 Client가 가장자리에서 멈출 때 Host 화면에서도 떨어지지 않는지, 250ms 이상 입력 지연 후 방어·회전·잡기 해제/복구, 편집 중 물체 유지, 쓰러진 P2의 폭탄 놓기·Esc, F를 누른 채 일어날 때 재잡기 없음, 6-3·9-3 전멸 뒤 HP·장전·폭탄·위치·X/유도 화살 표시 일치, Client Backspace 1회만 재시작(전환 중 지난 요청 무시).


## 2026-10-22 — 허수 세계·3D 구상 그림 문서 (Claude, 도트 에셋 세션)

- 메인 지시(사용자 요청). `JXJI/허수_3D_구상.jxji.json` 8페이지: 허수 세계 개념, 함수 6개 비교, p 바꾸기(x² - 2x + 2), 싱글 C 세계 오가기 3컷, 멀티 P1 실수/P2 허수 화면·협동 장치, 3D 단면 개념, 안장 x² - w²·회전 장치·깊이 레버 곡선 가족, 구현 메모. 내용은 [docs/idea_imaginary_and_3d.md](docs/idea_imaginary_and_3d.md) 기준.
- 곡선은 `tools/pixel_icons/jxji_ideas.py`가 복소수로 실제 계산해 그림(근도 수치로 찾음). 장면은 게임 도트(월드 1·3 타일, 큐브 캐릭터, 레버). 그림은 JXJI 이미지, 제목·설명은 JXJI 글 노드라 고칠 수 있음.
- 게임 파일 변경 없음. 확인: JXJI 형식 검사 OK(노드 75개). JXJI 창에서 열어 보지는 못함(디버그 포트 실행이 막혀 있음).

## 2026-10-22 — T3-F4 그림: 퍼즐 기둥 양 끝 받침을 단단한 블록으로 (Claude, 도트 에셋 세션)

- 그림만(충돌은 1 개발·검증, 미커밋 작업과 크기 대조함): 싱글 퍼즐 가시 덩굴(`thorn_pillar`)·전기 막(`barrier_red_0/1`) 양 끝 12줄 = 리벳 박힌 회색 금속 블록(폭 16 전체, 덩굴 끝 나무가 받침 위로 튀어나오지 않음). 멀티 퍼즐 받침(`column_socket` 16×8)도 같은 블록 모양으로 꽉 찬 네모(옛 그림은 모서리가 비어 있었음). 1 개발의 받침 충돌(그림 끝 12줄·폭 전체, 멀티는 받침 그림 전체)과 크기·위치가 같다. 가시 기둥(`spike_column`)은 받침이 없어 그대로.
- 만드는 곳: `tools/pixel_icons/r4_t3.py`(BLOCK_CAP·SOCKET) → `r4_apply.py`(전기 막은 청록 원본에 받침을 붙인 뒤 빨강으로 바꿈). JXJI `게임_그림.jxji.json` 갱신.
- 당시 자동 실행: -Import PASS, static_check PASS, parse_all PASS. 위험도 보통이지만 PNG만 바뀌어 리뷰는 전후 비교 시트로 대신함.
- 사용자 확인: 퍼즐 16 등 가시 덩굴·전기 막 스테이지, 멀티 퍼즐 받침 모습.

## 2026-10-22 — T3-F8 싱글 퍼즐 미리보기 레이저·떨어지는 돌 (Claude, 도트 에셋 세션)

- 원인: 선택 화면 미리보기(`scripts/stage_map_preview.gd`)가 주기 레이저(퍼즐 4)와 떨어지는 돌(퍼즐 3)을 톱 그림(`saw_0`)으로 그렸다. 공중 채움 벽(가시 덩굴)은 게임과 이미 같았다(S6 맵 캡처로 확인).
- 수정: 레이저 = 게임처럼 남색 발사기 두 개 + 옅은 빔·밝은 심, 떨어지는 돌 = `falling_rock_0` 그림. 다른 스테이지는 이 둘만 해당(레이저·돌은 3·4에만 있음).
- 당시 자동 실행: parse_all, stage_preview_grid --render PASS(4 확대 확인). 위험도 낮음, 리뷰 생략.

## 2026-10-22 — T3-F6 1-5 넓이 승강기 열린 문·발판 그림 (Claude, 도트 에셋 세션)

- 열린 문(`area_door_open`): 어두운 구멍 대신 가운데를 비워 실제 배경이 보이게, 위에 말려 올라간 셔터와 양옆 기둥만. 발판(`area_lift`, 33 × 7, 약 3배): 파란 막대 → 승강기 파랑 금속판 도트. `single_adventure_stage.gd`는 발판 그림 한 줄(파란 ColorRect는 투명으로 두고 판정 그대로). 그림은 `tools/pixel_icons/r4_t3.py` → `r4_apply.py`, JXJI `게임_그림.jxji.json` 장치·물건 페이지에 도트 에셋으로 들어감.
- 당시 자동 실행: -Import, parse_all, single_adventure --only=world1-5 PASS(위험도 낮음, 리뷰 생략).
- 사용자 확인: 1-5 구역 3에서 문이 열린 모습·발판.

## 2026-10-21 — S6 맵 전체 캡처 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN S6, 사용자 요청). `JXJI/maps/<모드>/` 79장(1.6 MB): 싱글퍼즐 16·튜토리얼 12·싱글모험 월드 1 18구역·멀티퍼즐 6·멀티모험 27구역. 목록·찍은 방법은 [JXJI/maps/README.md](JXJI/maps/README.md). 3 도트 에셋이 `JXJI/맵_전체.jxji.json`으로 묶음.
- 도구 `tools/capture_maps.gd`(남겨 둠, 다시 찍기용): 1900×960 창에서 퍼즐·튜토리얼은 편집 화면 맵 영역, 모험은 편집할 때의 구역 전체 보기(HUD 숨김). 멀티는 네트워크 연결 없이 Scene만 띄움(멀티퍼즐은 `camera_bounds`만 채우고 `_layout_world` 호출) → 플레이어 없음, 멀티퍼즐 출구는 흰 상자. 진행·설정 저장 없음(`remember`는 메모리만).
- 확인: 모든 장을 축소 시트로 눈 확인. static_check·parse_all PASS. 게임 파일 변경 없음 → 리뷰 생략.

## 2026-10-21 — S4 남은 화면 캡처 점검 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN S4). 임시 캡처 스크립트(지움)로 1900×960·1280×720: 튜토리얼 카드·자유 그래프·연습 1, 퍼즐 일시정지·클리어(진행 저장 없이 표시만), 설정 단축키 4탭·음향·화면, 싱글 모험 메뉴. 멀티 모험은 `-Online adventure -Capture`(창 모드)가 초반 "landed" 대기에서 실패(창 모드 타이밍, R3 때도 캡처 모드 멈춤) → 모드 창·잠긴 스테이지 선택 2장만(1280).
- **Pretendard 줄바꿈·넘침: 없음 → 고친 파일 없음.** 참고: 1280×720 창은 비율 때문에 논리 폭이 1900(높이 1068)이라 가로 배치는 1900×960과 같다. 자유 그래프 오른쪽 아래 안내 줄은 끝("…좌표")까지 보임. 설정 키 이름과 키 칸 사이는 최소 10 보장.
- UX 개선 후보(고치지 않음, 어디·무엇·왜·제안):
  1. 싱글 모험 메뉴 — 뒤를 어둡게 덮지 않아 구역 제목 "(월드1) 1 - 1 · 구역 1"이 메뉴 뒤로 비침 — 대화창 규칙(NAVY 45% 덮개, UI_GUIDE)과 다르고 메뉴가 덜 눈에 띔 — 퍼즐 일시정지처럼 덮개.
  2. 퍼즐 일시정지·모험 메뉴 — 아래 안내가 "Esc 계속하기"뿐 — ↑↓·Enter로 고르는 것을 처음엔 모름 — "↑↓ 고르기 · Enter 선택 · Esc 계속하기".
  3. 설정 단축키 싱글·멀티 퍼즐 "고정:" 줄 끝 "Tab" — 무슨 키인지 설명이 없음 — "Tab 다음 칸"처럼 설명(`key_bindings.gd` FIXED_TEXT).
  4. 설정 단축키 멀티 모험 "Ctrl+Q W R 역할"(싱글은 Q W E R) — E가 빠진 것이 의도인지 문구만으로는 알기 어려움 — 의도면 "(E 없음)" 또는 그대로, 아니면 문구 맞추기(사용자 확인).
  5. 퍼즐 편집 오른쪽 키 안내 상자 — 글자가 작고 흐림(R3 후보 4와 같음) — 20 이상·본문색.
- 캡처 못 한 것(추후 확인): 멀티 모험 HUD·편집창·클리어(캡처 모드 실패), 멀티 퍼즐 편집·플레이 HUD.

## 2026-10-22 — T3-F3 2차 확인: Codex 수정 291a034 리뷰 (Claude, 개발 세션)

- ge-reviewer(Opus, effort high) 읽기 리뷰: P1·P2 없음 → 코드 변경 없음, 검사 재실행 없음(Codex 검사 PASS 그대로).
- 확인: 입력 하나당 한 틱(step 표식) 대응이 Host·Client 틱 수와 맞음. 중력·탈것·바람·문은 simulate 안이라 빈 틱 생략과 Client 예측이 일치. 250 ms 조용함·편집/쓰러짐 덮어쓰기·adv_restart 사망 횟수 비교 문제없음.
- P3 기록(안 고침): ① 리스폰 직후 Host 쪽 P2가 첫 새 입력까지(약 RTT+1틱) 충돌 꺼진 몸(모험, 이 사이 P1과 겹칠 수 있음, `coop_player.gd` resume_collision이 simulate 안에서만) ② 새 지터 테스트는 transport 반환값만 보고 Stage의 `step == 1` 조건은 안 봄 ③ 250 ms 넘게 조용한 뒤 F를 누른 채 회복하면 Host가 새 누름으로 볼 수 있음(기존 동작).
- 추후 검증 필요(두 PC): 와이파이 지연에서 가장자리에 멈춘 Client가 떨어지지 않는지, 리스폰 직후 두 몸 겹침.

## 2026-10-22 — T3 사용자 플레이 피드백 2: F2·F1·F7·F5·F4·A1 (Claude, 개발 세션)

- F2(높음, 멀티 모험 보스전): 쓰러진 몸은 폭탄·상자를 집지 못하고 들고 있던 것은 내려놓음(`carry_step`, Host·Client 공용 → Host 판정). 쓰러져도 Esc·일시정지 버튼으로 메뉴(공격·방어는 그대로 막힘, 메뉴가 열리면 메뉴 키 사용). 9-3·6-3 전멸 → 선택 창 없이 바로 처음부터(보스 체력·발사대·폭탄·유도 화살·위치), 제목 "N-3  다시 도전". 3-3은 동작 그대로(3-2/다시 도전 선택), 버튼·재시작 제목만 "3-3  다시 도전". 새 메시지 없음.
- F1(보통): 멀티 2-2 구역 B 천장 발사대(3800,8)가 가시 다리 반블록 바로 위라 화살이 반블록 모서리를 스침 → (3560,8). 전 구역 화살 경로 스캔(임시)에서 반블록·발사대·받침 26 px 안 겹침 0. 2-2 구역 A 떠 있는 발사대(2792,415)는 사용자 판단으로 그대로.
- F7(낮음~보통): 대포 함수 창(싱글·멀티)에서 포커스한 함수의 경로를 지금 각도로 점선 미리보기(기존 궤적 계산 재사용, 싱글은 지형·그래프에서 끊김). 마우스로 가리키면 그 버튼으로 포커스. 멀티는 로컬 표시만.
- F5(보통): 싱글 퍼즐 16의 아주 짧은 기둥 Gate5·8·10 → 같은 자리·크기 벽 블록(WallBlock5·8·10, 밟을 수 있음). 힌트 답 3개 통과(puzzle_difficulty, 블록도 막는 사각형으로 셈).
- F4(보통, 3 도트 그림 d1de28e와 짝): 싱글 퍼즐 떠 있는 가시 덩굴·전기 막(스타일 0·1) 양 끝 받침 = 그림 끝 12/48줄(두께 30이면 22.5 px)이 단단·안전한 블록, 위험 판정은 가운데 몸만(`hazard.make_safe_caps`, 그림이 붙을 때 계산). 가시 기둥(스타일 2)·바닥에 붙은 가시·움직이는 위험물은 그대로. 멀티 퍼즐 기둥 소켓(두께×1.4 × 두께×0.7)도 단단·안전, 판정은 소켓 사이만(두 피어가 같은 장면 데이터로 계산, 새 메시지 없음). 결과로 전체가 받침뿐인 짧은 떠 있는 기둥(싱글 13 Gate1, 멀티 퍼즐 6 GateWall1 후보)은 통째로 안전한 블록이 됨.
- A1(높음): 멀티 모험 Backspace → 확인 창("둘 다 마지막 깃발로 돌아갈까요?", Backspace 한 번 더 = 확정, ESC 취소) → Host가 기존 공동 사망 경로로 둘 다 마지막 깃발(없으면 구역 시작)로. Client는 새 메시지 `adv_restart`로 요청만(세션·load·transition·phase·클리어 확인). 확인 창 동안 이동·잡기·방어·장치 멈춤. 키 설정 고정 키에 Backspace 추가.
- F3(높음, 고치지 않음): 원인 분석과 Codex 프롬프트 → 공유 노트 `t3-f3-client-late-stop.md`(Host가 Client 입력이 비는 틱에 마지막 이동을 한 틱 더 실행 → 되감기에 없는 이동이 남음). localhost 재현 안 됨.
- 당시 자동 실행(ge-qa): static_check·parse_all·safe_caps(새)·puzzle_difficulty·stage_layout·minor·curve·pair·late_stage_cycle --bypass-only·final_stage_reachability·ui·single_adventure --only=cannon·-Online puzzle·-Online adventure -Only w1·-Only w3·전체 PASS. world_visual은 받침 충돌이 바뀌어 기준값(`.godot/world-physics-before.json`, 저장소 밖) 다시 저장 — 차이는 13의 Gate 판정 크기·받침 블록뿐(옛 값 `.old-t3.json`).
- 리뷰(ge-reviewer Opus): F2 1차 P2 2(3-3 테스트 기대, 쓰러진 채 메뉴 키) 고침, P3 3 고침, 재리뷰 P3 2(Host P2 grab_prev 기록, 3-3 이동 검사 보강 고침). F1 지적 없음. A1·F2 추가 P3 6 중 4 고침. F4·F5·F7 P3 3 중 1 고침.
- 남은 P3(기록): 6-3 자동 재시작 때 오브가 끊은 전선은 그대로(예전 "다시 시작"과 같음), 옛 키 설정에 멀티 모험 키가 Backspace면 그 모드 키 전체가 기본값으로, 한 사람의 Backspace로 보스전도 바로 초기화, 쓰러졌다 일어날 때 F를 누르고 있으면 Host에서 P2만 새 누름으로 볼 수 있음, 16 벽 블록에는 5 px 여유(grace)가 없음.
- 추후 검증 필요(두 PC): 9-3·6-3 전멸 직후 Client에 X 표시·유도 화살이 남지 않는지, 쓰러진 P2가 폭탄을 놓는지, Backspace 요청(adv_restart)이 Client에서 Host로 가는지. 사용자 플레이: 2-2 화살, 16·13 블록, 받침 위 서기·머리 부딪기, 대포 미리보기.

## 2026-10-21 — S 빌드 안정화 2차 S1~S3 (Claude, 개발 세션)

- S1 전체 회귀 1회(ge-qa, HEAD `566dc75`): godot-test 표의 검사 33개. 새 실패 3개 — `late_stage_cycle`(옵션 없이), `ui`, `warm_ui`. 나머지 PASS(`-Online adventure` 전체·`-Only w1`·`-Only w3`·`-Online puzzle`·single_adventure 전체 포함). `online_lobby`·`online_transport`는 두 프로세스 수동 실행이라 이번에도 못 돌림.
- S2 원인과 처리(게임 코드 변경 없음):
  - `late_stage_cycle`(전체 경로): 옛 고정 경로가 2026-10-19 난이도 작업의 닿으면 죽는 문보다 먼저 만들어진 것 → known-failures에 기록(회귀는 `--bypass-only`).
  - `ui`: 스테이지 5 `Hazard` → `Gate1`(난이도 작업), 아이템 키 A S D F → 1 2 3 4(2026-10-18), 결과 창 테마는 `window_theme()`(UI 개편), 인벤토리 칸은 글자만, 스테이지 7 코인은 한 줄 배치(R2) — UI 회귀 보류 동안 낡은 기대 6곳을 지금 게임에 맞춤. 재실행 PASS, SCRIPT ERROR 0.
  - `warm_ui`: 로비 두 열(1584 px)이 **논리 화면 1280×720**에 안 들어감. 실제 게임은 1900×960·`expand`라 1280×720 창에서도 논리 화면 1900×1068 → 잘리지 않음. 1회 재실행도 같은 13줄 → 흔들림 아님, 게임 오류 아님으로 known-failures에 기록(UI 배치는 2 UXUI 몫).
- S3 Windows 빌드 `build/r6/GraphEscape.exe`(release, pck 포함, 약 21초, 144 MB): 내보내기 로그에 Pretendard-Bold·`half_block_w1~3`·`falling_rock`·world 그림 131장 전부 있음, tests·tools·docs·UI_Imageset·build·thesis·JXJI·r4_candidates 없음. `--headless --quit-after 900` → exit 0, 오류 줄 0(끝의 ObjectDB 누수 경고 1줄만). 사용자 저장 파일 7개는 실행 전후 md5 같음. 저장 호환: 지금 저장 파일 사본을 게임 로더(모험·퍼즐·스테이지·싱글 모험·튜토리얼)로 읽어 값이 그대로(임시 스크립트, commit 안 함) PASS.
- 리뷰(ge-reviewer Opus): 1차 P3 1건(known-failures 이유 문구 "벽에 막힘" → "문에 닿아 죽음") 고침, 재리뷰 지적 없음.
- 추후 검증 필요: `online_lobby`·`online_transport` 수동 두 프로세스, key_settings version 1(A S D F) 옛 파일 이동은 자동 검사 없음, 빌드 창 모드 첫 화면·한 판(사용자).

## 2026-10-21 — T2-D6 밟을 수 있어 보이는 장식 그림 가볍게 (Claude, 도트 에셋 세션)

- 메인 지시(사용자 결정 B, 위험도 낮음): 1 개발·검증 조사의 "판정 없는데 밟을 수 있어 보이는 그림" 7개를 그림만 바꿈. 판정·위치·크기 그대로. 후보 016e371을 그대로 적용.
- PNG 8장(`r4_d6.py` → `r4_candidates/t2/d6/` → `r4_apply.py`): 대포 받침(둥근 축·어깨 경사), 분신 부스 3프레임(둥근 지붕), 폭탄 발사대 몸통(양끝 경사), 전기탑 머리 3장(가로대 끝 깎음·밝은 윗선 뺌).
- 코드 그림(`scripts/adventure_stage.gd`): 3-2 창틀 아래 턱 얇게 + 비스듬한 받침, 안뜰 띠 어둡게, 3-2 대포 레버 받침 2단 → 낮은 반원(같은 폭·높이). 설명은 `docs/r4_asset_mapping.md` T2-D6.
- 당시 자동 실행: -Import, ge-qa static_check·parse_all·single_adventure --only=cannon·--only=clone·-Online adventure(전체) PASS. ge-reviewer(Opus): 지적 없음.
- 사용자 확인: 실제 화면에서 덜 밟을 것처럼 보이는지(1-6 대포, 분신 부스, 9-2 발사대, 낮은 전기탑, 3-2 창틀·레버).

## 2026-10-21 — 한글 글꼴 Pretendard 적용 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN aee2132, 위험도 낮음, 사용자 "무료면 우리 스타일에 맞는 걸 찾아서 받아 적용까지"). 파일 받기는 이 세션에서 사용자에게 직접 허락을 받음.
- 고른 것: **Pretendard 1.3.9 Bold**(SIL OFL 1.1, 공식 GitHub orioncactus/pretendard 태그 v1.3.9의 `Pretendard-Bold.otf` 1,576,660 B). 전에는 영문 Godot 기본 Open Sans SemiBold(600) + 한글 시스템 대체(맑은 고딕)였음. 비교 캡처(지금 / Pretendard Regular·SemiBold·Bold / Galmuri11, 1280×720 홈·퍼즐 편집·멀티 대기실)에서 Bold가 지금 굵기에 가장 가까워 Bold 한 개만 넣음. Galmuri11(OFL, v2.40.4)은 비교만 — 20/24/30/40 크기에서 흐리고 퍼즐 편집 키 안내가 넘쳐 줄바꿈되어 넣지 않음(임시 폴더에만 받음).
- 적용: `project.godot` `[gui] theme/custom_font` → 모든 Theme(.tres 4개·`ui_style.gd`)가 글꼴을 따로 지정하지 않아 모든 화면이 Pretendard로, `ThemeDB.fallback_font`(맵 위 글자 draw_string)도 Pretendard 700으로 바뀐 것을 실행 로그로 확인. 글자 크기·색 그대로. 영문 로고 Kenney Future 그대로. `ui_style.gd`가 아니라 프로젝트 설정을 쓴 이유: 공용 Theme만 바꾸면 옛 .tres Theme 화면과 맵 위 글자는 시스템 대체로 남음.
- 기록: `assets/fonts/Pretendard-Bold.otf`(+.import), `assets/fonts/Pretendard-OFL.txt`, `THIRD_PARTY_NOTICES.txt`(이름·버전·출처·라이선스 전문), `docs/release_check.md`, `UI_GUIDE.md`, UI 스킬 글꼴 줄. 내보내기 제외 목록에 `assets/fonts/`가 없어 빌드에 들어감(설정으로만 확인, 실제 내보내기는 안 함).
- 확인: 임시 캡처 스크립트(지움)로 홈·퍼즐 선택·퍼즐 편집·싱글 모험 HUD·설정·멀티 대기실 1900×960·1280×720 — 넘침·잘림 없음(편집 화면 맵은 캡처 방식 탓에 안 그려짐, 글꼴 전과 같음). 화면 기호는 글꼴에 모두 있음(fontTools). ge-qa: static_check(줄 끝 공백 고친 뒤 PASS)·parse_all·home_validation PASS, 리뷰 R2 확인용 stage_minor_layout PASS. ge-reviewer(Opus): P3 2건 — R1 기호 대체 표현(글꼴에 기호가 있음을 확인해 문서에 적음), R2 글자 폭 변화(캡처·검사로 확인, 남은 화면은 사용자 확인).
- UI 세션이 건드린 게임 파일: 없음(`project.godot`의 [gui] 한 줄).
- 사용자 확인: 캡처하지 않은 화면(튜토리얼·멀티 모험·클리어·일시정지 등)의 줄바꿈, 다른 PC에서 Pretendard로 보이는지.

## 2026-10-20 — T2-D5 ② 매달린 가시 위 흙덩이 → 밟을 수 있는 반블록 땅 (Claude, 개발 세션)

- 사용자 결정(방향 확정): A2(8f03186)의 흙덩이가 땅처럼 보이는데 판정이 없음 → 실제 반블록 땅. 충돌 높이 24 px(48 px 타일의 반), 폭 = 띠 폭, 띠 바로 위.
- 구현: `ART.spike_ledge(rect, world)`(`adventure_art.gd`) = StaticBody2D(레이어 1, 일반 땅과 같음) + 3 도트의 반블록 그림 `world/half_block_w1..3`(48 × 8, 3배 = 24 px, 좌우 16 px 끝·가운데 반복, 그림 윗변 = 충돌 윗면). 싱글·멀티 `_add_trap`에서 `clump_world > 0`(떠 있는 매달린 띠)만, 그 띠는 흙덩이 끔(`spike_strip` world 0). 멀티는 두 피어가 같은 배치로 만들고 새 메시지·필드 없음, 어두운 구역에선 땅 타일처럼 어둡게.
- 대상(배치 검사 기준 **9개**, 3 도트 기록 11과 다름): 싱글 1-5 z3 2개·1-6 z1 1개, 멀티 1-1·1-3·2-2 2개·5-1·8-2(모두 뒤쪽 section B). 천장에 붙은 3개(3-1 2개·7-2)는 제외.
- 검사 새 `tests/spike_ledge_validation.gd`(godot-test 표 추가): 9개, 기존 땅과 안 겹침, 위 여유 ≥ 60 px(실제 최소 156), 그림이 충돌 칸을 정확히 덮음. `single_adventure` world1-5에 실제 스테이지 1-5 z3의 SpikeLedge 2개·그림 확인.
- 검사(ge-qa): static_check·parse_all·spike_ledge·world1-5·world1-6·`-Online adventure -Only w1` PASS. 그림 연결 뒤 경로 실수(`world/world/`)로 spike_ledge·world1-5 FAIL → 고친 뒤 같은 검사 PASS(리소스 없음 0).
- 리뷰(ge-reviewer): P1·P2 없음. P3 2건 — 흙덩이 그림·충돌 높이 차(그림 교체로 해결), 검사가 실제 스테이지 생성을 안 봄(1-5 검사 추가). 재리뷰 지적 없음. 리뷰가 계산으로 확인: 힌트 예시 답(1-5 접선 x0 = 3, 1-6 접선 x0 = 1.75, 1-1·1-3·2-2·5-1 다리)은 띠 아래로 지남, 머리 위 여유 충분.
- 그대로 둔 것(메인 결정): 화살 판정은 레이어 1 레이캐스트라 이제 반블록에 막힘(리뷰 계산상 해당 구역 화살 경로와 안 겹침), 폭탄 포물선 등 `solids` 목록 기반 판정은 반블록을 모름(해당 구역에 폭탄 발사대 없음).
- **미검증**: 멀티 2-2·5-1·8-2 반블록(section B를 걷는 자동 경로 없음). 사용자 확인: 반블록 위에 서기·모양, 1-5·1-6·멀티 뒤쪽 경로 체감.
- 추가 조사(고치지 않음): "밟을 수 있어 보이는데 판정 없는 그림" 목록 — 싱글 대포 받침, 싱글·멀티 분신 부스, 멀티 폭탄 발사대 몸통, 3-2 창틀 턱, 낮은 전기탑 등(메인 보고, 공유 노트).

## 2026-10-20 — T2-A1·A2 모험 가시 띠 이음새·흙덩이 받침 (Claude, 도트 에셋 세션)

- A1: `ART.spike_strip`(`scripts/adventure_art.gd`)의 그림 폭을 8 px 이빨 단위(16 + 16 끝, 가운데 8의 배수)로 맞추고 가운데를 `TILE`로(눌러 넣던 `TILE_FIT` 대신), 남는 폭은 가로 배율로. "||" 이음새 없어짐(바닥·매달린 띠, 100~500 px 임시 캡처로 확인).
- A2(사용자 선택 B): 떠 있는 매달린 띠 위(판정 칸 밖)에 월드별 흙덩이(`world/spike_clump_w1..3`, 48 × 8, 이빨과 같은 픽셀 크기·폭). 천장 블록 아랫변이 이미 닿은 띠는 그리지 않음(`ART.clump_world`, 리뷰 R1). 싱글은 월드 1, 멀티는 `RULES.world_of`. 판정·위치 변경 없음. 호출 두 줄(`adventure_stage.gd`·`single_adventure_stage.gd` `_add_trap`).
- 검사: static_check·parse_all·single_adventure world1-5·world1-6·`-Online adventure -Only w1`·`-Only w3` PASS(ge-qa, Sonnet). 리뷰 ge-reviewer(Opus): P3 2건 — 천장에 붙은 띠의 흙덩이 고침(재검사 parse_all·world1-5·w1 PASS), 임시 파일은 지움.
- 추후 검증 필요: 싱글 1-5·1-6, 멀티 월드 1·3 매달린 가시를 실제 화면에서 눈 확인.

## 2026-10-20 — T2-A5 멀티 퍼즐 가시 → 박힌 가시 기둥 (Claude, 도트 에셋 세션)

- `scripts/coop_hazard.gd` 그리기만: 세로로 긴 가시 벽(|sin(회전)| > 0.5, 길이 > 두께 × 2)은 싱글 퍼즐 가시 기둥 그림(`spike_column`)으로 그리고, 맵 위·아래 끝이나 다른 고정 가시에 4 px 안으로 닿는 끝에 금속 받침(`column_socket`, 두께의 1.4배 폭)을 박는다(`_ready`에서 deferred 1회, 고정 가시만). 가로 띠는 기존 가시 C에 금속 받침판(두께의 1/6)을 더함. 판정(`hazard_size`·T1-A 은혜)·Host 판정·네트워크 변경 없음.
- 검사: static_check·parse_all·`-Online puzzle` PASS(ge-qa, Sonnet). 리뷰 ge-reviewer(Opus): 지적 없음. 멀티 퍼즐 1~6 월드 화면 임시 캡처로 받침 위치·방향 확인(1·2·4·6 위아래, 4·6 컵 벽은 지붕에).
- 추후 검증 필요: 실제 멀티 플레이 화면 눈 확인(두 PC는 필요 없음: 그리기만).

## 2026-10-20 — T2-A3 싱글 퍼즐 미리보기 그림 맞춤 (Claude, 도트 에셋 세션)

- `scripts/stage_map_preview.gd`: 공중 위험물을 게임과 같은 스테이지별 그림으로(% 3: 0 전기 막 첫 프레임, 1 가시 덩굴, 2 가시 기둥, 게임의 `_draw_upright_art`와 같은 배치), 세로 가시 벽은 가시 기둥 그림, 땅 위에 밝은 선. 멀티 퍼즐 미리보기(상속)는 세로 가시 벽만 가시 기둥으로 바뀜(A5와 맞춤).
- 검사: static_check·parse_all·stage_preview_grid·blink_hazard·orbit_hazard PASS(ge-qa, Sonnet). 리뷰 ge-reviewer(Opus): P3 3건 — 가로 회전 방향·정사각형 기준을 게임과 같게 고침(재검사 parse_all·stage_preview_grid PASS), 멀티 미리보기 변경은 의도(A5).
- 추후 검증 필요: 스테이지 선택 화면에서 사용자 눈 확인.

## 2026-10-20 — T2-D1b 멀티 퍼즐 선택 화면 클리어 표시 (Claude, 개발 세션)

- 메인 지시(D1 후속): 멀티 퍼즐 선택(`coop_stage_select.gd`, U2 새 구조)에도 D1과 같은 문제(개발자 모드에서 열린 끝 = STAGE_COUNT). U2는 그래서 클리어 표시를 안 넣었음 → 저장값 기준으로 추가.
- 고침: `refresh`에 마지막 선택 인자 `cleared_stage` → `cleared_below`(기본 = unlocked). 정보 패널 상태 칩 "잠김 / 클리어(진한 민트, 흰 글자) / 열림", 스테이지 띠 칸에 체크 아이콘(클리어한 칸만, 잠금과 반대). `online_transport_screen.gd`가 진짜 진행도(`adventure_unlocked` — 퍼즐 모드에선 퍼즐 진행도)를 넘김. 저장·네트워크 그대로.
- 검사 `online_puzzle_validation.gd`(선택 화면 개발자 모드 켠 직후): cleared_below = 저장값, 모든 칸 열림·체크는 저장된 클리어에만. 그 시점 테스트 진행도가 1이면 "거짓 체크 없음"만 확인됨.
- 검사(ge-qa): static_check·parse_all·`-Online puzzle` PASS(SCRIPT ERROR 0). 리뷰(ge-reviewer): 지적 없음.
- 사용자 확인: 멀티 퍼즐 선택 화면의 칩·체크 모양(1280×720·1900×960 겹침은 UI 회귀 생략 정책으로 미확인).

## 2026-10-20 — T2-D4 대포 연필 없애고 대포 앞 F로 함수 고르기 (Claude, 개발 세션)

- 사용자 결정(방향 확정): 대포용 연필 편집점을 없애고 대포 가까이에서 상호작용 키(F)로 바로 함수 창. 싱글·멀티 둘 다, 멀티 창은 싱글처럼 키로.
- 싱글(`single_adventure_stage.gd`): 연필 영역(base−70)·그림 삭제 → 대포 받침 자리(`"spot"`, base, 56×60)에서 F → `open_cannon`(창은 그대로 ← → Enter, ESC). G 편집 키로는 안 열림. 레버(base+70) F 발사·Shift 각도 그대로, 두 영역에 걸치면 함수가 없을 때만 창(리뷰). 안내 "F  대포 함수", 함수 없을 때 레버 "대포 앞에서 F로 함수부터", 키 안내 "대포 앞 F  대포 함수".
- 멀티(`adventure_stage.gd`): `cannon_edit_areas` 영역을 base−60 → base(매단 대포 위 발판)로, 연필 그림 삭제. F(adv_interact)로 기존 `request_adventure_edit("open")`(편집점 id·Host `_edit_contact` 그대로), G는 대포에서 무시. 창 버튼 포커스 가능 — 열 때 현재 함수(없으면 첫 번째)에 포커스, ← → 고르기, Enter 확정(기존 confirm), ESC·취소 버튼 취소, 닫히면 포커스 해제. 안내 "F  대포 함수"(사용 중이면 기존 문구), 대포 자리에 걸치면 레버 안내 숨김(리뷰). **새 네트워크 메시지·필드 없음.** 3-3은 대포 편집 없음(3-2 설정 사용).
- 판정·궤적·각도·발사·저장 그대로.
- 검사: `single_adventure` `--only=cannon`(G로 안 열림, 대포 앞 F로 열림·포커스)·`--only=world1-6`(1-6 경로를 F로), `online_adventure` B6a(Client 3-2: 안내 "F  대포 함수", G 무반응, F → y = x 포커스, → + Enter로 x², 닫힌 창 포커스 없음, 다시 열면 x² 포커스, ESC 취소).
- 검사(ge-qa): static_check·parse_all·cannon·world1-6·`-Online adventure` 전체 PASS(SCRIPT ERROR 0). 리뷰 수정 뒤 static·parse_all·cannon·world1-6 PASS — 멀티 레버 안내 숨김(표시만)은 전체 온라인 재실행 생략, **미검증**.
- 리뷰(ge-reviewer): 1차 P3 3건 모두 고침(멀티 두 안내 겹침, 싱글 걸침 시 F 무반응, 낡은 주석), 재리뷰 지적 없음.
- 사용자 확인: 1-6·3-2에서 대포 앞 F, 멀티 창 키 조작, 3-2에서 레버와 대포 자리 사이에 섰을 때 안내.

## 2026-10-20 — T2-A4 퍼즐 분홍 기둥 → 가시 덩굴 (Claude, 도트 에셋 세션)

- 싱글 퍼즐 1·4·7·10·13·16(스테이지 % 3 == 1)의 공중 위험물을 분홍 레이저(코드 그림) 대신 가시 덩굴 그림(`world/thorn_pillar.png`, 16 × 48, 끝 12)으로 그린다. `_draw_upright_art` 경로(전기 막과 같음), 움직이지 않으므로 다시 그리기 멈춤. 판정·위치는 그대로.
- `r4_apply.py`에 T2 그림(`thorn_pillar`, A5용 `column_socket`) 추가.
- 검사: static_check·parse_all·world_visual PASS(ge-qa, Sonnet). 리뷰 ge-reviewer(Opus): P1·P2 없음, P3 2건(A5용 그림 함께 복사 — 유지, 미리보기 주석 — A3에서 바꿈). 7번 화면 캡처로 확인.
- 추후 검증 필요: 사용자 플레이에서 가시 덩굴이 위험물로 읽히는지.

## 2026-10-20 — T2-D3 분신 장치 두 개일 때 안내 "새로 분신 불러오기" (Claude, 개발 세션)

- 사용자 요청: 분신이 있을 때 다른 장치의 버튼에서 "분신이 이미 있음 · C로 바꾸기"가 나오지만, 실제로 F를 누르면 있던 분신이 사라지고 이 장치에서 새로 생김(`_make_clone` D4 규칙).
- 고침(`adventure_stage.gd` `_update_lever_hint`): 내 분신을 만든 장치의 버튼이면 그대로 "분신이 이미 있음 · C로 바꾸기", 다른 장치의 버튼이면 "F  새로 분신 불러오기 · 있던 분신은 사라짐". Host는 `_clone_device`(기존), Client는 분신이 새로 나타난 자리에서 가장 가까운 장치로 추정(`_nearest_clone_machine`, `_apply_clones`) — 새 네트워크 메시지·필드 없음. 싱글 모험은 구역마다 장치 1개라 그대로.
- 검사 `online_adventure_validation.gd` `_w33_client`: 8-3 버튼에서 Client 추정 장치 0, 같은 장치면 기존 문구, 추정값을 다른 장치로 바꾸면 새 문구. 2장치 구역(8-3·9-1 section B) 실제 경로는 `-Only w3`가 section A만 돌려 **미검증**.
- 검사(ge-qa): static_check·parse_all·`-Online adventure -Only w3` PASS(SCRIPT ERROR 0).
- 리뷰(ge-reviewer): P3 1건 안 고침 — Client 분신이 C 교환 말고 600 px 넘게 순간이동해 다른 장치 근처에 놓이면 추정이 틀릴 수 있음(그런 경로는 지금 코드에 없음, 표시만).
- 사용자 확인: 8-3·9-1 뒤쪽(두 번째 장치)에서 문구, 긴 문구 잘림 여부(UI 회귀 생략 정책).

## 2026-10-20 — T2-D2 끼인 채 점프 키 → 점프 소리 여러 번 (Claude, 개발 세션)

- 사용자 보고: 멀티 모험에서 분신에 끼인 채 점프 키를 누르면 소리가 여러 번. 원인: 끼인 몸은 매 틱 받침(`wedged_support`)이 있어 키를 누르고 있는 동안 매 틱 다시 "점프"(`player.gd` `_sp_jump_now`·`_step_movement`)하고 그때마다 소리.
- 고침(`coop_player.gd` `_play_jump_sound`, 소리만·물리 그대로): 앞 점프에서 8 물리 틱(`JUMP_SOUND_REPEAT_TICKS`) 안에 이어지는 점프는 소리 없음. 보통 점프는 공중 약 30틱이라 그대로 남. 재생(`_replaying`) 중엔 전처럼 소리·기록 없음. 싱글 모험도 같은 몸 코드를 써서 같이 적용.
- 검사 새 `tests/jump_sound_validation.gd`(godot-test 표에 추가): 첫 점프 소리 1, 30틱 연속 점프 무음, 4틱 뒤 재점프 무음, 재생 무음, 쉰 뒤 다시 소리.
- 검사(ge-qa): static_check·parse_all·jump_sound·`online_prediction_replay` PASS(1차·수정 뒤 모두).
- 리뷰(ge-reviewer): 1차 P3 고침(250 ms 간격이라 누르고 있으면 초당 4번 남 → 연속 틱 기준), 재리뷰 P3 고침(3틱 이상 간격으로 다시 끼이는 경우 → 창을 2틱에서 8틱으로).
- 사용자 확인: 분신에 끼인 채 점프 키를 누르고 있을 때 소리 1번, 보통 점프 소리가 빠지지 않는지.

## 2026-10-20 — T2-D1 멀티 모험 개발자 모드에서 9-3 클리어 표시 (Claude, 개발 세션)

- 사용자 보고: 멀티 9-3을 클리어했는데 스테이지 선택에 클리어 표시가 없음. 원인(확인): 저장은 정상(`adventure_progress.cfg` highest_unlocked_stage=10). 개발자 모드에서 `online_transport_screen.gd`가 선택 화면에 "열린 끝 = 9"를 넘기고 화면은 `id < unlocked`를 클리어로 봐서, 9는 클리어로 안 보이고 1~8은 안 깨도 클리어로 보였음.
- 고침: `adventure_stage_select.gd` `refresh`에 마지막 선택 인자 `cleared_stage`(기본 = unlocked) → `cleared_below`. 클리어 표시(카드 ✓·"클리어"·월드 탭 ✓·월드 카드 "n/3 클리어")는 저장값, 열림·잠김은 지금처럼 개발자 모드 값. 저장·네트워크 그대로.
- 검사 `online_adventure_validation.gd` `_w30_host` 끝(9-3 클리어 뒤): 저장값 10, 개발자 모드에서 unlocked 9·cleared_below 10, 월드 3 카드 9 "클리어", 월드 3 전 진행도(7)면 7은 클리어 아님·8은 잠김 아님.
- 검사(ge-qa): static_check·parse_all·`-Online adventure -Only w3` PASS(SCRIPT ERROR 0). 처음엔 같은 검사를 `_w3_only_host` 시작에 넣었더니 8-3 "C twice quickly" 분신 검사가 2회 연속 실패(블록을 빼면 PASS) → 개발자 모드 켜고 끄는 몇 프레임이 그 타이밍 검사를 흔드는 것으로 보고 위치를 옮김. 원인 미확인(게임에 남는 상태는 없음).
- 리뷰(ge-reviewer): 1차 지적 없음, 재리뷰 P3 1건 안 고침(앞 조건이 깨졌을 때 실패 메시지가 둘로 나뉨 — 다른 실패가 이미 난 경우만).
- 남은 것: 멀티 퍼즐 선택(`coop_stage_select.gd`)의 같은 문제는 D1b(메인 큐).
- 사용자 확인: 개발자 모드에서 멀티 모험 선택 화면의 클리어 표시.

## 2026-10-20 — T2 U2 멀티 퍼즐 스테이지 선택 화면을 새 UI로 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN T2 U2, 위험도 낮음). 사용자 피드백: 편집 들어가기 전 멀티 퍼즐 스테이지 선택 화면을 싱글 퍼즐 스테이지 선택 수준으로.
- `scripts/coop_stage_select.gd`: 왼쪽에 ◀ 큰 맵 카드(노란 테두리) ▶, 그 아래 01~06 번호 칩 줄(표시만, 현재 노란 테두리, 잠긴 칸 자물쇠). 오른쪽 정보 패널(SURFACE): "스테이지 n / 6"(청록) · 이름 32 · 열림/잠김 칩 · 그래프·코인·출구·아이템 네 줄(24) · Coral "편집 시작". 호스트에게는 키 안내와 겹치던 안내 줄을 숨기고, 손님 대기·잠김·오류 문구만 패널 안에. 개발자 모드 스위치를 오른쪽 아래 버튼 줄 위로, 버튼 150×52·20(멀티 모험 선택과 같게). 클리어 표시는 하지 않음(개발자 모드에서 열린 수가 6이라 거짓 클리어가 됨).
- `scripts/ui_style.gd`(공용 Theme): CheckButton 비활성 아이콘을 같은 64×32 도트 스위치(회색)로 — 엔진 기본 작은 아이콘 때문에 손님 화면에서 "개발자 모드 (모든 스테…"가 잘리던 것. 이 Theme을 쓰는 다른 화면의 비활성 스위치 모양도 같이 바뀜.
- 키(◀▶·Enter/Space·Esc)·신호·네트워크·호스트만 고르기·미리보기 그림(`coop_stage_preview.gd`) 그대로.
- 확인: 임시 캡처 스크립트(지움)로 1900×960·1280×720, 호스트(1)·손님(잠긴 4) 캡처 — 겹침·잘림 없음. ge-qa: static_check·parse_all·`-Online puzzle` PASS. ge-reviewer(Opus): 지적 없음. UI 회귀는 규칙대로 생략.
- UI 세션이 건드린 게임 파일: 없음.
- 사용자 확인: 실제 두 인스턴스 화면에서의 읽기 쉬움.

## 2026-10-20 — T2 A1~A5 그림 후보·원인 조사 (Claude, 도트 에셋 세션)

- 메인 지시(CURRENT_PLAN T2). 후보 PNG·스크립트·시트만(`tools/pixel_icons/r4_t2.py` → `assets/sprites/r4_candidates/t2/`, `t2_sheet.png`). 게임 파일 변경 없음. 적용은 1 개발·검증 D1~D4 뒤 메인 지시로.
- A1 원인 확인: `ART.spike_strip`의 가운데 `TILE_FIT`이 16의 배수가 아닌 길이에서 이빨 칸을 눌러 넣음(120 × 40 띠에서 재현). 고칠 방법은 [docs/r4_asset_mapping.md](docs/r4_asset_mapping.md) 8절.
- A2(고를 것 A 땅 띠 / B 흙덩이), A4(대상 스테이지 1·4·7·10·13·16, 고를 것 A 레이저 문 / B 가시 덩굴 / C 가시 기둥), A3 바꿀 목록, A5 기본안(가시 기둥 + 박힌 받침)도 같은 8절.
- 조사는 임시 Godot 스크립트(지움)로: 퍼즐 1~16 공중 위험물 수·모양, 멀티 퍼즐 가시 크기·회전, 가시 띠 캡처. 게임 변경이 없어 리뷰·회귀 검사는 생략.

## 2026-10-20 — T1-G2 9-3 귀환 전용 폭탄의 입구 점유 처리 (Claude, 개발 세션)

- 메인 지시(CURRENT_PLAN T1 표 G2, T1-G Codex 리뷰 P3). 사용자 승인 설계(위험도 높음): 터진 전용 폭탄이 1.5 s 뒤 돌아올 때 발사대 입구에 몸·다른 상자/폭탄(들고 있는 것 포함)·공이 겹쳐 있으면 **돌아오지 않고 기다림**(안 보임·충돌 꺼짐, 시간 제한 없음). 비면 지금처럼 얼린 채 입구에 놓이고 장전.
- 구현(`adventure_stage.gd`): `_step_bombs` BOMB_AWAY 귀환 분기에서 `"own"` 폭탄만 `_launcher_mouth_free(id, index)`로 확인(기하 판정 — 몸·든 물체는 collision_layer 0일 수 있어 물리 질의 대신). `away`는 0 아래로 내려가지 않게. 일반 폭탄(9-2 등)은 그대로 바로 귀환.
- 네트워크: 새 메시지·필드 없음. 기다리는 동안 Client는 carrier 3(BOMB_AWAY)을 그대로 받아 숨김·발사대 미장전 표시.
- 검사 `online_adventure_validation.gd` `_w34b_host`: 명중 직전 바닥 폭탄을 그 발사대 입구에 얼려 두면 130틱 뒤에도 전용 폭탄이 BOMB_AWAY·미장전 → 바닥 폭탄을 치우면 장전(이후 5 s 재충전 검사 그대로).
- 검사(ge-qa): static_check·parse_all·`-Online adventure -Only w3` PASS(SCRIPT ERROR 0). 리뷰 수정 뒤 static_check·parse_all 다시 PASS(9-3에는 공이 없어 w3 재실행 생략).
- 리뷰(ge-reviewer, effort high): P1·P2 없음, P3 1건 고침 — 공 판정이 점 거리라 입구 사각형 모서리 겹침을 놓침 → 사각형-원 겹침으로.
- **Codex 권장**(Host 판정). 두 PC: 입구가 막혀 기다리는 동안 Client에서 폭탄이 안 보이고 발사대 표시가 Host와 맞는지.
- 사용자 확인: 받침대 위에 서서 입구를 막으면 장전이 안 되는 체감.

## 2026-10-20 — R4-13D 보스 3종 그림 (Claude, 도트 에셋 세션)

- 사용자 지시(2026-10-20 "나눠서 하자" = 보스를 3종으로, 메인 확인). `r4_apply.py`에 `boss_castle_0..3`·`boss_generator_0..3`·`boss_gatekeeper_0..3`(← `gaps/`, 48 × 48, +.import) 추가. 옛 공용 `boss_0..3`은 파일만 남고 안 쓰임.
- 화면: 3-3 마왕(보라 기운 + 성 왕관, 불꽃 8개), 6-3 발전기(리벳 금속 고리 + 청록 빛, 노란 번개 4개), 문지기(돌 고리 + 뿔, 산호 룬이 차례로 빛남). 3-2 창 너머 보스는 마왕 성. 눈·눈동자(코드)·크기 변화·판정(BOSS.RADIUS)·네트워크 그대로.
- 코드(그림만): `scripts/adventure_stage.gd` `make_boss` — `boss_kind`로 그림 이름을 고르고 폭 2.9r → 3.2r(검은 몸통이 옛 그림과 같은 크기).
- 검사(ge-qa): static_check·Import·parse_all·`-Online adventure`(전체, 헤드리스) PASS, SCRIPT ERROR 0. 임시 캡처(지움): 세 보스에 눈이 몸통 안에 맞게 얹힘.
- 리뷰(ge-reviewer) P3 2건 모두 고침: 임시 캡처 파일 지움, 대응표 보스 줄 갱신.

## 2026-10-20 — R4-13C 멀티 모험 3-1 창 그림 (Claude, 도트 에셋 세션)

- 사용자 지시(2026-10-20 "창 만들어"). `r4_apply.py`에 `spear`(← `gaps/spear.png` 16 × 48: 머리 16 · 자루 16 반복 · 끝 16) 추가. 전에는 `spear.png`(16 px)가 쓰이지 않았음.
- 화면: 3-1 창이 빨간 삼각형 + 나무 막대 → 금속 창끝(노란 테) + 감기 줄이 있는 나무 자루. 들어가 있을 때는 구덩이 칸에 창끝만 보임(전과 같은 자리).
- 코드(그림만): `scripts/adventure_stage.gd` `_add_spears`(머리 = 그림 위 16줄을 20 × 20으로, 자루 = `NinePatchRect`로 자루 16줄을 세로 반복), `_step_spears`(노드 타입만). 머리 기준점(밑변)·흔들림·자루 위치·판정(`spear["top"]`·`_spear_hits`)·시간표 그대로.
- 검사(ge-qa): static_check·Import·parse_all PASS. `-Online adventure -Capture`(전체, 창 모드)는 월드 2 스테이지 5 걷기 대기 1건 실패 → 헤드리스 전체 재실행 PASS(SCRIPT ERROR 0) → 흔들림으로 [known-failures](.claude/skills/godot-test/known-failures.md)에 추가. 3-1 캡처(창이 들어간 순간)와 임시 확대 캡처(창이 다 나온 모습, 지움) 확인.
- 리뷰(ge-reviewer) P3 1건 고침: `AtlasTexture`를 `TextureRect` 반복에 넣으면 늘어날 수 있음 → `NinePatchRect`(region + 세로 TILE)로.

## 2026-10-20 — R4-13B 전기 탑 32 px (Claude, 도트 에셋 세션)

- 사용자 고름(2026-10-20 "32px"). `r4_apply.py`에 `tower_top`·`tower_on_0..1`·`tower_mid`·`tower_base`(← `gaps/`, 32 × 32) 추가.
- 화면: 싱글·멀티 모험의 전기 탑이 32 px 그림(꺼짐 = 어두운 램프, 켜짐 = 노란 램프 + 불꽃 2프레임, 격자 기둥, 콘크리트 받침). 화면 폭 48 px·단자 위치·판정 그대로.
- 코드(그림만): `scripts/adventure_art.gd` `tower`(가운데 격자의 배율·칸을 그림 폭에서 계산)·`_tower_cap`(배율 = 48 / 그림 폭).
- 검사(ge-qa): static_check·parse_all·single_adventure(전체)·`-Online adventure -Only w1` PASS, SCRIPT ERROR 0. 임시 캡처: 높이 100·210·15 px 탑 꺼짐·켜짐 — 높은 탑은 램프가 단자에 맞음.
- 리뷰(ge-reviewer) P3 2건 모두 고침: r4_apply 상단 주석, README·대응표의 "탑 미적용" 문구.
- 후보(안 고침): 단자가 땅 위 15 px뿐인 낮은 탑(싱글 1-4 `tw`, 멀티 4-3 `ts2`)은 덮개가 땅 아래까지 겹쳐 그려진다. 위치 계산은 이번에 바꾸지 않아 전에도 같은 배치였음(추정). 고친다면 낮은 탑만 덮개를 받침 위에 올리는 그림 배치 변경.

## 2026-10-20 — R4-13A 가시 C · 압력판·차단막 A 적용 (Claude, 도트 에셋 세션)

- 사용자 고름(2026-10-20): 가시 C, 압력판·차단막 A. `r4_apply.py`에 `spikes`(← `gaps/spikes_c.png` 32 × 32)·`plate_tile`·`gate_tile`(같은 크기) 추가, `r4_applied.json` 갱신.
- 화면: 싱글 퍼즐 바닥 가시(지금은 스테이지 16에 1개)·멀티 퍼즐 가시 벽(1~6)·스테이지 미리보기 가시가 32 px 그림으로, 모험(싱글·멀티) 압력판·차단막이 새 16 px 조각으로. 판정·크기 그대로.
- 코드(그림 크기만): `scripts/coop_hazard.gd` `_draw`, `scripts/stage_map_preview.gd` 가시 줄 — 원본 영역의 16을 그림 높이로(정사각 그림). `stage_13_entity_visual.gd`는 이미 그림 크기를 읽어 그대로.
- 검사(ge-qa): static_check·Import·parse_all·world_visual(`--render-world`)·stage_preview_grid(`--render`)·`-Online puzzle`·single_adventure `--only=devices` PASS, SCRIPT ERROR 0. 임시 캡처(지움): 퍼즐 16 바닥 가시, 멀티 1~6 가시 벽 확대 — 끊김 없음.
- 리뷰(ge-reviewer) P3 2건: R2 고침(`r4_gaps.py` 시트의 "지금" 칸이 적용 뒤 새 그림을 읽던 것 → icons.json의 옛 그림). R1 안 고침(32 px를 정수배가 아닌 크기로 줄여 그림 — 옛 16 px도 24 px 칸에서 1.5배라 같은 사정, 캡처에서 이상 없음, 사용자 플레이로 확인).

## 2026-10-20 — R4-13 남은 빈 칸 후보 · 가시 고르기 시트 (그림만) (Claude, 도트 에셋 세션)

- 메인 지시(CURRENT_PLAN R4 표 13). `python tools/pixel_icons/r4_gaps.py` → `assets/sprites/r4_candidates/gaps/` 후보 PNG + 8배 시트 3장(`gaps_sheet.png`, `boss_sheet.png`, `spikes_choice.png`). 게임 파일·코드는 바꾸지 않음(후보 폴더는 `.gdignore`).
- 후보: 압력판·차단막 조각 A(지금 크기, 파일만 교체)·B(2배, `ART.patch` 배율 변경 필요), 전기 탑 32 px 5장(`ART.tower`·`_tower_cap`의 16 전제를 바꿔야 함), 창 16 × 48 세로 세트, 대포 과녁 꺼짐·맞음, 폭탄 과녁 보통·금 감, 보스 3종(3-3 마왕 성·6-3 발전기·문지기) 48 px 4프레임(가운데는 코드 눈 자리).
- 결정 대기 가시(싱글 퍼즐 바닥·멀티 가시 벽, 같은 `spikes.png`): A 지금 / B 모험 가시 띠 이빨 16 px(파일만) / C 32 px(멀티는 `coop_hazard.gd` 16 한 줄). 사용자가 고르기 전에는 적용 안 함.
- 적용 메모: `assets/sprites/r4_candidates/README.md` "남은 빈 칸 후보", `docs/r4_asset_mapping.md` 4절. 검사: 게임 변경 없음 → Godot 검사·리뷰 생략, 시트 눈 확인(왕관 톱니·과녁 체크·시트 잘림 고침).

## 2026-10-20 — `fix` 검사 "Stage 13 EDIT Graph Count" 실패 원인·수정 (Claude, 에셋 세션)

- 원인: 게임 코드가 아니라 낡은 검사 기대값. EDIT 화면 개수 줄(`context_status_label`, `stage_13_ui.gd:325`)은 "그래프 0 / 만점 그래프 수(`recommended_graph_count`)"인데, 퍼즐 난이도 작업(568b9e8, 2026-10-19)이 스테이지 13의 만점 그래프 수를 1 → 2로 바꿨고 `tests/fix_validation.gd`는 "그래프 0 / 1"을 그대로 기대했음. 그 뒤 "UI 회귀 보류"로 묶여 원인이 확인되지 않았음(STATUS R5-1 기록).
- 수정: 검사가 스테이지 데이터의 `recommended_graph_count`를 읽어 비교(테스트만, 게임 변경 없음). known-failures에서 해당 줄 지움.
- 검사: `fix` PASS, SCRIPT ERROR 0. 리뷰는 생략(테스트 기대값 1줄).

## 2026-10-20 — R4-12D 죽음 연출 (Claude, 에셋 세션)

- `ART.death_burst`: 죽은 자리에 큐브가 부서지는(가시, 48 px 5프레임) 또는 감전되는(32 px 6프레임) 그림을 12 fps로 한 번 재생하고 사라짐. 부활은 늦추지 않음(몸은 지금처럼 바로 시작점으로). 몸과 같은 배율(퍼즐 2배, 나머지 34/16).
- 싱글 퍼즐·튜토리얼(`graph_editor.respawn_player`): 가시. 싱글 모험(`SADV._die`): 전선 = 감전, 낙사 = 없음, 나머지 = 가시, 분신이 죽으면 분신 자리(리뷰 R1). 멀티 퍼즐(`_on_attempt_reset`)·멀티 모험(Host `_respawn_slot`, Client `_apply_respawns`): 함께 부활하는 두 몸 자리에 가시(Host 신호에 죽음 종류가 없어 새 메시지 없이 한 가지). 출구를 지난(숨은) 몸은 없음.
- 검사(ge-qa): static_check·parse_all·current_fix·single_adventure(전체)·`-Online puzzle`·`-Online adventure -Only w1` PASS, SCRIPT ERROR 0. `fix`는 FAIL(`Stage 13 EDIT Graph Count is missing`) — graph_editor.gd를 HEAD로 돌려도 같은 실패라 이번 변경과 무관, known-failures에 기록(추후 확인 필요). R1 수정 뒤 parse_all·single_adventure `--only=clone` PASS. 캡처: P1·P2 가시·감전 효과, 1초 뒤 모두 사라짐.
- 리뷰(ge-reviewer) P3 4건: R1 고침(분신 자리). 안 고침 — R2 멀티·퍼즐 낙사도 효과(화면 밖이라 안 보임, 이유를 모름), R3 Client 화면의 효과 자리가 예측·보간만큼 몇 px 어긋날 수 있음(새 메시지 없음 방침, 그림만), R4 죽자마자 ESC 멈춤 동안 효과가 중간 그림으로 남음(풀면 사라짐).
- 사용자 확인: 효과 크기·속도, 멀티에서 둘 다 부서지는 표현이 괜찮은지. 두 PC: 효과 자리 어긋남(R3) 정도.

## 2026-10-20 — R4-12C 퍼즐 위험물·멀티 코인 그림 (Claude, 에셋 세션)

- 퍼즐 공중 위험물(`S13._draw_barrier`, 스테이지 번호 % 3): 전기 막(0) = `barrier_red_0/1`(R4 `sets/barrier_v`를 퍼즐 위험 빨강으로 색만 바꿈 — 퍼즐 위험물은 모두 빨강, 청록은 P1 색), 가시 기둥(2) = `spike_column.png`. 16 px 폭 그림을 위험물 두께에 맞춰 길이 방향으로 반복(양 끝 12줄 한 번). 세로·가로 모두. 레이저(1)와 주기 레이저는 T1-H 결정대로 그대로.
- 움직이는·궤도·깜빡 위험물(싱글·멀티 공용 `S13` moving_hazard) = 톱니 4프레임(8 fps, 40 px). 멀티 퍼즐 5 궤도 위험물은 팔각형을 숨기고 같은 톱니(`coop_orbit_hazard`, 그림만). 스테이지 미리보기도 톱니 첫 프레임(리뷰 R1).
- 멀티 퍼즐 코인(`coop_coin`): 코드로 찍던 픽셀 동전 → `coin_p1/p2.png`(같은 25 px). `_draw` 안에서 처음 load한 텍스처가 흰 네모로 나와 preload로 바꿈(캡처로 확인).
- 검사(ge-qa): static_check·parse_all·world_visual·current_fix·`-Online puzzle` PASS, SCRIPT ERROR 0. 리뷰 수정 뒤 parse_all·orbit_hazard·blink_hazard PASS. 캡처: 퍼즐 1~16, 멀티 코인·궤도 위험물, 미리보기.
- 리뷰(ge-reviewer) P3 2건 모두 고침: R1 미리보기 톱니, R2 두께 0 위험물 무한 반복 방지.
- 사용자 확인: 빨간 전기 막·가시 기둥이 위험해 보이는지, 톱니(움직이는·궤도·깜빡) 느낌, 멀티 코인 색. 퍼즐 바닥 가시(`spikes.png`)·멀티 가시 벽은 결정 전이라 그대로.

## 2026-10-20 — R4-12B 멀티 모험 땅·모험 가시 띠·폭발 그림 (Claude, 에셋 세션)

- 멀티 모험 땅(`ADV._add_solid`): 스테이지의 월드(1~3)에 맞는 `tile_w1/w2/w3`(+ `_ledge`) 타일. 어두운 구역은 타일을 `world_color`로 어둡게. 몸·충돌 크기 그대로.
- 모험 가시 띠(싱글·멀티 `_add_trap`): `ART.spike_strip` — `spike_strip.png`(48 × 12)를 가로로 반복. 서 있는 띠는 그림 12줄이 띠 높이를 채우고(이빨은 위 절반, 예전 다각형과 같은 자리), 매달린 띠는 이빨 줄만 뒤집어 끝이 아래 모서리. 창(3-1) 칸이 있는 띠·세로로 긴 띠(4005, 15 × 290)는 예전 다각형 그대로. 판정(`DEFENSE.graced`) 그대로.
- 폭발(`ADV._show_blast`): 별 다각형 → 4프레임 픽셀 폭발(번쩍·불덩이·연기·먼지, 13 fps 한 번). 예전처럼 0.3초 동안 1.85배로 커지고, 끝나면 사라짐(`_blasts` 프레임 수 대신 — 144 Hz 화면에서도 모든 프레임이 보이게, 리뷰 R2).
- `r4_apply.py`에 그림 9개 추가(r4_applied 52개).
- 검사(ge-qa): static_check(python)·parse_all·world_visual·single_adventure(전체)·`-Online adventure -Only w1`·`-Only w3` PASS, SCRIPT ERROR 0. R2 수정 뒤 parse_all·`-Only w3`(9-3 폭탄 터짐 포함) 다시 PASS. 캡처: 타일 3월드·어두운 구역·가시 띠 5종·폭발 프레임, 싱글 1-5 구역 1~3.
- 리뷰(ge-reviewer) P3 3건: R2 고침(위), R3 고침(임시 캡처 스크립트 지움), R1 안 고침(매달린 띠 뿌리 줄이 빠진다는 지적 — 실제 PNG 6행은 폭 전체가 칠해져 있어 끊기지 않음, 확대 캡처 확인).
- 사용자 확인: 월드 2(금속)·월드 3(돌) 땅 느낌, 어두운 구역 밝기, 가시 띠 이빨 크기(20 px 띠는 작음), 폭발이 잘 보이는지.

## 2026-10-20 — R4-12A2 캐릭터 몸을 큐브로 (Claude, 에셋 세션)

- 사용자 결정(2026-10-20, 에셋 세션에서 직접 답): 캐릭터는 큐브 후보로 교체(스킨 고르기는 논문 뒤).
- `r4_apply.py`가 `R4/characters/cube_p1.png`·`cube_p2.png` 띠(7프레임)를 잘라 `player_single`·`player_p2`(대기)·`p?_blink`·`p?_walk_0..3`·`p?_air`로 저장(띠 크기 확인 포함). `scripts/pixel_body.gd` 걷기 2 → 4프레임(8 → 12 fps). 16 × 16·발 위치 같음 → 충돌 그대로. 싱글 퍼즐·홈·미리보기도 같은 PNG라 함께 바뀜.
- 검사(ge-qa): static_check·parse_all·world_visual·home·single_adventure `--only=carry`·`-Online adventure -Only w1` PASS, SCRIPT ERROR 0. 창 모드 캡처(퍼즐 5·모험 1-3) 확인.
- 리뷰(ge-reviewer): P3 2건 — 1건 고침(띠 크기가 다르면 빈 프레임 저장 → 크기 검사), 1건 안 고침(apply가 PIL 필요: R4 스크립트 모두 PIL 사용).
- 사용자 확인: 걷기 4프레임 속도 체감, 분신 색이 큐브에 잘 보이는지.

## 2026-10-20 — R4-12A R4 그림 게임 적용 1: 32 px 그림 29장 (Claude, 에셋 세션)

- 사용자 지시(2026-10-20): T1이 끝나면 대응표([docs/r4_asset_mapping.md](docs/r4_asset_mapping.md))대로 지금 맵에 그림 적용, 그림만. 대응표에 T1 변경(낙석 적용됨·주기 레이저와 퍼즐 레이저는 T1-H 결정대로 유지·1-5 구역 문·단단한 발사기)과 "싱글 모험은 월드 1만" 정정을 반영.
- `python tools/pixel_icons/r4_apply.py`: R4 그림을 같은 이름으로 `assets/sprites/world/`에 복사(코인·출구 문·적분 견본 + `fill/` 26장: 미분·중력 아이템, 문 P1·P2·공용·연결, 팀 코인, 깃발, 레버, 상자, 공, 화살, 발사기, 다이얼, 수리, 폭탄 2, 대포 받침·포신, 폭탄 발사대, 분신 버튼·칸 3). 같은 비율이라 코드 변경 없음(표시 크기는 그림 도우미가 정함). 이름 목록 `tools/pixel_icons/r4_applied.json` → `tools/export_pixel_icons.gd`가 이 이름은 다시 쓰지 않음.
- `tools/godot_test.ps1 -Import`: 잠금 안에서 `--headless --import`(바꾼 PNG를 Godot이 다시 가져옴). PNG를 바꾼 뒤 검사·실행 전에 한 번.
- 검사(ge-qa): static_check·parse_all·world_visual·single_adventure `--only=devices`·`--only=clone`·`-Online puzzle` PASS, SCRIPT ERROR 0. 창 모드 임시 캡처(싱글 퍼즐 5·13, 싱글 모험 1-3·개발자 구역 1~10)로 그림 확인 — 임시 스크립트는 저장소에 남기지 않음.
- 리뷰(ge-reviewer): 지적 0. 참고 1건(복사 전 원본 모두 확인) 반영.
- 사용자 확인: 실제 플레이에서 새 문·코인·아이템·장치 그림 느낌, 1280 × 720에서 픽셀 고르기.

## 2026-10-20 — T1-G 멀티 9-3 문지기 발사대 자동 장전 (Claude, 사용자 빌드 테스트 피드백)

- 사용자 승인 설계(2026-10-20, 위험도 높음): 발사대 1·2·3마다 **전용 폭탄**(들 수 없음)이 처음부터 장전. 키 1·2·3으로 쏘면(Host 판정, 싸움 중에만) 날아가 터지고 1.5 s 뒤 발사대 입구로 돌아와 다시 장전. 다시 쏠 수 있는 때는 **쏜 뒤 5 s**(배치 `"reload": 300`, 9-2 등 다른 발사대는 4 s 그대로). 바닥의 던지는 폭탄은 1개(480, 620) — 점프 중 던져 문지기에게 맞히면 1 피해(기존 규칙). 번호 문 1·2·3은 9-3 배치에서 뺌(문 코드는 `"bomb_doors"`를 쓰는 배치용으로 그대로).
- 구현(`adventure_stage.gd`): `bind_transport`에서 바닥 폭탄 다음에 `"auto"` 발사대 순서대로 전용 폭탄을 만듦(두 피어 같은 순서 → 물체 상태 인덱스 일치, 9-3 물체 3 → 4개). 상자 dict `"own"` = 발사대 id → `_reachable_box`·일반 장전에서 뺌, `_step_bombs`의 auto 분기가 돌아온 자기 폭탄만 입구(`_launcher_mouth`)에 얼려 장전. 발사 재충전은 발사대별 `"reload"`, 키 링 표시도 같은 값. 키 안내 "폭탄 발사대(쏜 뒤 5초면 저절로 장전) / 폭탄 들고 점프 중 ←→와 떼기 던져서 문지기에게 맞히기".
- 네트워크: 새 메시지·필드 없음, 발사대 상태·물체 상태 형식 그대로(배열 길이만 4).
- 검사 `online_adventure_validation.gd` `_w34b`: 물체 4개·번호 문 없음·전용 폭탄 1..3, 시작하자마자 세 발사대 자기 폭탄 장전, 전용 폭탄은 들 수 없음, 바닥 폭탄을 내려놓아도 발사대에 안 들어감, Client 키 발사 → 다음 발사까지 240~300틱, 명중 −1, 폭탄이 돌아와 다시 장전되지만 5 s 전엔 재충전 중, 바닥 폭탄 던져 명중 −1.
- 검사(ge-qa): static_check·parse_all·`-Online adventure -Only w3` PASS. 리뷰 수정 뒤 parse_all·`-Only w3` 다시 PASS, SCRIPT ERROR 0.
- 리뷰(ge-reviewer, effort high): P1·P2 없음, P3 4건 모두 고침 — 키 안내에 "점프 중"(땅에서 떼면 내려놓기), 터진 뒤 돌아온 전용 폭탄이 한 틱 풀려 받침대로 떨어질 수 있음 → 얼린 채로 귀환, Host 생성 직후에도 얼림, 낡은 주석(번호 문·문 S) 정리. 재리뷰 P3 1건 안 고침 — 돌아온 전용 폭탄이 입구 자리에 몸·바닥 폭탄이 있어도 그대로 놓임(예전 번호 문 장전과 같은 동작, 입구는 바닥에서 250 px 위 벽 끝 받침대라 드묾).
- **Codex 권장**(Host 판정·물체 상태 변경). 두 PC 확인 목록에 추가.
- 사용자 확인: 5 s 자동 장전·던지는 폭탄 1개의 난이도 체감.

## 2026-10-20 — T1-H 싱글 퍼즐 레이저 차분하게 + 주기 레이저·떨어지는 돌 (Claude, 사용자 빌드 테스트 피드백)

- 사용자 결정(2026-10-20): 레이저 눈부심을 줄이고, 다르게 움직이는 새 장애물 **주기 레이저·떨어지는 돌**.
- 레이저 그림(`stage_13_entity_visual.gd` `_draw_laser`): 깜빡임 폭 줄임(0.3 ↔ 0.36), 가운데 선 2 px·흐리게. 판정·위치 그대로.
- 주기 레이저 `scripts/periodic_laser.gd`·`scenes/periodic_laser.tscn`(moving_hazard 상속): 꺼짐 1.5 s → 켜짐 1.5 s 반복(시도마다 꺼짐부터), 켜지기 0.5 s 전 발사기 노란 깜빡임·점선이 밝아짐. 켜졌을 때만 판정(이미 빔 안에 있던 몸도). 꺼진 동안·EDIT·클리어 화면에서는 흐린 점선으로 길만 보임.
- 떨어지는 돌 `scripts/falling_rock.gd`·`scenes/falling_rock.tscn`: 플레이어가 아래쪽 좌우 `trigger_half` 안에 오면 0.4 s 흔들리고 떨어져(중력 1200) 땅·그래프에서 부서짐, 2.5 s 뒤 다시 매달림. 그림은 R4 후보 `falling_rock_0/1.png`를 `assets/sprites/world/`로 복사(48 × 56).
- 배치: 스테이지 3 선반 아래 돌 (450, 463, 감지 ±200), 스테이지 4 골짜기 세로 주기 레이저 (560, 555, 길이 190). 두 힌트에 한 줄씩 설명. 판정 여유 5px(T1-A)도 적용됨.
- 미리보기(`stage_map_preview.gd`): 두 장애물의 모양이 `_ready`에서 만들어지므로 export 값으로 따로 그림. `stage_preview_grid` 기준값은 이 두 칸만 늘어난 것을 확인하고 다시 저장.
- 검사 `stage_layout_validation.gd`(3: 270에서 돌을 떨어뜨린 뒤 지나감)·`stage_curve_layout_validation.gd`(4: 520에서 레이저가 막 꺼질 때 지나감).
- 검사(ge-qa): static_check·parse_all·stage_layout·stage_curve_layout·puzzle_difficulty·stage_preview_grid `--compare-baseline`·world_visual·blink_hazard PASS. 리뷰 수정 뒤 static_check·parse_all·stage_layout·stage_curve_layout PASS, stage_preview_grid는 위 기준값 갱신 뒤 PASS. SCRIPT ERROR 0.
- 리뷰(ge-reviewer): P3 3건 — 미리보기에 안 나옴(고침), 클리어 순간 빔이 사라짐(꺼진 점선으로 고침), 매달린 돌 판정이 선반 아래를 약 41 px 낮춤(안 고침: 감지 ±200이라 다가가면 먼저 떨어지고, 매달린 돌에 닿으면 죽는 것이 장애물 뜻과 맞음). 클리어 순간 떨어지던 돌이 공중에 멈춰 보이는 것도 그대로(클리어 창이 덮음).
- 사용자 확인: 새 레이저 밝기, 돌·주기 레이저 타이밍 난이도.

## 2026-10-20 — T1-F 싱글 1-5 넓이 승강기 목표 넓이·문 (Claude, 사용자 빌드 테스트 피드백)

- 사용자 승인 설계(2026-10-20): 1-5 구역 3 넓이 승강기에 목표 넓이 7(정답 범위 [1.5, 5.5]). 넓이가 목표 ±0.1(`AREA_MATCH`)일 때만 문이 열리고 승강기가 문 높이(윗면 290 = 언덕 윗면)에 멈춤. 틀린 넓이는 예전처럼 넓이만큼 오르지만 문(2160, 194, 48 × 96)과 그 위 벽(2160, 0, 48 × 194)이 길을 막음. 라벨 "넓이 X / 목표 넓이 7 · 문 열림|문 잠김", 열릴 때 문 소리.
- 그림: `tools/pixel_icons/make_maps.py`에 `area_door_locked`(회색 철문·노란 자물쇠)·`area_door_open`(어두운 안쪽·열린 문짝) 16 × 32 → `assets/sprites/world/`. 문 그림·충돌은 `single_adventure_stage.gd` `_add_area_door`. target이 없는 배치(개발자 스테이지 al)는 예전 그대로.
- 검사 `single_adventure_validation.gd` `_w1_5`: 5.5까지 넓이 7.5625 잠김 → 왼쪽 손잡이 1.5에서 넓이 7 열림 → 승강기 300에 멈춤 → 문 지나 출구.
- 검사(ge-qa): static_check·parse_all·single_adventure `--only=world1-5`·`--only=devices` PASS, 리뷰 수정 뒤 parse_all·world1-5 PASS, SCRIPT ERROR 0.
- 리뷰(ge-reviewer): P3 2건 고침 — 깃발 되돌리기로 범위가 돌아올 때 문 소리가 나지 않게(`_quiet_area`), 배치 설명 주석에 target·door 추가.
- 사용자 확인: 문·자물쇠 그림 모양, 목표 넓이 찾기 퍼즐 체감.

## 2026-10-20 — R4-11 빈 칸 채우기 우선 1~3 (그림만) (Claude, 에셋 세션)

- 사용자 결정(2026-10-20): 대응표에서 새 에셋이 없는 요소는 시간이 남으면 그려 채움.
- `python tools/pixel_icons/r4_fill.py` → `assets/sprites/r4_candidates/fill/`: 미분·중력 아이템 32 px, 문 4종(P1·P2·공용·연결) 32 × 48, 팀 코인 2, 깃발(정지 + 펄럭 2프레임), 레버 켜짐·꺼짐, 상자, 공 + `fill_sheet.png`(지금 16 | 새 32). 파일 이름·비율이 게임 파일과 같아 적용은 복사.
- 2차(같은 날): 우선 3 — 화살·발사기·다이얼·수리·폭탄 2프레임·대포 받침·포신·폭탄 발사대·분신 버튼·분신 칸 3프레임 + 월드 2·3 블록을 `tile_w2`·`tile_w3` 이름으로, 얇은 발판 `tile_w2_ledge`·`tile_w3_ledge`(48 × 10) 새로.
- 남은 빈 칸: 전기 탑(`ART.tower`가 16 px 그림 전제로 크기 계산 → 코드 변경 필요), 압력판·차단막 조각, 창·과녁·보스(대응표 4절).
- 게임 변경 없음 → Godot 검사·리뷰 생략. Figma 카드는 MCP 호출 한도로 미룸.

## 2026-10-20 — R4-10 지금 맵 그림 → 새 에셋 대응표 (Claude, 에셋 세션)

- [docs/r4_asset_mapping.md](docs/r4_asset_mapping.md): 모드별 그림 함수 조사(Explore 서브에이전트 Sonnet, 읽기만 — 핵심 줄은 직접 확인)를 바탕으로 ① 파일만 바꾸면 되는 것(코인·출구 문·적분 아이템: 그림 도우미가 표시 폭을 정하므로 같은 비율이면 교체만), ② 코드 몇 줄(월드 2·3·멀티 땅 theme, 큐브 몸 — `pixel_body.gd` 걷기 2 → 4프레임, 모험 가시 띠, 퍼즐 위험물 3모양, 톱니, 폭발, 멀티 퍼즐 코인), ③ 새로 그림을 붙일 곳, ④ 새 에셋이 없는 요소(우선순위), ⑤ 사망 연출 붙일 곳(모드별 죽음 처리 함수), ⑥ 새 기능용 에셋, ⑦ 적용 순서.
- 적용 때 주의로 적은 것: `export_pixel_icons.gd`가 `world/`를 16 px 그림으로 다시 덮음(복사 목록 + 건너뛰기 필요), `coop_hazard.gd` `_draw`의 가시 그림 크기 16 고정, 월드 2·3 얇은 발판 그림 없음, 멀티 사망 신호에 사망 종류가 있는지 확인.
- 게임 코드 적용 없음(T1 끝난 뒤 메인 세션 지시로).

## 2026-10-20 — R4-9 플레이어 사망 표현 (큐브, 그림만) (Claude, 에셋 세션)

- 사용자 결정(2026-10-20): 캐릭터는 우선 큐브만, 스킨 고르기는 졸업 논문 뒤. 사망 표현은 P1 청록·P2 주황·싱글 색 모두.
- `python tools/pixel_icons/r4_death.py` → `assets/sprites/r4_candidates/death/`: 감전사 6프레임(번쩍·뼈 실루엣·탄 몸·재, 32 px 띠), 가시 사망 5프레임(납작·터짐·조각 흩어짐·부스러기, 48 px 띠) × P1·P2, 공용 오버레이(전기 불꽃 3·터짐 별 2) + `death_sheet.png`, `death_preview.gif`. 싱글 몸은 P1과 같은 청록이라 `_p1` 사용.
- 지금 게임은 죽어도 그림 효과가 없음(소리 + 부활 위치로 이동, 멀티 모험 맞음은 흰 번쩍만) — 적용 방법은 README·대응표.
- Figma: MCP 호출 한도로 카드 미룸. 게임 변경 없음 → Godot 검사·리뷰 생략.

## 2026-10-20 — R4-8 도화선 그래프 세트 (그림 + 규칙 후보) (Claude, 에셋 세션)

- 사용자 결정(2026-10-20): 그래프가 도화선이 되어 불꽃이 타고 가는 상호작용은 사용자가 나중에 넣을 기능 → 그림과 후보 규칙만.
- `python tools/pixel_icons/r4_fuse.py` → `assets/sprites/r4_candidates/fuse/`: 줄 조각(그대로·타는 중 2프레임·탄 자국, `Line2D` TILE 텍스처 16 × 6), 타는 불꽃 4프레임, 연기 3프레임, 연결 고리, 점화 장치(누르개 2·횃불 3프레임), 도화선 폭탄 3·폭약통 2·폭파 문 3프레임, 폭발 4프레임, 맵 모습 견본 2장 + `fuse_sheet.png`.
- 규칙 후보: [docs/r4_new_devices.md](docs/r4_new_devices.md) 4절(점화 3가지, 그래프 길이 = 타는 시간, 고리 연결, 교점 옮겨붙기, 탄 뒤, 위험, 멀티 정도). 지금 게임의 Ctrl+E 도화선(모양만)과 연결해 적음.
- Figma: MCP 무료 요금제 호출 한도로 카드를 아직 못 올림 → 한도가 풀리면 올림, 그동안 시트 PNG를 파일로 보냄.
- 게임 변경 없음 → Godot 검사·리뷰 생략.

## 2026-10-20 — R4-7 그래프·수학 장애물 후보 9종 (그림만) (Claude, 에셋 세션)

- 사용자 결정(2026-10-20): R4 후보 1~6 전부 채택, 추가로 그래프와 관련지을 장애물을 그림 + 작동 아이디어 한 줄로(게임에 아직 안 씀).
- `python tools/pixel_icons/r4_graph_hazards.py` → `assets/sprites/r4_candidates/graph_hazards/`: 함수 곡선 톱니(4프레임 + 레일 점·맵 모습), 점근선 벽 x = a(2프레임 + 끝 표지), 사인파 가시(4프레임, 한 주기 48 px 가로 반복), 좌표 격자 레이저(빛 꺼짐·경고·켜짐, 교점, 맵 모습), 장미 곡선 칼날 r = cos 3θ(3프레임), 넓이 물(채움·표면·맵 모습), 열린/닫힌 점 발판(○ 경고 2프레임), 기울기 화살(2프레임), 절댓값 집게 y = a|x|(3프레임) + `graph_hazards_sheet.png`. 공용 도우미 `tools/pixel_icons/r4_sheet.py`(3 × 5 글꼴·이름표 + 아이디어 시트).
- 목록·크기·작동 아이디어: [assets/sprites/r4_candidates/README.md](assets/sprites/r4_candidates/README.md) "그래프·수학 장애물".
- Figma "R4 에셋 견본" 프레임에 "그래프·수학 장애물 후보" 카드 추가. 이 직후 Figma MCP 무료 요금제 호출 한도에 걸려 카드 확인 스크린샷은 못 찍음(다음 카드는 한도가 풀리면 올림).
- 게임 변경 없음 → Godot 검사·리뷰 생략.

## 2026-10-20 — T1-E 화살 발사기를 단단한 물체로 (Claude, 사용자 빌드 테스트 피드백)

- 사용자 승인 설계(2026-10-20): 싱글·멀티 모험 발사기 = 40 × 28 StaticBody(그림과 같이 회전, 밟고 서기·부딪힘). 멀티 모험은 천장 끝(y ≤ 20) 발사기 위에 64 × 20, 그 밖(옆 끝·맵 가운데)은 발사기 아래에 40 × 20 벽 타일 받침(`_add_solid`, 땅 색·타일 옷). 화살은 자기 발사기·받침 RID를 레이에서 빼서 그대로 나감(싱글 `_launcher_solid`, 멀티 `_add_launcher`·`_step_arrows`의 `exclude`). 발사 위치·방향·시간표·메시지 그대로(정적 몸체는 두 피어가 같은 데이터로 만듦).
- 검사(ge-qa): static_check·single_adventure(전체)·`-Online adventure`(전체) PASS. 1차 parse_all이 멀티 `_add_launcher`의 지역 변수 중복(`box`)으로 FAIL → 고친 뒤 parse_all·`-Online adventure` PASS, SCRIPT ERROR 0.
- 리뷰(ge-reviewer): P1 1건 고침(위 변수 중복), P3 2건 안 고침 — 멀티 2-3(D2로 이어진 구역)의 (2792, 315)·2-2 (2792, 415) 발사기가 맵 가운데라 상자+받침이 바닥 위 약 39 px 턱이 됨, 싱글 1-6 구역 2 (2580, 325) 발사기가 문 앞 29 px 턱. 둘 다 점프로 넘을 수 있고 "발사기를 단단하게"가 사용자 결정이라 그대로.
- 사용자 확인: 발사기·받침 모양(공중에 떠 보이지 않는지), 위 턱 세 곳의 플레이 체감.

## 2026-10-20 — T1-D 멀티 퍼즐 5·6 위험물을 길 위로 (Claude, 사용자 빌드 테스트 피드백)

- 5 "주고받기": 회전 가시공 중심 (620, 360) → (405, 360). 예시 답대로 ∫로 들린 P2 오르막(y ≈ 0.8x − 1.1) 위, 코인 P2B 옆(가운데는 안전 지대). 출구·가시 바닥·천장·P1 낙하 길과 겹치지 않음. 힌트에 "오르막의 회전 가시공은 가운데 코인 자리에서 기다렸다 지나가요" 추가.
- 6 "마지막 문": 순차 출현 A·B·C가 격자 위 밖(y 100) → A (620, 395) P1 길(∫와 코인 사이)·B (1000, 529) P2 오르막·C (370, 395) P1 귀환 길. 모두 격자 안, 대기 지점·아이템·코인·출구 위가 아님.
- 검사 `online_puzzle_validation.gd`: 5는 P2가 가시공이 아래 교차점을 막 지난 뒤 가운데로, 위 교차점을 지난 뒤 출구로(`_wait_orbit_past`), 6은 순차 위험물이 다음 지점으로 옮긴 직후 지나감(`_wait_blink_at`).
- 검사(ge-qa): static_check·parse_all·`-Online puzzle` PASS, 리뷰 수정 뒤 parse_all·`-Online puzzle` PASS, SCRIPT ERROR 0.
- 리뷰(ge-reviewer): P3 2건 고침(가시공 그림이 P2 출구 모서리에 걸침 → 중심을 경로 따라 15px 왼쪽, 검사 대기 각도를 몸 중심 경로 기준으로).
- 사용자 확인: 5·6 타이밍 난이도(자동 검사는 예시 답이 막히지 않는 것만 봄).

## 2026-10-20 — T1-A 위험물 판정 여유 5px (Claude, 사용자 빌드 테스트 피드백)

- 사용자 결정(2026-10-20): 위험물 판정을 그림보다 5px 안쪽으로, 그림·위치는 그대로, 모든 모드.
- 싱글·멀티 퍼즐: `hazard.gd` `_apply_hitbox_grace`(지연 호출 — 스테이지가 그림 크기를 판정 모양에서 읽은 뒤)가 자기 사각형·원 판정 모양을 복제해 월드 기준 5px 줄임(최소 절반 유지, 공유 sub-resource는 복제라 두 번 줄지 않음). 고정·왕복·회전·순차 출현·문 기둥, 멀티 `coop_hazard.gd`(자기 `_ready`에서 직접 호출) 모두. 그림은 고정 extent·`hazard_size`라 그대로.
- 싱글·멀티 모험: 가시 띠(trap) 판정 = `adventure_defense.gd` `graced(rect.size)`, 화살이 몸에 맞는 범위 `hits_body` = 몸 가장자리에서 5px 안쪽, 3-1 창도 그림 가장자리에서 5px. 가시 그래프 발 범위(`SPIKE_HALF_FOOT` 10)는 이미 몸 가장자리에서 5px 안쪽이라 그대로(리뷰 지적으로 되돌림). 전기 그래프(감전)는 그래프에 닿는 것 자체가 판정이라 그대로. 멀티는 Host 판정·Client 화살 예측 모두 같은 함수, 메시지 변경 없음.
- 검사(ge-qa): static_check·parse_all·puzzle_difficulty·orbit_hazard·blink_hazard·final_stage_reachability·`-Online puzzle`·single_adventure(전체)·`-Online adventure`(전체) PASS, SCRIPT ERROR 0. 리뷰 수정 뒤 parse_all·single_adventure·`-Online adventure -Only w1` PASS. world_visual은 기준값(로컬 `.godot/world-physics-before.json`)에 위험물 판정 크기가 들어 있어 FAIL → 옛 파일과 비교해 달라진 칸이 위험물 크기뿐임을 확인하고 `--baseline`으로 다시 저장(PASS).
- 리뷰(ge-reviewer): P2 1건 고침(가시 그래프 여유가 10px로 커짐 → 되돌림), P3 3건 — 1건 고침(화살·창 여유를 정확히 5px로), 1건 위처럼 기준값 다시 저장, 1건 안 고침(puzzle_difficulty 검사 모델이 위험물을 옛 크기로 봄: 보수적이라 "막히지 않음" 판단에는 안전).
- 사용자 확인: 살짝 닿을 때 안 죽는 체감, 너무 관대한지(특히 좁은 문 기둥 30→20px).

## 2026-10-20 — T1-B·C 메뉴 키 · 멀티 퍼즐 미리보기 색 (Claude, 사용자 빌드 테스트 피드백)

- B(사용자 2026-10-20): 싱글 모험 스테이지 목록(2열)에서 ↑ ↓가 한 줄씩 이동(`single_adventure_select.gd`, 키 안내도 단계별). 멀티 퍼즐 스테이지 선택에서 양옆 미니 카드(이전/다음 제목) 제거, ◀ ▶만(`coop_stage_select.gd`). 멀티 퍼즐 일시정지 메뉴(↑ ↓)·클리어 버튼(← →)을 방향키 + Enter로(`coop_stage.gd` `_menu_input`, 클리어가 뜨면 "다음 스테이지"(마지막은 "다시 하기")에 포커스, 확인 창을 닫으면 원래 메뉴 버튼으로 포커스 복귀). 멀티 모험 스테이지 목록에서 ↑ ↓ 월드 전환 제거 → ↑ ↓도 스테이지 이동, 월드는 Esc로 월드 카드(키 안내 "Esc 월드 고르기", 월드 탭 마우스는 그대로, `adventure_stage_select.gd`).
- C: 멀티 퍼즐 미분·적분 미리보기 선 = 대상 그래프 주인의 색(`_draw_previews`, 두 화면 같은 transport 값이라 메시지 변경 없음).
- 검사(ge-qa): static_check·parse_all·`-Online puzzle`·single_adventure `--only=menu`·`-Online adventure -Only w1` PASS. 1차에 `-Online puzzle` .err에 `gui_get_focus_owner` SCRIPT ERROR 6+6 → 트리 밖일 때 건너뛰게 고친 뒤 parse_all·`-Online puzzle` PASS, SCRIPT ERROR 0.
- 리뷰(ge-reviewer): P3 2건 — 1건 고침(확인 창 뒤 포커스 사라짐), 1건 안 고침(지연 포커스가 숨겨진 버튼에 걸릴 수 있음: 원래 있던 패턴, 실제 경로 미확인).
- 사용자 확인: 1280×720에서 멀티 퍼즐 선택 카드 폭(최소 980), 메뉴 키 체감.

## 2026-10-20 — R5-6 플레이 테스트 설문 2판 · 논문 노트 (Claude, 자동 진행 R5)

- `thesis/notes/playtest.md`(로컬 전용, git 제외) 2판: 8명 = 2인 4조, 1조 약 45분(튜토리얼 → 싱글 퍼즐 1~3 → 싱글 모험 1-1·1-2 → 멀티 모험 1-1), 관찰표, 사전 A1~A3, 사후 B1~B12(재미·동기·함수 이해 체감·장치·협동·난이도), 자유 의견, 선택 그림 고르기(R4 캐릭터). 교육 효과를 증명했다고 쓰지 않는 원칙 유지. 실제 일정·모집은 사용자.
- `thesis/notes/design_decisions.md`·`verification.md`에 R2~R5 설계 결정·전체 회귀 결과를 짧게 추가(로컬 전용).

## 2026-10-20 — R5-5 출시·시연 전 점검 문서 · 라이선스 고지 (Claude, 자동 진행 R5)

- [docs/release_check.md](docs/release_check.md): 저장 파일 7개(위치·내용·멀티 해금은 Host 파일 기준), 라이선스 표, 한글 글꼴(시스템 대체, 한글 글꼴 없는 PC 위험), 시연 순서 제안(약 10분), 남은 사용자 확인.
- `THIRD_PARTY_NOTICES.txt`(저장소 루트, 빌드 옆에 둠): 게임 에셋 출처(Kenney·MintoDog CC0) + Godot 엔진 MIT·엔진 속 서드파티 고지 원문(편집기 실행 파일에서 `Engine.get_license_text()`·`get_copyright_info()`·`get_license_info()`로 뽑음). 게임 안 크레딧 화면은 없음 → 후보.
- 코드 변경 없음 → 검사 없음.

## 2026-10-20 — R5-4 Windows 빌드·실행 확인 (Claude, 자동 진행 R5)

- `export_presets.cfg` "Windows Desktop"(release, pck 포함)으로 `build/r5/GraphEscape.exe` 내보냄(저장소 밖 `build/`, 약 19초). 개발 폴더가 빌드에 들어가던 것을 막음: `exclude_filter = tests/*, tools/*, docs/*, UI_Imageset/*, build/*`(게임 코드는 이 폴더를 읽지 않음, grep 확인) → 148 MB → 137 MB.
- 확인: 빌드를 `--headless --quit-after 900`으로 실행 → exit 0, 로그에 오류 없음. 빌드 실행 파일로 `--script` 검사를 돌리는 방식은 끝나지 않아(release 빌드) 쓰지 않음 — 검사는 편집기 실행 파일로 한다.
- `tests/audio_assets_validation.gd.uid`·`tests/parse_all.gd.uid`: 빌드·가져오기 때마다 다시 생기던 파일이라 commit(static_check의 untracked `.uid` 경고 줄임).
- 사용자 확인: `build/r5/GraphEscape.exe`를 직접 켜서 창 모드 첫 화면·설정 창 크기·한 판 플레이(헤드리스는 그림을 확인하지 못함).

## 2026-10-20 — R5-3 남은 작은 P3 4건 (Claude, 자동 진행 R5)

- 레버 그림 튀는 효과(싱글·멀티 공용 `adventure_art.gd` `set_lever`): 원래 크기를 meta로 기억하고 앞 효과를 끊음 — 0.18초 안에 다시 뒤집어도 납작한 크기가 남지 않음.
- 싱글 모험 포털 대기 목록: 해제된 몸(지운 분신)이 남지 않게 매 틱 새 목록으로 갈아끼움.
- 멀티 모험 `_try_fire`: 위 조건이 이미 처리해 도달하지 못하던 폭탄 발사대 분기 4줄 삭제(동작 같음, Host 판정·메시지 변경 없음 → 두 PC 불필요).
- `project.godot`: 쓰지 않던 입력 action `move_left`/`move_right`/`adv_slot_1..4` 삭제. 온라인 검사 두 개의 정리 코드가 부르던 이름은 `adv_left`/`adv_right`로.
- 검사(ge-qa 1차): static_check·parse_all·home·esc_navigation·single_adventure 전체·`-Online adventure -Only w3`·stage_preview_grid `--compare-baseline` PASS. 1차에서 `get_meta("pop", null)`이 없는 meta 오류 줄(ERROR, SCRIPT ERROR 아님)을 냄 → `has_meta`로 고침. 고친 뒤 parse_all·single_adventure 전체·`-Online puzzle`·`-Online adventure -Only w3` PASS, 오류 줄 0.
- 리뷰(ge-reviewer): P3 2건 고침(해제된 키를 타입 있는 Dictionary에서 erase하면 디버그에서 실패할 수 있음 → 새 목록으로, 온라인 검사의 지운 action 이름).

## 2026-10-20 — R5-2 전체 회귀 1회 · 중복 후보 조사 (Claude, 자동 진행 R5)

- 전체 회귀(ge-qa, HEAD `7f2ded7`): 26개 중 25개 PASS — static_check, parse_all, puzzle_difficulty, stage_layout·minor·curve·pair, late_stage_cycle `--bypass-only`, final_stage_reachability, orbit·blink_hazard, world_visual, post_play_fix, current_fix, esc_navigation, home, tutorial, audio_assets, audio, wedged_jump, online_prediction_replay, online_name_input, single_adventure(전체 339초), `-Online puzzle`, `-Online adventure`(전체 460초). Godot `.err` SCRIPT ERROR 0.
- 실패 1: `stage_preview_grid --compare-baseline` — 비교 기준 파일(`.godot/preview-shapes-before.json`, 저장소 밖)이 2026-10-04 것이라 그 뒤 난이도 작업으로 16개 스테이지가 모두 달라져 있었음(회귀 아님). 옛 파일은 `.old.json`으로 두고 `--baseline`으로 현재 값을 다시 저장.
- UI 회귀(`ui`·`warm_ui`·`fix`)는 사용자 결정대로 보류, `online_lobby`·`online_transport`는 두 프로세스 수동 실행이라 제외.
- 코드 중복 조사(읽기 전용, Explore 서브에이전트 Opus): [docs/r5_refactor_candidates.md](docs/r5_refactor_candidates.md) — 싱글·멀티 모험 합치기는 사용자 결정(멀티 코드 분리)과 충돌해 보류, 나머지도 빌드 전에는 대부분 하지 않는 것이 낫다고 판단. 위험이 작은 P3만 R5-3에서.

## 2026-10-20 — R4-6 새 상호작용 장치 후보 8종 (그림 + 규칙 문서) (Claude, 자동 진행 R4)

- 사용자 결정(설계 세션 전달): 게임에 없는 상호작용 템·장치, 그림 + 후보 규칙 문서만, 코드 없음.
- `python tools/pixel_icons/r4_devices.py` → `assets/sprites/r4_candidates/devices/`: 수학 장치 4(근 스위치·역함수 거울·세로 늘이기 렌즈·넓이 저울), 일반 장치 4(열쇠·자물쇠 블록·스프링 점프대·컨베이어·켜짐/꺼짐 블록과 스위치) + `devices_sheet.png`.
- 규칙 후보: [docs/r4_new_devices.md](docs/r4_new_devices.md)(작동·어울리는 모드·판정/네트워크 정도·Claude 추천 순서). 스프링·컨베이어는 공용 몸 물리를 건드려 위험도 높음으로 표시.
- Figma "R4 에셋 견본" 프레임에 카드 추가. 게임 변경 없음 → Godot 검사·리뷰 생략.
- 사용자 확인: 넣을 장치 고르기.

## 2026-10-20 — R4-5 캐릭터 후보 6종 (그림만) (Claude, 자동 진행 R4)

- 사용자 결정(설계 세션 전달): 캐릭터 디자인 후보 4~6종, P1 청록·P2 주황, 대기·걷기·점프 프레임. 지금 캐릭터는 바꾸지 않음.
- `python tools/pixel_icons/r4_characters.py` → `assets/sprites/r4_candidates/characters/<이름>_<p1|p2>.png`(16 × 16 프레임 7개 띠: 대기·깜빡·걷기 4·점프) 6종(큐브·슬라임·로봇·고양이·우주인·연필 꼬마), `characters_sheet.png`, 걷기 미리보기 `characters_walk.gif`. 모두 지금 몸 네모 크기라 바꿔도 충돌 그대로.
- 스킨 고르기 기능은 후보로만 기록(CURRENT_PLAN R4 표). Figma "R4 에셋 견본" 프레임에 카드 추가. 게임 변경 없음 → Godot 검사·리뷰 생략.
- 사용자 확인: 고를 모양(또는 섞을 점).

## 2026-10-20 — R4-4 크기별 조립 세트 8종 (그림만) (Claude, 자동 진행 R4)

- 사용자 결정(설계 세션 전달): 장치·장애물·발판을 크기에 맞춰 조립하는 끝·가운데(반복)·모서리 조각 세트 + 조립 규칙 README.
- `python tools/pixel_icons/r4_sets.py` → `assets/sprites/r4_candidates/sets/`: 가로 들보, 세로 기둥, 떠 있는 나무 발판, 가시 띠, 세로 차단막(2프레임), 톱니 레일, 월드 2 금속 블록·월드 3 돌 블록(9칸, 월드 1 타일과 같은 구조). `sets_sheet.png`는 조각 원본과 여러 크기로 조립한 모습(스크립트가 NinePatchRect TILE과 같은 방식으로 조립해 그림).
- 조립 규칙(여백·반복 축·배율·잘림)은 [assets/sprites/r4_candidates/README.md](assets/sprites/r4_candidates/README.md) "크기별 조립 세트".
- Figma "R4 에셋 견본" 프레임에 카드 추가. 게임 변경 없음 → Godot 검사·리뷰 생략.
- 사용자 확인: 월드 2·3 블록 느낌(타일 테마 후보), 어떤 세트를 쓸지.

## 2026-10-20 — R4-3 새 장애물 후보 13종 (그림만) (Claude, 자동 진행 R4)

- 사용자 결정(설계 세션 전달): 아직 없는 장애물 에셋 여러 개, 그림만, 게임에 넣지 않음.
- `python tools/pixel_icons/r4_hazards.py` → `assets/sprites/r4_candidates/hazards/`(톱니 4프레임, 레이저 발사기·빛, 가시 기둥, 떨어지는 돌, 불꽃 분사구 3프레임, 가시 공, 고드름, 독 웅덩이, 누르개, 전기 구슬, 튀어나오는 가시 3프레임, 회전 불꽃 막대 3프레임) + `hazards_sheet.png`. 목록·크기·쓰임 제안은 [assets/sprites/r4_candidates/README.md](assets/sprites/r4_candidates/README.md). 폴더는 `.gdignore`(Godot이 가져오지 않음).
- Figma "R4 에셋 견본" 프레임에 "새 장애물 후보" 카드 추가.
- 검사: 게임 변경 없음 → Godot 검사·리뷰 생략.
- 사용자 확인: 어떤 장애물을 어느 모드·맵에 쓸지(UI 18 "맵마다 다른 모양"과 연결).

## 2026-10-20 — R4-2 월드 1 타일 견본 (풀·흙) (Claude, 자동 진행 R4)

- 사용자 결정(2026-10-20, 설계 세션 전달): 타일 견본 1세트, 모험 먼저·월드별 테마·그림만·맵 하나에 입혀 캡처.
- `python tools/pixel_icons/r4_tiles.py` → `assets/sprites/world/tile_w1.png`(64 × 64: 모서리·옆면 16 px, 가운데 흙 32 px 반복, 윗면 풀·남색 테두리·둥근 모서리)·`tile_w1_ledge.png`(48 × 10 얇은 발판), 견본 시트 `assets/sprites/r4_samples/tiles_w1.png`, 맵 캡처 `map_w1_5.png`.
- 게임: `adventure_art.gd` `dress_solid`에 `theme` 인자(빈 값이면 예전 그대로) — "w1"이면 NinePatchRect(TILE)로 지형 위에 3배(한 칸 48 px), 높이 40 px 미만 띠는 발판 그림 2배. **싱글 모험 월드 1 스테이지만** 켬(`stage_id`가 "1-"로 시작). 멀티 모험·다른 월드·개발자 스테이지는 그대로. 충돌·크기·위치 변경 없음.
- `assets/sprites/r4_samples/.gdignore`: 견본 PNG는 Godot이 가져오지 않음(게임 에셋 아님).
- Figma "R4 에셋 견본" 프레임에 "월드 1 타일 견본" 카드(타일 세트 6배 + 1-5 캡처) 추가.
- 검사: static_check·parse_all·single_adventure `--only=world1-5`(헤드리스) PASS. 창 모드 `--render-ui` 캡처 실행은 캡처 중 입력이 빠져 1-5 경로가 중간에 실패(known-failures에 추가, 그림 확인용으로만 씀).
- 리뷰(ge-reviewer): P3 3건 — 2건 고침(타일의 둥근 모서리 밑으로 평면 색이 비침 → 타일을 얹으면 평면 색 숨김, 높이 30 px 띠에서 발판 그림이 늘어남 → 띠 높이에 맞춘 배율), 1건 안 고침(가운데 32 px 칸이 길이에 안 맞으면 끝 칸이 잘려 흙 점무늬 이음새가 조금 생김 — 주석에 적음). 고친 뒤 parse_all·world1-5·world1-3 헤드리스 PASS, 캡처 확인.
- 사용자 확인: 풀·흙 느낌, 3배 크기, 반복 무늬가 거슬리는지 → 괜찮으면 멀티 모험·월드 2·3 테마.

## 2026-10-20 — R5-1 싱글 작은 버그 5건 (R5 후보 P3) (Claude, 자동 진행 R5)

- 싱글 모험 선택: 스테이지 목록에서 Esc로 월드 목록에 오면 방금 나온 월드 카드가 선택됨(전에는 스테이지 칸 번호로 엉뚱한 월드). 깃발로 돌아갈 때 던진 상자 표시를 지움. 바람 타기의 쓰이지 않던 점프 갈래 정리(동작 같음).
- 수식: `()`만 넣으면 "수식이 완성되지 않았습니다."(전에는 빈 문구, SP·멀티 공용 파서지만 문구만).
- 싱글 퍼즐 진행 파일: `cleared_stages`가 Array로 저장돼 있어도 읽음. 읽을 수 없는 파일은 클리어 저장 전에 `stage_progress.cfg.broken-<시각>`으로 복사해 둠(게임은 새 진행도로 계속).
- 검사: static_check·parse_all·single_adventure `--only=menu`(1회 실패 "Key guide: folded…" → 재실행 PASS, known-failures에 흔들림으로 추가)·`roles`·`world1-5`·puzzle_difficulty·post_play_fix `--clear-only` PASS. `fix_validation`은 진행 기록 검사는 통과, UI 개편 기대값 1건("Stage 13 EDIT Graph Count is missing")으로 FAIL — UI 회귀 보류 대상(사용자 결정), 이번 변경과 무관.
- 리뷰(ge-reviewer): P3 2건 — 1건 고침(백업 이름이 같아 앞 백업을 덮을 수 있음 → 시각 붙임), 1건 안 고침(손상 파일을 다시 읽어 들이지는 않음: 백업만 남기는 범위로 정함).

## 2026-10-20 — R4 도트 에셋 견본 3개 (Claude, 자동 진행 R4)

- 사용자 규칙(2026-10-20): 견본 3개(코인·문·아이템)까지 만들고 멈춤. 만든 것: 코인 32 px(남색 테두리·밝은 위왼쪽/어두운 아래오른쪽 띠·안쪽 고리·포물선 돋을새김·반짝임), 출구 문 32 × 48(아치 남색 틀·민트 문짝·판넬 2개·노란 손잡이·돌 계단), 적분 아이템 32 px(민트 카드·굵은 ∫·포물선 아래 넓이). 팔레트는 `tools/pixel_icons/icons.json` 그대로.
- 생성: `python tools/pixel_icons/r4_samples.py` → `assets/sprites/r4_samples/{coin,door,item_integral}.png`(1배)와 `compare.png`(지금 16 px vs 견본, 8배·이름표). **게임에는 아직 연결하지 않음**(코드·Scene 변경 없음).
- Figma "Graph Escape UI 시안": 무료 요금제가 페이지 3개까지라 새 페이지를 만들 수 없어 "00 규칙·팔레트" 페이지 오른쪽에 프레임 "R4 에셋 견본"(8배, 픽셀 그대로, 지금/견본 이름표)으로 올림.
- 검사: 게임 코드 변경 없음 → Godot 검사 생략. 리뷰 생략(그림 견본만).
- 사용자 확인: 견본 3개의 느낌(크기·색·포물선 돋을새김이 읽히는지) → 확인 뒤 나머지 진행.

## 2026-10-20 — R3-7 플레이어 입장 점검 · 새 스테이지 체크리스트 (Claude, 자동 진행 R3)

- 점검 결과 문서 [docs/player_check_r3.md](docs/player_check_r3.md)(고친 것·후보), 새 스테이지 체크리스트 [docs/new_stage_checklist.md](docs/new_stage_checklist.md)(설계·모드별 데이터 위치·이번에 걸린 물리/그림 함정·검사·기록).
- 점검에서 바로 고친 것: 퍼즐 7 위 기둥이 상단 바 밑까지 올라감(이 스테이지만 격자가 50 px 높음 → 위 기둥을 격자 8.5칸까지, `family_gates.py` y_max), 퍼즐 상단 "스테이지 7" 숫자가 영문 로고 글꼴이라 'ㄱ'처럼 보임 → 본문 글꼴, 멀티 퍼즐 아이템 칸 아이콘이 글자 크기라 작음(UI 11 확인) → 32 px·칸 170 × 60·"내 아이템" 20.
- UI 17: 퍼즐 6·7·9 새 힌트 1은 2~3줄로 1280 × 720·1920 × 1080에서 잘리지 않음.
- 후보로 남김(문서 표): 퍼즐 맵이 큰 화면에서 작게 보임(아래 1/3 빔), "그래프 0 / 1"이 추천 수인데 최대처럼 읽힘(검사 두 곳이 문구를 비교), 퍼즐 편집기 14~18 글자(UI 5 남은 부분), 9-3 화면(UI 15), 멀티 세로 목록 ↑↓, 미리보기 위험물 모양, 1-5 카드가 문을 가림.
- 검사: parse_all·puzzle_difficulty·stage_curve_layout·`-Online puzzle`(캡처 모드 포함) PASS. 임시 캡처 스크립트는 지움.
- 리뷰(ge-reviewer): P3 2건(체크리스트 좌표 설명, 생성기 머리말) 고침.

## 2026-10-20 — R3-6 싱글 모험 수리·다이얼 장치: 큰 식 + 미니 그래프 (UI 수정 목록 1) (Claude, 자동 진행 R3)

- 사용자 결정(2026-10-20, 설계 세션 전달): 장치 위 큰 식 글자 + 작은 미니 그래프 + 조작 중 맵에 바뀔 그래프 점선 미리보기(점선은 원래 있음). 수리·다이얼 먼저, 다른 장치(접선·넓이·미적분 등)는 사용자 확인 뒤.
- 다이얼·수리 장치 위에 카드(320 × 150): 24pt "y = …"(바뀌는 함수·계수 색) + 0 ~ x_max 미니 그래프(y ±4, 범위를 벗어나거나 tan처럼 뛰는 곳에서 선을 나눔). 적용·조작(누르는 동안 미리보기 값)·취소·깃발 복원 때 갱신. 그림만(`single_adventure_stage.gd`), 멀티 모험 다이얼·수리는 그대로.
- 검사: static_check·parse_all, `single_adventure --only=devices·r2·world1-5` PASS(ge-qa), 리뷰 수정 뒤 devices·r2 PASS, SCRIPT ERROR 0. 창 모드 캡처(1-5 구역 1 수리 장치 tan).
- 리뷰(ge-reviewer): P3 4건 — 3건 고침(미니 그래프 불연속 세로선, 카드가 상자·몸 앞에 그려짐, 긴 식 잘림 → 폭 320), 1건 안 고침(1-5 구역 1에서 카드가 문 가운데를 덮음 — 문이 열리면 투명, 사용자 플레이로 판단).
- 미룸: UI 15(9-3 문지기 화면 다듬기) — 개편 뒤 9-3 캡처가 없고 멀티 캡처 모드(창, 고정 FPS 아님)가 8-2 문·운반 속도 검사에서 타이밍 실패로 9-3까지 가지 못함(같은 검사 헤드리스는 PASS). 사용자 플레이 화면을 받은 뒤 다듬기.

## 2026-10-20 — R3-5 퍼즐 공중 위험물: 스테이지마다 다른 모양 · 긴 기둥은 길이 방향 (UI 수정 목록 18) (Claude, 자동 진행 R3)

- 바닥에 붙지 않은 퍼즐 위험물(문 기둥·차단막)의 그림을 스테이지 번호 % 3으로: 전기 차단막(3·6·9·12·15)·레이저(1·4·7·10·13·16)·가시 기둥(2·5·8·11·14). 세로로 선 것은 길이 방향으로 그림 — 전기 줄이 기둥 따라 흐르고 좌우로 흔들림(UI 18). 레이저 빛은 충돌 폭 전체, 가시 기둥은 움직이지 않아 다시 그리지 않음. 충돌·판정은 그대로(그림만, `stage_13_entity_visual.gd`).
- 검사: static_check·parse_all·puzzle_difficulty·world_visual·blink_hazard·current_fix `--phase=7`·stage_preview_grid·`-Online puzzle` PASS(ge-qa), 리뷰 수정 뒤 world_visual·blink_hazard·stage_preview_grid PASS, SCRIPT ERROR 0. 창 모드 캡처(퍼즐 5 가시 기둥·7 레이저·9 전기).
- 리뷰(ge-reviewer): P3 4건 — 3건 고침(조금만 긴 게이트도 길이 방향, 레이저 빛 폭, 가시 기둥 다시 그리기 멈춤), 1건 안 고침(스테이지 선택 미리보기는 하나의 단순한 모양 유지, 주석만 고침).
- 남은 UI 5: 퍼즐 편집기 쪽 14~18 크기 글자 여러 곳(상태·도메인 오류·예시·도움말 등)은 범위가 넓어 R3 남은 일로.
- 사용자 확인: 레이저·가시 기둥이 위험물로 바로 읽히는지.

## 2026-10-20 — R3-4 멀티 접속 화면 정리 (UI 수정 목록 13) (Claude, 자동 진행 R3)

- 같은 내용 반복 제거: 방 만들기 카드·상태 칩의 IP 문구 삭제(주소는 아래 주소 줄에만), 로그에서 "방을 열었어요"(상태 칩과 중복)·"호스트 종료"·"연결 취소/해제"(내가 닫은 경우) 줄과 같은 줄 연속 반복 제거, 방을 새로 열거나 들어갈 때 이전 로그 비움(방이 끝난 이유 — 연결 실패·호스트가 닫음 — 는 남김).
- 모드별 표시: 참가하기 = "친구(호스트)의 IP" 입력칸만, 방 만들기 = 내 IP(로컬) + 복사(방을 열기 전에도) — 인터넷(공인) 줄은 방을 연 뒤 확인, 그 전엔 "방을 만들면 다른 곳(인터넷) 주소도 확인해요."
- 함께 고침: 대기실 칸 안에 숨겨 둔 기록용 글자가 폭 1px에 줄바꿈이 켜져 세로 600px 넘게 늘어나 있던 것(화면엔 안 보임, 대기실 검사가 1900 × 960에서 밖으로 나간다고 실패) → 줄바꿈 끔.
- 전송·패킷·Host 판정 변경 없음 → 두 PC 확인 불필요.
- 검사: static_check·parse_all·online_lobby(화면 모드)·online_name_input·`-Online puzzle`·`-Online adventure -Only w1` PASS, SCRIPT ERROR 0. 임시 창 모드 스크립트로 방 만들기 대기·참가하기 대기·방 연 뒤·닫은 뒤를 1280 × 720 · 1920 × 1080 캡처.
- 리뷰(ge-reviewer): P2 1건 고침(방이 끝날 때 로그를 비워 연결 실패 이유가 사라짐 → 방이 시작될 때 비움), P3 1건 같은 수정으로 처리(방 열기 전 오류 줄이 방 안에 남음), P3 2건 안 고침(이름 검사가 숨은 주소 칸에 포커스를 주는 테스트 약점, 주소 칸 편집 중 방 만들기를 누르면 포커스 없음 — 대기실은 마우스 전용이라 영향 작음).
- 검사 메모: 이 소작업 검사 중 메인이 다른 파일(R3-5)을 고쳐 멀티 검사가 그 parse 오류를 함께 찍음 → 고친 뒤 멀티 검사를 다시 돌려 SCRIPT ERROR 0 확인.

## 2026-10-20 — R3-3 모험 HUD: 키 안내 자동 접힘 · K 키 · F 안내 화면 안으로 (Claude, 자동 진행 R3)

- UI 수정 목록 16(사용자 결정 2026-10-20): 싱글·멀티 모험의 좌상단 키 안내 창은 구역 시작(멀티는 플레이 시작) 뒤 6초 펼쳤다가 작은 "K 키 안내" 탭으로 접힘. K(키 설정 "키 안내 펼치기 · 접기", 싱글·멀티 모험)로 펼치거나 접고, 고른 상태는 구역이 바뀌어도 유지. 접힌 탭은 몸 근처에서도 흐려지지 않음(UI 8). 펼친 창 마지막 줄 "K 키 안내 접기". 멀티는 로컬 표시만(네트워크 무관).
- UI 9: F 안내(싱글 상호작용·멀티 레버/장치/문 안내)가 카메라 화면 좌우 끝에서 잘리지 않게 글자를 화면 안으로 당김(`adventure_art.gd keep_in_view`).
- UI 5 일부: 모험 월드 안내 글자 18 → 20(F·G 안내, 발사대 방향, 끊긴 전선 복구). 퍼즐 대상 버튼(14)은 아직(퍼즐 화면, 다음에).
- 옛 키 설정 호환: 저장 파일에 새 키가 없고 K를 이미 다른 동작에 쓰면 비어 있는 글자(J, L, I …)로 정함(그 모드의 다른 키는 그대로).
- 검사: static_check·parse_all, `single_adventure` 전체(접힘·K 검사 추가)·`-Online adventure -Only w1·w3`·audio PASS(ge-qa), 리뷰 수정 뒤 `--only=menu`·audio·`-Only w1` PASS, SCRIPT ERROR 0. 창 모드 임시 캡처로 펼침·접힘 모양 확인.
- 리뷰(ge-reviewer): P3 3건 모두 고침(옛 저장의 K 충돌, 남은 18 크기 안내, 멀티 접힘 기준 시각). 수정 재리뷰는 생략(단순 수정, 검사로 확인).
- 사용자 확인: 6초가 적당한지, 접힌 탭 위치·크기.

## 2026-10-20 — R3-2 모험 선택 화면: 단계마다 배치를 다르게 (Claude, 자동 진행 R3)

- 사용자 결정(2026-10-20, 설계 세션 전달): 표시만이 아니라 배치 자체를 단계마다 다르게, 조작·신호·네트워크는 그대로.
  - 싱글 모험: 월드 = 기존 큰 카드(깃발·진행 막대), 스테이지 = 2열 한 줄짜리 칸 목록(이름 · 상태, 오른쪽 체크/자물쇠).
  - 멀티 모험: 월드 = 큰 카드 + 왼쪽 큰 그림(깃발, 잠기면 자물쇠), 스테이지 = 세로 한 줄짜리 칸 목록(스테이지 n · 구역 · 보스 · 상태).
  - 두 화면 모두 카드 위에 단계 칩 "1 월드 › 2 스테이지"(지금 단계 남색, 지난 단계 민트 + 체크).
- 검사: static_check·parse_all PASS, ge-qa `-Online adventure` 전체 PASS(양쪽 SCRIPT ERROR 0), `single_adventure` 전체는 스테이지 칸 이름 검사 1건 실패 → 이름을 원래 "(월드1) 1 - 1"로 되돌림(전체 재실행은 R3-3 검사에 포함). 임시 스크립트로 두 단계 × 1280 × 720 · 1920 × 1080 캡처(겹침·잘림 없음).
- 리뷰(ge-reviewer): 단계 칩 1차 지적 없음. 배치 변경 P2 1건 고침(칸 이름), P3 1건 기록 — 멀티 스테이지 목록이 세로인데 ↑↓는 월드 전환·←→가 칸 이동(사용자 "조작 그대로", 싱글 2열도 ←→만).
- 사용자 확인: 새 배치의 읽기 쉬움, ↑↓/←→ 조작이 세로 목록과 어긋나 보이는지.

## 2026-10-20 — R3-1 설정 "화면": 창 크기 · 분류 탭 → 키 (Claude, 자동 진행 R3)

- 설정 > 화면에 "창 크기" 버튼 4개(1280 × 720 · 1600 × 900 · 1920 × 1080 · 전체 화면). 누르면 바로 바뀌고 `key_settings.cfg` [screen] window에 저장, 다음 실행 때 적용. 고르기 전에는 지금처럼 1900 × 960 그대로(사용자 결정 2026-10-20, 설계 세션 전달). 창 테두리까지 화면 작업 영역 안에 들어가게 가운데 배치. 검사 실행(`--script`)과 헤드리스는 저장값을 적용하지 않음.
- UI 수정 목록 19: 분류 탭에서 → = 그 페이지 첫 칸(음향 = 전체 음량, 화면 = 화면 흔들림, 단축키 = 지금 모드 탭).
- 검사: static_check·parse_all·audio(→ 키 두 경우 추가)·home·esc_navigation PASS, SCRIPT ERROR 0. 임시 창 모드 스크립트(지움)로 1600 × 900 → 전체 화면 → 1280 × 720 → 1920 × 1080 실제 적용·테두리가 화면 안·사용자 cfg 복원 확인, 설정 창 1280 × 720 · 1900 × 960 · 1920 × 1080 캡처.
- 리뷰(ge-reviewer): P2 2건 고침(제목 표시줄 높이 계산, 검사 실행에 저장값 적용), P3 2건 고침(손으로 고친 값 타입, 단축키 탭 → 가 지금 모드 탭으로), P3 1건 안 고침(OS에서 창을 끌어 크기를 바꾸면 버튼 불과 실제 창이 어긋남 — 드물고 표시만).
- 사용자 확인: 실제 모니터(작업 표시줄·배율)에서 각 크기, 16:9로 바꿀 때 화면 아래 여백(논리 1900 × 1069).

## 2026-10-20 — R2-5 싱글 퍼즐 6·7·9: 함수 꼴을 따라가는 문 벽 (Claude, 자동 진행 R2)

- 이름이 함수 꼴인데 예시 답이 상수·직선·포물선이던 스테이지를 그 꼴을 골라야 지나가는 문 벽으로(표: [docs/difficulty_r2.md](docs/difficulty_r2.md) "R2-5").
  - 6 절댓값과 제곱근: 그래프 최대 2 → **1**, 예시 답 꺾인 선 `0.35(x − 10.6) + 0.35|x − 10.6|`, 오르막 문 4개 + 시작 쪽 문 1개.
  - 7 삼각함수의 파동: 예시 답 코사인 물결 `0.5 − 1.5cos(0.6283x)`, 문 11개, 가운데 전환 발판 제거, 코인 5개를 물결 위로.
  - 9 지수와 가우시안: 같은 예시 답, 넉넉한 채움 벽 → 종 모양 문 6개.
  - 힌트 1·2 새로 씀(6·7), 9는 힌트 1 문구만. 새 스테이지는 추가하지 않음(저장 호환 그대로).
- 문 벽 계산 보강: 기둥 폭 + 몸 폭 구간의 경로 최저·최고 + 경사에서 몸이 뜨는 높이(처음 버전은 물리 경로 검사에서 기둥에 닿아 다시 계산).
- 검사: static_check·parse_all, puzzle_difficulty(6·7·9 문 벽 검사, 상수 조각 3·7·5), stage_pair_layout(6)·stage_curve_layout(7)·final_stage_reachability(9) 물리 경로, post_play_fix `--hints-only`, late_stage_cycle `--bypass-only`, stage_preview_grid PASS, SCRIPT ERROR 0(ge-qa + 메인). puzzle_difficulty의 6은 원래 있던 합류 위험물 구간(x 13.4~15.9)을 정적 몸 검사에서 뺌(물리 경로로 확인).
- 리뷰(ge-reviewer): 7·9 P3 2건 고침(안 쓰는 모양 리소스, 마지막 힌트에 예시 식 중복). 6 리뷰 P2 1건 고침(final_stage_reachability의 퍼즐 6 최대 그래프 기대값 2 → 1 — 6 변경 뒤 이 검사를 안 돌렸던 것), P3 4건 고침(힌트 경로 점 색이 없는 그래프 B 색, 선반 위 코인 안내 추가, 검사 문구, 채움 벽 도구 fill.py에서 6·7·9 뺌). 문 벽 생성기는 `tools/stage_geometry/family_gates.py`(다시 돌려도 같은 결과 확인).
- 검사 메모: late_stage_cycle 끝의 `_finish_respawn` 종료 시점 ERROR 줄을 known-failures 경고에 기록.
- 사용자 플레이 확인: 6·7·9 난이도, 6을 그래프 1개로 줄인 것, 새 힌트 길이(UI 목록 17).

## 2026-10-20 — R2-4 멀티 모험 뒤 구역: 같은 퍼즐 반복 줄이기 (Claude, 자동 진행 R2)

- `scripts/adventure_rules.gd` `_section_b` 데이터만(네트워크 메시지·필드 변경 없음 → 두 PC 확인 불필요). 표·예시 풀이: [docs/difficulty_r2.md](docs/difficulty_r2.md) "R2-4".
  - 1-1·2-2: 조건 없는 다리 위에 가시 띠(아치형 다리는 닿음).
  - 4-2: 전선 3개 → 2개(4·5칸 단자를 잇는 긴 전선, 편집자 저격) + 가시 그래프 구덩이.
  - 5-1: 판 문 3개 → 2개 + 다이얼 다리 `a·x/6`(1칸 높은 건너편, a = 1 또는 1.5; 2 이상은 끝 위 가시 띠).
  - 8-2: 공으로 바닥 전선 끊기 2번 → 1번 + 바람 연필로 3칸 턱(가시 지붕).
- 분석표 기준(뒤 구역 단위 반복 2번)으로 7-2·5-3·4-3은 한도 안이라 그대로.
- 검사: static_check·parse_all PASS, `-Online adventure -Only w1`(모든 확장 구역 양쪽 불러오기·깃발) PASS, 양쪽 로그 SCRIPT ERROR 0. 뒤 구역 실제 풀이는 검사하지 않음(사용자 플레이).
- 리뷰(ge-reviewer): P3 2건 — 5-1 끝 가시 띠가 a = 2에서 경계값 → 10px 내려 a = 2도 확실히 걸리게, 주석의 "1보다 작으면 점프"가 실제(띠 아래 점프는 가시)와 달라 주석·문서 고침.
- 사용자 플레이 확인: 바뀐 다섯 뒤 구역의 풀이·난이도(두 사람).

## 2026-10-20 — R2-3 싱글 모험 월드 1 맵: 새 장치 적용 · 범위 다리 빼기 (Claude, 자동 진행 R2)

- 표·예시 풀이: [docs/difficulty_r2.md](docs/difficulty_r2.md) "R2-3". 사용자 결정(device_review 2026-10-20)대로 월드 1에서 미분·적분 장치와 범위 다리를 뺐다(코드는 개발자 스테이지용으로 남음).
  - 1-1 구역 3: 마지막 오르막 위 천장(조건 없는 다리 반복 줄이기).
  - 1-3 구역 3: 범위 다리 → 가시 다리(가시 한 덩어리 뛰기).
  - 1-5 구역 1: 다이얼 골짜기 `(x − a)²/32 − 0.5` + 극값 스위치 + 상자 문(a = 4로 골짜기를 스위치에 → 상자를 두고 통과), 이어서 수리 다리. 구역 3: 접선 다리(언덕, x₀ 3~3.75만: 왼쪽은 가시 띠, 오른쪽은 턱 아래) → 넓이 승강기(`0.5x`, [0, 6]은 천장 가시) → 출구. 바람은 뺌.
  - 1-6 구역 1: 단순 다리 → 접선 다리(2칸 높은 건너편, 가시 띠).
- 함께 고침: 싱글 모험 함정이 공중 가시 띠도 바닥 구덩이처럼(바닥까지 이어진 기둥 + 위로 향한 가시) 그리던 것 → 공중 띠는 아래로 향한 가시만(멀티 모험과 같음, 기존 바닥 함정은 그대로).
- 검사: static_check·parse_all PASS, `single_adventure --only=world1-3·5·6` PASS(경로를 새 배치에 맞춤), ge-qa 전체 `single_adventure`(19단계) PASS, `.err` SCRIPT ERROR 0. 창 모드 캡처(임시 스크립트, 지움)로 공중 가시·접선 곡선·넓이 그림·승강기 위치 확인.
- 리뷰(ge-reviewer): P2 1건(공중 가시 그림) 고침, P3 2건 고침(1-5 구역 3 첫 깃발이 언덕 속 → 언덕 앞 바닥으로, 1-5 구역 1 상자 복귀 자리가 문과 겹침 → `object_spawns`로 출발 바닥 x 500). 재리뷰 P3 1건(복귀 자리가 깃발에 너무 가까움)도 같은 수정으로 처리, 재리뷰 한도로 종료.
- 1-5·1-6 언덕은 처음 설계에서 끝 경사가 45°·53°라 걸어 오르지 못했음 → 37°·39°로 다시 계산(검사로 발견).
- 사용자 플레이 확인: 새 장치가 처음 보는 사람에게 이해되는지(접선 x₀ 고르기, 넓이 구간), 1-5·1-6 난이도.

## 2026-10-20 — R2-2 싱글 모험 새 장치 3종: 접선 다리·넓이 승강기·극값 스위치 (Claude, 자동 진행 R2)

- 사용자 결정(docs/device_review.md 2026-10-20) 반영: 미분 장치 → 접선 다리, 적분 장치 + 범위 손잡이 → 넓이 승강기, 새 극값 스위치(압력판 방식). 규칙·데이터 키는 [docs/difficulty_r2.md](docs/difficulty_r2.md) "구현 결과".
  - 접선 다리: 곡선 위에 서서 F(누르는 동안 점선 미리보기·x₀·기울기 표시) → 떼면 x₀부터 정한 끝까지 단단한 다리, F + ↓ 지우기. 다리 위가 아니라 곡선 위에서만. 깃발 복원은 깃발 때 다리.
  - 넓이 승강기: 그림 곡선 + 기존 범위 손잡이로 구간 → 칠한 넓이와 "넓이 n → 승강기 n칸". 몸·상자가 올라서면 넓이만큼 오르고 내리면 내려옴(실제 AnimatableBody2D 발판). 깃발 복원 때 바닥으로.
  - 극값 스위치: 다이얼(또는 편집점) 그래프의 정해진 x에 붙은 판. 그 점 기울기 < 0.01일 때만 준비(노랑), 몸·분신·상자·공이 올라서면 켜짐(초록) → 문 "needs".
- 기존 미분·적분 장치·범위 편집점 코드는 지우지 않음(개발자 스테이지·검사). 월드 1 맵 적용은 R2-3.
- 개발자 스테이지 구역 9(index 8, 마지막 구역은 10으로 밀림)에 세 장치 시험 구역.
- 네트워크 무관(싱글).
- 검사: static_check·parse_all PASS, 새 `single_adventure --only=r2`(극값: a = 0 닫힘·a = 3.5 준비 안 됨·a = 4 상자로 열림 / 접선: 미리보기·다리·F + ↓·깃발 복원 / 넓이: [0, 4] = 4, 4칸 오르고 내려옴) PASS, `.err` SCRIPT ERROR 0. 창 모드 캡처로 글자 위치 확인(접선·넓이 수식은 곡선 위로 띄움). ge-qa 전체 `single_adventure`: 메뉴 검사의 개발자 구역 수 9 → 10만 실패(기대값 갱신) — 전체 재실행은 R2-3과 함께.
- 리뷰(ge-reviewer): P3 5건 모두 고침(극값 판정 0.06 → 0.01: 다이얼 한 칸 옆은 안 켜짐, 곡선 위 F 순서를 안내와 같게 레버 → 접선 → 상자, 다리를 만들 수 없는 점에서는 기존 다리 유지, 다리 위가 아닌 곡선 위에서만, 고른 구간 곡선 진하게). 수정 재리뷰는 R2-3 절에.
- 검사 메모: 창 모드에서 화면 크기를 바꾼 직후 검사의 F 누름이 한 번 빠짐(검사 쪽 현상, 캡처를 흐름 끝으로).


## 2026-10-20 — R1-4 UI 회귀 검사 기대값 갱신 (Claude, 자동 진행 R1)

- UI 전면 개편(2026-10-17)·분류형 설정 창(S1) 뒤 고치지 않았던 검사 기대값을 현재 화면에 맞춤(게임 코드 변경 없음, 테스트만).
  - `post_play_fix`: 일시정지 창은 공용 창 테마(`window_theme()`), 고른 스테이지 카드는 굵은 선택 테두리(SelectedStage, 잠긴 카드라 회색).
  - `tutorial`: 홈 버튼 "튜토리얼 · 그래프 연습", YellowButton.
  - `home`: 홈은 공용 UI 테마(`ui_style.theme()`).
  - `audio`: 설정 창은 분류 탭에 포커스로 열림 → 음향 탭을 눌러 음량 칸으로(나머지 음량·음소거·저장 검사는 그대로). 일시정지 설정을 닫으면 설정 버튼으로 포커스가 돌아옴(2026-10-18 일시정지 키 조작).
  - `online_lobby`: 대기실 칸은 처음부터 보이고 비어 있음. **이 검사는 이름 없이 방 만들기가 실패해 `_screen` 중간에 SCRIPT ERROR로 멈춘 채 PASS를 찍고 있었음** → 이름을 넣고, 준비는 클릭으로(대기실은 마우스 전용), 나가면 준비 버튼이 꺼짐.
- 결과(메인 직접 실행): home·audio·tutorial·post_play_fix·online_lobby(화면 모드) PASS, 각 `.err`의 SCRIPT ERROR 0. known-failures에서 다섯 줄을 지움. UI 수정 목록 12 완료.
- 리뷰(ge-reviewer): P3 4건 — 3건 고침(대기실 준비 버튼이 켜져 있는지 먼저 확인, 잠긴 카드 회색 테두리 확인, 음향 칸을 키보드로 가는 길 검사: ↓로 음향 탭 → Enter → Tab 2번에 전체 음량), 1건은 이미 처리(known-failures). 키보드 길 검사 중 발견: 분류 탭에서 →는 음량 칸으로 가지 않음(키 안내는 "← → 값 조절") → UI 수정 목록 19(R3).
- 미검증: online_lobby의 `--host`/`--client` 두 프로세스 경로(전용 실행기 없음, 이번에 바꾸지 않음).

## 2026-10-20 — R1-2 함수 오류 전체 검사 · 멀티 퍼즐 위험물 P2 2건 (Claude, 자동 진행 R1)

- 점검: scripts/ 전체(약 3.2만 줄)를 5묶음(멀티 모험 본체 / 싱글 모험 / 싱글 퍼즐 핵심 / 온라인·멀티 퍼즐 / 메뉴·설정·튜토리얼·모험 공용)으로 나눠 ge-reviewer(Opus) 5개가 읽기만으로 봄(잘못된 호출·null·도달 못 하는 분기·저장 호환·시그널). **P1 0건, P2 2건(모두 멀티 퍼즐), P3 25건**(CURRENT_PLAN "R5 후보"). 정적 읽기라 실행으로 확인한 것은 아래 고친 2건뿐.
- 고침 P2-1: 멀티 퍼즐 5의 회전 위험물이 닿아도 죽지 않았음 — `coop_stage._apply_world`가 `gameplay_enabled` 변수만 바꿔 충돌 모양(처음 꺼짐)이 한 번도 켜지지 않음. 이제 `set_gameplay_enabled()`를 불러 PLAY에서 켜짐(블링크는 일시정지·클리어 동안 모양도 꺼짐, 판정 결과는 같음).
- 고침 P2-2: 공동 R·ESC "편집으로"·클리어 "다시 하기"로 EDIT에 돌아가도 움직이는 위험물(4~6)이 멈춘 자리에서 이어 움직였음 — EDIT 화면이 될 때 위험물을 시작 상태로(AGENTS R 규칙). Host·Client 모두 시계 0에서 다시 시작하고 PLAY 중에는 기존 `hazard_time` 동기 그대로.
- 함께: R1-3 재리뷰 P3(아이템 창을 처음 열 때 높이가 덜 계산됨) → 창 최소 크기가 바뀌면 위치를 다시 계산.
- 네트워크 메시지·필드 변경 없음(판정은 기존 Host `hazard_contact`) → 두 PC 확인 불필요. 단, 회전 위험물이 이제 실제로 위험하므로 퍼즐 5 체감은 사용자 플레이 확인.
- 검사(ge-qa): static_check·parse_all·`-Online puzzle`(새 검사: 퍼즐 5 PLAY에서 회전 위험물 충돌 켜짐 — 기존 예시 경로는 그대로 통과)·`puzzle_difficulty` PASS. 리뷰(ge-reviewer): 지적 없음.
- 미검증: EDIT 복귀 후 위험물 초기화는 코드 추적으로만 확인(전용 검사 없음), 사람이 하는 퍼즐 5 난이도 변화.

## 2026-10-20 — R1-3 미룬 UI 수정 · 멀티 퍼즐 입장 페이드 ESC (Claude 구현, 자동 진행 R1)

- UI 수정 목록 2: 멀티 퍼즐 미분·적분·중력 창을 "함께 모은 코인" 칸 아래에서 엶(`_place_item_panels`, 열 때마다 계산). 대상 그래프가 많아 화면을 넘으면 그만큼 위로 올림(리뷰 P3 반영).
- 3: 순차 출현 위험물 "NEXT A" → "다음 A"(`blink_hazard.gd`, 싱글 퍼즐 16과 공용 — 글자만).
- 4: 마지막 스테이지 클리어 안내 — 멀티 퍼즐 6 "모든 스테이지 클리어! · 점수…", 멀티 모험 9 클리어 창 제목 "모든 스테이지 클리어!".
- 6: 멀티 모험 키 안내 역할 줄 "Ctrl + Q 단순 · W 전기( · R 바람)" — 월드 3은 탑이 없는 구역에도 나옴.
- 7: 싱글 모험 키 안내에서 미분·적분 줄을 분리("F 미분 · 적분 한 번 더 · F + ↓ 처음 식"), 조절 줄은 그 구역에 있는 장치 이름만(손잡이·다이얼·수리 (↑ ↓)).
- 10: 멀티 모험 보스 격파 뒤 "보스 격파 · 두 사람 모두 탈출구로 · 들어간 사람 n / 2"(기존 한 명 통과 안내와 같은 자리).
- 14: 편집 창 역할 칩 맨 앞에 큰 "지금: ○○ 그래프"(26pt, 역할 색) — 싱글·멀티 모험. 역할이 앞 선택으로 남는 규칙은 그대로.
- 기능 버그 2: 멀티 퍼즐 입장·다음 스테이지 페이드 중 ESC도 아무것도 안 함(멀티 모험과 같음, 멈춘 로드는 Host 시간 초과가 처리).
- 네트워크 메시지·타이밍 변경 없음 → 두 PC 확인 불필요.
- 검사(ge-qa): static_check·parse_all·`-Online puzzle`(새 검사: Host 입장 페이드 중 ESC → 대기실 없이 EDIT, 아이템 창이 코인 칸 아래)·`-Online adventure` 전체·`single_adventure` 전체 PASS. 리뷰 수정 뒤 static_check·parse_all·`-Online puzzle` 다시 PASS. 테스트 기대값: 역할 칩 개수(멀티 3, 싱글 5).
- 리뷰(ge-reviewer): P3 3건 — 2건 고침(창 아래 넘침, 월드 3 역할 문구), 1건 안 고침(보스 격파 뒤 보스 구역 편집점에서 역할 칩과 안내 줄이 겹칠 수 있음 — 드물고 둘 다 잠깐 보이는 표시). 재리뷰 P3 1건(처음 열 때 대상 버튼 정렬 전이라 창 최소 높이가 작게 나와 위치 제한이 덜 됨) → 다음 R1-2 commit에서 처리.
- 미검증(사용자 확인): 두 해상도에서 새 글자·배너 크기와 겹침, 멀티 퍼즐 6 대상 그래프 4개일 때 창 위치, 9-3 격파 뒤 안내.

## 2026-10-19 — 멀티 모험 페이드 중 ESC (Claude 구현, 하네스 흐름 시험)

- 원인: `online_transport_screen.gd` `_input`이 `stage_fade_out`·`stage_loading`·`edit_fade_in` 중 ESC에 `request_lobby_return()`을 부름(옛 Co-op 로딩 취소). 모험 스테이지는 `play`가 아니면 ESC를 넘겨서 여기에 걸림. 체크포인트 구역 전환 페이드도 같은 경로였음.
- 수정: `game_mode == "adventure"`이면 전환 단계 ESC는 먹기만 함. 멈춘 로드는 Host 전환 시간 초과(`_abort_stage`)가 그대로 처리. 멀티 퍼즐은 그대로(CURRENT_PLAN 후보).
- 네트워크 메시지·타이밍·authority 변경 없음 → 두 PC 확인 불필요.
- 검사(ge-qa): static_check·parse_all PASS, `-Online adventure -Only w1` PASS(새 검사: Host는 입장 fade_out 중, Client는 edit_fade_in 중 ESC → 대기실 없이 1-1 진입), `-Online adventure` 전체 PASS. 수정을 잠시 빼고 `-Only w1`을 돌리면 "1-1 loaded" 실패(검사가 버그를 잡음) 확인 후 복구.
- 리뷰(ge-reviewer): P3 1건(`stage_loading` 중 ESC는 검사 안 함) — 같은 분기이고 그 단계는 몇 프레임이라 검사가 흔들리기 쉬워 안 고침.
- 미검증: `stage_loading` 중 ESC, 구역 전환 페이드 중 ESC(같은 분기). 실제 키 입력 체감은 사용자 확인.

## 2026-10-19 — 오디오 에셋 (Claude 구현)

- BGM 6곡 추가(MintoDog CC0, 사용자 승인 후 OpenGameArt에서 받음): 튜토리얼 `tutorial`, 멀티 퍼즐 `coop_puzzle`, 싱글 모험·멀티 월드 1 `adventure_w1`, 월드 2 `adventure_w2`, 월드 3 `adventure_w3`, 보스 구역(3-3·6-3·9-3) `boss`. 메뉴·멀티 대기실·멀티 스테이지 선택은 `menu`, 싱글 퍼즐은 `gameplay` 그대로. 튜토리얼 연습 단계는 graph_editor `load_stage`에서 고른다(`_ready`의 gameplay 요청 제거, 곡이 다시 시작되지 않음). 출처·해시는 assets/audio/README.md·licenses/.
- 효과음 33개 직접 생성(`tools/audio/generate_sfx.py`, numpy 8비트 계열 WAV → `assets/audio/sfx/gen/`). 기존 Kenney 소리 8개는 그대로. `GameAudio.SOUNDS`에 이름·음량 등록, `adventure_track(world, boss)` 추가. 키로 메뉴 포커스를 옮기면 `ui_move`(GameAudio `gui_focus_changed`, 코드로 준 포커스는 무음). 일시정지 중에는 메뉴 소리와 아이템 결과(미분·적분·중력)만.
- 연결: 멀티 모험 — 레버·압력판·문·전기 탑은 양쪽이 받는 상태값의 변화로(구역 생성·사망 복원 직후 0.4초 무음), 깃발·분신 생성·화살 막음·폭탄 발사(클라이언트는 장전 값 변화)·클리어·사망/부활·보스 피격/격파/분노·플레이어 피격·레이저·전자기파를 양쪽에서. 싱글 모험 — 같은 장치 + 사망/부활(전에 없었음)·대포·과녁·연결 문·분신·미분/적분·다이얼/수리·편집 창 열기/확정/취소. 멀티 퍼즐 — 코인·탈출·클리어·사망·아이템 획득/적용·중력(시도 번호가 바뀐 복원은 무음)·준비. 멀티 대기실 — 상대 접속/끊김.
- 네트워크 메시지·타이밍 변경 없음(소리는 기존 상태 적용 위치에서만) → 두 PC 확인 불필요. 트리에서 빠지는 구역에 늦게 온 신호는 소리를 내지 않음(`_sound`).
- 검사(버그성만): 새 tests/audio_assets_validation.gd(41개 소리·8곡 로드·loop·월드/보스 곡) PASS. `--audio-log`(GameAudio, 테스트용 출력)로 실제 요청 확인: online_adventure 전체·-only w1·w3 Host·Client PASS(양쪽 같은 장치 소리), online_puzzle PASS, single_adventure PASS(1회 F 안내 실패 → 재실행 2회 PASS, 타이밍 흔들림), esc_navigation PASS. audio_validation은 기대값 item_apply → integral만 고침; 설정 창 9건 실패와 tutorial(노란 이름)·home(테마) 실패는 HEAD에서도 같음(UI 개편 뒤 검사 미갱신, 범위 밖).
- 사용자 확인: 소리 품질·음량 균형·곡 분위기·loop 이음새는 직접 청취. 맞지 않는 소리는 generate_sfx.py 함수나 SOUNDS 음량(dB)만 바꾸면 됨.
- Codex Review P2 반영(같은 날): 멀티 모험 `_cue_change`는 처음 보는 상태를 소리 없이 기록만 하고, 스폰 전(`_quiet_until = -1`)에는 장치 소리를 내지 않음(처음부터 켜진 전기 탑이 구역 로딩 중 power_on을 내던 문제). 또 BGM 8곡을 게임 시작 때 스레드로 미리 읽어 두고(`GameAudio.music_streams`) 구역 입장 때 디스크를 읽지 않음(동기 로드 약 23ms → 0.1ms 이하).
- 검사(수정 후): audio_assets·single_adventure·run_online_puzzle -Headless PASS. run_online_adventure -Headless 전체 5회 중 4회 PASS, 1회는 첫 검사 "Both start at the zone spawn"(스폰 직후 정확한 좌표 확인) 실패 후 Client가 따라 실패. HEAD는 2회 모두 PASS라 제 변경과의 관련은 **미확정**(스폰 뒤 물리 틱 수에 민감한 검사로 보임). Codex Review에서 2~3회 반복 확인 필요.

## 2026-10-19 — 멀티 퍼즐 문 기둥 (Claude 구현)

- 멀티 퍼즐 1~6에 움직이지 않는 가시 기둥 문(`GateWall*`, 기존 `coop_hazard` 세로 배치) 스테이지마다 1~2개. 두 사람 예시 길마다 틈(길 아래 0.3칸~위 1.4칸), 격자 안에서만 그림, 시작·출구·코인·아이템·움직이는 가시와 겹치지 않게. 3·6은 P1 길만(가시 천장 아래 P2 쪽은 그대로), 4는 x 5.9(두 사람)·12.3(P2), 5는 아이템 쓰기 전 두 길이 지나는 x 14.
- 네트워크 코드 변경 없음(정적 위험물은 두 PC가 같은 씬 데이터, 닿음 판정은 기존 Host). 힌트 문구 그대로.
- 검사: puzzle_difficulty에 멀티 검사 추가(예시 길 — 아이템 전·후 — 이 정적 가시에 막히지 않음, 기둥이 격자 안) PASS, run_online_puzzle(localhost 두 인스턴스) Host·Client PASS. 실제 플레이는 사용자 확인.

## 2026-10-19 — 싱글 퍼즐 난이도 조절 5·11·13~16 (Claude 구현)

설계 [docs/puzzle_difficulty_plan.md](docs/puzzle_difficulty_plan.md). 멀티 퍼즐은 그대로(사용자 결정).
- 좁은 문(위험물 기둥 사이 틈) 벽을 촘촘히 배치하고 중간 발판·긴 천장을 줄여 `y = 상수` 하나로 깨던 길을 막음. 기둥은 기존 `hazard.tscn`을 늘려 씀(공중이라 차단막 그림).
- 5: 앞 0.05x² 문 3 → 안전 발판에서 d/dx → 0.1x 문 4. 11: 앞 상수 0.5 문 3 → 안전 발판에서 ∫, C = -3 → 0.5x - 3 문 4. 13·14: 아래 곡선 문 4 + 천장 쪽 뒤집힌 문 3, 천장을 착지용·출구용으로 나눔(13 권장 그래프 1 → 2). 15: 아래·천장 틈이 함께 있는 겹문 5 + 아래 전용 문 2, 가운데 발판을 3.6 높이로 올리고 왼쪽 중간 발판 제거. 16: 겹문 2 + 아래 전용 1 + 귀환 길 문 2, 왼쪽·위 대기 발판 제거.
- 힌트 1·2·4 새로 작성, 5·11은 hint_path_points 지정. 13 그림 스크립트는 모든 위험물·발판에 그림을 붙임.
- 검사: 새 `tests/puzzle_difficulty_validation.gd`(예시 답이 모든 벽을 지남 + 상수 하나는 막힘) PASS. 옛 배치 경로 재생 검사 stage_14/15/16_validation 삭제, final_stage_reachability의 13 경로 제거·13 권장 수 2, post_play 5 예시 답 기대값 갱신. world_visual(13 기준값 다시 저장)·stage_preview_grid·current_fix PASS, post_play는 기존 UI 목록 12번 2건만 실패.
- 사용자 플레이 확인 전. 생성 스크립트(Python)는 Claude scratchpad에만 있음.
- 후속(같은 날 사용자 피드백): 문 기둥이 맵 밖(HUD 위)까지 그려지던 것 → 그래프 격자 범위 안으로 자름. 나머지 싱글 1~4·6~10·12에 쉬운 채움 벽(`FillWall*`, 기존 예시 답 둘레를 위 3.6·아래 1.8칸 넉넉히 비움, 코인·풀이 그대로). 스테이지 선택 화면 ←→↑↓로 카드 이동(잠긴 스테이지는 Enter 불가). 퍼즐 편집 창(EDIT, 수식 창 닫힘)에서 ←↑ / →↓로 이전·다음 그래프 선택, 키 안내에 "← → 그래프 고르기".
- 주의: .tscn에 `#` 줄을 넣으면 바로 위 노드 속성이 깨짐(6스테이지 MergeHazard 판정 오류로 확인 후 제거).
- Codex Review P2 반영(같은 날): stage_minor_layout의 5·11 경로를 새 배치로 갱신(5: 0.05x² → 안전 발판 d/dx, 11: 0.5 → 안전 발판 ∫ C=-3, 둘 다 코인 전부 PASS; 옛 "아이템 없이 클리어"는 "아이템 없이는 출구 불가"로). 경로 작성 중 찾은 배치 버그 수정: 5 세로 위험물 최고점이 안전 발판 높이와 겹침·안전 발판에서 내려가면 다음 문에 닿음(뒤쪽 문 12.4·14.5·16.6·18.7로, 위험물 범위 아래로, Coin3~5 이동), 13·14 출구를 덮던 좌우 위험물을 세로로, 16 위쪽 예시 곡선이 출구 발판을 뚫던 것(곡선을 발판 아래로). 15·16은 사용자가 플레이한 배치 유지(가운데 발판 옆 문은 보이는 장애물로 인정).
- 검증 범위 변경(사용자 2026-10-19, AGENTS "검증 대상"): 자동 검사·리뷰는 버그성 문제(힌트 예시 답이 막힘, 장애물 표시 이상, 키 오류, 모험 장치 동작)와 코드 오류만. 14~16 실제 클리어 경로 검사는 만들지 않음. puzzle_difficulty에 예시 답의 발판 관통·위험물 격자 밖 그리기·옛 저장(13/14/15 스테이지) 확장 검사 추가, 상수 조각 수는 참고 출력만.
- 검사: puzzle_difficulty·stage_minor_layout·world_visual(기준값 재저장)·stage_preview_grid·current_fix PASS, post_play 기존 2건만 실패.
- Codex 재리뷰 후속: tests/current_fix_validation.gd 스테이지 선택 기대값을 방향키 규칙에 맞춤(→ 입력 후 selected_stage_index 0→1, Enter 진입 [1]→[2], GUI 포커스 없음·Space 미진입 검사는 유지). current_fix --phase=3 PASS, git diff --check PASS. 앞서 적은 current_fix PASS는 기본 실행(phase 1)만 확인한 결과였음.
- 검사(후속): puzzle_difficulty(채움 벽이 예시 답·점프 공간을 막지 않음, 편집 창·스테이지 선택 방향키 포함)·stage_layout·stage_pair_layout·final_stage_reachability·stage_preview_grid·esc_navigation·current_fix·world_visual PASS. post_play는 방향키 기대값을 새 동작으로 갱신, 기존 UI 목록 12번 2건만 실패. tutorial은 기존 12번 1건만 실패.

## 2026-10-19 — Codex Review 지적 4건 수정

- 9-3 폭탄이 날아가는 중 공동 죽음이 나면 포물선 설정(감쇠·그래프 충돌 예외)이 남던 것 → 폭발과 초기화가 같은 해제 함수 사용.
- 싱글 바람에서 방향키로 빠질 때도 착지 전 재탑승 잠금(점프와 같음). 부활·구역 로드에서 잠금 초기화.
- 9-3 발사대는 번호 문으로만 장전(9-2의 직접 장전은 그대로).
- 싱글 검사 _jump_right가 해제된 Player를 기다리던 것 수정(구역 전환·클리어도 종료, 결과 검증).
- 검사 갱신: 진행도(9 클리어 저장값 10), 6-3 검사를 2026-10-18 규칙에 맞춤.
- 자동: 싱글 전체 PASS(오류 0), 온라인 전체 PASS(양쪽 오류 0), -Only w1 PASS.

## 2026-10-19 — 9-3 문지기 보스 개편 · 7-1 가시 벽 (Claude 구현)

- 7-1 뒤 구역(사용자 플레이 피드백): 연결 문으로 올라간 떠 있는 턱 오른쪽에 가시 벽(높은 벽 + 왼쪽 면 가시). 턱에서 뛰어내려 다리 없이 건너지던 길을 막음.
- 9-3(사용자 지시, 세부는 사용자 부재 중 Claude 판단):
  - 발사대 3개는 벽에 고정: 왼쪽 y=5, 오른쪽 y=8, 왼쪽 y=11(바닥 기준 칸). 방향 고정(Shift 회전 없음). 수평으로 나가 중력(300 px/s²)으로 떨어지는 포물선.
  - 점선 궤적이 늘 보이고, 보스가 그 위에 오면 밝아지며 소리(3-3과 같은 방식). 키 1·2·3 발사, 발사대마다 재장전 4초.
  - 바닥의 번호 문 3개(폭탄 → 발사대 1·2·3): 폭탄을 놓거나 던져 문에 닿으면 그 발사대에 장전. 플레이어는 그냥 지나감. 옛 연결 문 S·턱 L1~L3은 없앰.
  - 새 그래프 요소 반사판: 바닥 연필(9-3/edit/0, x 380~980)로 그린 그래프에 폭탄이 닿으면 기울기대로 한 번 튕김(점선도 튕긴 뒤까지). 그래프는 발판이기도 함.
  - 폭탄 3개(터지면 1.5초 뒤 제자리), 던져 맞히기 유지. 낮은 지붕 3개(550, 폭탄을 머리 위로 든 채 지나갈 수 있는 높이) + 발판 2개(470) + 꼭대기(375): 화살 피하기·올라가기.
- 자동: `-Only w3` PASS(점선 3개·중력으로 떨어짐·반사판 튕김·번호 문 장전·고정 발사대·Client 점선, 오류 0). 화면 캡처는 아래 확인. 보스전 체감 난이도·반사판 쓸모는 사용자 플레이로.
- UI 수정 목록 15번에 9-3 화면 다듬기 추가.

## 2026-10-18 — 난이도 D4 멀티 월드 3 (Claude 구현)

- 7-1~9-2에 뒤 구역(x 2800~5600)과 두 사람 깃발 추가(목표 7 → 4, 8 → 8, 9 → 9, 9-3 보스 그대로). 설계·풀이 예: docs/adventure_difficulty_plan.md "멀티 월드 3".
- 사용자 결정(기본안): 8-3·9-1 뒤 구역에 분신 장치 1개 더(다른 장치를 누르면 내 분신이 그쪽으로 옮겨 감), 9-2 발사대 1·3을 뒤 구역으로 옮김(앞 구역은 2), 깃발 부활 때 폭탄도 깃발 때 위치로.
- 병합 키 추가: portals, boxes, balls, bombs, bomb_launchers(같은 번호는 뒤 구역이 가져감), bomb_targets, clone_devices.
- 자동: `-Only w1`(월드 1~3 확장 구역 불러오기, 오류 0) PASS, `-Only w3` PASS. 뒤 구역 풀이는 미확인(사용자 플레이). 분신 옮기기(Client가 멀리 옮긴 분신을 새로 그림)는 네트워크 표시 동작이라 두 PC 확인 목록에 추가.

## 2026-10-18 — 6-3 전기 보스 규칙 조정 · 절연 덮개 (Claude 구현)

- 사용자 피드백(6-3 플레이):
  - 공격 탑이 하나라도 켜지면 보호막이 꺼지고 그 탑으로 쏠 수 있음(이전: 두 개 이상). 탑 1까지 전기가 오면 1번 공격 가능.
  - 보스 구슬은 공격이 시작될 때 보스에서 가장 가까운 살아 있는 전선을 노림(이전: 늘 전원 → 탑 1부터).
  - 쏜 전자기파는 퍼지는 도중 전선이 끊겨도 보스에 맞음(쏜 순간에 결정).
- 절연 덮개(사용자 선택): 전선이 멀쩡할 때 그 전선의 탑 밑(수리 자리)에서 F를 한 번 누르면 덮개 3초(손 떼도 유지, 사용자 수정) → 그동안 떨어진 구슬은 전선을 끊지 못함. 끝나면 4초 재충전. 덮개 중인 전선은 하늘색(4fc3ff)으로, 전기 흐르는 움직임은 그대로. Host가 판정(F 누르는 순간), 보스 상태 "cover"·"cover_ready"로 양쪽 표시(탑 밑 글자: 덮개 남은 시간·재충전·"F 누르기"). 키 안내에 한 줄 추가.
- 확인: 문법 검사만(사용자가 직접 테스트). 보스 상태 메시지 필드 추가 → 두 PC 확인 대상.

## 2026-10-18 — 난이도 조절 D3 멀티 월드 2 · 6-2 고장 연습 · 6-3 다시 시작 (Claude 구현)

- 4-1~5-3·6-1에 뒤 구역 + 깃발(목표 4스테이지 4, 5스테이지 7, 6-1은 8). 예시 답은 docs/adventure_difficulty_plan.md "구현 결과 D3".
- 6-2: 첫 전선이 처음 확정될 때 한 번 끊김(싸움 없는 보스 상태에 broken), 전원 탑 밑 F 연타로 복구, 안내 "탑 고장 · 전선 끊김 · F 연타 복구". 앞 구역만 보는 기존 검사에서는 끔.
- 6-3: 보스전 죽음 뒤 선택 창에 "다시 시작"만(전기 보스). 3-3은 그대로.
- 확인: `-Only w1` PASS(월드 1·2 확장 구역 모두 양쪽 로드, 오류 0). 6-2 연습·6-3·뒤 구역 풀이는 사용자 플레이.

## 2026-10-18 — 난이도 조절 D2 멀티 월드 1 · 멀티 깃발 (Claude 구현)

- 사용자 결정: 3-2 그대로, 멀티 난이도 한 단계씩 올림(1스테이지 4·2스테이지 6·3스테이지 7, 다른 월드도 +1). 깃발은 두 사람 모두 닿아야, 부활 때 그래프 유지·상자/공/레버는 깃발 때 상태로, 월드 1 요소만.
- 1-1~2-3·3-1에 뒤 구역(x 2800~5600)과 깃발 추가. 깃발은 새 네트워크 동작(구역 메시지 "flag") → 두 PC 확인 대상. 내용·예시 답은 docs/adventure_difficulty_plan.md "구현 결과 D2".
- 수정: Client가 깃발 없는 구역 메시지(flag -1)를 버리던 검사 실수(_whole_number는 음수 불가) → 직접 범위 검사. `-Only w3` 다시 PASS(7스테이지 클리어가 Client에 도착).
- 검사: `-Only w1` PASS. 기존 B4~B6 검사는 앞 구역만 보도록(`RULES.set_section_a_only`), 뒤 구역의 실제 풀이는 사용자 플레이로 확인.

## 2026-10-18 — 바람 그래프 조작 규칙 (Claude 구현)

- 사용자 피드백: 바람을 타는 중 방향키나 점프를 누르면(물건을 들고 있어도, F는 조작 아님) 바로 바람에서 빠져 그대로 떨어짐(점프 힘 없음). 빠진 뒤에는 바닥에 닿기 전까지 바람에 다시 잡히지 않음.
- 싱글: `single_adventure_stage.gd` `_step_ride`·`_try_wind`(`_wind_locked`). 멀티: `coop_player.gd` 공용 계산(`wind_lock` 몸 상태, 기본값이면 스냅샷에서 생략)·`adventure_stage.gd` `try_board`. 검사 single_adventure_validation에 점프 경우 추가.
- 검증: 문법 검사만(사용자가 직접 테스트). 멀티는 몸 상태 필드 추가 → 두 PC 확인 대상.

## 2026-10-18 — 난이도 조절 D1 싱글 모험 월드 1 (Claude 구현)

- 사용자 결정: 모험(싱글→멀티) 난이도 올리기, 월드 첫 스테이지 3/10, 상호작용을 곳곳에, 보스 그대로, 멀티는 소단계마다 구역 2개 + 깃발. 설계표 docs/adventure_difficulty_plan.md(사용자 확인 후 구현).
- `scripts/single_adventure_rules.gd` 1-1~1-6 다시 배치(구역 수 그대로): 1-1 3 · 1-2 4 · 1-3 4 · 1-4 5 · 1-5 5 · 1-6 6 목표. 내용은 설계 문서 "구현 결과".
- `tests/single_adventure_validation.gd` 월드 1 풀이를 새 배치에 맞춤(가시 틈 점프, 추가 다리, R 방어, 상자·공 운반, 두 번째 과녁 조준 등).
- 검증: `-- --only=world1-1`~`6` 각각 PASS, 전체 single_adventure_validation PASS. 화면·체감 난이도는 사용자 직접 플레이로 확정 필요.
- 알게 된 점: 전선(Ctrl+W)을 그린 뒤 역할이 유지되어 다음 다리도 전선이 됨 → 일반(Ctrl+Q)으로 바꿔야 함(UI 수정 목록 14번: 현재 역할을 더 잘 보이게).

## 2026-10-18 — QA-1 Codex Review 지적 수정 (Claude)

- [P1] UPnP: 포트를 열기 전에 기존 UDP 7777 매핑을 지우던 것 제거. 이번 실행이 만든 매핑만 방 종료 때 지움(수동 규칙·다른 PC 매핑 보존).
- [P2] UPnP: 요청 세대 번호로 해제된 요청의 늦은 결과를 버리고 release()가 busy를 정리. 검사 실행 판별에 `-s` 추가.
- [P2] 멀티 퍼즐 내 아이템 칸: PLAY 밖에서 일반 []를 Array[String]에 넣던 실행 오류 수정(온라인 퍼즐 검사 로그 0건).
- [P2] 키 설정 버전 2 이전: 옛 기본 A S D F를 1 2 3 4로 옮길 때 그 칸만 겹침을 보고, 겹치면 그 칸을 그대로 둠(사용자 지정 키를 기본값으로 되돌리지 않음).
- [P3] 옛 주석 갱신(싱글 공·클리어 창). 싱글 모험의 쓰이지 않던 공 끌기 코드(`grabbed`·`_release_ball`) 제거, 분신 교체 때 든 공은 공 규칙으로 내려놓음.
- 검증: 문법 검사, run_online_puzzle PASS(실행 오류 0), single_adventure_validation PASS.

## 2026-10-18 — 대기실 로컬·공인 IP와 UPnP (Claude 구현)

- 사용자 요청: 방을 열면 대기실 왼쪽에 "같은 공유기 (로컬)" IP와 "다른 곳 (인터넷)" 공인 IP를 보여 주고, 각각 복사 버튼(복사 후 "복사됨").
- `scripts/upnp_helper.gd`(새): 스레드에서 Godot UPNP로 공유기 탐색(2.5초) → 공인 IP 조회 → UDP 7777 포트 자동 열기. 방을 닫으면 포트를 돌려줌(앱 종료 때도).
- 예외(빨간 안내 + "다시 확인" 버튼): 공유기가 UPnP에 답하지 않음(꺼짐·미지원), 인터넷 공유기 없음, 공인 IP를 안 알려 줌, 통신사 공유 IP(사설·100.64/10 — 공인 IP 복사 막음), 포트 자동 열기 실패(공유기에서 UDP 7777 직접 열기 안내). 성공은 초록 안내.
- 검사 실행(--test-port·--script)에서는 공유기를 건드리지 않음. 제목 아래 문구 "같은 공유기 또는 인터넷의 친구와 둘이서".
- 확인: 문법 검사, 이 PC 네트워크에서 UPnP 탐색·공인 IP 조회 성공(포트 열기는 미실행 — 사용자 직접 확인), 대기실 캡처(성공·UPnP 없음·포트 실패 상태). online_lobby_validation의 "Lobby hidden before Host/Join" 실패는 이번 변경 전부터 있음(원본 파일로 같은 결과, UI 개편 영향 → UI 수정 목록).
- 두 PC(다른 네트워크) 확인 필요: 공인 IP로 실제 접속.
- 공인 IP 가리기(사용자 2026-10-18): 평소 "121.175.***.***", "보기/숨기기" 버튼, 복사는 가린 채로도 실제 IP. 방을 닫으면 다시 가림. 수동 7777 규칙이 있으면 회색 안내("자동 열기는 건너뜀, 오류 아님")와 공인 IP 복사 유지. 사용자 공유기에서 수동 규칙을 지우자 UPnP 자동 열기 성공(사용자 확인). 확인: 창 캡처·복사 내용 검사.
- 사용자 확인(2026-10-18): KT 공유기에서 공인 IP 표시는 됐으나 포트 자동 열기 실패. 공유기에 7777 수동 규칙이 두 개(172.30.1.70 UDP, 172.30.1.52 ALL) 있어 UPnP 매핑이 충돌한 것으로 추정 — 실패 이유를 나눠 안내(충돌: "이미 규칙이 있음, 이 PC(로컬 IP)를 가리키는지 확인, 다른 PC 규칙은 지우기" / 그 밖: 공유기 응답 번호와 이 PC 주소). 멀티플레이 화면 UI 문제(중복 문구·칸 맞추기·모드별 표시)는 UI 수정 목록 13번.

## 2026-10-18 — QA-1 사용자 확인 피드백 (Claude 구현)

- 키 설정: 고정 키(Enter·Tab·각 모드 FIXED)는 입력 대기 중 눌러도 받지 않고 "고정이라 쓸 수 없음" 안내(Enter로 고른 뒤 Enter가 들어가던 문제).
- 메뉴 키보드 조작: 싱글 퍼즐 일시정지(↑ ↓ Enter, 열면 계속하기에 포커스)·클리어 창(← → Enter, 기본 다음 스테이지)·튜토리얼 일시정지(↑ ↓ Enter). 예전 "퍼즐 버튼은 마우스 전용"(B9a) 결정을 사용자 요청으로 바꿈. 도움말 키는 수식칸에서도 H는 동작하고, 수식 글자로 바꾼 경우만 입력 우선.
- 9-3: 연결 문 S의 현재 짝 표시가 UI-5 이후 자식 순서가 바뀌어 갱신되지 않던 것 수정(이름 "DoorLabel"로 찾음). "연결 문 S → L2 (3초)", 연결된 문은 밝게·"← S", 나머지는 흐리게, 바뀌기 1초 전 깜빡임.
- 멀티 퍼즐: 화면 아래 가운데 "내 아이템" 칸(번호·그림·이름·개수, 클릭으로 사용) — 내 화면에만, 상대 아이템 목록은 숨김.
- 입력창 커서 처리: 사라진 입력창에 대한 지연 호출 오류 수정(인스턴스 id로).
- UI 수정 목록을 CURRENT_PLAN "UI 수정 목록"에 저장(사용자 요청 장치 함수 표시 포함).
- 검증: -Only w3 PASS, run_online_puzzle PASS(창 캡처로 아이템 칸 확인), post_play_fix_validation·tutorial_validation은 이번 변경 부분 PASS(남은 실패 3건은 UI 개편의 색·테마 기대 — UI 회귀 보류 중).

## 2026-10-18 — 전체 점검 수정 QA-1 · 규칙 문서 · 싱글·멀티 동기화 (Claude 구현)

사용자 제보 목록 + Codex 전체 조사(docs/codex_full_game_audit_2026-10-18.md)를 대조해 수정. 순서는 사용자 결정(버그 → 규칙 → 동기화 → 멀티 퍼즐 장애물).

- 버그:
  - 멀티 모험 9·멀티 퍼즐 6(마지막 스테이지) 클리어 표시: 진행 저장을 STAGE_COUNT + 1까지 허용(`adventure_progress`·`puzzle_progress`, transport 수신 범위). 예전 클리어 기록은 복구되지 않음(다시 깨면 표시).
  - 9-1: 벽 밑 바닥 이음, 바닥 위 가시는 구덩이 바탕 없이 그림(y 650 이상만 구덩이).
  - 8-3: 분신 장치 1개(검사 `_w33_*` 갱신).
  - 개발자 9-3 바로 이동(메뉴·`can_dev_jump` 둘 다).
  - 바람·자동이동 벽 뚫기(싱글·멀티): 다음 위치의 몸 중심(8×8)이 지형·차단막·다른 그래프 안이면 그 자리에서 멈춰 기다림(점프로 내림, 사용자 결정). 모서리 스침은 통과(1-4 바람 길).
  - 입력창: 포커스 때 커서가 맨 앞(0)이면 맨 뒤로(`KeyBindings._watch_text_box`; 함수 버튼이 괄호 안에 둔 커서는 그대로). 멀티 퍼즐 적분 창은 열리면 C칸에 바로 입력.
  - 키 안내(F 들기 등·편집점 안내): z 20 + 테두리로 플레이어 앞에.
  - 싱글 퍼즐 아이템 키 1 2 3 4(키 설정 파일 버전 2: 예전 기본 A S D F 저장값만 1 2 3 4로 옮김).
- 규칙 문서 `docs/rules/`(README·items·interactions·maps·physics·keys·multiplayer) 새로 작성.
- 동기화(사용자 결정: 합쳐도 위험이 작으면 코드 합치기):
  - 싱글 모험 공 = 멀티 방식(머리 위 들기·내려놓기·던지기·걸어서 차기·가벼운 물성).
  - 상자·공·타기·바람·연결 문·분신 수치 28개를 `scripts/object_rules.gd` 한 곳으로(두 모드가 참조).
  - 화살(사용자 결정, 싱글 규칙으로): 멀티에서도 상자·공·든 상자가 화살을 막고, 분신이 맞으면 공동 죽음(Host 판정, Client는 막힘 메시지로 화살 지움).
  - 차단막(사용자 결정): 닫힐 때 안의 분신·상자·공을 가까운 쪽 밖으로 밀어냄(싱글·멀티).
  - 멀티 퍼즐 앞뒤 공 이동 등 Codex 지적 주석(발사대별 재장전) 정리.
- 멀티 퍼즐 움직이는 장애물(사용자 결정: 4~6 기존 스테이지):
  - 왕복(`coop_hazard`), 회전(`coop_orbit_hazard` 새), 순차 출현(`coop_blink_hazard` 새)이 시도 시작 후 시간으로 위치를 정하고, Host가 스냅샷 P1 상태에 `hazard_time`을 실어 Client가 맞춤(Codex A01: 기존 6스테이지 왕복도 같이).
  - 배치 초안: 4 왕복 가시(160~380, y 300), 5 회전(중심 620,360 반지름 60), 6 순차 출현(600·800·1000, y 100). 난이도 조절 때 확정.
- 검증(바뀐 것만): `-Only w3` PASS, `single_adventure_validation` PASS(공·1-4 바람 갱신), `run_online_puzzle` PASS(6 클리어 저장값 7로 검사 갱신), `fix_validation`·`current_fix_validation` PASS(아이템 키 1~4).
  - 동시에 두 온라인 검사를 돌리면 포트가 겹쳐 실패함 — 하나씩.
- 두 PC 확인 대상(네트워크 동작 변경): 멀티 퍼즐 `hazard_time`, 멀티 화살 물체·분신 판정 메시지, 탈것 벽 규칙(예측 공용 계산). 사용자 일정에 맞춰 묶어서.
- 남은 것: Codex A06(AGENTS.md의 coop_graph_rules "안 씀" 설명이 현재와 다름 — 공용 규칙 문서라 보고만), 멀티 퍼즐 장애물 위치 확정, 사용자 직접 확인.

## 2026-10-17 — Codex Review [A] UI-0~UI-4 · [B] 중단점 범위 지적 수정 (Claude)

- [A]
  - key_settings 한 열 최대 8행(멀티 모험 15키가 화면 안에 들어오게).
  - single_adventure_select·tutorial의 전체 화면 CenterContainer를 MOUSE_FILTER_IGNORE(뒤로 버튼 클릭).
- [B]
  - 메뉴·편집 중 F 유지 판정에 든 공 포함(adventure_stage, 메뉴 열면 공이 떨어지던 것).
  - 저장 시 입력 대기 표시 갱신.
- facing 수정은 Codex 확인 완료.
- 검증: 문법 검사만(남은 한도 부족). -Only w3는 Codex 실행에서 localhost 접속 시간 초과로 미도달, 재실행 필요.
- CURRENT_PLAN 중단점 절은 Codex 재확인 후 삭제.

## UI/UX 세션이 건드린 게임 쪽 코드 — 플레이 작업 세션 참고 (2026-10-18 정리, 계속 갱신)

UI/UX 세션(UI-0~UI-7, UX-1~)은 그림·화면만 바꾸는 것이 원칙이지만, 아래는 게임 스크립트 안에서 바뀐 곳이다. 판정·충돌·네트워크 스냅샷·Host/Client 로직은 바꾸지 않았다. 플레이 기능을 고칠 때 이 목록을 먼저 본다.

- **몸 그림** `scripts/coop_player.gd` `_ready`: `visual`(Polygon2D)에 `PixelBody`(`scripts/pixel_body.gd`, 대기·걷기·공중 애니메이션) 자식을 붙이고 `visual.self_modulate.a = 0`. 몸 색을 바꾸려면 `visual.color` 대신 그림 쪽을 봐야 함. 싱글 모험·멀티 모험·멀티 퍼즐 공통. `pixel_body.gd`는 물리 틱마다 그려진 위치 변화로 동작을 고름(입력·속도 변수는 읽지 않음).
- **모험 장치 그림** `scripts/adventure_stage.gd`·`single_adventure_stage.gd`: 장치 만드는 함수(`_add_lever`·`_add_plate`·`_add_gate`·`_add_tower`·`_add_cannon`·`_add_launcher`·`_add_launcher_pad`·`_add_box`·`_add_ball`·`_draw_bomb`·`_add_door`·`_add_portal`·`_add_flag`·`_add_clone_device`·`_device_area`·`_spawn_arrow`·`_add_spears`·`_add_trap`·`_add_solid`·`_new_shield`·`make_boss`)에서 **옛 그림 노드는 숨긴 채 남기고**(상태 코드가 참조) 도트 그림을 자식으로 더함. 공용 도우미 `scripts/adventure_art.gd`. 새 장치를 만들 때도 이 도우미를 쓰면 모양이 맞음.
- **상태 표시 코드에 그림 갱신 한 줄씩 추가**: 레버(`_set_lever`·`_apply_devices` → `ART.set_lever`), 압력판(눌림 색·멀티는 3px 내려감), 차단막(멀티: 열림 표시를 `color` 알파 → `modulate` 알파로), 전기 탑(링 색 바꾸는 곳 → `ART.set_powered`), 깃발(싱글: 활성 깃발 그림 색), 대포 포신·발사대 포신(테두리 선이 포신을 따라감).
- **멀티 모험 전선 불꽃** `adventure_stage.gd` `_crackle_wires`(`_process`에서 0.06초마다, 그래프 자식 "Sparks"), `_apply_role`에서 역할이 바뀌면 "Sparks" 제거.
- **멀티 모험 일시정지 버튼** `_build_hud`: ESC 메뉴와 같은 조건(플레이 중, 편집·대포 창·설정 창·쓰러짐 아닐 때). ESC 조건을 바꾸면 이 버튼 조건도 같이 바꿀 것.
- **싱글 모험 키 안내** `single_adventure_stage.gd` `_refresh_key_guide`: 구역에 있는 장치 키만 보여 줌. **F(interact)나 다른 키를 쓰는 장치를 새로 넣으면 이 함수에 줄을 추가**해야 안내에 나옴(멀티 모험은 `_build_key_guide`가 원래 구역별).
- **메뉴 버튼 순서**: 싱글 모험 메뉴에 버튼을 넣거나 순서를 바꾸면 `tests/single_adventure_validation.gd`의 메뉴 이동 검사가 영향을 받음(지금은 버튼 글자로 찾음, commit 01f5e25).
- **멀티 퍼즐** `coop_exit.gd`·`coop_hazard.gd`(`_draw`가 도트 문·가시 타일), `coop_math_item.gd`(`_draw` 도트 아이템 + `_process`에서 다시 그림, 둥둥 뜸 — Area 위치는 그대로), `coop_stage.gd` `_layout_world`(규칙·힌트 줄이 길면 맵 표시 영역 위쪽을 내림, 그림 영역만), `_stage_theme`.
- **미리보기** `stage_map_preview.gd` `_draw_entity`(싱글 퍼즐 선택), `coop_stage_preview.gd`(멀티 퍼즐 선택) — 도트 그림으로 그림만.
- **대기실** `online_transport_screen.gd` `_plain`: 전송 코드의 메시지는 그대로, 화면 표시만 쉬운 말로. `online_transport.gd`는 안 건드림.
- **멀티 모험 선택** `adventure_stage_select.gd`: 스테이지 카드 화면에 월드 탭(기존 `world_requested` 신호와 `select_world` 사용, 새 네트워크 메시지 없음). ↑↓ 월드 전환은 T1-B(2026-10-20)에서 빼고 스테이지 이동으로.
- **키 안내 흐려짐** `adventure_stage.gd`·`single_adventure_stage.gd` `_process` 첫 줄 `ART.fade_guide(...)`: 몸이 안내 근처면 흐려짐(UX-4).

## 2026-10-18 — UX-4 마무리 점검 (Claude, Codex Review 전)

- 범위(사용자 "다음 UX 작업"): 모든 화면을 1280×720·1900×960으로 다시 찍어 겹침·잘림·포커스를 봄(34화면 × 2). UI 회귀 테스트는 이전 결정대로 안 돌림.
- 결과: 두 크기 모두 잘림·겹침 없음. 찾은 문제 1건 — 싱글·멀티 모험 왼쪽 위 키 안내 상자가 그 자리의 월드 물체를 가림(9-3 연결 문 L1·발사대 등).
- 수정: 몸(싱글은 플레이어·분신, 멀티는 두 플레이어)이 화면에서 키 안내 근처(상자 + 70px)에 오면 안내가 흐려지고(0.15), 벗어나면 돌아옴(`adventure_art.gd` `fade_guide`, 두 스테이지의 `_process` 첫 줄). 그림만.
- 확인(바뀐 부분만): 싱글 1-1에서 몸을 안내 아래로 옮겨 0.82 → 0.15 → 0.82 확인, 두 스크립트 불러오기 확인, `git diff --check`. 멀티 화면 실제 확인은 안 함(같은 함수).
- 남은 것(UX-2, 사용자 플레이 필요): 실제 키 입력 감각, 참가자 화면, 멀티 퍼즐 실행 중 HUD·아이템 창.

## 2026-10-18 — UX-3 선택 화면 정리 (Claude 구현, Codex Review 전)

- 사용자 선택: UX-3. 기존 흐름(월드 카드 → Enter → 스테이지 카드 → ESC)은 그대로 두고 더하기만 함 — 멀티 테스트가 그 흐름을 검사하기 때문.
- 멀티 모험 선택(`adventure_stage_select.gd`): 스테이지 카드 화면 위에 월드 탭(현재 월드 = 남색, 잠긴 월드 = 비활성 "(잠김)", 다 깬 월드 = "✓"). 탭 클릭이나 ↑↓로 바로 다른 열린 월드로(호스트만, 그 월드 첫 스테이지 선택 — 기존 `select_world` 규칙). 월드 카드 화면에서는 ↑↓ 무시(이전과 같음). 키 안내도 화면에 맞게 바뀜(월드 카드: ← → 고르기 / 스테이지 카드: ↑↓ 월드 · ← → 스테이지 · Esc 월드 카드).
- 멀티 퍼즐 선택(`coop_stage_select.gd`): 가운데 카드 양옆에 앞·뒤 스테이지 미니 카드(번호 + 이름, 누르면 옆 화살표와 같음, 화살표가 막히면 같이 막힘). 이름은 스테이지 장면에서 한 번 읽어 저장. 선택 영역 폭을 넓힘.
- 튜토리얼 카드 이름: "연습 1~12" → "기본 1~10"(함수 종류) · "응용 1~2"(평행이동 · x 범위).
- 검증(바뀐 부분만): 멀티 두 인스턴스 1번(월드 3 탭 → ↑ → 월드 2·스테이지 4 선택 확인, 퍼즐 3 미니 카드), 튜토리얼 캡처, `git diff --check`. 멀티 전체 테스트는 안 돌림(기존 흐름을 바꾸지 않아 영향 없다고 판단 — 미검증으로 기록).

## 2026-10-17 — UX-1 불편한 곳 조정 (Claude 판단, 사용자 위임, Codex Review 전)

- 사용자 지시("불편해 보이는 곳 UX 조정"). 입력 규칙·화면 흐름은 그대로, 보이는 것과 마우스 편의만. 판정·네트워크 변경 없음. commit/push 없음.
- 싱글 모험 키 안내: 13줄 고정 → 그 구역에 있는 장치 키만(이동·점프·메뉴는 항상, 편집점·그래프 역할·잡기/레버·손잡이/다이얼/수리·중력·대포·분신·방어·깃발로는 해당 장치가 있을 때만), "ESC 메뉴 · 휠 확대" 한 줄로. 구역을 불러올 때마다 다시 만듦(`_refresh_key_guide`). 멀티 모험은 원래 구역별이라 그대로.
- 멀티 대기실: "방 만들기" 카드에 내 IP(공유기 안 주소: 192.168·10·172.16~31), 방을 연 뒤 상태 줄에 "친구는 ○○ 로 참가해요". 기록 줄은 쉬운 말로 바꿔 보여 줌(예: "호스트: UDP 7777 / 참가자 대기" → "방을 열었어요. 친구를 기다리는 중이에요.", 응답 시간은 "연결 좋아요 · 응답 N ms") — 전송 코드의 메시지 자체는 그대로, 화면만 바꿈.
- 멀티 모험: 오른쪽 위 일시정지 버튼(ESC와 같은 조건 — 플레이 중, 편집·대포 창·쓰러짐·설정 창이 아닐 때). 개발자 모드 칩은 버튼 왼쪽으로.
- 싱글 퍼즐: 키 안내 상자를 맵 왼쪽 위 → 오른쪽 상태 창 바로 아래로(맵의 축 숫자를 가리지 않음, 줄바꿈), 상단 코인 칩에 도트 코인 아이콘.
- 검증: 싱글 퍼즐 편집·실행, 싱글 모험 9구역, 멀티 두 인스턴스(대기실·모드·선택·퍼즐·모험) 캡처 — 오류 없음. `git diff --check` PASS.
- 남은 UX 후보(흐름 변경이라 미적용): 멀티 모험 선택 월드 탭, 멀티 퍼즐 선택 양옆 미니 카드, 튜토리얼 카드 "기본/응용" 이름.
- 테스트(`tests/single_adventure_validation.gd`): 지금·HEAD(9a351ba)·UI 개편 전(d28976d) 세 곳에서 돌려 비교함. **UI 개편 전부터 있던 실패 32건**(걷기·점프·상자·손잡이·전선 등 몸 이동이 0 px인 항목, `start_stage` 호출 오류 등)은 이번 작업과 무관. UI 개편이 더한 실패 1건 "Single mode window: 퍼즐 모드 · 모험 모드 · 뒤로"는 홈 모드 카드가 버튼 글자를 지운 탓이라, 글자를 남기고 투명하게 그리도록 고침(`home.gd`, headless로 글자·순서 확인). UX-1 자체로 생긴 실패는 없음. 32건의 원인 조사는 후보(이 작업 범위 밖). → **해결(같은 날)**: 원인은 테스트 한 곳(메뉴 ↓ 두 번 가정, 5cbbca5에서 "설정" 버튼이 끼어 낡음)에서 시작된 연쇄 실패였음. Codex가 테스트를 고쳐 commit `01f5e25`, 18/18 PASS. Claude가 UX-1 포함 작업본으로 다시 돌려 PASS 확인.
- Codex Review 반영(UX-1): 대포 안내에 F 발사·G 함수 추가, 분신 장치 F(만들기)·연결 문 F 줄 추가, 내 IP는 사설 주소가 여럿이면 "내 IP 후보 a / b"로 모두 표시하고 하나로 단정하지 않음.

## 2026-10-17 — UI-7 애니메이션: 보스·캐릭터·상호작용 장치 (Claude 구현, Codex Review 전)

- 사용자 지시: 애니메이션 효과로 보스·장치(상호작용되는 것)·캐릭터를 표현, 정적인 요소는 그대로. 그림만 — 충돌·판정·위치·네트워크·입력 변경 없음. commit/push 없음.
- 보스(3-3 마왕·6-3 발전기·9-3 문지기, `make_boss`): 둥근 몸·두 고리 → 4프레임 도트 애니메이션(어두운 몸 + 보라 테두리 + 돌며 민트/보라로 바뀌는 8개 불꽃). 눈·눈동자(경고 때 빨개짐)·번쩍임·원근 크기·흔들림은 그대로(`boss` 노드에 걸려 있어 그림에도 적용). 옛 고리 Line2D는 숨긴 채 유지.
- 캐릭터(`coop_player.gd` → 새 `scripts/pixel_body.gd`): 대기(가끔 눈 깜빡임)·걷기 2프레임·공중 1프레임, 이동 방향으로 좌우 뒤집기. 그려진 몸이 프레임마다 움직인 거리로 고르므로 내 몸·상대(보간)·분신 모두 같음. 중력 방향이 바뀌어도 몸 기준으로 판단. 싱글 모험·멀티 모험·멀티 퍼즐 공통.
- 장치: 전기 탑 꼭대기 = 전원 들어오면 불꽃 2프레임(끄면 멈춤), 레버 = 켜고 끌 때 눌렸다 튀어나오는 짧은 움직임, 분신 장치 부스 = 빛 띠가 올라가는 3프레임, 폭탄 = 심지 불꽃 2프레임, 멀티 압력판 = 눌리면 3px 내려감, 멀티 퍼즐 아이템 = 위아래 2px씩 둥둥.
- 새 도트 프레임 19장(`make_maps.py` E·F절): boss_0~3, p1/p2_blink·walk_0·walk_1·air, tower_on_0~1, clone_booth_0~2, bomb_0~1. 미리보기 시트 칸을 가장 큰 아이콘(32) 기준으로 넓힘.
- 검증: 싱글 캡처(레버 튀어나옴, 부스 프레임 차이), headless로 캐릭터 상태 전환 확인(대기→걷기 왼쪽 뒤집힘→공중→대기), 멀티 두 인스턴스 보스 3구역 캡처 — 오류 없음. `git diff --check` PASS. 게임 테스트 미실행.
- 미확인: 실제 키 입력으로 걸을 때의 모습(자동 입력이 몸을 움직이지 못해 위치를 직접 옮겨 확인), 탑 불꽃이 켜지는 순간, 멀티에서 상대 몸 애니메이션.
- 추가(같은 날, 사용자 지시): ① 멀티 모험 전선 지지직 — 싱글처럼 0.06초마다 전기 들어온 조각 위에 짧은 지그재그 불꽃(`adventure_stage.gd` `_crackle_wires`, 그래프 자식 "Sparks", 그림만). 4-3 고정 전선에서 확인. ② 멀티 모드 창 순서 = 퍼즐 모드 → 모험 모드(대기실 안내 글도 같은 순서). ③ 싱글 퍼즐 선택 미리보기(`stage_map_preview.gd`) = 코인·플레이어·출구·아이템·움직이는 위험물·가시 타일·세로 가시 벽을 도트 그림으로(멀티 미리보기는 코인·출구만 플레이어 색 그림으로 덮어씀). 캡처: 스테이지 16·10·5.
- 알려진 모양 문제: 4-3처럼 꼭대기가 바닥에 가까운 낮은 탑은 받침과 꼭대기 그림이 겹쳐 보임(판정 무관).
- Codex Review 반영(2건): ① `pixel_body.gd` — 동작 판정을 물리 틱마다 속도(px/s)로 하고, 새 동작은 3틱 유지돼야 바뀜(고주사율 화면에서 걷기가 대기로 계속 되돌아가던 문제). ② `adventure_stage.gd` `_apply_role` — 전기 그래프를 다른 역할로 바꾸면 남아 있던 불꽃 노드를 지움. 확인: headless 상태 전환(대기→걷기 왼쪽→공중→대기), `git diff --check` PASS. 고주사율 실제 화면·`-Only w3` 재실행은 안 함.

## 2026-10-17 — UI-6 맵 요소 아이콘 전체 · 노드 연결 (Claude 구현, Codex Review 전)

- 사용자 지시: 멀티 퍼즐 선택 미리보기를 우리 디자인으로, 멀티 분신 장치를 싱글 모험 모양으로, 게임 요소 전부 아이콘(길이가 변하는 전기 탑도), 방패는 선 모양으로 디자인, 아이콘 먼저 만들고 노드 연결. 그림 노드만 변경 — 충돌·판정·위치·네트워크 변경 없음. commit/push 없음.
- 새 도트 그림 18개(`make_maps.py` D절 + door_portal): coin_p1·coin_p2(멀티 코인과 같은 계산), arrow, spear(쓰지 않음, 창은 테두리만), tower_top·tower_mid·tower_base, gate_tile, plate_tile, cannon_stand, cannon_barrel, launcher_pad, target(쓰지 않음, 과녁은 테두리만), dial, repair, clone_button, clone_booth.
- 길이가 변하는 물체: `adventure_art.gd`의 `patch()`(NinePatchRect, 가장자리 유지 + 가운데 타일)로 차단막·압력판, `tower()`(받침·꼭대기 + 가운데 격자 타일)로 전기 탑. 3배 픽셀.
- 연결: 차단막·압력판(눌리면 색이 바뀜)·전기 탑·다이얼·수리 장치·대포(받침·포신, 포신은 회전 그대로)·폭탄 발사대 받침·날아가는 화살·분신 장치(싱글·멀티 같은 모양, 싱글 빛은 상자 안으로)·과녁 테두리·창 머리 테두리·발사대 포신 남색 테두리. 방패 = 남색 테두리 뒤에 민트(싱글)·플레이어 색(멀티) 띠, 끝은 각지게.
- 멀티 퍼즐: 선택 미리보기(`coop_stage_preview.gd`) = 코인 coin_p1/p2·출구 door_p1/p2·아이템·가시 타일·세로 가시 벽은 빨간 막대 + 남색 테두리, 게임 안 출구(`coop_exit.gd`) = 도트 문, 가시(`coop_hazard.gd`) = 가시 타일, 아이템(`coop_math_item.gd`) = 도트 아이템. 멀티 코인은 그대로.
- 검증: 싱글 개발자 스테이지 9구역, 멀티 두 인스턴스(퍼즐 4 선택·편집, 모험 1-2~8-2 12구역) 캡처 — 오류 없음. `git diff --check` PASS. 게임 테스트 미실행.
- 미확인: 방패가 실제로 켜진 화면(캡처에서 띄우지 못함), 폭탄 발사대 조준 회전, 3-2 대포 회전 중 모습.
- 그대로 둔 것: 보스·성·발전기(연출이 그림에 걸려 있음), 싱글 퍼즐 선택 미리보기(멀티만 요청), 편집점 연필 종류별 그림.

## 2026-10-17 — UI-5 모험 맵 그림 1차 (Claude 구현, Codex Review 전)

- 사용자 지시("모험의 벽·장애물·대포·장치도 바꾸자"). 그림 노드만 변경, 충돌 모양·크기·판정·네트워크 변경 없음. commit/push 없음.
- 도트 그림 12개 추가(`tools/pixel_icons/make_maps.py` C절 → `assets/sprites/world/`): lever_on·lever_off·plate·box·ball·bomb·cannon·launcher·shield·tower·clone_device·gate.
- 새 `scripts/adventure_art.gd`(PNG Sprite2D 만들기, 바닥·벽에 밝은 윗띠 + 남색 테두리). 싱글(`single_adventure_stage.gd`)·멀티(`adventure_stage.gd`) 모두: 바닥·벽 테두리(보이지 않는 경계 벽 제외), 문·탈출구 = 도트 문, 레버 = 켬/끔 도트(옛 손잡이는 숨긴 채 상태 코드 유지), 상자·공 = 도트(옛 그림 숨김), 화살 발사대 = 도트.
- 검증: 싱글 개발자 스테이지 9구역 캡처, 멀티 localhost 두 인스턴스 캡처(9-1·9-3) — 스크립트 오류 없음. 게임 테스트 미실행.
- 2차(같은 날): 가시 = 남색 테두리(천장 가시도), 압력판 = 남색 테두리 + 회색 받침, 차단막 = 흰 바탕 빨간 줄무늬 + 남색 테두리(열리면 줄무늬까지 흐려짐 — 멀티의 열림 표시를 color 알파 → modulate 알파로 바꿈, 표시만), 대포 받침 나무색·포신 남색, 폭탄 = 도트, 싱글 깃발 = 도트(활성 깃발만 원래 색, 나머지 회색), **플레이어 = 도트 몸(`coop_player.gd`에 그림만 추가 — 싱글 모험·멀티 모험·멀티 퍼즐 공통, 판정 몸·네트워크 변경 없음)**. 캡처: 싱글 개발자 스테이지 9구역, 멀티 두 인스턴스(9-3). 오류 없음.
- 3차(같은 날): 연결 문 = 보라 도트 문(`door_portal` 새 그림, 나가는 방향 화살표는 그대로), 다이얼·수리 장치 = 남색 테두리. 싱글·멀티 캡처 오류 없음.
- 그대로 둔 것(판단): 보스·성·발전기는 번쩍임·흔들림·파동 연출이 노드 색과 모양에 걸려 있어 이번에는 바꾸지 않음. 전기 탑은 높이가 맵마다 달라 고정 그림 대신 지금의 남색 선 유지. 분신 장치·폭탄 발사대 받침은 이미 남색 틀이라 유지. 방패 호도 방향 판정을 보여 주는 선이라 유지. 만들어 둔 cannon·shield·tower·clone_device·plate·gate PNG는 아직 안 씀. 만들어 둔 cannon·shield·tower·clone_device·plate·gate PNG는 크기가 변하는 물체라 아직 안 씀.

## 2026-10-17 — UI 전면 개편 UI-3·UI-4 (Claude 구현, Codex Review 전)

**튜토리얼·싱글 모험·멀티(접속·모드·선택·퍼즐·모험) 화면을 UI-0~UI-2와 같은 모양으로 바꿨다. 그림·UI 노드만 변경 — 충돌·판정·위치·네트워크 스냅샷·Host/Client 로직·Player Physics·Graph Collision 변경 없음. commit/push 없음.** 이로써 S1~S17 시안 적용 완료(UI-0~UI-4 모두 Codex Review 전).

- 공용(`scripts/ui_style.gd` 추가): `header()`(왼쪽 위 뒤로 아이콘 버튼 + 제목 + 보조 줄), `bottom_hints()`, `window_title()`(아이콘 + 제목), `icon_button()`, `set_chip_text()`, `flat_check()`(CheckButton을 글자 + 도트 스위치만). `add_button_icon()`이 아직 트리 밖인 버튼에는 공용 Theme 값을 쓰도록 고침(트리 밖에서 기본 Theme 모양을 복사하던 문제).
- UI-3: `tutorial.gd`(S9 머리줄, 큰 가운데 카드 + 양옆 축소 카드, 카드마다 함수 모양 미리보기 그림, 상태 칩 클리어/시작 전, 화살표 버튼, 위치 점, 코랄 시작, 키 안내, 메뉴 = 일시정지 창 모양), `tutorial_free_graph.gd`(글자 20 이상, 함수 표 줄바꿈), `single_adventure_select.gd`(S10 월드 카드 = 깃발/잠금 아이콘·진행 막대·"모두 클리어", 스테이지 카드 체크/잠금 아이콘, 개발자 모드 오른쪽 아래), `single_adventure_stage.gd`(S11a 왼쪽 위 남색 칩(스테이지·구역 / 깃발 아이콘 + 깃발 수), 오른쪽 위 일시정지 버튼(메뉴·Backspace 창·편집·클리어 중에는 무시), 키 안내 상자 글자 20, 편집 배너 = 코랄 칩 + 연필, 역할 칩, 메뉴·Backspace 창·클리어 창·대포 창 새 모양), `adventure_edit_window.gd`(S11b 흰 키 버튼, 확정 코랄 — 싱글·멀티 모험 공용).
- UI-4: `online_transport_screen.gd`(S12 머리줄 뒤로, 왼쪽 "내 이름 / 방 만들기·참가하기 카드 / IP / 실행 버튼 / 상태 칩", 오른쪽 대기실 = 플레이어 색 아바타·이름·준비 칩 줄. 상태 줄에서 "UDP 7777" 같은 기술 용어를 뺌), `online_mode_select.gd`(S13 "무엇을 할까요?" + 모드 카드 2장 + "호스트가 골라요" 칩), `adventure_stage_select.gd`(S14 머리줄·"호스트만 고를 수 있어요" 칩·카드 새 모양·체크/잠금 아이콘, 제목 "멀티 모험 · 월드 N"), `coop_stage_select.gd`·`coop_stage_preview.gd`(S15 머리줄 뒤로 = 모드 선택으로, 흰 카드 + 노란 테두리, 화살표 아이콘 버튼, 코랄 편집 시작, 참가자 칩·키 안내 왼쪽 아래, 방 동작 오른쪽 아래), `coop_stage.gd`(S16 상단 바(Surface + 남색 아래 선, 규칙·힌트 줄이 길면 맵이 그만큼 아래로), 편집창 흰 키 버튼·민트 확정·코랄 시작, 그래프 탭 = 남색 선택, 플레이어 카드·실행 HUD·아이템 창·일시정지·확인 창 새 모양), `adventure_stage.gd`(S17 이름 칩·구역 칩·알림 칩, **보스 바 = 남색 바탕 + 흰 이름(밝은 맵에서 이름이 안 보이던 문제 해결)**, 키 안내·편집 배너·역할 칩·메뉴·클리어 창·보스 선택 창·대포 창 새 모양).
- 유지: 테스트가 읽는 노드 이름·변수·버튼 글자(예: 스테이지 카드 "(월드1) 1 - 1 … 클리어", `host_label`의 "호스트 · 준비 완료", 메뉴 버튼 글자, 9-3 등)와 포커스 순서. 대기실의 옛 글자 줄(`host_label`·`client_label`)은 숨긴 채 유지하고 새 줄이 같은 데이터를 보여 줌. 월드 카드·모드 카드의 버튼 글자는 남기되 투명, 카드 안 Label이 보여 줌.
- 검증: 바꾼 화면만 1280×720·1900×960 캡처(임시 스크립트, S9 단계·자유 그래프·메뉴 / S10 월드·스테이지 / S11 플레이·편집·메뉴·Backspace·클리어·대포), 멀티는 localhost 두 인스턴스 캡처 1번(S12 대기실·S13·S14 월드·스테이지·S15·S16 편집·확인·일시정지·S17 9-1·메뉴·9-3 보스·클리어). `git diff --check` PASS. **UI 회귀·게임 테스트는 돌리지 않음(사용자 결정).**
- 미검증: 접속 전(idle) 대기실 화면, 참가자(Client) 화면, 멀티 퍼즐 실행 중 HUD·아이템 창·클리어 버튼, 싱글 모험 보스 없는 다른 장치 창, 실제 키보드·마우스 조작. 기존 테스트 중 영향 가능: `tutorial_validation`(카드 크기·간격 변경, 선택 로직은 그대로), `online_lobby_validation`(대기실 레이아웃), `single_adventure_validation`·`online_adventure_validation`의 캡처·위치 가정.
- 남은 것 / UX 후보(입력·흐름 변경이라 미적용): 대기실 "내 IP" 표시, 대기실 기록 줄의 "호스트: UDP 7777"(online_transport.gd 메시지), 멀티 모험 화면의 일시정지 마우스 버튼(ESC 조건이 많아 미추가), 싱글·멀티 모험 키 안내를 그 구역 장치 키만·가로 한 줄로(S11a·S17 시안), 멀티 모험 선택의 월드 탭 + 스테이지 카드 한 화면(S14 시안, ↑↓ 월드 전환은 입력 변경), 멀티 퍼즐 선택의 양옆 미니 카드(S15), 튜토리얼 카드 "기본/응용" 분류 이름(지금은 "연습 N").

## 2026-10-17 — UI 전면 개편 UI-0~UI-2 (Claude 구현, Codex Review 전)

**홈·설정·싱글 퍼즐 화면을 "풍 유지, 모양 새로"(평면 + 남색 테두리 + 아래만 두꺼운 테두리, 노란 포커스 하나, 도트 아이콘)로 바꿨다. 그림·UI 노드만 변경 — 충돌·판정·위치·네트워크·Host/Client 로직 변경 없음. commit/push 없음.** 사용자 지시(디자인 판단은 Claude에 맡김, 만든 뒤 사용자가 캡처를 보고 수정 지시). Owner Claude, Review Codex. Batch 표는 CURRENT_PLAN "UI 전면 개편 Batch" 절.

- 규칙: 프로젝트 스킬 `.claude/skills/graph-escape-ui/SKILL.md`(팔레트·글자 크기(Godot 20 미만 금지)·버튼/패널 StyleBoxFlat 값·포커스·배치·아이콘 규칙, Godot 값 = Figma 1280×720 값 × 4/3). 시안: Figma `Graph Escape UI 시안`(S1~S17 + 1900×960 확인 3장, Starter 플랜이라 페이지 3개 제한).
- UI-0: `scripts/ui_style.gd`(공용 색·Theme·아이콘 TextureRect·키 안내 줄·칩). 도트 아이콘 34개 — 원본 `tools/pixel_icons/make_maps.py`(글자 지도) → `icons.json` → `tools/export_pixel_icons.gd`(Godot 헤드리스) → `assets/sprites/ui/`(흰색 단색, Godot에서 색 입힘)·`assets/sprites/world/`(색 있는 그림). 싱글 코인 = `coop_coin.gd`와 같은 모양·명암 계산을 Coin Yellow에 적용, 멀티 코인은 그대로.
- UI-1(S1~S4): `home.gd`(로고 아래 문구, 아이콘 메뉴 버튼, 키 안내 줄, 튜토리얼 버튼 노란색·그래프 아이콘, 종료 확인 = 계속하기(민트) 먼저·게임 종료(빨강), 싱글 모드 창 = 설명 있는 카드 2장 + 뒤로), `home_graph_art.gd`(Ivory 맵 + 도트 플레이어·코인·문), `audio_settings.gd`(머리줄 톱니·Esc·닫기, 아이콘 분류 탭, 음량 %, 키 안내 — **모든 모드의 설정 창이 같이 바뀜**), `key_settings.gd`(키를 "플레이 중 / 편집 중 / 항상" 묶음으로, 겹친 키 = 빨간 칸, 입력 대기 = 노란 칸). 노드 이름·경로·포커스 순서는 유지(ButtonGroup `set_pressed_no_signal`이 다른 탭을 안 끄던 표시 문제는 함께 수정).
- UI-2(S5~S8): `stage_select.gd`(머리줄 뒤로 아이콘 버튼·총 별 칩·카드 새 모양·잠금 아이콘·선택 카드 노란 테두리, 카드 글자 내용은 테스트 때문에 유지, 아래 "뒤로" 버튼은 숨김), `stage_13_ui.gd`(싱글 퍼즐 화면 테마·글자 크기·인벤토리 칸에 아이템 도트 배지), `graph_editor.gd`(창 틀·창 버튼 공통 모양, 힌트 창 전구 아이콘·노란 다음 힌트, 클리어 창 도트 별(별 글자 Label은 숨긴 채 유지), 일시정지 창 아이콘·민트 계속하기·Esc 안내, Item Workspace 아이콘은 도트 PNG 그대로 표시, 별 목표·키 안내 글자 키움), `stage_13_entity_visual.gd`(싱글 퍼즐 플레이어·코인·출구·가시·움직이는 위험물·아이템을 도트 PNG로, 팔레트 셰이더 끔·nearest. 바닥 타일은 Kenney 그대로).
- 검증: 바꾼 화면만 1280×720·1900×960 캡처(S1·S2a·S2b·S3·S4·S5·S6 편집·S6 실행·S7·S8a·S8b, 임시 캡처 스크립트), `git diff --check` PASS. **UI 회귀는 사용자 결정으로 돌리지 않음.** 기존 테스트 중 영향 가능: `audio_validation`(포커스 위치), `ui_validation`(스테이지 선택 아래 뒤로 버튼이 숨겨짐), `home_validation`·`warm_ui_validation`(색·스타일 가정).
- 미검증: 아이템 있는 스테이지의 인벤토리·Item Workspace·중력 창 실제 화면, 튜토리얼·싱글 모험·멀티 화면 안에서 열리는 새 설정 창, 1280×720에서 도트 아이콘이 0.75배로 보일 때의 픽셀 고르기.
- 남은 것(다음 Batch 또는 후보): UI-3(튜토리얼·싱글 모험)·UI-4(멀티) 미적용. 싱글 퍼즐: 상단 코인 칩에 코인 아이콘 없음, 키 안내 상자가 맵 왼쪽 위 숫자를 가림(기존), 수식 도움말·도메인 오류 등 15px 이하 글자 일부 남음. UX 후보(입력·흐름 변경이라 미적용): 멀티 접속 화면 "내 IP" 표시, 싱글 모험 키 안내를 그 구역 장치 키만.
- 기타: import 중 Godot가 빠져 있던 `scripts/key_bindings.gd.uid`·`key_settings.gd.uid`를 만듦(자동 생성).

## 2026-10-17 — 키 입력 계속 받기 · Codex Review 중단점 기록 (Claude 구현)

- 사용자 확인: push(`5cbbca5`) 후 키 설정·8-2·흔들림 등 정상. 피드백으로 단축키 칸을 한 번 누르면 ESC·저장·다른 칸을 누를 때까지 누르는 키마다 바로 바뀌게 함(`key_settings.gd`, 칸에 "▶ 키 ◀", 아래에 안내). 확인: 문법 검사 + headless(연속 두 키 → 마지막 키, 다른 칸으로 전환).
- Codex Review 중단점: CURRENT_PLAN "Codex Review 중단점" 절(마지막 Codex Review `b95371c`, 그 뒤 범위는 Claude 서브에이전트 리뷰로 대신).

## 2026-10-17 — 공·S1~S3 리뷰(Claude 서브에이전트, Codex 대신 — 사용자 지시) 수정

- 리뷰: 사용자 지시로 Codex 대신 Claude 서브에이전트 2개(읽기 전용): A 키 설정·설정 창(opus, high), B 공·흔들림·연필 색(opus, medium). 지적은 Claude가 코드로 다시 확인 후 수정.
- 공(B): Client에서 상대가 든 공이 상대 몸에 안 붙던 것 수정(`_draw_client_balls`). F를 누른 채 걸으면 공을 차지 않음(잡으려다 차 버리던 것). 8-2는 머리 위로 든 공이 전선을 끊지 못하므로 해법이 "내려놓기·던지기·차서 넣기"로 바뀜 — 가벼워진 공이 20px 계단을 굴러 넘어가 전선이 다시 살아나는 것을 검사에서 재현해, 계단을 40px로 높임(점프 약 103px라 사람은 오름, 공은 튕겨 돌아옴; 문 y 600). 검사 `_w32b_*`를 새 해법으로 갱신.
- 키(A): 도움말 키를 글자로 바꾸면 수식 입력이 막히던 것(수식 칸 포커스면 도움말 키 무시), 싱글 퍼즐 jump·restart를 편집 키와 겹침 판정("all" — player.gd가 편집 중에도 읽음), 13번 이후 스테이지 도움말(stage_13_ui.gd)의 고정 키 글자 → 설정 키, bind_text는 노드마다 하나, 메뉴가 게임에 의해 닫히면 설정 창도 닫힘(모험 두 화면), 숨은 버튼으로 포커스 안 돌아감, 분류 바꾸면 키 입력 대기 취소, 저장 파일 값이 이상하거나 겹치면 그 모드 기본값.
- 남긴 것(P3): 키 판정이 물리 키·논리 키 둘 다 받음(QWERTY·한글 문제 없음, AZERTY 등은 미검토), 자동 검사가 저장된 키 설정의 영향을 받음(검사 전 기본값 권장), 설정 저장 직후 bind_text로 묶지 않은 일부 안내(퍼즐 아이템 버튼 등)는 다음 갱신 때 바뀜.
- 검증: 바뀐 파일 문법 검사, `tests/run_online_adventure.ps1 -Headless -TestPort -Only w3` PASS(8-2 새 해법 포함). 키 설정·화면 흔들림·연필 색 실제 플레이는 미확인.

## 2026-10-17 — 설정·편의 S3 연필 색 소유 (Claude 구현)

- 사용자 결정(편집 중인 사람 색): 멀티 모험에서 누군가 편집점·대포 연필을 쓰는 동안 연필을 그 플레이어 색(P1 파랑 · P2 주황, `PALETTE.owner_color`)으로 칠하고, 비면 원래 색(편집점 노랑 · 대포 파랑)으로 돌아감. Host가 확정한 `edit_owners`를 보여 주는 `_apply_edit`에서 칠하므로 두 화면이 같음. 표시만 바꿈(판정·네트워크 변경 없음). 싱글 모험은 혼자라 해당 없음.
- 검증: 문법 검사. 실제 화면 확인은 미확인.
- 설정·편의 단계(S1~S3) 구현 완료 — 남은 것: Codex Review, 사용자 확인.

## 2026-10-17 — 설정·편의 S2 연출 · 화면 흔들림 (Claude 구현)

- 사용자 지시("끝나는대로 바로 다음 작업")로 S1 피드백 직후 진행. 범위는 Claude 기본안(Roadmap "보스 피격 화면 진동 등"): 멀티 모험에 카메라 흔들림 추가 — 보스 피격 9px 0.3초, 보스 쓰러짐 16px 0.6초, 2페이즈 시작 12px 0.5초, 폭탄 폭발 5px 0.2초(약해지며 멈춤, 동시면 센 쪽). 기존 보스 번쩍임·HP 칸 흔들림은 그대로. 표시만(`camera.offset`) — 몸·판정·네트워크 변경 없음, 두 PC 모두 각자 보스 HP 감소·폭발 표시를 보고 흔듦.
- 설정 창에 "화면" 분류 추가: "화면 흔들림 (보스 피격 · 폭발)" 켜기/끄기(기본 켬, `user://key_settings.cfg`의 screen 절에 바로 저장).
- 싱글 모험은 보스·폭탄이 없어 적용할 곳 없음. 플레이어 피격 흔들림 등은 넣지 않음(필요하면 추가).
- 검증: 문법 검사 + headless 설정 창 실행(화면 분류·켜기/끄기 저장). 실제 흔들림 체감은 미확인.

## 2026-10-17 — 설정·편의 S1 모드별 키 설정 (Claude 구현)

- 범위(사용자 결정): Roadmap 5 순서 = 키 설정 → 연출 → 연필 색(편집 중인 사람 색). 언어 선택은 뺌. 키는 "모드에 따라서" — 싱글 퍼즐·멀티 퍼즐·싱글 모험·멀티 모험 탭마다 따로.
- `scripts/key_bindings.gd`(자동 로드 `KeyBindings`): 모드별 동작 목록·기본 키·저장(`user://key_settings.cfg`). 각 모드 화면이 시작할 때 `use_mode()`로 그 모드의 키를 InputMap 동작(adv_left·adv_right·jump·restart·adv_jump·adv_interact·adv_edit)에 넣고, 코드에 박혀 있던 키(C 분신, Shift 대포·발사대, Q W E R 방어, H 방어 키 표시, 1·2·3 공격, P G E D 편집, A S D F 아이템)는 `code()/matches()/held()`로 읽음. 도움말·HUD·편집점 안내의 키 이름은 `fmt("{interact}  레버")`로 바뀐 키를 보여 줌(방어 부채꼴의 Q W E R 글자 포함).
- 겹침 판정: 같은 모드에서 동시에 쓰는 키끼리(플레이 키와 편집 키는 서로 안 겹침, 예: 싱글 퍼즐 D 삭제 · D 아이템 3)와 고정 키(↑ ↓ · ESC · Enter · Tab, 멀티 퍼즐 1~9, 모험 Ctrl·Backspace)는 빨간색, 빨간색이 하나라도 있으면 저장 불가. ↑ 점프·중력·장치의 ↑ ↓, 편집창 Ctrl+Q W E R 역할, 메뉴 키는 바꿀 수 없음(창에 "고정" 줄로 표시).
- `scripts/key_settings.gd` + 설정 창: 홈 "설정"에만 "키 설정" 버튼(게임 중 ESC 메뉴의 오디오 설정에는 없음 — 바뀐 키가 이미 그린 안내에 반영되지 않기 때문). 탭 → 키 버튼 클릭/Enter → 새 키 누르기(ESC 취소), "이 모드 기본값", "저장", "뒤로"(저장 안 한 변경은 버림).
- S1 피드백(사용자 2026-10-17): 탭 순서 싱글 퍼즐 · 싱글 모험 · 멀티 퍼즐 · 멀티 모험. 설정 창을 게임 옵션처럼 왼쪽 분류(단축키 · 음향)로 개편(`audio_settings.gd` 다시 작성, 키 설정은 그 안의 "단축키" 쪽 `key_settings.gd`, 닫으면 저장 안 한 키 변경은 버림). 모든 플레이 메뉴에 "설정"(싱글 퍼즐·튜토리얼은 "오디오 설정" → "설정", 싱글 모험·멀티 모험 메뉴와 멀티 퍼즐 일시정지 창에 새로 추가 — 메뉴는 그 밑에 열린 채라 몸은 멈춤, 멀티 퍼즐은 상대가 재개하면 설정 창이 닫힘). 게임 중 키를 저장하면 InputMap과 고정 안내 글자(`KeyBindings.bind_text`)가 바로 바뀜. 단축키 탭은 지금 플레이 중인 모드로 열림. "인터페이스" 같은 빈 분류는 만들지 않음(S2에서 화면 분류 추가 예정). `tests/audio_validation.gd`의 "설정 열면 전체 음량에 포커스" 기대는 새 구조(분류 버튼에 포커스)와 달라 실패할 수 있음(UI 회귀는 사용자 결정으로 보류). 확인: 문법 검사 + headless 실행(게임 중 키 저장 → 안내 글자·InputMap 반영).
- 검증: 문법 검사 + 키 설정 창 실행 확인(headless 짧은 스크립트: 기본값 겹침 없음, F 중복·↑ 고정 키 빨간색과 저장 막힘, InputMap 반영). 게임 플레이 검사는 하지 않음. 저장된 키가 기본값과 다르면 자동 검사(키 입력 흉내)가 실패할 수 있음.

## 2026-10-17 — 멀티 모험 월드 3 두 PC 확인 · 공 물리 개선 (Claude 구현)

- 두 PC(LAN) 확인(사용자): 3월드 전체(선택 화면·문·바람/자동이동·상자·분신·폭탄/발사대·문지기·떨림/MTU) 정상. 플레이 중 ESC 메뉴를 Client도 고를 수 있으나 사용자 판단으로 그대로 둠.
- 공(멀티 모험만, 싱글 모험 공은 그대로): 가볍고 잘 튀게(질량 0.6, 반발 0.45, 마찰 0.5, 감속 0.35). F를 누르고 있으면 상자처럼 머리 위로 들고, 떼면 앞에 내려놓기(막히면 뒤, 아니면 그 자리), ←/→를 누른 채 떼면 땅·공중 모두 던지기(460, -300). 걸어서 밀면 공이 최소 320으로 앞으로 굴러가고 몸은 90 % 속도. 몸 상태의 `ball_side` 삭제.
- 검증: 문법 검사만(사용자 지시로 검사 생략). `-Only w3`의 8-2 단계는 공을 옆에 끌고 전선 위를 걷는 이전 방식이라 지금은 실패할 수 있음(검사 미갱신).

## 2026-10-17 — 멀티 모험 월드 3 W3-4b 9-3 문지기 보스 — 3월드 완성 (Claude 구현)

**9-3 문지기 보스를 만들어 멀티 모험 3월드(스테이지 7~9)를 끝까지 이었다. 유도 화살(지붕 뒤로 피함·방패로 막음), 문 S의 짝이 5초(2단계 3초)마다 바뀜, 폭탄을 문으로 날라 발사대에 장전해 키로 쏨. 네트워크 동작 코드 변경(스냅샷 `homing`) — localhost 두 인스턴스(3월드만) PASS, **3월드가 끝났으므로 두 PC 확인 1회 차례**(사용자 결정). 싱글·퍼즐 코드 변경 없음, Codex Review 전, commit/push 없음.** 사용자 지시("다음작업"), Owner Claude, Review Codex.

- 사용자 결정(2026-10-17 질의, docs 12절): 화살은 **완전 유도 + 피할 공간**, 짝 바꾸기 **5초 / 3초**, 맵 **문 하나 ↔ 선반 셋**, 패배 **3-3과 같게**.
- **문지기**(`adventure_stage.gd` W3-4b 절, 보스 종류 `gatekeeper`): 3-3과 같은 움직임·HP 6·2단계·쓰러짐·선택("9-2로 돌아가기")·격파 뒤 출구. 눈이 0.5초 빨갛게 빛난 뒤 유도 화살(1단계 2.5초마다 가까운 사람에게, 2단계 1.7초마다 두 사람에게): 한 틱 최대 2.2° 꺾임·초당 280px·7초, 지형(지붕·선반·그래프)에 닿으면 사라짐, 방패에 막힘, 몸에 닿으면 쓰러짐. Host가 움직이고 판정, 스냅샷 `homing`으로 Client가 그림. 격파·패배 때 화살 모두 사라짐.
- **문 짝**: S → L1·L2·L3 중 하나(싸움 시작 틱에서 계산, 1단계 5초·2단계 3초마다), 바뀌기 1초 전부터 S 글자 깜빡임, "연결 문 S → 2".
- **폭탄 공격**: W3-4a 폭탄·발사대 그대로, 날아가는 폭탄이 보스(반지름 40 + 26)에 닿으면 HP −1(Host). HUD 키 1·2·3은 장전된 발사대만 파랑, 재충전은 발사대 공유 재충전. 키 안내 "1 2 3 폭탄 발사대(장전됐을 때, 재충전 4초)".
- **9-3** 배치(docs 12절): 한 화면 고정, 시작 바닥(폭탄 2·문 S·지붕 3), 선반 셋(문 L·발사대), 문을 나와 바로 내려놓으면 발사대 안. 9-2 출구는 이제 9-3으로(스테이지 9 = 세 구역, `BUILT_ZONES` 비움).
- 검사 `online_adventure_validation -Only w3`(두 인스턴스) W3-4b 단계(9-2 문 → 9-3, 개발자 모드 — 피격은 깜빡임만): 문지기 HP 6·발사대 셋, **문 S의 짝이 바뀜**, 유도 화살이 나오고 **목표 쪽으로 꺾이며 가까워짐**, Client가 Host의 화살을 받아 그림, P1이 폭탄을 들고 S → 그 선반에 내려놓으면 장전(Client 표시), **Client 키로 발사**, (검사 지름길: 날아가는 폭탄을 보스 위치로) **폭탄 명중 → HP 5**, 격파 → 화살 사라짐·출구 → 둘 다 출구 → **스테이지 9 클리어(3월드 끝)**. 헤드리스 PASS(3분 22초), 창 캡처 PASS(보스 화면 확인). `git diff --check` PASS.
- 고친 것(구현 중): 3-3용 대포 경로 그리기가 문지기에서도 돌아 Transport 연결 처리가 중간에 멈춤 → 문지기는 건너뜀. 검사: Client의 장전 확인을 스냅샷 도착까지 기다리게.
- **Claude 판단**: 유도 화살 수치(속도·꺾임·수명·간격), 2단계 두 발, 9-3 배치(선반·지붕·문 자리), 문 짝 순서(시작 틱 기준 섞음), 보스 원근 크기 없음.
- 사용자 플레이 피드백(같은 날, Codex Review 전): ① **던진 폭탄도 맞게** → 던진 폭탄(공중에서 ← →와 F 떼기)이 문지기에 닿으면 HP −1·폭발. ② **발사대 방향 조절** → 발사대 앞에서 **Shift + ← →**(3-2 대포와 같은 조작, 초당 90°, 위쪽 반원 안), Host 판정, 각도는 스냅샷 `launch`에 실어 Client도 같게. ③ **문을 지나며 누른 F로 폭탄을 다시 주움** → 문을 지난 그 걸음에서는 F를 들기로 치지 않음. ④ **F 도움말** → 들 수 있는 상자·폭탄 옆 "F 누르고 있기 · 폭탄 들기", 든 동안 "F 떼기 · 내려놓기 (점프 중 ← →와 떼면 던지기)", 공 옆 "F 누르고 있기 · 공 끌기", 발사대 앞 "Shift + ← → 발사대 방향". ⑤ **이번 발사대는 재충전을 발사대마다 따로**(3-3·6-3은 공유 그대로) — 스냅샷 `launch`는 [재충전 1·2·3, 장전 1·2·3, 부서진 과녁…, 포신 각도 1·2·3]. 검사 기대값 갱신(9-2: 발사대 2만 재충전, 9-3: Shift 회전·Client 각도·던진 폭탄 명중). **검사는 사용자 지시로 돌리지 않음(미검증, 문법 검사만 통과)**. 참고: 폭탄을 든 채로는 F를 이미 누르고 있어 문에 못 들어감(싱글과 같은 규칙) — 폭탄을 문 S로 던지거나 밀어 넣으면 선반으로 넘어감.
- 사용자 피드백 2차(같은 날): **포신 각도 조절이 부족하고 맞히기 어려운 위치** → 포신이 거의 한 바퀴(수평 아래 20°까지만 막음 — 자기 선반) 초당 150°로 돌고, 9-3의 발사대 1·3을 선반의 경기장 쪽 끝으로 옮겨 처음부터 보스 높이로 비스듬히 겨눔(1: 오른쪽 위, 3: 왼쪽 위, 2는 위), L1 문을 옮겨 내려놓으면 바로 장전, 폭탄 명중 거리 26 → 34px. 검사는 돌리지 않음(문법 검사만).
- 사용자 보고(같은 날): 9-3 중 경고 "Sending 1426 bytes unreliably which is above the MTU (1392)" — 20Hz 스냅샷이 MTU를 넘음(두 몸 상태의 3월드 항목 + 폭탄 + 유도 화살). localhost에선 문제없지만 LAN·인터넷에서 손실이 늘 수 있음 → **몸 상태의 3월드 항목은 기본값이 아닐 때만 보냄**(flight·warp·ride·reboard·left·facing·carry·grab_prev·carry_air·ball·ball_side — 읽는 쪽은 모두 같은 기본값), **그리기만 하는 값(물체·유도 화살 위치 0.1px, 각도 0.01)은 반올림**. 예측에 쓰는 몸 위치·속도는 그대로. 검사는 돌리지 않음(문법 검사만). Codex Review: 9-3 실제 스냅샷 최대 868바이트(화살 10개 부하 980바이트, MTU 1392 아래), 경고 없음. 지적 [P2] 생략한 `facing`(오른쪽 = 1)을 Client가 이전 방향으로 복원 → 7-3 자동이동에 멈춘 채 타면 Host는 오른쪽, Client는 왼쪽으로 출발 → **복원 기본값을 1로**(다른 생략 항목은 모두 같은 기본값으로 읽음 — 확인). 검사는 돌리지 않음.
- 알려진 문제(UI 정리 때): 보스 HUD의 이름 "문지기"가 밝은 배경에서 잘 안 보임(3-3·6-3은 어두운 배경).
- 미검증: **두 PC(3월드 전체 — 다음 단계)**, 실제 폭탄을 조준해 맞히기(검사는 지름길), 지붕 뒤로 화살 피하기·방패로 막기(코드만), 둘 다 쓰러졌을 때의 선택(3-3 틀 그대로), 사람이 하는 9-3 난이도.

## 2026-10-17 — 멀티 모험 월드 3 W3-4a 9-1·9-2 · 폭탄·발사대 · 1·2·3 쿨타임 공유 (Claude 구현)

**보스 전 준비 구역 9-1·9-2와 공격용 새 물체(폭탄 + 발사대 1·2·3 + 과녁)를 만들고, 보스 공격 키 1·2·3을 한 번 쏘면 셋 다 재충전되게(3-3·6-3 포함) 바꿨다. 분신 장치 하나를 둘이 같이 씀. 네트워크 동작 코드 변경(스냅샷 `launch`, 물체 든 사람 칸 3, 보스가 없는 구역의 키 1·2·3 요청) — localhost 두 인스턴스 PASS(3월드만 + 3-3·6-3 때문에 전체 1회), 두 PC는 3월드 끝난 뒤 1회. 싱글·퍼즐 코드 변경 없음, Codex Review 전, commit/push 없음.** 사용자 지시("다음 작업"), Owner Claude, Review Codex.

- 사용자 결정(2026-10-17 질의, docs 11절): **두 단계**(W3-4a → W3-4b 보스), 공격 물체는 **폭탄 + 발사대 1·2·3**, 9-1·9-2는 **종합 복습**. 사용자 메모: 분신 장치는 하나면 됨.
- **쿨타임 공유**(`_try_fire`·`_fire_bolt`): 키 하나를 쏘면 1·2·3 모두 4초 재충전(두 사람 공유). 3-3·6-3 검사 갱신(쏜 뒤 다른 키도 재충전 중, 6-3의 Client 키 2는 검사에서 재충전을 비운 뒤).
- **분신 장치 하나**(`_make_clone`): 기계 안에 분신이 서 있으면 다음 분신은 옆으로(34px씩).
- **폭탄·발사대·과녁**(`adventure_stage.gd` W3-4a 절): 맵 `bombs`(상자 규칙 그대로, 폭탄 모양), `bomb_launchers` [{id 1~3, position, dir}], `bomb_targets` [{id, position, radius}]. 발사대 안에 놓인 폭탄은 장전(입구에 고정, 다시 들 수 있음), 키 = 발사대 번호 → Host가 발사(중력 없이 그 방향 620px/s, 플레이어 통과) → 처음 닿는 곳·과녁·3초·화면 위에서 터짐(번쩍임) → 과녁 부서짐(차단막 조건으로 쓸 수 있음), 폭탄은 1.5초 뒤 처음 자리. 발사대 위 글자 "1 · 장전됨/재충전/비어 있음". 스냅샷 `launch` [재충전 틱, 장전 1·2·3, 부서진 과녁…], 터진 폭탄은 물체의 든 사람 칸 3(숨김, 발판 없음). 보스가 없는 구역에서도 키 1·2·3 요청을 받도록 Transport 조건 완화(판정은 Host 스테이지).
- **9-1·9-2**(docs 11절). 스테이지 9는 W3-4b 전까지 9-1·9-2(`BUILT_ZONES` {9: 2}).
- 검사 `online_adventure_validation`: 3월드만(`-Only w3`) W3-4a 단계(스테이지 8 클리어 → 9-1: 같은 기계에서 두 번째 분신은 옆(484), **분신이 가시에 닿으면 공동 사망·분신 모두 사라짐(Host·Client)**, 다시 만들어 A로 데려가 판 두 개 → 차단막 → 출구 / 9-2: 빈 발사대 키 1은 아무것도 안 함, 폭탄을 들고 발사대 2에 내려놓으면 장전(Client 표시), **Client 키 2 → 과녁 부서짐 → 차단막 열림, 키 1·2·3 재충전**, 폭탄이 처음 자리로 → 스테이지 9 클리어) 헤드리스 PASS(3분 9초, 1회에 통과). 3-3·6-3이 바뀌어 **전체 흐름 1회** PASS(7분 14초 — 실행 제한을 480 → 600초로). `git diff --check` PASS. 창 캡처 생략.
- Codex Review 1차 수정(P2 3건·P3 1건): ① 날아가는 폭탄을 F로 다시 들 수 있어 들기·비행 상태가 겹침 → **날아가는 동안 든 사람 칸 4(비행 중)** — 누구도 들거나 밀거나 올라설 수 없음(두 화면 모두). ② 발사한 폭탄이 상자용 발판 칸에 막혀 플레이어를 못 지나감 → **비행 중·터진 뒤에는 발판 칸을 끔**. ③ 터진 뒤 복귀 대기 중 공동 사망하면 Host의 발판 칸이 꺼진 채로 남음 → 초기화 때 발판 칸을 다시 켬. ④ [P3] 과녁을 빗맞힌 폭발이 Client에 안 보임 → Client는 폭탄 칸이 "터짐"으로 바뀔 때마다 번쩍임·소리. 검사 추가(비행 중 칸 4·들 수 없음·발판 꺼짐, 복귀 뒤 발판 다시 켜짐, Client 폭발 표시) — 3월드만 PASS(3분 10초). 수정 전 실패 여부는 다시 확인하지 않음(Codex 재현 근거). ③은 검사 없음(코드만).
- **Claude 판단**: 폭탄 속도·비행 시간·과녁 판정 거리·발사대 장전 범위, 9-1·9-2 배치, 9-2에서 상자·바람 섞기는 뺌, 분신이 옆으로 나오는 간격 34px.
- 미검증: 두 PC(스냅샷 `launch` 등), 폭탄 던지기·바람·연결 문, 장전된 폭탄을 다시 들기, 분신 장치 하나로 두 분신이 동시에 나올 때 끼임(검사는 하나씩), 사람이 하는 9-1·9-2 난이도, 8-3은 아직 장치 두 개(다음에 손볼 때 하나로).

## 2026-10-17 — 멀티 모험 월드 3 W3-3 분신 · 8-3 · Shift 수정 (Claude 구현)

**각자 분신 하나(F 버튼으로 만들기, C로 맞바꾸기 — Client도 바로 반응)를 만들고 8-3을 더해 스테이지 8을 세 구역으로 완성했다. Shift가 좌우 이동을 막던 문제도 고쳤다. 네트워크 동작 코드 변경(입력 `swap`, 스냅샷 `clones`) — localhost 두 인스턴스(3월드만) PASS, 두 PC는 3월드 끝난 뒤 1회. 싱글·퍼즐 코드 변경 없음(공용 `coop_player.gd`에 기본값이 꺼진 맞바꾸기 호출만), Codex Review 전, commit/push 없음.** 사용자 지시("다음작업"), Owner Claude, Review Codex.

- 사용자 결정(2026-10-16 질의, docs 10절): C는 **바로 반영(예측)**, 분신 죽음은 **공동 사망 + 분신 모두 사라짐**, 8-3 **초안대로**. 사용자 보고(2026-10-16): 움직이다 **Shift를 누르면 좌우로 안 움직임** → 다음 작업과 함께 수정.
- **Shift**(`adventure_stage.gd`): 대포를 돌리는 Shift + ← →(U22)가 모든 구역에서 이동을 0으로 만들던 것 → **대포 레버 앞에서만**. 검사: 8-3에서 Shift를 누른 채 걸어 버튼까지 감.
- **분신**(`adventure_stage.gd` W3-3 절): 맵 `clone_devices` [{button, machine}]. 버튼에서 F를 누르면(입력 `grab`의 누른 순간, Host 판정) 자기 분신이 기계에서 튀어나옴(하나씩, 이미 있으면 안내 "분신이 이미 있음 · C로 바꾸기"). 분신은 Host가 입력 없이 계산하는 쉬는 몸(중력·판 누르기·단단함·머리 위에 서기·바람/자동이동도 같은 규칙), Client는 Host 상태로 그림(상대 몸처럼 보간, 단단함). 어느 몸이든 떨어짐·가시·창·산 전선이면 **공동 사망**, 분신 모두 사라짐. 출구는 조종 중인 몸만.
- **C 맞바꾸기**: 플레이어 몸은 늘 "조종 중인 몸"이고 C는 두 몸의 물리 상태(위치·속도·바닥)를 맞바꿈(든 상자는 내려놓고 끄는 공은 놓고 타기는 끝냄). 공용 이동 계산 안(입력 `swap`)에서 해서 Host·예측·재생이 같은 계산 — Client는 같은 스냅샷의 분신 상태로 바로 바꾸고, Host가 그 입력을 처리할 때까지 자기 분신을 옛 자리에 보여 줌. 지나간 횟수(`warp`)로 상대 화면에서도 미끄러지지 않음.
- 스냅샷 `clones` [P1 분신, P2 분신](없으면 빈 칸, 그리기·맞바꾸기 값만).
- **8-3**(docs 10절). 스테이지 8 = 8-1·8-2·8-3(`BUILT_ZONES` 비움).
- 검사 `online_adventure_validation -Only w3`(두 인스턴스) W3-3 단계(8-2 문 → 8-3): 버튼 안내 "F  분신 만들기", F → 분신이 기계에, **Client가 C를 누르면 바로 분신 자리로(예측) — 40틱 동안 순간 보정 0회, Host도 같은 자리**, 분신을 판 2에 세우고 C로 돌아옴, 판 하나로는 차단막 닫힘, Host P1도 같은 방법으로 판 1 → 차단막 열림, Shift를 누른 채 걷기, 둘 다 출구 → 스테이지 8 클리어 → 9 열림(준비 중). 헤드리스 PASS(2분 22초). `online_prediction_replay_validation` PASS(입력 기록 키에 `swap`), `git diff --check` PASS.
- 고친 것(구현 중): ① Client가 C를 누르면 자기 몸이 아직 그 자리에 있던 자기 분신(단단함)과 겹쳐 바닥으로 밀림 → 맞바꿀 때 자기 분신을 바로 옛 자리로(재생 때도), 스냅샷 복원 때 Host 분신 자리로. ② 맞바꾼 두 몸이 둘 다 약 30px 밀려남(순간이동이 물리 서버에는 다음 단계에 반영) → 맞바꾼 쌍은 2단계 동안 서로 충돌 안 함. ③ 검사 동기화 순서 꼬임(검사만). ④ 구역이 만들어지기 전 전선 끊기 계산 호출 → 나무에 붙기 전엔 건너뜀. ⑤ 스냅샷이 MTU(1392바이트)를 넘는다는 경고 → 분신 상태를 필요한 값만.
- Codex Review 1차 수정(P2 2건): ① Host 확인 전에 C를 연달아 누르면 Client가 매번 마지막 Host 분신 상태를 써서, 첫 C로 옮겨진 분신 자리를 무시함(두 번 누르면 두 몸이 모두 720) → **Client가 자기 분신의 예측 상태를 따로 들고(맞바꿀 때마다 갱신) 그 값으로 바꿈, 스냅샷 복원 때는 Host 분신 상태부터 다시**. ② 공동 사망 뒤 이전 C의 확인 대기(입력 번호)가 남아, 번호가 초기화된 새 분신이 옛 자리에 보이고 충돌 몸도 거기 놓임 → **분신이 사라질 때·자기 몸이 다시 나타날 때·Host가 확인했을 때 대기와 예측 상태를 비움**. 검사 추가(8-3: Host 확인 전 C 두 번 → 처음 자리로, 순간 보정 0회, Host 분신도 처음 자리) — 두 인스턴스(3월드만) PASS(2분 23초). 수정 전 코드에서 새 검사가 실패하는지는 다시 돌리지 않음(Codex 재현 근거). ②는 검사 없음(코드만).
- **Claude 판단**: 플레이어 몸을 늘 조종 몸으로 두고 상태를 맞바꾸는 방식(조종 대상을 바꾸는 방식보다 기존 네트워크 규칙을 건드리지 않음), 분신 이름표 "이름 분신", 8-3 배치(버튼 300·600, 기계 420·720, 판 1100·1350, 차단막 1800).
- 미검증(사용자 지시로 이번에 돌리지 않음): 1·2월드·멀티 퍼즐(공용 코드 추가는 기본값이 꺼짐; Shift 수정은 3-2 대포 레버에서의 Shift 조작을 바꾸지 않지만 3-2 단계는 이번에 안 돌림), 두 PC, 분신이 죽는 공동 사망(코드만), 분신 머리 위에 서기·분신이 바람/자동이동 타기, Host 확인 전에 C를 연달아 누를 때, 사람이 하는 8-3.
