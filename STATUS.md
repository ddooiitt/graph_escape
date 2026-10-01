# Graph Escape — 현재 상태

확인일: **2026-10-01**. 기준 코드: `4384be4` (`Complete UI, domain, item, and navigation fixes`). 문서 정리 시작 시 Git tracked 변경은 없었다. 아래에서 **구현 확인**과 **이번 자동 실행**, **직접 확인 필요**를 구분한다.

## 현재 구현

| 영역 | Repository에서 확인한 상태 | 근거 |
| --- | --- | --- |
| Home | 프로젝트 시작 Scene. 두 시작 버튼이 Stage Select로 연결되며 Home 전용 Theme/그래프 장식 사용 | [home.tscn](scenes/home.tscn), [home.gd](scripts/home.gd), [project.godot](project.godot) |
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
| [3](stages/stage_3.tres) | 다중 그래프 | 추천 2개 |
| [4](stages/stage_4.tres) | 이차함수 | 곡선 경로 안내 |
| [5](stages/stage_5.tres) | 위험물과 미분 | differentiate, MovingHazard, Apply 재개 테스트 통과 |
| [6](stages/stage_6.tres) | 절댓값과 제곱근 | abs/sqrt 추천 |
| [7](stages/stage_7.tres) | 삼각함수의 파동 | Coin1/3/5 Y가 455→375로 조정됨 (`4384be4`, [Scene](stages/stage_7.tscn)). 다른 Coin은 Y=545 |
| [8](stages/stage_8.tres) | 그래프 구간 | Domain을 필요하면 사용하는 전략으로 안내 |
| [9](stages/stage_9.tres) | 지수와 가우시안 | exp 및 봉우리 형태 추천 |
| [10](stages/stage_10.tres) | 적분 | integrate; 0.05x의 적분/C를 가능한 경로로 안내 |
| [11](stages/stage_11.tres) | 적분과 위험물 | integrate; 0.04x의 적분/C와 위험물 고려 안내 |
| [12](stages/stage_12.tres) | 최종 혼합 퍼즐 | differentiate/integrate, Domain 선택 활용. 제목은 최종이지만 실제 마지막 번호는 13 |
| [13](stages/stage_13.tres) | 중력 전환 실험실 | differentiate/integrate/gravity, 음수 X와 천장 출구 |

Stage 8/10/11/12의 전략 안내 변경은 `4384be4`의 `.tres` 변경 및 현재 hint로 확인했다. 함수 사용을 강제하지 않는 정책과 맞추어 작성되어 있다. Stage 7 Coin 조정이 난이도 문제를 해결했는지는 직접 플레이로 판단해야 한다.

## UI 및 최근 수정 근거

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
