# Graph Escape 전체 조사 — Codex (2026-10-18)

## 문서 성격과 비교 방법

- 작성: Codex. 앞선 채팅의 읽기 전용 전체 조사 결과를 보존한 문서다.
- 범위: 싱글 퍼즐·멀티 퍼즐·싱글 모험·멀티 모험, 사용자 제보 원인, 기능 비교, 추가 결함, UI/UX 후보, 규칙 문서 목차.
- 조사 근거: AGENTS.md, GOAL.md, PLAN.md(특히 Roadmap 6.5), STATUS.md 상단 및 「UI/UX 세션이 건드린 게임 쪽 코드」, CURRENT_GOAL.md, CURRENT_PLAN.md, UI_GUIDE.md와 관련 Script·Scene.
- 조사 당시 UI/UX Batch의 Implementation Owner는 Claude, Review는 Codex였다. 이 조사는 Batch/Owner/Status를 변경하지 않는다.
- **아래 file:line은 최초 조사에서 읽은 시점의 위치다.** 조사 중 및 파일 저장 전 다른 작업에서 구현이 계속 변경됐다. 현재 코드와 비교할 때는 함수명·조건으로 다시 찾고, 지적이 이미 수정됐는지 먼저 확인한다. 이 문서는 현재 작업본의 재리뷰 PASS 보고서가 아니다.
- 우선도: P1 = 핵심 진행/물리 규칙 훼손, P2 = 기능 결함·중요 불일치, P3 = 편의·표시·문서·후속 조합 문제. 요청된 정책 변경과 결함을 구별한다.
- 확인된 구현과 추정을 구별했다. 실행하지 않아 확정할 수 없는 재현 결과는 미확인으로 남긴다.
- Codex는 게임 코드·Scene·테스트를 수정하지 않았다. 테스트·Godot 실행·문법 검사는 하지 않았다. 저장소 수정 없이 분석하라는 원래 요청에 따라 문법 검사도 불필요하다고 판단했다. `git diff --check`는 통과했다.
- 이번 사용자 요청으로 이 보고서만 새로 저장했다. commit/push 없음. Claude에게 메시지를 보내거나 비교 작업을 실행하지 않았다.

### 저장 시점 주의

파일 저장 직전 다음 파일들의 외부 미커밋 변경을 확인했다: `scripts/adventure_progress.gd`, `adventure_rules.gd`, `adventure_stage.gd`, `coop_stage.gd`, `graph_editor.gd`, `key_bindings.gd`, `online_transport.gd`, `puzzle_progress.gd`, `single_adventure_stage.gd` 및 일부 테스트. `docs/rules/`도 다른 작업에서 생성 중이었다. 모두 보존했다.

최초 조사 중 직접 확인한 반영 사항은 마지막 스테이지 완료 저장(+1), 9-1 바닥·가시 배경, 8-3 장치 하나 제거, 개발자 9-3 직접 이동이다. 그 밖의 저장 전 추가 변경은 이 문서에서 수정 확인하지 않았다. 아래의 ‘미수정’은 **최초 조사 종료 시점 기준**이며 현재 미해결을 보증하지 않는다.

Claude 비교 시 각 항목에 `현재도 유효 / 이미 수정 / 의도된 모드 차이 / 실행 확인 필요 / 근거 부족`을 붙여 대조하면 된다. 이 문서 자체는 구현 지시나 승인된 새 Batch가 아니다.

## 1. 결론

1. 우선 수정할 문제는 바람·자동이동의 벽 통과다. 몸의 좌표를 직접 변경하고, 멀티 보조 검사는 플레이어 레이어만 검사한다.
2. 입력칸 문제는 모드별 포커스·편집 시작·커서 처리 차이에서 발생한다. 모든 창에 같은 원인이 있다고 단정할 수 없다.
3. 같은 역할의 장치도 공, 화살 차폐, 분신 피격, 차단막 닫힘 규칙이 다르다. 구현을 일괄 통합하면 기존 퍼즐 풀이가 바뀐다.
4. 멀티 모험 9의 선택 화면 완료 표시에는 저장 상한 문제가 있었다. 조사 중 다른 작업에서 수정이 반영됐다. 보스전 런타임 클리어 실패와는 구별해야 한다.
5. 멀티 퍼즐에는 이미 왕복 이동 장애물 기반과 실제 Stage 6 배치가 있다. 이식의 핵심은 Host 기준 진행 시각과 리셋 동기화다.
6. 도화선(fuse)은 싱글에 준비된 비고체 역할로 남아 있다. 멀티 활용 예정이므로 삭제하지 않는다.

