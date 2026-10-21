# R4 에셋 → 지금 맵 그림 대응표

작성 2026-10-20(Claude, 에셋 세션). 사용자 결정: R4 후보(표 1~6) 전부 채택, 캐릭터는 **큐브만**(스킨은 논문 뒤). 이 문서는 T1(사용자 테스트 피드백) 수정이 끝난 뒤 **지금 맵의 그림을 새 에셋으로 바꿀 때** 쓰는 작업표다. 아직 게임 코드에는 아무것도 적용하지 않았다.

> **적용 결과(2026-10-20, R4-12A~D, STATUS 각 절):** 1절 파일 교체·큐브 몸·멀티 모험 땅(월드 1~3)·모험 가시 띠·폭발·퍼즐 전기 막(빨강으로 바꾼 barrier_v)·가시 기둥·톱니(움직이는·궤도·깜빡, 멀티 궤도 포함)·멀티 코인·죽음 연출(모든 모드, 멀티는 가시 하나) 적용. **R4-13A(사용자 고름):** 퍼즐 바닥 가시·멀티 가시 벽 = 가시 C(32 px), 압력판·차단막 조각 = A(같은 크기). **그대로 둔 것:** 퍼즐 레이저·주기 레이저(T1-H), 과녁(이번에 안 넣음). **R4-13B:** 전기 탑 32 px(`ART.tower`·`_tower_cap`이 그림 폭으로 배율 계산). **R4-13C:** 3-1 창(`spear.png` 세로 세트). **R4-13D:** 보스 3종 48 px(`make_boss`가 `boss_kind`로 그림을 고름).

- 근거: 그림 함수 조사(Explore 서브에이전트 Sonnet, 2026-10-20, 읽기만) + 핵심 줄 직접 확인. `file:line`은 2026-10-20 작업 트리 기준이며 T1 수정으로 줄이 밀릴 수 있다 — **함수 이름으로 찾는다**.
- 줄임: `ART` = `scripts/adventure_art.gd`(싱글·멀티 모험 공용 그림 도우미), `SADV` = `scripts/single_adventure_stage.gd`, `ADV` = `scripts/adventure_stage.gd`(멀티 모험), `S13` = `scripts/stage_13_entity_visual.gd`(싱글 퍼즐·튜토리얼 그림), `R4/` = `assets/sprites/r4_candidates/`, `world/` = `assets/sprites/world/`.
- 그림만 바꾼다: 충돌 모양·판정 크기·위치·네트워크 메시지는 그대로(각 표의 "판정" 칸은 참고용).

## 0. 적용 원칙 (먼저 읽기)

1. **같은 이름·같은 비율이면 파일만 바꿔도 된다.** `ART.sprite(picture, width)`(`ART:11`), `S13._pixel(texture, at, width)`(`S13:279`), `coop_exit.gd`·`coop_math_item.gd`의 `draw_texture_rect`는 모두 **표시 폭(또는 칸)을 코드가 정하고** 그림 크기에 맞춰 늘린다. 16 px 그림을 같은 비율의 32 px 그림으로 바꾸면 화면 크기는 그대로, 픽셀만 고와진다(예: 문 16 × 24 → 32 × 48).
2. **PNG 내보내기 충돌 주의.** `tools/export_pixel_icons.gd`는 `icons.json`의 모든 이름을 `world/`에 다시 쓴다. R4 그림으로 `world/<이름>.png`를 덮으면 다음 내보내기 때 16 px 옛 그림으로 되돌아간다. → 적용 때 `tools/pixel_icons/r4_apply.py`(복사 목록 한 곳)를 만들고, `export_pixel_icons.gd`가 그 목록의 이름은 건너뛰게 한다(또는 `make_maps.py`에서 그 이름을 지움). `r4_tiles.py`처럼 R4 스크립트가 `world/`에 바로 쓰는 방식도 된다.
3. **배율.** 정수배가 가장 깨끗하다(모험 카메라 기준 2·3배). 1280 × 720 창은 0.75배라 어차피 정수배가 아니므로, 퍼즐은 지금 표시 크기를 유지하고 캡처로 확인한다(graph-escape-ui 스킬 7절).
4. **프레임 그림.** R4는 프레임을 `<이름>_0.png`, `_1` …로 둔다 → `ART.animated(picture, frames, width, fps)`(`ART:212`)에 그대로 들어간다. 가로 띠(캐릭터·사망)는 잘라서 `_0..` 파일로 쓰거나 `AtlasTexture`로 자른다.
5. **조립 세트**(`R4/sets/`)는 `NinePatchRect` + 여백(README "크기별 조립 세트"). 지금 `ART.patch`(`ART:142`)는 네 변 여백이 같고 `TILE_FIT`이라, 변마다 여백이 다른 세트는 여백 인자를 넓힌 새 도우미가 필요하다(작은 코드 변경).
6. 멀티에서 그림만 바꾸는 것은 네트워크 변경이 아니다(두 PC 불필요). 단 사망 연출처럼 **언제 보여 줄지**가 새로 생기면 Host 신호를 확인한다(5절).

