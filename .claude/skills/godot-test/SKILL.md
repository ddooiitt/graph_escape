---
name: godot-test
description: Graph Escape(Godot 4.7.2) 자동 검사 실행 규칙 — 정적 검사·전체 parse·기능별 Godot 테스트를 어떤 명령과 옵션으로 돌리는지, Godot을 한 번에 하나만 돌리는 잠금 래퍼, 알려진 실패 목록. Graph Escape에서 테스트·검증·회귀검사·parse 확인을 하거나, ge-qa 서브에이전트에 줄 검사 명령을 고르거나, 검사 결과의 실패가 새것인지 판단할 때 반드시 먼저 읽는다.
---

# Graph Escape 검사 실행

검사 범위 정책(무엇을 얼마나 돌릴지)은 `AGENTS.md` "검증과 종료"가 기준이다. 이 문서는 **어떻게 돌리는지**만 다룬다.

## 실행 규칙

1. **Godot은 이 PC 전체에서 한 번에 하나만.** 항상 `tools/godot_test.ps1`로 돌린다(잠금 파일 `.godot/godot_test.lock` + 콘솔 Godot 프로세스 확인 후 대기). Godot exe를 직접 부르지 않는다. 사이드 세션도 같은 래퍼를 쓴다.
2. ge-qa가 검사 중이면 메인은 Godot을 돌리지 않는다. ge-qa에게는 명령을 순서대로 주고, 실행 전후 `git status --short`를 메인이 비교한다(ge-qa는 수정 금지).
3. 순서: `python tools/check/static_check.py` → `tools/godot_test.ps1 -Test parse_all` → 바뀐 기능의 검사(아래 표). 앞 단계가 실패하면 뒤를 돌리기 전에 고친다.
4. 기본은 headless. 그림 확인이 필요한 변경만 `-Window`와 각 검사의 `--render*` 옵션. UI만 바꾼 변경은 UI 회귀를 돌리지 않는다(사용자 결정, 모든 모드 완료 전까지).
5. 실패는 [known-failures.md](known-failures.md)와 대조한다. 목록에 없으면 새 실패다. 알려진 실패를 고쳤거나 새로 알려진 실패로 남길 때는 그 파일만 고친다(STATUS에는 링크만).
6. 같은 검사 재실행은 흔들림(flaky) 판단이 필요할 때만 1회. 목록에 없는 실패가 재실행에서 PASS면 흔들림으로 known-failures에 추가하고, 다시 실패하면 새 실패다. 수정 2회 뒤에도 남거나 검증·수정이 60분을 넘으면 CLAUDE.md 종단점 규칙대로 "추후 검증 필요"로 넘긴다.

## 래퍼 사용법 (PowerShell, 저장소 루트)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot_test.ps1 -Test <이름> [-UserArgs '--only=x'] [-Window] [-Fps 60] [-TimeoutSec 900] [-Full]
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot_test.ps1 -Online adventure [-Only w1|w3] [-Capture]
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot_test.ps1 -Online puzzle
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot_test.ps1 -Import   # PNG 등 에셋을 바꾼 뒤 한 번(다시 가져오기)
```

- `-Test`는 `parse_all`, `puzzle_difficulty`(→ `tests/puzzle_difficulty_validation.gd`), 또는 `tests/x.gd` 경로.
- `-UserArgs`는 Godot의 `--` 뒤로 넘어간다. 여러 개면 `-UserArgs '--a','--b'`.
- 출력: `RESULT PASS|FAIL|TIMEOUT (exit, 초)`, 로그 경로(`.godot/test-logs/`), 실패·PASS 관련 줄 최대 60줄. 전체는 `-Full` 또는 로그 파일.
- 종료 코드: 0 통과, 1 실패, 2 사용법 오류, 3 잠금 대기 시간 초과(기본 1200초), 124 검사 시간 초과.
- `-Online`은 `tests/run_online_*.ps1`을 `-Headless -TestPort`로 부른다(`-Capture`면 창 모드). localhost 두 인스턴스.
- Godot 경로: `C:\Users\USER\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`(`.exe`가 폴더 이름). 다르면 환경 변수 `GODOT_CONSOLE`.

## 기계 검사

| 검사 | 보는 것 | 시간 |
| --- | --- | --- |
| `python tools/check/static_check.py` | `.tscn/.tres`의 `#` 줄(바로 위 노드 속성을 깸), `ext_resource` 경로 존재, `git diff --check`(staged 포함), untracked `.uid`(원본 있으면 WARN, 원본 없으면 ERROR) | 1초 |
| `-Test parse_all` | `res://`의 `.gd/.tscn/.tres/.gdshader` 전부 load만(실행·인스턴스 없음). 컴파일 실패·load 실패 | 약 5초 |