## 2. 사용자 제보: 원인·수정 위치

### U01 [P3] 싱글 퍼즐 아이템 A S D F → 1 2 3 4

- 종류: 사용자 요청에 따른 키 정책 변경.
- 원인: `scripts/key_bindings.gd:17`의 puzzle 기본값이 A/S/D/F다.
- 실제 입력: `scripts/graph_editor.gd:2947`의 `group_index()`를 사용한다. 기본값 변경이 중심이다.
- 함께 확인: `scripts/graph_editor.gd:139`의 `SLOT_KEYS` 옛 문자열·주석, 안내·버튼 글자, 기존 저장 설정.
- 저장된 사용자 키는 기본값보다 우선한다. 기본값만 바꾸면 기존 사용자는 계속 A/S/D/F를 쓸 수 있으므로 기존 기본키의 이전 정책이 필요하다. 사용자 맞춤 설정을 일괄 덮어쓰면 안 된다.
- 최초 조사 종료 시점: 미수정. 저장 직전 관련 파일 외부 변경이 추가되어 현재 상태 재대조 필요.

### U02 [P2] 멀티 퍼즐 적분 C칸에 바로 입력되지 않음

- `scripts/coop_stage.gd:1448` `_open_item()`은 창을 보여 주지만 C칸에 포커스를 주지 않는다.
- `scripts/coop_stage.gd:1438`에서 Tab을 눌러야 C칸에 `grab_focus()`를 한다.
- 수정 위치: 적분 창 표시 후 C칸 포커스·편집 시작 처리. 공용 모험 창의 `edit()` 사용 사례도 참고할 수 있다.
- 최초 조사 종료 시점: 미수정. 현재 재대조 필요.

### U03 [P2] C칸 커서가 0 앞에 생김

- `scripts/coop_stage.gd:1463`에서 `text = "0"`을 넣지만 끝 커서 위치를 지정하지 않는다.
- 수정 위치: 창 열기 및 Tab 재진입 경로. 편집 시작 후 `caret_column = text.length()`를 적용할 후보.
- 최초 조사 종료 시점: 미수정. 현재 재대조 필요.

### U04 [P2] 멀티 모험 9 클리어 표시

- 확인된 원인: 기존 `scripts/adventure_progress.gd:14`, `:21`은 최고 해금값을 9로 제한했다. `scripts/adventure_stage_select.gd:247`은 `stage < unlocked`를 클리어로 판단하므로 9 클리어 전후가 구별되지 않았다.
- 영향: 스테이지 9 카드, 월드 3 완료 수, 월드 3 완료 체크.
- 조사 중 반영: 다른 작업에서 저장·로드 상한을 `STAGE_COUNT + 1`로 바꾸고 `scripts/online_transport.gd:879`의 수신 허용 범위도 변경했다. 실행 미검증.
- 기존 저장에 완료 정보가 없으면 새 코드만으로 과거 완료를 복구할 수 없다.

#### 보스전 자체에서 끝나지 않는 경우는 별도

- `scripts/adventure_stage.gd:546` `_door_open()`: 보스 상태가 `defeated`일 때 출구를 허용.
- `scripts/adventure_stage.gd:2070`: Host가 실제 출구 Area 접촉을 검사.
- `scripts/online_transport.gd:2230` `accept_adventure_exit()`: 두 사람 모두 입장하고 마지막 구역이면 최종 Clear.
- **보스 격파만으로 끝나는 구조가 아니라 두 사람 모두 출구에 들어가야 한다.**
- 정적 조사에서 이 런타임 경로의 실패 원인은 확정하지 못했다. 사용자의 증상이 선택 화면 표시인지 실제 Clear 미발생인지 구분해 확인해야 한다.
- 조사 도중 채팅에서 ‘다음 구역이 있으면 문을 막는 역조건’이라고 설명한 것은 Codex의 오독이었다. 재확인 결과 `scripts/adventure_stage.gd:555`는 다음 구역 데이터가 **없을 때** 막는 정상 조건이다. 해당 주장은 철회했으며 결함 목록에 포함하지 않는다.