## 1. 바로 교체 가능 (파일만, 또는 숫자 한 줄)

| 지금 요소 | 쓰는 곳(그림 함수) | 지금 그림 | 새 에셋 | 크기 · 기준점 | 조립·적용 방법 |
| --- | --- | --- | --- | --- | --- |
| 싱글 코인 | `S13:52` `_pixel(COIN, 0, 24)` (싱글 퍼즐·튜토리얼), 미리보기 `stage_map_preview.gd`, 홈 `home_graph_art.gd` | `world/coin_single.png` 16 px | `assets/sprites/r4_samples/coin.png` 32 px | 32 × 32, 가운데 | 파일 교체(표시 24 px 그대로) |
| 싱글 출구 문 | `S13:54` `_pixel(DOOR, 0, 40)`, `SADV._add_door`(`SADV:532`, `ART.sprite("door_single", 64)`), `ADV._add_door`(`ADV:1108`) | `world/door_single.png` 16 × 24 | `r4_samples/door.png` 32 × 48 | 2:3 비율 같음, 가운데(모험은 (0, −2)) | 파일 교체. 모험은 64 px 폭 = 정확히 2배 |
| 적분 아이템 | `S13:76`·`S13.item_icon`(인벤토리·작업창 같은 PNG), `coop_math_item.gd:27` `Rect2(-20,-20,40,40)` | `world/item_integral.png` 16 px | `r4_samples/item_integral.png` 32 px | 정사각, 가운데 | 파일 교체. 미분·중력 32 px가 아직 없어 셋이 섞여 보임 → 7절 빈 칸과 같이 |
| 모험 땅·벽 월드 1 (싱글) | `SADV._add_solid`(`SADV:459`) → `ART.dress_solid(.., "w1")`(`ART:25`, `_dress_tiles` `ART:53`) | 이미 `world/tile_w1.png`·`tile_w1_ledge.png` | (적용됨, R4-2) | 64 × 64 나인패치(모서리 16, 가운데 32 반복), 3배 | 그대로 |

## 2. 코드 몇 줄 (같은 함수 안, 그림 만드는 줄만)

