# Graph Escape — 현재 상태

초기 확인일: **2026-10-01**. 당시 기준 코드: `4384be4` (`Complete UI, domain, item, and navigation fixes`). 문서 정리 시작 시 Git tracked 변경은 없었다. 아래에서 **구현 확인**과 **당시 자동 실행**, **직접 확인 필요**를 구분한다. 최신 상태는 다음 2026-10-05 절을 우선하며, 그 아래 초기 요약과 날짜별 완료/실패 이력은 당시 기록으로 보존한다.


## 2026-10-10 — B9d 퍼즐 모드 별점·단계별 힌트 (Claude 구현)

**퍼즐 모드에 별점 3개(클리어 창·스테이지 선택)와 전구 버튼으로 여는 3단계 힌트(편집 화면 오른쪽 패널)를 넣었다. 저장 형식·진행 방식·물리 변경 없음. SP 22종 PASS, 2해상도 렌더 확인. 네트워크 변경 없음, Codex Review 전, commit/push 없음.** 사용자 지정 Batch B9(B9d), Owner Claude, Review Codex.

- 사용자 결정(2026-10-09): ★1 클리어, ★2 코인 모두, ★3 코인 모두 + 추천 그래프 수 이하(= 점수 100). 힌트는 버튼으로 1단계씩, 별점에 영향 없음. 힌트 버튼은 글자 대신 전구 아이콘.
- **별점**: `stage_progress.gd` `stars_for`·`star_text`. 기존 기록(클리어 여부·최고 코인·최고 점수)에서 정확히 계산되므로 저장 값을 늘리지 않음(점수 100 = 코인 모두 + 추천 그래프 수 이하). 클리어 창 제목 아래 큰 별(코랄)과 기준 한 줄, 스테이지 카드 "01  ★★☆", 상세 패널 "별점" 줄.
- **단계별 힌트**: `StageData.hint_steps`(2·3단계), 1단계는 기존 `hint`. 편집 중 오른쪽 패널에 별점 목표(★~★★★ 기준)와 전구 버튼, 누를 때마다 "힌트 n" 한 단계씩 공개, 마지막 뒤 전구 숨김. 실행 중에는 숨김. 열린 단계는 같은 스테이지에서 유지(다시 하기·R·처음부터), 다른 스테이지로 가면 닫힘. 전구는 UI 팩에 그림이 없어 버튼 안에 직접 그림(새 에셋 없음).
- **힌트 내용**: 2단계 = 만드는 방법, 3단계 = SP 검사가 실제 입력으로 코인 모두 클리어를 확인한 예시 수식(x 범위·아이템 포함). 3·6·7·8은 검사된 코인 모두 풀이가 그래프 2개라 예시에 "★★★는 그래프 1개로 도전"을 붙임(그래프 1개 풀이는 검사로 확인되지 않아 제시하지 않음).
- 검사: post_play_fix에 별점 계산·16개 힌트 3단계·전구 단계 공개·실행 중 숨김·클리어 ★★★·다시 하기 후 유지·다른 스테이지 초기화 추가. 검사용 저장 대체 스크립트(tests/ui_progress_fixture.gd)에 별점 함수 전달 추가. 빈 오른쪽 패널 크기 검사(fix·ui)는 새 힌트 칸 높이만큼 허용.

| 검증 (Godot 4.7.2, headless) | 결과 |
| --- | --- |
| SP 22종(stage_16 `--fixed-fps 60`) | 22/22 PASS(1회차: 대체 스크립트에 별점 함수 없음·패널 크기 검사 2건 → 수정 후 PASS) |
| 편집(스테이지 5·16 힌트 3단계)·클리어 별·스테이지 선택 렌더 1280×720·1900×960 | 잘림·겹침 없음 |
| `git diff --check` | PASS |

- 사용자 직접 확인 권장: 힌트 문구가 적절한지(특히 2단계 설명), 전구 아이콘 모양, 클리어 별 표시.
- Codex Review 1차 [P2] 수정: 스테이지 카드는 저장된 코인 총수, 상세는 현재 스테이지 코인 수로 별점을 계산해 기록이 없거나 예전 배치(3/3)일 때 카드·상세 별이 달랐다 → 카드·상세 모두 현재 스테이지 코인 수 하나로 계산(카드의 "코인 n/m"도 같은 총수). 검사 추가(저장 총수 0·3에서 카드·상세 모두 ★☆☆). 함께 고친 것: current_fix `--phase=10`의 "확정 뒤 그래프 추가 버튼 Focus" 기대값이 B9a 마우스 전용 정책(확정 뒤 Focus 해제)과 달라 실패 → 기대값을 Focus 없음으로. post_play_fix·ui·fix·current_fix(기본·phase 10)·stage_preview_grid·home PASS, `git diff --check` PASS.

## 2026-10-09 — B9c 퍼즐 모드 창 정리 (Claude 구현)

**퍼즐 모드의 일시정지·클리어·아이템 창(미분·적분·적분 상수·중력)·스테이지 선택을 멀티 모험 모양(크림 창, Navy 글자·테두리, 주 버튼은 코랄)으로 바꿨다. 버튼은 마우스, 키는 ESC·Enter만 추가. 진행 방식·물리 변경 없음. 관련 SP 16종 PASS, 2해상도 렌더 확인. 네트워크 변경 없음, Codex Review 전, commit/push 없음.** 사용자 지정 Batch B9(B9c), Owner Claude, Review Codex.

- 사용자 결정(2026-10-09): 스테이지 선택은 4×4 격자·미리보기 유지하고 모양만, 클리어는 Enter = 다음 스테이지(마지막이면 다시 하기), 일시정지는 ESC = 계속하기(일시정지에 Enter 동작 없음), 중력 방향은 방향키만 유지(마우스 클릭 없음).
- **스테이지 선택**: 카드·시작·뒤로 모두 Focus 없음(마우스 클릭). 선택 카드는 코랄 테두리, 잠긴 카드는 회색 바탕(모험 카드와 같은 색). 키는 ESC = 뒤로, Enter = 시작(잠긴 스테이지는 무시). 방향키·Space 카드 이동 제거(B9a에서 남겨 둔 항목). 시작 버튼 글자는 "시작"(화살표 제거).
- **일시정지**: 크림 창 + Navy 테두리, "계속하기"(코랄)·처음부터·오디오 설정·스테이지 선택. ESC 동작은 기존 그대로.
- **클리어**: 모험 클리어 창처럼 코랄 테두리, 제목 "스테이지 n 클리어"(Navy 40), 기록 3줄(코인·사용한 그래프·점수), 버튼 다시 하기·다음 스테이지(코랄)·스테이지 선택. Enter = 다음 스테이지, 마지막 스테이지면 다시 하기(코랄). 다른 키(H·P·ESC·A 등)는 기존처럼 무시. 쓰지 않게 된 Focus 연결 코드와 상수(TITLE_FONT·COIN_UI_ICON) 제거.
- **아이템 창**: 미분·적분·적분 상수 버튼은 "취소"·"적용". 제목 Navy, 고른 그래프 칸은 코랄 테두리. 13~16 중력 방향 표시는 크림 칸 + Navy 화살표, 가운데 "방향키로 중력 선택 / 취소  ESC"(조작 변경 없음). 13 이전용 중력 창 글자의 W/A/S/D 표기를 방향만으로 정리.
- **사용자 피드백 후 수정(2026-10-09, Codex Review 전)**: 버튼 글자의 키 표시가 과하다는 지시로 모든 버튼에서 키·화살표 표시를 뺐다 — 퍼즐(시작·계속하기·다음 스테이지·확정·취소·적용, 스테이지 선택 뒤로 버튼은 화살표 없이 "뒤로"), 사용자 결정으로 멀티 모험도 함께(편집창 확정·취소, 3-2 대포 창 취소), Home "싱글플레이    →" → "싱글플레이". 사용자 추가 지시로 기존 Co-op 버튼의 키 표시도 제거(CANCEL·APPLY·RESUME·취소, 글자만, 검사 참조 없음 확인). 키 동작은 그대로. 키 안내 글(맵 왼쪽 위 안내, 모험 편집창 아래 안내줄, 13~16 중력 표시 "취소  ESC")은 버튼이 아니라 유지. post_play_fix·ui·current_fix·home·warm_ui·esc_navigation PASS, `git diff --check` PASS. 모험 쪽은 글자만 바뀌어 모험 검사는 생략(텍스트를 비교하는 검사 없음 확인).
- 검사 갱신: post_play_fix(스테이지 선택 키보드 탐색 검사 → 마우스 전용·코랄 선택·ESC/Enter 검사, 클리어 Enter → 다음 스테이지 추가), current_fix(방향키·Space 선택 → 무시 확인).

| 검증 (Godot 4.7.2, headless) | 결과 |
| --- | --- |
| 창 관련 SP 16종(post_play_fix·current_fix·ui·audio·fix·final_stage_reachability·warm_ui·stage_preview_grid·esc_navigation·blink_hazard·home·orbit_hazard·stage_14·15·16(`--fixed-fps 60`)·stage_minor_layout) | 16/16 PASS |
| 생략(창을 쓰지 않는 물리·배치 검사, 사용자 지시) | late_stage_cycle·stage_curve_layout·stage_layout·stage_pair_layout·wedged_jump·world_visual |
| 스테이지 선택·일시정지·클리어·미분·적분·적분 상수·중력 렌더 1280×720·1900×960 | 잘림·겹침 없음 |
| `git diff --check` | PASS |

- 사용자 직접 확인 권장: 클리어 직후 Enter(다음 스테이지), 스테이지 선택 클릭·Enter·ESC 감각, 창 색이 모험과 같게 느껴지는지.

## 2026-10-09 — B9b 퍼즐 모드 편집 UI (Claude 구현)

**퍼즐 모드 수식 창을 모험식(입력줄 옆 확정·취소, 마우스 키패드)으로 바꾸고, 그래프 목록에 빈 슬롯 칸과 맵 왼쪽 위 키 안내를 넣었다. 진행 방식·물리 변경 없음. SP 22종 PASS, 2해상도 렌더 확인. 네트워크 변경 없음, Codex Review 전, commit/push 없음.** 사용자 지정 Batch B9(B9b), Owner Claude, Review Codex.

- **수식 창**: 한 줄에 "그래프 추가/그래프 A 수정 · y = [입력줄] [취소 ESC] [확정 Enter]". 그 아래 x 범위 줄(오른쪽에 입력 안내), 마우스 키패드 2줄(1~0 x . + - * / ^ ( ) ⌫ sin cos tan sqrt abs exp log ◀ ▶ C, 모험 편집창과 같은 키). 키패드 버튼은 Focus를 받지 않아 타이핑은 계속 입력줄로 가고, 키패드로 넣어도 같은 실시간 미리보기·오류 표시를 쓴다. 창 높이는 맵 아래 빈 공간 안에서(1280×720·1900×960 모두 맵을 가리지 않음).
- **그래프 슬롯**: 아래 목록에 스테이지 최대 그래프 수만큼 A·B·C… 칸. 빈 칸은 "B   + 빈 칸", 누르면 그래프 추가. 실행 중에는 빈 칸을 숨김.
- **키 안내**(모험처럼 맵 왼쪽 위 반투명): 편집 중 "버튼은 마우스로 누릅니다 / P 실행 / H 도움말 · ESC 메뉴", 실행 중 "← → 이동 / ↑·Space 점프 / A S D F 아이템 / R 편집으로 / H 도움말 · ESC 메뉴".
- 고친 기존 문제: Stage 13 스킨이 취소 버튼을 "확정 버튼 옆 두 번째 칸"으로 찾던 것을 변수로 직접 찾게 함(버튼 줄 구성이 바뀌면 확정 버튼 글자가 바뀌던 위험).
- 검사 추가(post_play_fix): 키 안내 전환, 빈 슬롯 클릭 → 추가 창, 키패드로 sin(x)+1 입력·미리보기 유효, ⌫·C.

| 검증 (Godot 4.7.2, headless) | 결과 |
| --- | --- |
| SP 22종(stage_16 `--fixed-fps 60`) | 22/22 PASS(post_play_fix는 검사 추가 후 재실행 PASS) |
| 편집(키패드·슬롯)·실행(키 안내) 렌더 1280×720·1900×960 | 맵 가림·잘림 없음 |
| `git diff --check` | PASS |

- 사용자 직접 확인 권장: 키패드 클릭 감각, 빈 칸 클릭 추가, 키 안내 위치(맵 왼쪽 위가 스테이지에 따라 물체를 가리는지).
- Codex Review 1차 [P2] 수정: 추가/수정 창은 기존 수식을 전체 선택한 채 열리는데 키패드가 선택을 무시하고 커서 위치에 끼워 넣던 문제 → 선택이 있으면 키패드 입력·⌫가 선택 영역을 바꾸거나 지우고, ◀▶는 선택을 풀고 양 끝으로 이동. 검사 추가(전체 선택 상태에서 x 입력 → "x", ⌫ → 빈 칸). post_play_fix·ui·current_fix PASS, `git diff --check` PASS.

## 2026-10-09 — B9a 퍼즐 모드 조작·한글 (Claude 구현)

**퍼즐 모드(싱글)의 조작을 모험과 맞추고, 버튼을 마우스 전용으로 바꾸고, 싱글 화면을 한글로 바꿨다. 진행 방식(그래프 먼저 → 실행, R = 처음 편집으로)·스테이지·물리는 그대로. SP 22종 PASS, 싱글 화면 2해상도 렌더 확인. 네트워크 코드 변경 없음, Codex Review 전, commit/push 없음.** 사용자 지정 Batch B9(B9a), Owner Claude, Review Codex.

- 사용자 결정(2026-10-09): 퍼즐 모드는 싱글 형식 유지, UI 디자인은 멀티 모험처럼, 버튼은 ESC 같은 키를 빼고 마우스. 조작키는 모험과 통일. 편집 글자 단축키는 P(실행)만 남김. 재미 요소는 별점 3개·단계별 힌트를 B9d에서(Claude 해석: 지금은 넣지 않음).
- **조작**: 이동은 방향키만(싱글 플레이어가 모험용 입력 adv_left/adv_right를 읽음, 전역 move_left/move_right는 기존 Co-op 때문에 그대로), 점프 ↑/Space, 아이템 1~9 → **A S D F**, 중력 방향 선택은 방향키만, R = 편집으로(기존), ESC = 닫기·메뉴, H = 도움말, Enter = 수식 확정, P = 실행. G/E/A/C/D 단축키 제거.
- **마우스 전용 버튼**: 편집기가 만드는 모든 버튼(나중에 생기는 아이템 대상·인벤토리 칸 포함)이 Focus를 받지 않는다. 입력줄(수식·x 범위·적분 상수)은 그대로. 편집 창을 닫으면 Focus를 풀어 P·H가 바로 먹는다. 오디오 설정 화면은 Home과 같이 쓰는 키보드 탐색이라 그대로(닫을 때 Focus 없는 버튼으로는 돌려주지 않음).
- **한글화**: 편집(그래프 편집, 실행 P, 그래프 추가, 수정/삭제, x 범위·최소~최대, 오류 문구), 오른쪽 상태 패널(목표, 코인·그래프·점수·중력, 사용 중인 그래프), 도움말(수식·실행), 아이템 창(미분·적분·적분 상수·중력 방향, 적용·취소), 일시정지(계속하기·처음부터·오디오 설정·스테이지 선택), 클리어(스테이지 클리어·다시 하기·다음 스테이지), 스테이지 선택(스테이지 n, 잠김/클리어/도전 가능, 최고 코인·점수, 뒤로·시작), 16개 스테이지 제목(Stage → 스테이지)과 9의 "NEW MECHANIC" → "새 규칙". 그래프 이름은 퍼즐 모드에서 "그래프 A"(공용 GraphPlatform 기본값은 그대로).
- 범위 밖으로 둔 것: 스테이지 선택 화면의 키보드 카드 탐색(B9c 디자인과 함께), 편집 창·슬롯 디자인(B9b).
- 검사 갱신: 이동 입력 이름(SP 검사 11개), 아이템 키(A/S), 사라진 단축키·키보드 Focus 이동 검사를 마우스 클릭·키 무시 확인으로 교체(post_play_fix·audio), 한글 문구 비교(fix·ui·current_fix·stage_minor_layout).

| 검증 (Godot 4.7.2, headless) | 결과 |
| --- | --- |
| SP 22종(stage_16은 `--fixed-fps 60`) | 22/22 PASS(1회차 실패 3종은 검사 기대값 갱신 후 개별 재실행 PASS) |
| 싱글 화면 렌더(스테이지 선택·편집·실행 도움말·일시정지·클리어, 1280×720·1900×960) | 잘림·겹침 없음 |
| `git diff --check` | PASS |

- 사용자 직접 확인 권장: 실제 플레이에서 방향키 이동·A S D F 아이템·P 실행·마우스 버튼 감각, 편집 창을 닫은 뒤 P·H가 바로 먹는지.

## 2026-10-09 — 멀티 모험 B8 베타 안정화·회귀 (Claude 구현)

**SP 22종과 모험 검사는 이번에 다시 실행해 PASS, 온라인 MP 14종은 B7 실행 결과(PASS)를 쓴다(B7 이후 게임 코드 변경 없음, Codex 재실행도 PASS). 게임 코드는 바꾸지 않았고 검사 코드와 기록만 정리했다. Codex Review 전, commit/push 없음.** 사용자 지정 Batch B8, Owner Claude, Review Codex.

| 회귀 (Godot 4.7.2, headless, localhost) | 결과 |
| --- | --- |
| SP `tests/*.gd`(online 제외) 22종: audio, blink_hazard, current_fix, esc_navigation, final_stage_reachability, fix, home, late_stage_cycle, orbit_hazard, post_play_fix, stage_14, stage_15, stage_16(`--fixed-fps 60`), stage_curve/layout/minor/pair_layout, stage_preview_grid, ui, warm_ui, wedged_jump, world_visual | 22/22 PASS |
| 온라인 MP 14종(`.godot/mp8b2/b4_regress.ps1`) | PASS(B7 실행, 이후 게임 코드 변경 없음) |
| `online_coop_entry_validation`(MP5, 한글 준비 라벨 확인 추가) | 양쪽 PASS |
| 모험 검사 headless(검사 수정 후 3회) | 3/3 PASS, 종료 경고 없음 |
| `git diff --check` | PASS |

정리한 알려진 문제:
- 모험 검사 간헐 실패(접속 "Joined" 시간 초과): 원인 = Host가 오프라인 단위 검사를 마친 뒤 방을 여는데 Client는 0.7초 뒤 바로 접속해 연결 대기 시간이 먼저 끝남. 검사에서 Client가 접속 실패 시 1초 뒤 재시도(최대 6회). 게임 코드는 그대로.
- 모험 검사 종료 시 리소스 누수 경고: 종료 직전 효과음 재생 중이던 것이 원인 → 검사 종료 전에 효과음 정지.
- `online_lobby_validation`(MP2): 이름 없이 방 생성·둘 다 준비해도 로비 유지라는 MP5 이전 기대값이라 실패. 같은 흐름은 `online_coop_entry_validation`(회귀 14종 포함)이 확인하므로 수정하지 않고 대체됨으로 둔다. B7 한글 준비 라벨 확인은 coop_entry에 추가.
- `ui_progress_fixture.gd`는 검사가 아니라 저장 fixture(단독 실행 대상 아님). `stage_16_validation`은 `--fixed-fps 60` 필수(없으면 4분 안에 끝나지 않음).
- 기록 정리: CURRENT_PLAN B4·B5 행을 실제 상태(Codex Review 후 commit/push, 두 PC 확인 보류)로, B6a 후보(개발자 모드 전체 열람)를 B6b 구현으로 표시.

남은 것(이번 범위 밖·보류):
- 두 PC 확인(B4~B6, 계획상 B8 완료 기준에 포함): 사용자 결정으로 보류 유지. 다음 네트워크 동작 변경 전 또는 B10 전에 묶어서 확인.
- 한글 IME 이름 입력 문제: 사용자 결정으로 보류(기존).
- 기존 Co-op 비-headless Client 1900×960 창 정지(미진단, B10 범위).
- 모험 비-headless 캡처 실행은 이번에 다시 하지 않음(화면 변경 없음).
- SP 실행 로그의 로그 경로 생성 오류·종료 리소스 경고는 기존 환경 경고로 남는다(exit 0·PASS와 별개).

## 2026-10-09 — 멀티 모험 B7 한글화·UI 정리 (Claude 구현)

**Home·모드 선택·오디오 설정·온라인 접속/로비·모험 화면의 남은 영어 문구를 한글로 바꿨다. 모험 검사·MP 14종·오디오 검사 PASS(localhost), 바뀐 화면 1280×720·1900×960 렌더 확인. 네트워크 동작 변경 없음(문구만), Codex Review 전, commit/push 없음.** 사용자 지정 Batch B7, Owner Claude, Review Codex.

- 사용자 결정(2026-10-09): 범위 = 멀티·공통 화면(싱글 퍼즐 화면은 B9, 기존 Co-op 화면은 B10), 제목 로고 GRAPH ESCAPE만 영어, 키 이름(Q~U·Shift·ESC·Enter·Space 등)은 영어.
- 용어: Host → 호스트, Client → 참가자, Home → 홈, Ready/Not Ready → 준비 완료/준비 전, STAGE n → 스테이지 n, STAGE n CLEAR → 스테이지 n 클리어, WORLD 1 → 월드 1.
- 바꾼 곳: 온라인 접속 화면(제목 멀티플레이, 호스트/참가 탭, 표시 이름, IP 주소, 방 만들기/방 참가, 연결 확인, 뒤로, 로비 · 2인, 준비/준비 취소, 상태 줄 "UDP 7777 · 연결 전/호스트/참가자 · 연결됨/참가자 대기"), 연결·오류 안내(이름 규칙, 연결 성공/해제, 버전 불일치, 스테이지 로드 실패, 로드/전환·입력 확인 시간 초과), 오디오 설정(제목, 전체 음량/배경음/효과음, 음소거 켬/끔, 뒤로), Home 부제·ESC 안내, 모드 선택·모험 스테이지 선택·보스 선택 창의 Host 표기, 모험 클리어 문구, 인벤토리 아이템 표시 이름(gravity → 중력, 내부 id는 그대로).
- 그대로 둔 것: Co-op 전용 진행 안내(PLAY/EDIT 준비 등, B10), "기존 Co-op (검증용)" 버튼 이름, 수식(f(x)=g(x), y=x²)과 UDP 표기.
- 검사 문구 갱신: 로비 라벨(online_lobby_validation), 인벤토리 표시(모험 검사). 참고: online_lobby_validation(MP2)은 B7 이전 HEAD에서도 같은 위치(`Dictionary[int, bool]` 키 접근)에서 실패하는 기존 문제이며 MP 회귀 14종에 포함되지 않는다.

| 검증 (Godot 4.7.2, localhost) | 결과 |
| --- | --- |
| 모험 검사 headless | 양쪽 PASS |
| `run_pair -Headless` MP 14종 | PASS(replay·coop_rules 로그 확인) |
| `audio_validation.gd` headless | PASS |
| Home·모드 선택·온라인 접속·오디오 설정·모험 스테이지 선택 렌더(1280×720, 1900×960) | 겹침·잘림 없음 |
| `git diff --check` | PASS |

## 2026-10-09 — 멀티 모험 B6b 3-3 보스전 (Claude 구현)

**3-3 보스전을 구현했다(임시 구역 교체). 모험 검사 headless PASS, MP 14종 PASS(localhost), 3-3 화면 오프라인 렌더 확인. 새 신뢰 패킷(`adv_boss`·`adv_fire`)이 생겨 두 PC 확인 필요, Codex Review 전, commit/push 없음.** 결정 원장: SYNTHESIS U34.

- **배경**: 해 질 녘 하늘과 지평선의 마왕성(창 불빛). 3-2 대포 경로가 3-2와 같은 화면 위치에 그려지고, 각 경로 끝점에 마왕성 포구(번호 표시).
- **아군 대포**: 키 1·2·3 = 대포 1·2·3(누가 눌러도 Host가 판정), 재장전 4초 대포별 공용. 레이저는 경로 끝(포구)에서 시작점 쪽으로 0.4초에 날아오고, 먼 쪽은 가늘고 흐리게, 가까운 쪽은 굵고 선명하게. 보스에 닿으면 HP 1 감소, 그 뒤 경로는 날아가지 않음. **쏜 사람이 아닌 상대**가 레이저에 닿으면 사망(공동 부활). 함수가 없는 대포는 쏠 수 없음(회색 키).
- **보스**(좌표축 눈의 구슬): 여러 사인을 겹친 상하좌우 유동 이동, 마왕성 쪽(위)으로 갈수록 그림과 판정이 함께 작아짐(최소 0.5배). HP 6, 맞으면 흰 번쩍임·HP 칸 흔들림·효과음. 보스가 경로에 걸치면 경로 발광·HUD 키 아이콘 깜빡임·알림음.
- **보스 공격**(시작 3초 유예 뒤): 화살 4초마다 — 쏘는 순간 가장 가까운 플레이어 위치로 직선, 방어(Q~U)로 막힘. 레이저 8초마다 — 보스에서 바닥까지 내려오는 반투명 파형이 2초 동안 보스를 따라다니다 그 자리에 0.5초 발사, 방어 관통.
- **사망**: 보스전 중 어떤 사망이든 둘 다 3-3 시작점에서 부활하고 전투가 멈춤. Host 화면에 "3-2로 돌아가기 / 현재 스테이지에서 진행"(마우스), Client는 "Host가 고르는 중". 어느 쪽이든 보스 HP 6으로 초기화(진행은 3초 유예부터 다시, 3-2로 가면 대포 설정 유지).
- **처치**: HP 0이면 보스가 작아지며 사라지고 "마왕 격파!", 그때부터 탈출구가 보이고 들어갈 수 있음 → 둘 다 들어가면 Stage 3 Clear.
- 개발자 모드: 보스 화살·보스 레이저·아군 레이저 피격 무적(흰 번쩍임).
- HUD: 구역 이름 아래 "마왕" HP 6칸과 1·2·3 키(재장전 중 어두운 부채꼴이 줄어듦). 키 안내에 방어 키와 "1 2 3 대포 발사" 추가.
- 동기화: 보스 이동·공격 시각은 3-3 전투 시작 Host tick 기준 시간표로 양쪽이 계산. Host만 정하는 것(조준 화살 방향, 대포 발사·적중 위치, HP, 전투/선택/처치 상태, 재장전)은 신뢰 패킷 `adv_boss`(revision), Client 발사 요청은 `adv_fire`. 피격 사망은 기존 `adv_zone` → 부활 경로.
- 파일: 신규 [adventure_boss.gd](scripts/adventure_boss.gd)(시간표·이동·크기·파형·레이저 진행), [adventure_rules.gd](scripts/adventure_rules.gd)(3-3), [adventure_stage.gd](scripts/adventure_stage.gd)(마왕성·경로·보스·레이저·판정·HUD·선택 창), [online_transport.gd](scripts/online_transport.gd)(보스 상태·발사 요청·3-2 복귀).
- 검사: 단위(화살 4초·레이저 예고/발사 8초·원근 크기·파형 판정·레이저 진행), pair(전투 시작 HP 6·탈출구 닫힘 → 조준 화살 도착 → Client 키 1 발사가 Host 판정으로 돌아옴·재장전 중 재발사 없음 → 아군 레이저로 사망 → 양쪽 선택 창(Client는 버튼 없음) → 현재 스테이지 진행 HP 6 → 다시 사망 → 3-2 복귀·대포 유지 → 3-3 재입장 → 6회 적중 처치·양쪽 탈출구 열림).
- 자동 보완 1회: Client가 보스 상태를 거부(음수 재장전 값·cut −1이 정수 검사에 걸림) → 재장전은 "다시 쏠 수 있는 tick"으로 저장, cut −1 허용.
- 참고: 검사 종료 직후 효과음 재생 중이면 Godot가 리소스 누수 경고를 낸다(게임 동작과 무관). MP 회귀 집계에서 replay·coop_rules는 출력 문구가 달라 결과 칸이 비지만 각 로그에서 PASS 확인.

**사용자 로컬 플레이 후 수정(2026-10-09, 사용자 결정).** 위 항목 중 바뀐 것은 이 목록이 우선한다.
- **3-2 대포를 위로**: 대포 3대는 높은 통로(y 240) 아래에 매달려 기본 아래(270°)를 겨누고, 편집 아이콘·레버는 통로 위에서 조작. 왼쪽 지그재그 발판 4단(80px씩, 점프 약 103px)으로 올라감(오프라인 물리로 바닥 → 통로 도달 확인). 경로는 바닥에 닿거나 화면 밖으로 나가는 지점에서 잘리고, 화면 밖을 바로 겨누면 "경로 막힘".
- **3-3 레이저 방향**: 마왕성 벽의 포구(3-2 대포 자리, 위)에서 경로를 따라 **아래로** 0.2초에 내려오고, 아래로 올수록 굵고 선명(최대 24px, 기존 2배). 경로 안내선도 위는 가늘고 아래는 굵게.
- **아군 레이저**: 쏜 사람을 포함해 닿은 플레이어 모두 피격. 피격 시 양쪽 화면에서 흰 번쩍임(보스 피격처럼).
- **한 명만 살아도 클리어**: 보스전에서 맞은 플레이어는 회색 몸에 빨간 X로 그 자리에 단단한 장애물로 남고(밀리지 않음), 이동·ESC·발사·방어 불가. 남은 플레이어가 보스를 쓰러뜨리면 다시 일어남. 둘 다 쓰러지면 기존 공동 사망 → Host 선택.
- **보스 강화**(자료조사 반영, 사용자 선택): ① 공격 순서 무작위(전투 시작 tick 시드, 양쪽 같음, 3번 중 1번 꼴로 레이저) ② 공격 빈도 증가(1페이즈: 화살 후 1.75초, 레이저 예고 1.5초+발사 0.5초+쉼 0.5초) ③ 예고 강화: 화살 0.5초 전 보스 눈이 빨갛게 깜빡임 + 효과음, 레이저 예고 시작 효과음 ④ **HP 3 이하 2페이즈**: "마왕이 분노했다!", 더 빠른 공격과 화살 3갈래 부채꼴, HP 칸 진한 빨강. 시작 유예 2.5초.
- **방어**: 화살 구역(2스테이지·3-3)에서만 유지(사용자 선택). 플레이어 주변 Q~U 글자는 기본 숨김, **H**로 켜고 끔(키 안내에 표시).
- **2스테이지 화살과 그래프**: 막힘 유지(사용자 선택). 단 편집점을 겨냥한 화살은 그래프를 통과(편집자 보호 협동 유지).
- **개발자 모드**: 스테이지 선택에서 잠긴 스테이지도 입장 가능. ESC 메뉴(Host)에 구역 이동 버튼(1-1~3-2). 3-3은 3-2의 대포 설정이 필요해 이동 대상에서 제외.
- 자동 보완 1회: 화살 부채꼴 배열 타입 오류(코드 수정).
- **2차 로컬 플레이 후 수정(2026-10-09)**: ① 마왕 격파 뒤 날아오던 화살에 맞아 쓰러지던 문제 → 격파 후 모든 피격 무시, 남은 보스 화살 제거 ② 3-2 문은 대포 3대 모두 경로가 있어야 열림(잠긴 동안 회색 문, 닿으면 "대포 3대의 경로를 모두 정해야 열립니다") ③ 통로를 y 160으로 올림(발판 5단, 오프라인 물리로 도달 확인) → 3-3 포구도 위로, 대포 이름표는 대포 왼쪽. 모험 검사 headless PASS(검사: 문 잠김 확인 추가, 다운 검사 전 피격 기록 초기화), 3-2·3-3 렌더 확인. 네트워크 코드 변경 없음.
- **Codex Review 1차 수정(2026-10-09)**: Codex 재실행에서 모험 검사가 FAILED였다(2페이즈 확인 실패: 3-3 tick 0에서 적중 fixture가 돌아 `phase2` = 0). ① [P2] 새 방(세션 초기화)에서 `boss_revision`·`boss_state` 초기화(구역 전환은 유지) ② [P2] `phase2`는 최소 1로 저장(0 = 미진입), 첫 피격 15 tick 유예 제거(hit 0 = 피격 없음), 검사 fixture는 tick 20 이후·Collision 준비 뒤 실행하고 다운 여부를 먼저 확인, 대기 중 보스 공격에 먼저 쓰러지지 않게 fixture 판정 순간만 개발자 모드를 끔 ③ [P3] 적중으로 격파된 같은 tick에는 새 공격을 만들지 않음. 모험 검사 headless 3회 중 PASS 2회 — 나머지 1회는 Host 엔진이 스크립트 실행 전 시작 단계에서 종료(로그에 엔진 배너만, 코드 무관 추정)해 재실행 PASS. MP 14종 PASS(replay·coop_rules 로그 확인), `git diff --check` PASS.

| 검증 (Godot 4.7.2, localhost, 검사 포트 17777) | 결과 |
| --- | --- |
| 모험 검사 headless (B2~B6b, 수정 후) | 양쪽 PASS |
| 3-2·3-3 오프라인 렌더, 3-2 발판 오르기 오프라인 물리 | 확인 |
| `run_pair -Headless` MP 14종 (수정 후) | PASS |
| `git diff --check` | PASS |

- 두 PC 확인 필요: ① Client가 1·2·3을 눌렀을 때 발사 지연 감각 ② 보스 위치·공격 순서·레이저 시각이 두 화면에서 같은지 ③ 조준 화살(2페이즈 부채꼴)이 양쪽에서 같은 방향인지 ④ 한 명 다운(X) → 남은 사람 처치 → 부활, 둘 다 다운 → Host 선택이 Client에 맞게 반영되는지 ⑤ 개발자 구역 이동 ⑥ 처치 후 탈출구 → Stage 3 Clear.

## 2026-10-09 — 멀티 모험 B6a 개발자 모드·3-1·3-2 (Claude 구현)

**개발자 모드, 3-1 창 가시, 3-2 대포 설계(함수 버튼·레버 회전·파란 경로), 3-3 임시 구역을 구현했다. 모험 검사 headless·비-headless 캡처 PASS, MP 14종 PASS(localhost). 입력 패킷(`turn`)·상태 패킷(`dev`)이 바뀌어 두 PC 확인 필요, commit/push 없음.** Codex Review 1차 [P3](Client가 Stage Select 복귀 시 대포 설정을 유지) 수정: 상태 수신에서 `lobby`/`stage_select`이면 `_reset_cannons()`(구역 전환은 보존), 검사에 Client 함수·각도 초기화 확인 추가. 모험 검사 headless PASS, `git diff --check` PASS. Codex 재리뷰 전. 사용자 지정 Batch B6(B6a), Owner Claude, Review Codex. 결정 원장: SYNTHESIS U34.

- **개발자 모드**(Host만, 모험 스테이지 선택 화면·ESC 메뉴의 ON/OFF 스위치, Client는 보기만): 피격(화살·이후 레이저) 무적 — 몸에 닿은 화살은 사라지고 흰 번쩍임, 낙사·가시·창 사망은 그대로. 켜져 있으면 양쪽 오른쪽 위에 "개발자 모드 · 피격 무적". 저장하지 않음(새 방은 OFF). 상태 패킷 `dev`. 어제의 "같은 PC면 화살 끄고 경로만 표시"는 폐지(화살 항상 발사).
- **3-1 마왕성 가는 길**: 시작 바닥 → 36단위 가시 구덩이(그래프 영역) → 도착 바닥, 영역 위 천장(아래 향한 가시, 그리드 y_max 4). 창 가시 4묶음×3개(높이 2.0·4.2·1.2·3.0단위, 묶음별 시작 tick 0·100·200·50), 5초 주기(예비 동작 0.67초: 살짝 솟아 떨림 → 0.1초 만에 튀어나옴 → 1초 유지 → 0.33초 들어감). 고정 가시 사이에 창 묶음을 배치. 가장 높은 창(4.2)은 천장 아래 어떤 그래프도 넘지 못해 타이밍이 필요, 낮은 창은 물결 모양 그래프로 피할 수 있음(사용자: 사인이 아니어도 타이밍으로 탈출 가능하게). 창은 Host tick 시간표로 양쪽 같은 위치, 판정은 Host(예비 동작 중에는 죽지 않음).
- **3-2 마왕성 안**(한 화면 고정 1240×700, U31): 대포 3대 = 노란 f(x) 편집 아이콘(E → 버튼 창, 누르면 즉시 확정, ESC 취소; 함수 x, x², x³, sin, cos(x)−1, √x, log(1+x)) + 레버(얇고 긴 막대·작은 동그라미, 대포 방향으로 기욺; 위에 서서 Shift+←/→로 초당 90° 회전, Shift+→ = 시계 방향, Shift를 누르는 동안 이동·점프 없음, 함수 확정 전·편집 중 회전 불가) + 포신 + **항상 보이는 파란 경로**(포구에서 곡선을 따라 600px). 편집은 기존 편집점 잠금 프로토콜을 사용(편집점 id `3-2/cannon/N`, Host가 함수 목록만 허용). 함수·각도는 Host가 `adv_cannon` 패킷으로 알리고(회전 중 20Hz), Stage 진행 동안(3-2 → 3-3) 유지, Stage Select로 나가면 초기화. 입력 패킷에 `turn`(−1/0/1) 추가, 기존 `take_client_input()` 반환 형태는 유지하고 `client_turn()` 추가.
- 배경(사용자 결정): Stage 3 전체 살짝 어두운 보랏빛 회색, 3-2 벽에 큰 창 — 창밖 보스 앞마당과 떠다니는 보스 실루엣(장식). Claude 기본안: 3-3 포구를 3-2 대포와 같은 화면 위치에 두어 3-2의 파란 경로 = 3-3 레이저 경로(B6b).
- **3-3**: B6b 전까지 임시 구역(안내 문구와 탈출구, 지나가면 Stage 3 Clear).
- 화면 수정: 구역 폭을 구역별로(3-2·3-3은 한 화면 고정 표시), 천장 가시 줄은 아래를 향하게(구덩이 바탕을 그리지 않음), 좌우 벽은 그리지 않음(가장자리 가는 선 제거).
- 검사: 개발자 모드(Host 켬·배지·Client 보기 전용·Client 변경 거부, 켜면 화살 피격 무사망), 3-1 창 시간표·예비 동작 비사망·튀어나온 창 사망·묶음 사이 안전, 3-2 Client가 E → 버튼으로 x² 확정·파란 경로 표시·레버 위 Shift+→ 70tick 동안 걷지 않고 Host 각도 시계 방향 회전·양쪽 동기화, 3-3까지 설정 유지, Stage 나가면 초기화. 검사 전용 단축: Host `adventure_unlocked=3`, `_begin_zone_load`.

| 검증 (Godot 4.7.2, localhost, 검사 포트 17777) | 결과 |
| --- | --- |
| 변경 Script `--check-only` | 오류 없음 |
| 모험 검사 headless / 비-headless `-Capture` + 3-1·3-2 화면 단독 캡처 | PASS |
| `run_pair -Headless` MP 14종 | 양쪽 PASS |
| `git diff --check` | PASS |

- 사용자 로컬 확인(정상 클리어) 후 수정(2026-10-09): 창 가시를 바닥 가시와 같은 머리 + 아래 막대로, 창 자리는 바닥 가시를 비워 겹치지 않게(들어가 있으면 바닥 가시와 구별 안 됨, 예비 동작 때 머리만 떨림, 막대는 구덩이 바탕 뒤), 창 x를 바닥 가시 20px 격자에 맞춤. 3-2: 벽 전체 파노라마 창, f(x) 아이콘 → 파란 연필, 레버 위에서 "Shift + ←→ 방향 조절" 안내, 대포 새 디자인(바퀴 달린 포가·둥근 포탑·금색 띠 포신), 경로 끝에 포구 위치 표시(3-3 포구 자리). 보스 디자인 → 좌표축 눈의 구슬(`make_boss`, 3-2 창밖 실루엣에 사용). 검증: 모험 headless PASS, 3-1·3-2 단독 화면 캡처 확인.
- 후보(사용자 2026-10-09, 나중에): 개발자 모드에서 모든 스테이지 열람(해금 무시). → B6b에서 구현(개발자 모드 스테이지 잠금 무시·구역 이동).
- 두 PC 확인 필요: ① 개발자 모드 스위치(Host 켜고 끔이 Client에 반영) ② 3-1 창 타이밍이 두 화면에서 같은지 ③ Client가 레버를 돌릴 때 Host·Client 대포 각도와 경로가 맞는지(지연 감각) ④ 3-2 → 3-3에서 대포 설정 유지.

## 2026-10-08 — 멀티 모험 B5 Stage 2(2-1~2-3) 화살·방어 (Claude 구현)

**Stage 2 세 구역(2-1·2-2·2-3)에 화살 발사대를 넣고, 방어 Q W E R T Y U(최대 2키, 홀드)를 구현했다. 화살에 한 번 맞으면 둘 다 체크포인트 부활(U04). 모험 검사 headless·비-headless PASS, MP 14종 회귀 PASS(localhost). 입력 패킷에 방어 값이 추가돼 두 PC 확인 필요, Codex Review 전, commit/push 없음.** 사용자 지정 Batch B5, Owner Claude, Review Codex.

- 사용자 결정(2026-10-08): 범위는 계획대로(지형+화살+방어, 편집 확장은 후속), 화살은 고정 발사대 직선, **방어막은 주변까지 보호**, 전체 화면 테두리 수정을 B5에 포함. 추가 지시: **2스테이지 한 구역에 편집점을 겨냥한 화살**(2-1 오른쪽 위 발사대가 연필 위 편집자를 겨냥, 막는 키 Y), 보스전에서 화살 등 엔티티는 방어막에 막히고 레이저는 뚫음(B6, SYNTHESIS §10-10).
- Claude 기본안(보고 후 진행): 각도는 화살이 날아오는 쪽(오른쪽 0°, 위 90°), 방어막은 방어자 중심 70px 호(누른 키의 30° 구간), 화살이 호를 안쪽으로 지나가면 막힘 → 가까이 있는 상대도 보호. 3키 이상은 Q→U 순서 앞 2개. 편집 중·메뉴 중·문 대기 중에는 방어 없음. E는 빈 연필 위에서 편집, 그 밖에서는 방어. 화살은 지형·확정 그래프에 맞으면 사라짐(그래프를 방패로 쓸 수 있음). 발사 0.5초 전 발사대 붉게 깜빡임.
- 동기화(I11): 화살은 구역 시작부터 센 Host tick의 시간표(발사 주기·시작 tick·속도)로 양쪽이 같은 시각에 같은 위치를 계산한다. 막힘·피격은 Host만 판정: 막힘은 신뢰 패킷 `adv_block`, 피격은 기존 사망 경로(`adv_zone` → 부활). Client 방어 값은 입력 패킷 `defend`(7비트 중 최대 2비트, Host가 검증), 양쪽 방패 표시는 Host 스냅샷의 `defend`. 기존 `take_client_input()` 반환 형태는 유지하고 `client_defend()`를 추가(MP8B2 검사가 반환값을 정확히 비교).
- 파일: 신규 [adventure_defense.gd](scripts/adventure_defense.gd)(구간·2키 마스크·호 통과·몸 판정), [adventure_rules.gd](scripts/adventure_rules.gd)(2-1~2-3 지형·발사대, CONTENT_STAGES [1,2]), [adventure_stage.gd](scripts/adventure_stage.gd)(발사대·화살·Host 판정·방패와 Q~U 반투명 안내·키 안내 줄 추가), [online_transport.gd](scripts/online_transport.gd)(입력 `defend`, `client_defend`, `adv_block`).
- 지형: 2-1은 1-1형(건너편 바닥 2단위 위, 풀이 예 y=0.1x), 2-2는 1-2형(편집점 2곳), 2-3은 1-3형. 오프라인 물리로 풀이 도달 확인(화살 제외).
- 화면: 전체 화면에서 구역 양쪽에 보이던 어두운 테두리는 좌우 벽 색 → 바깥 배경색으로 변경. 키 안내 상자를 왼쪽 위 이름표 아래로 옮김(왼쪽 아래 시작 지점의 플레이어를 가리던 문제).
- 검사: 단위(구간 경계·아래쪽 방어 불가·2키 제한·마스크 검증·호 통과·40px 옆 상대 보호), pair(Stage 1 Clear 후 해금된 Stage 2 입장 → 방어 없이 화살 피격 사망 1회 → 부활 → Client가 Q를 누르면 왼쪽 화살이 P1 앞에서 2회 막히고 사망 없음, Host가 Client의 Q를 봄).
- 자동 보완: ① 검사 배열 타입 오류(검사 코드) ② MP8B2 replay 검사가 `take_client_input()` 반환값을 정확히 비교해 실패 → 반환 형태 유지·`client_defend()` 분리. 참고: pair 검사 1회가 연결 단계에서 시간 초과(포트는 비어 있었고 재실행 PASS, 원인 미확인).

| 검증 (Godot 4.7.2, localhost, 검사 포트 17777) | 결과 |
| --- | --- |
| 변경 Script `--check-only` | 오류 없음 |
| 모험 검사 headless / 비-headless `-Capture` | 양쪽 PASS |
| `run_pair -Headless` MP 14종(transport~Co-op 규칙) | 양쪽 PASS |
| `git diff --check` | PASS |

- 사용자 로컬 확인 후 수정(2026-10-08): 2-1 시작 지점 높이로 쏘던 왼쪽 발사대 제거(로컬 테스트가 어려움). 2-1은 연필 조준 발사대 하나. 검사도 이에 맞춤: 연필 위 P1 피격 사망 → 부활 → P2가 연필 옆에서 T+Y를 누르면 P1을 겨냥한 화살 2회 막힘·사망 없음.
- 로컬 테스트용 배치(2026-10-08 사용자 지시): 2-2 발사대 두 개를 높이 250(모든 동선 위), 2-3은 둘 다 수평으로 천장 덩어리에 맞게 이동. 편집점 조준은 플레이 후 복구 예정(2-1 연필 조준은 유지). 전체 화면에서 가시 바탕이 보이는 바닥(760) 아래로 삐져나오던 표시 수정.
- 사용자 로컬 확인 후 수정(2026-10-08): ① 방어 키 주도권 → **가장 최근에 누른 2키**가 적용(3번째 키를 누르면 가장 오래된 키가 빠짐, 떼면 누른 순서 유지, `adventure_defense.gd` `update_order`/`mask_from_order`, 단위 검사 추가) ② **로비·모드 창·모험 스테이지 선택은 마우스 전용**(사용자 결정): 버튼 Focus 없음, 방향키·Enter·ESC 동작 없음(로비 ESC로 Home 나가기 제거, 주소 칸 Enter 접속 제거), 이름·주소 입력칸만 타이핑 ③ 모험 스테이지 선택의 이전/다음 버튼 제거 → **카드 줄을 마우스로 끌고 놓으면 가장 가까운 카드가 가운데로 스냅·선택**, 카드 클릭도 선택, 가운데 카드 크게·나머지 작고 흐리게, Client는 보기만(사용자 결정). 화면이 다시 보일 때 카드 줄이 이전 위치에서 미끄러지다 드래그가 엉뚱한 카드로 넘어가던 문제를 검사에서 발견해 즉시 선택 위치로 맞춤. 기존 Co-op 선택 화면(B10 삭제 예정)은 그대로. 참고: 사용자 화면의 Host/Client 화살 위치 차이는 한쪽 창이 이전 코드로 실행된 것으로 보임(발사대가 옛 위치).
- Codex Review(2026-10-08) 수정 필요 2건 반영: ① Client 화살 시계를 되돌리면 화살이 계속 전진하던 문제 → 화살 위치를 매번 발사 tick과 현재 tick으로 계산(누적 이동 제거, 아직 발사 전인 tick으로 되돌아가면 잠시 지웠다가 다시 생성). 검사: 날아가는 화살로 tick을 +15 갔다 되돌려도 발사 tick 기준 위치와 같음 ② “최근 2키”가 한 physics frame 안의 입력 순서를 잃던 문제 → 누름/뗌 이벤트 순서로 목록 갱신(`note_key`), 매 tick 홀드 상태는 놓친 이벤트 보정만. 단위 검사: U→T→Q는 T·Q, 다시 누른 U가 최신. 검증: 모험 headless pair PASS(변경이 모험 스테이지·방어 helper에 한정돼 MP 회귀·비-headless는 생략).
- 다른 사람과의 테스트용 배치(2026-10-08 사용자 지시, B5 커밋 이후): 시작(리스폰) 구역을 가로지르는 화살은 없음. 2-1 = 연필 조준(T/Y) + 영역 위 천장 수직(R), 2-2 = 오른쪽 위에서 연필 A 조준(T) + 오른쪽 벽에서 기둥 위 편집자 높이(U), 2-3 = 왼쪽 위 사선(W, 시작 지점보다 높이 지나감) + 오른쪽 벽에서 탈출구 바닥(U). 로컬 테스트용 높은 배치는 철회.
- 화살 표시 방식(2026-10-09 사용자 결정): **같은 PC 두 창(loopback 접속)에서는 화살을 쏘지 않고 발사대와 흐린 경로선만 표시**, 다른 PC(인터넷·LAN) 접속이면 화살 동작. Host가 상대 주소로 판단해 상태 패킷 `arrows`로 알림(Client는 Host를 따름, 값이 없으면 켜짐). 검사는 `arrows_override`로 화살을 켜서 기존 방어·피격 검증 유지, 경로선 표시·loopback 판정 확인 추가. 검증: 모험 headless PASS, MP 14종 PASS(상태 패킷 변경).
- 두 PC 확인 필요: ① 화살이 두 화면에서 같은 위치·시각으로 날아오는지 ② Client가 방어할 때 Host에서도 막히는지(입력 지연 감각) ③ 상대 방패 표시 ④ 편집 중인 편집자를 상대가 방어로 지켜 주는 흐름(2-1 연필 조준 화살) ⑤ 화살 피격 후 공동 부활.
- 남은 것: 화살 패턴 세부·밀도·속도는 플레이 후 조정. 중력 반전 시 방어 각도 회전은 미정(SYNTHESIS §3.1).

## 2026-10-08 — 멀티 모험 B4 Stage 1(1-1~1-3) (Claude 구현, 사용자 부재 중)

**임시 1-1을 실제 Stage 1 세 구역(1-1·1-2·1-3)으로 바꿨다. 구역마다 편집점 1곳, 그래프 영역 아래 공허(1-1) 또는 가시 함정(1-2·1-3), 문(1-1·1-2)과 탈출구(1-3)가 있다. 둘 다 문에 들어가야 다음 구역(페이드 + 벽에서 튀어나오는 등장), 사망(낙사·함정)은 둘 다 현재 구역 시작점에서 부활(문 안에서 기다리던 Player 포함, 확정 그래프 유지), 구역 시작 시 제목 페이드, 1-3 탈출 시 Stage 1 Clear와 Host 해금 저장. 모험 검사 headless·비-headless PASS, MP 14종·SP 3종 회귀 PASS(localhost). Codex Review·두 PC 확인 전, commit/push 없음.** 사용자 지정 Batch B4, Owner Claude, Review Codex.

- 지형([adventure_rules.gd](scripts/adventure_rules.gd) `zone_layout`, 1단위 50px, 시작 바닥 윗면 y=640이 그래프 y=0):
  - 1-1: 시작 바닥 0~900, 영역 원점 (900,640)·20단위 공허, 건너편 바닥은 3단위 위. 풀이 예: y=0.15x, y=x/5(y=1.5+점프도 가능).
  - 1-2: 영역 원점 (700,640)·28단위, 아래 가시, 가운데 4단위 기둥(x=13~15). 풀이 예: y=5sin(x/9), y=x/3.
  - 1-3: 영역 원점 (500,640)·36단위 가시, x=16~20 위 6단위 높이 천장, 6단위 높이 탈출구 바닥. 풀이 예: y=x/6, y=x/4. y=x/3은 천장에 막힌다.
  - 오프라인 실제 물리(점프 없이 걷기)로 확인: 위 풀이는 모두 문 도달, y=0(1-1)·y=0.25x(1-2)·y=x/3(1-3)은 막힘(죽지 않고 되돌아갈 수 있음).
- 문·탈출구: Host가 실제 Area 겹침으로 판정한다. 들어간 Player는 숨겨져 기다리고 화면에 “P1 ○○ 문 통과 · 둘 다 들어가야 합니다”가 뜬다. 둘 다 들어가면 Host가 기존 페이드/로드 장벽(`stage_fade_out → stage_loading → edit_fade_in → play`)으로 다음 구역을 연다([online_transport.gd](scripts/online_transport.gd) `accept_adventure_exit`, `_begin_zone_load`). 현재 구역 번호는 상태 패킷 `zone`으로 보낸다.
- 사망: Host가 실제 가시 Area 겹침 또는 공허 낙하(y>730)를 판정하고 다음 tick에 둘 다 부활시킨다(`begin_adventure_death` → 기존 `publish_respawn`). 새 신뢰 패킷 `adv_zone`(문 대기·사망 수·Clear)이 부활 패킷보다 먼저 가서 Client도 같은 순서로 처리한다. 편집 중 사망하면 편집이 닫히고 초안만 버려진다(확정 그래프 유지).
- 버그 수정(자동 보완 1회차): 가시 사망 직후 이전 위치의 Area 겹침이 한 tick 남아 사망이 두 번 집계됨(로그 deaths 1→2, 21ms). 리셋 직후 Collision 복귀를 기다리는 몸은 판정에서 뺀다(B0와 같은 원리, [coop_player.gd](scripts/coop_player.gd) `collision_pending`). 검사에 “한 번 닿으면 사망 1회” 추가.
- 연출: 구역 시작마다 가운데 제목(“1-1” 등)이 1초 뒤 0.8초 동안 사라짐, 부활 때 “1-2 다시 시작”. 1-2·1-3 시작 시 두 Player의 그림이 왼쪽 벽에서 0.5초 동안 튀어나옴(표시 전용 `entry_offset`, 물리 위치 불변). Clear 시 “STAGE 1 CLEAR · 잠시 후 스테이지 선택으로 돌아갑니다” 3초 뒤 Host가 둘 다 Stage Select로 보낸다.
- Clear·저장: 1-3 탈출구에 둘 다 들어가면 Host가 `adventure_progress.record_clear`를 호출하고 해금값을 보낸다. Stage Select·로비로 나가거나 다시 입장하면 1-1부터(U03).
- Client 원격 P1은 실제 장애물이므로, 부활 후 Collision 복귀를 Client에서도 처리한다(`resume_collision`). 기존 Co-op 동작은 기본값이라 불변.
- 검사 [online_adventure_validation.gd](tests/online_adventure_validation.gd)(runner 제한 300초): P1 혼자 문 → 구역 유지·대기 표시 → P2 공허 낙사 → 둘 다(대기하던 P1 포함) 1-1 시작점, 확정 그래프 유지, 사망 1회 → 둘 다 문 → 1-2(페이드 장벽 순서·제목·벽 등장) → P2 가시 사망 → 1-2 시작점 → 메뉴로 Stage Select(구역 초기화) → 재입장 1-1 → (검사 전용 단축: Host `_begin_zone_load(3)`) 1-3에서 Client가 y=x/6 확정 → 둘 다 실제로 걸어 탈출구 → Clear·해금 2 저장 → 자동 Stage Select. 1-1 공허 때문에 B2 흐름의 P2 대기 위치를 그래프 위로 바꿨다.
- 검사 안정화(자동 보완 2회차): 비-headless에서 창 Focus가 바뀌면 누르고 있던 → 키가 풀려 P2가 멈춘 실패 1회(예측·Host 위치가 같은 x에서 멈추고 ↑만 반응, 같은 조건 재실행 2회 PASS). 검사가 매 tick → 키를 다시 누르게 했다. 게임 코드 문제 아님.

| 검증 (Godot 4.7.2, localhost, 검사 포트 17777) | 결과 |
| --- | --- |
| 변경 Script `--check-only` | 오류 없음 |
| 모험 검사 headless / 비-headless / `-Capture`(1280) | 양쪽 PASS |
| `run_pair -Headless`: transport, carousel, coop_entry, stage_load, graph_edit, edit_request, play_phase, player_physics, presentation, prediction, prediction_replay, objectives, respawn_camera, Co-op 규칙 | 14종 양쪽 PASS |
| SP `home`·`esc_navigation`·`audio` | PASS |
| `git diff --check` | PASS |

- 사용자 로컬 확인 후 수정(2026-10-08, 사용자 결정): ① 편집창 버튼은 마우스 전용(Focus 없음), 입력줄이 항상 Focus, 입력줄에서 ↑↓도 벗어나지 않음, **Enter도 확정**(`\`와 함께), 버튼 표기 `*` `/` `sqrt`(입력되는 글자 그대로) ② 부활 제목은 “1-1”처럼 구역 이름만 ③ 공허는 배경과 같은 색 ④ 1-2를 편집점 2개로 나눔(A: 시작 바닥→기둥 위, 13단위 / B: 기둥 위 연필, 원점은 도착 바닥 높이 (1450,640), 13단위) ⑤ **편집점마다 편집자 1명, 두 Player가 서로 다른 편집점을 동시에 편집**(Host가 `edit_owners`/`edit_drafts`를 편집점별로 관리, `adv_edit_state`에 owners·drafts 전송, Client는 한 Player가 두 편집점을 가진 상태를 거부). 오프라인 물리: 1-2 `0.32x`+`4-0.3x` 도착, `0.2x`는 기둥에 막힘. **B는 y=0(바닥 높이 다리)으로도 통과해 쉽다 → 플레이 후 조정 후보(도착 바닥을 높이는 등).** 검사: 마우스 클릭 버튼 후에도 입력줄 Focus, ↓ 유지, Enter 확정, 1-2 동시 편집(검사 전용으로 Host 접촉 판정을 통과시켜 기둥 위 연필 도달은 생략)·한 Player 두 편집점 거부.
- 사용자 로컬 확인 후 2차 수정(2026-10-08, 사용자 결정): ① 걷다가 만난 **5px(0.1단위) 이하 턱은 자동으로 올라섬**(모험만, [coop_player.gd](scripts/coop_player.gd) `step_height`·`_try_step_up`, simulate 안이라 Host와 Client replay 동일, 다른 Player 위로는 안 올라섬, 아래 중력 가정). 오프라인 실제 물리 검사: 5px 올라섬, 10px 막힘, 퍼즐 기본값 0은 안 올라섬. ② 편집점(연필)을 각 그래프 원점 바로 옆으로 이동(1-1 x=830, 1-2 A x=640, 1-2 B 기둥 위 x=1415, 1-3 x=440) ③ **그래프 y=0은 연필 높이**: 1-2 B 원점은 기둥 윗면 (1450,440), 도착 바닥은 y=-4(풀이 예 y=-0.3x) ④ 좌표 그리드에 음수 y를 구역 바닥까지 표시(가로는 1스테이지에서 x≥0만). 오프라인: 1-2 `0.3x`(턱 5px)+`-0.3x` 도착, `0.29x`(턱 약 11px)는 막힘. 1-2 B는 여전히 y=0(기둥 높이 수평선)으로도 통과 → 플레이 후 조정 후보. 편집 확장 아이디어 6가지는 SYNTHESIS §10-9에 미구현 후보로 기록.
- 사용자 로컬 확인 후 3차 수정(2026-10-08): ① 점프 중 E로 편집에 들어가 편집자가 떨어지던 문제 → **사용자 결정: 공중에서도 편집 진입 가능, 편집하는 동안 편집자는 그 자리에 멈추고 중력을 받지 않는 구조물**(상대가 밟을 수 있음, 확정·취소 후 중력 복귀, [coop_player.gd](scripts/coop_player.gd) `edit_frozen`). 한때 넣은 “바닥에서만” 제한은 사용자 확인 후 철회. 공중 편집 종료 직후 Client 짧은 위치 보정 가능성(replay 기록에 멈춤 구간 정보 없음)은 두 PC 확인 항목 ② 편집창이 열려도 키보드 입력을 바로 받지 않던 문제 → 원인 후보는 LineEdit이 Focus만 받고 편집 모드가 아닌 상태(자동 검사로는 재현 안 됨, 사용자 확인 필요). 열 때와 키 입력 시 `edit()`로 편집 모드를 명시. 검사: 점프+E로 공중 편집 진입·30 tick 동안 높이 불변·ESC 후 중력 복귀, 열자마자 편집 모드.
- 사용자 로컬 확인 후 마지막 수정(2026-10-08): ① 그리드 음수 y를 “서 있을 수 있는 가장 낮은 높이”까지 표시(낙사 기준 y=730 위, 1-1·1-3은 -2, 1-2 B는 -6) ② 그리드 밖(y_min 아래, y_max 위) 그래프는 그리지도 충돌하지도 않음([graph_platform.gd](scripts/graph_platform.gd) `clip_y_min/max`, 기본값 무제한이라 SP 불변) ③ 카메라: 확대는 구역 높이 그대로, 플레이어가 시작 바닥 높이보다 내려가면 화면이 따라 내려감(보이는 바닥 760, `VIEW_BOTTOM`) ④ 플레이 영역 밖 배경을 회갈색(#a9a091)으로 구분 ⑤ 편집창을 화면 좌우로 넓히고(양옆 48px) 입력줄·버튼 글자·높이 확대, 편집 중 키 안내 숨김. SP `stage_layout`·`stage_curve_layout`·`fix` 회귀 PASS.
- 두 PC 사용자 확인 정상(2026-10-08) 후 수정: 그래프 세로 범위 기본값을 플레이 공간 전체로(위는 구역 꼭대기, 아래는 낙사선 위 가장 낮은 높이). 제한은 편집점 데이터에 `y_min`/`y_max`를 적었을 때만(사용자 결정, 1스테이지에는 없음). 그리드도 같은 범위로 표시.
- Codex Review(2026-10-08) 수정 필요 1건 반영: 부활 직후 이전 위치의 편집점 겹침이 한 tick 남아, 지연된 Client `open` 요청이 시작점의 Player로 원격 편집점을 열 수 있던 경계 → `_edit_contact`가 문 대기 중·Collision 복귀 대기 중 Player를 거부(문·함정 판정과 같은 `collision_pending` 규칙). 검사에 Host 직접 확인 추가(문 대기 중인 Player의 open 거부). 다음 작업으로 미룸(사용자 결정): 전체 화면에서 양쪽 가장자리에 생기는 테두리.
- 사용자 확인 필요(두 PC 권장): 새 패킷 `adv_zone`과 부활이 Client 예측을 리셋하므로 ① 낙사·가시 사망 후 두 화면에서 같은 시작점·버벅임 없음 ② 한 명 문 대기 중 상대 사망 시 대기자 재등장 ③ 둘 다 문 → 두 화면 동시에 페이드 후 1-2 ④ 1-3 Clear 후 Host 해금 저장, 다시 입장 시 1-1. ⑤ 1-2에서 두 사람이 각자 다른 편집점을 동시에 편집·확정(서로의 미리보기, 둘 다 정지). ⑥ 5px 턱 올라서기 시 두 화면 버벅임 없음 ⑦ 공중 편집(멈춤·상대가 밟기·종료 후 낙하) 시 Client 보정 크기. 1900×960 화면과 퍼즐 난이도도 확인 필요.
- 남은 것: U05의 화면 밖 상대 방향 표시·톱니바퀴 설정은 B4 범위 밖(미구현). 1-2 풀이는 오프라인 물리로만 확인(페어 검사는 1-1·1-3을 실제로 걸음).

## 2026-10-08 — 멀티 모험 B3 플레이어 충돌·입력 (Claude 구현)

**모험 모드에서 Player끼리 실제 충돌(옆은 벽처럼 막히되 밀 수 있음, 머리 위 올라서기, 실려 가지 않음, 아래 Player는 빠져나갈 수 있음), 방향키 전용 이동·↑/Space 점프·E·ASDF 별도 action, ASDF 인벤토리 4칸(UI+선택 규칙), 반투명 키 안내 틀을 구현했다. 모험 검사 headless·비-headless 1280×720 PASS, MP 13종·SP 5종 회귀 PASS(localhost). 플레이어 충돌이 Client 예측/보정에 영향을 주므로 두 PC(LAN) 확인이 필요하다. commit/push 없음.** 사용자 지정 Batch B3, Owner Claude, Review Codex.

- 사용자 결정(2026-10-08): 옆 충돌은 “벽처럼 막히는데 밀 수 있게”(U23의 “밀리지 않음”을 대체, SYNTHESIS U23 갱신), 인벤토리는 칸 UI+선택 키만, 점프는 ↑와 Space, 시작은 같은 지점에서 좌우 40px 나란히.
- Claude 기본안(사용자에게 알리고 진행): 밀기 = 옆으로 닿은 채 그 방향 키를 누르면 상대가 150px/s(걷기 60%)로 밀림, 지형에는 막힘, 마주 밀면 버팀, Host 실제 물리(`move_and_collide`)가 결정. 같은 슬롯 키 재입력 = 선택 해제. 사용 키는 Item이 생기는 B4/B5에서.
- [coop_player.gd](scripts/coop_player.gd): `player_mask`(기본 1)·`remote_solid`(기본 false) 추가. 모험만 mask 1|2와 `platform_floor_layers = 1`(다른 Player를 밟아도 그 속도를 물려받지 않음), Client는 원격 P1을 최신 Host 위치의 고정 장애물로 둔다. 기존 Co-op은 기본값이라 동작 불변. B0의 부활 Collision 지연 함수도 같은 값을 쓴다.
- [adventure_stage.gd](scripts/adventure_stage.gd): `adv_*` action 입력, 좌우 40px 시작, Host `_push_players`(옆 접촉 + 그 방향 입력일 때만), `_simulate`/`_rests_on`: 한 Player가 다른 Player 머리 위에 있을 때 **아래 Player의 이동 단계에서만** 위 Player와 충돌 예외(진단: 예외 없이는 아래 Player가 바닥과 위 Player 사이에 끼여 x가 고정됨). Client 예측(reconcile/simulate)에도 같은 규칙. 편집점 접촉 범위를 44→90px로 넓힘(두 Player가 같은 연필에 동시에 설 수 없어 상대가 옆에 서도 “사용 중”·재수정 가능). 키 안내 틀(왼쪽 아래 반투명: ← → 이동, ↑/Space 점프, E 편집점, A S D F 인벤토리, ESC 메뉴), ASDF 4칸(아래 가운데, 선택 칸 Navy 3px, 편집창이 열리면 숨김).
- [adventure_inventory.gd](scripts/adventure_inventory.gd): 종류별 칸·개수, 처음 획득 순, 4종 초과 거부, 다른 키로 전환, 같은 키로 해제, 마지막 1개 사용 시 뒤 칸이 앞으로.
- [project.godot](project.godot) InputMap: `adv_left`(←) `adv_right`(→) `adv_jump`(↑, Space) `adv_edit`(E) `adv_slot_1~4`(A S D F) 추가. 기존 `move_left/right`(A/D 포함)·`jump`·`restart`는 그대로라 퍼즐 모드 키 불변. 모험에는 R 재시작이 없다.
- 검사 [online_adventure_validation.gd](tests/online_adventure_validation.gd): 이동 키를 방향키로 교체, 나란히 시작, D가 움직이지 않음, A 선택/재입력 해제(칸 표시), 인벤토리 규칙 단위 검사, P2가 P1을 옆에서 밀기(겹침 없음), P2가 실제 점프로 P1 머리 위에 서기, P1이 빠져나가도 P2가 실려 가지 않음. B2 흐름은 충돌에 맞춰 위치를 조정(P2는 연필 옆 x=440, 이후 그래프 아래 x=1400으로 비켜 섬).

| 검증 (Godot 4.7.2, localhost, 검사 포트 17777) | 결과 |
| --- | --- |
| 변경 Script `--check-only` | 오류 없음 |
| 모험 검사 headless / 비-headless 1280×720 / `-Capture` | 양쪽 PASS |
| MP1, MP5, MP6, MP7, MP8A, MP8B1 physics·presentation, MP8B2 prediction·replay, MP9A, MP9B, MP9C, Co-op 규칙 | 양쪽 PASS |
| SP `ui`·`current_fix --phase=6`·`esc_navigation`·`home`·`audio` | PASS |
| `git diff --check` | PASS |

- Codex Review(2026-10-08) 수정 필요 반영: ① 편집 중인 Player가 상대에게 밀리던 문제 → 밀기 대상이 편집자면 밀지 않음(정지한 편집자는 벽, Claude 기본안) ② Client replay가 위아래 예외를 보정 전 위치로 한 번만 판단하던 문제 → 판정을 [coop_player.gd](scripts/coop_player.gd) `simulate` 안(`stack_partner`, `_partner_on_top`)으로 옮겨 Host 매 step과 Client replay 매 step이 같은 규칙을 씀(Stage의 `_simulate`/`_rests_on` 제거) ③ CURRENT_PLAN B3 행 “비밀림”을 최신 결정으로 정정. 검사에 “상대가 편집자를 옆에서 밀어도 편집자 위치 불변” 추가. 재검증: 모험 검사 headless·비-headless PASS, MP8B1·MP8B2 prediction·replay·MP9B·Co-op 규칙 PASS. replay 경계(아래 Player가 빠져나가는 보정 구간)의 체감은 두 PC 확인 항목에 포함.
- 사용자 두 PC 확인(2026-10-08, 인터넷 IP 접속) 후 수정: ① Host PC가 `project.godot` 로컬 변경으로 pull이 중단돼 B1 이전 코드로 실행 → Client가 `mode` 없는 상태 패킷을 버려 Lobby 이름이 비고 READY가 막힘(원인 확인). Client에 “Host와 게임 버전이 다릅니다” 안내 추가, BACK 시 트리 밖 화면 갱신 오류(`get_viewport()` null) 보호 추가. ② 편집창 ◀ ▶로 버튼 Focus일 때 입력줄 커서가 안 보임 → `caret_force_displayed`. ③ 점프 비대칭(Client가 아래에서 점프하면 위 Host가 따라 올라가지만, Host가 아래에서 점프하면 위 Client가 끼인 듯 버벅임) → 사용자 결정: **아래 Player의 점프는 머리 위 Player를 들어 올린다**. 원인: 움직인 body의 위치가 다음 물리 단계에야 서버에 반영돼, 위 Player가 아래 Player의 이전 위치로 떨어져 겹침. 수정: 두 Player가 움직인 뒤 `_settle_stack`이 겹친 위 Player를 실제 `move_and_collide`로 머리 위까지 올림(세로만, 천장에 막힘, 가로로 실어 나르지 않음). Client도 자기 P2가 원격 P1 위에 있으면 같은 처리. 검사에 “Host P1 점프 → P2가 Host·Client 양쪽에서 40px 넘게 상승, 착지 후 다시 머리 위” 추가. 재검증: 모험 검사 headless·비-headless PASS, MP1·MP5·MP8B1·MP8B2·MP9B·Co-op 규칙 PASS. 반대 경우(Client P2가 아래에서 점프)는 자동 검사 없이 두 PC 확인 항목.
- B3 마무리(2026-10-08, 사용자 두 PC 피드백·선택): ① Client는 모드 창·모험 선택·기존 Co-op 선택에서 기본 Focus 없음(Enter로 실수 연결 해제 방지), 연결 해제/방 종료는 패널 오른쪽 아래 작은 버튼. ② 접속 화면: BACK은 연결 칸(PING 옆), 연결 종료는 로비 칸(READY 아래)으로 맞바꿈, 접속 후 Focus를 연결 종료에 두지 않음, 연결 전에는 로비 칸을 “P1/P2 · 연결 전”으로 표시. ③ 편집창 커서 두께 2px(색 유지, 사용자 요청). ④ 사용자 선택: 편집 중인 Player가 머리 위에 있으면 아래 Player의 점프가 막힘(옆으로는 빠져나갈 수 있음), 편집자는 들어 올리지 않음(`partner_frozen`, `_settle_stack` 제외). ⑤ Client P2가 원격 P1 위에 타고 있을 때 P1의 보간 표시(100ms 지연) 높이를 따라 그리는 표시 전용 `ride_offset`(두 PC에서 P2 쪽만 살짝 버벅이던 문제 완화 시도, 효과는 두 PC 확인 필요). 검사: 오프라인 실제 물리로 “편집자 위에서는 아래 점프 불가 / 일반은 들어 올림”, Client 모드 창 Focus 없음 추가. 재검증: 모험 검사 headless·캡처 PASS, MP1·MP5 coop_entry·carousel·MP6·MP8A·MP8B1·MP8B2·MP9B·MP9C·Co-op 규칙 PASS.
- 사용자 두 PC 확인(2026-10-08): B3 마무리분 Codex 리뷰·commit/push 후 두 PC에서 “잘 됨” 보고(항목별 세부 미기재). 아래 요청 항목은 이 보고로 확인된 것으로 기록한다. 인터넷 장시간·패킷 손실 조건은 미검증.
- 두 PC 확인 요청(네트워크 동작 영향): Client 예측이 원격 P1을 장애물로 쓰고 Host 밀기·위아래 예외가 보정을 일으킨다. 확인 항목: ① 서로 옆에서 막힘과 밀기(양쪽 화면 흔들림 정도) ② 머리 위 올라서기·점프 ③ 아래 Player가 빠져나갈 때 위 Player가 실려 가지 않고 떨어짐 ④ 방향키 이동·↑/Space 점프, A/D가 움직이지 않음 ⑤ 편집 중 상대가 옆에 서 있을 때 “사용 중”과 재수정.
- 알려진 한계: `_rests_on`은 아래 방향 중력 기준이다(중력 Item이 생기는 B4/B5에서 방향 반영 필요). 밀기·위아래 판정은 Host가 결정하므로 Client 화면에서 약간의 보정 흔들림이 있을 수 있다(U23 감수).
- 근거: ignored `.godot/adventure/{b3e,b3f,b3f-native,b3cap}-*`, `.godot/adventure/play-*-1280.png`, `.godot/mp8b2/b3-*`.

## 2026-10-08 — 멀티 모험 B2 편집점·편집창 (Claude 구현)

**임시 1-1에 편집점 1곳을 두고 E 진입 → Host 확정 편집 잠금 → 편집창(입력줄+버튼) → `\` 확정 / ESC 취소 → 실제 Collision 그래프, 상대 재수정까지 구현했다. 새 검사 headless·비-headless 1280×720 PASS, 기존 MP 회귀 PASS(localhost). Codex Review·commit은 사용자 지침(2026-10-08)대로 작업이 더 쌓인 뒤 묶어서 요청한다. commit/push 없음.** 사용자 지정 Batch B2(사용자 부재 중 진행), Implementation Owner Claude, Review Codex.

- 데이터 [adventure_rules.gd](scripts/adventure_rules.gd): 1-1 편집점 `1-1/edit/0` — 연필 위치 (400, 바닥), 그래프 영역 원점 (900,640) = 영역 왼쪽 끝 (0,0)(U12), x 0~20 · y 0~12 단위. `validate_formula`(기존 Parser가 완전히 compile해야 함, 120자 이내, 실패 문구 “함수식이 완전하지 않습니다.”).
- Transport [online_transport.gd](scripts/online_transport.gd) 끝 절: `request_adventure_edit(open/draft/confirm/cancel)`, Host만 결정. open = 편집자 없음 + 요청자의 Host 실제 body가 연필 Area와 겹침(Stage가 준 `edit_contact`), 한 번에 1명. draft = 편집자의 완전한 식만(불완전하면 빈 값 → 미리보기 숨김). confirm = 완전한 식만 저장하고 편집 종료. cancel = 초안만 버리고 확정 그래프 유지. 상태 `adv_edit_state`(revision·owner·point·draft·graphs)를 reliable channel0로 보내고 Client가 형식·ID·수식을 검증. `_reset_play`에서 초기화(체크포인트 사망 시 그래프 유지 규칙은 B4). 기존 Co-op 패킷·phase·예측/보정/보간은 변경 없음.
- 1-1 [adventure_stage.gd](scripts/adventure_stage.gd): 연필(실제 Area2D, mask=Player layer)과 위 반투명 안내 “E 수정하기” / “편집 사용 중입니다”, E = 편집 진입. 편집 중 두 화면 모두 구역 전체 줌아웃(편집자는 편집창 위 남는 영역에 맞춤), 편집자만 영역 좌표 격자·편집창, 상대는 배너 “P1 이름 편집 중 · 편집하는 동안 지켜 주세요”와 편집자 색 반투명 초안 미리보기(Collision 없음). 편집자는 정지(Host가 P2 입력도 0으로 강제), 상대는 계속 이동. 확정 그래프는 GraphPlatform 실제 SegmentShape Collision, 끝나면 각자 Camera 복귀. 구역 밖 여백은 Warm 색.
- 편집창 [adventure_edit_window.gd](scripts/adventure_edit_window.gd): `y =` 입력줄(직접 입력), 버튼 7~0 . x + - × ÷ ^ ( ) sin cos tan √ abs exp log ← C(함수는 괄호 안으로 caret), 방향키+Enter·마우스, `\` 확정(입력줄에 들어가지 않음), ESC 취소, 제한 시간 없음, 재수정 시 확정식으로 시작.
- 검사 [online_adventure_validation.gd](tests/online_adventure_validation.gd)에 B2 흐름 추가: 안내 문구, E 진입, 편집자 격자·줌아웃·입력 Focus, 편집자 정지·상대 이동, 사용 중 안내와 Client open 거부, 타이핑 초안 → 상대 미리보기(Collision 없음), 불완전 식 `\` → 경고·미확정·미리보기 숨김, ESC 취소(메뉴 안 열림), 버튼 Focus+Enter 입력, `\` 확정 → 양쪽 실제 Collision, Client 재수정 1 → 1.5, Host P1이 실제 점프로 y=1.5 그래프 위 착지(Client도 확인). runner에 `-TestPort`(검사 전용 17777, 배포 7777 불변), 1900 캡처는 `--capture-1900`일 때만.

| 검증 (Godot 4.7.2, localhost) | 결과 |
| --- | --- |
| 변경·신규 Script `--check-only` | 오류 없음 |
| `tests/run_online_adventure.ps1 -Headless -TestPort` / 비-headless 1280×720 / `-Capture`(1280) | 양쪽 `ADVENTURE B1 VALIDATION PASSED`(B1+B2 흐름), exit 0/0 |
| `run_pair -Headless`(17777): MP1, MP5 carousel·coop_entry, MP6, MP7, MP8A, MP8B1 physics·presentation, MP8B2 prediction·replay, MP9A, MP9B, MP9C, Co-op 규칙 | 양쪽 PASS |
| `git diff --check` | PASS |

- 사용자 플레이 피드백 반영(2026-10-08, 사용자 선택): ① 편집창 버튼을 3줄×10칸(숫자 / x . + - × ÷ ^ ( ) ⌫ / sin cos tan √ abs exp log ◀ ▶ C)으로 낮춤 ② 방향키 사용자용 커서 이동 ◀ ▶ 추가(Focus 유지) ③ 공용 [coop_ui_theme.tres](themes/coop_ui_theme.tres)의 Button·LineEdit Focus를 Navy 3px 테두리 + 밝은 채움으로 변경(멀티 화면 전체: Lobby·모드 창·스테이지 선택·기존 Co-op·편집창) ④ 버튼 입력에 자동 `*`는 넣지 않고, 미완성 경고에 “곱셈은 *로 이어 주세요(예: x*log(x))” 안내 추가(기존 Parser는 `xlog`를 한 이름으로 읽어 거부, Parser 미수정). 검증: 모험 검사 headless·캡처 PASS(◀·⌫ 확인 추가), warm_ui·MP5 carousel/coop_entry·MP9C PASS, 1280 캡처로 Focus·배열 확인.
- 실행 환경 메모: 작업 중 사용자의 게임 프로세스가 UDP 7777을 잡고 있어 MP·모험 검사를 검사 전용 포트 17777로 돌렸다. 비-headless에서 두 창을 1900×960으로 바꾸는 캡처는 이 PC에서 두 번 연속 연결 끊김을 일으켜(렌더 정지 추정, 캡처 없는 비-headless는 PASS) 1280 캡처만 확인했다. SP 검사는 B2가 SP 파일을 건드리지 않아 다시 돌리지 않았다.
- 화면 확인(캡처 직접 확인 1280×720): 편집자 화면에서 구역 전체·영역 격자(0~20, 0~10 표시)·편집창이 겹치지 않음, 상대 화면 배너·줌아웃. 1900×960 편집자 화면은 레이아웃 수정 전 캡처만 있다(사용자 확인 필요).
- 두 PC: 새 reliable 요청/상태 메시지와 Host 편집 잠금은 추가했지만 패킷 타이밍·예측/보정/보간은 바꾸지 않았다. 사용자 지침상 필수는 아니며 B3(플레이어 충돌·예측 보정)와 묶어 확인을 권한다.
- 남은 범위: 체크포인트 사망 후 그래프 유지·영역 아래 함정(B4), 방향키 전용·별도 InputMap action(B3, 현재 E는 키 코드로 직접 읽음), 대포 편집창(B6).
- 근거: ignored `.godot/adventure/{b2b,b2c,b2native,b2cap4}-*`, `.godot/adventure/edit-*.png`, `.godot/mp8b2/b2-*`.

## 2026-10-07 — 멀티 모험 B1 월드 모델·Home 구조 (Claude 구현)

**Home 3버튼·싱글 퍼즐 모드 창, Lobby 뒤 Host 전용 멀티 모드 창, 모험 스테이지 선택(Host 해금 잠김), Stage 1 입장 시 임시 1-1 구역에서 EDIT 없이 바로 PLAY까지 구현했다. 새 pair 검사 headless·비-headless 1280×720 PASS, 기존 MP/SP 회귀 PASS(localhost, MP8B2 prediction은 기존부터 있던 간헐 실패 아래 참고). 두 PC 확인은 사용자 결정(2026-10-08)으로 생략한다(이번 변경은 reliable 상태 필드·phase 순서뿐이라 localhost와 같은 경로). Codex Review 전, commit/push 없음.** 사용자 지정 Batch B1, Implementation Owner Claude, Review Codex. 사용자 결정(2026-10-07): 기존 Co-op은 모드 창의 검증용 버튼으로 B10까지 유지, 입장 범위는 빈 1-1에서 PLAY까지, 구역 크기는 **2800×700**(Co-op Stage 1의 가로 2배, 50px/단위 → 56×14).

- 데이터: [adventure_rules.gd](scripts/adventure_rules.gd) — World 1 = Stage 1~3, Stage마다 체크포인트 3구역(`1-1`~`3-3`), 3의 배수 Stage 보스, 구역 크기 상수, 콘텐츠가 있는 Stage(현재 1만), 임시 1-1 배치(바닥 윗면 y=640, 양쪽 벽, 공통 Spawn (200,560)).
- 저장: [adventure_progress.gd](scripts/adventure_progress.gd) — Host의 `user://adventure_progress.cfg`(섹션 `adventure`, `highest_unlocked_stage`), Stage 1 기본 열림, Clear 시 다음 Stage 해금(낮아지지 않음). SP `stage_progress.cfg`와 분리. **Clear 시 해금을 호출하는 경로는 아직 없다**(1-1에 Exit가 없음, B4에서 연결).
- Transport [online_transport.gd](scripts/online_transport.gd): `game_mode`(""=모드 창/`coop`/`adventure`)·`adventure_unlocked`를 Host 상태 패킷에 추가하고 Client가 검증한다. `select_mode`(Host만, stage_select에서), 모드별 Stage 유효 범위, 모험은 잠김·콘텐츠 없음 입장 거부, Client의 모험 select/enter 요청 무시. 모험 입장은 기존 로드 barrier(stage_fade_out → stage_loading → edit_fade_in)를 그대로 쓰고 edit 대신 PLAY로 넘어간다(Host `_reset_play` 후). Client는 모험 PLAY를 edit_fade_in/같은 transition에서만 받는다. Lobby 복귀와 상대 연결 해제 시 모드를 초기화한다. 기존 Co-op 경로(EDIT/READY/play_preparing/graph 검증)는 `game_mode != adventure`일 때 그대로다.
- 화면: [online_mode_select.gd](scripts/online_mode_select.gd)(모험 모드 / 기존 Co-op (검증용) / 로비로 / 연결 해제, Client는 보기만), [adventure_stage_select.gd](scripts/adventure_stage_select.gd)(카드 3장·열림/잠김/준비 중, Host만 ←/→·Enter, ESC=모드 창), [online_transport_screen.gd](scripts/online_transport_screen.gd)가 모드에 맞는 선택 화면을 표시하고 모험이면 [adventure_stage.tscn](scenes/adventure_stage.tscn)을 로드.
- 1-1 임시 구역 [adventure_stage.gd](scripts/adventure_stage.gd): 실제 StaticBody2D 바닥·벽, 두 Player 같은 Spawn, 기존 Co-op의 Host authority·Client 예측/보정·원격 보간 루프 재사용, 자기 Player 추적 Camera(구역 높이 전체 표시, 2800×700 limit), 좌상단 P1/P2 이름, 겹친 이름표 분리, ESC 로컬 메뉴(계속하기 / 스테이지 선택으로 — 정지 없음). 이동 키는 기존 action 그대로(방향키 전용은 B3), 사망·Exit·편집점 없음.
- Home [home.gd](scripts/home.gd)·[home.tscn](scenes/home.tscn): 싱글플레이 / 멀티플레이 / 설정 순서. 싱글플레이 → 종료 Dialog와 같은 패널의 모드 창(퍼즐 모드 / 뒤로, ESC=Home) → 퍼즐 모드 = 기존 SP Stage Select. 멀티플레이 = 기존 온라인 화면.
- 검사: 신규 [online_adventure_validation.gd](tests/online_adventure_validation.gd)·[run_online_adventure.ps1](tests/run_online_adventure.ps1)(`-Capture`로 1280·1900 캡처). 기존 Co-op pair 검사 9개 진입점에 `preset_mode = "coop"` 한 줄(모드 창 건너뜀, fixture로 Transport를 바꾸는 3개는 교체 뒤). SP `home`·`esc_navigation`·`audio` 검사는 싱글플레이 → 퍼즐 모드 두 단계로 갱신. [online_stage_load_validation.gd](tests/online_stage_load_validation.gd) `_ready_pair`에 MP8A와 같은 Stage Select latch 추가(아래 MP7).

| 검증 (Godot 4.7.2, localhost) | 결과 |
| --- | --- |
| 변경·신규 Script 12개 `--check-only`, editor import | exit 0 |
| `tests/run_online_adventure.ps1 -Headless` / 비-headless 1280×720 / `-Capture` | 양쪽 `ADVENTURE B1 VALIDATION PASSED`, exit 0/0 |
| MP1, MP5 carousel·coop_entry, MP6, MP7, MP8A, MP8B1 physics·presentation, MP8B2 replay, MP9C, name_input (`run_pair -NativePort -Headless`) | 양쪽 PASS |
| MP8B2 prediction | B1 작업 중 8회 실행 중 4회 PASS(최종 코드 기준 4회 중 2회). 실패는 매번 `PLAY_CAPABLE never starts PLAY/Player` / `Client new session spawn`(Client가 EDIT 검사 중 Host가 바로 PLAY). **B1 이전 HEAD(b460892) worktree에서도 4회 중 2회 같은 오류로 실패** → 기존 검사 경합, B1 원인 아님. 미수정 |
| MP7 graph_edit | 최초 3/3 실패: 재접속 뒤 Client가 Host의 즉시 Enter 때문에 `stage_select`를 못 봄(기존 경합, 진단 출력만 넣어도 통과). MP8A와 같은 latch를 `_ready_pair`에 넣은 뒤 PASS |
| MP9A / MP9B / Co-op 규칙 headless·비-headless 1280×720 | 양쪽 PASS |
| SP `ui`·`fix`·`current_fix --phase=6`·`home`·`esc_navigation`·`audio`·`world_visual`·`stage_minor_layout`·`warm_ui` | PASS (종료 시 기존 resource 경고만) |
| `git diff --check` | PASS |

- 화면 확인(캡처 직접 확인, 1280×720·1900×960): Home 3버튼, 싱글 모드 창, 멀티 모드 창, 잠긴 Stage 2 선택, 1-1 PLAY(이름표 겹침 발견 → 분리 추가). 겹침·잘림 없음. 실제 체감·가독성은 사용자 확인 필요.
- Codex Review(2026-10-08) 수정 필요 2건 반영(커밋 `a00e583` 이후 미커밋 변경): ① 모험에서 기존 공동 pause/resume 요청 거부(Client 요청으로 P2만 멈추던 경로 차단, [online_transport.gd](scripts/online_transport.gd) `_accept_flow`) ② 모험 선택 화면에서 Enter/Space가 Focus된 다른 버튼(모드 선택으로·방 종료)을 무시하고 입장하던 문제 수정([adventure_stage_select.gd](scripts/adventure_stage_select.gd)). 새 검사에 Focus된 “모드 선택으로”+Enter → 입장 없이 모드 창, Client pause 요청 무시 확인을 추가. 재검증: 모험 검사 headless·비-headless 1280×720 양쪽 PASS, Co-op 규칙 headless 양쪽 PASS. 문서 불일치(UI_GUIDE 구역 크기, SYNTHESIS U40 기존 Co-op 예외)도 정정. Codex 재리뷰 대기.
- 사용자 확인(2026-10-08, 한 PC 두 창): 플레이 중 연결 해제 → Lobby 복귀. 이는 의도된 동작이다(Host는 Lobby, Client는 접속 화면, 다시 READY하면 모드 창부터).
- (당시 두 PC 요청 근거, 사용자 결정으로 생략) 상태 패킷에 `mode`/`unlocked` 필드를 추가하고 Client 검증을 바꿨으며, 모험은 `edit_fade_in → play`로 바로 가는 새 phase 경로다. 확인 항목: ① 두 PC Lobby READY → Host 모드 창, Client는 버튼 비활성 ② 모험 모드 → Stage 2 잠김, Stage 1 입장 → 두 화면 모두 1-1 PLAY ③ 두 Player 이동·점프·상대 움직임 끊김 ④ Client ESC 메뉴 → 스테이지 선택으로 → 두 화면 복귀 ⑤ 모드 창 → 기존 Co-op (검증용) → 기존 Stage 1 EDIT/PLAY가 예전처럼 동작 ⑥ 플레이 중 연결 해제 후 재접속 시 모드 창부터 시작.
- 남은 범위·알려진 한계: 1-1 이외 구역·편집점(B2)·방향키 전용 입력(B3)·Exit/구역 전환/사망 규칙/제목 연출·해금 호출(B4)은 없다. Client가 Lobby에서 모드 창으로 가는 동안 Host가 고르기 전까지 기다리는 안내만 있다. MP2 lobby 검사는 기존처럼 낡은 기대값으로 실행 대상 밖이다.
- 근거: ignored `.godot/adventure/{b1b,b1b-native,b1cap,b1cap2,b1d}-*`, `.godot/adventure/*.png`, `.godot/mp8b2/{b1f-*,b1q*,b1g*,b1diag}-*`, `.godot/coop-rules/b1-*`, `.godot/mp9a/b1-*`, `.godot/mp9b/b1-*`.

## 2026-10-07 — 멀티 모험 B0 부활 직후 Exit 재접촉 수정 (Claude 구현)

**2026-10-06 절의 남은 실패(한 Player 탈출 후 상대 Death → 공동 리셋 직후 부활한 Player가 Spawn에서 Exit 재판정)를 진단으로 원인 확인 후 수정했다. 재현 검사 headless·비-headless 1280×720 PASS, 기존 MP/SP 회귀 PASS(localhost). 사용자가 두 PC LAN에서 검증해 정상 동작을 보고했다. Codex Review(읽기 전용) PASS. 완료 판정은 사용자 결정이다.** 사용자 지정 Batch B0, Implementation Owner Claude, Review Codex(필수). Coin은 사용자 결정으로 이번 Batch 범위 밖이다.

- 확인한 원인(임시 진단 출력, 확인 후 제거): 리셋 프레임에 Spawn으로 옮긴 직후 `PhysicsServer2D.body_get_state(TRANSFORM)`가 slot 1은 Exit 위치 `(820,351.57)`, slot 2는 가시 위치 그대로였다. kinematic(CharacterBody2D) body의 순간이동은 다음 physics step 안에서야 물리 서버의 확정 transform에 반영된다. 기존 `_revive()`가 같은 프레임에 collision layer와 shape(deferred)를 다시 켜면 shape가 아직 확정되지 않은 이전 위치(Exit)에 들어가 그 step에 Area 겹침이 생기고, 다음 프레임 `body_entered`/`overlaps_body`가 참이 된다(body와 서버 위치는 이미 Spawn). 이전 보완 1·2(즉시 활성화, `force_update_transform`)는 확정 transform을 바꾸지 못해 효과가 없었다.
- 변경: [coop_player.gd](scripts/coop_player.gd)만. `reset_for_respawn`이 그 body의 layer/mask/shape를 즉시 끄고 다음 physics frame의 첫 `simulate()`에서 다시 켠다(`_collision_resume_frame`, `_set_collision_enabled`). `_revive()`는 Collision을 직접 켜지 않는다. Host·Client 모두 같은 함수를 쓰므로 양쪽에서 같은 1 step 동안 Collision 없이 이동한다(Spawn은 Graph 105px 위 공중이라 지형 접촉 없음). Transport 패킷·phase·Host authority·예측/보정/보간·generation 검사, Coin·Exit·Stage Script, SP Player는 변경하지 않았다.
- 수정 후 같은 진단: 리셋 프레임 950에 두 body가 `shape_disabled=true layer=0`, 다음 접촉은 frame 994(실제 Coin 위치)·1091(실제 Exit 위치)로 이동 후에만 발생했다.
- Coin(기록만, 범위 밖·검사 추가 없음): 수정 전 MP9B 로그(`.godot/mp9b/rules5-host.out`)에서 리셋 직후 center Coin 위에 있던 P2가 그 Coin을 다시 얻었다. 수정 후 MP9B 실행에서는 리셋 프레임에 P2 서버 위치가 center Coin `(820,445)`였지만 attempt 1에 Coin 획득 이벤트가 없었다. 같은 원인으로 함께 해소된 것으로 관찰됐다.

| 검증 (Godot 4.7.2, localhost) | 결과 |
| --- | --- |
| `coop_player.gd` `--check-only` | exit 0 |
| 수정 전 `tests/run_online_coop_rules.ps1 -Headless`(진단 포함) | 재현: Revived P1 Exit 재판정 등 FAILED |
| 수정 후 같은 검사 headless / 비-headless 1280×720 | 양쪽 `COOP RULES VALIDATION PASSED`, exit 0/0 (비-headless 첫 실행은 사용자 중단으로 결과 줄 없이 끊겨 재실행) |
| `.godot/mp8b2/run_pair.ps1 -NativePort -Headless`: MP1 transport, MP6 stage_load, MP5 carousel·coop_entry, MP7 graph_edit, MP8A play_phase, MP8B1 player_physics·presentation, MP8B2 prediction·replay, MP9C edit_request, name_input | 양쪽 PASS |
| `tests/run_online_objectives.ps1 -Headless`(MP9A) / `tests/run_online_respawn_camera.ps1 -Headless`(MP9B) | 양쪽 PASS. runner의 ExitCode 표시는 비어 있어(PowerShell 5.1 handle 미캐시, 기존 runner 한계) VALIDATION 줄로 판정 |
| SP `ui`·`fix`·`current_fix --phase=6`·`home`·`esc_navigation`·`world_visual`·`stage_minor_layout`·`warm_ui` | PASS (종료 시 기존 resource 경고만) |
| `git diff --check` | PASS |

- 남은 위험: 부활 직후 1 physics step(약 16ms)은 지형 Collision도 꺼진다. 현재 Spawn은 공중이라 영향이 없다. B4 이후 체크포인트 Spawn을 바닥에 붙여 두면 그 step에 미세한 침투가 생길 수 있고, 다음 step `move_and_slide`가 되밀어 낼 것으로 예상하지만 검증하지 않았다. Client reconcile의 zero-motion query(`_restore_physics`)가 Collision 재활성화 전에 실행될 수 있으므로, 바닥 Spawn의 recovery/replay 안전성도 B4 검증 대상이다(Codex Review 지적). 1900×960 비-headless와 기존 Client 창 정지 문제는 이번에도 진단하지 않았다.
- 사용자 보고(2026-10-07, B0 구현 Claude 세션 대화에서 사용자가 직접 “두 PC LAN으로 검증 끝났다”고 보고): 두 PC LAN에서 검증을 마쳤고 모두 정상 동작했다. 확인 대상은 Claude가 요청한 항목(한 명 탈출 → 상대 Death → 부활한 Player의 Exit 재판정 없음, 재탈출·Clear, 부활 직후 착지·이동·점프·Client 예측 보정 체감)이다. 항목별 세부 결과는 받지 않았다. 사용자 확인 결과이며 인터넷 환경 검증은 아니다.
- Codex Review(2026-10-07, 읽기 전용, 사용자가 전달한 보고): PASS. 차단할 코드 결함 없음. 원인 설명이 타당하다(엔진 `ed1daf0bf` 소스에서 kinematic transform이 integration에서 반영됨을 확인). 코드 diff는 `coop_player.gd` 하나이며 Transport·패킷·phase·authority·generation·respawn 형식·SP·Coin 변경이 없고 `B0DIAG` 잔여도 없다. 검사는 재실행하지 않았고 기존 로그를 확인했다. 선택 모델은 Unknown.
- 근거: ignored `.godot/coop-rules/{b0diag,b0fix1,b0final-headless,b0final-native1280r}-{host,client}.out`, `.godot/mp9b/{b0fix1,b0final2}-*.out`, `.godot/mp9a/b0final-*`, `.godot/mp8b2/b0-*`.

## 2026-10-07 — 방향 합의 문서 정리 (문서만, 구현 변경 없음)

**코드·Scene·Resource·테스트를 변경하지 않았고 Godot 검증을 실행하지 않았다. 아래 절들의 구현 사실과 알려진 실패는 그대로 유효하며 새 기능이 구현되었다는 기록이 아니다.** 사용자가 승인한 멀티 모험 모드·퍼즐 모드 방향은 [GOAL.md](GOAL.md), [PLAN.md](PLAN.md), [CURRENT_PLAN.md](CURRENT_PLAN.md)의 계획이며 근거는 [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md)다. 다음 서술은 이력으로 보존하고 현재 사실은 코드로 확인한다.

- 아래 “현재 구현”·“Stage 1~13” 표의 13개 Stage/“Home 시작 버튼 하나”는 2026-10-01 이력이다. 현재 `stages/`에는 stage_1~stage_16이 있고 [home.gd](scripts/home.gd)에는 시작·설정·온라인 3개 버튼이 있다(코드 확인).
- 기존 Co-op Stage 1·2와 그 규칙(교차 Graph·미분/적분 Item·공동 R)은 새 모험 모드 검증 후 정리 후보다. 삭제하지 않았다.
- 한 명 Death = 공동 리셋은 현재 구현 규칙이며 MP9B 개인 Respawn은 당시 이력이다. 탈출 후 상대 Death 시 부활 Player의 Exit/Coin 재접촉 실패(2026-10-06 절)는 해결되지 않았다.

## 2026-10-06 — Co-op 규칙 확장 및 Stage 2 기능 테스트 (Claude 구현)

**규칙 1~7과 Stage 2 테스트맵을 구현했다. 새 Stage 2 pair 검사는 headless·비-headless 1280×720 모두 끝까지 실행되며, 알려진 실패 1건(탈출 후 상대 Death 시 부활한 Player가 Spawn에서 Exit 재판정)이 남는다. 이 실패의 자동 보완 2/2회를 소진해 코드는 원래대로 되돌렸다. 기존 MP/SP 회귀는 의도적 기대값 갱신 후 PASS다. commit/push 없음.** 사용자 지정 Batch이며 Implementation Owner는 Claude, Review는 미정이다. 다른 작업의 미커밋 변경(SP Warm/Ivory/World, Codex 검사 동기화)은 보존했다.

- 변경:
  - [coop_graph_rules.gd](scripts/coop_graph_rules.gd): Stage 수(2)·Scene 경로·Item 종류·중력 방향·Graph ID(`소유자:번호`)·미분/적분 결과 계산.
  - [online_transport.gd](scripts/online_transport.gd): Host 확정 world snapshot(attempt·revision·terrain·중력·인벤토리·획득 Item·미리보기·Pause), Item 요청 검증/소비, 공동 리셋 `begin_joint_reset`, Stage 흐름 요청 `request_flow`(select/enter/lobby/stage_select/retry/next/pause/resume), Stage 1 전용 경로·Coin ID 일반화.
  - [coop_stage.gd](scripts/coop_stage.gd): Item·Hazard 등록, 실제 접촉 처리, Item UI·미리보기·사용자 Camera 전체 맵 줌아웃, 공동 Death(한 Host tick당 1회), EDIT 시작 위치 표시, 공동 Pause·확인 Dialog·Clear RETRY/NEXT/STAGE SELECT, 중력 방향별 이동 키 대응.
  - [coop_player.gd](scripts/coop_player.gd): 탈출한 body의 공동 리셋 부활, 공유 중력 적용.
  - [online_transport_screen.gd](scripts/online_transport_screen.gd), [coop_stage_select.gd](scripts/coop_stage_select.gd), [coop_stage_preview.gd](scripts/coop_stage_preview.gd): Stage 1·2 선택/Preview/Client 요청, ESC 위임.
  - 신규: [coop_stage_2.tscn](scenes/coop_stage_2.tscn), [coop_math_item.gd](scripts/coop_math_item.gd), [coop_hazard.gd](scripts/coop_hazard.gd)와 UID, [Co-op 규칙 검사](tests/online_coop_rules_validation.gd)와 UID, [runner](tests/run_online_coop_rules.ps1).
  - [coop_stage_1.tscn](scenes/coop_stage_1.tscn)·SP Script/Scene·Parser/미분·적분·Player/Graph Physics 변경 없음.
- Claude가 정한 세부 규칙:
  - Item 대상은 `소유자:번호` Graph ID(현재 플레이어당 `1:0`/`2:0` 하나). UI 기본 대상은 자기 Graph, ←=P1 Graph, →=P2 Graph. 적분 C 기본값 0, Tab으로 C 입력, 결과는 `(F)+(C)`.
  - 미리보기는 요청자마다 1개이며 두 사람이 동시에(같은 Graph도) 미리볼 수 있다. Host가 계산·확정하고, 지형이 바뀌면 남은 미리보기를 새 지형 기준으로 다시 계산한다. APPLY는 요청 당시 기준 수식이 현재 지형과 다르면 거부·미소비하고 미리보기를 갱신한다(오래된 대상 처리).
  - 중력 Item은 방향 패널(↑↓←→)만 열고 줌아웃·미리보기 없이 적용 즉시 두 Player에 공동 적용·1개 소비. 측면 중력에서는 SP와 같이 ↑/↓(A/D 포함)로 이동한다.
  - Pause는 어느 쪽이든 ESC로 열고 닫는 공동 상태다. 열면 미리보기를 지우고 두 Player 입력·물리를 멈추며 네트워크 poll은 계속한다. Item UI가 열려 있으면 ESC는 Item 취소가 먼저다.
  - 탈출한 Player·Pause·Clear 중 Item 요청은 Host가 거부한다. 같은 프레임 Death 여러 건은 다음 Host physics tick에 한 번의 공동 리셋으로 합친다.
  - 필드 Item 획득은 Host의 실제 Area 접촉 순서에서 처음 처리된 slot이 갖는다.
- Stage 2 테스트맵(1400×500 World, 격자 x0~28·y−1~9): 미분 Item (330,430), 중력 Item (660,430), 적분 Item (1310,430), Coin 3개, 공유 Exit (820,310), 오른쪽 정지 가시 (1470,446), 왼쪽 위아래 이동 위험물 (200,300). 권장 시작은 양쪽 `y = 2`.

| 검증 (Godot 4.7.2, localhost) | 결과 |
| --- | --- |
| 변경 Script `--check-only`, editor import | 오류 없음, import exit0 |
| 신규 `tests/run_online_coop_rules.ps1 -Headless` / 비-headless 1280×720 | 양쪽 끝까지 실행. 알려진 실패 1건 외 PASS → 종합 FAILED(exit1) |
| `.godot/mp8b2/run_pair.ps1 -NativePort -Headless`: MP1 transport, MP6 stage_load, MP5 carousel·coop_entry, MP7 graph_edit, MP8A play_phase, MP8B1 player_physics·presentation, MP8B2 prediction, MP9C edit_request, replay, name_input | 양쪽 PASS (stage_load·carousel·coop_entry는 아래 기대값 갱신 후) |
| `tests/run_online_objectives.ps1 -Headless`(MP9A) / `tests/run_online_respawn_camera.ps1 -Headless`(MP9B) | PASS / 기대값 갱신 후 PASS |
| SP `ui`·`fix`·`current_fix --phase=6`·`home`·`esc_navigation`·`world_visual`·`stage_minor_layout` | PASS (종료 시 기존 resource 경고만) |
| `warm_ui_validation` | 최초 FAIL(Stage Select 패널 1280×720에서 높이 737) → 이전/다음 버튼을 `EDIT 시작`과 같은 줄로 옮긴 뒤 PASS |
| `git diff --check` | PASS |

- 새 검사가 실제 입력·물리로 확인한 항목: EDIT 시작 위치 표시(확정 전 `시작 위치 미정` → 확정 후 표시, PLAY Spawn과 동일), Host/Client 실제 이동 Item 획득, 숫자키 열기·ESC 취소 미소비, 상대 Graph 미분 미리보기가 상대 화면에 Collision 없이 표시되고 상대 Camera·UI는 그대로, 사용자만 줌아웃, World 진행, APPLY 뒤 상대 소유 Graph의 실제 Collision 위로 낙하·소유자 색/Domain 유지, Client 적분 C(`-0.5`) 실제 LineEdit 입력·미리보기·적용 1개 소비, 오래된 기준 APPLY 거부·미소비, 공동 Pause 중 Client 예측 정지, 공동 중력 → 두 Player 낙사 → 리셋 1회(시작 수식·중력·인벤토리·필드 Item·Coin·미리보기 복원), 가시 실제 접촉 Death, 공동 R → EDIT(world 초기화), Clear 버튼(마지막 Stage NEXT 숨김), Client RETRY 요청 → 같은 Stage EDIT(시작 수식 유지), Host STAGE SELECT → 연결 유지, Client Stage 선택 요청 → Host 확정.
- **남은 실패(재현됨)**: 한 Player가 탈출한 뒤 다른 Player가 죽으면 두 Player가 Spawn으로 돌아가지만, 탈출했던 Player가 다음 physics step에 Exit에 다시 접촉한 것으로 확정되어 곧바로 다시 탈출 상태가 된다. 진단 로그상 body는 Spawn (470,355)에 있는데 Exit `body_entered`와 `overlaps_body`가 참이었다. 원인 추정: 순간이동한 kinematic body의 transform이 물리 서버에 반영되기 전에 Collision이 다시 켜져 이전 위치(Exit)에서 한 스텝 겹침이 생긴다. 보완 1(shape 즉시 활성화)·보완 2(순간이동 후 활성화 + `force_update_transform`) 모두 효과가 없어 되돌렸다. 같은 원인으로 MP9B 검사에서 리셋 직전 중앙 Coin 위에 있던 P2가 리셋 직후 그 Coin을 다시 획득한 것이 관찰됐다(추정). 다음 후보는 부활·리셋 body의 Collision을 한 physics step 뒤에 켜는 것이며 사용자 승인 후 진행한다. 재현: `tests/run_online_coop_rules.ps1 -Headless`, 로그 `.godot/coop-rules/*-host.out`의 `exit` 이벤트(attempt 1).
- 의도적으로 바꾼 기존 검사 기대값(규칙 변경 때문):
  - [online_stage_load_validation.gd](tests/online_stage_load_validation.gd): “Stage 2 placeholder 진입 불가” → Stage 2 선택 가능. “EDIT ESC → 공동 Lobby” → 확인 Dialog → 공동 Stage Select → Stage Select ESC → 연결 유지 Lobby.
  - [online_carousel_validation.gd](tests/online_carousel_validation.gd): Stage 1만/좌우 비활성 → Stage 1·2 사이 이동, 마지막 Stage 이후 없음. Client 키는 거부 → 요청이며 Host 확정, 직접 변경 API는 여전히 거부.
  - [online_coop_entry_validation.gd](tests/online_coop_entry_validation.gd): Stage 2 진입 불가 검사 제거(선택만 확인), Client 버튼 비활성 → 요청 가능 + `Host가 확정` 안내.
  - [online_respawn_camera_validation.gd](tests/online_respawn_camera_validation.gd): 개인 낙사·독립 Respawn → 한 명 낙사 = 공동 리셋(세대 번호가 두 slot 함께 1→2→3), 거의 동시 낙사 = 리셋 1회. Coin 유지 기대는 제거(Coin 0 복원은 새 검사가 확인). 위조/이전 세대 패킷 거부·Camera·공유 Exit 검사는 유지.
- Codex 최신 검사 수정 기록(작업 트리 근거): [online_objectives_validation.gd](tests/online_objectives_validation.gd)에 PLAY 전 양쪽 EDIT 검사 완료 barrier, [online_play_phase_validation.gd](tests/online_play_phase_validation.gd)의 `_ready_pair`에 Stage Select latch 연결 보장을 추가했다. 로그 `.godot/mp8b2/fresh-edit-mp8a-*`·`fresh-edit-mp9c-*`(양쪽 MP8A/MP9C PASSED)와 `.godot/mp9a/fresh-edit-native-*`(runner EXIT 0/0, 양쪽 MP9A PASSED)를 확인했다. 이번 회귀에서도 MP8A·MP9A·MP9C PASS.
- 사용자 보고: 실제 두 PC LAN에서 **R → 공동 EDIT 복귀가 정상 동작**했다(MP9C). 사용자 확인 결과이며 이번 Batch의 새 규칙(Item·공동 Death·Pause·Stage 2) LAN 검증은 아니다.
- 1900×960: 이번 pair는 모두 1280×720이다. 기존 비-headless Client 1900×960 창 정지 문제는 진단하지 않았고 미해결로 남는다. `online_lobby_validation`(MP2)은 MP5 이후 기대값이 낡아 실행 대상에서 빠진 기존 상태 그대로다(이번 회귀에서도 MP2 FAILED, 변경 원인 아님).
- 자동 검증하지 않은 흐름: Stage 1 Clear → `NEXT STAGE` → Stage 2 EDIT 전환(버튼·Host 처리 구현, 새 검사는 Stage 2의 RETRY/STAGE SELECT만 실행), Hosting 화면부터 Stage 2까지 한 번에 이어지는 실제 GUI 조작, Pause 화면의 STAGE SELECT·방 나가기, 왼쪽 이동 위험물 접촉 Death(가시 접촉만 실행).
- 직접 확인 필요: 두 PC에서 Item 획득·숫자키·상대 Graph 변형 체감, 미리보기와 원래 Graph 구분, 줌아웃 Camera의 가독성, 상대 화면에 UI가 뜨지 않는지, 공동 중력 조작감(측면 ↑/↓), 공동 Death 즉시 리셋 체감, Pause·확인 Dialog·Clear 버튼 Focus/마우스, Stage Select 버튼 배치, Stage 2 난이도·배치.
- 근거: ignored `.godot/coop-rules/{headless,native1280b,final-headless}-{host,client}.{out,err,engine.log}`, `sp-*.out`, `import.log`, `.godot/mp8b2/rules*-*`, `.godot/mp9a/rules-regress-*`, `.godot/mp9b/rules5-*`.

## 2026-10-06 — SP World 및 맵 Preview 시각 정리 (Claude 구현)

**SP World 표면·장애물·Coin·Inventory 색, PLAY World 표시 중앙 정렬과 좌표 격자 숨김, Stage Select 미니 Preview 팔레트를 정리했다. 관련 SP 검사와 Co-op Warm UI 검사는 최종 PASS다. 실제 플레이 체감과 대비는 사용자 직접 확인이 필요하다. commit/push 없음.** 사용자 지정 Batch이며 Implementation Owner는 Claude, Review는 미정이다. 다른 작업의 미커밋 변경은 보존했다.

- Asset: 신규 다운로드나 추가 없이 프로젝트에 이미 있는 Asset만 썼다.
  - World: Kenney Abstract Platformer CC0([License](assets/world/kenney_abstract_platformer/License.txt)). 실제 포함된 PNG는 `tileBlue_17`, `discGreen`, `spikesLow`, `enemySpikey_1`, `doorOpen(_top)`, `playerRed_stand` 6종이다.
  - UI: Kenney UI Pack 2.0 CC0([License](assets/ui/kenney_ui/License.txt)).
  - 기존 palette shader로 색만 바꿨다.
- 변경:
  - [stage_13_entity_visual.gd](scripts/stage_13_entity_visual.gd): 지형 Warm(tile accent `#C4895A`/shadow `#7A4A2C`, 밟는 윗면 `#E9C290` 3px), 가시·이동 위험물 `#E0604F`, Coin 테두리를 진하게. Coin 색 `#EDC76B`, Item 아이콘, Exit, Cyan Player는 유지.
  - [stage.gd](scripts/stage.gd): `show_coordinate_grid` 표시 플래그 추가.
  - [stage_13_ui.gd](scripts/stage_13_ui.gd): PLAY 중앙 정렬·격자 숨김, Inventory slot Navy, 배경 여유 영역.
  - [graph_editor.gd](scripts/graph_editor.gd): 중력 Overlay를 지도의 화면 위치에 맞춤, Scene 종료 시 화면 offset 초기화.
  - [stage_map_preview.gd](scripts/stage_map_preview.gd): SP `_draw`와 `set_stage`만 수정. Co-op Preview는 `_draw`를 재정의하므로 영향이 없다.
  - 검사 기대 2곳: [ui_validation.gd](tests/ui_validation.gd), [current_fix_validation.gd](tests/current_fix_validation.gd).
- PLAY 중앙 정렬:
  - root viewport의 canvas offset만 바꾼다. 기준은 Stage 그래프 영역과 RectangleShape 지형 Collision을 합친 범위를 지도 영역 중앙에 놓는 것이다.
  - 지도 배경은 반대로 밀어 화면에 고정한다. Item Workspace가 열려 있으면 패널 위 영역을 기준으로 다시 맞추고, 닫으면 복원한다.
  - EDIT에서는 offset 0이고 격자가 표시된다.
  - Node 위치, Graph Collision, spawn, Physics, 입력은 변경하지 않았다.
  - 측정 offset: Stage 1·5 (+150, +152), Stage 13 (+45, +117), Stage 16 (0, +127), Stage 5 Item 열림 시 1900 기준 y +44.
- 보완 2/2:
  1. 첫 렌더에서 Item Workspace가 중앙으로 내려간 World의 시작 발판을 가림 → Workspace 위 영역으로 재정렬하고 표시 상태 변화를 감시하도록 함.
  2. `ui_validation`의 "PLAY Map expands"와 `current_fix_validation`의 "Gravity Overlay covers only Map"이 `get_global_rect()`(World 좌표)로 비교해 실패. 화면상 지도는 그대로 확장되고 Overlay와 일치하므로, 두 검사를 화면 좌표(`get_global_transform_with_canvas`) 비교로 갱신했다. 기준은 완화하지 않았다.

| Godot 4.7.2 | 결과 |
| --- | --- |
| editor import | exit0, parse 오류 없음 |
| `world_visual` / `fix` / `stage_minor_layout`(Stage 5 Item 경로 포함) / `blink_hazard` / `orbit_hazard` / `esc_navigation` / `home` | PASS |
| `ui_validation`, `current_fix_validation --phase=6` | 최초 FAIL(위 보완 2) → 갱신 후 PASS |
| `post_play_fix_validation` `--item-resume-only` / pause / clear / stage-select-focus / edit-shortcuts(렌더) | PASS |
| `warm_ui_validation --render` (Co-op 화면) | PASS, Co-op Stage Select Preview 변화 없음 확인 |
| scratch 렌더 Stage 1·5·13·16 × EDIT/수식 입력 중/PLAY × 1280×720·1900×960, Stage 5 Item 열기·닫기, Stage 13 중력 Overlay | 30 PNG 직접 확인 |
| `git diff --check` | PASS |

- 근거: ignored `.godot/sp-world/*`, `.godot/post-play-*.png`. 이전 PNG는 scratchpad `godot-png-backup-ivory/`, `warm-ui-backup/`에 보존했다. 렌더는 scratchpad `sp-world/`.
- 직접 확인 필요:
  - EDIT→PLAY 전환 때 World가 이동하는 체감과, Item Workspace를 열고 닫을 때의 재정렬 체감
  - Warm 지형과 Graph 선·Coin·위험물 대비
  - 밟는 윗면 표시의 식별성
  - 중력 Overlay의 회색 dim(기존 dark dim이 Ivory 위에 놓인 것)
  - Stage Select Preview의 작은 지형·Item 식별
  - 실제 창에서의 전체 색감
- 미확인: Stage 1~16 전 Stage PLAY 렌더(대표 4개만 렌더), 측면·천장 중력 상태에서의 중앙 정렬 체감.

## 2026-10-06 — SP 좌표 공간 Ivory 색 체계 (Claude 구현)

**SP Gameplay 좌표 공간을 Co-op과 같은 색으로 바꿨다(Stage 1~16 공통, EDIT/PLAY 공통). 관련 SP 검사는 모두 PASS다. 실제 대비는 사용자 직접 확인이 필요하다. commit/push 없음.** 사용자 지정 Batch이며 Implementation Owner는 Claude, Review는 미정이다. 다른 작업의 미커밋 변경(Co-op script/test, 문서)은 보존했다.

- 변경:
  - [stage.gd](scripts/stage.gd): Grid `#DDD6C8`, Axis `#8C928F`, 좌표 글자 `#4D5654`. Stage 1~12·14~16과, 이를 상속하는 Stage 13 world visual이 모두 이 `_draw`를 쓴다.
  - [stage_13_ui.gd](scripts/stage_13_ui.gd): map_host 배경을 Ivory `#F4EFE3`로 변경.
  - [stage_13_entity_visual.gd](scripts/stage_13_entity_visual.gd): **대비 보완**. Player tint를 `#E8F2F5`에서 `#37CFC8`(Co-op 로컬 Player Cyan)로 바꿨다. 첫 렌더에서 거의 흰 Player가 Ivory 위에서 사실상 보이지 않았기 때문이다. SP 전용 파일이며 Co-op은 사용하지 않는다.
- 유지한 것: 지형 Navy, Coin(진한 테두리), Exit Mint, 위험물, Item, Graph 색, Stage Select 미니 Preview(Dark Navy), Stage 데이터·배치·수식, Graph 좌표·Collision, Physics, Camera, UI layout·입력·Focus, 점수·저장.

| Godot 4.7.2 | 결과 |
| --- | --- |
| editor import | exit0, parse 오류 없음 |
| `world_visual_validation` / `ui_validation` / `fix_validation` / `current_fix_validation --phase=6` / `stage_minor_layout_validation` | 모두 PASS |
| `blink_hazard_validation` / `orbit_hazard_validation` | PASS |
| `post_play_fix_validation --pause-only` / `--clear-only` (1280×720 `--render-post`) | PASS |
| scratch 렌더 Stage 1·5·13·16 × EDIT/수식 입력 중/PLAY × 1280×720·1900×960 | 24 PNG 직접 확인. Graph·Player·Coin·Exit·지형·위험물 식별 가능 |
| `git diff --check` | PASS |

- 보완 0회(검사 실패 없음). Player 색 조정은 렌더 대비 확인에 따른 의도된 변경이다.
- 근거: ignored `.godot/sp-ivory/*`. 이전 post-play·e-settings PNG는 scratchpad에 백업했다. 렌더는 scratchpad `sp-ivory/`.
- 직접 확인 필요:
  - EDIT 반투명 Graph 미리보기와 Graph 이름 label의 옅은 대비
  - Blink 위치 표시(A/B/C, NEXT)와 Orbit 궤도선의 옅은 대비
  - Cyan Player와 Mint Exit의 구분
  - 1280×720에서 좌표 숫자 가독성
  - 중력 Overlay(Stage 13), 미분·적분 Item 미리보기의 Ivory 위 표시(이번에 렌더하지 않음)
  - 실제 창에서의 전체 색감

## 2026-10-06 — SP Warm UI 정리 (Claude 구현)

**SP Stage Select·Gameplay EDIT/PLAY chrome·Pause/Clear·Audio Settings에 Warm UI 색 체계를 적용했다. 관련 SP 회귀 검사는 모두 PASS다. 실제 가독성·색감은 사용자 직접 확인이 필요하다. commit/push 없음.** 사용자 지정 Batch이며 Implementation Owner는 Claude, Review는 미정이다. 다른 작업의 미커밋 변경(coop_stage/online_transport, STATUS/AI_WORKLOG의 Co-op 정리 기록)은 보존했다.

- 변경 파일:
  - [prototype_ui_theme.tres](themes/prototype_ui_theme.tres): SP 전용 theme. 색만 Co-op Warm 값으로 바꿨고, 여백·글자 크기는 유지했다. CoralButton variation을 추가했다.
  - [stage_13_ui.gd](scripts/stage_13_ui.gd): Gameplay chrome
  - [graph_editor.gd](scripts/graph_editor.gd): Pause/Clear dim·제목·본문, 미분·적분 미리보기 문구, Domain 상태 문구의 색만 변경
  - [stage_select.tscn](scenes/stage_select.tscn)
  - [audio_settings.tscn](scenes/audio_settings.tscn): dim 색
- Home은 이미 Warm이라 다시 바꾸지 않았다.
- 적용 내용:
  - Cream 페이지와 상단 바, Soft Beige 패널·버튼, Navy 본문, Teal 제목.
  - Coral 주요 행동: Gameplay PLAY/APPLY, Stage Select PLAY.
  - 기존 Mint는 보조 강조로 유지: Pause RESUME, Clear NEXT STAGE, 선택된 Stage tile.
  - Gameplay Button Focus는 2px gold로 바꿨다. 이전 1px Mint는 Cream 위에서 잘 보이지 않는다.
  - Clear/Pause의 Mint 2px Focus는 유지했다(검사 계약).
- 보존한 의미 색:
  - Graph 수 Mint `#73E0CC` / 초과 시 Coin Yellow `#EDC76B`, 상단 COINS Coin Yellow: 같은 색을 Navy chip 위에 표시한다.
  - Item slot 강조색과 어두운 slot.
  - 오류는 빨강 계열(Cream 대비용 `#B8433A`), Domain OK는 초록 계열(`#2F7D4A`).
- **World 판은 그대로 유지했다**: map_host `#0B1420`, grid, Graph, entity. Stage Select 미니 Preview도 기존 어두운 World 표현이다. Camera, World 배치, Physics, Graph 좌표, Stage, 입력, Focus 이동 경로, 점수·저장·진행도는 변경하지 않았다.
- 레이아웃: Gameplay 스타일을 texture에서 flat으로 바꿀 때 이전 content margin(12/8)을 그대로 써서 패널 크기를 유지했다. 기존 지도 영역·우측 패널 크기 단언이 PASS했다.

| Godot 4.7.2 | 결과 |
| --- | --- |
| editor import | exit0, parse 오류 없음 |
| `ui_validation` / `fix_validation` / `current_fix_validation --phase=6` | 모두 PASS |
| `stage_minor_layout_validation` | PASS. Graph 수 Mint/Coin Yellow 정확한 색, H 숨김 포함 |
| `home_validation` / `esc_navigation_validation` | PASS |
| `post_play_fix_validation` `--pause-only` / `--clear-only` / `--stage-select-focus-only` / `--edit-shortcuts-only` (1280×720 비-headless `--render-post`) | 모두 PASS. Clear Mint 2px Focus 포함 |
| `audio_validation --render-audio` (1280×720) | PASS |
| scratch 렌더 Stage 1·13, EDIT/수식 입력 중/PLAY × 1280×720·1900×960 | 12 PNG, 패널 겹침·잘림 없음을 직접 확인 |
| `git diff --check` | PASS |

- 자동 보완 0회. 근거: ignored `.godot/sp-warm/*`, `.godot/post-play-{pause-menu,clear-retry-focus,clear-final-stage,stage-select-back-focus}.png`, `.godot/e-settings-{home,pause}.png`(이전 PNG는 scratchpad에 백업), scratchpad `sp-warm/*.png`.
- 직접 확인 필요:
  - Cream 위 Navy/Teal 글자와 Navy chip(COINS·Graph 수)의 가독성
  - gold 2px Focus의 식별성
  - Pause/Clear Cream dim에서 뒤 화면과 구분되는지
  - Audio Settings slider 색
  - Home에서 연 Audio Settings
  - 실제 창 크기에서의 색감
- 렌더하지 않은 화면: 미분·적분 Item Workspace와 중력 Overlay는 렌더로 직접 보지 않았다. 관련 기능 검사(current_fix phase 6, audio의 Stage 10 이벤트)는 PASS다.

## 2026-10-06 — Online Co-op 메서드 배치 정리 (동작 변경 없음)

- 별도 사용자 지정 메서드 정리. 현재 Gameplay ACTIVE Batch 없음, MP9C 완료/Owner Codex/Review Claude 및 CURRENT의 Batch/Owner/Status는 변경하지 않았다.
- [Transport](scripts/online_transport.gd): MP9C Toggle/수신/Host 확정/공동 EDIT 복귀 함수 4개를 PLAY 준비·확정·취소 함수 뒤로 이동하여 두 전환 흐름을 모았다. [Co-op Stage](scripts/coop_stage.gd): Respawn trace를 Respawn 처리 옆으로, Camera 정지를 Follow/정렬 함수 옆으로 이동했다.
- 변경 전 HEAD와 대조해 Transport 74개/Stage 37개 함수의 이름·시그니처·본문 및 선언부 동일 확인. 호출·검증 조건·패킷·signal 순서·Physics·Collision·Prediction·Respawn·R 동작 변경 없음. SP 파일·Scene·Resource·Test 변경 없음.
- Godot 4.7.2 `--headless --path . --editor --import --quit --log-file .godot/coop-method-cleanup-import.log`: exit0, parse/script 오류 없음. 기존 root certificate store 읽기 및 editor_settings 저장 권한 오류는 남는다.
- 기존 `.godot/mp8b2/run_pair.ps1 -Test online_edit_request_validation -Label coop-method-cleanup-mp9c -NativePort -Headless`: Host/Client exit0, 양쪽 MP9C PASSED. 같은 runner의 `-Test online_play_phase_validation -Label coop-method-cleanup-mp8a -NativePort -Headless`: Host/Client exit0, 양쪽 MP8A PASSED. 로그는 `.godot/mp8b2/coop-method-cleanup-{mp9c,mp8a}-{host,client}.{out,err,engine.log}`. 두 검사는 포트 경합을 피하여 순차 실행했다.
- `git diff`/함수 본문 동일성/`git diff --check` PASS. 보완 2회(이동 뒤 EOF 빈 줄 제거, 기록의 함수 개수를 실제 대조 결과로 정정), 기능 보완 없음. localhost headless 범위만 재검증했으며 기존 LAN/인터넷·실제 R 입력·UI 체감 잔여를 완료로 바꾸지 않는다. commit/push 없음.

## 2026-10-06 — MP9C 공동 R Toggle / Host 공동 EDIT 복귀

**MP9C 구현 및 타깃 localhost 두 peer 검증 완료. 자동 보완 0회, commit/push 없음.** 시작 working tree clean. 사용자 명시 구현 요청으로 수행했으며 CURRENT_PLAN의 Status / Owner / Review와 Co-op UI Batch 상태 값은 변경하지 않았다. MP9C NEXT / Codex / Claude 표시는 요청대로 유지한다.

- 사용자 확정 정책: 탈출한 Player도 R 요청 가능, STAGE CLEAR 이후 R 차단. EDIT 복귀 시 이번 PLAY 시작 수식은 CONFIRMED 유지, 양쪽 READY OFF.
- 변경: [Transport](scripts/online_transport.gd), [Co-op Stage](scripts/coop_stage.gd), 신규 [MP9C 타깃 검사](tests/online_edit_request_validation.gd) 및 UID. 기존 restart InputMap action 재사용. online_transport_screen/coop_player/실제 Physics·Collision·Prediction/Reconciliation/Interpolation/Scene/Resource/SP/Stage 배치/InputMap 변경 없음.
- 권한/전환: 각자의 로컬 desired intent/sequence와 Host 확정 edit_requests를 분리한다. reliable control channel0로 요청/전체 확정 상태를 전달하며 peer/slot·PLAY·session/load/transition·sequence 및 snapshot revision을 검증한다. 중복/오래된 요청, Client의 확정 상태 위조, non-Host snapshot을 거부한다. 한쪽 요청은 PLAY/실제 Physics를 유지하며 둘 ON일 때만 Host가 공동 EDIT를 확정한다.
- 복귀/reset: 기존 _play_graphs 시작 snapshot을 복원하고 Graph revision을 증가시켜 양쪽 시각 cache를 갱신한다. transition 증가로 이전 PLAY input/movement/Respawn/요청을 무효화한다. 기존 _reset_play/_reset_players/present_phase를 재사용해 TEAM COIN·exited·clear·respawn generation·ACK/input/history·body/follow를 정리한다. 양쪽 수식 입력도 복원, 실제 Graph Collision OFF/EDIT 입력 ON. 같은 수식 Confirm은 idempotent이고 READY를 명시적으로 다시 눌러 기존 양쪽 PLAY barrier로 재진입한다.
- HUD: 기존 Warm UI/이름·상태 행·P1 Cyan/P2 Coral marker/테두리 유지, 각 이름 아래 Host 확정 요청 표시. 이 변경은 Stage 표시와 Transport 상태만 연결하며 Physics는 재설계하지 않는다.

| 실행 명령 (Godot 4.7.2 / 기존 pair runner / UDP7777) | Host / Client |
| --- | --- |
| .godot/mp8b2/run_pair.ps1 -Test online_edit_request_validation -Label mp9c-initial -NativePort -Headless | exit0 / exit0, MP9C PASSED |
| 같은 명령 -Label mp9c-rtt100 -Rtt 100 -Jitter -Reorder | exit0 / exit0, MP9C PASSED |
| .godot/mp8b2/run_pair.ps1 -Test online_edit_request_validation -Label mp9c-native1280 -NativePort | exit0 / exit0, MP9C PASSED (1280×720 비-headless, 1900 resize 없음) |
| .godot/mp8b2/run_pair.ps1 -Test online_play_phase_validation -Label mp9c-play-regression -NativePort -Headless | exit0 / exit0, MP8A PASSED |

- 타깃 검증: 양쪽 실제 R ON/OFF·빠른 OFF/ON·한쪽 요청 중 Host/P2 실제 이동 및 Coin 접촉·탈출한 Host 요청·양쪽 요청 두 순서→양쪽 EDIT·시작 수식 복원·Coin visual/Exit/Clear/입력/Player/follow 초기화·재Confirm/READY/PLAY·오래된 transition 실제 ENet 요청·peer/slot/session/load/phase/sequence/확정 snapshot 위조 거부·Clear 후 양쪽 R 차단·session close 요청 초기화 PASS. 시작 수식 복원에는 Host-only formula 상태 변경 fixture를 사용했고, Clear 차단에는 Host contact 확정 fixture를 사용했다. 새 Item/변형 Gameplay를 구현한 것이 아니다.
- trace 근거: ignored .godot/mp8b2/mp9c-{initial,rtt100,native1280,play-regression}-{host,client}.{out,err,engine.log}. initial Host 요청 sequence P1 1/2/3, P2 1~5; 둘 ON 후 transition3→4 joint_edit_commit, 재PLAY5→EDIT6, 재PLAY7 및 Clear 차단까지 PASS. 프로세스별 ms는 서로 같은 clock으로 비교하지 않는다.
- import: Godot --headless --path . --editor --import --quit --log-file .godot/mp9c-import.log exit0/새 parse·script 오류 없음. root certificate store 및 editor_settings 저장 권한 오류는 기존 환경 제한으로 남는다. pair에서도 인증서 경고가 있으며 이를 해결했다고 기록하지 않는다. git diff/새 검사·UID/문서 링크 검토 및 git diff --check PASS.
- 한계/직접 확인: 실제 두 PC LAN/인터넷·OS R 키/반복 입력·Warm HUD 요청 행 가독성·EDIT 복귀 조작감은 미확인. RTT fixture는 이동/input snapshot만 지연시키며 R control packet의 인터넷 지연 검증은 아니다. 기존 MP9B headless fresh-session 실패·1900×960 비-headless 창 정지·IME·환경 경고는 별도 미해결 이력이다.
- 문서 불일치: 요청대로 CURRENT 파일은 수정하지 않았다. CURRENT_GOAL의 R 미구현/실행 대기 문구 및 CURRENT_PLAN의 NEXT(미착수) 표시는 이번 구현 사실과 불일치하며, 최신 구현·검증 사실은 이 절을 따른다. 다음 Batch를 시작하거나 상태 값을 임의 변경하지 않았다.

## 2026-10-06 — MP8A headless 검사 동기화 보완 (검사 파일만, 상태 값 변경 없음)

**아래 Co-op UI 시안 반영 절의 MP8A headless FAIL 2건에 대한 검사 동기화만 수정했다.** Co-op UI 시안 반영은 IMPLEMENTED / 검증 잔여, Owner Claude, Review 미정 그대로이고, MP9C는 NEXT / Owner Codex / Review Claude 그대로다. 이번 headless 검사 수정은 UI 직접 확인 잔여를 대체하지 않는다. Gameplay/Transport/Stage/SP 코드와 다른 검사는 변경하지 않았다.

- 로그로 확인한 사실:
  - 1차 실패(`.godot/mp8b2/coop-ui-play-*`)는 두 번째 세션에서 Client가 `stage_select`(ms 3057)를 받은 지 1ms 뒤 `stage_fade_out`(ms 3058)을 받았다. 기존 `_ready_pair()`의 현재 phase 폴링이 이를 놓쳐 Client는 `Ready/Fade Stage Select`, Host는 이어서 `Bidirectional Ping/Pong` timeout으로 실패했다.
  - 2차 실패(`coop-ui-play-r2-*`)는 같은 load(3)에서 Client가 먼저 새 EDIT에서 정상 Confirm(revision1)했고, 그 뒤 Host가 `New EDIT Graph/READY clean`(revision0)을 검사해 실패했다.
- 확인하지 못한 것(가설): 이번 UI 변경이 Host 측 진행 시점을 늦춰 경쟁 빈도를 높였는지는 측정하지 않았다.
- 변경: [online_play_phase_validation.gd](tests/online_play_phase_validation.gd)만 수정했다. [online_graph_edit_validation.gd](tests/online_graph_edit_validation.gd)는 필요하지 않아 변경하지 않았다.
  1. `transport.changed`에 연결한 latch가 `stage_select`를 `"<session>/<load>"`로 기록한다. 이 파일에서 재정의한 `_ready_pair()`는 시작 때 latch를 비우고, 현재 session의 Stage Select 관측을 기다린다. 대기 문구는 기존 `Ready/Fade Stage Select`, timeout은 15초 그대로다.
  2. `_enter_clean()`의 기존 두 검사(stale PLAY 없음 / revision0·READY 없음) 뒤에, 양쪽 peer가 `clean-edit-<role>-<session>-<load>` 표식을 남긴다. 상대 표식을 확인한 뒤에만 다음 단계(Confirm 등)로 진행한다.
  - 기존 assertion은 삭제하거나 완화하지 않았고, 고정 sleep이나 대기시간 증가도 쓰지 않았다.
- 표식 고유성: session ID(peer 공유 무작위 값)와 load ID를 키에 포함하고, 기존 runner가 실행 시작 때 `.godot/mp6` 확장자 없는 표식을 지운다. 실행 후 표식은 role당 3개(같은 Host session의 load1·load3, fresh session load1)로, load 단위 구분이 실제로 쓰였다.
- 검증: 기존 절차 `.godot/mp8b2/run_pair.ps1 -Test online_play_phase_validation -NativePort -Headless`를 5회 반복(`mp8a-sync-1`~`5`)했다. 5회 모두 양쪽 `MP8A VALIDATION PASSED`, ERROR/SCRIPT ERROR 0건이다. 보완은 0회(최초 수정으로 통과)다.
- 한계: 간헐 경쟁이므로 PASS 횟수는 해결 증명이 아니라 “관측된 5회 범위에서 재현되지 않음”이다. 앞서 원본 HEAD의 단일 PASS도 회귀 부재의 증명이 아니다. 비-headless pair(Client 1900×960 창 정지), MP9B headless 새 세션 실패 등 아래 절의 다른 FAIL 항목은 이번 범위가 아니며 그대로 남는다.

## 2026-10-06 — Co-op UI 시안 반영 (Claude 구현, MP9C와 분리)

**Home·Co-op Stage Select·Co-op Edit·Co-op Play HUD 표시 변경 구현. 로직 회귀는 headless pair로 PASS했으나, 비-headless pair는 현재 실행 환경에서 Client 창이 1900×960으로 바뀔 때 연결이 끊겨 FAIL했다. 이것을 전체 PASS로 기록하지 않는다. commit/push 없음.** 사용자 지정 Implementation Owner는 Claude, Review는 미정이다. 시작 시 있던 다른 Agent의 미커밋 문서 변경(AGENTS/AI_WORKLOG/CURRENT_GOAL/CURRENT_PLAN, untracked CLAUDE.md)은 보존했고, 대상 UI 파일과 겹치는 미커밋 변경은 없었다.

- 변경: [home.tscn](scenes/home.tscn)(Formula 문구, KeyHint Label 1개), [home_graph_art.gd](scripts/home_graph_art.gd), [coop_stage_select.gd](scripts/coop_stage_select.gd), [coop_stage_preview.gd](scripts/coop_stage_preview.gd), [coop_stage.gd](scripts/coop_stage.gd), [coop_player.gd](scripts/coop_player.gd)(이름표 표시만), [coop_exit.gd](scripts/coop_exit.gd)(`_draw`만), [online_transport_screen.gd](scripts/online_transport_screen.gd)(Stage Select에 이름/Ready 전달 1줄). 검사 기대 수정: [presentation 검사](tests/online_presentation_validation.gd), [MP8A 검사](tests/online_play_phase_validation.gd)의 `reference_label` → `edit_status_panel`/`edit_status_labels`.
- Home: 기존 버튼 3개(순서·signal·Focus·ESC 종료 확인)를 유지했다. 그래프 장식은 Cyan/Coral 두 곡선이 한 점에서 만나는 그림(`f(x) = g(x)`, Player 2개, Exit)으로 바꿨고, 버튼 아래에 `방향키 이동 · Enter 선택 · ESC 종료` 안내를 추가했다. SP Stage Select·Theme는 변경하지 않았다.
- Stage Select: 실제 Stage 1 카드만 유지하고, Transport의 `player_names`/`lobby` 값으로 P1/P2 이름과 READY 칩을 표시한다. Preview에 고정 편집 담당 영역 띠(P2 x0~14 / P1 x14~28, `coop_graph_rules` 값)를 그린다. Host 진입 버튼 문구를 `EDIT 시작`으로 바꿨다. 동작은 기존 `enter_requested` 그대로이며 Preview·BACK/PING/방 종료·ESC 흐름은 유지했다.
- Edit:
  - 헤더 네트워크 버튼을 96×36으로 줄였다.
  - `P# 담당 Graph · x 범위 · 이 Graph 위를 상대 P# 이름 플레이어가 달립니다` 안내를 표시한다.
  - P1/P2 상태 카드는 소유 색 테두리로 이름·(나)·Graph 확정/작성 중·READY를 보여 준다.
  - Composer는 비활성 상태 그대로 한 줄 HFlow로 압축했다. 버튼은 disabled/FOCUS_NONE을 유지한다.
  - Host PLAY 비활성 이유(`상대 연결 대기`/`Graph 상태 대기`/`대기: P# Graph 확정, P# READY`)를 기존 transport 상태로 표시한다. 실제 판정은 기존 `request_play()` 재검증 그대로다.
  - **Preview는 700×500 비율의 Viewport와 균일 zoom**을 쓴다. 이전 축별 zoom의 기울기 왜곡을 제거했고, 표시 범위는 정확히 담당 x범위다. World·Graph·Domain·Collision·입력 매핑은 바꾸지 않았다. 1280×720에서 Preview는 약 479×342로, 이전(976×236)보다 높이는 크고 폭은 작다.
- Play HUD:
  - 이름·상태를 `P# [✓ ]이름 · 플레이 중/탈출 완료` 한 줄로 바꾸고, Team Coin은 Coin 색 marker가 있는 별도 행으로 표시한다. 위치(20,20), 소유 색 marker, 초록 테두리, `TEAM COIN n / 3` 문구는 유지했다.
  - 이름표는 소유 색 테두리 pill로 바꾸고 body 위 중앙에 놓는다. 두 이름표가 겹치면 Stage `_process`가 표시 offset만으로 좌우(최대 36px)로 벌리고, 그래도 겹치면 P2를 위로 올린다.
  - Co-op `SharedExit`는 `coop_exit.gd` `_draw` override로 Warm 문 모양이다. SP `exit.gd`/Area shape(30×60)는 변경하지 않았다.

| Godot 4.7.2 실행 | 결과 |
| --- | --- |
| editor import | exit0, parse 오류 없음 |
| `home_validation` | PASS(종료 시 기존 2 resources 경고) |
| `warm_ui_validation --render` | 1280×720/1900×960 PASS, Home·Stage Select PNG 직접 확인 |
| `online_name_input_validation` / SP `ui_validation` | 각 PASS |
| presentation pair headless UDP7777 | 양쪽 `MP8B1.5 PRESENTATION PASSED`. EDIT 7:5 비율·균일 zoom·정확한 담당 범위·상태 카드·PLAY 전체 창·중앙 교차 포함 |
| presentation pair 비-headless | **FAIL 2회**(최초 + 재실행 1). 양쪽 EDIT 검사는 통과했으나, Client가 1900×960 창 변경 직후 프레임 출력이 멈추고 ENet 연결이 끊김. 원본 HEAD worktree로 같은 비-headless 대조 실행도 Client 연결 해제로 FAIL |
| MP9A objectives pair headless | 양쪽 `MP9A VALIDATION PASSED`(한 줄 HUD·Team Coin·✓/초록 테두리 검사 포함) |
| MP5 Stage Select carousel pair headless | 양쪽 PASS |
| MP9B respawn/camera pair | headless: Respawn·Camera 구간 이후 새 세션 `Both flat Graphs READY`/`Ready/Fade Stage Select` FAIL(이전 Batch의 headless fresh EDIT 시점 실패 이력과 같은 구간). 비-headless: Client 1900 Camera 검사 직후 같은 연결 끊김으로 Host `P2 individual fall/Respawn complete` FAIL |
| MP8A play-phase pair headless | **FAIL 2회**: 1차 Lobby Ping/Pong 재접속 구간, 재실행 2차 새 세션 `New EDIT Graph/READY clean`(trace상 Client가 먼저 새 EDIT에서 정상 Confirm해 revision1이 된 뒤 Host가 revision0을 검사한 시점 경쟁). 원본 HEAD worktree 대조 headless는 PASS. 이번 변경이 시점에 영향을 줬을 가능성을 배제하지 못함 |
| `git diff --check` | PASS |

- 재검증은 2/2회(presentation 비-headless 재실행 1, MP8A 재실행 1)이며 코드 보완은 0회다. 이후 추가 수정은 하지 않았다. 근거 로그: ignored `.godot/coop-ui/*`, `.godot/mp8b2/coop-ui-*`, `.godot/mp9a/coop-ui-headless-*`, `.godot/mp9b/coop-ui-{headless,native}-*`, PNG `.godot/warm-ui/*`, `.godot/mp8b15/{edit,play}-*`.
- 환경 관찰(미확정): 현재 디스플레이는 논리 1440×900(2880×1800, 200%)이며, 1900×960 테스트 창이 화면보다 커서 Client 정지에 영향을 줬을 수 있다.
- 남은 문제: 비-headless pair의 Client 1900 창 정지/연결 끊김, MP8A headless 2차 시점 경쟁(원본은 PASS), MP9B headless 새 세션 실패. 재현: `.godot/mp8b2/run_pair.ps1 -Test online_presentation_validation -NativePort`(비-headless), `-Test online_play_phase_validation -NativePort -Headless`, `tests/run_online_respawn_camera.ps1 [-Headless]`.
- 직접 확인 필요: Home 장식·키 안내 가독성, Stage Select 칩/담당 띠, 1280×720 EDIT Preview 크기(작아진 폭)·안내 문구 길이·12자 이름, PLAY 비활성 이유 문구, 한 줄 HUD·Team Coin, 두 Player가 만날 때 이름표 분리, Warm Exit 식별. 실제 두 PC/LAN·IME는 기존 잔여 그대로다.

## 2026-10-06 — Co-op UI Repair / Windows 한글 IME 진단 (부분 완료)

**Home·Co-op Stage Select·EDIT UI 수리와 관련 자동 검증 완료. 한글 IME의 ‘김남형 → 형만 남음’은 실제 Windows 입력으로 재현했으며 미해결이다. IME 수정 완료로 기록하지 않는다.** 지정 순서 AGENTS → CURRENT_GOAL → CURRENT_PLAN → 최신 Multiplayer STATUS 절 → UI_GUIDE 확인, 과거 STATUS 전체 재독 없음. 시작 미커밋 Warm UI/문서/검사 변경을 보존했고 이번 결과 문서는 STATUS/AI_WORKLOG만 갱신했다. commit/push 없음.

- 이번 추가 변경 파일: [Home script](scripts/home.gd), [Co-op Stage Select script](scripts/coop_stage_select.gd), [Co-op EDIT presentation](scripts/coop_stage.gd), [이름 입력 UI](scripts/online_transport_screen.gd), [presentation 검사](tests/online_presentation_validation.gd), 신규 [이름 입력 회귀 검사](tests/online_name_input_validation.gd)·UID. Scene/Theme 추가 수정 없음. 기존 Warm Cream/Coral/Mint/Kenney·Graph Preview를 재사용했다.
- Home: Scene의 실제 CRLF가 Label에서 빈 줄 하나를 추가하는 것을 확인(UTF8 13,10/3줄 높이)하고 명시적 단일 LF `GRAPH\nESCAPE`로 표시한다. Stage Select: 중심 `STAGE 1`, 주요 `PLAY`, 개발 설명/SELECTED 제거, 실제 단일 Stage1 snapshot Preview·카드 확대, Coin/공유 Exit/READY 보조 정보만 간결하게 유지한다.
- EDIT: Preview를 넓히고 작은 P1/P2 실제 이름·Graph 확정/작성 중·READY/NOT READY 패널과 하단 Formula Workspace로 구분했다. P1 정확히 x14~28, P2 x0~14; 기존 World 700×500 범위를 EDIT Camera의 **축별 표시 zoom**으로 pane에 맞춘다. World/Graph/body transform·domain·collision 데이터는 바꾸지 않았다. 따라서 EDIT의 Coin/Graph label 비율은 가로로 늘어나며, 균일한 PLAY zoom/Follow Camera는 그대로다. 표시 비율/작은 좌표 가독성은 직접 확인 잔여다. Confirm → Ready → Host PLAY와 Client 일반 안내 Label 유지, Composer 후보는 모두 disabled/‘준비 중’이며 parser/Composer 동작 구현 없음.
- 이름 입력 코드 보완: 이름 Focus 중 상위 `_input`은 이벤트를 처리하지 않고 기본 LineEdit에 맡긴다. Enter 뒤 편집 모드 유지, 방향키/포커스 복귀 때 기본 `edit()`를 deferred로 호출한다. 이름 문자열을 다시 쓰는 text_changed 핸들러/글자별 trimming/한글 조합 구현/OS 설정 변경 없음. 이 보완은 포커스 회귀에는 유효하지만 보고된 앞 음절 유실을 해결하지 못했다.
- 실제 IME 근거: Computer Use로 Godot Game View에서 새 음절로 넘어갈 때 이전 글자 유실을 관찰했고, 독립 실행에서도 사용자가 동일 증상을 확인했다. 임시 읽기 전용 로그에서 `ime=김 → 남 → 형`, `text=""`, `caret=0`, `selection=""`가 유지되고 Enter 시 **unicode54805(형) 한 개**만 LineEdit gui_input/text_changed에 도착하여 `text="형"`, caret1이 됐다. 사용자는 Enter 후 IP 칸 클릭 뒤에도 ‘형’만 남음을 확인했다. 이전 확정 text를 앱 코드가 덮어쓴 문제가 아니라 **앞 음절 확정 이벤트가 기본 LineEdit에 도착하지 않는 경계**까지 좁혔다. 정확한 Windows IME/엔진 내부 원인은 미확정이다. [해당 엔진 LineEdit](https://github.com/godotengine/godot/blob/ed1daf0bf/scene/gui/line_edit.cpp#L1593) 및 [Windows IME/event buffer](https://github.com/godotengine/godot/blob/ed1daf0bf/platform/windows/display_server_windows.cpp#L6330) 소스를 대조했으나 엔진 교체/패치나 직접 조합 우회는 하지 않았다. 임시 Timer/로그 코드는 제거, 비교 검증 때 바꾼 에디터 임베딩 선택은 복원했다.
- Godot4.7.2 검증: Warm UI native logical 1280×720/1900×960 Home/idle/Host/Join/Stage Select rect PASS/10 PNG. UDP7777 비-headless localhost presentation `ui-repair-native-layout` 양쪽exit0/8 PNG/PASS: 정확한 EDIT domain(Host820~1520/Client120~820), native 1280 pane976×236·1900 pane1596×476, 동일 World/실제 Graph collision/confirmed READY·PLAY barrier·기존 중앙 교차·cleanup. 기존 canvas_items presentation `ui-repair-final`도 양쪽exit0. 실제 PNG로 두 해상도 Home/Stage Select/Host·Client EDIT 배치 확인.
- Stage Select pair `ui-repair-select` 양쪽exit0/PASS: 실제 Stage1만, Host/Client 입력 권한, Ready/Fade/ESC Lobby/Ping/종료. 포함된 SP Stage Select A/D 비이동·방향키·Enter/Space 및 실제 SP Player A/D 검사 PASS. Home navigation/focus/theme 검사 exit0/PASS. 신규 이름 검사 exit0/PASS: 영문/김남형/혼합/12 Unicode 문자 **각 확정 문자 보존**, Backspace, Enter 뒤 타이핑, Focus 왕복, ESC 상위 navigation 방지, Host 실제 이름 읽기/trim. 이는 OS 조합 PASS가 아니다.
- 자동 보완/재검증 **2/2회 종료**: 1차 제목 추가 빈 줄 제거, 2차 EDIT 상태 Label fill/top 정렬·패널 높이 축소 및 native logical presentation 검사 보강. 더 이상의 자동 수정은 하지 않았다. 최종 editor import exit0/새 parse·script 오류 없음, `git diff --check` PASS, 이번 절의 로컬 문서 링크·신규 검사/UID 확인 PASS. import의 editor_settings 저장 권한 오류는 남으며 성공으로 처리하지 않는다. Production Transport/Player/Physics/Respawn/Prediction/MP9C·맵 Scene/InputMap/SP GraphEditor는 diff 없음, 기존 함수 중 변경은 Co-op 표시/배치 문자열에 한정됐다.
- 근거: ignored `.godot/ui-repair/{repair1-layout,names,home,final-import}*`, `.godot/ui-repair/native-ime-user.log`, `.godot/mp8b2/ui-repair-*`, `.godot/warm-ui/*`, `.godot/mp8b15/{edit,play}-*`. 남은 항목: **실제 Windows 한글 음절 확정 유실 해결**, native IME Backspace/혼합/Focus 재검증(확정 문자 자동 검사와 별개), EDIT 비균일 Preview/긴 이름 가독성 직접 확인, 실제 LAN/인터넷. root certificate 접근 오류와 기존 Home 종료 4ObjectDB/2resource 경고는 유지한다. Gameplay/Network/Physics/Respawn/Prediction/공동 R/Item/Pause/새 콘텐츠 수정 없음.

## 2026-10-06 — Multiplayer 중심 Warm UI Batch

**지정 5화면 UI 구현·두 해상도 렌더/localhost 회귀 완료. commit/push 없음.** 시작 시 STATUS/AI_WORKLOG/CURRENT 및 physics/prediction 검사에 기존 미커밋 변경이 있었으며 보존했다. 먼저 AGENTS/CURRENT/최신 Multiplayer 절만 확인했고 과거 STATUS 전체는 다시 읽지 않았다.

- Scene: [Home](scenes/home.tscn), [Hosting/Join/Lobby](scenes/online_transport.tscn), [Co-op Stage Select](scenes/coop_stage_select.tscn). Script: home/home_graph_art/online_transport_screen/coop_stage/coop_stage_select, 신규 [실제 맵 Preview](scripts/coop_stage_preview.gd). Theme: Home 전용 theme 수정, 신규 [Co-op Theme](themes/coop_ui_theme.tres). SP prototype_ui_theme/ui_theme/GraphEditor/Player/Stage 데이터·Co-op Transport/Physics/prediction/Respawn 로직은 변경하지 않았다.
- UI_Imageset의 따뜻한색감UI개선 7개 PNG를 직접 확인. Warm Cream 배경, Soft Beige 패널, Navy 본문/얇은 테두리, Coral 주요 시작/확정, Mint Co-op/Ready와 기존 Kenney 버튼 texture를 사용한다. 이미지의 맵/플랫폼/추가 Slot/16 Stage grid/장식/gradient/glow는 복제하지 않았다. Audio Settings의 기존 기능/독립 화면은 유지한다.
- Home: 기존 타이틀·게임 시작·Audio·Graph illustration을 유지하고 Online Co-op 직접 진입 버튼 및 3버튼 Focus/modal 잠금을 연결했다. 이전 실제 Home 코드에는 Online 버튼이 없었다.
- Lobby: 왼쪽 HOST/JOIN 탭·이름/IP·Host Room/Join Room, 오른쪽 정확히 2개 참가자 이름/Ready 텍스트·Ready/Back, 상단 연결 상태. Ping/방 종료/연결 해제 기능은 유지하고 메시지는 최근 3줄로 표시한다. 양쪽 Ready 자동 Stage Select 전환을 보존하여 별도 가짜 START를 만들지 않았다.
- EDIT: 기존 SP builder의 **Co-op 인스턴스만** 스타일 수정, Preview와 입력 workspace 분리/resize fit, Confirm/Ready/Host PLAY 유지. 수식 아래 후보 20버튼은 모두 disabled/focus 없음·‘준비 중 / 직접 타이핑’ 명시. Parser/Composer 기능 추가 없음. PLAY: 전체 World/기존 Follow Camera 그대로, 작은 좌측 HUD에 색 marker+P1/P2 실제 이름+플레이 중/탈출 완료, TEAM COIN. 미래 MP9C 상태를 위한 이름 아래 여백만 확보하며 R 아이콘/기능은 표시하지 않는다.
- Stage Select: 실제 Stage 1 카드만 표시, 실제 detached Scene의 Coin/공유 Exit 위치를 snapshot한 Preview, Lobby READY 완료 안내/Host EDIT 진입/Back. 미구현 Stage 2 카드는 숨겼고 Transport의 placeholder 방어 계약 자체는 유지한다. Graph와 Spawn은 수식 확정 전 미정이므로 Preview에 임의 발판/Player를 만들지 않는다.
- 검증: Godot4.7.2 editor import exit0/parse 오류 없음. `tests/warm_ui_validation.gd -- --render`는 1280×720/1900×960 **native logical canvas**의 Home/idle/Host/Join/Stage Select visible control rect PASS/10 PNG; 기존 canvas_items 렌더도 PASS. presentation native UDP7777 pair `warm-ui-repair1` 양쪽 exit0/EDIT·PLAY 8 PNG/World transform·실제 Graph Collision·READY·PLAY barrier·중앙 교차·cleanup PASS. 생성된 Home/Hosting/Stage Select/EDIT/PLAY PNG를 직접 시각 확인했다.
- 회귀: Home navigation/focus/theme PASS. Stage Select `warm-ui-stage-select` headless pair 양쪽exit0/단일 Stage·Host/Client 입력 제한·양쪽 Ready/Fade·ESC 공동 Lobby·Ping/종료 PASS. MP9B **비-headless** `warm-ui-native` pair 양쪽exit0/PASS: 개인/동시 낙사·새 입력/prediction reset·Camera·Coin 유지·공유 Exit 정순/역순/동시·3회 Clear·fresh session/load·cleanup. `git diff --check` PASS.
- 자동 보완/재검증 2/2: 1차 최초 EDIT 패널 minimum height 잘림 → 높이400/Preview 분리로 presentation PASS. 추가 headless MP9B 실행은 마지막 fresh EDIT에서 Client의 ‘PLAY_CAPABLE never starts PLAY’ 시점 assertion 실패 및 Host null body 연쇄 로그가 남았다. production Gameplay 수정 없이 기존 비-headless 방식으로 재확인하여 전체 MP9B PASS. headless 전체 PASS라고 주장하지 않으며 초기 로그도 유지한다. 근거: `.godot/warm-ui*`, `.godot/mp8b2/warm-ui-*`, `.godot/mp8b15/{edit,play}-*`, `.godot/mp9b/warm-ui-{regression,native}-*`.
- 남은 문제/직접 확인: 실제 두 PC LAN/인터넷·OS IME/12자 이름 가독성·버튼/Preview 사용감은 사용자 직접 확인 필요. 기존 root certificate/editor settings 접근 및 Home 종료 ObjectDB/resource 경고 유지. headless MP9B 시점 검사 실패는 이 Batch에서 추가 보완하지 않았다. MP9C/활성 Composer/Item/Pause/SP Stage UI 개편은 미구현·범위 밖이다.

## 2026-10-05 — MP9B 후속: MP8B2 regression 낙사 기대 수정

**기존 MP8B2 regression FAIL 해결. production Gameplay/UI_GUIDE/MP9C 변경·commit/push 없음.** 시작 working tree clean, HEAD/main/origin/main `de2ecc3`(Complete MP9B personal respawn and follow camera). read-only `git ls-remote origin refs/heads/main`도 `de2ecc30ae0c7b0f93071b83bd120d288feca7f7`로 일치하여 MP9B commit/push를 확인했다. 기본 sandbox의 원격 조회는 연결 제한으로 실패했으며 읽기 전용 확대 실행으로 확인했다. 아래 MP9B 최초 regression FAIL은 당시 이력이다.

- 수정: [prediction 검사](tests/online_prediction_validation.gd), [상속 Physics 검사](tests/online_player_physics_validation.gd). 부모 Host의 기존 낙사 블록을 `_host_fall_checks()`로 그대로 추출하여 나머지 Host/barrier/authority/cleanup/jump 흐름을 재사용한다. prediction 자식만 이 함수를 override하며 부모의 기존 assertion은 삭제/약화하지 않는다.
- 변경 기대: 고정110tick 후 계속 낙하 중이어야 한다는 기대 대신 **실제 Graph 끝 낙하 관측 → Host 개인 Death → 해당 generation 정확히+1 → 원래 slot Spawn/zero velocity/grounded false authoritative reset → 실제 Graph 재착지**를 Host P1/P2와 Client P2에서 검증한다. 재착지 때 spawn X/velocity0/실제 접지도 검사하여 이전 방향 replay를 허용하지 않는다. 기존 P2 one-step prediction/history/replay·small12px/large150px correction·remote interpolation·snapshot/authority 거부·jump sequence·fresh session/cleanup 검사는 모두 유지한다.
- 실제 Godot4.7.2/원본 UDP7777: `respawn-expect0` 비-headless prediction pair 양쪽exit0/PASS, `respawn-expect100` 비-headless RTT100+jitter/reorder/duplicate-jump pair 양쪽exit0/PASS. 각각 max history11/26, replay8/16, 이동 correction0/0px, 중간 interpolation189/187frame, stale snapshot0/45. Host 중복 jump 소비1회 유지. 인공 지연은 인터넷 결과가 아니다.
- 최소 회귀: 변경한 부모의 `respawn-expect-physics` headless pair 양쪽exit0/PASS, `respawn-expect-replay.log` 8geometry 위치오차0/velocity·ACK/history/jump/expiry 계약exit0/PASS. 변경 GDScript는 실제 실행으로 parse 확인. diff/check·현재 문서 링크 검사 PASS. 근거는 ignored `.godot/mp8b2/respawn-expect*` role별 out/err/engine.log 및 replay log, 기존 `.godot/mp8b2/run_pair.ps1 -Test online_prediction_validation -NativePort -Rtt 100 -Jitter -Reorder -DuplicateJump`로 재현한다.
- 최초 수정으로 PASS하여 추가 자동 수정/재검증 **0회(최대2회)**. 이번 범위에서 assertion/parse 실패 없음. 기존 root certificate 접근 경고와 이전 환경/cleanup 제한은 유지, LAN/인터넷·직접 조작감 확인 잔여도 그대로다. CURRENT에서 해결된 regression 잔여만 제거하고 후속 R/Composer 방향은 보존했다.

## 2026-10-05 — MP9B 공통 Exit 1개 / 개인 낙사·Spawn Respawn / Follow Camera

**MP9B 구현·필수 localhost 두 비-headless 프로세스 검증 완료. 기존 MP8B2 회귀 pair는 옛 낙하 기대에서 실패하여 전체 회귀 PASS로 처리하지 않는다. 자동 보완 2/2회 종료, MP9C·commit/push 없음.** 시작 working tree clean/MP9A commit baseline. 사용자 보고 MP8B2 두 PC LAN 정상은 이전 근거이며 이번 MP9B LAN/인터넷 결과로 확대하지 않는다. 아래 MP9A의 Exit 2개/고정 PLAY Camera/Death 미구현은 당시 이력이다.

- 수정 구현: [Stage Scene](scenes/coop_stage_1.tscn), [Stage/Camera](scripts/coop_stage.gd), [Player reset](scripts/coop_player.gd), [Transport](scripts/online_transport.gd). 기존 검사5개: objectives/play_phase/player_physics/prediction_replay/presentation. 신규: [MP9B 검사](tests/online_respawn_camera_validation.gd)와 UID, [pair runner](tests/run_online_respawn_camera.ps1). GOAL/PLAN/CURRENT_GOAL/CURRENT_PLAN/UI_GUIDE/STATUS/AI_WORKLOG 갱신. SP Script·Scene·Stage 1~16·Save·Player/Graph/Parser/Editor/coin/exit/ownership palette/InputMap 변경 없음.
- **Exit 정확히 1개**: `SharedExit` World **(820,310)**, 수학 좌표(14,5). 양쪽 기존 교차 Graph의 중앙 공통 위치이며 y=2 확정 Graph에서 실제 이동/점프로 접근했다. 기존 Host 실제 Area2D 접촉/등록 body identity·active slot 검증을 재사용한다. 첫 접촉 slot만 exited/hide/Physics·Collision·Input OFF, 상대 계속 PLAY; 두 번째 같은 Area 접촉에서 Joint Clear 한 번. Coin 3개의 ID/위치/규칙은 그대로다. 모든 허용 수식의 Exit 접근성을 보증하지 않는 테스트 콘텐츠다.
- Host Stage physics callback에서 두 실제 body simulation 후 **아직 exited가 아닌 slot**의 position을 기존 Player `_expanded_play_bounds()`로 검사한다. 현재 StageData play bounds `Rect2(-120,-220,1840,900)` + death margin150px + shape half15px = **(-285,-385)~(1885,845)**, 하단845px. 해당 slot만 기존 `spawn_positions`로 즉시 복귀한다. 원래 spawn 계산은 실제 상대 Graph collision segment 중간 위105px 그대로이며 y=2 검사에서는 **P1 (470,355), P2 (1170,355)**다. World/Graph/상대 body·Coin·Exit·gameplay revision은 개인 Death로 초기화하지 않는다. Hazard/공동 attempt reset/SP die lifecycle을 호출하지 않는다.
- `respawn_generations {1:0,2:0}`와 slot별 마지막 reliable channel0 `respawn` state: load/transition/phase/slot/generation/tick/state, wire에는 기존 session도 포함한다. Host만 해당 generation+1 확정, Client는 sender1/context/증가 generation·tick/유한 Spawn/zero velocity/grounded false/P2 seq0 검증 후 physics callback에 reset을 예약한다. Client 결과 요청은 확정할 수 없다. 입력 channel1에 P2 generation, 기존 movement channel2/20Hz의 각 slot에 generation을 넣어 이전 생명 input/snapshot(위조 높은 tick 포함)을 거부한다. 새 generation 이동 snapshot이 reliable reset보다 먼저 도착하면 거부하고 다음 정기 snapshot으로 회복한다.
- 해당 Player의 velocity/실제 contact cache(Spawn zero-motion move_and_slide)/grounded/steep·wedge support/rotation·visual correction/pending snapshot/remote buffer·render clock을 정리한다. P2만 Host input queue·axis·received/applied sequence와 Client unacked history·sequence·ACK를0으로 재시작한다. P1 Death는 P2 history/queue에 영향 없다. 낙사 때 계속 누른 local 방향/점프는 neutral release 전까지 새 생명에 재사용하지 않으며 이후 새 입력은 즉시 예측한다. Client P1은 old interpolation을 Spawn까지 이어 붙이지 않고 해당 buffer를 비운다.
- PLAY Camera2D local presentation: **Host P1 / Client P2** target, `_process`에서 자기 body position만 읽고 smoothing speed12.0. 기존 resize용 균일 fit zoom은 보존, dynamic zoom 없음. StageData grid bounds **Rect2(120,110,1400,500)**의 Camera limit(left120/top110/right1520/bottom610). 1280×720·1900×960 view는 bounds 높이500을 채워 visible center Y360으로 clamp되며 수평 follow는 중앙을 넘어 이어진다. World/body/Graph transform·velocity 쓰기나 invisible wall 없음. Exit 후 마지막 유효 screen center에서 정지, spectator 없음. 자기 Respawn 직후 target Spawn 정렬/reset_smoothing/force_update_scroll로 긴 화면 이동을 없애고 follow 재개한다.
- Lobby/이탈/Host 종료/new session/load/new spawn은 기존 수명에서 pending respawn/latch/generation/state/Camera target·limits/body buffer를 정리한다. Clear에서는 body/input/monitoring을 잠그고 Camera를 고정하며 오래된 Respawn을 거부한다. HUD 실제 한글 이름/Cyan·Coral marker/✓·탈출 완료·초록 테두리/Team Coin/STAGE CLEAR 그대로, Death UI/R 아이콘/새 아트 없음. `--respawn-trace`에 slot/reason/generation/spawn/authority/sequence/history/Camera/exited/Coin/revision/context/tick 출력, 일반 PLAY spam 없음.

| Godot 4.7.2 실제 실행 | 결과 |
| --- | --- |
| localhost 원본 UDP7777 비-headless Host/Client `repair2` | **양쪽 exit0/MP9B PASS**. 중앙 교차/만남, 개인 P1/P2 낙사·상대 위치/velocity 불변, 거의 동시 두 실제 낙사(Host tick1003/1007), 각 원래 Spawn 복귀·Coin3 유지/visual 미재생성 |
| P2 prediction / P1 interpolation | reset 최초 적용 body/offset/Camera Spawn 일치, P2 history/ACK/seq 초기화, held old 방향 이동 없음, 새 D1tick 즉시 이동/새 점프·held double-jump 없음. remote P1 buffer에 reset tick 이후 sample만. forged Client Respawn/old-generation input·높은 tick snapshot/stale context·duplicate 거부 |
| 하나의 Exit / Camera freeze | 실제 이동·점프 P1→P2/P2→P1 각각3Coin Clear. same-frame 실제 Area body fixture는0Coin Clear. 세 attempt 각 Clear1회, 첫 Exit 뒤 상대 조작·Camera freeze, hidden exited body를 bounds 밖에 둔 exclusion fixture도 generation 불변 |
| 두 해상도 / 화면 | 양쪽1280×720·1900×960 Camera target/view bounds/resize body 불변/Graph transform 불변 PASS. 10 PNG 생성, 대표 Client follow/Host reverse Clear 직접 시각 확인. 만났을 때 이름표 겹침은 기존 표시의 직접 확인 잔여이며 이번 redesign 없음 |
| **SIMULATED RTT100ms+jitter/reorder** MP9B pair | `latency100` 양쪽exit0/PASS, 같은 개인/동시 Respawn·세 Clear·prediction/interpolation reset·cleanup 통과. 실제 인터넷/장시간 loss 증거 아님 |
| MP9A 최신 shared Exit 회귀 | `mp9b-regression` 비-headless pair 양쪽exit0/PASS. stable Coin/동일 Coin race count1·한글 LineEdit/HUD·정순/역순 shared Exit·동시 Area·fresh load/session/Host close 유지 |
| MP8B2 기존 pair | **`mp9b-prediction100` 양쪽exit1/FAIL**. RTT100+jitter/reorder/duplicate-jump의 이동/점프·small/large correction 구간 assertion 오류 없고 metrics history24/replay17/correction0px/P1 중간189frame/stale46. 마지막 오래된 ‘계속 Graph 밖에서 낙하/Death·Respawn 없음’ 기대가 새 generation1 Spawn에 의해 실패, 이어 Client Host-fall marker 대기 실패. 이 pair 전체 PASS로 주장하지 않는다. 검사 기대 정리는 다음 요청의 잔여이며 추가 보완 없음 |
| physics / presentation / MP8A | `mp9b-physics`, `mp9b-presentation`, `mp9b-play` pair 모두 양쪽exit0/PASS. 실제 Graph contact/경사·중앙 통과/두 해상도 Ivory·ownership/PLAY barrier 보존 |
| MP7/MP6/Carousel/Lobby/Transport | native/signal Confirm/Ready, load barrier, Carousel, Lobby/third peer(신규 third.json passed=true), Transport/Ping 모든 pair 양쪽exit0/PASS |
| replay / SP 영향 범위 | 8geometry 실제 physics replay 위치 오차0/ACK·jump·expiry 계약exit0. SP Home/UI/fix/current FIX6·wedged32 모두exit0/PASS: Death/Respawn·R→EDIT·Coin reset·Exit/Clear·이동/경사/wedge·Graph/Parser/Domain/Editor. Stage1~16 full clear 재실행 없음 |
| 최종 parse / Scene | editor import exit0/parse 오류 없음. coop_stage_1/coop_player/online_transport/coop_stage_select/coin/exit/main 7 Scene 모두exit0 |

- 자동 보완 **2/2회**: 최초 Client reliable reset의 JSON float Array vs int zero Array 비교로 Respawn 거부 → 1차 velocity 숫자별 검증. 1차 실행은 실제 reset까지 성공했으나 async Exit 검사에 await가 빠져 다음 hidden-body exclusion fixture와 경쟁, Client fresh load 이름 대기에도 연쇄 실패 → 2차 await 및 실제 held input일 때만 release latch. 새 생명 P1 정상 보간은 큰 offset 자체가 실패 근거가 아니므로 buffer tick 기준 검사도 사용했다. 이후 핵심 pair와 지연 pair PASS, 기존 MP8B2 낙하 회귀 FAIL을 추가 수정하지 않는다. 초기 실패 로그 유지.
- 근거: ignored `.godot/mp9b/{initial,repair1,repair2,latency100}-{host,client}.{out,err,engine.log}`/10PNG/SP/replay/parse/Scene 로그, `.godot/mp9a/mp9b-regression-*`, `.godot/mp8b2/mp9b-*` 회귀 로그. 재현 `tests/run_online_respawn_camera.ps1`(기본 렌더/UDP7777), `-Rtt 100 -Jitter -Reorder`; `-Headless`도 가능. pair는 동일 포트 충돌을 피하여 순차 실행했다.
- 제한/직접 확인: MP9B LAN/인터넷·OS 실제 키보드/IME·Camera/보정/보간 체감·장시간 손실/backlog 미검증. certificate/editor settings 권한·일부 SP 종료 ObjectDB/resource 경고·기존 자동 추가 창 cleanup 제한 유지. 최종 MP9B assertion/parse 오류 없음, **기존 prediction 회귀 실패는 남음**. 다음 MP9C는 R 요청 ON/OFF/한 명이면 PLAY 지속/둘 ON이면 Host 공동 EDIT·이름 아래 icon, reset 상세는 별도 지정. Composer 직접 타이핑+버튼/방향키+Enter·마우스/caret·Backspace/Clear/Undo 후보/함수 괄호 안 caret 방향만 유지. R/Hazard/Item/Pause/Score/Stage2/Composer/EDIT redesign 미착수.

## 2026-10-05 — MP9A Shared Coin / Individual Exit / Joint Clear / Status HUD

**MP9A 구현·localhost 두 비-headless 프로세스/관련 회귀 완료. MP9B 미착수·commit/push 없음.** 시작 working tree clean/MP8B2 commit baseline. 사용자 보고 **MP8B2 실제 두 PC LAN Gameplay 정상**을 반영한다. 아래 이전 LAN 미검증·Coin/Exit 미구현은 당시 이력이며, 이 보고를 MP9A LAN/인터넷 PASS로 확대하지 않는다.

- 수정: [Stage Scene](scenes/coop_stage_1.tscn), [Stage/HUD](scripts/coop_stage.gd), [Player wrapper](scripts/coop_player.gd), [Transport](scripts/online_transport.gd). 신규: [Coin wrapper](scripts/coop_coin.gd), [Exit wrapper](scripts/coop_exit.gd), [MP9A 검사](tests/online_objectives_validation.gd), [pair runner](tests/run_online_objectives.ps1) 및 GDScript UID. CURRENT/GOAL/PLAN/UI_GUIDE/STATUS/AI_WORKLOG 사실 갱신. SP Coin/Exit/Player/Graph/Parser/Editor·Stage 1~16·Save·palette/InputMap 변경 없음.
- Coin은 Scene export 문자열 **stage1/coin/left, stage1/coin/center, stage1/coin/right**를 stable ID로 사용한다. instance ID는 사용하지 않는다. Host collected ID→획득 slot dictionary의 크기가 Team Coin이며, 첫 valid contact에서 dictionary에 먼저 기록한 뒤 revision/send/signal을 처리한다. 동일 ID의 후속 접촉은 무시한다. Client collection/exit 확정 요청 메시지는 없다.
- Host World의 실제 Area2D body_entered/overlaps_body·등록된 두 CharacterBody2D identity·Stage 소유 Area/ID·active slot을 확인한다. 기존 SP coin/exit Scene의 Shape/그리기를 상속하되 Co-op wrapper는 SP group/coin_count/reach_exit/GraphEditor lifecycle을 호출하지 않는다. Client Area monitoring은 OFF이며 Host snapshot만 visual/HUD에 적용한다.
- reliable control channel0의 전체 objective snapshot: collected IDs/획득 slot, Team Coin, coin_revision, p1/p2_exited, clear, gameplay revision과 session/load/transition/phase. Host PLAY 초기 revision1→Coin/Exit마다+1. Client Host sender/context·증가 revision/coin revision·ID/count/clear 정합성 및 기존 수집/Exit의 rollback 금지 검사. 기존 입력 reliable channel1·이동 unreliable_ordered channel2/20Hz는 유지한다.
- Exit는 어느 Exit Area든 실제 접촉 slot만 확정한다. slot/player identity·연결은 유지, finish_exit로 gameplay OFF/velocity0/Collision layer·mask0/shape deferred disable·hide·pending snapshot/replay/contact/remote buffer 정리. P2 Host input queue/axis와 Client history도 비우고 추가 input/예측/old snapshot 적용을 막는다. 남은 Player는 계속 움직인다. 두 exited=true에서만 clear=true, 각 attempt 1회. phase는 play를 유지하며 Stage simulation/input·Coin/Exit monitoring·Graph Collision을 잠그고 **STAGE CLEAR**만 표시한다. Score/Retry/Next/Stage Select 없음.
- 테스트 배치 World 좌표: Coin **(570,430)/(820,430)/(1070,430)**, Exit **(360,310)/(1280,310)**. 기존 origin(120,560)/50px-unit·y=2 Graph 위에서 이동/점프로 접근하는 최소 콘텐츠다. Spawn/Camera/World/Graph Transform·상호 비충돌은 그대로. 완성형 퍼즐/모든 허용 수식의 접근성을 보증하지 않는다.
- HUD는 screen-space VBox **(20,20)**, P1 실제 이름/상태→P2→Coin n/3. 기존 Cyan/Mint·Coral/Orange marker는 탈출 후에도 유지, ✓+탈출 완료+초록 테두리. 일반 PLAY에 P1/P2 내부 label 대신 Lobby 이름을 표시한다. Ivory/전체 창/Grid·Editor·상단 Lobby/Ping/Disconnect 숨김·고정 Camera 유지.

| 실행 검증 | 결과 |
| --- | --- |
| localhost UDP7777 실제 Host/Client 두 비-headless 프로세스 | **양쪽 exit0/PASS**. P1/P2 실제 입력 이동/Graph 접촉 수집, count/visual 동일, Client forged objective packet·stale/duplicate/context 거부, near-simultaneous center Coin +1 |
| 실제 Area 경쟁/Exit fixture | isolated fresh load에서 두 실제 body를 동일 Coin Area로 옮겨 실제 physics-frame body_entered **slots=[1,2], count=1**, coin revision1 확인. 동일 Exit Area 동시 접촉도 Clear 한 번. 이 fixture 위치 주입은 일반 gameplay 입력 경로 증거와 구분 |
| 일반/Reverse Exit | 실제 입력 이동/점프로 P1→P2 **3 Coin Clear**, P2→P1 **0 Coin Clear** PASS. 첫 Exit body 숨김/physics·collision 정지, 남은 Player 이동/예측 지속·Clear 아님, 두 번째 뒤 양쪽 Clear. 총 세 attempt 각각 Clear 한 번 |
| cleanup | Client disconnect/Host close/fresh transport session/같은 session fresh Stage load: ID/count/Exit/Clear/revision/history/HUD stale 없음. fresh spawn/Graph contact 확인 |
| Korean display name | 실제 LineEdit Unicode committed key path: 한글1자·한글12자·한글+숫자·영문+한글·trim PASS. blank/공백/한글13자 실제 Host handler 거부, 동일 한글 이름 두 peer 허용/HUD PASS. String.length 문자 기준 정책은 기존부터 정상이라 byte validation 교체 없이 보존. **OS IME 조합 자동화는 하지 않음** |
| MP8B2 | prediction pair SIMULATED RTT100ms+jitter/reorder/duplicate jump 양쪽 exit0. max history16/replay10, 이동 visual correction0px, intermediate P1 render654frame/stale snapshot35개, jump sequence 소비1회. 8geometry physics replay error0·ACK/expiry 계약 PASS |
| MP/SP 회귀 | MP8B1 physics, MP8B1.5 1280×720/1900×960 렌더/중앙 통과, MP8A barrier, MP7 native/signal, MP6 load, Carousel, Lobby/third peer, Transport/Ping 모든 pair 양쪽 exit0. SP Home/UI/fix/current FIX6·wedged32 PASS; Coin/Exit/Clear/Physics/Parser/Domain/Editor 경계 보존. Stage 1~16 full clear는 재실행하지 않음 |

- 실제 화면: MP9A 1280×720 8 PNG 생성, 대표 p1-exited-client/clear-1-host 시각 확인(한글/✓·색/세로 배치/간단 Clear). presentation 회귀 2해상도 8 PNG도 생성. 사람의 실사용 가독성·OS IME·장시간/인터넷은 직접 확인 잔여다.
- 보완 **2/2회**, 모두 검사 대기 수정: initial은 deferred close 이전 cleanup/assert와 즉시 rehost; 1차 보완 뒤 Client fresh landing 이전 Host fixture 진행; 2차는 양쪽 landing marker barrier. Production Coin/Exit/Clear는 첫 구현에서 통과, 추가 우회 없음. 최초 MP8B2 회귀 pair를 MP9A pair와 동시에 띄워 UDP7777 점유로 ENet 생성 실패한 실행은 환경 경합이며, MP9A 종료 뒤 모든 회귀 pair를 순차 실행/PASS했다. 초기 실패 로그도 유지한다.
- 근거: ignored `.godot/mp9a/{initial,repair1,repair2}-{host,client}.{out,err,engine.log}`, PNG 및 SP 로그, `.godot/mp8b2/mp9a-*` 회귀 로그. 재현 `tests/run_online_objectives.ps1`(기본 실제 렌더), `-Headless` 가능. 최종 Godot 4.7.2 editor/import exit0·parse 오류 없음; coop_stage_1/coop_player/online_transport/coop_stage_select/coin/exit/main **7 Scene 모두 exit0**. git diff/check·untracked Script/UID/runner·문서 링크 PASS. SP UI/replay 초기 명령의 상대 log-file 경로는 user:// 권한 오류로 파일 로그가 남지 않았으나 tool output exit0/PASS를 확인했다. 이후 명령은 workspace 절대 log-file 경로로 저장했다.
- 남은 제한: root certificate/editor settings 권한·일부 SP 종료 ObjectDB/resource 경고와 이전 자동 추가 창 cleanup 제한 유지. MP9A 기능 assertion/parse 오류는 최종 없음. 개인 낙사/Respawn+Follow Camera는 **MP9B**, 공동 R Toggle는 MP9C, Formula Composer/EDIT redesign은 후속 UX 방향만 문서 유지. Hazard/Item/Pause/Score 확장/Stage 2/ownership redesign 미착수.

## 2026-10-05 — MP8B2 Client Prediction / Host Reconciliation / Remote Interpolation

**사용자 지정 MP8B2 구현·localhost/SIMULATED LATENCY·영향 범위 회귀 완료. 실제 두 PC 인터넷 Gameplay/직접 조작감은 미검증. commit/push·다음 Batch 진행 없음.** 작업 시작 working tree는 clean이며 MP8B1.5까지 commit된 baseline을 확인했다. 아래 이전 Batch의 미착수/예측 없음은 당시 이력이다.

- 수정: [Co-op Player](scripts/coop_player.gd), [Stage](scripts/coop_stage.gd), [Transport](scripts/online_transport.gd), [공통 Player](scripts/player.gd), [MP8B1 검사](tests/online_player_physics_validation.gd), [MP8A 검사](tests/online_play_phase_validation.gd), [Lobby 검사](tests/online_coop_entry_validation.gd). 신규: [MP8B2 pair 검사](tests/online_prediction_validation.gd), [인공 전송 fixture](tests/online_prediction_transport_fixture.gd), [replay/입력 계약 검사](tests/online_prediction_replay_validation.gd)와 UID3개. CURRENT_GOAL/CURRENT_PLAN/PLAN/STATUS/AI_WORKLOG 최소 사실 갱신. Scene/Resource/Stage 1~16/Save/GraphPlatform/Parser/Editor/InputMap/Theme/palette/Camera/맵 변경 없음.
- Client P2만 `predicted=true`, layer2/mask1·실제 CharacterBody2D/동일 Graph Collision으로 즉시 `_step_movement`를 호출한다. Host는 P1 로컬 입력/P2 검증 입력으로 두 실제 body 최종 권한을 유지한다. SP 공통 step의 접지 조회/Jump SFX에 작은 override hook만 추가: SP 기본 반환/호출은 원래와 동일. Co-op의 첫 replay 접지는 Host 복원값, 이후에는 실제 contact; replay SFX는 반복 재생하지 않는다. 중력/45도/급경사/wedge/visual rotation/이동 상수와 SP lifecycle 보존.
- input history는 `sequence/step=1/axis/jump`만 저장한다. 매 physics step 증가, 고정60Hz step replay, Node/Scene/전체 Player state 없음. Client history/Host queue 최대 120 step(2초). ACK 정체로 Client 한도 도달 시 unacked jump를 버리지 않고 session을 명시적으로 종료; INT32 sequence 한도도 종료한다. Host는 연속 sequence·P2 sender/slot·유한 axis[-1,1]/jump bool/context만 수용하며 position/velocity/grounded 위조·stale/중복/순서 건너뛰기 거부.
- Host는 수신 sequence와 적용 sequence를 분리하고 queue에서 **tick당 한 입력**을 소비한다. 누적 bool로 여러 jump를 합치지 않는다. snapshot의 기존 `input_sequence`가 실제 소비 ACK이며 별도 ACK RPC 없음. Reliable retransmission/중복 delivery는 같은 sequence를 다시 소비하지 않는다. 250ms silence 시 axis0/jumpfalse, 미실행 queue를 ACK하지 않고 복구까지 정지 intent. 이는 input-expiry fixture로 확인했으며 실제 장시간 손실 실험은 별도다.
- snapshot 수신은 session/load/transition/Host-only/tick/ACK/유한 state 검증 후 pending state만 보관한다. 다음 Client physics callback에서 ACK 이하 history 제거 → predicted/Host 오차 기록 → Host position/velocity/grounded/rotation 및 최소 steep/wedge flags 복원 → 남은 history를 순서대로 동일 실제 물리 step으로 replay → 현재 입력 예측. CharacterBody2D의 private contact cache는 zero-motion `move_and_slide`/floor snap으로 정리하고 첫 공통 step에서 Host 접지 flag를 사용한다. 전체 World rollback/가짜 좌표 Collision 없음.
- 보정 상수 `LARGE_CORRECTION_PX=30`은 30px body 폭, MOVE_SPEED250px/s의120ms 이동량이다. Host raw position 오차와 replay 이후 실제 표시 보정량을 분리해 기록한다. **replay 결과 body는 즉시 적용**; 표시 correction<=30px는 Polygon/slot label offset과 별도 angle offset만 exponential 수렴(`VISUAL_SETTLE_SECONDS=0.10`,100ms에 약98%). 큰 correction은 offset0으로 즉시 snap. simulation rotation을 별도로 보관해 기존 경사 회전과 충돌하지 않는다.
- Client P1은 physics/collision 없음: body는 최신 Host state, Polygon/label만 tick buffer(최대8개)의 과거 두 snapshot 사이 보간. `REMOTE_DELAY_TICKS=6`(100ms/20Hz 2구간), 시간은 단조 증가·최신 tick에서 clamp/과도한 stall 후 delay로 catch-up; extrapolation 없음. 오래된 tick은 거부하며 Host 화면 P1/P2에는 interpolation 없음.
- Gameplay만 전송 분리: input reliable channel1(60Hz, jump edge/step 순서 보존을 위해 axis와 함께 유지), snapshot unreliable_ordered channel2(20Hz, 최신 state 우선). Lobby/Ready/Graph Confirm/Stage Load/PLAY barrier/Ping 등 기존 reliable channel0 정책 유지. [Godot 4.7 send_bytes API](https://docs.godotengine.org/en/4.7/classes/class_scenemultiplayer.html), [CharacterBody2D API](https://docs.godotengine.org/en/4.7/classes/class_characterbody2d.html)와 로컬4.7.2 실행으로 mode/channel·physics 호출을 확인했다. reliable input의 장시간 loss/backlog는 남는 한계이며 axis/jump 분리 재전송 프로토콜은 추가하지 않았다.
- PLAY 종료/Lobby/disconnect/Host 종료·새 session/load/spawn은 기존 `_reset_play/_reset_players` 수명을 재사용한다. sequence/history/received/applied/lastACK/tick/queue 초기화, 제거 body의 pending snapshot·predicted velocity/support·visual offset·remote buffer/render clock/from-to tick도 명시 reset. 새 body는 새 flag/tick로 생성한다. `--physics-trace`에서 input_seq/host_applied_seq/host_tick/predicted_position/authoritative_position/position_error/replay/unacked/correction_mode 및 remote from/to tick 출력, 일반 플레이에는 출력 없음.

| 실제 Godot 4.7.2 실행 | 결과 / 근거 |
| --- | --- |
| 정상 localhost UDP7777/127.0.0.1 | MP8B1 updated baseline pair headless 양쪽 exit0. 최종 MP8B2 `native0` **비-headless pair 양쪽 exit0/PASS**, 실제 GUI 키/마우스와 InputMap 주입, one-step P2 반응·점프/ACK/replay/small12px·large150px fault 복구·P1중간 보간 frame 확인. 사람의 OS 키보드 조작 증거는 아님 |
| **SIMULATED LATENCY RTT80ms** | `repair1-80` 양쪽 exit0/PASS. fixture에서 input/snapshot 각각40ms 지연. 이동·점프 구간 max history10/replay7/표시 보정4.167px |
| **SIMULATED LATENCY RTT100ms** | `prediction100` 양쪽 exit0/PASS. 각각50ms 지연. 구간 max history10/replay7/표시 보정0px |
| **SIMULATED RTT100ms + jitter/out-of-order** | `jitter100` 양쪽 exit0/PASS. snapshot delay에[0,+20,-15,+35]ms,9tick마다 추가125ms로 역행 delivery. 구간 max history16/replay10/표시 보정0px, 오래된 tick34개 무시. 모든 simulated pair에서 jump packet90ms 후 중복 전달에도 Host P2 jump 소비1회, 누락/재점프 없음. OS 네트워크 설정 변경 없음 |
| 실제 Physics replay / input contract | `online_prediction_replay_validation` exit0: floor/gentle/steep/valley/intersection/실제sin Graph/air/wall **8 fixture**, Host checkpoint 뒤6 입력 replay 위치 오차0·velocity 일치. 지원 jump/벽·공중 재점프 금지, 실제 steep/wedge 유지. burst의 서로 다른 jump2개/중복 거부·ACK 전 received 분리·250ms expiry·grounded 위조·history 정확한 ACK 제거/최소키/reset PASS |
| MP8B1/1.5 presentation·물리 | 최종 비-headless presentation pair 양쪽 exit0/PASS, 양쪽1280×720/1900×960 EDIT/PLAY8 PNG 생성. PLAY Ivory/ownership·고정 Camera/숨김 유지, 두 body 중앙x14 통과와 opposite 실제 Graph contact·좌우/점프/중력/끝 낙하·EDIT collisionOFF·이탈/새 spawn PASS.8 PNG 중 대표 Client PLAY/Host EDIT 직접 시각 대조 |
| MP8A / MP7 native+signal / MP6 / MP5.1 | `repair2-play` MP8A 양쪽 exit0/PASS; MP7 native/signal·Stage load barrier·Carousel 모두 양쪽 exit0/PASS. 두 ACK 이전 player 없음·준비 실패/Graph revision 변경/stale ACK·EDIT rollback, DRAFT/CONFIRMED/READY·load/ESC/재시도 보존 |
| Lobby/3번째/Transport/Ping | `repair2-lobby` 양쪽 exit0/PASS, `third.json passed=true`; 이름/Ready/Fade·2인제한·재입장·Host 종료. MP1 pair 양쪽 exit0/PASS,3session/역할교환·Ping/Pong/종료·재사용 |
| SP 영향 범위 | Home/UI/fix/current_fix6 모두exit0/PASS: 이동/점프·Parser/Domain/Graph Editor/basic Gameplay/fixture Save. 기존 wedged_jump의8geometry×4gravity=32 fixture exit0/PASS. 전체 Stage 1~16 Clear는 재실행하지 않음 |
| parse / Scene / 변경 검증 | editor import exit0/새 script parse 오류 없음. coop_stage_1/coop_player/online_transport/coop_stage_select/player/main6 Scene 로딩exit0. git diff/check·신규3script/UID·문서 경로 검토 PASS |

- 자동 보완 **2/2회**: 1차80ms에서 Client predicted landing이 Host보다 먼저라 forged-state 검사 기준점이 아직 낙하 중이던 오류 → Host P2 settled까지 기다리게 검사만 수정. 2차 MP8A Host fixture revision 변경이 preparing/취소를 한 poll에 보내 Client 중간 phase 관측을 놓치던 오류 → Client observed marker 대기; Lobby 이전 third.json을 새 결과로 읽어 새 third peer가 재입장에 간섭하던 오류 → spawn 전 stale test 결과 제거. 이후 필요한 검사 PASS, production Gameplay 보완/우회 코드 없음. 최초 실패 로그도 보존한다.
- 증거는 ignored `.godot/mp8b2/`: `initial-*`, `prediction0-*`, 최초 실패`prediction80-*`, 최종`repair1-80-*`/`prediction100-*`/`jitter100-*`/`native0-*`, 최초회귀`regression-*`, 최종`repair2-play-*`/`repair2-lobby-*`, `replay-final.log`/SP/parse/Scene 로그.8 PNG는 기존 검사 경로 `.godot/mp8b15/`에 갱신. shell runner `.godot/mp8b2/run_pair.ps1 -Test online_prediction_validation -NativePort -Rtt 80 -Headless -DuplicateJump` 등으로 재현; pair 역할별 신규 GDScript도 직접 실행 가능. artifacts/marker는 Git에 추가하지 않음.
- 남은 제한: 실제 LAN/인터넷 최신 Gameplay·장시간 loss/혼잡/조작감·P1보간의 jitter 체감 미검증. remote snapshot이 끊기면 마지막 render state에서 멈추며 extrapolation 없음; reliable 입력은 backlog 가능·120 unacked step에서 종료. Godot 물리의 PC 간 완전 결정론/CLI로 화면 체감은 보증하지 않는다. Co-op Client jump Audio 청취 정책은 별도설계하지 않았으며 공통예측 SFX/replay중복방지만 적용.
- 환경/이전 오류: root certificate/editor_settings 쓰기 제한 및 SP일부 종료 ObjectDB/resource 경고 유지, 새 pair의 game assertion/parse/crash는 최종없음. 기존 자동 추가 창 cleanup 문제는 미재현이지만 해결선언하지 않는다.
- 실제 두 PC 인터넷에서 확인: input즉시반응/Host P2실제jump·상대Graph착지/경사/중앙통과, 반복 small correction/large recovery와 P1보간 체감, 지속이동·입력끊김250ms정지·장시간 loss/120 step종료, disconnect/Host종료·새session clean state. 화면가독성/Ivory/ownership은 사용자 직접확인. 후속UI/Composer/Stage2/Coin/Exit/Death/R/Item/Pause/상호Collision/Camera/새콘텐츠는 미착수.

## 2026-10-05 — MP8B1.5 Co-op EDIT/PLAY Presentation·색 체계

- **구현·localhost 및 영향 범위 회귀 완료**, MP8B2 미착수. MP8B1 완료 보고를 기반으로 현재 working tree를 보존했다. 이번 변경은 Co-op Stage presentation/Player 색·별도 palette/grid·검사와 문서뿐이다. 이전 Batch의 미commit 변경(player.gd/Transport 등)은 이번 변경으로 집계하지 않는다.
- 같은 Stage/World/Graph/Player 인스턴스, EDIT 상대 영역/PLAY 자기 영역 Camera 중심 유지. EDIT는 기존 패널/네트워크 조작·좌표·Preview, PLAY 준비/PLAY는 Editor/수식/Domain/Preview/reference/Grid/축/눈금/좌표·header의 LOBBY/PING/연결 종료·debug text 숨김. World/배경 Viewport만 전체 창으로 확대, zoom=min(width/700,height/500)로 기존 영역 높이 보존. body·Graph transform/Spawn/Collision 조건/Host input·Physics/20Hz snapshot/ACK/session cleanup 불변, 새 HUD/Fade/Pause/추적/벽 없음.
- 색값: World `#F4EFE3`, Grid `#DDD6C8`, Axis `#8C928F`, 좌표/slot text `#4D5654`. P1 Player/소유 Graph `#37CFC8`, P2 `#FF946B`. P1 Graph는 P2 영역에도 Cyan, P2 Graph는 P1 영역에도 Coral. Preview 같은 owner 색/alpha0.5, confirmed alpha1. Menu/SP palette 보존.

| 실행 검증 | 확인 결과 / 제한 |
| --- | --- |
| 원본 UDP7777 / 127.0.0.1 별도 두 비-headless 프로세스 | `online_presentation_validation.gd` 양쪽 MP8B1.5 PRESENTATION/MP8B1 VALIDATION PASSED. 실제 GUI formula 키/Confirm/READY/PLAY mouse 및 InputMap A/D 주입. 같은 World/owner RGB/confirmed revision·READY/Collision, PLAY 전체 rect·숨김·Spawn 불변 확인. OS 물리 키보드/사람의 체감 검사는 아님 |
| EDIT/PLAY·양쪽·1280×720/1900×960 | 총8 PNG 생성/크기 및 실제 렌더 시각 확인. EDIT 입력/버튼 패널 fits; PLAY에 큰 Panel/Margin/메뉴 UI 없음. 1280×720은 논리1900×1068/zoom2.136, 1900×960은 zoom1.92. 이미지/로그는 로컬 ignored `.godot/mp8b15/`에 있고 배포 Asset 아님 |
| Player/Graph physics | 기존 MP8B1 검사 최종 양쪽 PASS: opposite actual Segment contact 착지, Host P1/Client P2 입력 격리·좌우/점프/중력/끝 낙하, EDIT Collision OFF probe/PLAY ON, authority/stale session/tick/input 거부, disconnect/new session Spawn 초기화. Presentation pair에서 두 Player가 x14(820px)를 실제 통과한 뒤 grounded, 최종 Host P1≈1303.333/P2≈332.499, y≈444.993(y=2 Graph). 새 벽/상호 Collision 없음 |
| MP8A / MP7 native+signal / MP6 / MP5.1 / Lobby·3번째 / MP1 | 원본 UDP7777 localhost 모두 양쪽 PASS. PLAY 한 ACK/두 ACK·준비 실패/Graph 변경 취소/stale·전환 이탈, DRAFT/CONFIRMED/READY/changed Confirm만 OFF, Stage load barrier/ESC·재시도, Carousel, 이름/Ready/재입장/Host 종료·Ping/Pong, `third.json passed=true`. Carousel harness 출력은 기존 MP5 label |
| Single Player 영향 범위 | Home/UI/fix/current_fix6/wedged jump 32 fixtures 모두 exit0/PASS. Player/Graph 실제 물리·경사/점프, Parser/Domain/Editor/basic Gameplay 검사. 기존 Stage1~16 파일·Save/Player/GraphPlatform/Parser/Item/InputMap/Theme는 Batch 시작 hash와 동일. 모든 Stage 사람의 Clear/체감 검증으로 확대하지 않음 |
| parse / Scene / 변경 검사 | Godot4.7.2 editor import exit0, 신규 script/parse 오류 없음. Co-op Stage/Player/Select/Transport·SP Home/Stage Select/Main 7 Scene headless 로딩 exit0. git diff/diff --check·문서 경로/변경 전 hash·물리 함수 대조 통과 |

- 자동 표시 보완 **1/2회** 사용: 처음 Preview가 GraphPlatform alpha0.35×modulate0.5로 흐려져 렌더에서 확인, Co-op 표시 alpha0.5 명시. 가장자리 좌표 숫자를 Grid 안쪽/16px로 소폭 보완. 최종 pair/parse/회귀 PASS.
- 이번 native 두 창 종료에서 기존 자동 추가 창 cleanup 오류/빈 Graph 오류/신규 crash 미재현. 기존 오류를 해결 완료로 바꾸지 않는다. 환경 root certificate/editor settings 쓰기 경고·일부 SP 검사의 user://log 권한/ObjectDB·resources 종료 잔여는 그대로, 기능 PASS와 구분한다.
- **사용자 확인 잔여:** 두 해상도/실사용 창에서 Ivory 온도·P1/P2 대비/반투명 Preview·작은 좌표와 Player 식별·입력 체감. 색 취향은 자동 PASS로 확정하지 않는다. 이번 LAN/인터넷·80~100ms/손실/장시간 검사는 미실행. MP8B2는 기존 authority/Physics를 보존하는 자기 예측/Host 보정·상대 시각 보간 범위를 별도 요청으로 결정하며 아직 구현하지 않았다. commit/push·다음 Batch 진행 없음.

## 2026-10-05 — MP8B1 Player Spawn / Host-authoritative Physics baseline

**구현·기본 UDP 7777/격리 테스트 17777 localhost 두 프로세스·영향 범위 회귀 PASS. 사용자 직접 조작/실제 네트워크 검증은 남음. MP8B2 미착수.** 이전 MP8A의 Player 없음/상단 PLAY는 당시 이력이다.

- 수정: [Co-op Stage](scripts/coop_stage.gd), [Transport](scripts/online_transport.gd), [SP Player 공통 물리 step](scripts/player.gd), [MP8A 검사 기대값](tests/online_play_phase_validation.gd). 신규: [Co-op Player Scene](scenes/coop_player.tscn), [wrapper](scripts/coop_player.gd)/UID, [MP8B1 검사](tests/online_player_physics_validation.gd)/UID. GOAL/CURRENT_GOAL/CURRENT_PLAN/PLAN/UI_GUIDE/STATUS/AI_WORKLOG 최소 갱신. SP player Scene/Stage 1~16/Save/InputMap/GraphPlatform/Parser/Item/Resource/Theme 변경 없음.
- UI: PLAY는 header에서 하단 Confirm/Ready 행으로 이동, Host만 조작/조건 전 disabled. Client는 비조작 `HOST가 시작합니다`. PLAY에서는 조작부/Editor 전체 숨김, 상단 Lobby/Ping/연결 종료 유지. P1 Mint/P2 청회색·작은 slot label, 완성형 HUD/이름표/Camera 추적/새 Fade 없음.
- 구조: Co-op Scene은 기존 사각 Player Scene 상속. wrapper는 기존 player.gd의 상수/실제 CharacterBody2D/중력·점프·45도/급경사·wedged support/visual rotation 물리 step을 호출하며 SP R/death/Item lifecycle을 실행하지 않음. SP 변경은 물리 step 분리와 Co-op의 GraphEditor 없는 parent 지원을 위한 nullable lookup뿐. SP R/death/Input/Physics 순서·정책은 동일.
- Spawn: MP8A 최종 PLAY 뒤 두 slot만 생성. P1은 P2 Graph x0~14의 중앙 x7, P2는 P1 Graph x14~28의 중앙 x21 가까운 **실제 Segment** 위 105px. 끊김은 가장 가까운 segment, 없으면 준비 실패. y=2 fixture는 P1=(470,355)/P2=(1170,355), 착지 y≈444.993. Y는 Graph에 따라 변하며 위치 계산은 Spawn에만 사용, 착지/지지는 실제 move_and_slide contact. 두 body는 양쪽 동일 World에 존재하고 Camera 밖 상대도 동일 좌표이며 별도 상대 HUD 없음. 영역 벽/Obstacle/맵 콘텐츠 추가 없음.
- authority: Host가 두 body를 기존 60Hz Physics로 계산, layer2/mask1/실제 rectangle + Graph segment contact. 상호 Player Collision은 없는 baseline(후속 Stage 정책), Client replica는 물리/Collision OFF이고 위치·속도·접지는 Host snapshot 표시만. P1 입력은 Host 직접, P2 input은 Client→Host slot2/증가 sequence/session/load/transition/PLAY·axis[-1,1]/jump bool 검증. position/velocity 및 상대 slot/위조 snapshot/stale 입력 수용 안 함. 최신 axis + jump edge 1회 소비, 입력 250ms 중단 시 정지 intent.
- snapshot: Host tick·두 slot position/velocity/grounded/visual rotation/적용 input sequence만 기존 reliable Transport로 3 physics tick마다(60Hz 기준 20Hz) 전송. Client Host-only·유한 숫자·slot1/2·현재 context·증가 tick 검증/atomic apply, preview/Graph state와 별도. prediction/reconciliation/interpolation/lag compensation 없음. 이탈/Host 종료/Lobby return에서 body/authority/snapshot/tick/sequence/intent 정리, 새 session clean Spawn. Death/Respawn/이어하기 없음.

| 실제 Godot 4.7.2 실행 | 결과 / 증거 범위 |
| --- | --- |
| 기본 UDP 7777 최초 pair | Host ENet 생성 실패 + Client timeout, Player 검사 미도달. 읽기 확인으로 기존 에디터 실행 Host PID41112의 7777 점유 확인, 기존 Host/Client 창·에디터 종료하지 않음. 사용자 게임 창 종료 보고 전 마지막 확인에도 점유 유지. 이 최초 점유 환경의 연결은 PASS 아님 |
| 테스트 포트 fixture 첫 실행 | 프로세스 내에서만 PORT=17777로 재컴파일(파일 원본 7777 유지). wrapper init이 부모의 deferred 검사 진입을 호출하지 않아 두 프로세스 timeout. 1차 보완으로 `_run.call_deferred()` 연결. production 오류로 기록하지 않음 |
| 격리 최초 기능 pair | Host 실제 두 body Spawn/Graph 착지·P2 intent 수신, Client tick0/상태 수신 대기 실패. JSON slot=float(1.0)의 정수 Array membership이 false임을 별도 probe로 확인(`numeric_equal=true`). 2차 보완: 정수성 검증 뒤 int slot 비교 |
| 최종 MP8B1 `repair1` pair, 127.0.0.1:17777 / 비-headless | **양쪽 exit0 / MP8B1 VALIDATION PASSED**. 실제 InputMap A/D·arrows/Space, P1/P2 입력 격리·Host physics·양쪽 snapshot, opposite Graph 실제 contact 착지/점프/중력/좌우/끝 낙하, EDIT Collision-OFF 통과 probe, preparing body 없음/두 ACK 뒤 생성, 위조 authority/slot/position/stale sequence·session/tick 거부, 이탈/새 session Spawn 초기화/Host 종료/영역 Camera/UI |
| 최종 원본 코드 기본 UDP 7777 `native7777` pair | 사용자 게임 창 종료 보고 후 **양쪽 exit0 / MP8B1 VALIDATION PASSED**. 포트 fixture 없이 위 MP8B1 기능 검사 전체 실행. 두 session 생성/새 Spawn/Host 종료 포함, 원본 PORT=7777 유지 |
| MP8A / MP7 native + signal / MP6 / MP5.1 pairs | 모두 양쪽 exit0/PASS. barrier/한 ACK·준비 실패·revision 변경·stale·전환 이탈, Graph DRAFT/CONFIRMED/READY·changed Confirm만 OFF/World range, load barrier/재시도, Carousel/메뉴 A·D 제외/Gameplay A·D 보존. 모두 테스트 포트 17777. MP7 harness 출력 label은 wrapper resource_path 분기로 MP6이지만 실제 MP7 전체 함수 실행/검사 |
| MP5 Lobby / 3번째 / MP1 Transport pairs | 모두 exit0/PASS. 이름/Ready/퇴장/재입장/2인 제한, `third.json passed=true`; third도 17777 fixture로 검사. 3 session/역할 교환·Ping/Pong·생성/종료/재사용 |
| SP Home/UI/fix/current_fix6 + wedged_jump / MP7 rules·MP8B1 idle | 모두 exit0/PASS. SP 이동/점프/경사/Graph 실제 Collision 및 Parser/Domain/Editor/기본 Gameplay·Save fixture 회귀. wedged 검사는 8 geometry×4 gravity=32 fixtures. 전체 Stage 1~16 Clear/체감 보증 아님 |
| parse / coop_player·coop_stage_1·online_transport·player Scene | exit0, script/parse/Scene 오류 없음. Scene만 직접 로드한 검사와 실제 pair의 lifecycle/Physics 검사를 구분 |
| diff/check·문서 링크/원본 비교·신규 파일 | PASS. 승인 파일 외 기존 3234개 파일 hash 동일, 210개 문서 경로 존재, 신규 Scene/Script/UID 내용·공백 확인 |

- trace: 최종 첫 session Host 두 ACK→PLAY commit 5706ms→Spawn 5707ms/tick0. Host P1 move/jump 확인 tick193/input190, Client P2 확인 snapshot tick366. 새 session Host commit17838ms→fresh Spawn17839ms/tick0, Client snapshot tick1에서 position(470,355.272)/(1170,355.272), velocity(0,16.333)/grounded=false. 기본 7777 새 session도 Host commit17865ms→Spawn17867ms, Client tick1/3 초기 낙하 snapshot을 적용하고 정상 종료. 서로 다른 프로세스 ms를 같은 clock으로 비교하지 않음.
- 증거/재현: `.godot/mp8b1/initial-*`(7777 환경 실패), `isolated-initial-*`(실행 fixture timeout), `isolated-functional-initial-*`(slot 실패), **`repair1-host/client.out/.err`**·**`native7777-host/client.out/.err`**·`number_probe.gd`·회귀/parse/Scene/SP 로그. `.godot/mp8b1/run_pair.ps1`은 in-memory 포트 fixture(원본 소스 수정 없음), `-NativePort -Label native7777`로 사용자 창 종료 후 실제 7777 검사를 완료했다. MP7/MP8A 회귀 렌더를 복사한 `edit-host/client.png`·`play-host/client.png`로 하단 UI/표시 확인. ignored 자료는 Git에 추가하지 않음. Gameplay는 Input.parse_input_event, GUI는 Viewport key/mouse 주입이며 사람의 OS 키보드 조작 확인과 구분.
- 한도/제한: 자동 보완 **2/2회**(검사 wrapper init + JSON slot 검증), 이후 코드 추가 보완 없음. 최종 pair에서 기존 추가 창 cleanup/빈 Graph/신규 script 오류 미재현, 기존 cleanup 미해결 유지. root certificate/editor settings/user 로그 권한 및 SP UI/wedged 종료 ObjectDB/resource 경고 유지. 사람의 UI·조작감·최신 LAN/인터넷/80~100ms/손실/장시간·입력 250ms expiry의 별도 네트워크 손실 실험은 미검증. reliable 60Hz intent/20Hz snapshot의 지연/backlog·끊김은 MP8B2 검토 항목. Co-op Client 점프 SFX/Audio 정책은 별도 추가하지 않음(공통 step에서 Host SFX 실행).
- 직접 확인: 기존 실행 게임 창 종료→최신 코드로 Host/Client 두 창 127.0.0.1/UDP7777→각자 y=2 Confirm/READY→하단 Host PLAY. 자신의 A/D/arrows/Space와 착지·점프, Editor 숨김/자기 Camera·P1/P2 색, Client 퇴장/재입장·Host 종료 확인. 기본 포트 실패는 점유/환경과 먼저 구분. 실제 다른 수식의 안전한 Spawn/경사 체감도 직접 확인 필요.
- 다음 MP8B2: Host authority/실제 물리 유지, Client 자기 입력 history/적용 sequence ACK에 따른 예측·Host 보정·미확정 입력 재적용, 상대 snapshot의 **시각** 보간을 별도 범위로 확정. 전송 방식/주기·지연 검증 포함 여부 결정 후 구현. Coin/Exit/Death/R/Item/Pause/Composer/Stage2/새 Co-op 콘텐츠·MP8B2·commit/push 없음.

## 2026-10-05 — MP8A 공동 PLAY phase / 준비 barrier 완료

**MP8A 구현·필수 localhost 자동 검증 완료. MP8B Player Spawn/Physics/동기화 미착수. 과거 MP7/MP6 기록은 당시 이력으로 보존한다.**

- 수정: [Transport](scripts/online_transport.gd), [Co-op EDIT/presentation](scripts/coop_stage.gd), [기존 Online 화면](scripts/online_transport_screen.gd). 신규: [MP8A 검사](tests/online_play_phase_validation.gd), [준비 지연/실패 fixture](tests/online_play_phase_fixture.gd)와 UID 2개. CURRENT_GOAL/CURRENT_PLAN/PLAN/UI_GUIDE/STATUS/AI_WORKLOG 갱신. 기존 Single Player Stage 1~16/Save/Physics/GraphPlatform/Parser/Editor/Item/InputMap·Scene/Resource/Theme 변경 없음. Player/CharacterBody2D 생성/네트워크화 없음.
- authority: Host만 현재 EDIT·2 peer 정상 연결·두 slot confirmed/valid/READY를 재검증하고 PLAY를 요청. Host 버튼은 조건 전 disabled, Client는 비활성 HOST PLAY 표시. 둘 다 READY여도 자동 전환 없음. graph/READY 요청은 preparing/PLAY에서 거부.
- barrier: session/load + 새 transition ID + frozen Graph 내용·두 confirmed revision/전체 Graph snapshot 번호를 고정. `play_preparing` → 양쪽 presentation 준비 → 전용 `play_ready` ACK → Host 두 ACK/고정 상태 재검증 → `play`. 기존 phase revision/ACK Dictionary/Transport 수명 재사용. legacy Fade ACK/오래된 session/load/transition/snapshot·다른 Graph revisions는 통과하지 못함. 준비 실패/10초 timeout·revision/상태 변경 시 EDIT 복원/토큰 무효화, session 불일치는 방 종료. timeout은 최초 검사에서 실제 10초 복귀를 관측했으며 최종 전체 검사에서는 지연/실패/revision fixture를 사용했다.
- presentation: Editor/수식/Domain/X RANGE·Preview·Grid/축/눈금/숫자·Graph formula/domain label/reference 숨김, confirmed Graph만 유지. 기존 header/phase/Ping/Lobby/종료 재사용, 새 PLAY HUD/EDIT↔PLAY Fade 없음. 준비 동안 Graph Collision OFF, 최종 PLAY에서 기존 실제 StaticBody2D/SegmentShape2D Collision ON. Player가 없으므로 이동/접촉/경사 검증은 아님.
- Camera: EDIT 상대 영역, 준비/PLAY 자기 영역. P1 x0~14/centre(470,360), P2 x14~28/centre(1170,360). Graph owner/domain(P1-owned 14~28, P2-owned 0~14)/origin(120,560)/unit50/World transform 그대로. 두 peer 모두 두 confirmed Graph를 가지며 Camera 밖 Graph도 동일 World에 존재. 추적/줌/이동 애니메이션 없음.
- 정리: 전환/PLAY Peer 이탈은 기존 Co-op Lobby/session 정리로 Graph/READY/PLAY context/barrier 제거, 이어하기 없음. 새 transport session/새 EDIT는 clean state. 기존 ESC/Lobby/연결 종료 수명 유지, R/Pause 추가 없음.

| Godot 4.7.2 실제 실행 | 결과 / 한계 |
| --- | --- |
| 최초 MP8A 비-headless 127.0.0.1 두 프로세스 | 양쪽 exit1. JSON의 `[1.0,1.0]`과 typed integer revision Array 직접 비교로 정상 Client ACK가 거부돼 timeout/EDIT 복귀. trace로 원인 확인 |
| 1차 보완 후 pair | JSON 숫자별 revision 검증/비교로 두 ACK/PLAY/presentation/Collision 통과. 최종 새 session 검사 이름 `PlayClientNew`가 13자여서 기존 1~12자 검증에 거부되고 전체 pair exit1. 기능과 검사 데이터 오류 구분 |
| 2차 보완 / 최종 MP8A native GUI key/mouse pair | 허용 이름/PLAY 제목 표시 수정 후 **양쪽 exit0 / MP8A VALIDATION PASSED**. missing Graph/one READY disabled, both READY Host button/Client 거부, 클릭 재검증·한 ACK 대기·두 ACK PLAY, preparing/PLAY 입력 잠금, 실제 presentation/Camera/두 Segment Collision, stale/legacy ACK 무시, 준비 실패/revision 변경 EDIT 복원, 전환/PLAY 이탈, 새 session clean state·Ping |
| MP7 native pair / 별도 signal pair | 모두 양쪽 exit0/PASS. DRAFT local·Confirm/READY 분리·changed Confirm만 OFF·invalid/동일/snapshot 보존·Stage 1 fixed World range·owner/stale 거부·재입장 |
| MP6 / MP5.1 Carousel / MP5 Lobby pairs | 모두 양쪽 exit0/PASS. loaded barrier/실패·이탈·재시도/Fade·Editor focus, Host 선택/Client 표시·arrows/A·D·echo·ESC, 이름/Ready/2인 제한/재입장. `third.json passed=true` |
| MP1 Transport headless pair | 양쪽 exit0/PASS, 역할 교환·3 session·Ping/Pong·종료/재사용 |
| SP Home / UI / fix / current_fix6 + MP7 rules/MP8A idle smoke | 모두 exit0/PASS. Editor/Parser/Domain/기본 Gameplay·fixture 저장 영향 범위 회귀이며 전체 Stage 1~16 Clear/체감 검증은 아님 |
| online_transport / coop_stage_select / coop_stage_1 Scene 로딩·editor parse | 모두 exit0, parse/Scene 오류 없음 |
| diff/check·문서 링크/용어·baseline | PASS. 승인 코드/문서 외 기존 파일 동일, 새 검사/UID 내용 확인 |

- 최종 barrier trace: Host transition10/snapshot7/revisions[2,1]에서 Host ACK 6428ms → 이전 transition8 ACK 6491ms 무시 → Client ACK 6617ms → 두 ACK 뒤 PLAY commit 6618ms. Client는 자신의 local ready ACK 후 같은 transition10의 Host PLAY snapshot을 적용. 네트워크 전달이 같은 프레임에 일어난다고 보증하지 않으며 두 준비 ACK 전 PLAY/Collision ON 없음, Player/Gameplay 조작은 이번에 없음.
- 증거/재현: `.godot/mp8a/initial-*`, `repair1-*`, **`repair2-host/client.out/.err`**, `mp7-*`, `mp7-signal-*`, `mp6-*`, `carousel-*`, `lobby-*`, `transport-*`, SP/Scene/parse 로그와 `play-host.png`/`play-client.png`(Git 제외). `godot --path . --script res://tests/online_play_phase_validation.gd -- --host --play-trace --graph-trace --render` / `--client`를 별도 실행, 이전 `.godot/mp6/` 확장자 없는 marker 정리. Viewport 실제 GUI 키/마우스 이벤트 주입이며 사람이 OS 물리 키보드를 직접 조작한 증거는 아님. 지연/실패/강제 revision 변경은 fixture 주입이다.
- 한도/남은 문제: 자동 보완/재검증 **2/2회** 후 종료. 최종 pair에서 기존 추가 창 cleanup/빈 Graph 오류·신규 script 오류 미재현, 기존 cleanup 자체는 해결 완료로 바꾸지 않음. 인증서 store/editor settings 쓰기 ERROR와 SP fix 종료 ObjectDB/resource 경고 유지. MP8A LAN/인터넷·지연/손실/장시간·사람의 화면/키보드/IME 체감은 미검증. 최종 timeout/강제 session 손상은 별도 반복하지 않음.
- 다음 MP8B 후보: Spawn 위치/영역·Player 상호 Collision, Host 실제 CharacterBody2D/입력/Physics와 Client 반응/보정·상대 표시 범위를 사용자 결정 후 별도 Batch. 이번 실제 Collision ON 기반과 PLAY 확인/이탈 수명 연결을 검증해야 하며 Coin/Exit/Death/R/Item/Pause/Composer는 별도 후속. MP8B 자동 실행·commit/push 없음.

## 2026-10-05 — MP7 수정/완료: DRAFT·CONFIRMED·READY / Stage 1 World 범위

**MP7 구현·필수 localhost 자동 GUI 입력 검증 완료. PLAY/Player와 다음 Batch는 미착수. 아래 MP7 FAIL은 이전 요청의 이력이며 삭제하지 않는다.**

- 확인된 원인: 기존 두 창 GUI 키 입력 재현 로그에서 Host 4128ms Confirm 성공/READY=true/rev1 → 4140ms 동일 `2x`의 지연 native text_changed → 4144ms `changed=true` 경로가 READY OFF 요청 → 4145ms unready/rev2. programmatic snapshot text 갱신이나 Enter 중복을 근거 없이 원인으로 선언하지 않는다. 새 snapshot UI는 formula text를 대입하지 않으며 기본 Enter는 한 번 소비해 Confirm만 처리한다.
- 구조: DRAFT=로컬 수식/Preview(전송/READY 변경 없음), CONFIRMED=Host session/load/transition·slot/expected revision·MathFormula/Domain 검증 후 변경된 정상 확정본만 revision+1, READY=별도 Toggle. READY OFF 원인은 명시 Toggle 또는 새 변경본 Confirm 성공. invalid/동일 Confirm·타이핑·Preview·상대/동일 snapshot은 정상 확정본과 READY 보존. snapshot 순서용 `graph_revision`은 Graph별 confirmed `revision`과 별도다. 두 valid/READY 시 Host가 PLAY_CAPABLE(`play_available`)만 true, EDIT/Collision OFF 유지.
- Stage 1: 기존 grid World x=0~28/origin=(120,560)/unit=50에 맞춰 P1 Graph→P2 영역 x=14~28, P2 Graph→P1 영역 x=0~14를 자동 고정. X RANGE UI 숨김/잠금, Host가 다른 Domain 거부. 양쪽 확정 Graph는 같은 World transform/sample이며 Camera만 상대 영역 view를 선택한다. 별도 로컬 좌표/상대 Graph 축소 배치 제거. 실제 Spawn/물리 벽/PLAY 콘텐츠는 없음.
- 빈 Dictionary: 과거 timeout 후 검사가 계속되고 Host 종료가 정상 정리한 Graph 상태를 test lambda `[1]`이 읽던 오류. 실패 검사는 quit 후 frame 경계에서 중단한다. 정상 disconnect/reset/Client 첫 snapshot 대기만 안전하게 잠금 처리, 활성 Host EDIT 초기화 누락은 명시 오류/Stage Select 복귀. 새 session/load는 rev0/NOT READY, 이탈 시 Graph 제거/PLAY_CAPABLE false.
- 이번 수정 파일: [Graph 정책](scripts/coop_graph_rules.gd), [Transport](scripts/online_transport.gd), [Co-op EDIT](scripts/coop_stage.gd), [Stage 1 Scene](scenes/coop_stage_1.tscn), [MP7 검사](tests/online_graph_edit_validation.gd), [공통 검사 실패 중단](tests/online_coop_entry_validation.gd), [MP6 회귀 기대값](tests/online_stage_load_validation.gd), CURRENT_GOAL/CURRENT_PLAN/PLAN/UI_GUIDE/STATUS/AI_WORKLOG. 기존 online_transport_screen bind 변경/UID 등 사용자 작업은 보존했고 이번에 추가 수정하지 않았다. SP Stage 1~16·Save/Physics·GraphPlatform/Parser/Editor·Item·InputMap·Theme 변경 없음.

| 실제 Godot 4.7.2 실행 | 결과 / 증거 범위 |
| --- | --- |
| 수정 전 원인 추적 native GUI key pair | 양쪽 exit 1 / 기존 READY 대기 실패 재현. `.godot/mp7-fix/baseline-*` trace로 위 이벤트 순서 확인 |
| 최초 새 정책 검사 | 양쪽 exit 1. 새 Enter Focus 판단의 TypedArray에 LineEdit 비교 ERROR, fractional revision 검사의 int 인자가 1.5를 1로 바꿔 정상 요청으로 처리된 검사 오류 확인 |
| 1차 보완 | Button 타입 확인 후 Focus 비교, 검사 revision을 float로 전달. 실제 비-headless key pair 양쪽 exit 0/PASS |
| 2차 보완/최종 native GUI pair | 투명 World 배경으로 Dark Navy 유지, 실제 GRAPH CONFIRM 마우스 입력/역행 snapshot 검사 보완. 양쪽 exit 0/**MP7 VALIDATION PASSED**. typed keys/Preview·P1/P2 Enter Confirm·READY Focus Enter/Toggle·draft READY 유지·changed Confirm만 OFF·invalid/owner/range/stale request/duplicate snapshot·fixed-half samples/World 좌표·재입장 초기화·Host 종료/Ping 통과 |
| 최종 별도 GUI signal pair | 양쪽 exit 0/PASS. 같은 정책 전체 경로를 신호 기반으로도 검증 (`--signal`), native 검사 대체 아님 |
| MP6 native pair | 양쪽 exit 0/PASS. 한쪽 loaded만으로 EDIT 불가, 로딩 중 이탈/Host·Client 실패 주입/재시도·stale load/phase 거부·Fade/Editor/mouse Focus·ESC/Lobby/Host 종료 |
| MP5.1 Carousel / MP5 Lobby native pairs | 모두 exit 0/PASS. arrows/echo/A·D 메뉴 제외/Host 선택·Client 동기화, 이름/Ready/Fade·퇴장/재입장·3번째 거부(`third.json passed=true`) |
| MP1 Transport headless pair | 양쪽 exit 0/PASS. 3 session·역할 교환/양방향 Ping/Pong·재사용/종료 |
| SP Home / UI / fix / current_fix phase 6 | 모두 exit 0/PASS. 기존 Editor/Parser/Domain/기본 Gameplay·변형/저장 fixture 영향 범위 회귀. 전체 Stage 1~16 물리 Clear/체감 보증은 아님 |
| MP7 Parser/Domain smoke·MP6 독립 Scene 검사·online_transport/coop_stage_select/coop_stage_1 CLI 로딩·editor parse | exit 0/PASS, parse/Scene 오류 없음 |
| git diff / diff --check / 문서 링크·용어·기존 파일 비교 | PASS. 허용 Co-op Scene 외 기존 보존 파일 동일, Stage 1~16/Root project·Theme/Save/Physics/Graph/Item diff 없음 |

- 검증 방식/로그: 127.0.0.1:7777의 별도 두 비-headless 프로세스에 `Viewport.push_input`으로 실제 LineEdit/Button 키/마우스 경로를 주입했다. 사람이 OS 물리 키보드를 직접 눌렀다는 의미가 아니다. 실행 Script: `godot --path . --script res://tests/online_graph_edit_validation.gd -- --host --graph-trace --render` / `--client`, 신호 검사는 `--signal` 추가. 시작 전 `.godot/mp6/`의 확장자 없는 검사 marker를 정리한다. ignored 로그 `.godot/mp7-fix/repair2-host/client.out/.err`, `signal-final-*`, `mp6-*`, `carousel-*`, `lobby-*`, `transport-*`, SP/Scene/parse 로그와 `graphs-host/client.png` 보존. `--graph-trace`는 요청한 이벤트 순서/OFF 원인 진단용이며 일반 실행에서는 출력하지 않는다.
- 보완 한도: 이번 새 요청에서 자동 보완/재검증 **2/2회** 사용하고 종료. 기존 추가 창 null/freed-screen cleanup 오류는 최종 pair에서 미재현이며 미해결 제한 유지. 빈 Graph 접근/기능 assertion/parse/새 TypedArray 오류는 최종 미재현. 인증서 store/editor settings 쓰기와 일부 기본/상대 log 경로 권한 ERROR, SP 종료 ObjectDB/resource 경고는 별도 환경/기존 잔여다.
- 미검증/직접 확인: MP7 LAN/인터넷·약 80~100ms·손실/장시간, 사용자 물리 키보드·IME/Focus/창 크기별 Graph/상태 가독성. localhost PASS를 이 환경들로 확대하지 않는다. 실제 두 창에서 서로 수식 입력/Enter Confirm → 각각 READY → draft만 수정/새 Confirm·invalid Confirm·Toggle → 퇴장/재입장을 직접 확인할 수 있다.
- 후속: 사용자 요청/승인 후 공동 PLAY phase·barrier·좌표 배경 처리만 별도 Batch, 다음에 Spawn/Host 실제 Physics·Client 예측/보정/상대 보간을 별도 Batch로 검증. Stage 2 수동 X Range, Formula Composer/방향키·Enter 삽입, 숫자키 Item slot/Stage 3 도입은 문서 방향만 기록. PLAY/Player/Coin/Exit/Death/R/Item/Composer/Pause·commit/push·다음 Batch 자동 실행 없음.

## 2026-10-05 — MP7 교차 Graph EDIT 부분 구현 / 최종 실제 입력 검사 FAIL

**MP7 미완료. 구현은 보존하지만 최종 실제 키 입력 검사 실패로 다음 Batch를 시작하지 않는다. 자동 보완 2/2회 소진.**

- 수정: `scripts/coop_stage.gd`, `scripts/online_transport.gd`, `scripts/online_transport_screen.gd`, `tests/online_stage_load_validation.gd`, CURRENT_GOAL/CURRENT_PLAN/PLAN/STATUS/UI_GUIDE/AI_WORKLOG. 신규: `scripts/coop_graph_rules.gd`/UID, `tests/online_graph_edit_validation.gd`. SP Parser/GraphPlatform/Physics/Save/Item 및 모든 기존 Scene/Resource/Stage 1~16/InputMap hash 동일.
- P1/P2 slot별 Graph 1개 확정 상태, 생성자 owner와 `target area=3-slot`. peer ID는 참가자→slot 검증만 사용. 임시 local Preview는 소유 Graph 개수에 추가되는 확정 Graph가 아니다. 기존 Editor 생성/MathFormula Parser/GraphPlatform Domain·Line/실제 Segment 구조 재사용, Collision은 계속 OFF.
- Host 검증: session/load/transition/EDIT phase·owner·expected per-Graph revision·수식/Domain. 확정/READY 해제 시 per-Graph revision 증가, 전체 snapshot revision으로 Client 구버전 무시. confirmed formula/domain/valid/READY + `play_available` reliable snapshot; draft는 문자 단위 전송 없음. 둘 다 valid/READY여도 EDIT 유지, PLAY 버튼/Player 없음. 상대 영역 Grid view·상대 확정 축소 참고 표시.

| 검증 | 사실 / 제한 |
| --- | --- |
| 최초 MP7 두 비-headless 프로세스 | 양쪽 exit 1. `.text` 직접 대입이 입력 변경 signal을 발생시키지 않아 Preview/확정 및 두 READY 대기 실패 |
| 1차 보완 후 GUI signal 기반 pair | 양쪽 exit 0/PASS. 소유권·수식/Domain/READY/revision·상대 확정 표시·한/두 READY PLAY 가능·수정 READY OFF·잘못된 owner/revision/수식 거부·퇴장/재입장 빈 상태·새 peer slot 2·Host 종료 확인. 로그 `host-r1.log`, `client-r1.log`, 당시 PNG |
| 2차 보완 후 실제 Viewport 키 타이핑 pair (최종) | **양쪽 exit 1/FAIL.** Host `Both READY enables availability only`, Client `Both READY synchronized` 대기 실패. 초기 타이핑→즉시 CONFIRM 후 READY 유지/해제 이벤트 순서 문제 가능성, 원인 미확정. 최종 MP7 전체 PASS 아님 |
| 실패 후 검사 오류 | Host 종료 후 비워진 `Dictionary[int, Dictionary]`에 lambda가 `[1]` 접근, `Invalid access ...` Script Error. 실패 시 SceneTree.quit 요청 뒤 검사 진행/빈 상태 보호가 잔여. 기존 null/freed-screen cleanup 오류와 구분 |
| MP6 load barrier/실패·이탈/재시도 pair, MP5.1 Carousel, MP5 이름/Ready/2인 제한/퇴장·재입장, MP1 Transport pair | 모두 양쪽 exit 0/PASS. 마지막 참고 표시/타이핑 검사 보완 전 실행한 결과. MP2 Lobby 기반은 MP5 이름/Ready/퇴장 회귀로 확인; 옛 둘 다 Ready 후 Lobby 유지 검사는 실행하지 않음 |
| MP7 Parser/Domain smoke, SP Home/UI/fix/current_fix | exit 0/PASS. UI/fix 검사에는 SP Editor/Parser/Domain·Stage/Gameplay 확인 포함. 기존 SP 종료 ObjectDB/resource 경고 유지 |
| Godot editor parse/관련 Scene 로딩 | initial parse exit 0, 실제 두 창에서 공동 EDIT/Graph Scene 로드. 마지막 검사 실패는 runtime READY/Dictionary 오류이며 최종 parse-only 추가 반복은 하지 않음 |

- 로그 `.godot/mp7/host*.log`, `client*.log`; 검사 checkpoint는 기존 harness에 따라 `.godot/mp6/`. 재현: `online_graph_edit_validation.gd -- --host --render`와 `--client --render`를 별도 프로세스로 실행(기존 checkpoint 8개 삭제 후). 실제 Viewport 문자 키 이벤트로 입력하고 같은 test turn에서 CONFIRM 후 양쪽 READY/PLAY 가능을 기다린다. 확인할 부분은 `coop_stage._draft_changed/_invalidate_ready`와 확정/입력 신호 순서, 실패 후 `_wait`/lambda 상태 보호다.
- 마지막 참고 legend/키 타이핑 보완 후 새 PNG 생성까지 도달하지 못해 기존 PNG는 1차 PASS 때 이미지다. 최종 UI 가독성/직접 두 사람 조작은 미검증, LAN/인터넷/지연/장시간도 미실행.
- git diff/check·신규 파일 내용/문서 링크/hash 검사. 기존 자동 추가 창 null/freed-screen 종료 오류 자체는 이번에 미재현/미수정이며 해결 완료가 아니다. 신규 Dictionary 오류를 숨기지 않고 별도 기록. 인증서/editor settings 환경 오류 유지.
- 다음 작업은 MP7 잔여 오류 확인/수정 요청 후 재검증. 이후 공동 PLAY phase/전환 완료 barrier와 실제 Player Spawn/Host Physics·Client 예측/보정 Batch를 분리한다. Coin/Exit/Death/R/Item 없음, 다음 Batch·commit/push 미실행.

## 2026-10-05 — MP6 Co-op Stage 로드 / 공동 EDIT 기반

**MP6 구현·localhost 검증 완료. MP7 미착수. 아래 MP5/MP5.1의 Stage/EDIT 미구현 문구는 당시 이력이다.**

- 변경 파일: `scripts/online_transport.gd`, `scripts/online_transport_screen.gd`, `scripts/coop_stage_select.gd`, `tests/online_carousel_validation.gd`, `tests/online_coop_entry_validation.gd`, CURRENT_GOAL/CURRENT_PLAN/PLAN/STATUS/UI_GUIDE/AI_WORKLOG. 신규: `scenes/coop_stage_1.tscn`, `scripts/coop_stage.gd`/UID, `tests/online_stage_load_fixture.gd`/UID, `tests/online_stage_load_validation.gd`/UID. 기존 MP5/Carousel 검사 기대값은 미구현 STAGE 2 진입 차단에 맞게 갱신. 기존 cleanup 검사는 수정하지 않음. SP 코드/Scene/Stage 1~16/Resource/Save/Physics/Graph/Item/InputMap 해시 보존.
- Host STAGE 1 Enter/Space → session/load/transition 확정 → 양쪽 Fade Out ack → 같은 별도 테스트 Scene 로드 → 양쪽 loaded → 공동 EDIT 준비/Fade In → 양쪽 ack 후 EDIT draft 입력 활성. Transport는 기존 Scene 수명 유지, Co-op Scene만 자식으로 생성/제거한다. 전달 시점의 완전 동일 프레임 도달 보장은 아니다. STAGE 2는 미구현 placeholder/진입 잠금.
- Editor 생성 함수만 재사용해 기존 수식/Domain 패널 표시, SP lifecycle/Graph callback 미실행. 로컬 draft만 입력 가능, Graph 생성/확정/READY·PLAY 없음. 별도 Grid용 StageData와 기존 Grid/축/눈금 그리기 재사용, Player/Spawn/Collision·Coin/Exit/Item 없음. Grid 치수는 테스트 표시용이며 실제 두 영역 맵 승인 아님.
- 로드 실패/10초 로드·Fade timeout 시 오류 표시/Stage Select 복귀·부분 Scene 제거·load/transition 무효화. session/load/transition/phase/Stage 검증으로 오래된 loaded 무시. Client 해제는 Host Lobby/Ready 해제, Host 종료는 Client 초기화. EDIT/로드 중 ESC 및 EDIT LOBBY는 연결/이름 유지한 Host 확정 Lobby 복귀.

| 실제 검증 (Godot 4.7.2 Stable) | 결과 |
| --- | --- |
| `online_stage_load_validation --host/--client --render` 별도 비-headless 127.0.0.1 두 프로세스 | 세 차례 모두 exit 0/PASS. 동일 Scene·Host 먼저 loaded/Client 지연 시 EDIT 입력 잠금·양쪽 완료/공동 EDIT·Fade·Editor UI·Client 시작 거부·STAGE 2 차단·로딩 중 Client 퇴장/재입장·Host/Client 실패 주입·Stage Select 재시도·오래된 session/load/phase 거부·EDIT ESC/양방향 Ping/Host 종료 |
| 1280×720 렌더/패널 rect | 초기 이미지 하단 잘림 1차 보완, 검토에서 EDIT 완료 Fade의 mouse filter 차단 2차 보완. rect/렌더 및 양쪽 Editor 실제 마우스 Focus PASS. 자동 보완 2/2회 사용 |
| MP5.1 Carousel / MP5 pair / MP1 pair | 모두 양쪽 exit 0/PASS. 이름·Ready/Fade·2인 제한(별도 third PASS)·퇴장/재입장·선택/권한·양방향 Ping·세 session/역할 교환 |
| MP2 Ready/Not Ready 별도 임시 pair | 양쪽 exit 0/PASS. Client 요청 직후 로컬 확정 금지·Host 확인 상태·퇴장 정리. 기존 MP2 검사의 MP5 이전 양쪽 Ready 후 Lobby 유지 기대는 사용하지 않음 |
| SP Home/UI/fix/메뉴·실제 Player A/D 및 MP6 Scene 검사 | exit 0/PASS. 기존 UI 검사에 마우스/Stage/Gameplay 확인 포함. SP 리소스 종료 경고는 별도 제한 |

- parse/Scene 로딩·git diff·diff --check/신규 파일·문서 링크 확인. 로그/이미지는 `.godot/mp6/`. MP6 LAN/인터넷·장시간·실제 파일 손상·10초 timeout 검사는 미실행; 실패 결과는 테스트 fixture 주입이며 실제 디스크 실패로 과장하지 않음.
- 이번 실제 두 창 검사에서 이전 null/freed-screen cleanup 오류 미재현. 기존 자동 추가 창 cleanup 오류는 미해결 제한 유지. 인증서 store/editor settings 쓰기 환경 오류와 SP headless 종료 ObjectDB/resource 경고도 유지.
- 직접 확인: 두 창 Fade/Editor 가독성·수식/Domain draft·ESC/재Ready/연결 종료. MP7은 Graph 소유/교차 영역·수식/Domain/확정 상태 동기화, 유효성/변경 처리 정책 승인 후 별도 Batch. Player/Graph Gameplay 네트워크화·MP7 자동 진행·commit/push 없음.

## 2026-10-05 — MP5 이름 / Host 확정 Fade / Co-op Stage Select 기반

**MP5 기능 구현·필수 localhost 검증 완료. 추가 창 렌더 검사의 Home 복귀 테스트 종료 오류는 잔여이며 전체 창 검사 PASS로 기록하지 않는다. MP6는 미착수.** 아래 MP4의 MP5 미착수/선택 권한 미확정은 당시 이력이다.

- 구현 파일: [Transport](scripts/online_transport.gd), [기존 화면](scripts/online_transport_screen.gd), 신규 [Stage Select Script](scripts/coop_stage_select.gd)/[Scene](scenes/coop_stage_select.tscn), [MP5 검사](tests/online_coop_entry_validation.gd)와 신규 Script UID 2개. 기존 online_transport Scene/Single Player 코드·Scene·Resource·Stage 1~16·Save·Physics/Graph/Item·project.godot/Autoload/Theme 변경 없음. 별도 Home 진입 버튼은 기존처럼 없으며 독립 online_transport Scene F6/CLI로 실행한다.
- 이름: UI에서 trim 후 1~12자, 빈/공백 이름 거부, 중복 허용. Host 자신의 이름과 Client 이름 요청을 검증해 세션 참가 정보에 반영, 양쪽 P1/P2 slot·Host/Client·이름·Ready 표시. 내부 식별은 peer ID/slot, 이름 파일 저장 없음. 기존 Transport 무인자 검사 호환용 API 기본 이름은 남기되 실제 화면은 빈 이름으로 Host/Join 불가. 입력란은 연결 중 잠금.
- 전환: 두 참가자 이름 확인/양쪽 Ready 후 Host가 fade_out → select_loading → fade_in → stage_select를 확정. 각 단계 두 peer 완료 ack·transition ID/revision으로 진행. 두 화면 Fade Out 완료 후 어두운 화면 아래 Stage Select 준비, 양쪽 준비 후 0.25초 Fade In, 양쪽 Fade In 완료 후 선택 입력 활성. 전달 시점의 완전 동시성 보장은 아니며 먼저 조작 가능한 상태를 방지한다. 기존 SceneMultiplayer root/Transport 수명을 유지하기 위해 새 Scene을 기존 화면의 자식으로 인스턴스화한다. 단계 ack 10초 timeout은 방 종료 경로이며 timeout/전환 도중 강제 종료는 별도 실행하지 않았다.
- 선택/종료: 중앙 텍스트 STAGE 1/2·좌우 선택, Host만 상태 변경/ENTER 입력 가능·Client는 Host 확정 snapshot만 표시. 잘못된 Stage/Client 변경/phase spoof 무시. ENTER는 선택 번호·입력 횟수 동기화와 stage_enter_requested 신호만 제공, Co-op Stage/Player/EDIT 로드 없음. Preview/난이도/기믹 없음. Client 퇴장 시 Host Lobby/Not Ready·선택 1/ENTER 0 복귀와 참가 이름 제거, 재입장 Not Ready부터 재전환. Host 종료 시 양쪽 이름/Ready/전환/선택 정리. Ping/2인 제한 유지.

| Godot 4.7.2.stable.official.ed1daf0bf 실제 실행 | 결과 |
| --- | --- |
| MP5 --host / --client 별도 127.0.0.1 프로세스 | 모두 exit 0 / PASSED. 다른 이름/trim·양쪽 이름 표시·중복 이름 재입장·한쪽 Ready일 때 Lobby 유지·양쪽 Ready 확정/Stage Select·Host 선택/ENTER/Client 권한 거부·불법 Ready/phase spoof 거부·퇴장/재입장/Host 종료·기본 SP API offline |
| MP5 자동 생성 --third 별도 프로세스 | PASSED 결과/로그. 가득 찬 방에서 5초 timeout·기존 Lobby 유지 |
| 임시 arrow-validation.gd --host / --client pair | 둘 다 exit 0 / PASS. 실제 Host 오른쪽 버튼 STAGE 2 → 왼쪽 버튼 STAGE 1, Client 양쪽 선택 동기화 확인 |
| MP5 무인자 headless 화면 검사 최종 | exit 0 / PASSED. 빈/공백/13자 거부·1/12자 허용, 1280×720/1900×960 Lobby rect·1280 Stage 텍스트 rect, 기존 Home 복귀 |
| 기존 MP1 pair 및 무인자 실패 경로 | 각각 exit 0 / PASS. 세 session Ping/Pong·퇴장/재입장·Host 종료·역할 교환, 잘못된 IP/timeout/포트 충돌/취소·재사용 |
| editor import/parse 및 online_transport/coop_stage_select Scene CLI 로딩 | 각각 exit 0, parse 오류 없음 |
| home_validation / ui_validation / fix_validation | 각각 exit 0 / PASS. Home/Focus/Stage Select·공통 UI/Domain/EDIT/PLAY/Death/R·Parser/변형/Graph/Progress fixture 회귀. 전체 Stage 1~16 물리 Clear 재검증 아님 |
| 비headless --render 추가 검사 | [1280 Stage Select 렌더](.godot/mp5/stage-select.png) 생성/시각 확인. 이후 Home 교체를 한 프레임만 기다린 테스트가 current_scene null/해제된 screen을 참조해 종료 실패. 창 검사 전체 PASS 아님, 해당 테스트 프로세스만 종료 |

- 보완/남은 오류: 최초 headless 화면 검사에서 Home 교체 후 해제된 Transport 호출로 엔진 signal 11. 1차 보완 문자열 치환이 줄바꿈 불일치로 적용되지 않았고 같은 오류 재현, 2차 보완에서 is_instance_valid 검사로 최종 headless PASS. 자동 보완 2회 소진 후 발견한 추가 창 검사 대기/cleanup 오류는 수정하지 않았다. 재현: godot --path . --script res://tests/online_coop_entry_validation.gd -- --render. 기능 pair/parse 실패 없음. 기존 인증서 저장소/editor_settings 권한 ERROR와 headless ObjectDB/resource 종료 잔여 로그는 남으며 결과와 구분한다.
- 검사 경계: 기존 online_lobby_validation의 '둘 다 Ready여도 Lobby 유지' 기대는 새 MP5 전환과 충돌하므로 이번 pair를 실행하지 않았다. 기존 파일은 그대로 보존, MP5 pair에서 이름/Ready/불법 요청/3번째 거부/해제 회귀를 새 흐름으로 검증했다. 옛 검사 기대값 갱신은 후속 요청에서 처리할 수 있다.
- 로그/재현: .godot/mp5/host.log·client.log·third.log/third.json·screen-round2.log·arrow-host/client.log·mp1-host/client/failures.log·parse.log·두 Scene log·Home/UI/fix log·render.log 및 stdout/stderr 보존(Git 제외). pair 시작 전 .godot/mp5/third.json만 제거하고 위 Script에 -- --host / -- --client를 각각 동시에 실행한다. PowerShell Start-Process -WindowStyle Hidden, 절대 log 경로 사용.
- 보존/종료: 시작 baseline 154개 중 기존 online_transport/화면 Script 2개만 의도한 변경, 나머지 152개 동일. 신규 5개(Scene/Script/test/UID 2) 내용·경로 확인, git diff 및 git diff --check·문서 링크/용어 대조. 사용자 기존 변경 보존, commit/push 없음.
- 직접 확인/다음: 두 창 이름 입력/Ready·Fade 잠금/키보드·선택/가독성/종료 UX와 MP5 변경 LAN/인터넷 회귀는 미확인. MP3의 과거 약 82ms 사용자 보고를 이번 MP5 원격 PASS로 확대하지 않는다. MP5 추가 창 검증 잔여를 먼저 확인하고 MP6는 ENTER 신호에서 실제 Co-op Stage 로드/양쪽 준비 확인/공동 EDIT로 연결할 후보이며 범위 승인/별도 요청 전 진행하지 않는다.

## 2026-10-05 — MP4 사용자 결정 반영 / 설계 문서 정리

**이번 사용자 결정만 확정, 나머지 설계와 MP5 범위는 결정 대기. 구현 미착수.** 아래 이전 MP4 추천안은 당시 후보 이력이며 충돌 시 [CURRENT_PLAN.md](CURRENT_PLAN.md)의 사용자 확정 절을 우선한다.

- 확정: Co-op 진입 전 세션 표시 이름(slot/peer ID와 분리), 둘 다 Lobby Ready → Fade Out/Co-op Stage Select, 좌우 스크롤·큼직한 텍스트 Stage UI/Preview 이미지 없음. Fade 확정 범위는 Lobby → Stage Select이며 EDIT↔PLAY Fade/선택 권한/START UX는 미확정.
- 첫 Stage: 각 Player 정확히 Graph 1개. P1은 P2 영역, P2는 P1 영역을 설계. 양쪽 Graph 유효 확정 전 PLAY 불가. EDIT는 상대 영역/기존 Editor UI와 좌표 정보 활용, PLAY는 자기 영역/좌표 배경 숨김·확정 Graph 실제 지형 유지 방향. 상세 배치/색/카메라 동작은 미확정.
- R: PLAY 중 자기 요청 Toggle/재입력 취소. 한 명 요청 중 양쪽 Gameplay 정상 지속, 양쪽 요청이 모두 켜질 때 Host 공동 EDIT 확정. 각 화면 작은 P1/P2 아이콘/요청 상태 표시, 좌측 상단은 후보일 뿐 위치/스타일 미확정.
- 폐기/대체: 개인 최대 2개/팀 최대 4개·Lobby에서 Host START 후 EDIT 직행·한 명 R 즉시 reset·전체 맵 고정 view/임의 지역 생성 후보. Spawn/영역 이동·Exit·Death·Item·점수/reset 경계는 별도 승인 필요하며 PDF로 결정하지 않음.
- 참고자료: [mp4_coop_concept_sketch_v1.pdf](docs/multiplayer/mp4_coop_concept_sketch_v1.pdf) 존재 및 3쪽 렌더 시각 확인. 텍스트 추출은 비어 있음. 전체 영역/EDIT 상대 영역/PLAY 자기 영역 의도를 확인했으며 곡선/색/물체/좌표/배치를 명세로 확장하지 않았다. PDF 자체 수정 없음.
- 변경/보존: CURRENT_PLAN/CURRENT_GOAL/PLAN/STATUS/AI_WORKLOG 5개 문서만 이번에 수정. 작업 시작 시 기존 문서 7개 및 online_transport.tscn 변경·untracked PDF 폴더가 있었으며 그대로 보존. 게임 코드/Scene/Resource·Single Player 1~16/Save/Physics/Graph Collision/Item 시스템 변경 없음. MP5 구현·commit/push 없음.
- 검증: 문서 로컬 링크/경로·확정/후보 및 R/Ready 용어·git diff / git diff --check 확인, 작업 시작 코드/Scene/Resource/테스트/Theme/PDF 해시 동일 확인. 문서 전용으로 Godot parse/Scene/게임/네트워크 실행은 이번 미실행. GOAL의 전체 규칙 미승인 표현은 전체 승인 대기로 해석하며 UI_GUIDE의 이전 미승인 전체 view 후보는 최신 CURRENT_PLAN의 영역 view로 대체한다. 기존 문서의 후보를 새 확정으로 취급하지 않는다.
- 다음 결정: 이름 최소 정책·Stage 선택/START·첫 Stage 영역/Graph 유효성/PLAY UX·R 후 reset 경계 및 나머지 Gameplay 후보·MP5 정확한 범위/실행 요청. 확정된 12개 사용자 지시를 다시 승인받는 단계가 아니다.

## 2026-10-05 — MP3 사용자 직접 검증 완료 / MP4 설계 초안 승인 대기

**MP3 네트워크 기반 검증 완료(사용자 직접 보고), MP4 설계 초안 작성 완료 / 승인 대기.** 아래 MP3 미완료·LAN/인터넷 미실행은 Codex 로컬 검증 당시 이력이며 최신 사용자 보고로 갱신한다. MP4 승인 조건은 아직 충족하지 않았고 MP5는 미착수다.

| 환경 / 사실 | 근거와 한계 |
| --- | --- |
| localhost | 사용자 PASS 보고 + 아래 기존 Codex MP1/MP2 실제 pair 증거 |
| 같은 LAN 두 PC | 사용자 직접 Host/Client 역할 교환·Ping-Pong·Lobby/Ready PASS 보고 |
| 실제 서로 다른 네트워크 | 사용자 직접 공유기 UDP 7777 포트포워딩 + Host 공인 IP Direct Join 성공 보고. 인터넷 Ping 약 82ms, Ready 동기화 정상 |
| 지원 기준 | 일반 공유기 Host + Direct IP 유지. 휴대폰 핫스팟 Host는 공식 지원 대상에서 제외 |
| 추가 검증 한계 | Codex 원격 재실행/원본 로그 검토 없음. 사용자 보고에 없는 원격 퇴장/재입장·Host 종료/강제 종료·장시간/손실·가상 LAN/모든 NAT 환경을 PASS로 확대하지 않음. 82ms는 이번 연결 관측이며 Gameplay 조작감/안정성 보증이 아님 |

MP4 제안은 [CURRENT_PLAN.md](CURRENT_PLAN.md)에 기존 문서로 작성했다. 기본 후보: 별도 소형 Stage 1개·좌우 Spawn/공유 이동 영역·개인 소유 Graph(상대 지역 생성 가능)/공유 Collision·공동 EDIT/PLAY·둘 다 Ready 후 Host START/PLAY·고정 전체 view·공유 Coin/팀 점수·두 사람 동시 Exit·공동 Death Respawn(PLAY 유지)/R(EDIT 복귀)·개인 Item/자기 Graph 변형·중력은 사용자 본인·공동 Item 선택 정지. 후보별 장단점·수 제한/점수·이탈/Save 분리·Host 확정/로컬 예측·80~100ms 검증 원칙·MP5~MP10 순서를 기록했으며 **사용자 승인된 규칙이 아니다**.

- 구현 근거 대조: Player CharacterBody2D/45도 경사·실제 Graph StaticBody2D/Segment Collision, GraphEditor의 attempt 시작 수식 복원·Death PLAY/R EDIT·공동 초기화 대상, Item 기존 선택/Preview/Apply 정지, StageData 70/30 점수와 StageProgress 16개 저장을 확인했다. 멀티 사망/권한/점수 차이는 제안으로 분리하며 SP는 유지한다.
- 이번 변경: GOAL/PLAN/STATUS/CURRENT_GOAL/CURRENT_PLAN/UI_GUIDE/AI_WORKLOG 문서 7개만 수정. 코드·Scene·Resource·테스트·Single Player Stage 1~16·Save/MP1/MP2 변경 없음. 설계 전용으로 Godot parse/Scene·게임/네트워크 테스트를 새로 실행하지 않았다. MP3 기존 실행 증거와 사용자 보고를 별도로 유지한다.
- 검증: 문서 링크/경로·용어/상태·git diff 및 git diff --check 확인. 시작 baseline의 scripts/scenes/stages/tests/themes·project.godot/Bus SHA-256 동일 확인. 상세 실행 검사는 아래 이전 Batch 기록을 따른다. 자동 코드 보완·MP5 실행·commit/push 없음.
- 다음 행동: CURRENT_PLAN의 7개 결정 묶음을 사용자에게 승인받는다. 승인 전 MP5의 Stage 진입 기반부터도 구현하지 않는다. 이후에도 지정 Batch 하나씩 수행한다.

## 2026-10-05 — MP3 로컬 회귀 / 실제 두 PC 네트워크 검증 대기

**MP3 미완료.** 제어 가능한 환경은 한 PC뿐이다. 실제 두 PC LAN·서로 다른 네트워크 인터넷·가상 LAN은 미실행이며 PASS/FAIL로 판정하지 않았다. 다음 실행 범위는 MP3 잔여 검증이며 MP4 설계로 진행하지 않는다. 기존 MP1/MP2 구현을 그대로 사용했고 이번에는 코드/Scene/Resource/테스트/Single Player/Save를 수정하지 않았다. 아래 MP2의 다음 Batch 표현과 MP1/MP0 기록은 당시 이력이다.

| 환경 / 검사 | 이번 실제 결과 |
| --- | --- |
| localhost 127.0.0.1 MP1 별도 Host/Client 프로세스 | 둘 다 exit 0 / MP1 VALIDATION PASSED. 세 session 양방향 Ping-Pong·Client 퇴장/재입장·Host 종료·역할 교환·기본 Single Player API offline 회귀 |
| localhost 127.0.0.1 MP2 별도 Host/Client 및 자동 생성 third 프로세스 | Host/Client 둘 다 exit 0 / MP2 VALIDATION PASSED, third PASSED 로그/결과 확인. Lobby 입장·Host/Client Ready/Not Ready·Host 검증/확정·불법 Ready/Client snapshot 무시·3번째 거부·Client 퇴장/재입장 및 Ready 초기화·Host 종료 후 전체 정리 |
| 실제 두 PC LAN | 미실행: 두 번째 PC 제어/실행 환경 없음 |
| 서로 다른 네트워크 공인 IP 직접 Join | 미실행: 원격 Client/공유기 관리·WAN/NAT/포워딩 확인 환경 없음. 연결 시도 자체가 없어 인터넷 FAIL 또는 환경 원인을 확정하지 않음 |
| 가상 LAN | 미실행: 실제 상대/가상 네트워크 미확보 |
| Godot 4.7.2.stable.official.ed1daf0bf editor import/parse 및 독립 online_transport Scene 로딩 | 각각 exit 0 / parse 오류 없음·Scene 로딩 PASS |
| home_validation.gd / ui_validation.gd / fix_validation.gd | 각각 exit 0 / PASS. Home/Focus·Stage Select·UI/Domain/EDIT/PLAY·Death/R·Parser/변형/Progress fixture·Graph/상태 회귀. 전체 Stage 1~16 실제 Clear 재검증은 아님 |

로컬 환경 관측(읽기 전용): `ipconfig`에서 Wi-Fi IPv4 `172.30.1.61`, mask `255.255.255.0`, gateway `172.30.1.254`. Host 실행 중 `netstat -ano -p udp`에서 `0.0.0.0:7777` 바인딩을 MP1/MP2 각각 확인했다. wildcard 바인딩은 로컬 socket 증거이며 LAN 도달성 증거가 아니다. console 실행기와 실제 UDP 소유 PID가 달랐다. `netsh advfirewall show allprofiles`는 Domain/Private/Public 모두 ON, 기본 BlockInbound/AllowOutbound, 패킷 로깅 OFF를 표시했다. 활성 NIC 프로필·Godot 유효 허용/차단 규칙은 확인하지 못했다. `Get-NetIPConfiguration`, `Get-NetConnectionProfile`, `Get-NetFirewallProfile` CIM 조회는 Access denied였다. 기본 인바운드 차단만으로 Godot UDP가 실제 차단된다고 결론내리지 않는다. 공유기 WAN/공인 IP·NAT·포트포워딩/상대 패킷은 미확인이다. OS·방화벽·공유기 설정은 변경하지 않았다.

- 실행 근거: 기존 MP1/MP2 검사에 `-- --host` / `-- --client`를 붙여 PowerShell `Start-Process -WindowStyle Hidden` 두 프로세스로 실제 실행했다. MP2 시작 전 stale `.godot/mp2/third-result.json`만 제거했고 third 결과를 새로 생성했다. `.godot/mp3/`의 `mp1-host.log`, `mp1-client.log`, `mp2-host.log`, `mp2-client.log`, `mp1-binding.txt`, `mp2-binding.txt`, `parse.log`, `scene.log`, 검사별 stdout/stderr·기존 회귀별 log를 보존했다. third 로그/결과는 검사 기존 경로 `.godot/mp2/`에 있다. 로그·baseline은 Git 제외이며 재현 명령은 위 MP1/MP2 기록을 따른다.
- 실패/제한: 기능 assertion/parse 실패 없음, 자동 코드 수정/재검증 보완 **0회**. 인증서 저장소 읽기/editor_settings-4.7.tres 저장 권한 ERROR와 기존 Single Player headless 종료 ObjectDB/resource 잔여 로그는 계속 남으며 성공한 검사 결과와 구분한다. GUI 새 렌더/직접 조작·강제 process 종료는 이번 검증에 포함하지 않았다.
- 보존/종료 검사: MP3 시작 baseline의 Transport/화면/Scene·MP1/MP2 검사·project.godot/Bus 7개 SHA-256 동일. 기존 Single Player 보존 baseline 3183개 SHA-256 변경 0개. 활성 문서 로컬 링크/경로·용어 대조, git diff 검토 / git diff --check PASS. 이번 수정은 STATUS/AI_WORKLOG/CURRENT_GOAL/CURRENT_PLAN/PLAN 문서 5개뿐이다. 사용자 기존 변경 보존, commit/push 없음.
- 사용자 잔여: [CURRENT_PLAN의 MP3 절차](CURRENT_PLAN.md)대로 같은 버전 두 PC의 LAN Host/Join·양방향 Ping·양쪽 Ready·Client 퇴장/재입장·Host 종료/재사용을 확인한다. 가능하면 서로 다른 네트워크에서도 반복하고 가상 LAN은 별도 기록한다. 실제 Godot exe·활성 방화벽 프로필/UDP 7777·Host LAN IP 및 인터넷 UDP 포워딩/WAN·CGN 가능성 확인 방법과 실패 분류 기준을 그 문서에 명시했다. 실제 화면/Ready·종료 UX도 사용자 직접 확인이 남는다. LAN 또는 인터넷 미실행을 완료로 과장하지 않는다.

## 2026-10-05 — MP2 2인 Lobby 구현 / localhost 검증 완료

**MP2 완료, 다음 실행 Batch는 MP3 — 실제 네트워크 검증.** 이번에는 MP3/MP4를 수행하지 않았다. 아래 MP1/MP0의 미착수/다음 Batch 표현은 당시 이력이다.

- 구현: 기존 [Transport](scripts/online_transport.gd)에 Host 확정 참가자/Ready 사전과 revision을 최소 추가했다. Host는 Player 1, Client는 Player 2다. 입장 시 Client Not Ready, 퇴장 시 해당 참가자/Ready만 제거하고 Host 자신의 Ready는 유지한다. Host 방 종료/Client 연결 종료 후 양쪽 Lobby·revision을 초기화한다. 기존 UDP 7777·ENet 1 Client 제한·별도 SceneMultiplayer·Host/Join·Ping-Pong·재입장/역할 교환 기반을 보존했다. 방 전체 종료는 Host만 하며 Client는 자기 연결만 끊는다.
- authority: Client는 자신의 Ready 0/1만 요청하고 Host가 송신자/현재 참가자/값을 검증한 뒤 확정한다. Host 자신의 Ready도 같은 확정 상태와 revision에 반영한다. Client는 Host(1)로부터 받은 올바른 길이/표식·자기 peer ID·Ready flag·증가 revision의 snapshot만 받아 화면을 갱신하며 요청 즉시 확정 상태를 바꾸지 않는다. Client-authored snapshot과 잘못된 요청은 무시한다.
- UI: [기존 화면 Script](scripts/online_transport_screen.gd)/[Scene](scenes/online_transport.tscn)·Dark Navy/Mint Theme를 재사용한다. HOST/연결 성공 후 같은 패널에 LOBBY·Player 1 HOST/Player 2 CLIENT·Ready/Not Ready·자기 Ready 버튼을 표시한다. Host 버튼은 방 종료, Client 버튼은 연결 해제다. 준비 상태 안내만 추가했으며 PLAY/게임 시작·Gameplay/Player/Graph/Coin/Stage/Physics 네트워크화·새 Manager/Scene Tree 재편은 없다. 기존 Scene 자체와 Home/Single Player 코드는 수정하지 않았다. F6 또는 CLI로 독립 Scene 두 개를 실행하는 진입 방식을 유지한다.

| Godot 4.7.2.stable.official.ed1daf0bf 실행 검증 | 결과 |
| --- | --- |
| [Lobby 검사](tests/online_lobby_validation.gd) `-- --host` / `-- --client` 각각 별도 localhost 프로세스 | 둘 다 exit 0 / MP2 VALIDATION PASSED. Host 생성·Client 입장·Host Ready/Not Ready·Client 요청/확정/동기화·양쪽 모두 Ready여도 Lobby 유지·퇴장/재입장·Client Ready 초기화·Host 방 종료와 양쪽 상태 정리 |
| 위 Client가 실행한 별도 `-- --third` 프로세스 | exit 0 / PASSED. 가득 찬 Lobby에 3번째 Join은 5초 timeout 후 idle, Client/Lobby로 한 번도 진입하지 못함. 기존 Host/Client 참가자와 Ready·연결은 유지 |
| invalid Ready 2 / Client-authored Lobby snapshot 실제 전송 | 확정 상태 변경 없이 무시, 후속 정상 Ready와 퇴장/재입장 PASS |
| `online_lobby_validation.gd -- --render` 창 실행 | exit 0. Host Lobby/키보드 Enter Ready·퇴장 UI 정리·1280×720/1900×960 rect 검사. 1280 [렌더](.godot/mp2/lobby.png) 시각 확인 |
| 기존 `online_transport_validation.gd -- --host` / `-- --client` | 두 프로세스 모두 exit 0. 세 session 양방향 Ping/Pong·재입장·Host 종료·역할 교환 회귀 PASS |
| 기존 `online_transport_validation.gd` 실패 경로 | exit 0. 잘못된 IP·미응답 Host·중복 session·포트 충돌·취소/UDP 재사용 PASS |
| `--headless --path . --editor --import --quit`, 독립 Scene `--quit-after 5` | 각각 exit 0 / parse 오류 없음·로딩 PASS |
| `home_validation.gd`, `ui_validation.gd`, `fix_validation.gd` | 각각 exit 0 / PASS. Home 진입/Focus, UI/Domain/EDIT/PLAY·Death/R, 수식/변형·Progress fixture·Graph/기존 상태 회귀. 전체 Stage 실제 Clear 재실행은 아님 |

재현: `.godot/mp2/third-result.json`이 있으면 그 파일만 지운 뒤 `godot --headless --path . --script res://tests/online_lobby_validation.gd -- --host`와 같은 명령의 `--client`를 동시에 실행한다. Client가 세 번째 프로세스를 자동 생성한다. 기본 무인자는 화면/키보드 검사이며 렌더는 비headless `-- --render`다. 실제 pair 검증은 PowerShell Start-Process -WindowStyle Hidden 두 개로 실행했다. log-file은 프로젝트 안 절대 경로를 사용했다. 로그 `.godot/mp2/{host,client,third,screen,parse,scene,mp1-host,mp1-client,mp1-failures,home_validation,ui_validation,fix_validation}.log`, 임시 결과/렌더는 Git 제외다.

- 보완/실패: 최초 parse·화면·pair가 통과하여 **자동 수정/재검증 보완 0회**. 최종 기능 assertion/parse 실패 없음. 3번째 Join timeout과 포트 충돌의 ENet 생성 ERROR는 의도한 거부 검사다. 기존 인증서 저장소 읽기/editor_settings 권한 ERROR 및 Single Player headless 종료 ObjectDB/resource 잔여 로그는 계속 남으며 기능 결과와 구분한다.
- 보존/종료: 기존 Single Player 보존 baseline 3183개 SHA-256 변경 0개. MP1 대비 code 변경은 위 Transport/화면 Script 두 곳과 신규 Lobby 검사/UID뿐이다. 기존 Stage/Gameplay/Save·project.godot/Autoload·Scene/Theme·MP1 검사 변경 없음. 새 파일/UID·추가 파일 공백 검사, 활성 문서 로컬 링크 170개/누락 0개·용어 대조 및 git diff 검토 / git diff --check PASS. 기존 사용자 문서/.gitignore/export_presets.cfg 변경 보존, commit/push 없음.
- 한계/직접 확인: 같은 PC 127.0.0.1 증거만 확보했다. LAN/인터넷·방화벽/NAT·가상 LAN 도달성은 미실행이며 MP3에서 구분해 기록한다. 두 창의 실제 마우스/키보드 Ready·Not Ready·역할 식별·Focus/가독성·퇴장/재입장 경험과 OS 강제 종료는 사용자 확인이 남는다. Ready 완료는 Gameplay 시작이 아니며 다음 Batch를 자동 진행하지 않는다.
## 2026-10-05 — MP1 최소 ENet Transport 구현 / localhost 검증 완료

**MP1 완료, 다음 Batch는 MP2 — 2인 Lobby.** 기존 Home 진입/Stage 1~16·Gameplay/Save·Physics/Graph는 변경하지 않았다. 아래 MP0의 네트워크 미착수는 전환 당시 기록이다.

- 구현: [Transport](scripts/online_transport.gd) 작은 Scene 소유 Node, [독립 화면](scenes/online_transport.tscn)/[화면 Script](scripts/online_transport_screen.gd). Autoload/Manager 추가 없이 별도 SceneMultiplayer를 직접 poll하고 기본 Single Player MultiplayerAPI는 offline으로 유지한다. ENet create_server(7777, 1) = Host + Client 총 2인, IP 직접 입력 create_client, 잘못된 IP/생성 오류/5초 연결 timeout/연결 취소, Client 해제 후 Host 대기·재입장, Host 종료 후 Client idle, 종료/Scene 이탈 시 UDP/API/상대 ID/Ping 상태 정리를 구현했다. ENet disconnect 후 flush로 정상 종료를 알리고 연결된 peer에 1~3초 ENet timeout을 설정했다. 강제 프로세스 종료 timeout은 별도 실제 검증하지 않았다.
- Ping-Pong: 지정 상대에게 reliable 9-byte GEM1 probe를 보내고 sequence 일치 응답만 인정한다. 양쪽에서 Ping 요청/Pong 응답·왕복 시간을 확인한다. Actor/RPC/Gameplay 상태·Lobby/Ready·LAN/인터넷 기능은 추가하지 않았다.
- 수동 실행: Godot에서 `scenes/online_transport.tscn`을 F6로 실행하거나 `godot --path . res://scenes/online_transport.tscn`을 두 프로세스로 실행한다. 첫 화면 HOST, 둘째 화면 IP `127.0.0.1` JOIN 후 각 화면 PING. Client 연결 종료/재입장 및 Host 종료를 확인한다. BACK/ESC는 기존 Home으로 돌아간다. Home에 ONLINE CO-OP 버튼을 추가하는 작업은 이번 MP1에 포함하지 않았다.

| Godot 4.7.2.stable.official.ed1daf0bf 검증 | 실제 결과 |
| --- | --- |
| `--headless --path . --editor --import --quit` | 최종 exit 0 / parse 오류 없음 |
| `--headless --path . res://scenes/online_transport.tscn --quit-after 5` | 독립 Scene 로딩 exit 0 |
| `--headless --path . --script res://tests/online_transport_validation.gd` | 실패 경로 최종 exit 0: 빈/잘못된 IP, 미응답 Host timeout, 중복 session 거부, 포트 충돌, Host/Join 재시도, 연결 중 취소 |
| [Transport 검사](tests/online_transport_validation.gd)에 `-- --host` / `-- --client` 각각 별도 프로세스 | 127.0.0.1 UDP 7777 두 프로세스 모두 최종 exit 0 / MP1 VALIDATION PASSED. 세 session에서 양방향 Ping/Pong(6~7ms), Client 해제→재입장, Host 종료→Client idle, 기존 Host/Client 역할 교환→재연결→종료. 기본 Single Player API offline 유지 |
| `.godot/mp1/screen-check.gd -- --render` 창 실행 | exit 0. 잘못된 IP 피드백, 버튼 상태/Host/종료, 1280×720·1900×960 rect, 실제 ESC→기존 Home 및 offline 유지. 1280×720 [렌더](.godot/mp1/screen.png) 시각 확인 |
| `home_validation.gd`, `ui_validation.gd`, `fix_validation.gd` | 각각 exit 0 / PASS. Home 기존 Signal/Focus/Select 진입, 기존 UI/Domain/EDIT/PLAY·Death/R, Parser/변형/Progress fixture·Graph geometry/상태 회귀. 전체 Stage 물리 Clear 재실행은 아님 |

재현 시 Host/Client 검사를 동시에 시작한다(각 프로세스 대기 한도 15초). 실제 검증은 PowerShell Start-Process -WindowStyle Hidden 두 개로 실행하고 두 ExitCode를 확인했다. `--log-file`은 프로젝트의 `.godot/mp1/` 아래 **절대 경로**를 사용한다. 최종 로그: `host-round2.log`, `client-round2.log`, `failures-final.log`, `parse-final.log`, `scene.log`, `screen-check.log`, 기존 검사별 `.log`. 임시 화면 검사·baseline·PNG·로그는 Git 제외다.

- 보완: 최초 두 프로세스 연결은 성공했으나 custom SceneMultiplayer root_path 누락으로 Ping 실패 → 1차 보완. 재입장에서 이전 Host Ping/Pong 카운터가 남아 새 응답을 기다리지 못함 → Client 해제 때 카운터 초기화 2차 보완. 그 뒤 최종 전체 pair PASS. 자동 보완 2회 사용, 추가 코드 수정/보완 없음.
- 실패/환경 제한: 최종 기능 assertion/parse 실패 없음. 포트 충돌 검사는 의도한 `Couldn't create an ENet host`를 출력한다. 인증서 저장소 읽기/editor_settings 저장 권한 ERROR는 기존 환경 제한이다. 기존 Single Player headless 회귀에는 ObjectDB/resource 종료 잔여 로그가 남지만 검사 exit 0이며 Audio 기존 제한과 구분한다. 첫 parse 상대 log 경로의 user 폴더 쓰기 오류는 최종 절대 log 경로로 해소했다.
- 보존/검사: 시작 baseline의 기존 scripts/scenes/stages/tests/assets/themes 파일 **3183개 SHA-256 변경 0개**, 기존 project.godot/Bus/Theme·Gameplay tracked diff 없음. 기존 저장 검사 fixture를 재사용했다. 새 Script UID 3개 포함 추가 파일 내용·공백과 Scene 경로, 활성 문서 로컬 링크 165개/누락 0개, git diff 검토 / git diff --check PASS. 이전 문서 수정과 별도 .gitignore/export_presets.cfg 변경은 보존하며 commit/push 없음.
- 한계/직접 확인: localhost는 같은 PC에서의 통신 증거이며 LAN/인터넷·방화벽/NAT·가상 LAN 도달성 성공을 보장하지 않는다. 두 창 실제 키보드/마우스 Host/Join·Ping·연결 종료/재입장·Focus/가독성은 사용자 직접 확인 필요. LAN/인터넷은 MP3, Lobby/Ready는 MP2, Gameplay 규칙은 MP4 승인 후 범위다. MP2를 자동 진행하지 않는다.
## 2026-10-05 — Multiplayer Cycle 시작 / MP0 문서 전환 완료

- **현재 결정:** 사용자 승인으로 온라인 2인 멀티플레이 기반 구축을 다음 개발 사이클로 지정했다. 기존 Single Player Stage 1~16·저장/게임플레이를 보존하고 Online Co-op은 별도 모드로 개발한다. 현재 목표는 방 생성·참가·Ready 안정화이며 Gameplay 동기화 완료는 포함하지 않는다.
- **구현 확인:** Main Stage 목록과 Progress는 16개이며 Stage 1~16 Scene/Resource가 존재한다. GameAudio Autoload·Audio Settings·Bus 및 Audio Asset이 있다. scripts/scenes/tests/project.godot에서 ENet·MultiplayerPeer·RPC·Host/Join 통신 구현은 확인되지 않았다. **네트워크/Lobby 구현은 미착수**이며 ONLINE CO-OP → HOST/JOIN → LOBBY는 예정 UI 흐름이다.
- **기본 방향:** Godot 4.7.2 Stable ENet, Host authoritative, 2인 Listen Server(Host PC = 서버 + Player 1 / Client = Player 2), UDP 7777 후보, IP 직접 입력 Join. localhost/LAN/공인 IP/가상 LAN IP는 동일 Join 구조다. Hamachi/Tailscale 전용 코드, 전용 서버·Relay·Matchmaking·Room Code 서버·NAT Punch-through와 모든 제한 환경 우회는 현재 범위 밖이다.
- **실행 순서:** MP0 문서 전환 완료 → **다음은 MP1 최소 ENet 통신 기반**(Host/Join·연결/해제·Ping-Pong, 127.0.0.1 두 프로세스) → MP2 2인 Lobby/Ready → MP3 LAN/가능하면 서로 다른 네트워크 직접 IP 검증 → MP4 멀티 규칙 설계·사용자 승인 → MP5 이후 승인된 상태 동기화. MP4에서 처음 2인 전용 맵·Graph 공유·EDIT/PLAY를 결정하며 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.
- **기존 이력/제한:** Stage 14~16 물리 자동 검증·Batch C 콘텐츠 확정·Batch E Audio 관련 자동 검증 사실은 아래 기록 그대로 보존한다. 기존 F 전체 Regression·G 사용자 직접 플레이/청취·H 최종 Polish/Build 잔여와 Audio 종료 잔여 로그/환경 오류는 완료로 선언하지 않으며 [PLAN.md](PLAN.md)에서 유지한다. 작업 시작 시 untracked `build/`, `export_presets.cfg`가 존재했으며 이번 작업에서 건드리거나 실행 검증하지 않았다.
- **문서 불일치 정리:** GOAL의 온라인/멀티플레이 제외 규칙을 사용자 결정에 맞게 변경했다. PLAN/CURRENT_GOAL의 과거 14개 Stage·Stage 15/16/Audio 미구현 요약을 현재 구현과 맞췄다. STATUS의 과거 13/14개·미구현 설명은 날짜별 이력이며 현재 사실로 인용하지 않는다. 종료된 CURRENT_PLAN의 설계/완료 상세는 기존 STATUS/AI_WORKLOG 이력으로 관리한다.
- **MP0 검증 PASS:** 지정 문서 8개·Repository 구조 및 관련 등록/Physics/Graph/Audio 근거 대조, 로컬 문서 링크 **157개 / 누락 0개**, 용어·git diff 검토와 git diff --check 성공. 미해결 문서 검사 오류 없음. UI_GUIDE의 기존 Home/Pause 설명에도 구현된 Audio Settings를 최소 반영했다. 작업 중 별도 `.gitignore` 변경(`/build/` 제외)이 확인되어 보존했으며 이번 MP0 수정에는 포함하지 않는다. 문서만 변경하여 Godot parse/Scene 로딩·게임/네트워크 테스트·직접 플레이·청취는 미실행이다. 이번 문서 검사 성공을 네트워크 연결 성공으로 취급하지 않는다. 코드·Scene·Resource·테스트·Asset 수정과 새 기능별 GOAL/PLAN 생성, commit/push 없음.

## 현재 구현

| 영역 | Repository에서 확인한 상태 | 근거 |
| --- | --- | --- |
| Home | 프로젝트 시작 Scene. 시작 버튼 하나가 Stage Select로 연결되며 Home 전용 Theme/그래프 장식 사용. ESC 종료 확인은 아래 2026-10-04 기록 참고 | [home.tscn](scenes/home.tscn), [home.gd](scripts/home.gd), [project.godot](project.godot) |
| Stage Select | 13개 Card, 지도 Preview, PLAY/BACK, Locked/Available/Cleared 및 최고 기록 표시 | [stage_select.gd](scripts/stage_select.gd), [stage_select.tscn](scenes/stage_select.tscn) |
| Progress | 총 13개, 순차 해금, Coin/Score 최고 기록, `user://stage_progress.cfg` 저장/로드 | [stage_progress.gd](scripts/stage_progress.gd) |
| Graph Editor | 추가·수정·삭제(DEL), A/B/C 순서, 수식 입력/검증, EDIT/PLAY, Stage별 최대 Graph 수 | [graph_editor.gd](scripts/graph_editor.gd) |
| Edit Preview | 별도 GraphPlatform Preview를 생성하고 원본은 숨겨 보존. Apply가 원본에 반영되며 Cancel은 원본을 유지 | `_on_edit_pressed`, `_on_save_pressed`, `_on_cancel_pressed` |
| 함수 정책 | 일반 식/변형 식 모두 Parser compile로 검증. `allowed_functions/operators`는 입력 강제 제한이 아닌 추천 문맥에 사용 | [stage_data.gd](scripts/stage_data.gd), `_update_context_panel` |
| Domain | 전 Stage 사용 가능, Graph별 기본 OFF. ON이면 유한 숫자·min < max·Stage X 범위 내부를 검사. 범위 밖 입력을 자동 절단하는 방식이 아니라 거부 | [graph_platform.gd](scripts/graph_platform.gd) `set_domain`, Editor Domain 입력 |
| Graph 물리 | Line2D와 StaticBody2D/SegmentShape2D가 같은 샘플 범위를 사용. 정의되지 않거나 급격히 끊긴 구간은 연결하지 않음 | `build_graph`, `create_collision_segment` |
| 미분 | 획득/보유 후 대상 Graph 선택, 변형 Preview, Apply 후 실제 Graph 재구축·소비. 실패한 식은 적용 차단 | [math_derivative.gd](scripts/math_derivative.gd), Editor calculus workspace |
| 적분 | 제한된 symbolic 적분, 숫자 C 입력·Preview·Apply/Cancel. Parser가 받는 모든 식을 적분할 수 있는 것은 아님 | [math_integration.gd](scripts/math_integration.gd), Editor integration workspace |
| 방향/중력 Item | Stage 13에서 제공. Map 안의 방향 Overlay로 상하좌우 선택, Apply 시 방향 변경·소비·재개, ESC 취소 | [stage_13.tres](stages/stage_13.tres), `_apply_gravity_selection` |
| Player Physics | CharacterBody2D 이동·점프·중력·45도 경사 기준·끼임 지지 감지. 시각 요소만 경사에 맞춰 회전 | [player.gd](scripts/player.gd) |
| Coin / Exit | 실제 Area2D 접촉 처리, Coin 수집 및 attempt reset, Exit 도달 시 Clear | [coin.gd](scripts/coin.gd), [exit.gd](scripts/exit.gd) |
| MovingHazard | 수평/수직 왕복. PLAY에서 이동하고 EDIT/일시정지에서 정지, attempt reset 시 시작 위치·시간 복원 | [moving_hazard.gd](scripts/moving_hazard.gd) |
| Death / R | Death는 PLAY Respawn, R은 EDIT 복귀. 수식·Coin·Item·중력·위험물 attempt 상태 복원 | Editor `reset_attempt_state`, `_finish_respawn`, `_finish_return_to_edit` |
| Clear / Pause | Clear: Coin/Graph 수/Score와 Retry/Next/Stage Select. Stage 13에서 Next 숨김. Pause: Resume/Restart/Stage Select | Editor `_finish_clear`, `create_pause_ui` |
| 입력 | 키보드+마우스. 메뉴 방향키 Focus와 Enter/Space 확인. PLAY 좌우 방향키와 A/D 모두 남아 있음; 측면 중력은 위/아래 이동도 사용 | [project.godot](project.godot), Player 및 UI 입력 처리 |

Score는 Coin 비율 70점 + 추천 Graph 수 대비 효율 최대 30점이다. Clear 결과에 추천 수나 Best Score가 모두 별도 표시된다고 추정하지 않는다. 저장 기록과 화면 표시 항목은 다르다.

## Stage 1~13

모든 번호에 `.tscn` Scene과 `.tres` 데이터가 있으며 Main의 목록과 Progress 수가 13개로 일치한다. 이번 `ui_validation.gd`는 1~12 공통 회귀와 13 전용 검사를 통과했다. **이는 실제 경로로 모든 Stage를 클리어했다는 뜻이 아니다. 모든 Stage의 풀이·난이도는 사용자 직접 확인 필요.**

| Stage | 현재 데이터의 주제 | Item / 최근 확인 사항 |
| --- | --- | --- |
| [1](stages/stage_1.tres) | 첫 번째 그래프 | 기본 수평선 안내, Item 없음 |
| [2](stages/stage_2.tres) | 기울기 | 경사/미끄러짐 안내 |
| [3](stages/stage_3.tres) | 다중 그래프 | 추천 1개 (2026-10-04 playtest 반영) |
| [4](stages/stage_4.tres) | 이차함수 | 곡선 경로 안내 |
| [5](stages/stage_5.tres) | 위험물과 미분 | differentiate, MovingHazard, Apply 재개 테스트 통과 |
| [6](stages/stage_6.tres) | 절댓값과 제곱근 | abs/sqrt 추천, Graph 추천 1개 (2026-10-04 playtest 반영) |
| [7](stages/stage_7.tres) | 삼각함수의 파동 | Graph 추천 1개 (2026-10-04 playtest 반영). Coin1/3/5 Y가 455→375로 조정됨 (`4384be4`, [Scene](stages/stage_7.tscn)); 다른 Coin은 Y=545 |
| [8](stages/stage_8.tres) | 그래프 구간 | 추천 1개 (2026-10-04 playtest 반영), Domain을 필요하면 사용하는 전략으로 안내 |
| [9](stages/stage_9.tres) | 지수와 가우시안 | exp 및 봉우리 형태 추천 |
| [10](stages/stage_10.tres) | 적분 | integrate; 0.05x의 적분/C를 가능한 경로로 안내 |
| [11](stages/stage_11.tres) | 적분과 위험물 | integrate; 0.04x의 적분/C와 위험물 고려 안내 |
| [12](stages/stage_12.tres) | 최종 혼합 퍼즐 | 추천 1개 (2026-10-04 playtest 반영), differentiate/integrate, Domain 선택 활용. 제목은 최종이지만 실제 마지막 번호는 13 |
| [13](stages/stage_13.tres) | 중력 전환 실험실 | 추천 1개 (2026-10-04 playtest 반영), differentiate/integrate/gravity, 음수 X와 천장 출구 |

Stage 8/10/11/12의 전략 안내 변경은 `4384be4`의 `.tres` 변경 및 현재 hint로 확인했다. 함수 사용을 강제하지 않는 정책과 맞추어 작성되어 있다. Stage 7 Coin 조정이 난이도 문제를 해결했는지는 직접 플레이로 판단해야 한다.

## UI 및 최근 수정 근거

2026-10-04 Batch H에서 직접 플레이 결과를 반영했다. Stage 1~13의 현재 recommended_graph_count는 모두 1이다. Stage 3/6/7/8/12/13만 기존 2에서 1로 낮췄고 max_graph_count(각각 3/2/2/3/3/3)는 유지했다. 나머지 Stage의 추천 1과 모든 배치·Physics·Score 함수는 변경하지 않았다. EDIT Graph Count는 기존 recommended_graph_count 연결을 유지한다.

- Stage 1~12에도 `load_stage()`에서 `stage_13_ui.configure(self, true)`를 호출한다. 이름은 Stage 13이지만 현재 공통 Gameplay UI로 재사용한다.
- [stage.gd](scripts/stage.gd)는 기존 Entity 아래 시각 노드를 붙이고 [stage_13_entity_visual.gd](scripts/stage_13_entity_visual.gd)의 Kenney Player/Coin/Exit/Hazard/Item 에셋을 재사용한다. Stage 13은 [stage_13_world_visual.gd](scripts/stage_13_world_visual.gd)의 별도 배치 코드가 있다.
- Top HUD/Right Context/Bottom Workspace, PLAY 최소 HUD, 미분·적분 Bottom Item Workspace와 Map Transform Preview가 구현되어 있다. Preview는 실제 Formula/Collision/Item을 변경하지 않는다.
- Clear/Pause의 초기 Focus, 방향키 이웃, Enter/Space 처리가 있다. Stage Select BACK도 `focus_neighbor_*` 경로로 접근할 수 있다. 이번에는 해당 전용 navigation 테스트를 재실행하지 않았으며 코드와 테스트 존재를 확인했다.
- 미분 Apply는 deferred `_commit_math_item()`에서 변형·소비 후 `_cancel_calculus_workspace()`를 호출해 pause를 해제한다. Stage 5/12에서 ESC 없이 Player 이동·점프와 MovingHazard 재개를 이번 전용 테스트로 확인했다.
- 적분 C Apply/Cancel, 지원하지 않는 식의 차단, 중력 4방향 선택/취소/소비/재개는 이번 `current_fix_validation --phase=6`에서 통과했다. 이 검사의 중력 Overlay 부분은 Player physics를 끈 상태이므로 실제 중력 이동 감각까지 검증한 것은 아니다.
- 유지할 시각/입력 규칙은 [UI_GUIDE.md](UI_GUIDE.md)에 모았다.

## 주요 파일 안내

| 용도 | 파일 |
| --- | --- |
| 시작 / 선택 / Gameplay | [home.tscn](scenes/home.tscn), [stage_select.tscn](scenes/stage_select.tscn), [main.tscn](scenes/main.tscn) |
| 편집·상태·Item·Clear/Pause 연결 | [graph_editor.gd](scripts/graph_editor.gd) |
| 수식 / 미분 / 적분 | [math_formula.gd](scripts/math_formula.gd), [math_derivative.gd](scripts/math_derivative.gd), [math_integration.gd](scripts/math_integration.gd) |
| Graph / Player | [graph_platform.tscn](scenes/graph_platform.tscn), [graph_platform.gd](scripts/graph_platform.gd), [player.tscn](scenes/player.tscn), [player.gd](scripts/player.gd) |
| Stage 데이터 / 시각 / 진행도 | [stage_data.gd](scripts/stage_data.gd), [stage.gd](scripts/stage.gd), [stage_progress.gd](scripts/stage_progress.gd), [stages](stages) |
| UI / 지도 Preview | [stage_13_ui.gd](scripts/stage_13_ui.gd), [stage_map_preview.gd](scripts/stage_map_preview.gd), [themes](themes), [ui_theme.tres](ui_theme.tres) |

## 자동 테스트 상태

2026-10-01, Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless에서 실행했다. `godot`는 아래 명령에서 로컬 Godot 실행 파일의 별칭이다.

| 실행 | 이번 결과 / 범위 |
| --- | --- |
| `godot --headless --path . --editor --quit` | exit 0, GDScript parse 오류 없음. 아래 환경 ERROR는 발생 |
| `godot --headless --path . --script res://tests/ui_validation.gd` | `UI VALIDATION PASSED`, exit 0. Stage Select, Domain sampling, Stage 13, Stage 1~12 공통 UI·Graph·상태 검사 |
| `godot --headless --path . --script res://tests/current_fix_validation.gd -- --phase=6` | `CURRENT FIX VALIDATION PASSED: FIX-6`, exit 0. 좌표/입력/선택/적분/변형 Workspace/중력 Overlay |
| `godot --headless --path . --script res://tests/post_play_fix_validation.gd -- --item-resume-only` | `ITEM RESUME VALIDATION PASSED`, exit 0. Stage 5/12 미분 후 실제 이동·점프·위험물 재개 및 Death/R |

각 명령에 `--log-file .godot/documentation-*.log`를 추가해 로컬 로그를 남겼다. 로그는 Git에 포함되지 않는다. 이번 작업에서 게임 코드·Scene·Resource·테스트 파일은 수정하지 않았다.

기존 테스트 중 이번 미실행 범위:

- [home_validation.gd](tests/home_validation.gd): Home 연결/포커스 및 선택적 렌더.
- [fix_validation.gd](tests/fix_validation.gd): 수식·변형·중력 모델·Progress·Scene/상태 회귀.
- [post_play_fix_validation.gd](tests/post_play_fix_validation.gd): 전체 실행 또는 `--pause-only`, `--clear-only`, `--stage-select-focus-only`, `--edit-shortcuts-only`, `--graph-index-only`, `--legacy-only`.
- [current_fix_validation.gd](tests/current_fix_validation.gd): `--phase=7` 이상에 추가 UI/World/통합 검사. 기본값은 phase 1이므로 전체 검사로 오해하지 않는다.
- [world_visual_validation.gd](tests/world_visual_validation.gd), [wedged_jump_validation.gd](tests/wedged_jump_validation.gd): World 시각/Physics 및 끼임 점프 검사.
- [ui_progress_fixture.gd](tests/ui_progress_fixture.gd)는 독립 테스트가 아닌 테스트용 저장 의존성이다.

렌더 옵션 없이 headless로만 실행했으므로 실제 화면 검토는 이번 결과에 포함하지 않는다. 전체 테스트 통과 이력이나 CI 자동 실행을 새로 확정하지 않는다.

## Known Issues / 검증 제한

- 이번 실행에서 게임 assertion·parse 오류는 발견되지 않았다. 모든 게임 문제가 없다는 선언은 아니다.
- CLI에서 `Failed to read the root certificate store`가 출력되었다. editor 실행은 sandbox 밖 `editor_settings-4.7.tres` 저장 권한 ERROR도 출력했다. 테스트는 exit 0이지만 환경 ERROR가 없는 실행은 아니며, 이 문서 작업에서 OS 설정을 수정하지 않았다.
- Stage 12 제목/Hint에는 최종 퍼즐 표현이 남아 있고 실제 마지막은 Stage 13이다. 문구를 바꿀지는 이후 사용자 결정 사항이다.
- 전체 Stage 직접 플레이 결과와 독립 실행 Build 검증 기록은 확보되지 않았다. Repository에 `export_presets.cfg`와 CI 설정은 확인되지 않았다.
- Stage별 `allowed_items`와 Graph 개수 제한은 여전히 적용된다. 함수 제한 제거를 모든 제한 제거로 해석하지 않는다.

## 사용자 직접 확인 필요

1. Stage 1~13의 실제 풀이, 전체 Coin 경로, 추천 함수의 이점, 단순 수평선 우회와 난이도.
2. Stage 5/12 미분 직후 재개, 10/11 적분 C 경로, 13 방향 전환과 천장 이동의 Collision 감각; 각각 Death/R 복원.
3. Home/Stage Select/BACK, Clear/Pause의 방향키·Enter/Space·마우스 전환과 실제 화면 Focus 가독성.
4. 평소 창 크기/전체 화면에서 Workspace·지도·Help 겹침, 한글 글꼴 및 작은 글자 가독성.
5. Clear 후 해금·최고 기록과 재실행 후 저장 유지, Stage 13 이후 Next가 없는 흐름.

다음 작업 제안 및 Candidate는 [CURRENT_PLAN.md](CURRENT_PLAN.md)에서만 관리한다. 과거 문서와의 차이 및 흡수 내역은 [Archive 분류표](docs/archive/README.md)를 참고한다.

## 2026-10-01 — Stage 3 / 8 / 10 배치 조정

이 절은 위의 초기 상태보다 최신이다. Stage 1 및 다른 Stage의 Scene/Resource, Player Physics, Graph Collision, Item/Domain/UI 구현과 점수 계산 코드는 변경하지 않았다.

- 직전 Batch A는 사용자 지정으로 Stage 2~13만 분석했다. KEEP: 9/13, MINOR: 2/4/5/7/11, REWORK: 3/6/8/10/12. 이는 배치·코드 기반 판단이며 전체 Stage 실플레이 완료 선언이 아니다. Stage 1은 분석하지 않았다.
- Stage 3: X=250~950, Y=410~440의 Ground 선반으로 아래 Coin과 위 Coin 경로를 분리. 오른쪽에서 상승한 뒤 위층 Coin을 회수하는 구조. Exit은 (1150,335), 추천 Graph 2개 유지.
- Stage 8: 초반 낮은 통로 Coin 2개와 후반 높은 Coin 2개로 재배치. 첫 Static Hazard는 통로 밖 상승 경로의 점프를 요구하고, 두 번째는 높은 경로 위쪽 공간을 제한한다. 추천 Graph 3→2, 최대 3 유지.
- Stage 10: 낮은 통로 Coin 2개, 후반 상승 Coin 2개. 적분 Item을 통로 밖 (430,530)으로 이동해 먼저 낮은 경로를 통과한 뒤 변형을 선택할 수 있게 함. 도착 Ground/Exit 높이 조정. 최대·추천 Graph 1개 유지.
- 세 Stage의 hint는 공간 관찰과 경로 선택 안내로 변경했고 특정 정답 함수나 함수 제한을 추가하지 않았다.

### 이번 검증

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless:

| 검사 | 결과 |
| --- | --- |
| `--fixed-fps 60 --script res://tests/stage_layout_validation.gd` | PASS, exit 0. Stage 3/8/10 로딩, 실제 CharacterBody2D 입력·점프·Graph Collision·Coin/Exit 접촉으로 전체 수집과 Clear |
| Stage 3 물리 경로 | Graph 2개, Coin 6/6, Death/Reset 없이 Clear, 100점 |
| Stage 8 물리 경로 | Graph 2개, Coin 4/4, Death/Reset 없이 Clear, 100점 |
| Stage 10 적분 사용 경로 | 실제 Item 접촉 획득, C Preview/Apply·소비·재개, Coin 4/4, Death/Reset 없이 Clear, 100점 |
| Stage 10 적분 미사용 경로 | 처음부터 곡선 설계, Coin 4/4, Death/Reset 없이 Clear, 100점 |
| Stage 3/8 점수 | 2 Graph=100점, 3 Graph=90점(전체 Coin 기준), 기존 계산식 유지 |
| `--script res://tests/ui_validation.gd` | `UI VALIDATION PASSED`, exit 0. 기존 Domain/EDIT/PLAY/Death/R 및 공통 UI 회귀 |
| `--script res://tests/current_fix_validation.gd -- --phase=6` | `CURRENT FIX VALIDATION PASSED: FIX-6`, exit 0. 기존 좌표·Item·변형 Workspace 회귀 |
| `--editor --quit` | exit 0, parse 오류 없음 |
| `git diff --check` | PASS |

검증용 풀이 예시(정답 강제 아님): Stage 3은 `0`과 `0.65*(x-14.6)`, Stage 8은 `0`과 `0.5*(x-8)`. Stage 10은 `0.08x`로 초반 통과 후 적분/C=-1.05, 또는 처음부터 `0.04x^2-1.05`. 테스트는 Player 위치/속도나 Coin/Exit 상태를 강제로 바꾸지 않으며 저장 의존성만 기존 UI 테스트 fixture로 격리해 실제 진행도 저장을 보호한다.

초기 검사에서 테스트용 editor 교체 시 Stage 목록 복원 누락을 수정했다. 실제 경로 검사에서는 Stage 8 첫 Hazard의 점프 여유와 Stage 10 도착 Ground 높이를 조정했고, Stage 8 최종 낙하·착지까지 관찰한 뒤 최종 검사가 통과했다. 게임 코드 변경 없이 배치 검증/조정은 2회로 마쳤다.

기존 환경 ERROR인 인증서 저장소 읽기 실패와 editor 설정 저장 권한 ERROR는 이번에도 출력되었다. 게임 assertion/parse 오류와 구분한다. 로그는 `.godot/stage-layout-*.log`에 있으며 Git에는 포함하지 않는다.

### 직접 확인 필요

- Stage 3: 아래층 수집 후 오른쪽 상승·위층 왕복 경로가 자연스럽게 보이는지, 선반 가장자리 점프와 Exit 접근 여유.
- Stage 8: 낮은 통로에서 상승 경로로 전환할 때 첫 Hazard 점프 여유, 높은 Coin 점프와 위쪽 Hazard 간격, Domain/두 Graph의 활용 가치.
- Stage 10: Item 획득 후 C를 현재 발판 높이에 맞추는 과정의 이해도, 적분 사용 경로의 편의와 미사용 곡선 경로의 점프 부담.
- 모든 단순 직선/상수식과 조작 전략을 열거하지 않았다. 자동 경로 PASS는 풀이 존재를 확인하며 실제 난이도·재미·화면 배치와 모든 우회 경로의 부재를 보증하지 않는다.

## 2026-10-01 — Stage 6 / 12 배치 조정 및 최종 검증

Stage 6/12 지정 배치 조정과 두 Graph 전체 수집·Clear 경로 검증을 완료했다. Stage 12는 Item 미사용/미분/적분 세 경로 모두 통과했다. 다른 Stage의 기존 작업과 공통 시스템은 수정하지 않았다. 실제 화면과 체감 난이도는 사용자 직접 확인이 남았다.

- Stage 6: Coin 2개를 Y=535의 아래층으로 배치. X=240~720, Y=425~455의 선반 위 Coin과 오른쪽 높은 이동 경로를 연결한다. (860,450)의 작은 Static Hazard가 합류 후 점프 경로를 요구한다. 최대/추천 Graph 2개 유지.
- Stage 12: 아래층 Coin (300,535)/(570,535), 선반 위 Coin (480,385), 높은 Coin (900,210). X=240~650, Y=410~440 선반으로 수집과 상층 접근을 분리. 기존 미분/적분 Item 2개 및 Hazard 3개 유지. 수평 Moving Hazard는 아래층, Static Hazard는 상승 구간, 수직 Moving Hazard는 높은 출구 접근에 배치. 추천 Graph 3→2, 최대 3 유지.
- Hint는 경로 분리·합류와 선택적 Item/Domain 안내로 조정. 특정 함수나 Item 사용을 강제하는 로직을 추가하지 않았다.

### 최종 검증

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless:

| 검사 | 결과 |
| --- | --- |
| `--fixed-fps 60 --script res://tests/stage_pair_layout_validation.gd` | **PASS, exit 0**. Stage 6/12 실제 입력·Collision·Coin/Exit 접촉, 전체 수집·두 Graph·Item 선택·우회 샘플 검사 |
| Stage 6 물리 경로 | `0`, `0.7*(x-10.6)`의 두 Graph로 Coin 4/4·실제 Exit 접촉 Clear·100점·Death/Reset 없음. 선반 재진입과 합류 후 점프 확인 |
| Stage 12 Item 경로 준비 | 실제 접촉으로 미분/적분 Item 획득. 미사용/미분/적분 세 경로의 두 번째 Graph 설정·적용/소비/재개 확인. 아래층 Moving Hazard 통과 확인 |
| Stage 12 상층 / 전체 수집 | Item 미사용/미분/적분 세 경로 모두 Graph 2개·Coin 4/4·실제 Exit 접촉 Clear·100점·Death/Reset 없음. 아래층 Coin 수집 대기, Hazard 점프, 상층 재진입, 높은 Coin, 수직 Hazard 대기와 Exit 접근 확인 |
| 쉬운 우회 샘플 | 전진·반복 점프에서 Stage 6의 `0`은 최대 2/4, `0.2x`는 0/4. Stage 12의 `0`, `0.3x-2`는 각각 최대 2/4. 모든 직선/왕복/점프 전략의 불가능성을 증명하는 검사는 아님 |
| 점수 계산 | Stage 6/12 모두 추천 2개, 전체 Coin 기준 2 Graph=100점, 3 Graph=90점. Stage 6 최대 Graph는 기존 2이므로 3개 결과는 계산식 검사 |
| `--script res://tests/ui_validation.gd` | PASS, exit 0 |
| `--script res://tests/current_fix_validation.gd -- --phase=6` | PASS, exit 0 |
| `--script res://tests/post_play_fix_validation.gd -- --item-resume-only` | PASS, exit 0. Stage 12 미분 후 Player/Hazard 재개·Death/R 회귀 포함 |
| `--editor --quit` | exit 0, parse 오류 없음. 기존 editor settings 권한 ERROR 출력 |
| `git diff --check` | PASS |

테스트는 기존 `stage_layout_validation.gd`의 실제 입력/접촉 및 격리된 save fixture를 재사용한다. Stage 12의 검증된 예시는 첫 Graph `0`, 두 번째 Graph `0.8*(x-10)` 직접 설계, 또는 `0.4x^2-8x+40` 미분, 또는 `0.8` 적분/C=-8이다. 특정 정답을 강제하지 않으며 서로 다른 전략의 실제 풀이 존재를 확인한다.

초기 실행 후 2회 수정/재검증에서 Stage 12 상층 진입 전 착지 확인이 남아 중단·보고했다. 이후 사용자의 계속 작업 요청으로 검증을 재개했다. 배치나 공통 코드는 추가 변경하지 않고 검증 스크립트에 착지 대기를 보완했다. 세 경로의 Clear는 성공했지만 낮은 Coin을 Hazard와 함께 뛰어넘어 3/4였으므로, 위험물이 멀어지는 동안 Coin을 먼저 수집한 뒤 점프하는 실제 입력 순서로 보완했다. 재개 후 2회 검증에서 최종 PASS. 기존 실패는 테스트 입력 순서 문제로 해소됐으며 게임 Physics 버그로 기록하지 않는다.

직접 확인: Stage 6 선반 오른쪽 재진입 점프와 합류 Hazard 여유. Stage 12 아래층 Hazard 통과·상층 진입 착지·높은 Coin 점프·수직 Hazard 대기 공간 및 Item 활용 이점. 인증서 읽기 환경 ERROR는 이번에도 출력되었다. commit/push 하지 않았다.

## 2026-10-04 — Stage 4 / 7 배치 조정과 물리 검증

Stage 4/7만 배치·안내·추천 Graph 수를 조정했다. 다른 Stage와 공통 Physics/Graph Collision/Item/Domain/UI의 기존 변경은 보존했다. 함수 제한과 특정 정답 강제는 추가하지 않았다.

- Stage 4: 양쪽 Coin을 (260,420)/(980,420), 중앙 Coin을 (500,615)/(620,630)/(740,615)에 배치했다. 얕은 36px 높이차 대신 210px 높이차로 하강 후 복귀 경로를 요구한다. Spawn/Ground/Exit/Bounds와 최대·추천 Graph 1개는 유지한다. 위험물은 추가하지 않았다.
- Stage 7: 낮은 Coin을 (370,550)/(870,550), 높은 Coin을 (210,390)/(570,360)/(1070,360)에 배치했다. 중앙 Ground는 X=560~680, top Y=480으로 착지·경로 전환 공간을 제공한다. 도착 Ground top Y=560, 마지막 Coin (1160,535), Exit (1240,530)으로 마지막 수집 후 Clear를 분리했다. 최대 Graph 2개 유지, 추천 1→2.

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless 검증:

| 검사 | 결과 |
| --- | --- |
| `--fixed-fps 60 --script res://tests/stage_curve_layout_validation.gd` | PASS, exit 0. Stage 4/7 로딩·실제 입력·Graph Collision·Coin/Exit 접촉 |
| Stage 4 | 한 Graph, Coin 5/5, Clear, 100점, Death/Reset 없음. 실제 Segment 최대 기울기 0.7562(약 37.1도) |
| Stage 7 | 두 Graph와 중앙 발판, Coin 6/6, Clear, 100점, Death/Reset 없음. 실제 Segment 최대 기울기 0.7920(약 38.4도) |
| 상수+반복 전진 점프 샘플 | Stage 4 `0.24`: 최대 0/5, `-1.8`: 2/5. Stage 7 `-0.3`: 0/6, `-1`: 3/6. 모든 수식/왕복/점프 전략을 배제한 증명은 아님 |
| 점수 | Stage 4 추천 1개. Stage 7 추천 2개: 전체 Coin 기준 2 Graph=100점, 3 Graph=90점. 최대 2개는 유지하므로 3개는 계산식 검사 |
| `--script res://tests/ui_validation.gd` | PASS, exit 0. 공통 Domain/EDIT/PLAY/Death/R·UI 회귀 |
| `--script res://tests/current_fix_validation.gd -- --phase=6` | PASS, exit 0. 기존 Item/변형 Workspace 회귀 |
| `--editor --quit` | exit 0, parse 오류 없음. 인증서 읽기/editor settings 저장 환경 ERROR 출력 |
| `git diff --check` | PASS |

풀이 존재 확인용 예시이며 정답 강제가 아니다. Stage 4는 `0.038*(x-10)^2-1.9`. Stage 7은 `0.08*(x-5)^2-1` Domain [1,9.5], `0.08*(x-15)^2-1` Domain [10.6,20]이다. Domain은 EDIT에서 설정하며, Player 위치/속도와 Coin/Exit 상태는 강제로 변경하지 않는다. 진행도 저장은 기존 테스트 fixture로 격리한다.

초기 검증에서 중앙 발판 옆면에 걸려 진입 점프를 추가했다. 첫 보완 후에는 두 번째 Graph의 끝점이 발판 top보다 높아 막혔으며, 두 번째 보완에서 EDIT Domain 시작점을 발판 top 아래로 옮긴 예시로 연결을 확인했다. Scene이나 공통 Physics 버그로 확정하지 않았다. 우회 검사 종료 시 진행 중 Respawn을 기다리도록 테스트 수명도 보완했다. 2회 보완 후 최종 PASS.

직접 확인: Stage 4 높은 양쪽 Coin 점프와 낮은 중앙에서 Exit 복귀 여유. Stage 7 시작 Graph 진입, 중앙 발판 점프·착지, 두 Graph 끝점이 보행을 막지 않는 연결, 높은 Coin 점프와 마지막 Coin 이후 Exit 순서. 실제 화면·조작감·난이도와 다른 풀이의 우회 여부는 직접 플레이가 필요하다. commit/push 하지 않았다.

## 2026-10-04 — Stage 2 / 5 / 11 MINOR + EDIT Graph Count

- Stage 2: Coin2 Y=436→365, Coin4 Y=336→265. 완만한 경사 학습은 유지하면서 경사 위의 높은 Coin 2개는 점프로 수집하도록 구분했다. 직선 풀이 자체를 막지 않으며, 경사 위 보행만으로 전체 Coin을 수집하는 구조를 완화한다.
- Stage 5: 기존 Static Hazard·Moving Hazard 2개 및 미분 Item 위치·속도·이동 범위를 모두 유지했다. Coin2는 (450,505), Coin3는 첫 대기 발판 근처 (690,480), Coin4는 수평 위험물을 넘는 점프 위치 (880,390)로 이동했다. 첫 발판 X=650~730/top Y=503은 순찰 밖 대기 공간, 높은 발판 X=910~1000/top Y=430은 수평 위험물 위에서 수직 위험물을 관찰할 공간이다.
- Stage 11: 기존 수평/수직 Moving Hazard와 적분 Item을 유지했다. Coin은 (390,505)/(550,445)/(820,320). 첫 발판 X=340~440/top Y=535에서 순찰이 멀어질 때 중앙 Coin으로 진행하고, 후반 발판 X=640~720/top Y=430에서 수직 위험물의 이동을 보고 건너간다.
- 세 Stage의 추천 수·최대 수, Spawn/Exit/Bounds, 공통 Physics/Collision/Item/Domain 및 Score 계산은 변경하지 않았다. Hint는 특정 수식 강제 대신 공간·타이밍 안내로 조정했다.
- 일반 EDIT 우측 기존 `context_status_label`에서 `Graphs 현재 / recommended_graph_count`를 표시한다. 기준 이하는 Mint `#73E0CC`, 초과는 Yellow `#EDC76B`. 전체 Coin 수집 시 Graph 효율 만점 기준을 재사용하며, 최대 추가 가능 수와 구분하는 tooltip을 제공한다. 추가/삭제/Stage 변경의 기존 갱신 흐름과 H 도움말의 부모 영역 숨김을 재사용한다. PLAY의 `R EDIT` 표시는 유지한다. UI_GUIDE의 사용자 기존 규칙을 보존하고 실제 데이터 재사용 설명만 보완했다.

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless 검증:

| 검사 | 결과 |
| --- | --- |
| `--fixed-fps 60 --script res://tests/stage_minor_layout_validation.gd` | PASS, exit 0. 실제 Player 입력·Graph Collision·Coin/Item/Exit 접촉 |
| Stage 2 | Graph 1개, Coin 4/4·Clear·100점·Death/Reset 없음 |
| Stage 5 | Graph 1개, 미분 사용/미사용 각각 Coin 5/5·Clear·100점·Death/Reset 없음. 두 위험물 앞 실제 정지·대기·출발 확인 |
| Stage 11 | Graph 1개, 적분 사용/미사용 각각 Coin 3/3·Clear·100점·Death/Reset 없음. 두 대기 발판과 Coin 수집 타이밍 확인 |
| EDIT Count UI | Stage 8 기준 2에서 0/1/2/3 수·추가/삭제 즉시 갱신·Mint/Yellow 전환. 실제 H 키 숨김/복원. Stage 5 기준 1로 전환. 1280×720/1900×960 Label 폭 검사 PASS |
| `ui_validation.gd` | PASS, exit 0. 공통 UI/Domain/EDIT/PLAY/Death/R 회귀 |
| `current_fix_validation.gd -- --phase=6` | PASS, exit 0. 기존 Item/변형 Workspace 회귀 |
| `post_play_fix_validation.gd -- --item-resume-only` | PASS, exit 0. Stage 5/12 미분 Apply 후 이동·점프·위험물 재개 및 Death/R |
| `--editor --quit` | exit 0, parse 오류 없음. 기존 인증서/editor settings 권한 환경 ERROR 출력 |
| `git diff --check` | PASS |

경로 예시(강제 정답 아님): Stage 2 `0.25x`와 높은 Coin 점프. Stage 5 `0.05x^2`를 실제 접촉 Item/보유함/Apply로 미분하거나 처음부터 `0.1x`. Stage 11 `0.04x`를 적분/C=0으로 변형하거나 처음부터 `0.02x^2`. 테스트는 Player 위치/속도, Coin/Exit 상태를 강제로 설정하지 않고 기존 저장 fixture로 실제 진행도를 보호한다.

초기 테스트는 직접 미분 호출 후 존재하지 않는 Workspace Apply 버튼을 참조했고 Scene이 정리되지 않아 후속 경로에도 영향을 주었다. 2회 보완에서 실제 보유함/Apply 흐름으로 수정한 뒤 전체 경로가 통과했다. 게임 버그로 확정하지 않으며 공통 게임 로직은 변경하지 않았다.

직접 확인: Stage 2 점프 Coin이 초반 학습에 과하지 않은지. Stage 5 첫 대기 위치·수평 위험물 점프와 높은 발판 착지·수직 위험물 통과 여유. Stage 11 중앙 Coin 출발 타이밍과 후반 대기/점프 여유. 일반 EDIT Graph 수의 실제 가독성, 노란색 경고 및 H 도움말 겹침. Headless 통과는 체감 난이도나 실제 렌더 품질을 보증하지 않는다. 다른 Stage 기존 변경을 보존했고 commit/push 하지 않았다.

## 2026-10-04 — Stage 1~13 최종 Regression / Play Validation

**최종 자동 결과 PASS.** 이번 작업은 게임 코드·Scene·Resource를 추가 수정하지 않았다. 기존 작업과 사용자 변경을 보존했다. 새로운 퍼즐/기능은 추가하지 않았으며 commit/push 하지 않았다. 사용자 직접 플레이와 전체 사이클 완료는 별개다.

### 실제 경로 증거

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless. 경로 테스트는 `--fixed-fps 60`으로 실제 Player 입력·Graph Collision·Coin/Item/Exit 접촉을 사용했다. 아래 경로는 모두 Death/Reset 없이 전체 Coin·Clear·100점을 확인했다.

| Stage | Coin | 검증 경로 Graph 수 | 사용자 직접 확인 |
| --- | --- | --- | --- |
| 1 | 4/4 | 1 | 처음 입력·수집·Exit 흐름 이해도 |
| 2 | 4/4 | 1 | 높은 Coin 점프 부담·기본 경사 학습 |
| 3 | 6/6 | 2 | 아래층→오른쪽 상승→위층 왕복의 직관성 |
| 4 | 5/5 | 1 | 양쪽 Coin 점프·중앙 하강 후 Exit 복귀 여유 |
| 5 | 5/5 | 1 | 두 대기 위치·높은 Coin과 Hazard 점프 여유 |
| 6 | 4/4 | 2 | 선반 재진입·합류 Hazard 통과 여유 |
| 7 | 6/6 | 2 | 시작 진입·중앙 착지·Graph 끝점 연결 |
| 8 | 4/4 | 2 | 낮은 통로→상승 전환·두 Hazard 간격 |
| 9 | 5/5 | 1 | 봉우리 경사의 이동 감각·진행 난이도 |
| 10 | 4/4 | 1 | 적분 C 높이 이해·미사용 경로 점프 부담 |
| 11 | 3/3 | 1 | 중앙 Coin 출발 타이밍·후반 대기/점프 여유 |
| 12 | 4/4 | 2 | 낮은 Coin 수집 대기·상층 진입·두 Moving Hazard 여유 |
| 13 | 7/7 | 1 | Domain 시작 연결·중력 전환·천장 점프와 선택 Coin 타이밍 |

Stage 5는 미분 사용/미사용, 10/11은 적분 사용/미사용, 12는 Item 미사용/미분/적분 세 경로 모두 통과했다. Stage 13은 실제 접촉으로 미분·적분·중력 Item을 모두 획득하고 중력 UP 적용/소비/재개·실제 천장 착지·위험물 타이밍을 사용해 전체 Coin을 수집했다. 13의 미분/적분 기능은 다른 공통 회귀에서도 검사했다.

추가 경로 테스트의 예시(정답 강제 아님): 1은 `0`, 9는 `3.8*exp(-((x-10)^2)/12)`, 13은 `0.7-2*exp(-((x+2)^2)/4)`를 EDIT Domain [-3.2,10.5]로 설정하고 G를 획득해 UP으로 전환한다. Player 위치/속도·Coin/Exit 상태는 강제로 바꾸지 않았다. 기존 일반 시스템 테스트 중에는 상태/좌표를 직접 설정하는 검사가 있으며, 이를 실제 풀이 증거와 구분한다. Clear 저장은 기존 isolated fixture를 재사용한다.

### 재실행한 주요 자동 검사

모두 최종 exit 0/PASS. 로그는 `.godot/final-*.log`이며 Git에는 포함하지 않는다.

| 검사 | 이번 확인 범위 |
| --- | --- |
| `stage_layout_validation.gd` | Stage 3/8/10 물리 전체 수집·Clear·적분 선택·2/3 Graph 점수 |
| `stage_pair_layout_validation.gd` | Stage 6/12 전체 수집·미분/적분 선택·Moving/Static Hazard·우회 샘플 |
| `stage_curve_layout_validation.gd` | Stage 4/7 전체 수집·실제 Segment 45도 미만·Domain 전환·우회 샘플 |
| `stage_minor_layout_validation.gd` | Stage 2/5/11 전체 수집·Item 선택·EDIT Count 추가/삭제/색·실제 H 키·Stage 기준 변경·1280/1900 Label 폭 |
| `final_stage_reachability_validation.gd` | Stage 1/9/13 실제 전체 수집·Domain/중력/천장·전 Stage 추천 수와 허용 Graph 수별 점수 |
| `ui_validation.gd` | Stage Select, Domain 표시/Collision 일치, Stage 1~13 EDIT/PLAY/Death/R 공통 UI |
| `current_fix_validation.gd -- --phase=10` | 좌표/입력/선택/적분/변형 Workspace/중력 Overlay/UI/World/Stage 13 통합/기존 Item·Scope |
| `post_play_fix_validation.gd` 전체 | Help·키보드 입력·미분/적분·Preview·Bounds·통합·Pause/Clear·Item 재개·EDIT/BACK Focus·마우스 메뉴 전환 |
| post-play `--graph-index-only`, `--legacy-only` | Graph 순서/이름·삭제 및 Stage 1~12 기존 이동/점프 회귀 |
| `fix_validation.gd` | Parser·미분/적분·4방향 중력·격리된 Progress 저장/최고 기록·Graph geometry·전 Stage 진입/상태 |
| `home_validation.gd` | Home 버튼/Signal/Focus/Theme 및 Stage Select 전환 |
| `world_visual_validation.gd` 기본 phase 8 | 기존 보존 baseline과 Physics/좌표/Script 일치·World visual·실제 Graph 이동/점프·위험물 reset |
| `wedged_jump_validation.gd` | 4방향 중력의 바닥/벽/공중/완만·급경사/골짜기/교차/파동 점프·끼임 구조 |
| `--editor --quit`, `git diff --check` | parse 오류 없음, whitespace 검사 PASS |

전 Stage 추천 수는 최대 수 이내다. 추천 1개: 1/2/4/5/9/10/11. 추천 2개: 3/6/7/8/12/13. 추천 이하는 Coin 전체 수집 시 100점, 초과는 기존 효율 비율로 감점되는 계산을 확인했다. 최대 2개인 Stage에서 3개 사용을 새로 허용하지 않는다. Stage 13 한 Graph 풀이도 기존 점수 정책상 100점으로 인정된다.

### 보완 및 남은 문제

- 수정 파일: `tests/fix_validation.gd`의 empty EDIT 높이 검사는 Graph Count 행 추가 전 200px 상한 때문에 실패했다. 기존 상한에 새 행의 실제 최소 높이와 separation만 반영하고 `Graphs 0 / 2` 표시도 검사하도록 보완했다. 1회 재검증 PASS.
- 추가 파일: `tests/final_stage_reachability_validation.gd` 및 UID. Stage 1/9/13의 부족한 실제 풀이 증거를 보완했다. 첫 Stage 13 예시는 StartGround와 겹친 Graph에 걸렸으며, EDIT에서 Domain을 StartGround 밖으로 분리한 1회 보완으로 PASS. 게임 버그로 확정하거나 Stage 배치를 바꾸지 않았다.
- 최종 검사에서 미해결 게임 assertion/parse 오류는 없다. 인증서 저장소 읽기 실패와 editor settings 저장 권한 환경 ERROR는 이전과 동일하게 남아 있다.
- H 도움말 전환 시 일반 Context/Count 숨김·복원, Map 크기 유지와 UI geometry는 자동 검사했다. 실제 화면 렌더 가독성·글꼴·겹침 판단은 사용자 직접 확인이다.
- 다음 사이클 전 남은 필수 사항은 위 Stage별 사용자 직접 플레이, Stage 2→13 진행 곡선·난이도·우회/재미 판단, 실제 창 크기/전체 화면의 UI 확인과 재현된 문제 처리다. 신규 Stage/다음 기능을 자동 진행하지 않는다. 독립 실행 Build/Export는 이번 범위의 검증으로 취급하지 않는다.

## 2026-10-04 — ESC Navigation / Home 종료 확인 UI

구현 및 자동 검증 완료. 변경: [home.gd](scripts/home.gd), [home.tscn](scenes/home.tscn), [stage_select.gd](scripts/stage_select.gd), 신규 [esc_navigation_validation.gd](tests/esc_navigation_validation.gd) 및 UID, 진행 문서/UI_GUIDE.

- Stage Select의 ESC 오류 원인: 동기 Signal로 호출된 `change_scene_to_file()`이 현재 Scene을 트리에서 즉시 제거한 뒤, 기존 `_input()` 마지막 줄이 `get_viewport().set_input_as_handled()`를 호출해 null을 참조했다. 입력을 먼저 처리 완료하고 Scene을 전환한 뒤 return하도록 최소 수정했다. Card Enter/Space 입력도 행동 호출 전에 처리 완료한다.
- Home ESC는 종료 확인 Overlay를 표시한다. 종료는 빨간색, 계속하기는 기존 Mint PrimaryButton을 사용하며 Home의 패널·노란 Focus 스타일을 재사용한다. 초기 Focus는 계속하기, 방향키/Tab은 두 버튼 안에서 순환한다. Enter/Space와 마우스를 지원한다.
- Dialog가 열린 동안 시작 버튼을 disabled/FOCUS_NONE으로 설정하고 Overlay가 배경 마우스를 차단한다. 시작 Signal의 Scene 전환도 차단한다. 계속하기/ESC로 닫으면 시작 버튼과 Focus를 복원한다. ESC 반복 입력(echo)은 무시한다.
- 기존 문서의 Home “두 시작 버튼” 설명은 현재 Scene의 시작 버튼 하나와 불일치하여 수정했다.

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless 최종 재확인:

| 실행 (`godot --headless --path .` 뒤 옵션) | 결과 |
| --- | --- |
| `--script res://tests/esc_navigation_validation.gd` | PASS, exit 0. 1900×960/1280×720 Dialog rect, Focus 순환, ESC 열기/닫기/echo, 계속하기 Enter/Space/KP Enter/마우스, 배경 입력 차단, Home→Stage Select→ESC Home 왕복 |
| 위 검사에 `-- --quit=enter`, `--quit=space`, `--quit=mouse` 각각 추가 | 각 exit 0. 실제 종료 버튼 처리로 별도 테스트 프로세스 종료; 종료하지 않으면 assertion 실패하는 검사 |
| `--script res://tests/home_validation.gd` | PASS, exit 0. 기존 Signal/Focus/Theme/Stage Select 전환 |
| `--script res://tests/post_play_fix_validation.gd -- --stage-select-focus-only` | PASS, exit 0. Card/PLAY/BACK Focus 및 Enter/Space Stage 진입 회귀 |
| `--script res://tests/ui_validation.gd` | PASS, exit 0. 기존 Stage Select/공통 UI/Domain/EDIT/PLAY/Death/R |
| `--editor --quit` | exit 0, parse 오류 없음 |
| `git diff --check` | PASS |

로그: `.godot/esc-final-*.log` (Git 제외). 미해결 게임 assertion/parse 오류는 없다. 기존 인증서 저장소 읽기 실패 및 editor settings 저장 권한 환경 ERROR는 남아 있다. commit/push 하지 않았다.

사용자 직접 확인: 평소 창 크기/전체 화면에서 Overlay 중앙 배치·배경 명암·한글 가독성·잘림, 종료의 빨간색/계속하기의 Mint 및 노란 Focus 식별, 실제 키보드/마우스 왕복과 종료 경험. Headless rect/입력 PASS는 실제 렌더 품질 확인이 아니다.

## 2026-10-04 — Batch H Human Playtest: Graph 추천 수

실제 시작 값을 Stage 1~13 Resource에서 확인했다. 기존 추천 2개인 Stage 3/6/7/8/12/13만 각각 1로 낮췄다. Stage 1/2/4/5/9/10/11은 기존 1을 유지했다. 현재 추천은 전 Stage 1개다. max_graph_count는 순서대로 1/2/3/1/1/2/2/3/2/1/1/3/3으로 이전 값 그대로다. Coin/Hazard/Spawn/Exit/Bounds/Graph 배치·Physics와 calculate_score 구현은 수정하지 않았고 EDIT Graph Count는 기존 recommended_graph_count를 계속 읽는다.

Godot 4.7.2, Windows headless 최종 결과:

| 검사 | 결과 |
| --- | --- |
| final_stage_reachability_validation.gd | PASS. 전 Stage 추천값과 max 값, 모든 허용 Graph 수의 실제 calculate_score 결과를 확인. Coin 전부 수집 시 Graph 1개=100, 2개=85, 3개=80 (3개 허용 Stage). Stage 1/9/13의 1 Graph 실제 전체 Coin·Clear도 100점 |
| stage_layout_validation.gd | PASS. Stage 3/8 두 Graph 전체 Coin·Clear 각 85점, Stage 10 한 Graph 적분 사용/미사용 각 100점 |
| stage_pair_layout_validation.gd | PASS. Stage 6 및 Stage 12(Item 미사용/미분/적분) 두 Graph 전체 Coin·Clear 각 85점. 우회 샘플 및 2/3 Graph 계산도 PASS |
| stage_curve_layout_validation.gd | PASS. Stage 7 두 Graph 전체 Coin·Clear 85점, Stage 4 한 Graph 100점, 우회/경사 검사 PASS |
| stage_minor_layout_validation.gd | PASS. 기존 2/5/11 경로와 EDIT Graph Count 1개 기준 텍스트·색상/추가/삭제/H/Stage 변경 |
| ui_validation.gd, fix_validation.gd | PASS. Stage 1~13 공통 UI·Progress 및 Stage 13 Graph Count 기준 포함 |
| --editor --quit, git diff --check | PASS, parse/whitespace 오류 없음 |

초기 재실행에서 기존 Stage 경로 테스트가 두 Graph=100점을 기대해 실패했다. 새 1 Graph 권장 기준의 85점(두 Graph), 80점(세 Graph)으로 기존 테스트 기대값을 수정하고, 물리 경로 완료 점수는 데이터의 실제 calculate_score 결과에 대조하도록 바꾼 뒤 모두 재통과했다. 테스트는 새 점수가 잘못됐다고 간주하지 않는다. 인증서 저장소 읽기 오류 메시지는 실행 환경에서 출력됐으나 최종 테스트는 exit 0이다.

직접 확인: Stage 3/6/7/8/12/13의 1 Graph 풀이가 보통 플레이에 충분한지, 2 Graph 전체 수집 85점이라는 효율 평가가 플레이 경험과 맞는지 확인한다. 기존 다중 경로는 유지됐다.

## 2026-10-04 — Current Cycle 전환 (문서만)

사용자 지시로 Stage 1~13 Puzzle & Difficulty Refinement Cycle을 종료하고 CURRENT_GOAL/CURRENT_PLAN을 Stage 14~16 제작 → 필요 시 10~13 소규모 연결 보완 → 콘텐츠 확정 후 Audio → 전체 Regression → 사용자 직접 플레이 → 최종 Polish / Build Readiness로 교체했다. 기존 직접 플레이 미확인 항목은 새 Cycle의 전체 확인 범위로 이관하며 검증 완료로 선언하지 않는다.

현재 Repository는 Stage Scene/Resource와 Main/Progress 기준 13개이며 Stage 14~16은 미구현이다. scripts/scenes/project.godot에서 AudioStream/BGM/SFX 재생 연결은 확인되지 않았고 기존 Kenney UI Sounds의 .ogg 6개는 존재한다. 신규 Stage 역할과 최소 Audio는 계획이며 구현 사실이 아니다. 다음 실행 대상은 Batch A 설계다.

변경은 CURRENT_GOAL.md, CURRENT_PLAN.md, PLAN.md, STATUS.md, AI_WORKLOG.md 다섯 문서뿐이다. 활성 문서 8개의 로컬 링크 113개 경로 검사와 구현 근거 대조, git diff --check PASS. 미해결 문서 검사 오류 없음. Godot 실행·게임 테스트·직접 플레이·청취·Build는 이번 문서 Batch에서 수행하지 않으며 기존 검증 이력을 새 실행으로 취급하지 않는다. commit/push 하지 않는다.

## 2026-10-04 — Batch A Stage 14~16 설계 완료

현재 Stage 10~13 Scene/Resource와 Graph/Domain·미분/적분·중력/Inventory·MovingHazard·Player Collision을 대조해 CURRENT_PLAN에 배치 초안, 경로/대안/우회 후보와 B1~B3 물리 검증 항목을 정리했다. Stage 14는 분리 천장 연결·UP 착지(추천/최대 2/3), 15는 수집 후 변형·Hazard 순서(2/3), 16은 G 2개로 UP→DOWN 복귀 후 마지막 상승(3/4)이다. 모든 수치·추천 수·풀이 가능성은 미구현 초안이며 실제 물리 성공이나 체감 난이도 순서를 확정하지 않았다.

다음 범위는 B1 — Stage 14 구현/물리 검증이다. 수정은 CURRENT_GOAL/CURRENT_PLAN 및 이 완료 기록과 AI_WORKLOG뿐이며 코드·Scene·Resource·테스트 파일은 변경하지 않았다. 로컬 문서 링크 124개·기술 내용 대조와 git diff --check PASS. 미해결 문서 오류 없음. Godot/직접 플레이는 설계 전용 Batch라 미실행이며 commit/push 하지 않는다.

## 2026-10-04 — Batch B1 Stage 14 구현 / 물리 검증 (미완료)

Stage 14 Scene/Resource를 Batch A 좌표로 생성하고 기존 EscapeStage/Entity/공통 UI를 재사용했다. Main·Stage Select·Progress는 14개 등록, 추천/최대 Graph는 2/3이다. Stage 13 Clear의 NEXT는 활성화되고 목록 길이 기준으로 Stage 14가 마지막이다. Stage 14의 실제 Clear 화면은 아직 미검증이다. 중력 Map Overlay의 기존 Stage 13 분기를 14에도 재사용했다. 기존 13개 저장 fixture의 모든 Coin/Score/총 Coin 배열을 보존해 길이 14로 확장하고, 이전 마지막 13의 Cleared 기록이 있으면 14를 해금한다. 기존 Stage 1~13 배치·Player/Graph Physics·점수 계산은 변경하지 않았다. Stage 15/16·Audio 미착수.

### 실제 입력으로 확인한 범위

새 [stage_14_validation.gd](tests/stage_14_validation.gd)는 기존 경로 테스트/save fixture를 재사용한다. Player 위치/속도·Coin/Exit 상태를 조작하지 않는다. 예시 Graph는 정답 강제가 아니다.

- 아래 Graph: `0.2*((x-8.8)+abs(x-8.8))`, EDIT Domain [2,12.4]. 아래 Coin 2개→StaticHazard 점프→오른쪽 경사→선반 위 Coin 복귀→G 발판의 실제 착지·Coin 4개/세 Item 접촉 획득까지 확인.
- 위 Graph: `6.7-1.4*exp(-((x-17.8)^2)/1.5)`, EDIT Domain [15.6,20]. X≈820에서 UP 적용/소비 후 천장 착지, Domain 시작 끝점은 접근 점프로 넘어감. 천장 gap 아래 C6까지 실제 접촉으로 6/7 Coin 확인.
- 최종 경로는 X≈1264.7/Y≈240.1에서 후반 MovingHazardCeiling 통과 점프 이후 Respawn하여 FAIL(exit 1). 초기 실패와 2회 입력 보완 후 중단했다. Stage 배치/수치·추천/최대 수는 초안 그대로이며 추가 자동 경로 수정/재검증은 하지 않았다.
- 쉬운 Clear는 전체 경로 실패 시 종료하는 테스트 순서 때문에 미실행. 전체 Coin·Exit·Stage 14 Clear 점수는 미확인이다. 부분 수집 경로의 점수 검사는 전체 Coin=7 기준으로 기존 `_finish`(전체 수집 전용)와 구분하는 보완도 필요하다.

### 별도 검증 결과

Godot `4.7.2.stable.official.ed1daf0bf`, Windows headless:

| 명령 (`godot --headless --path . --fixed-fps 60` 뒤) | 결과/범위 |
| --- | --- |
| `--script res://tests/stage_14_validation.gd` | 최종 FAIL(exit 1), 후반 Hazard 통과 뒤 Death. 로그 `.godot/b1-route-initial.log`, `b1-route-repair1.log`, `b1-route-repair2.log` |
| 위 명령에 `-- --states-only` | PASS(exit 0). 실제 Item 접촉·미분 Preview/Apply/소비, 실제 StaticHazard 접촉 Death·PLAY Respawn·수식/Coin/Inventory/중력/Hazard 복원, Pause 정지/재개, G 재획득·UP 천장 착지·실제 R 입력 EDIT 복귀·Domain 유지. 미지원 적분은 변화 없이 실패 처리. 13→14 저장 fixture/신규 기록 재로드, 점수 계산 2 Graph=100/3 Graph=90 검사. 실제 Clear 점수 증거와 구분 |
| `--script res://tests/ui_validation.gd`, `fix_validation.gd` | 각각 PASS, 14개 등록 기대값 갱신 및 기존 UI/Progress/시스템 회귀 |
| `--script res://tests/current_fix_validation.gd -- --phase=10` | PASS |
| `--script res://tests/post_play_fix_validation.gd -- --item-resume-only` | PASS |
| 위 명령에 `-- --stage-select-focus-only` | 최초 마지막 Card=13 기대값 실패. 14개 Card의 마지막 index=13으로 해당 기대값만 1회 갱신 후 PASS. Stage 14 Card/PLAY Enter/Space 진입·BACK 탐색 포함 |
| `--script res://tests/final_stage_reachability_validation.gd` | PASS. 기존 1/9/13 실제 전체 Coin·Clear 100점과 기존 추천 수 유지, Stage 13 실제 Clear에서 NEXT 활성화 추가 확인 |
| `--editor --quit` | 초기/최종 exit 0, GDScript parse 오류 없음 |

인증서 저장소 읽기 실패 및 editor settings 저장 권한 환경 ERROR는 기존대로 남는다. 실제 진행도는 fixture로 격리했다. 미해결 항목은 Stage 14 후반 Hazard/C7/Exit 전체 경로·쉬운 Clear·실제 Clear 점수·미분/적분 각각의 전체 경로다. 문서 링크 127개·git diff --check PASS. 새 Scene/Resource/테스트와 UID를 확인했다. B1 완료로 선언하거나 B2로 진행하지 않는다. 사용자 직접 확인은 신규 Stage 경로 가독성·선반/천장 끝점 점프·착지·Hazard 여유·Stage 13 대비 난이도이며 현재 자동 실패를 감안해야 한다. commit/push 없음.

## 2026-10-04 — Stage 15/16 좌우 구조 / Hazard 설계 보완 (문서만)

Stage 14 배치와 B1 미완료/보류 상태를 유지했다. 현재 Hazard/MovingHazard·Stage 시각 부착/Map Preview·attempt 정지/reset 구조를 대조해 Stage 15/16 중앙 중간 높이 Spawn, 실제 음수 X 수집, 좌우 Item/Coin 분기와 중력/Domain 초안을 CURRENT_PLAN에 교체했다. 신규 구현 대상은 Stage 15 Orbit, Stage 16 Orbit 재사용+Blink이며 Pop-up/Path는 보류다. 다음 독립 후보는 HZ1→B2→HZ2→B3이고 B1 잔여 검증은 사용자 재개 요청 후 콘텐츠 확정 전 해소한다.

이번 변경은 CURRENT_PLAN/PLAN/STATUS/AI_WORKLOG 문서뿐이며 CURRENT_GOAL과 게임 코드·Scene·Resource·테스트는 기존 상태를 보존한다. 배치·안전 여유·풀이·난이도는 미구현 초안이다. 활성 문서 8개의 로컬 링크 132개 경로 검사·구현 근거 대조 및 git diff --check PASS. 미해결 문서 검사 오류 없음. Godot·물리·직접 플레이는 미실행, commit/push 없음.

## 2026-10-04 — Batch HZ1 Orbit 구현 / 공통 자동 검증 완료

[orbit_hazard.gd](scripts/orbit_hazard.gd)/[Scene](scenes/orbit_hazard.tscn)은 MovingHazard를 상속해 기존 활성화/reset 그룹과 Hazard Death 접촉을 재사용한다. 중심은 부모 좌표이며 반지름/시작 각도/시계·반시계/주기를 설정한다(기본 65px/90도/시계/6초). Collision은 기존 원형 19px이며 EDIT/Clear 비활성, PLAY 진행, Pause/Item Preview 위상 정지, Death/R 시작 위상 복원이다. Stage 시각에 기존 Entity를 연결하고 게임 화면/실행 없는 Map Preview에 중심선과 실제 swept 안·바깥 경계를 표시한다. 기본 Hazard swept 반경은 84px이고 30×30 Player 반폭을 더한 각 축 99px 바깥에 대기 공간을 확보해야 한다. 표시선 자체는 Collision이 아니다.

단독 [fixture](tests/orbit_hazard_fixture.tscn)/[검증](tests/orbit_hazard_validation.gd)은 실제 Player 입력·Item/Orbit/Exit 접촉과 격리된 Progress를 사용한다. 초기 실행에서 Death 이후 테스트의 이전 attempt 번호 때문에 Exit 이동이 중단됐고, 테스트 번호 갱신 1회 보완 후 PASS. 런타임 수정을 위한 추가 보완은 없었다.

| Godot 4.7.2 headless 명령 (`--path .`, 테스트는 `--fixed-fps 60`) | 결과 |
| --- | --- |
| `--script res://tests/orbit_hazard_validation.gd` | 최종 exit 0. 중심/시작/양방향/주기·실시간 한 주기, EDIT Collision 비활성·PLAY, 실제 접촉 Death/PLAY Respawn, Pause/Resume·실제 Item Preview/Cancel, R reset, 실제 Exit Clear, 궤도/Collision 크기 snapshot과 WorldVisual 검증 |
| `--script res://tests/stage_14_validation.gd -- --states-only` | exit 0. 기존 Static/MovingHazard·정지/reset·저장/상태 회귀. 보류 중 전체 경로는 실행하지 않음 |
| `--script res://tests/final_stage_reachability_validation.gd` | exit 0. 기존 1/9/13 실제 전체 Coin/Clear·중력/MovingHazard 경로 |
| `--script res://tests/fix_validation.gd` | exit 0. 기존 시스템/Death/reset 회귀 |
| `res://tests/orbit_hazard_fixture.tscn --quit-after 3` | exit 0. fixture/새 Orbit Scene 로딩 |
| `--editor --quit` | exit 0, GDScript parse 오류 없음 |

로그는 `.godot/hz1-orbit-initial.log`, `hz1-orbit-repair1.log`, `hz1-hazard-regression.log`, `hz1-reachability.log`, `hz1-fix.log`, `hz1-scene.log`, `hz1-parse-initial.log`, `hz1-parse-final.log`에 있다. user 로그 경로 쓰기·인증서 저장소 읽기·editor settings 저장 권한 환경 ERROR는 남아 있으며 기능 실패와 구분한다. Stage 14 배치·Player/Graph/Editor 코드·CURRENT_GOAL은 보존했고 Stage 15/16/Blink는 미착수다. 사용자 직접 확인은 궤도/몸체 구분·Preview/창 크기 가독성, 방향/속도 예측과 대기·탈출 여유이며 B2의 Stage 15 실제 배치에서 검증해야 한다. 최종 editor parse exit 0(GDScript 오류 없음), 활성 문서 링크 140개·새 파일 경로/공백·git diff --check PASS. Stage 14 Scene/Resource·Player/Graph/Editor·CURRENT_GOAL의 시작/종료 SHA-256 동일. commit/push 없음.

## 2026-10-04 — Batch B2 Stage 15 구현 / 물리 자동 검증 완료

[Stage 15 Scene](stages/stage_15.tscn)/[데이터](stages/stage_15.tres)는 중앙 Spawn (780,390), 원점 (780,560)/50px, X [-15,15]/Y [-2,9], 왼쪽 미분/3 Coin 및 오른쪽 적분/G/Orbit 분기, UP 이후 왼쪽 천장 Exit (240,240)와 총 8 Coin이다. Orbit 중심 (1080,390), 반지름 65/Collision 19px/6초, 기존 Static Hazard (510,550)·추천/최대 Graph 2/3을 사용한다. Main·Stage Select·Progress는 15개 등록, Stage 14 NEXT가 목록상 활성화되고 Stage 15는 마지막 NEXT 숨김이다. 기존 Stage 14 실제 Clear는 보류로 이번에도 실행하지 않았다.

초기 수집 실패에서 왼쪽 Ground 사이 틈 30px가 Player 폭과 같음을 확인해 LeftLow 폭만 180→160px로 보완했다(위치 유지, 틈 40px). 두 번째 보완은 왼쪽 Bridge의 underside에 부딪히지 않는 수직 선행 점프, 오른쪽 진입 전 안전 Ground의 Orbit 위상 대기, 미분 deferred commit 대기와 의도한 Death 입력 검사였다. Stage 1~14 Scene/Resource·Player/Graph Physics의 시작/종료 해시는 동일하며 Orbit/Editor 런타임도 수정하지 않았다.

[stage_15_validation.gd](tests/stage_15_validation.gd)는 격리 Save와 기존 실제 이동/점프 입력을 재사용한다. Player 위치/속도·Coin/Exit 상태를 강제로 바꾸지 않는다. 검증한 예시는 아래 Graph `0.2`, Domain [-11.2,8.6], 위 `6.4648+0.088*x-0.055*x^2`, Domain [-6,6.4]이며 정답 강제가 아니다. 좌측 선반 위→미분→선반 아래 Coin→왼쪽 낮은 발판→Bridge→중앙 복귀를 확인했다. 우측 먼저 적분/G 보유 후 Orbit가 위쪽일 때 하단 우회→중앙→왼쪽 분기 순서도 확인했다. 우측 안전 Ground에서 아래 Graph를 적분/C=0.2로 바꿔 G 접근에 사용하고 UP 착지 후 Orbit 하단 위상에 출발해 위 Graph/선택 Coin/왼쪽 천장 Exit로 이동했다.

| 실제 입력 Clear 결과 | Coin / Graph / 점수 |
| --- | --- |
| 왼쪽 먼저 → 중앙 → 오른쪽 → 변형/UP → 왼쪽 Exit | 8/8 · 2 · 100 |
| 오른쪽 먼저 → 중앙 → 왼쪽 → 중앙 → 오른쪽/UP → Exit | 8/8 · 2 · 100 |
| 같은 왼쪽 시작 경로에 여유 Graph 추가 | 8/8 · 3 · 90 |
| 선택 수집 일부 생략한 쉬운 Clear | 6/8 · 2 · 83 (전체 Coin=8 기준) |

별도 states-only는 미분 가능 초기 위 Graph `6.4648*x+0.044*x^2-0.0183333333333333*x^3`의 실제 Apply/소비→좌측/중앙 복귀, Pause 정지/재개, 실제 Static Hazard 접촉 Death와 PLAY Respawn·Coin/Inventory·수식/Orbit 초기화, R의 EDIT 복귀를 확인했다. 전체 경로 Clear 후 실제 R로 적분 전 수식·DOWN·Orbit 시작 위상 복원을 확인했다. 미분 적용 전체 Clear는 검증하지 않았으며 CLI PASS로 사용자 체감/창 크기 가독성을 보증하지 않는다.

Godot 4.7.2 headless (`--path . --fixed-fps 60`):

- `--script res://tests/stage_15_validation.gd`: 초기 FAIL → 1차 FAIL → 2차 PASS(exit 0). 로그 `.godot/b2-route-initial.log`, `b2-route-repair1.log`, `b2-route-repair2.log`.
- 위 명령에 `-- --states-only`: 초기 FAIL → 두 번째 보완에 포함 후 PASS(exit 0). `.godot/b2-states-initial.log`, `b2-states-repair2.log`.
- 새 검사 내 13/14개 Save fixture의 모든 기존 Coin/Score/총 Coin 및 Cleared 기록을 유지하며 길이 15 확장·기존 마지막 Clear 해금·Stage 15 기록 재로드 PASS. 실제 사용자 Save는 사용하지 않음.
- `orbit_hazard_validation.gd`, `stage_14_validation.gd -- --states-only`, `final_stage_reachability_validation.gd`, `fix_validation.gd`, `ui_validation.gd`, `post_play_fix_validation.gd -- --stage-select-focus-only`: 모두 exit 0. 기존 Orbit/Hazard/1·9·13 실제 Clear와 15번째 Card의 Enter/Space·잠금/Focus 회귀. 로그 `.godot/b2-orbit.log`, `b2-stage14-states.log`, `b2-reachability.log`, `b2-fix.log`, `b2-ui.log`, `b2-focus.log`.
- `res://stages/stage_15.tscn --quit-after 3`, `--editor --quit`: exit 0, GDScript parse 오류 없음. `.godot/b2-scene.log`, `b2-parse-initial.log`, `b2-parse-final.log`.

남은 환경 ERROR는 user 로그 쓰기·인증서 저장소 읽기·editor settings 저장 권한이며 기능 검사와 구분한다. 사용자 직접 확인: Orbit 궤도/몸체의 가독성·창 크기/Map Preview, 위상 예측과 안전 대기/탈출 여유, 왼쪽 40px 틈과 선행 점프의 체감, 좌우 공략 순서·Item 가치·전체 수집 난이도. B1 미완료 보류 유지, Blink/Stage 16/Audio 미착수, commit/push 없음. CURRENT_GOAL/PLAN의 14개 등록·Stage 15 미착수 문장은 이전 시점이며 이번 STATUS/CURRENT_PLAN이 최신 구현 근거다. 활성 문서 링크 145개·새 파일 경로/공백·git diff --check PASS. 기존 Stage 1~14와 Player/Graph 해시 동일.

## 2026-10-04 — Batch HZ2 Blink 구현 / 공통 자동 검증 완료

[blink_hazard.gd](scripts/blink_hazard.gd)/[Scene](scenes/blink_hazard.tscn)은 MovingHazard를 상속해 기존 활성화/reset 그룹과 Hazard Death를 재사용한다. Scene의 부모 좌표 `spawn_points`를 A→B→C 순환하는 한 Area2D/원형 Collision 19px다. 각 지점은 숨김 1.5초→경고 1.0초→활성 1.25초이며 Collision은 활성만 ON이다. 경고는 반투명 면·윤곽·!·남은 시간, 활성 몸체는 기존 공통 Entity로 구분하고 모든 지점의 A/B/C 및 NEXT를 항상 표시한다. Map Preview는 실행 없는 snapshot으로 세 위치/순서를 표시한다.

Collision 변경은 deferred 시점의 최신 상태를 읽고, body_entered와 겹침 검사 모두 PLAY·활성·비Pause·실제 Area2D overlap 조건을 확인한다. 활성 순간의 기존 겹침을 실제 물리 캐시로 검사하며 숨김/경고의 잔여 신호는 Death를 발생시키지 않는다. EDIT 정지/접촉 OFF, PLAY 진행, Pause/Item Preview/Clear 정지, Death/R hidden A/elapsed=0 초기화를 기존 Editor 계약에 연결했다. Manager/Player/Graph Physics 수정 없음.

단독 [fixture](tests/blink_hazard_fixture.tscn)/[검증](tests/blink_hazard_validation.gd)은 격리 Progress와 실제 Player 입력/Item/Exit 접촉을 사용한다. 세 지점의 각 상태 시간을 60fps 기준 90/60/75 ticks(프레임 경계 ±1)로 확인했다. Player가 A에 걸어 들어와 경고 동안 정지해도 안전하고, 활성 순간 실제 Collision으로 Death/PLAY Respawn한다. 활성 도중 진입 접촉도 Death를 확인했다. 비활성 잔여 신호 방어 검사만 신호를 주입하며 Player 위치/속도·Death 결과를 강제로 바꾸지 않는다. 초기 실패는 `_wait_phase` 130tick 한도가 숨김+경고 150tick보다 짧았기 때문이고, 테스트 한도만 225로 1회 보완 후 PASS. 런타임 수정 보완은 없었다.

Godot 4.7.2 headless (`--path .`, 테스트는 `--fixed-fps 60`):

| 명령 | 결과 |
| --- | --- |
| `--script res://tests/blink_hazard_validation.gd` | 최종 exit 0. A/B/C 순환·상태 시간·Collision OFF/ON·정지 경고 안전/기존 겹침 활성 Death·활성 진입·잔여 신호, EDIT/PLAY·Pause/Resume·실제 Item Preview/Cancel·Death/R·실제 Exit Clear·Preview 위치/순서/크기·한 몸체 검증 |
| `--script res://tests/orbit_hazard_validation.gd` | exit 0. 기존 Orbit 전체 공통 회귀 |
| `--script res://tests/stage_15_validation.gd`, 위 명령에 `-- --states-only` | 각각 exit 0. 좌/우 순서 전체 8/8·2 Graph 100, 3 Graph 90, 쉬운 6/8·83 유지; 미분/Death/R/Pause/Save 회귀 |
| `--script res://tests/stage_14_validation.gd -- --states-only` | exit 0. 기존 Static/MovingHazard 상태/Save 회귀. B1 전체 경로는 보류 유지 |
| `--script res://tests/final_stage_reachability_validation.gd`, `fix_validation.gd` | 각각 exit 0. 기존 1/9/13 실제 Clear·기존 시스템 회귀 |
| `res://tests/blink_hazard_fixture.tscn --quit-after 3`, `--editor --quit` | 각각 exit 0. 새 Scene/fixture 로딩·초기/최종 GDScript parse 오류 없음 |

로그: `.godot/hz2-blink-initial.log`, `hz2-blink-repair1.log`, `hz2-orbit.log`, `hz2-stage15.log`, `hz2-stage15-states.log`, `hz2-hazard.log`, `hz2-reachability.log`, `hz2-fix.log`, `hz2-scene.log`, `hz2-parse-initial.log`, `hz2-parse-final.log`. 기존 user 로그 쓰기·인증서 저장소 읽기·editor settings 저장 권한 환경 ERROR는 남으며 기능 실패와 구분한다.

사용자 직접 확인: 경고/활성 식별과 약 1초의 체감, A/B/C/NEXT·Map Preview/창 크기 가독성, UP 이동 중 경고 관측·안전 대기/탈출 여유. Stage 16 배치에서 실제 경로를 추가 검증해야 하며 이번 단독 자동 PASS로 난이도를 확정하지 않는다. Stage 1~15/Orbit 배치·Player/Graph/Editor는 보존했고 Stage 16 미착수, commit/push 없음. 활성 문서 링크 153개·새 파일 경로/공백·git diff --check PASS. Stage 1~15·Orbit·Player/Graph/Editor 시작/종료 SHA-256 동일.

## 2026-10-04 — B3 Stage 16 구현 / 물리 검증 미완료

- **구현:** [Scene](stages/stage_16.tscn)/[Resource](stages/stage_16.tres), Main/Stage Select/Progress 16개 등록, 등록 기대값 테스트와 [Stage 16 실제 입력 검사](tests/stage_16_validation.gd). Spawn (780,375), 좌측 C1/C2/C3·D·G1, 우측 C8/C9·I·G2, 천장 C4~C7·중앙 Exit (780,190), recommended/max=3/4. Ground/Item/Coin/Hazard 수치 모두 CURRENT_PLAN 초안 유지. 플레이어 좌표/속도와 Coin/Exit 상태를 강제하지 않았다.
- **Hazard:** Orbit 중심 (450,350), 반지름 65/6초; Blink A(650,240)→B(940,300)→C(1200,440), 기존 1.5/1/1.25초 그대로. Scene 지정 발판과 Preview A/B/C 순서를 확인했다. Player/Graph/Editor/Hazard 공통 코드와 Stage 1~15 Scene/Resource SHA-256은 작업 전과 동일하다.
- **경로 통과:** 왼쪽 먼저는 Orbit C3 점프/안전 귀환·C1/C2/D/G1·중앙 (780,375) 복귀 뒤 오른쪽 C8/C9/I까지 **5/9 Coin**. 오른쪽 먼저는 C8/C9/I **2/9 Coin**까지 수집. 두 순서 모두 오른쪽→중앙 Spawn 발판 복귀가 실패했다. 실제 위치 약 (780,281.7)로 위 Graph에 지지되며 목표 (780,375)와 다르다.
- **상태/변형 통과:** 별도 states 실행의 G1 UP 실제 천장 착지 (y≈240), 안전 위 발판에서 Blink 다음 주기 대기, A 경고 중 실제 Player 겹침 안전→활성 순간 Death, PLAY Respawn/Coin/중력 DOWN 복원과 Orbit/Blink 초기 위상, Pause 동시 정지 PASS. 변형 후보는 D로 `0.4*x`→상수, I/C=9.3으로 `-0.8`→귀환 경사 적용 및 Item Preview 두 Hazard 정지까지 통과했다. 변형/미사용 전체 Clear와 변형 후 Death 수식 복원은 미검증이다.
- **미완료:** 초기 실행은 Orbit 중앙 복귀 Death, 보완 1은 귀환/위 Graph 교차에서 x≈1005 이동 막힘, 보완 2는 Domain 간격 조정 뒤 위 Graph에 착지하는 중앙 복귀 실패. 초기 실행은 연쇄 실패를 중단했고 이후 fail-fast 검사로 최초 실패에서 종료했다. 마지막 보완의 좌/우·4 Graph·변형·쉬운 독립 사례를 각 1회 실행했으며 추가 수정은 하지 않았다. 쉬운 경로는 UP 이동 중 Orbit 접촉으로 Respawn하여 위 대기 발판 도달 실패. **Clear·9/9 Coin·실제 점수 결과 없음**; 산술상 3/4 Graph 전체 수집 기대 100/93을 검증 결과로 취급하지 않는다. B/C 실제 접촉 안전/탈출/활성, G2 DOWN·중앙 Exit·Clear/R도 남았다. AGENTS 최대 2회 자동 보완 한도에 따라 중단, B3 미완료이며 Batch C/Audio 미착수.
- **재현:** Godot 4.7.2 CLI `--headless --path . --script tests/stage_16_validation.gd` exit 1 (오른쪽 중앙 복귀); 동일 명령 뒤 `-- --states-only` exit 0; `-- --registration-only` 분기는 15→16 Save/Preview 독립 검사다. 마지막 독립 사례는 `.godot/b3-{right,four,calculus,easy}.gd`가 기존 검사 함수를 호출했고 모두 exit 1. 로그 `.godot/b3-{initial,repair1,repair2,states,right,four,calculus,easy}.log`.
- **Save/표시:** 15개 cleared/coins/totals/scores fixture의 기존 배열 원소와 기록 보존, 16 해금/기록 저장·재로드, 분리 Scene Preview A/B/C 순서 PASS. 실사용 `user://stage_progress.cfg`는 테스트에서 변경하지 않았다.
- **회귀 PASS (각 exit 0):** `orbit_hazard_validation.gd`, `blink_hazard_validation.gd`, `stage_15_validation.gd` (좌/우 8/8 Coin·2 Graph 100/3 Graph 90·쉬운 6/8 83) 및 `--states-only`, `current_fix_validation.gd`, `fix_validation.gd`, `ui_validation.gd`, `final_stage_reachability_validation.gd` (Stage 1/9/13), Stage 14 `--states-only`. B1 전체 경로 보류 유지.
- **회귀 실패:** `post_play_fix_validation.gd` exit 1. `load_stage(12)` 뒤 Stage 13을 마지막으로 보고 NEXT 숨김을 요구하는 기존 검사 3개가 실패했다 (536/539줄). Stage Select 16번째 Card/PLAY/키보드 진입 검사에서는 실패 보고 없음. 마지막 Stage 기대값 보완/재실행은 한도 후 진행하지 않았다.
- **로딩/정적 검증:** editor `--import --quit`, Stage 16/Stage Select `--quit-after 3` exit 0, parse/Scene 오류 없음. 기존 환경 제약 `user://logs` 쓰기/root certificate/editor_settings 저장 오류는 기능 실패와 구분한다. 문서 링크·리소스 경로·새 파일 내용/공백 검사·`git diff --check` PASS. commit/push 없음.
- **직접 확인:** 전체 경로 보완 후 좌우 선택의 난이도, Orbit 높은 Coin 접근/탈출 여유, Blink A/B/C·NEXT·1초 경고의 창/Preview 가독성과 기다릴 발판 접근성, UP→DOWN→중앙 귀환 난이도를 사용자 플레이로 확인해야 한다. CLI PASS로 체감을 보증하지 않는다.

## 2026-10-04 — Stage Select Preview Grid 가독성 수정 완료

- 원인: Stage 1~12는 공통 Play Bounds `Rect2(-120,-220,1840,900)`와 제한된 수학 Grid 범위가 다르고, Stage 13~16은 `bounds_use_graph_range=true`다. 전 Stage pixels_per_unit=50; 원점은 1~12 (120,560), 7만 (120,510), 13 (360,570), 14 (120,560), 15/16 (780,560). 1280 렌더의 기존 단위 간격은 1~12 약 6 화면 px, 13~16 약 9.8 화면 px였으며 초기 Stage Grid는 Bounds 일부에만 그려졌다.
- 수정: [stage_map_preview.gd](scripts/stage_map_preview.gd)의 Grid 렌더링만 공통 **16 논리 px 정사각 간격**(1280×720 약 10.8 화면 px)으로 변경했다. 실제 원점에 정렬하면서 Preview Bounds 전체를 채운다. World 좌표상 간격은 Preview 축척에 따라 자동으로 달라지며 좌표 한 단위를 뜻하는 Grid가 아니다. 기존 aspect-preserving 변환·Entity 위치/크기·색/Orbit/Blink snapshot은 유지했다.
- 검증: [전용 검사](tests/stage_preview_grid_validation.gd)로 1280×720의 16개 실제 Card 선택과 렌더, 정사각 간격/Bounds 내부 선/작은 Preview 선 개수 PASS. 실제 표시된 선은 Stage 1~12 20열/10행, 13 25열/10행, 14~16 27열/10행으로 폭이 다른 지도에서도 밀도는 같다. 수정 전후 snapshot 전체 Dictionary(위치/크기/Orbit 궤도 점/Blink A/B/C 순서) 동일. Stage 1~16 이미지 전체와 특히 12/13을 시각 확인해 밀집/부분 Grid 차이가 해소됐고 Orbit/Blink 표시 유지 확인.
- 실행 (Godot 4.7.2): `--script tests/stage_preview_grid_validation.gd` headless PASS; 렌더는 비headless `--resolution 1280x720`와 `-- --render --compare-baseline` PASS (`--baseline`으로 수정 전 snapshot 생성). `ui_validation.gd`, `post_play_fix_validation.gd -- --stage-select-focus-only`, 기존 `_previews()` 단독 검사 모두 exit 0. editor `--import --quit` exit 0/parse 오류 없음. 기존 환경 user 로그/인증서/editor settings 권한 ERROR는 기능 실패와 구분했다.
- 산출물: `.godot/preview-{before,after}-01~16.png`, [전체 Preview 확인 이미지](.godot/preview-after-contact.png), 로그 `.godot/preview-{before,final,stage_preview_grid_validation,ui_validation,existing,focus,parse}.log`. Stage 1~16 Scene/Resource 및 Player/Graph/Editor/Orbit/Blink 해시는 작업 시작과 동일. 문서 링크/새 파일/`git diff --check` PASS. 기존 B3 작업 변경은 보존했으며 B3 물리 검증 재개·commit/push 없음.

## 2026-10-04 — B3 잔여 물리 검증 재개 / 최종 Exit 미완료

- 사용자 추가 최대 2회 보완 허용으로 재개했다. [Stage 16](stages/stage_16.tscn)의 **LeftWait (580,470)→(570,470)**만 실제 배치 변경: 중앙 Hub와 대기 발판 사이 30px 간격을 40px로 넓혀 실제 30px Player의 점프 중 머리 접촉을 피한다. Coin/G/Hazard/Exit·다른 Ground·Stage Resource·Physics는 유지했다.
- [입력 검사](tests/stage_16_validation.gd): 오른쪽 준비 복귀는 높은 마지막 ramp 대신 아래 수집 Graph→x=650에서 지연 점프→왼쪽 대기 Ground→중앙 Hub를 사용한다. UP 천장 출발은 Orbit 아래 위상에 맞춰 대기하고, 중앙 Goal 모서리와 위/귀환 Domain 연결은 기존 점프 입력으로 우회한다. Player 위치/속도·Coin/Exit 상태 강제 조작 없음.
- **최종 자동 결과:** 왼쪽 먼저와 오른쪽 먼저 모두 각 사전 수집 후 중앙 (780,375) 실제 복귀, G1 UP 천장 y≈240, A/B 비활성 지점 통과·B 실제 위치 (941,301), C UP 경로 (1198,446) 통과, G2 UP 수집→DOWN 착지 y≈470, 안전 Ground (1260,470)에서 C 경고/활성을 관측하고 다음 숨김 주기까지 대기 PASS. 두 순서 모두 **9/9 Coin**, attempt serial 유지/Death 없음. 4 Graph 및 D/I Apply 후보도 9/9, 쉬운 후보는 7/9까지 수집했다.
- **남은 실패:** 마지막 ramp의 x≈1027/y≈276에서 왼쪽 점프 후 Goal 위에 착지하지 못하고 중앙 위 Graph x≈780/y≈281.6에 지지됐다. 출발점은 UpperWaitB (1040,210)/100×30 천장 아래여서 상승 여유가 제한되는 구간이다. **Exit Clear 및 3/4 Graph 실제 점수 없음**. 산술 기대 100/93을 실제 결과로 보고하지 않는다. 최초 재개 보완은 아래 복귀 점프의 Hub 모서리 간섭 실패, 두 번째 보완은 중앙 복귀/UP/9 Coin까지 성공 후 마지막 Exit 실패. 추가 보완 한도를 소진하여 중단, B3 미완료 유지. 난이도 튜닝/C/G/Audio 미착수.
- **상태 PASS:** 최종 `--states-only`의 실제 A 경고 겹침 안전→활성 순간 Death, PLAY/Coin/중력 DOWN·두 Hazard 초기화, Pause 정지/재개. 독립 R 사례는 실제 D Apply/음수 X 수집/중앙 복귀 뒤 R 입력으로 EDIT·Coin/Item·원래 수식·Orbit 초기 위상/Blink hidden A/중력 DOWN 복원 PASS. 실제 Clear 후 R은 미검증이다.
- **재현:** Godot 4.7.2 `--headless --path . --fixed-fps 60 --script tests/stage_16_validation.gd` exit 1 (최종 Clear), 위 명령에 `-- --states-only` exit 0. 독립 동일 함수 호출 `.godot/b3-resume-{right,four,calculus,easy}.gd` 각각 exit 1, `.godot/b3-resume-r.gd` exit 0. 로그 `.godot/b3-resume-{round1,round2,states1,states2,right,four,calculus,easy,r}.log`.
- **회귀 PASS:** Orbit/Blink 공통, Stage 15 전체 경로, fix/UI, Stage 1~16 Preview Grid 및 전체 `post_play_fix_validation.gd` 모두 exit 0. 키보드 검사의 마지막 Stage `load_stage(12)`를 `load_stage(15)`로만 바꿔 이전 NEXT 기대값 실패 해소; `--clear-only`도 exit 0. UI 테스트의 상태 주입은 키보드 회귀용이며 Stage 16 물리 Clear 증거가 아니다. parse `--editor --import --quit`, Stage 16 Scene `--quit-after 3` exit 0. 기존 로그/인증서/editor settings 권한 환경 오류는 기능 실패와 구분했다.
- **보존/종료:** Stage 1~15·Player/Graph/Editor/Orbit/Blink 및 완료된 Map Preview Script SHA-256 동일. Stage 16 Scene의 이동은 위 10px만이며 Resource 동일. 문서 링크/`git diff --check` PASS, commit/push 없음. 직접 확인 항목은 최종 연결 보완 후 좌우 준비 왕복·Orbit 점프 여유·Blink 경고와 대기/탈출·두 중력 전환의 체감 난이도이며 자동 통과로 난이도는 확정하지 않는다.

## 2026-10-04 — B3 최종 연결 / 물리 자동 검증 완료

- **최종 배치:** [Stage 16](stages/stage_16.tscn)의 UpperWaitB **(1040,210)→(1040,170)**, 기존 100×30 크기 유지. 마지막 출발점 Player y≈276의 머리에서 천장 underside까지 여유가 36px→76px로 늘어, 왼쪽 점프로 발판 X 범위를 벗어날 때까지 상승이 막히지 않았다. Exit/Coin/Item/G/Hazard와 다른 Ground는 변경하지 않았다. 기존 LeftWait (570,470)는 유지했다.
- **실제 결과:** 좌/우 두 시작 순서 모두 중앙 복귀→G1 UP→Orbit/Blink 통과·대기→G2 DOWN→9/9 Coin→중앙 상단 Goal y≈205/Exit 실제 접촉 Clear PASS (Death 없음/attempt serial 동일). 3 Graph **100점**, 4 Graph **93점**. 미분/적분 적용 3 Graph 9/9 Clear 100점, 미사용 3 Graph 9/9 Clear 100점, 쉬운 3 Graph 7/9 Clear **84점**. Player 위치/속도·Coin/Exit 상태를 강제하지 않았다. 4번째 Graph는 기존 같은 경로에 추가한 효율 점수 대안이다.
- **상태:** 모든 실제 Clear 후 두 Hazard 정지와 R 입력의 EDIT·Coin/Item/중력 DOWN·attempt 시작 수식/Orbit 위상/Blink hidden A 복원 PASS. 별도 실제 A 경고 겹침 안전→활성 Death, PLAY Respawn/reset·Pause/Resume PASS. D/I/C Preview/Apply 경로, 15 기록 보존/16 기록 저장·재로드, Map Preview 순서도 기존 검사 통과.
- **실행:** Godot 4.7.2 `--headless --path . --fixed-fps 60 --script tests/stage_16_validation.gd` exit 0; 동일 명령 `-- --states-only` exit 0. 로그 `.godot/b3-final-route1.log`, `b3-final-states.log`. 이번 재개에서는 **1회 배치 보완으로 전체 PASS**, 추가 수정/재검증 보완 없음.
- **관련 회귀:** Orbit/Blink, Stage 15 전체 경로, fix/UI, Stage 1~16 Preview Grid, 전체 post-play/키보드, Stage 1/9/13 경로 모두 exit 0. editor `--import --quit`와 Stage 16 Scene `--quit-after 3` exit 0/parse 오류 없음. 로그 `.godot/b3-final-*.log`. 기존 user 로그 쓰기/인증서/editor settings 권한 ERROR는 환경 제한이며 기능 실패와 구분했다.
- **종료:** B3 구현/요청 범위의 물리 자동 검증 완료. Stage 1~15·Player/Graph/Editor·Orbit/Blink 동작·완료된 Preview Grid SHA-256 동일, Stage 16 Resource 동일; 이번 Scene diff는 위 Ground Y=210→170 한 곳뿐. 문서 링크/새 파일/`git diff --check` PASS. 난이도/가독성 체감은 C/G 사용자 플레이에서 확인하며 B1 보류·Audio 미착수·commit/push 없음.

## 2026-10-04 — Batch C 연결 점검 / 콘텐츠 자동 검증 기준 확정

실제 변경은 [Stage 12 Resource](stages/stage_12.tres)의 **“최종 혼합 퍼즐”→“경로 합류 퍼즐”** 제목 한 곳이다. Stage 10~16 배치/Hint/추천 수를 추가 완화하지 않았다. [B1 검사](tests/stage_14_validation.gd) 입력/부분 점수 계산을 보완하고 [Cycle 검사](tests/late_stage_cycle_validation.gd)를 추가했다. 현재 코드의 16개 등록과 14~16 완료는 CURRENT_GOAL/PLAN의 초기 14개/미착수 문장보다 최신 사실이며 큰 목표는 유지한다.

| Stage | 추천/최대 | 쉬운 실제 Clear 표본 (Coin·Graph·점수) | 전체 수집 실제 Clear | 경로/설계 역할 |
| --- | --- | --- | --- | --- |
| 10 | 1/1 | 2/4·1·65; 직선 표본 1/4·1·48 | 4/4·1·100 (적분 사용/미사용) | 낮은 통로 수집 후 상승·C 조절 또는 초기 곡선 |
| 11 | 1/1 | 직선 표본 1/3·1·53 | 3/3·1·100 (적분 사용/미사용, 점프 축소 대안도 성공) | 수평/수직 Hazard 각각 안전 발판 대기 |
| 12 | 1/3 | 2/4·1·65 | 4/4·1·100; 2 Graph·D/I/미사용 각 85 | 선반 아래/위 회수·경로 합류와 1 Graph 효율 |
| 13 | 1/3 | 6/7·1·90 | 7/7·1·100 | 음수 X·Domain으로 G 축 확보·UP 연속 천장 |
| 14 | 2/3 | 5/7·2·80 | 7/7·2·100 | 선반 역방향 회수·유한 아래/위 Domain·분리 천장·두 Hazard |
| 15 | 2/3 | 6/8·2·83 | 좌/우 두 순서 8/8·2·100; 3 Graph 90 | 중앙 좌우 준비/복귀·음수 X·Orbit 높은 Coin·변형/C 대안 |
| 16 | 3/4 | 7/9·3·84 | 좌/우 두 순서 9/9·3·100; 4 Graph 93, D/I 적용 100 | 두 G 전환·Orbit/Blink 대기·최종 중앙 상단 귀환 |

**Stage 14:** 최초 기존 입력 재실행은 6/7 뒤 Death로 FAIL. 진단 결과 H가 이미 되돌아오는 x≈1319에 있을 때 x≈1265에서 뛰어 접촉했다. 한 차례 입력 보완으로 점프 출발 x=1230, 오른쪽 천장 착지 뒤 C7 회수→Exit를 확인했다. Scene 변경 없음. 쉬운 분기의 점수는 기존 전체 수집 `_finish(count)` 대신 실제 총 Coin=7로 비교해 80을 확인했다. 기존 D Apply·지원 불가 적분 Cancel·Death/R/Pause·13→16 기록 보존 PASS. 이로써 B1 잔여 완료.

**비교/우회:** Stage 12의 단일 연속 `0.4*((x-10)+abs(x-10))`가 기존 수평+상승 두 Graph의 상단 경로를 연결해 1 Graph 만점 가능함을 확인했다. 추가 검사 초기 실패는 마지막 Graph 끝에서 실제 착지 전에 Clear를 검사한 것과 Stage 11 점프 축소 경로가 예상과 달리 3/3을 모은 것이며, 마지막 자동 보완에서 착지 대기와 기대 분류만 수정해 PASS. Cycle의 보완은 Stage 14 입력 1회+Cycle 검사 1회, 합계 2회다.

각 Stage에 `0`, `0.3*x`와 앞으로 이동/주기적 실제 점프를 600tick 이내 적용했다. 10/11 직선은 부분 Clear 48/53점, 상수는 Death. 12 직선은 Clear 없이 시간 한도 종료, 상수는 2 Coin 뒤 Death; 13은 두 표본 모두 최대 2 Coin 뒤 Death; 14 직선은 Clear 없이 종료/상수 Death; 15/16은 두 표본 모두 Death(16 상수 최대 3 Coin). 이 제한된 표본에서 쉬운 전체 수집 만점 우회는 없었으나 모든 함수/중력/수동 입력 우회 불가능을 뜻하지 않는다. 낮은 점수 Clear는 유지한다.

**역할 판단:** 미분/적분은 강제 열쇠가 아니라 초기 수식 설계의 대안이며 10/11 적분·12 D/I·15/16 변형은 실제 다음 지지 경로를 바꾼다. 14의 D/I 전체 Clear는 별도 실증하지 않았고 D Apply/복원 상태 검사만 있다. Domain은 12에서 필수가 아니며 13~16의 G 축/분리 지지 경로 여유에 의미가 있다. 13→14→15→16은 공간/수집/순서 계획이 늘어 구조상 증가 근거가 있다. 다만 **체감 난이도 엄격 순서는 미확정**: 14의 두 Hazard 타이밍과 15의 공간 계획은 다른 부담이며 14>15로 느낄 가능성도 직접 비교한다. 콘텐츠는 구현/자동 Clear 기준으로 확정하고 사람의 체감 판정은 유보한다.

**실행 PASS:** Godot 4.7.2 `--headless --path . --fixed-fps 60`: `stage_14_validation.gd`, `late_stage_cycle_validation.gd` 및 `-- --bypass-only`, 기존 stage layout/minor/pair(10/11/12 Item 대안), final reachability(13), Stage 15/16 전체·states-only, UI/Stage Select/Progress·Preview Grid·전체 post-play/키보드 모두 exit 0. editor `--import --quit`, Stage 10~16 각각 `--quit-after 3` 모두 exit 0/parse 오류 없음. 로그 `.godot/c-*.log`. 기존 user 로그/인증서/editor settings 권한 ERROR는 환경 제한으로 구분한다.

**직접 플레이:** 10/11 부분 Clear와 전체 Coin 차이/Item 가치, 12의 선반 회수·1 Graph 효율·D/I 대안, 13 G/음수 X, 14 분리 gap/C7 회수 창, 15 두 준비 순서/Orbit 대기, 16 Blink 경고/두 G/마지막 점프를 확인한다. 특히 13→14 증가 폭·14↔15 체감 순서·15→16 부담을 같은 플레이 세션에서 비교하고 재현된 불편만 G에서 튜닝한다. Stage 1~9·모든 Stage Scene/Physics/Orbit/Blink/완료된 Preview Grid SHA-256 동일. 문서 링크·새 파일·`git diff --check` PASS. Audio/다음 Batch 미착수·commit/push 없음.

## 2026-10-04 — Batch D Audio / Audio Settings 설계 완료 (미구현)

- **조사/설계 확인:** Audio 연결/Bus/Autoload는 현재 없으며 Kenney UI Sounds OGG 6개와 CC0 License를 확인했다. 메뉴/Gameplay BGM 2곡·SFX 8종, Kenney click-a/tap-b/switch-a 3개 재사용과 외부 OGG 7개, 승인 이벤트 연결·중복/Scene/Pause/Death/R/Clear 정책을 [CURRENT_PLAN.md](CURRENT_PLAN.md)의 D/E에 확정했다. Kenney 재사용의 최종 청취 적합성은 미확인이다.
- **Settings 설계:** Master/BGM/SFX Bus, 기본 80/50/80·MUTE OFF. Home/Pause 공용 Modal Panel, 즉시 AudioServer 적용, 별도 `user://audio_settings.cfg` 저장, Pause 유지·Focus/ESC 복원. 작은 지속 Audio Node 하나와 고정 Player만 계획하며 기존 Progress 파일/Stage/Physics/Preview는 보존한다.
- **검증 범위:** 현재 코드/Scene 성공 분기·reset 신호·일시정지 상태 및 공식 API 문서와 설계를 대조했다. 문서 링크·`git diff --check` 확인. 설계 문서 3개만 수정해 parse/Scene/게임 회귀는 미실행이며 Audio 기능이 실행되었다는 뜻이 아니다. CURRENT_GOAL/PLAN의 과거 구현 요약은 C 기록처럼 최신 코드/STATUS/CURRENT_PLAN과 구분한다.
- **남은 범위:** 사용자가 정확한 경로의 외부 OGG 7개와 출처/권리를 준비한 뒤 별도 Batch E에서 파일/Bus/Settings/연결 및 실행 검증. 실제 장치의 음량 균형·loop·Death→Respawn·반복 피로는 E/G 청취 필요. 코드/Scene/Resource/Audio 파일 추가·적용·commit/push 없음.

## 2026-10-04 — Batch E Audio / Audio Settings 구현·기능 검증 완료

**Asset 정리:** 사용자 BGM 3개의 Vorbis 태그/디코딩/길이와 MintoDog 원본 게시 페이지의 정확한 파일명·CC0를 확인했다. 메뉴 Cozy Puzzle Stage Select 100 BPM→`assets/audio/bgm/menu_loop.ogg`, Gameplay Magic Puzzle In-Game 1 110 BPM→`gameplay_loop.ogg`. Cozy In-Game 118 BPM은 미사용/미복사. Kenney Interface/Impact ZIP의 CC0 원문을 추출하고 pluck_001/glass_001/open_001/confirmation_004/impactSoft_heavy_000만 Jump/Coin/Respawn/Clear/Death로 보존했다. UI/Item 획득/적용은 기존 click-a/tap-b/switch-a. 새 7개 파일의 원본 SHA-256 일치·기존 UI Sounds와 새 SFX 중복 없음·License 확보를 확인하고 **audio_inbox 전체를 삭제**했다. [Audio README](assets/audio/README.md)·[BGM 출처 기록](assets/audio/licenses/mintodog-SOURCE.txt)·두 Kenney License·해시 JSON에 근거 보존. 음악에 동봉되지 않은 License를 추정하거나 창작하지 않았다.

**구현 확인:** [GameAudio](scripts/game_audio.gd) 작은 지속 Autoload/BGM 1 Player/SFX 8 Player와 [Bus](default_bus_layout.tres) Master/BGM/SFX(80/50/80·MUTE OFF). [공용 Panel](scenes/audio_settings.tscn)/[Script](scripts/audio_settings.gd)를 Home/Pause에서 재사용한다. Slider 0~100/MUTE 즉시 Bus 적용·0 mute·0.25초 debounce·BACK/종료 저장·`user://audio_settings.cfg` 복원. Pause에서 닫아도 paused 유지, 호출 버튼 Focus 복원·ESC 배경 전달 차단. 메뉴↔Gameplay만 음악 교체, 같은 곡/Death/R/Retry/Clear/Pause/Preview에서는 음악 유지. 승인 Jump·Coin/Item 접촉·Item 적용·Death→실제 Respawn·Clear와 UI 확인 handler 연결; 동일 frame/종류 중복 억제·상태 전환 tail/대기 Respawn 정리. Physics/Collision 계산은 Player 승인 Jump 재생 호출 한 줄 외 변경 없음.

**자동/실행 PASS:** Godot 4.7.2 `--headless --path . --log-file .godot/e-audio-final.log --script tests/audio_validation.gd -- --audio-settings=res://.godot/e-audio-settings.cfg`: Home↔Select/Gameplay 음악·Pause/Resume·Home/Pause 실제 키보드/마우스/Modal/Focus·0/100/live gain/MUTE·cfg fallback/clamp/load·Death→Respawn·실제 R·실제 Stage 10 적분 경로 **MUTE 상태 4/4 Coin+Clear 100점**·화면 결과 유지·Clear Retry·8종 사건/중복 검사 PASS. `--restore-only` 별도 프로세스에서 42/0/37·MUTE ON 복원 PASS. 검증 cfg는 `.godot`로 격리하고 실제 Progress 파일 해시 동일. Headless는 출력 품질 증거가 아니다.

관련 `ui_validation`, `home_validation`, `esc_navigation_validation`, `post_play_fix_validation`, `orbit_hazard_validation`, `blink_hazard_validation`, `stage_15_validation`, `stage_16_validation`(전체 및 states-only), `stage_preview_grid_validation` 모두 exit 0. Stage 15 좌/우 전체 수집/2·3 Graph 100/90, Stage 16 좌/우 9/9/3·4 Graph 100/93 유지. Editor import/parse와 Home/Stage Select/Main/Audio Settings 각각 `--quit-after 3` 로딩 exit 0. `audio_validation --render-audio` 창 실행도 exit 0; 1280×720 Home/Pause Panel 실제 PNG를 확인했다(`.godot/e-settings-home.png`, `e-settings-pause.png`). 로그 `.godot/e-*.log`. 문서/Asset 링크와 `git diff --check` 확인.

**보완/제한:** 초기 standalone `--script`의 GameAudio 전역 식별자 compile 문제는 `/root/GameAudio` 접근으로 1차 보완했다. 기존 Pause 3버튼 기대값만 4버튼/Settings 탐색으로 2차 보완하고 관련 검사 PASS. 사전 Asset metadata probe의 지원하지 않는 sampling-rate 조회는 제거해 길이/디코딩을 확인했다. 인증서/editor settings 쓰기 환경 ERROR는 유지된다. **Headless 종료 시 OGG Playback/PacketSequence/Stream 잔여 경고/ERROR도 남는다**(단순 Home verbose에서는 메뉴 BGM의 4 instance/2 resource). 창 렌더 전체 검사에는 종료 잔여 로그가 없었으며 정상 장치/Build 종료 영향은 미확정이다. 기능 PASS와 구분하고 F/H에서 확인한다. 추가 자동 보완은 하지 않았다.

**보존/직접 확인:** 작업 시작 시 사용자 변경 Stage 3/6/7/8/12/13 데이터와 모든 Stage/GraphPlatform/Orbit/Blink/Preview 해시 동일. 소리는 기존 시각 HUD/Item/경고/결과에 추가되며 음소거 물리 Clear도 PASS. 실제 장치의 음악 적합성·loop 경계·BGM/SFX 균형·각 SFX 식별/과도한 반복·Death→Respawn 간격·Clear 길이·Mute/볼륨 및 다른 창 크기의 Focus/가독성은 **사용자 직접 청취/플레이 미완료**다. F 전체 Regression/다음 Batch·commit/push 없음.

## 2026-10-05 — MP5 사용자 GUI 확인 / MP5.1 Carousel·입력 정리

- **USER REPORT:** MP5 실제 두 창 이름 입력/Host/Join, Ready → Fade → Co-op Stage Select, Host 선택 동기화 정상. 실제 조작에서 이전 테스트 종료 메모리 오류 미재현. 자동 추가 창 `--render` Home 교체/cleanup 오류는 미해결 제한이며 해결 완료로 처리하지 않는다.
- **IMPLEMENTED:** Co-op 텍스트 STAGE 1/2 가로 Carousel, 중앙 카드 확대/강조·인접 카드 일부 표시·0.24초 이동/스냅. Host Left/Right, Client 확정 index 애니메이션, Enter/Space 선택 신호만 유지. A/D·echo 무시. ESC는 Host 검증/확정으로 양쪽 Lobby 복귀·Not Ready/선택 초기화, 연결/이름 유지.
- **LOCALHOST PASS:** Godot 4.7.2 별도 비-headless Host/Client 두 프로세스 `online_carousel_validation.gd -- --host/--client --render` 종료 코드 양쪽 0. Host 좌우/Client 동기화·중앙 배치/크기·Client 입력 거부·A/D/echo 무시·Enter/Space·양쪽 ESC·재Ready/Fade·Ping/Host 종료 확인. 초기 배치 오류 자동 보완 1회 후 통과. 새 검사 종료에서 이전 null/freed-screen cleanup 오류 미재현, 기존 검사 자체를 수정하거나 해결 검증한 것은 아님.
- **MP5 REGRESSION PASS:** 기존 `online_coop_entry_validation.gd` localhost 별도 headless pair 양쪽 0, 이름/Ready/Fade·양방향 Ping/Pong·3번째 거부·Client 퇴장/재입장·Host 종료. LAN/인터넷 MP5.1 재검증은 미실행.
- **SP / PARSE PASS:** 신규 메뉴 검사에서 SP A/D 탐색 없음·방향키/Enter/Space 및 실제 main Scene Player A/D 이동 확인. 기존 Home/UI(마우스 포함)/fix 회귀, parse·온라인/Co-op/SP Scene 로딩 PASS. SP Stage Select는 원래 방향키 전용이라 수정 없음. Stage 1~16/Save/Player/Graph/Physics/Item/InputMap과 모든 Scene/Resource는 이번 Batch 변경 없음.
- **환경/직접 확인:** root certificate store/editor settings 쓰기 제한과 기존 SP 테스트 종료 ObjectDB/resource 경고는 남는다. Carousel 가독성/부드러움은 사용자 직접 확인 필요. 실제 Co-op Stage/EDIT 로드·Preview·맵 수 확정은 미구현. MP6는 별도 범위 결정/실행 요청 전 미착수.