### U05 [P2] 9-1 벽 밑 바닥 없음

- 기존 `scripts/adventure_rules.gd:429`의 바닥은 x=1100에서 끝나고 x=1160에서 재개해 벽 아래 60px가 비었다.
- 조사 중 반영: 현재 같은 구역의 `scripts/adventure_rules.gd:428` 부근에서 전체 폭 바닥과 벽을 따로 두도록 다른 작업이 수정했다.
- 실행·충돌 체감 미검증.

### U06 [P3] 9-1 가시가 바닥 위에 보여야 함

- 원인: `scripts/adventure_stage.gd:1026` 부근 함정 그리기가 바닥 위 가시에도 아래로 긴 구덩이 배경을 붙였다.
- 조사 중 반영: 다른 작업에서 구덩이 배경의 표시 조건을 제한했다. 바닥 위 가시와 구덩이 가시를 구분하는 변경.
- 실제 모양 및 시각/충돌 일치 미확인.

### U07 [P3] 8-3 분신 장치 하나 삭제

- 원인: `scripts/adventure_rules.gd:418`의 장치 데이터가 두 개였다.
- 한 기계를 두 사람이 함께 쓰는 처리는 `scripts/adventure_stage.gd:3748` `_make_clone()`에 이미 있다.
- 조사 중 다른 작업에서 장치 하나로 변경했다. 동시 생성·서로 겹친 생성 결과는 실행 미검증.

### U08 [P3] 개발자 모드에서 9-3 직접 이동

- 원인: 모든 보스 구역을 막는 공통 조건. 9-3은 앞 구역의 대포 설정을 요구하지 않는다.
- 수정 위치: 메뉴 생성 `scripts/adventure_stage.gd:1506`, 요청 검증 `scripts/online_transport.gd:2194` `can_dev_jump()`.
- 조사 중 다른 작업에서 양쪽에 Stage 9 예외를 반영했다. 메뉴만 바꾸면 검증에 막히므로 둘 다 필요하다.
- 직접 진입 실행 미검증.

### U09 [P2] 공통 입력창 커서가 맨 앞으로 감

| 경로 | 조사 근거 | 수정·확인 방향 |
| --- | --- | --- |
| 싱글 퍼즐 수식 | `scripts/graph_editor.gd:1843` 식 대입, `:1880` 포커스·전체 선택. 끝 커서 지정 없음 | 창 열기·재진입 때 포커스/편집 시작 후 끝 커서 지정. 전체 선택 정책도 함께 대조 |
| 멀티 퍼즐 수식·범위 | `scripts/coop_stage.gd:532` 그래프 선택은 끝 커서 지정 없음. `:483` 수정 단축키에는 끝 커서 지정 있음 | 같은 입력창인데 진입 경로마다 다른 처리 통일 |
| 싱글 퍼즐 적분 C | `scripts/graph_editor.gd:3103` 0 대입, `:3105` 포커스·전체 선택 | C 초기값 대체와 끝 커서 정책 대조 |
| 멀티 퍼즐 적분 C | U02·U03 | 즉시 입력과 끝 커서를 함께 처리 |
| 싱글·멀티 모험 공용 창 | `scripts/adventure_edit_window.gd:105`에 이미 끝 커서 지정. 이후 `:114` 포커스, `:116` edit 호출 | 편집 시작 후 최종 커서 지정 순서로 정리할 후보. 실제 재초기화 원인은 미재현 |

- 최초 조사 종료 시점: 경로별 수정 필요. 모험 창까지 같은 단일 원인이라고 단정하지 않는다.
- ‘항상 끝’ 정책을 문자 입력마다 강제하면 현재 `sin()` 등의 괄호 안 자동 입력 기능도 바뀐다. 창 열기·재진입과 함수 버튼 삽입 정책을 구분해야 한다.
- 관련 버튼 삽입: `scripts/adventure_edit_window.gd:134`, `scripts/coop_stage.gd:298`, `scripts/graph_editor.gd:1122`.

### U10 [P2] 플레이어가 F 들기 등의 안내를 가림