| 지금 요소 | 그림 함수 | 지금 | 새 에셋 | 크기 · 기준점 | 바꿀 것 |
| --- | --- | --- | --- | --- | --- |
| 모험 땅·벽 월드 2·3 (싱글) | — | — | — | — | **해당 없음**: 싱글 모험은 월드 1만 있다(`single_adventure_rules.gd` `WORLDS`, 월드 2는 빈 목록). 월드 2·3 타일은 멀티 모험에서 쓴다(아래 줄) |
| 모험 땅·벽 (멀티) | `ADV._add_solid`(`ADV:1312`) → `ART.dress_solid(body, size, color)` theme 없음 | 평면 색 | `tile_w1`, `R4/fill/tile_w2.png`(= `sets/block_metal`)·`tile_w3.png`(= `sets/block_stone`), 얇은 발판 `tile_w2_ledge`·`tile_w3_ledge` → `world/`로 복사 | 64 × 64, 모서리 16·가운데 32, 발판 48 × 10 | theme = `"w%d" % RULES.world_of(스테이지 번호)`(스테이지 1~3 = 월드 1, 4~6 = 2, 7~9 = 3). 어두운 구역 색(조명)은 타일에 `modulate`로 |
| 캐릭터 몸 P1·P2·싱글 | `scripts/pixel_body.gd:17` `make(slot)` (싱글 모험·멀티 퍼즐·멀티 모험 공용), 싱글 퍼즐 `S13:50` `_pixel(PLAYER, (0,-1), 32)`, 홈 `home_graph_art.gd` | `player_single`·`player_p2`(대기), `p1_/p2_` `blink`·`walk_0..1`·`air` 16 px | `R4/characters/cube_p1.png`·`cube_p2.png` 띠 7프레임(0 대기, 1 깜빡, 2~5 걷기, 6 점프) | 16 × 16 프레임, 발은 아래에서 둘째 줄(지금과 같음) → 충돌 그대로. 표시 34 px(`34/16`) | 띠를 잘라 `player_single`·`player_p2`(0), `p?_blink`(1), `p?_walk_0..3`(2~5), `p?_air`(6)로 저장. **걷기가 2 → 4프레임**이라 `pixel_body.gd`의 walk 줄을 4개로(속도 8 → 10~12 fps 권장). 싱글 몸 = P1 청록 그대로 |
| 모험 가시 띠 (싱글·멀티) | `SADV._add_trap`(`SADV:491`), `ADV._add_trap`(`ADV:1061`): `Polygon2D` 이빨 + `ART.outline_teeth` | 다각형(이빨 20 px마다) | `R4/sets/spike_strip.png` 48 × 12(가운데 8 px마다 이빨 하나) | 여백 L·R 16, 가로 TILE·세로 STRETCH, 아래가 바닥 | 이빨 다각형 대신 나인패치 1개(배율 = 띠 높이 / 12). 천장에 매달린 띠는 `flip_v`. 창 자리(3-1) 건너뛰기 로직은 그대로 |
| 퍼즐 바닥 가시 (싱글) | `S13:55-72` 칸마다 `Sprite2D` + `region` | `world/spikes.png` 16 px | `R4/sets/spike_strip.png` 가운데 16 px 구간(또는 지금 그대로) | 높이 = 위험물 높이 | `S13`은 그림 크기를 읽어 계산하므로 32 px 가시로 바꿔도 동작. 결정 필요(지금 퍼즐 가시도 괜찮다면 유지) |
| 멀티 퍼즐 가시 벽 | `coop_hazard.gd:25` `_draw` | `spikes.png`를 `hazard_size.y` 칸으로 반복 | 위와 같음 | | **`Rect2(0, 0, 16.0 * w / tile, 16)`에 16이 박혀 있음** → 그림 크기를 바꾸면 `spikes.get_width()/get_height()`로 바꿔야 함 |
| 퍼즐 공중 위험물 3모양(UI 18) | `S13._draw_barrier`(`S13:169`) → `_draw_electric`(215)·`_draw_laser`(185)·`_draw_spike_column`(199), 스테이지 번호 % 3 | `_draw` 도형 | 전기: `R4/sets/barrier_v_0..1`, 레이저: `R4/hazards/laser_emitter_0..1` + `laser_beam_0..1`, 가시 기둥: `R4/hazards/spike_column.png` 또는 `R4/sets/pillar_v`+이빨 | barrier 16 × 48(여백 위아래 12, 가운데 24 반복), beam 16 × 8 가로 반복(세로는 90° 회전), column 16 × 48(8 px마다 반복) | 그 함수 안에서 도형 대신 `NinePatchRect`/반복 `Sprite2D`. 가로로 긴 위험물은 지금처럼 90° 회전. 깜빡임 타이머(`S13:92`)로 프레임 교대 |
| 움직이는 위험물 · 궤도 위험물 | `S13:74` `_pixel(MOVING, 0, 40)`, 궤도 `stage.gd:42`, 멀티 퍼즐 5 `coop_orbit_hazard`는 **팔각형 `Polygon2D` 그대로**(그림 없음) | `world/moving_hazard.png` 16 px | `R4/hazards/saw_0..3`(32 px 회전 4프레임) 또는 `spiked_ball_0..1`(24 px) | 가운데, 판정 원 반지름 19 | `_pixel` → `AnimatedSprite2D`(프레임 4, 8 fps). 멀티 퍼즐 궤도 위험물은 `S13`을 안 붙여서 새로 그림 붙이는 코드 필요(그림만, Host 판정 그대로) |
| 깜빡 위험물(A/B/C) | `blink_hazard.gd:19` 그림 + `:87` 겹침 표시 (싱글·멀티 공용) | `moving_hazard.png` | `R4/hazards/electric_orb_0..1`(20 px) 또는 톱니 | 가운데 | 그림 줄만. 경고 고리·카운트다운 표시는 그대로 |
| 폭발(폭탄 터짐) | `ADV._show_blast`(`ADV:4589`, `_explode` `ADV:4573`에서 부름) 별 `Polygon2D` | 주황 별 다각형 | `R4/fuse/explosion_0..3` 32 px | 가운데, 반지름 34 → 표시 약 80 px(2.5배) | `ART.animated("explosion", 4, 80, 16)` 한 번 재생 후 지우기(반복 끄기) |
| 멀티 퍼즐 코인 | `coop_coin.gd:20` `_draw` **코드로 그린 픽셀 동전**(주인 색) | 그림 파일 없음 | P1·P2 32 px 코인 **아직 없음**(R4 견본은 싱글 노랑) → 7절 | 가운데, 약 25 px | 그림이 생기면 `_draw`를 `draw_texture_rect`로(지금 `coin_p1/p2.png`는 선택 카드 미리보기만 씀) |

