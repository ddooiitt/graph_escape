# Graph Escape — 현재 상태

날짜별 절이 위에서부터 최신순이다. **구현 확인**과 **당시 자동 실행**, **직접 확인 필요**를 구분한다. 2026-10-16 이전 절과 초기 요약(2026-10-01 기준 `4384be4`)은 [docs/archive/STATUS_2026-10-01_to_10-16.md](docs/archive/STATUS_2026-10-01_to_10-16.md)로, 2026-10-17~10-20의 나머지 절(자동 진행 R1~R5, UI 전면 개편, 10-17~10-19 구현)은 [docs/archive/STATUS_2026-10-17_to_10-20.md](docs/archive/STATUS_2026-10-17_to_10-20.md)로 옮겼다(2026-10-19, 2026-10-24). 자동 검사의 알려진 실패는 [.claude/skills/godot-test/known-failures.md](.claude/skills/godot-test/known-failures.md)에만 둔다.

## 2026-10-27 — T4-E6 고정 구역 카메라가 플레이어에 잡히던 문제 (Claude, UXUI 세션)

- 메인 긴급 지시(위험도 낮음, 렌더링만). 사용자: 고정 구역(3-2·3-3·6-2·6-3·9-3)에 들어가면 Host·Client 모두 맵이 오른쪽으로 밀리고 잘림. 3-2·6-2는 편집점에 들어갔다 나오면 괜찮아지는데 보스전은 안 고쳐짐.
- 원인(코드 확인): T4-E5 리뷰 수정(2781641)이 고정 구역 camera limit을 풀었는데, `_spawn_players`가 구역 종류와 상관없이 카메라를 플레이어 중심에 둠. 전에는 limit이 구역 안으로 눌러 줬음. 편집점을 열고 닫으면 `_set_overview`가 `_apply_overview`를 불러 바로잡혔지만, 보스 구역은 편집이 막혀 있어(예: 6-3 발전기는 `_edit_contact`가 거부) 그 길이 없었음.
- `adventure_stage.gd`(UI 세션이 건드린 게임 파일) `_spawn_players`: 고정 구역이면 smoothing을 끄고 `_apply_overview()`로 구역 전체를 HUD 아래 가운데에 둠. 일반 구역의 따라가는 카메라와 편집 화면(E5)은 그대로. 고정 구역에서 카메라를 옮기는 다른 경로는 없음(`_process` 따라가기는 고정 구역 제외, 흔들림은 offset만).
- `online_adventure_validation`: 3-2·3-3·6-2·6-3에 들어간 직후 화면 가운데가 구역 가운데인지 검사 추가. static_check·parse_all PASS, `-Online adventure` 전체 PASS.
- 사용자 확인: 고정 구역·보스 구역에 처음 들어갈 때 구역 전체가 보이는지(9-3은 자동 검사에 없음, 같은 코드 경로).

## 2026-10-27 — T6 미분·적분 아이템 확장·결과 정리 (Claude, 개발 세션)

- 메인 지시(CURRENT_PLAN T6 I1~I3, 위험도 보통, 사용자 승인). 호출부(퍼즐 아이템, 싱글 모험 1-6, 멀티 `coop_graph_rules.item_result`)와 네트워크 동작은 바꾸지 않음.
- I1 구현 확인: 적분 `^`는 밑이 일차식 ax+b(a≠0)·지수 상수(−64~64, ≠−1)면 (ax+b)^(n+1)/(a(n+1)) — 분모가 0에 가까우면 거부. `sqrt(ax+b)` 적분. 미분은 `abs(f)` = f/abs(f)·f′, 지수 −64~64 실수 상수. 사용자 발견 `0.001(x-1)^2` 적분 → `0.001(x-1)^3/3`.
- I2 구현 확인: 새 `scripts/math_simplify.gd`가 미분·적분 결과를 정리(상수 접기, 숫자 계수 하나, ×1·+0·−(−a) 제거, 필요한 괄호만, 숫자·`)` 뒤 암시적 곱). 예 `(0.001)*((2)*((x)-(1)))` → `0.002(x-1)`. 안전장치: x −30~30 241점에서 값·NaN 위치가 같아야 하고 아니면 정리 전 문자열. 적분 결과에 붙는 `+C`는 호출부가 붙이므로 `(…)+(2)` 모양은 그대로.
- I3 당시 자동 실행: 새 `tests/math_item_validation.gd`(미분 22·적분 20식 수치 동치, 정리 사례 11, NaN 보존 7, 제외 항목 거부 11) PASS. fix·post_play_fix(`abs` 미분 지원으로 기대값 바꿈)·current_fix `--phase=5`·puzzle_difficulty·single_adventure `--only=calculus`·`-Online puzzle` PASS(ge-qa), 리뷰 수정 뒤 앞 4개 다시 PASS. static_check·parse_all PASS.
- 스테이지 의도("적용 불가"에 기대던 풀이) 확인: 깨지는 곳 없음. 싱글 5·12는 `abs` 그래프에 d/dx가 새로 되지만 같은 모양을 `abs`·`/`로 직접 쓸 수 있어 새 길은 아님. 10·11은 상수·직선 변환이라 영향 없음(11은 `^0.5`로 꺾인 그래프를 직접 쓰는 기존 길이 있음 — T6과 무관). 13~16은 G가 주 풀이. 멀티 3·5·6은 상수·직선 변환, 모험 1-6은 x²/8·0.2 다항식이라 영향 없음.
- 남긴 리뷰 지적(P3): 분모 여러 개를 하나로 합쳐 0 판정 경계가 아주 좁은 띠에서 달라질 수 있음(예 d/dx `sqrt(sqrt(x))`의 x≈1e-8, 값이 커서 화면 밖).
- 직접 확인 필요: 싱글 퍼즐 5·11·12 아이템 결과 글자, 모험 1-6 미분·적분 장치, 멀티 퍼즐 3 localhost. 서브에이전트: ge-reviewer(Opus, medium, 1차+재리뷰), ge-qa(Sonnet).