- 원인: 안내가 World의 일반 Label이고 앞쪽 표시 순서가 보장되지 않는다. 몸·물체·안내의 겹침을 피하는 배치도 없다.
- 싱글: 생성 `scripts/single_adventure_stage.gd:1822` `_world_hint()`, 배치 `:2357`.
- 멀티: 생성 `scripts/adventure_stage.gd:300`, 물체 안내 배치 `:4463`, 장치 안내 배치 `:4559`.
- 수정 방향: 안내 전용 표시 순서, 몸·머리 위 물체와 겹치지 않는 배치, 화면 끝 보정.
- UX-4의 좌상단 키 안내 흐려짐은 이 문맥 안내와 다른 요소다.
- 최초 조사 종료 시점: 미수정. 현재 재대조 필요.

### U11 [P1] 바람·자동이동 그래프를 타면 벽 통과

- 싱글 자동이동: `scripts/single_adventure_stage.gd:2692`에서 `player.position` 직접 변경.
- 싱글 바람: `scripts/single_adventure_stage.gd:3254`에서 같은 방식.
- 멀티: `scripts/adventure_stage.gd:2759`에서 몸 좌표 직접 변경.
- 멀티 보조 검사 `_ride_blocked()`는 `scripts/adventure_stage.gd:2654`에서 collision mask `2`만 사용해 상대 플레이어만 확인한다. 벽·지형 레이어 `1`은 빠진다.
- 공용 몸 `scripts/coop_player.gd:160`의 승차 경로는 일반 이동 계산을 거치지 않고 반환한다.
- 수정 방향: 실제 CharacterBody2D 몸의 이동 경로에 대해 물리 충돌 처리. 목적지 겹침 검사만 붙이면 얇은 벽을 한 틱에 넘어가는 경우를 막지 못한다. 탑승 그래프만 적절히 예외 처리하고 벽·차단막·다른 몸·물체 상단과의 규칙을 명시해야 한다.
- 멀티는 Host 계산과 Client 예측/재생에 같은 규칙이 필요하다. 실제 네트워크 동작 변경 시 프로젝트 검증 규칙 적용 대상.
- 최초 조사 종료 시점: 미수정. 현재 재대조 필요.

### U12 [P2] 싱글 모험 공이 옛 방식

- 싱글 `scripts/single_adventure_stage.gd:1873`: 공을 옆 목표점으로 끌며 점프·내리막 등에 놓는다.
- 멀티 `scripts/adventure_stage.gd:3082`: 머리 위 들기, `:3153` 놓기/던지기, `:3507` 차기.
- 수정 범위: 상호작용뿐 아니라 물성·밀기 감속·안내·깃발 복원·전선 절연·압력판·연결 문을 함께 대조해야 한다.
- 문서상 멀티만 먼저 변경했던 의도적 차이였다(`docs/multi_adventure_world3.md` 공 변경 절). 싱글의 고장으로 단정할 사안은 아니지만 사용자는 통일을 원한다.
- 최초 조사 종료 시점: 미수정. 현재 재대조 필요.

## 3. 움직이는 장애물의 멀티 퍼즐 이식

| 종류 | 싱글 구현·기본값 | 멀티 적용 현황/필요 사항 |
| --- | --- | --- |
| 수평·수직 왕복 | `scripts/moving_hazard.gd:20`. 기본 거리 180px, 속도 75px/s, pingpong | `coop_hazard.gd`가 이미 상속. `scenes/coop_stage_6.tscn:172`에 수직 200px·120px/s 장애물 존재 |
| 원운동 | `scripts/orbit_hazard.gd:30`. 중심·반지름·시작 각도·방향·주기 | 멀티 접촉 어댑터, Host 기준 진행 시각, 궤도 표시 필요 |
| 순차 출현 | `scripts/blink_hazard.gd:6`. 숨김 1.5초 → 경고 1초 → 활성 1.25초 | Host 확정 단계·지점·시작 tick, 활성 때만 실제 충돌, 활성 전환 때 기존 겹침 확인 필요 |

### 이식 시 필요한 동기화