### T1(2026-10-20 사용자 테스트 수정)에서 생긴·바뀐 그림

| 요소 | 그림 함수 | 지금 | 판단 |
| --- | --- | --- | --- |
| 싱글 퍼즐 낙석(3·4) | `scripts/falling_rock.gd` (`HANG_ART`/`FALL_ART`) | 이미 R4 `hazards/falling_rock_0..1`을 `world/`에 복사해 씀 | 적용됨 |
| 싱글 퍼즐 주기 레이저 | `scripts/periodic_laser.gd` `_draw` | 차분한 빛 + 남색 발사기(T1-H, 사용자: 눈부심) | **그대로** — 사용자 피드백으로 방금 정한 모양. 퍼즐 레이저 모양(`S13._draw_laser`)도 같은 이유로 그대로 |
| 1-5 넓이 승강기 구역 문 | `SADV._add_area_door` `ART.sprite("area_door_locked/open", 폭)` | 16 × 32 새 그림(`make_maps.py`) | 그대로(T1 세션 담당 그림) |
| 화살 발사기 | `SADV._add_launcher`·`ADV._add_launcher` 40 × 28 단단한 블록 | `launcher` 그림 40 px | 32 px 발사기로 교체(몸통이 블록 높이와 비슷) |

## 3. 새 그림을 붙이는 곳 (지금은 도형뿐)

| 지금 요소 | 그림 함수 | 지금 | 새 에셋 | 메모 |
| --- | --- | --- | --- | --- |
| 기둥·들보·발판(맵 장식, 얇은 땅) | `_dress_tiles` 얇은 띠(높이 < 40) | 월드 1만 발판 그림 | `R4/sets/girder_h`(월드 2), `platform_wood`(떠 있는 발판), `pillar_v`(세로 기둥) | 월드별 `_ledge`로 쓰려면 높이 10 px 판이 필요(지금 세트는 12 px) → 7절 또는 `_dress_tiles`의 `/ 10.0`을 그림 높이로 |
| 3-1 창 | `ADV._add_spears`(`ADV:369`) `ColorRect` 자루 + `Polygon2D` 머리 | 도형(`world/spear.png`는 안 쓰임) | 없음 → 7절 | |
| 대포 과녁 · 폭탄 과녁 | `SADV._add_target`(`SADV:4817`), `ADV._add_bomb_target`(`ADV:4236`) | 원 `Polygon2D` 두 겹(`target.png` 안 쓰임) | 없음 → 7절 | |
| 6-3 유도 화살 | `ADV` ~4778 `Line2D` + `Polygon2D` | 도형 | `world/arrow.png` 재사용 또는 새 화살 | |
| 보스 3종 | `ADV.make_boss` `ART.animated(<종류별 이름>, 4, r × 3.2)` | (전) 공용 `boss_0..3` 32 px | **R4-13D 적용**: `boss_castle`·`boss_generator`·`boss_gatekeeper` `_0..3` 48 px(`boss_kind`로 고름, 창 너머 보스는 마왕 성) | 옛 `boss_0..3`은 남아 있으나 안 쓰임 |
| 도화선 그래프 | `SADV` ~3128 `Line2D` 폭 4, 갈색 | 선 | `R4/fuse/rope.png`(Line2D `texture`, `texture_mode = TILE`, 폭 12 = 2배) | 점화·연소는 사용자가 나중에 넣을 기능(`docs/r4_new_devices.md` 4절). 그림만 먼저 입혀도 됨 |

## 4. 옮겨 갈 새 에셋이 아직 없는 요소 (7절 빈 칸)

지금 그림을 유지한다. 시간이 남으면 아래 우선순위로 같은 규칙(32 px 기본, 16 px 그림의 2배 비율 유지)으로 그려 채운다.