## 2026-10-27 — T5 논문 측정 (Claude, 개발 세션)

- 메인 지시(CURRENT_PLAN T5, 위험도 낮음). 게임 코드 변경 없음, 측정 스크립트만 `tests/measure/`. 결과 표·조건은 `thesis/notes/verification.md` "논문 측정 T5 (2026-10-27)"(git 제외 폴더).
- M5 싱글 퍼즐 검증 범위(자동): 1~12는 실제 입력 물리 경로로 코인 전부 클리어(기존 검사 현재 HEAD PASS), 3·8도 그래프 1개 ★3 경로 새로 확인. 13·14는 힌트 그래프 + 단순 구동기로 출구 도달만(코인 4/7·6/7), 15·16은 물리 경로 확인 없음(기하 검사만). "1~16 모두 클리어"라고 쓸 수 없음.
- M1·M2 수식: 정상 식 35개 × 81점 기준식과 모두 일치, 잘못된 식 21개 모두 거부, 정의 안 되는 점에 지형 선분 0. M3 지형: 선분 수 20/h, h=0.1에서 2.3~3.8 ms·오차 0.04 px 이하. M4 물리: 140회 중 뚫림·죽음 0, 45°까지 걷고 46°부터 못 오름, 위에서 좁아지는 두 그래프 틈과 10 px 턱에서만 막힘. M8: 게임 스크립트 69파일 34,381줄(10/24 `0a138c3`), 멀티 모험 9스테이지/27구역 등.
- M6 떨림: W2-4 원 측정은 조건 일부만 기록·스크립트와 로그 없음. headless 재측정(평균 0~0.5 px, 가끔 11~31 px 튐)은 조건이 달라 참고용. M7 지연(측정 쪽 UDP 중계, 0~200 ms × 3회): 순간이동 보정 0, 최대 보정 21 px 이하, 확인 안 된 입력 3→30틱.
- M6b 창 모드 재측정(메인 지시, 실제 창 두 개·수직동기 끔·모니터 60 Hz·16초): 카메라가 따라가는 내 몸 기준 P1 흔들림 평균 60·100 fps 0, 144 fps 0.045 px, 무제한 0.002 px, 최대 6.4 px — headless 첫 실행의 11~31 px 튐은 창 모드에서 안 나옴(프레임 간격이 몰릴 때 생기는 것으로 추정).
- 추후 검증 필요: M7 보정 횟수가 실행마다 크게 다른 원인, 13~16 전체 코인 물리 경로(새 경로 검사는 AGENTS상 만들지 않음 — 사용자 플레이 기록이 필요). 서브에이전트: 없음.

## 2026-10-25 — T4-E5 멀티 모험 편집 화면: 격자 ±5칸 맞춤·작은 편집창 (Claude, UXUI 세션)