1. 장애물 ID와 맵 파라미터를 양쪽에서 동일하게 유지.
2. Host 시작 tick·진행 시각으로 위치/단계를 계산. Client의 독립 `elapsed += delta` 누적에 의존하지 않기.
3. Death 판정은 `scripts/coop_stage.gd:1166`의 Host 실제 Area 접촉과 공동 리셋을 재사용.
4. 공동 Death·EDIT 복귀·Pause·재개에서 위치·단계도 함께 복원.
5. `scripts/coop_stage.gd:415`의 `get_script() == COOP_HAZARD` 등록 검사는 새 하위 스크립트를 놓치므로 등록 방식 보완.
6. 싱글 위험물을 그대로 붙이면 `scripts/hazard.gd`가 player 그룹·die()를 찾는다. 멀티는 coop_players·Host 공동 리셋으로 연결.
7. 단순 왕복부터 기존 기반으로 확장하고, 원운동/순차 출현도 순수 경로·단계 계산을 재사용하는 것이 적절하다. 싱글 Death 흐름 전체를 복사할 필요는 없다.

## 4. 싱글·멀티 기능 비교표

기본적으로 싱글·멀티 **모험** 비교다. 퍼즐 전용 기능은 별도로 표시했다. ‘최신’은 구현 발전 방향이며 자동 통일 기준이 아니다. 아래 모든 경로는 최초 조사 시점의 file:line이다.