**2026-10-20 R4-11에서 채움**: `R4/fill/` — 우선 1·2(미분·중력 아이템, 문 4종, 팀 코인 2, 깃발, 레버 2, 상자, 공)와 우선 3(화살, 발사기, 다이얼, 수리, 폭탄 2프레임, 대포 받침·포신, 폭탄 발사대, 분신 버튼·칸 3프레임, 월드 2·3 블록 `tile_w2`·`tile_w3`과 얇은 발판 `tile_w2_ledge`·`tile_w3_ledge`). 파일 이름이 게임 파일과 같아 복사로 적용(README "빈 칸 채우기"). 아래 표의 해당 줄은 "채움"으로 본다.

**2026-10-20 R4-13에서 후보를 그림**(`R4/gaps/`, README "남은 빈 칸 후보", 시트 `gaps_sheet.png`·`boss_sheet.png`·`spikes_choice.png`): 압력판·차단막 A(같은 크기)·B(2배), 전기 탑 32 px, 창, 대포·폭탄 과녁, 보스 3종 48 px, 가시 B·C. 사용자가 고르기 전에는 게임에 넣지 않는다. 아래 "남은 것"은 그 후보의 적용 메모로 읽는다.

남은 것: 압력판·차단막 조각(지금 `ART.patch` 여백 규칙에 맞춘 16 px 그림 — 그대로 두거나 `sets/barrier_v` 결정), ~~전기 탑~~(R4-13B에서 32 px 적용, 코드가 그림 폭을 읽음), 창·과녁·보스.

배율 메모: 모험 카메라는 축소되어 있어 월드 배율이 정수여도 화면 픽셀은 정수배가 아니다(ART 주석). 그래서 32 px 그림을 48 px 폭(레버·다이얼 등)에 써도 지금 16 px(3배)보다 거칠어지지 않는다 — 적용 뒤 캡처로 확인.

| 우선 | 요소 | 지금 파일(16 px 기준) | 새로 그릴 것 | 이유 |
| --- | --- | --- | --- | --- |
| 1 | 미분·중력 아이템 | `item_derivative`, `item_gravity` | 32 px 2개 | 적분만 32 px면 셋이 섞여 보임 |
| 1 | 문 3종 | `door_shared`, `door_portal`, `door_p1`, `door_p2` (16 × 24) | 32 × 48 4개(견본 문과 같은 틀, 색만) | 출구 문 견본과 짝 |
| 1 | 팀 코인 | `coin_p1`, `coin_p2` | 32 px 2개(견본 코인과 같은 모양, 청록·주황) | 멀티 퍼즐 코인 그림 교체 |
| 2 | 깃발 | `flag` | 32 px(또는 깃발 펄럭 2프레임) | 모험 모든 맵 |
| 2 | 레버 켜짐·꺼짐 | `lever_on`, `lever_off` | 32 px 2개 | 모험 장치 핵심 |
| 2 | 상자 · 공 | `box`, `ball` | 32 px 2개 | |
| 2 | 압력판 · 차단막 조각 | `plate_tile`(16 × 8), `gate_tile` | 같은 크기 다듬기 또는 `sets/barrier_v` 사용 결정 | `ART.patch` 여백 규칙 유지 |
| 3 | 화살 · 발사기 | `arrow`, `launcher` | 32 px | |
| 3 | 전기 탑 · 다이얼 · 수리 · 분신 장치 · 대포 · 폭탄 · 발사대 | `tower_*`, `dial`, `repair`, `clone_*`, `cannon_*`, `bomb_*`, `launcher_pad` | 32 px | 수가 많음 |
| 3 | 월드 2·3 얇은 발판 | 없음 | `tile_w2_ledge`·`tile_w3_ledge` 48 × 10 | 월드 2·3 타일 적용 때 필요 |
| 4 | 창 · 과녁 · 보스 | `spear`, `target`, `boss_*` | | 쓰이는 곳이 적음 |

## 5. 플레이어 사망 연출 (R4-9 → 새로 붙임)

지금 모든 모드에서 죽어도 그림 효과가 없다(소리 + 부활 위치로 이동). 멀티 모험은 맞을 때 흰 번쩍(`ADV:831` `_flash_hit`)만 있다.