## 기능별 검사 대응표

바뀐 기능의 줄만 고른다. 공용 함수면 대표 맵 하나 먼저, 나머지는 미검증으로 기록(AGENTS 선택적 회귀검사).

| 바뀐 곳 | 검사 (`-Test` 이름) | 좁히는 옵션 |
| --- | --- | --- |
| 싱글 퍼즐 5·11·13~16 문 벽, 1~4·6~10·12 채움 벽, 스테이지 선택·편집 창 방향키, 옛 저장 확장 | `puzzle_difficulty` | 없음 |
| 싱글 퍼즐 3·8·10 배치·물리 경로 | `stage_layout` | 없음 |
| 싱글 퍼즐 2·5·11 | `stage_minor_layout` | 없음 |
| 싱글 퍼즐 4·7 | `stage_curve_layout` | 없음 |
| 싱글 퍼즐 6·12 | `stage_pair_layout` | 없음 |
| 싱글 퍼즐 10~16 우회 표본 | `late_stage_cycle` | `--bypass-only` |
| 싱글 퍼즐 1·9 경로 | `final_stage_reachability` | 없음 |
| Orbit / Blink 위험물 | `orbit_hazard` / `blink_hazard` | 없음 |
| 스테이지 선택 미리보기 격자 | `stage_preview_grid` | `--compare-baseline`, 그림 `--render` |
| 월드 그림(13 기준값) | `world_visual` | `--phase=N`(1..N 누적, 기본 8), 기준값 다시 저장 `--baseline` |
| 퍼즐 편집·힌트·일시정지·클리어 흐름 | `post_play_fix` | `--hints-only` `--pause-only` `--clear-only` `--edit-shortcuts-only` `--graph-index-only` `--item-resume-only` `--legacy-only` `--stage-select-focus-only` |
| 좌표·입력·스테이지 선택·미적분 창·중력·13 UI | `current_fix` | `--phase=N`(1..N 누적: 1 좌표, 2 입력, 3 선택, 4 통합, 5 미적분, 6 중력, 7 13 UI, 8 월드, 9 13 통합, 10 옛 아이템) |
| ESC 이동·종료 확인 | `esc_navigation` | 없음 |
| 홈 / 튜토리얼 | `home` / `tutorial` | 그림 `--render-home` / `--render-ui` |
| UI 전반(보류 중) | `ui`, `warm_ui`, `fix` | 그림 `--render-ui` / `--render` |
| 오디오 파일·곡 연결 | `audio_assets` | 없음 |
| 오디오 설정·복원 | `audio` | `--restore-only` |
| 그래프에 낀 몸 점프(공용 Player) | `wedged_jump` | `--valley-only` |
| 모험 점프 예측·재생 | `online_prediction_replay` | 없음 |
| 모험 점프 소리 간격(공용 coop_player) | `tests/jump_sound_validation.gd` | 없음 |
| 모험 매달린 가시 위 반블록 땅(배치 검사, 싱글·멀티 두 구역) | `tests/spike_ledge_validation.gd` | 없음 |
| 퍼즐 기둥 양 끝 받침(단단·안전, 싱글 hazard·멀티 coop_hazard 소켓)·스테이지 16 벽 블록 | `tests/safe_caps_validation.gd` | 없음 |
| 미분·적분 아이템 결과·식 정리(`math_derivative`·`math_integration`·`math_simplify`, 수치 동치·NaN 보존·제외 항목 거부) | `tests/math_item_validation.gd` | 없음 |
| 싱글 모험 | `single_adventure` | `--only=kinds\|roles\|carry\|devices\|menu\|calculus\|cannon\|clone` 또는 `--only=world1-2`~`world1-6`, 그림 `--render-ui` |
| 멀티 모험 | `-Online adventure` | `-Only w1`(월드 1 새 부분·깃발), `-Only w3`(월드 3만). 전체는 5~6분 |
| 멀티 퍼즐 | `-Online puzzle` | 없음 |
| 대기실·전송·이름 입력 | `online_lobby`, `online_transport`, `online_name_input` | lobby·transport는 `--host`/`--client` 두 프로세스가 필요(전용 실행기 없음, 바꿀 때만 수동) |
| 퍼즐 위험물 벽 생성 스크립트 | `tools/stage_geometry/` 실행 후 `puzzle_difficulty` | README 참고 |

주의:
- 온라인 검사 둘을 동시에 돌리면 포트가 겹쳐 실패한다(래퍼가 막음).
- 저장된 키 설정이 기본값과 다르면 키 입력 흉내 검사가 실패할 수 있다.
- `--fixed-fps 60`이 필요한 검사는 `-Fps 60`.