| 기능 | 싱글 구현(file:line) | 멀티 구현(file:line) | 규칙·수치 차이 | 어느 쪽이 최신 | 하나로 맞출 때의 위험 |
| --- | --- | --- | --- | --- | --- |
| 상자 | `scripts/single_adventure_stage.gd:1841` | `scripts/adventure_stage.gd:3067` | 크기40·들기높이39·밀기120·공중던지기(380,-260) 공통. 멀티 Host 강체·Client 표현/예측 | 핵심 동등 | 소유권 경쟁·들기 예측·상자 위 탑승 |
| 공 | `scripts/single_adventure_stage.gd:1873` | `scripts/adventure_stage.gd:3406` | 싱글 옆끌기·감속1.2·반발.05·이동75%. 멀티 머리위·감속.35·질량.6·반발.45·이동90%·차기320·던지기(460,-300) | 멀티 | 싱글 판/전선 퍼즐 해법·난이도 변경 |
| 분신 | `scripts/single_adventure_stage.gd:4500` | `scripts/adventure_stage.gd:3748` | 싱글1개, 멀티 각자1개. 생성 상승320 공통. 멀티 소유자별 교환·공유 기계 | 멀티 다중 사용자 확장 | 교환 상태·충돌 예외·소유권 |
| 연결 문 | `scripts/single_adventure_stage.gd:4341` | `scripts/adventure_stage.gd:2539` | 최소 출구속도250 공통. 멀티9-3 연결 짝 변경 | 멀티 확장 | 출구 막힘·든 물체·예측과 짝 변경 시점 |
| 바람 | `scripts/single_adventure_stage.gd:3237` | `scripts/adventure_stage.gd:2714` | 속도300·포착22·높이-18 공통. 몸 직접 좌표 이동 | 동등, 공통 결함 | 벽 충돌 수정 시 승차·이탈·예측 변화 |
| 자동이동 | `scripts/single_adventure_stage.gd:2662` | `scripts/adventure_stage.gd:2714` | 속도400·끝 이탈(200,-230)·재탑승12tick 공통 | 동등, 멀티 상대 몸 차단 추가 | 급경사·끝점프·벽 충돌·보정 |
| 레버 | `scripts/single_adventure_stage.gd:1651` | `scripts/adventure_stage.gd:2466` | F 전환 공통. 멀티 Host 접촉검증·지연 여유 | 멀티 동기화 확장 | 중복 요청·동시 조작 |
| 압력판 | `scripts/single_adventure_stage.gd:2164` | `scripts/adventure_stage.gd:4494` | 몸·분신·물체가 누름. 멀티 상자는 carrier==0 명시 | 병렬 구현 | 들고 있는 물체·리셋 직후 겹침 |
| 차단막 | `scripts/single_adventure_stage.gd:2175` | `scripts/adventure_stage.gd:4510` | 싱글 조건해제 즉시 닫힘. 멀티 플레이어 안에 있으면 지연, any 조건 지원 | 멀티 안전처리 확장 | 끼임·의도한 압사·물체로 문 유지 여부 |
| 전선·절연 | `scripts/single_adventure_stage.gd:3074` | `scripts/adventure_stage.gd:4745` | 조각별 전파·상자/공 절연. 멀티 보스 파손/복구 추가 | 멀티 확장 | 물체 위치 차이가 전원·감전 차이로 연결 |
| 전기 탑 | `scripts/single_adventure_stage.gd:2980` | `scripts/adventure_stage.gd:4596` | 단자 도달 .25단위 공통. 멀티 공격 탑·보스 회로 | 멀티 확장 | 일반 전원과 공격 탑 규칙 혼합 |
| 대포 | `scripts/single_adventure_stage.gd:4133` | `scripts/adventure_stage.gd:6021` | 싱글 F 과녁 발사. 멀티 보스 1/2/3 공격·4초 공유 재장전 | 용도별 분기 | 과녁 퍼즐과 보스전 규칙 변화 |
| 폭탄·발사대 | 해당 없음 | `scripts/adventure_stage.gd:4040` | 속도620·최대비행180tick·복귀90tick·발사대별 재장전240tick | 멀티 전용 | 상자 상태값·장전·폭발·보스 피격 |
| 화살 | `scripts/single_adventure_stage.gd:2196` | `scripts/adventure_stage.gd:700` | 싱글 물체/든상자 차폐·분신 피격. 멀티 일반 화살 지형mask1·플레이어 판정. 보스 조준탄 그래프 예외 | 우열 없음, 불일치 | 보호 수단·분신 희생·보스 난이도 |
| 방어 | `scripts/single_adventure_stage.gd:2266` | `scripts/adventure_stage.gd:863` | 공용 adventure_defense. 먼저 누른 한 방향·반경70·구역각52.5도 | 공용 최신 | 입력 차단·중력 방향·원격 표시 |
| 퍼즐 아이템 | `scripts/graph_editor.gd:2924` | `scripts/coop_stage.gd:1448` | 미분·적분·중력. 싱글 작업 중 정지 흐름, 멀티 세계 진행·획득자 사용·양쪽 그래프 대상 | 모드별 의도 | 정지·소비·동시 변형·리셋 |
| 편집점 | `scripts/single_adventure_stage.gd:939` | `scripts/adventure_stage.gd:1672` | 창 공용. 멀티 점별 편집 소유권·Host 확정·상대 미리보기 | 공용UI+멀티 확장 | 몸 정지·취소·동시 요청 |
| 도화선(fuse) | `scripts/single_adventure_stage.gd:2949` | 미구현 | 싱글도 현재 모양·비고체 역할, 점화/연소 없음 | 싱글 준비 역할 | 삭제 금지. 폭탄 심지 그림과 게임 규칙 fuse 혼동 금지 |
| 다이얼·수리 | `scripts/single_adventure_stage.gd:3562` | `scripts/adventure_stage.gd:5282` | 계수 .5단위 등 기본 조작 유사. 멀티 조작 소유권·Host 상태 | 멀티 확장 | 반복 입력·취소 시점·미리보기 |
| A/B 그래프 | `scripts/single_adventure_stage.gd:3691` | `scripts/adventure_stage.gd:5234` | 조건별 실체/점선. 몸 겹침 때 전환 제한 | 병렬 구현 | 물체·분신 포함 범위·끼임 |
| 부서지는/범위 그래프 | `scripts/single_adventure_stage.gd:2534`, `:2813` | 해당 장치 없음 | 부서짐 대기60tick·범위조절 .5단위 | 싱글 전용 | 조각·범위 상태 동기화 필요 |
| 중력/미적분 장치 | `scripts/single_adventure_stage.gd:3781`, `:3886` | 모험 장치 없음. 멀티 퍼즐 아이템만 존재 | 장치 조작과 소모 아이템 별도 규칙 | 싱글 전용 장치 | 이름만 보고 아이템 흐름과 합치지 않기 |
| 체크포인트·복원 | `scripts/single_adventure_stage.gd:2365` | `scripts/online_transport.gd:2249` | 싱글 깃발 snapshot, 멀티 공동 구역 시작 복귀 | 모드별 의도 | 그래프·장치·물체·분신 복원 범위 |

### 재장전 규칙 보충

`scripts/adventure_stage.gd:4150`은 폭탄 발사대 해당 번호만 재장전한다. `:5515` 발전기 공격과 `:6042` 대포 공격은 세 키가 재장전을 공유한다. `:5735`에도 발사대별 재장전이 사용자 피드백으로 명시돼 있다. 따라서 폭탄 발사대별 재장전을 ‘공유 재장전 누락 버그’로 고치면 안 된다. `:3957`의 ‘세 키 함께’ 주석은 실제 동작보다 오래된 설명이다.