| 모드 | 죽음 처리 | 붙일 그림 | 메모 |
| --- | --- | --- | --- |
| 싱글 퍼즐·튜토리얼 | `player.gd:266` `die()` → `graph_editor.gd` ~2321 | 퍼즐 위험물 = 가시 → `R4/death/spike_p1.png` | 퍼즐 몸은 `player_single` 32 px라 프레임도 32/16 = 2배 |
| 싱글 모험 | `SADV._die`(`SADV:904`, `_reason` 문자열 있음) | 가시·화살·낙사 = `spike_p1`, 전선 = `shock_p1` | `_reason`으로 고름. 낙사는 그림 없이 |
| 멀티 퍼즐 | `coop_stage.gd` ~1205 Host 판정 → 둘 다 이동 | `spike_p1/p2` | 그림은 각 화면에서 재생, Host 신호에 사망 종류가 없으면 가시 하나로 |
| 멀티 모험 | `ADV._apply_respawns`(`ADV:2004`) | 전선 = `shock_*`, 나머지 = `spike_*` | 공동 죽음 신호에 사망 종류가 들어 있는지 확인 — 없으면 종류 값 1개 추가(네트워크 작음, 두 PC 확인 목록) 또는 한 가지 그림만 |

적용 방법: 몸 그림을 숨기고 같은 자리(가운데 맞춤)에 `AnimatedSprite2D` 1회 재생(감전 32 px 프레임 6, 가시 48 px 프레임 5, 표시 배율은 몸과 같은 34/16), 끝나면 지우고 기존 부활 처리. 부활 지연을 늘리지 않으려면 연출이 부활 위치 이동과 동시에(시체 자리에 남는 효과)여도 된다 — 사용자 결정.

## 6. 지금 맵 교체 대상이 아닌 R4 에셋 (새 기능용)

- `R4/hazards/` 13종 중 2절에 쓴 것(톱니·레이저·가시 기둥·전기 구슬) 외: 떨어지는 돌·불꽃 분사구·가시 공·고드름·독 웅덩이·누르개·튀어나오는 가시·회전 불꽃 막대 → 새 장애물을 넣을 때.
- `R4/graph_hazards/` 9종(R4-7) → 새 그래프 장애물 기능.
- `R4/devices/` 8종(R4-6) → `docs/r4_new_devices.md` 1~3절.
- `R4/fuse/`(R4-8) → 도화선 기능(줄 그림만은 3절에서 먼저 가능).
- `R4/characters/` 큐브 외 5종 → 스킨 고르기(논문 뒤).
- `R4/sets/` 중 `saw_rail`(톱니 레일), `girder_h`·`pillar_v`(장식) → 맵 꾸밀 때.

## 7. 적용 순서 제안 (T1이 끝난 뒤, 메인 세션 지시로)

1. `r4_apply.py` 복사 목록 + `export_pixel_icons.gd` 건너뛰기(0절 2) — 이것부터.
2. 1절(파일 교체) → 싱글 퍼즐·싱글 모험·멀티 캡처 한 번씩.
3. 캐릭터 큐브(`pixel_body.gd` 걷기 4프레임) — 모든 모드에 보이니 캡처로 확인.
4. 2절 땅(월드 2·3, 멀티) → 가시 띠 → 퍼즐 위험물 → 폭발.
5. 5절 사망 연출(멀티는 사망 종류 신호 확인 뒤).
6. 검사: 그림만 바뀌므로 `static_check`·`parse_all` + 바뀐 모드 한 판씩(`godot-test` 스킬), 창 모드 캡처. UI 회귀는 보류 규칙대로.

## 8. T2 사용자 플레이 피드백 A1~A5 (2026-10-20, 후보·원인만 — 적용은 1 개발·검증 D1~D4 뒤)

**사용자 선택(2026-10-20, 메인 경유): A2 받침 = B 흙덩이(`spike_clump_w1..3`), A4 분홍 기둥 = B 가시 덩굴(`thorn_pillar`).** 게임 적용은 1 개발·검증 D1~D4 뒤 메인 지시로.

후보 그림: `assets/sprites/r4_candidates/t2/`, 시트 `t2_sheet.png`(만든 스크립트 `tools/pixel_icons/r4_t2.py`). 사용자가 고를 것은 A2·A4뿐이고, 나머지는 기본안이다.

### A1 모험 가시 띠 "||" — 원인(확인)