- 메인 지시(CURRENT_PLAN T4, 위험도 보통). E3(편집 중 평소 카메라)을 사용자가 거절("편집창이 플레이 영역을 덮어 다 가린다") → 편집하는 사람만 맞춤 보기(U11)로 돌아가되 가로만 좁힘. 사용자 플레이 확인 뒤 변경(2026-10-25): 지켜보는 사람은 상대 격자로 확대되면 자기 몸이 안 보여 **평소 플레이 카메라 그대로**.
- `adventure_stage.gd`(UI 세션이 건드린 게임 파일): 편집하는 사람 화면만 맞춤 보기(HUD 아래~편집창 위). 맞추는 범위 = **편집 격자 가로 ±5칸(250 px), 세로는 0~760 전체(위 안 잘림)**, 구역 안으로 밀어 넣음. 둘 다 편집하면 각자 자기 격자. 지켜보는 사람(대포 편집을 지켜볼 때도)은 평소처럼 자기 몸을 따라감. 세로가 먼저 배율을 정하면 옆이 더 보임. 작은 격자도 **평소 플레이 배율보다 확대하지 않음**(지금 화면비에서는 세로 조건이 먼저 걸려 실제로는 늘 평소보다 작은 배율). 대포를 편집하는 사람·한 화면 고정 구역은 전체 구역 그대로. E3의 가로 이동 코드는 없앰. 판정·네트워크 그대로.
- 고정 구역(3-2·3-3·6-2·6-3·9-3 등): 처음부터 카메라 limit을 풀어 편집 전후 화면이 같게(리뷰 R1: 전에는 첫 편집 뒤 맵이 36 px 내려감). 평소 고정 구역 화면이 HUD 줄 아래로 36 px 내려간 모양이 됨.
- `adventure_edit_window.gd`(UI 세션이 건드린 게임 파일): `compact` 옵션(멀티 모험만 켬) — 키 28개를 14칸 2줄, 버튼·입력칸 높이와 여백을 줄여 창 높이 약 340 → 210 px. 오류는 안내 줄 자리에 대신 나옴. 키·마우스·포커스·Enter/ESC 그대로. 싱글 모험은 그대로.
- 확인: 임시 캡처(`.godot/e5/`, 스크립트는 지움) 1-1·1-3·6-1·9-2(가장 작은 격자)·3-2, 1900×960·1280×720. 실제 두 인스턴스 캡처(`-Online adventure -Capture`, `.godot/adventure/edit-editor-host-1280.png`·`edit-partner-client-1280.png`): 편집하는 사람은 격자 ±5칸+작은 편집창, 지켜보는 사람은 자기 몸이 보이는 평소 화면. 이 창 모드 실행은 뒤쪽 3구역 판 장치에서 멈춤(known-failures의 창 모드 타이밍 흔들림 유형, 헤드리스는 PASS). `online_adventure_validation` 기대값 갱신(편집하는 사람만 `_overview`·`_focus_point`). `-Online adventure` 헤드리스 전체 PASS. ge-reviewer 1차(P3 3건: R1 고침, R2 아래, R3 주석 고침)·재리뷰.
- 남은 것(R2, E5 전부터): 편집하는 사람 화면에서 역할 칩(위쪽 가운데)이 격자 맨 위 1~2칸을 덮음.
- 사용자 확인: 두 인스턴스에서 편집하는 사람·지켜보는 사람 화면, 작은 편집창 사용감, 고정 구역 평소 화면.

## 2026-10-23 — T4-E4 천장 화살 발사대를 천장 아래에 매달기 (Claude, 개발 세션)

- 메인 지시(CURRENT_PLAN T4, 위험도 낮음). 사용자: 천장 발사대가 천장 블록과 겹쳐 보임(T3-F1 뒤에도 남음).
- `adventure_stage.gd` `_add_launcher`: 천장 발사대(y ≤ 20)는 조준 방향으로 돌린 몸통의 윗면이 천장 판(y 0~20) 아랫면에 닿도록 내려 붙임(y 8 → 약 38~43). 화살도 그 자리에서 나가고, 조준형은 새 자리에서 다시 조준. 코드는 UXUI E3 commit `7c55294`에 같이 들어감(같은 파일).
- 해당: 멀티 모험 천장 발사대 24개 — 2-1(6), 2-2(2), 2-3, 4-2, 5-1(2), 5-2(3), 6-1(3), 7-2, 8-1, 8-3, 9-1(2), 9-2. 싱글 모험은 천장 발사대 없음(개발용 z2 하나, 겹침 없음).
- 확인: 임시 스캔(지움 안 함, `.godot/`)으로 화살 경로가 받침·땅·다른 발사대와 새로 겹치지 않고 조준형은 같은 목표에 닿음. 2-1 캡처로 판 아래 매달림 확인. `-Online adventure`는 처음엔 E3 쪽 검사(없앤 `_overview` 기대)에서 멈췄고, UXUI가 검사를 고친 `006b215`에서 전체 PASS(464초, E4 포함).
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