## 5. 추가 결함·불일치

### A01 [P2] 기존 멀티 퍼즐 이동 장애물의 독립 시각

- `scripts/moving_hazard.gd:23`은 각 PC에서 elapsed를 누적한다.
- `scripts/coop_stage.gd:1216`은 활성 여부·Host monitoring만 적용한다. 장애물 진행 시각의 공유가 없다.
- Host/Client 시작·Pause 수신·리셋 시점 차이가 위치 차이로 남을 구조다. 실제 차이 크기는 미측정.
- Stage 6에 이미 움직이는 장애물이 있으므로 신규 이식 때만의 문제가 아니다.

### A02 [P2] 멀티 물체는 싱글과 같은 화살 차폐물이 아님

- 싱글 `scripts/single_adventure_stage.gd:2218`은 든 상자도 차폐.
- 멀티 `scripts/adventure_stage.gd:740` ray mask는 1이며 물체 레이어16 제외. `:819` 이후 피격도 플레이어만 검사.
- 같은 그림의 상자·공에 서로 다른 기대가 생긴다. 통일 여부는 규칙 결정이 필요하며 모든 현재 맵에서 곧바로 진행 불가라는 뜻은 아니다.

### A03 [P3] 멀티 분신은 화살 피격 대상에서 제외

- 멀티 `scripts/adventure_stage.gd:3796`은 낙사·창·가시·전기·함정을 확인하지만 화살은 확인하지 않는다.
- 싱글 `scripts/single_adventure_stage.gd:2225`는 분신도 맞는다.
- 현재 맵 조합에서 영향은 제한적이다. 향후 장치 조합 때 피격·공동 Death 규칙 확정 필요.

### A04 [P2, 추정] 멀티 차단막이 분신·상자·공 안에서 닫힐 가능성

- 닫힘 지연 `scripts/adventure_stage.gd:4523`은 활성 플레이어 둘만 검사한다.
- 분신·물체는 안전 검사 대상이 아니다. 실제 끼임·탈출 가능성·사망 결과는 실행 미확인.
- ‘조건 해제 시 물체를 밀어냄/기다림/파괴함’ 중 의도한 규칙을 먼저 정할 대상.

### A05 [P3] 멀티 퍼즐 마지막 완료 저장도 같은 상한 문제

- `scripts/puzzle_progress.gd:14`, `:21`도 이전에는 STAGE_COUNT까지만 저장.
- 조사 중 다른 작업에서 +1 방식으로 수정했다. 실행 미검증.
- 과거 완료가 기존 저장에 남지 않은 경우 자동 복원 불가.

### A06 [P3] AGENTS의 사용 중단 설명과 현재 구현 충돌

- `AGENTS.md:23`: coop_graph_rules.gd는 쓰이지 않는다고 설명.
- 현재 `scripts/coop_stage.gd:15`, `scripts/online_transport.gd:81`은 실제로 사용한다.
- 레거시 Co-op과 현재 멀티 퍼즐을 구분해 문서를 정리해야 한다. 이번 조사는 사용자가 멀티 퍼즐을 명시했으므로 해당 코드를 읽었다.

## 6. 별도 UI/UX 개선 후보

사용자의 추가 요청에 따라 채팅으로 보고한 후보다. 구현하지 않았다. 확정된 코드 불일치와 화면 확인이 필요한 후보를 구별한다.