- `ART.spike_strip`(`scripts/adventure_art.gd`)은 `spike_strip.png`(48 × 12)를 `NinePatchRect`로 늘린다: 픽셀 = 높이 / 12(40 px 띠 → 3.33), 양 끝 16텍셀, 가운데는 **`AXIS_STRETCH_MODE_TILE_FIT`**.
- `TILE_FIT`은 가운데 길이가 16의 배수가 아니면 16 px 칸(이빨 2개)을 늘이거나 눌러 정수 개로 맞춘다. 가장 가까운 픽셀로 그리므로 열이 빠지거나 겹친다. 예: 120 × 40 띠는 가운데 4텍셀에 16 px 칸 하나를 눌러 넣어 납작한 이빨 두 줄 "||"가 된다(임시 캡처로 재현, 바닥·매달린 띠 모두). 300 px처럼 긴 띠는 덜 보이지만 같은 원인.
- 고칠 방법(적용 때): 가운데를 이빨(8텍셀) 배수로 정한다. 텍셀 폭 `T' = 32 + 8 × round((T − 32) / 8)`(T < 32이면 16, 끝 8)로 하고, `strip.size.x = T'`, `scale.x = 띠 폭 / T'`(남는 폭은 가로 배율로 흡수), 가운데는 `AXIS_STRETCH_MODE_TILE`. 그림 파일은 그대로 둔다. 시트 A1에 지금 / 고친 뒤 비교가 있다.

### A2 공중(매달린) 가시

- 대상: `rect.end.y < 600`인 띠(매달림). 높이는 모두 20 px. 위에 땅이 붙은 것은 멀티 9-3의 2개뿐이고, 나머지 11개는 떠 있다(싱글 1-5·1-6, 멀티 월드 1의 1-3 근처 여러 개, 월드 3).
- 판정 칸 20 px 안에는 받침과 이빨을 함께 넣을 수 없어서(이빨이 너무 작아짐) 받침은 **칸 위, 바깥**에 그린다. 판정·위치는 그대로다.
- 고를 것: **A** 월드 발판 그림(`tile_w1/2/3_ledge`, 이미 있음)을 띠 폭으로 / **B** 울퉁불퉁한 흙덩이(`t2/spike_clump_w1..3`, 48 × 8, 끝 16·가운데 16 반복). A는 땅처럼 또렷하지만 밟을 수 있는 발판으로 보일 수 있다. B는 발판으로 덜 보인다.
- 적용: `ART.spike_strip(…, hanging)`에서 hanging이면 이빨 위에 받침 `NinePatchRect`를 더한다. 월드 = 싱글은 w1, 멀티는 `RULES.world_of`. 이빨 이음새는 A1 규칙을 따른다.

### A3 싱글 퍼즐 스테이지 선택 미리보기(`scripts/stage_map_preview.gd`) — 바꿀 목록

| 미리보기 요소 | 지금 | 게임 그림 | 바꿀 것 |
| --- | --- | --- | --- |
| 땅(terrain) | 단색 사각형 `#c4895a` | 퍼즐 땅(위 선 + 흙) | 같은 색 + 위 2 px 밝은 띠(작은 크기라 타일보다 선 한 줄이 읽힘) |
| 공중 위험물 | 남색 기둥 + 빨간 지그재그(`_draw_barrier`, 한 모양) | 스테이지 % 3: 전기 막 `barrier_red` / 레이저(→A4 새 그림) / 가시 기둥 | 스테이지 번호로 같은 그림을 작게(`_draw_art`로 세로 반복, 1프레임) |
| 세로 가시 벽(바닥에 선 큰 위험물) | 빨간 막대 + 남색 테두리 | 가시 기둥 / 가시 C | 가시 기둥 그림 |
| 바닥 가시 | `spikes.png`(가시 C) 반복 | 같음 + 금속 받침 | 그대로(받침 1 px 선만 더함) |
| 움직이는·궤도·깜빡 위험물 | `saw_0` | 톱니 4프레임 | 그대로 |
| 코인·문·플레이어·아이템 | R4 그림 | 같음 | 그대로 |
| 깜빡 위험물 지점 | 원 테두리 + 글자 | — | 그대로 |

### A4 퍼즐 분홍 기둥 — 대상 스테이지

- 분홍 세로 기둥 = `S13._draw_laser`(T1-H에서 차분하게 바꾼 코드 그림). 모양은 `스테이지 번호 % 3 == 1`.
- 실제로 공중 위험물이 있는 스테이지(임시 조사, 개수 = 공중 위험물 수): **1(7), 4(7), 7(17), 10(4), 13(14), 16(11)**. 참고: 전기 막(% 3 == 0)은 3·6·9·12·15, 가시 기둥(% 3 == 2)은 2·5·8·11·14.
- 고를 것: **A** 픽셀 레이저 문(`t2/laser_gate_0..1`, 16 × 48, 끝 12, 2프레임, 차분한 빛) / **B** 가시 덩굴 기둥(`t2/thorn_pillar`, 새 그림) / **C** 가시 기둥(지금 % 3 == 2와 같은 그림, 모양이 둘로 줄어듦).
- 적용: `_draw_laser` 대신 `_draw_upright_art(그림, span, 12)`(전기 막과 같은 경로). 판정·위치는 그대로다.