| ID / 우선도 | 개선 후보 | 근거·확인 위치 |
| --- | --- | --- |
| UX01 [P2] | 적분 창을 열자마자 C 입력 가능하게. 포커스·편집 시작·끝 커서를 함께 처리하고 Tab 필수 단계를 제거 | `scripts/coop_stage.gd:1461`, U02·U03 |
| UX02 [P3] | 문맥 안내의 글자 크기·표시 순서 통일. F 안내18px, 일부 탑15~16px, 퍼즐 대상버튼14px | `scripts/coop_stage.gd:1472`, `scripts/adventure_stage.gd:304`, `:4613` |
| UX03 [P3] | 멀티 바람 역할 안내 추가. 탑이 있을 때 Ctrl+Q/W만 표시해 7-2의 Ctrl+R을 이 안내에서 배울 수 없음 | `scripts/adventure_stage.gd:1428` |
| UX04 [P3] | 싱글 미적분 장치 안내를 손잡이/다이얼/수리에서 분리. F 미분/적분, F+↓ 초기화 등 실제 조작 표시 | `scripts/single_adventure_stage.gd:1323`, `:2340` |
| UX05 [P3] | 몸 근처에서 좌상단 안내 전체가 15%로 흐려지는 정책 재검토. 접기·이동·현재 장치 한 줄 안내 후보 | `scripts/adventure_art.gd:234`. 공간은 보이지만 필요한 순간 글자 읽기 어려울 수 있음 |
| UX06 [P3, 추정] | 긴 F 안내의 화면 가장자리 잘림 방지 | `scripts/adventure_stage.gd:4462` 폭480·몸 중심 배치, 화면 끝 보정 없음. 좌우 끝·확대 상태 실제 확인 필요 |
| UX07 [P3] | 보스 격파 후 ‘두 사람 모두 탈출구로’와 입장 인원 표시 | `scripts/adventure_stage.gd:5830`. 격파와 Clear 조건 차이를 알려 오해 감소 |
| UX08 [P3] | 공 안내와 실제 방식 일치. 싱글 끌기를 일반 ‘누르는 동안 들기’와 구분 | `scripts/single_adventure_stage.gd:1322`. 공 규칙 통일 전에도 안내 개선 가능 |

## 7. 게임 요소 규칙 문서 목차 제안

새 지속형 GOAL/PLAN이 아닌 참조 문서 제안이다. 최초 조사 때는 목차만 제안했으며, 저장 시점에는 다른 작업에서 docs/rules/가 생성 중이다. 기존 파일과 중복 생성하지 말고 비교한다.

| 제안 파일 | 필요한 항목 |
| --- | --- |
| `docs/rules/README.md` | 모드별 적용표, 구현 근거 링크, 확정/미정/미구현, 변경 시 갱신 기준 |
| `docs/rules/items.md` | 미분·적분·C·중력, 대상 그래프, 획득·소비·공유, 미지원 식, Pause·Death·R 복원 |
| `docs/rules/interactions.md` | F 우선순위, 상자·공 들기/놓기/던지기/차기, 연결 문, 분신·C 교환, 레버·압력판·차단막 |
| `docs/rules/graphs-and-devices.md` | 그래프 종류와 역할 구분, 편집점, 바람·자동이동, 전선·탑·절연, 다이얼·수리·A/B, 도화선 보존·향후 점화 규칙 |
| `docs/rules/combat.md` | 화살 차폐·피격 대상, 방어 방향·반경, 대포·폭탄·발사대, 보스별 재장전·패배·격파·출구 |
| `docs/rules/physics.md` | 단위·레이어/mask, 몸 크기·이동·점프·경사, 물체 물성, 운반·바람·자동이동 수치, 충돌 예외 |
| `docs/rules/map-authoring.md` | 좌표·바닥/벽 연결, 가시 방향·지지면, 장치 ID·조건 참조, 문 출구 여유, 분신 생성 공간, 체크포인트, 개발자 진입 의존성 |
| `docs/rules/controls-and-focus.md` | 네 모드 키표, 재설정·충돌·저장 이전, 창별 입력 우선순위, 포커스·커서·함수 버튼, 문맥 안내 |
| `docs/rules/multiplayer-sync.md` | Host 판정/Client 예측/표시, tick·상태 형식, session/load/transition/attempt, 장치 소유권, 위험물 시각, 리셋·Pause·재접속, 검증 환경 |

## 8. 검증 범위와 남은 확인

- 수행: 문서·코드·Scene 정적 대조, 관련 호출·상태 경로 조사, 외부 작업 diff 확인, git diff --check.
- 미수행: 테스트, Godot 실행, 문법 검사, 캡처, localhost/LAN/인터넷 검증.
- 직접 확인 필요: 벽 충돌 수정 후 물리 감각, 입력창 실제 타이핑·포커스·커서, 안내 겹침·가독성, Host/Client 일치, 9 클리어 화면과 완료 저장.
- 코드가 조사 중 계속 바뀌었으므로 현 작업본의 결함 잔존 여부는 Claude 비교 단계에서 다시 확인해야 한다.
- Codex 작성 파일: 이 보고서 하나. CURRENT/STATUS/AI_WORKLOG는 분석 보고서 저장만으로 갱신하지 않았다.