### A5 멀티 퍼즐 가시 벽(`scripts/coop_hazard.gd`) — 기본안(고를 필요 없음)

- 지금: `spikes.png`(가시 C) 칸을 길이 방향으로 반복해서, 세로 벽은 "빨간 톱니 벽"으로 보이고 받침 없이 떠 있다.
- 조사(임시): 멀티 퍼즐 1~6의 가시 대부분은 두께 24(일부 15) 세로 벽(90° 회전)이다. 가로(0°·180°)는 2·3·4·5·6에 몇 개(바닥·천장 띠, 900 px짜리 포함), 30 × 30 작은 것이 4·6에 하나씩.
- 기본안: 세로 벽 = 싱글 퍼즐 가시 기둥 그림(`spike_column`, 두께에 맞춰 반복), 땅·천장에 닿는 끝에 금속 받침(`t2/column_socket`, 16 × 8, 기둥보다 조금 넓게). 가로 띠 = 가시 C + 싱글 퍼즐 `_draw_spike_base`와 같은 금속 받침판(코드로 그림). 판정(`hazard_size`·은혜 범위)·Host 판정은 그대로, 네트워크 변경 없음.
- 닿는 끝 찾기: 벽 끝에서 2 px 안에 지형(StaticBody)이 있으면 받침을 그린다(물리 질의 1회, `_ready`). 없으면 받침 없이 그린다.

### T2-D5 반블록 땅 그림 (2026-10-20, 그림만 — 충돌·연결은 1 개발·검증)

- 파일: `assets/sprites/world/half_block_w1.png`·`half_block_w2.png`·`half_block_w3.png`, 각 **48 × 8** px(만든 스크립트 `tools/pixel_icons/r4_halfblock.py`, 미리보기 `r4_candidates/t2_half_block_sheet.png`).
- 월드 테마: w1 풀 + 흙, w2 노랑·남색 줄무늬 윗면 + 리벳 금속, w3 눈 덮인 돌. 윗면(밟는 면)은 1~2행, 테두리 남색 1 px, 네 모서리 둥금.
- 조각: x 0~15 왼끝, 16~31 가운데(반복), 32~47 오른끝. `NinePatchRect`로 `patch_margin_left/right = 16`, 위아래 0, `axis_stretch_horizontal = TILE`, `texture_filter = NEAREST`. 블록 폭이 32 px(텍셀) 미만이면 여백을 폭의 절반으로.
- 크기·기준: 3배(`ART.TILE_SCALE`)로 그리면 높이 24 px(48 px 타일의 반, 충돌 높이와 같음), 옆 땅 타일과 픽셀 크기가 같다. 높이를 다르게 정하면 배율 = 높이 / 8(가로도 같은 배율, 폭 텍셀 = 블록 폭 / 배율). 그림 윗변 = 충돌 윗면(밟는 면), 기준점은 블록 사각형 왼쪽 위(`position = -size * 0.5`, 기존 `_dress_tiles`와 같음).
- 가운데가 16의 배수가 아니면 마지막 칸이 잘린다(무늬만 끊기고 테두리는 그대로).

### T2-D6 밟을 수 있어 보이는 장식 (2026-10-21, 결정 B: 그림만 가볍게)

- 대상: 1 개발·검증 조사(판정 없는 장식 7개). 크기·기준점·판정·위치는 그대로, 윗면 모양만 바꿈.
- PNG(`tools/pixel_icons/r4_d6.py` → `r4_candidates/t2/d6/` → `r4_apply.py`): `cannon_stand`(위 회색 단 → 둥근 축, 어깨 경사), `clone_booth_0..2`(튀어나온 평평한 지붕 → 둥근 지붕), `launcher_pad`(넓은 어깨 → 양끝 경사, 밝은 윗선 뺌), `tower_top`·`tower_on_0..1`(가로대 끝 깎음, 밝은 윗선 뺌). 원본은 `fill/`·`gaps/`에 그대로.
- 코드 그림(`scripts/adventure_stage.gd`): 3-2 창틀 아래 턱 14 px → 6 px + 비스듬한 받침 8 px(전체 높이 같음), 안뜰 띠 `42355a` → `362d4c`. 3-2 대포 레버 받침 2단 판 → 같은 폭·높이(36 × 15)의 낮은 반원.
- 비교 시트: `r4_candidates/t2_d6_sheet.png`.
