# Graph Escape Audio

2026-10-04 Batch E: 실제 사용하는 OGG만 보존한다. 파일 내용은 원본 그대로이며 용도에 맞춰 이름만 변경했다. 모든 SFX는 단발, BGM 두 곡만 loop한다. 기존 UI Pack 소리는 원래 경로를 재사용한다.

| 이벤트 | 프로젝트 파일 | 원본 파일 | 제작자 / 출처 / 라이선스 |
| --- | --- | --- | --- |
| Home / Stage Select | [menu_loop.ogg](bgm/menu_loop.ogg) | cozy_puzzle_stage_select_bpm100.ogg | MintoDog / [원본 게시물](https://opengameart.org/content/cozy-puzzle-stage-select) / CC0 |
| Stage 1~16 | [gameplay_loop.ogg](bgm/gameplay_loop.ogg) | magic_puzzle_in-game_1_bpm110.ogg | MintoDog / [원본 게시물](https://opengameart.org/content/magic-puzzle-in-game-1) / CC0 |
| UI 확인 | [click-a.ogg](../ui/kenney_ui/Sounds/click-a.ogg) | UI Pack 2.0 click-a.ogg | Kenney / 기존 UI Pack / [CC0 원문](../ui/kenney_ui/License.txt) |
| Jump | [jump.ogg](sfx/jump.ogg) | Interface Sounds Audio/pluck_001.ogg | Kenney / [Interface Sounds](https://kenney.nl/assets/interface-sounds) / [CC0 원문](licenses/kenney_interface-sounds-LICENSE.txt) |
| Coin | [coin_pickup.ogg](sfx/coin_pickup.ogg) | Interface Sounds Audio/glass_001.ogg | Kenney / Interface Sounds / 같은 CC0 원문 |
| Item 획득 | [tap-b.ogg](../ui/kenney_ui/Sounds/tap-b.ogg) | UI Pack 2.0 tap-b.ogg | Kenney / 기존 UI Pack / 기존 CC0 원문 |
| Item 적용 | [switch-a.ogg](../ui/kenney_ui/Sounds/switch-a.ogg) | UI Pack 2.0 switch-a.ogg | Kenney / 기존 UI Pack / 기존 CC0 원문 |
| Death | [death.ogg](sfx/death.ogg) | Impact Sounds Audio/impactSoft_heavy_000.ogg | Kenney / [Impact Sounds](https://kenney.nl/assets/impact-sounds) / [CC0 원문](licenses/kenney_impact-sounds-LICENSE.txt) |
| Respawn | [respawn.ogg](sfx/respawn.ogg) | Interface Sounds Audio/open_001.ogg | Kenney / Interface Sounds / 같은 CC0 원문 |
| Clear | [clear.ogg](sfx/clear.ogg) | Interface Sounds Audio/confirmation_004.ogg | Kenney / Interface Sounds / 같은 CC0 원문 |

BGM 파일에 License/README가 첨부되어 있지 않아 태그의 ARTIST/TITLE와 원본 게시 페이지의 동일 파일명·CC0 표기를 대조했다. [확인 기록](licenses/mintodog-SOURCE.txt)은 라이선스 원문을 창작한 것이 아니라 확인 날짜/원본 URL/CC0 링크를 기록한 것이다. Kenney ZIP의 License.txt는 변경 없이 추출했다. CC0는 필수 attribution을 요구하지 않지만 발표/배포 기록에는 MintoDog와 Kenney를 보존한다.

메뉴는 Stage Select 용도와 100 BPM, Gameplay는 110 BPM의 현악/클라리넷/첼레스타 퍼즐 음악을 기준으로 선정했다. Cozy Puzzle In-Game 1 (118 BPM, 130.17초)도 태그/CC0 게시물/디코딩을 확인했으나 미사용이므로 복사하지 않았다. 음악의 실제 적합성·loop 경계·반복 피로는 사용자가 직접 청취한다. 메뉴 76.80초, Gameplay 122.18초; SFX Jump 0.102초, Coin 0.278초, Death 0.505초, Respawn 0.148초, Clear 0.490초다.

선정된 ZIP 소리 5개의 SHA-256은 기존 UI Sounds 6개와 중복되지 않는다. 복사본/원본 일치는 [보존 해시 기록](licenses/asset-hashes.json)으로 확인했으며 필요한 파일/License 확보 후 원본 audio_inbox를 제거한다. ZIP이나 미사용 SFX를 assets에 포함하지 않는다.

## 2026-10-19 오디오 에셋 추가

BGM 6곡을 추가했다. 모두 MintoDog의 CC0 곡이고(기존 2곡과 같은 작곡가), 원본을 그대로 두고 이름만 바꿨다. 출처 확인 기록은 [mintodog-SOURCE.txt](licenses/mintodog-SOURCE.txt), 해시는 [asset-hashes.json](licenses/asset-hashes.json)에 있다. 모든 BGM은 `GameAudio.request_music`에서 loop로 재생한다.

| 쓰는 곳 | 프로젝트 파일 | 원본 파일 | 제작자 / 출처 / 라이선스 |
| --- | --- | --- | --- |
| 튜토리얼(카드·자유 그래프·연습 단계) | [tutorial_loop.ogg](bgm/tutorial_loop.ogg) | cozy_puzzle_in-game_2_bpm90.ogg | MintoDog / [Cozy Puzzle In-Game 2](https://opengameart.org/content/cozy-puzzle-in-game-2) / CC0 |
| 멀티 퍼즐 | [coop_puzzle_loop.ogg](bgm/coop_puzzle_loop.ogg) | cozy_puzzle_in-game_1_bpm118.ogg | MintoDog / [Cozy Puzzle In-Game 1](https://opengameart.org/content/cozy-puzzle-in-game-1) / CC0 |
| 싱글 모험, 멀티 모험 월드 1 | [adventure_w1_loop.ogg](bgm/adventure_w1_loop.ogg) | cozy_puzzle_in-game_3_bpm108.ogg | MintoDog / [Cozy Puzzle In-Game 3](https://opengameart.org/content/cozy-puzzle-in-game-3) / CC0 |
| 멀티 모험 월드 2 | [adventure_w2_loop.ogg](bgm/adventure_w2_loop.ogg) | sci-fi_puzzle_in-game_2_bpm95.ogg | MintoDog / [Sci-fi Puzzle In-Game 2](https://opengameart.org/content/sci-fi-puzzle-in-game-2) / CC0 |
| 멀티 모험 월드 3 | [adventure_w3_loop.ogg](bgm/adventure_w3_loop.ogg) | magic_puzzle_in-game_2_bpm120.ogg | MintoDog / [Magic Puzzle In-Game 2](https://opengameart.org/content/magic-puzzle-in-game-2) / CC0 |
| 보스 구역(3-3·6-3·9-3) | [boss_loop.ogg](bgm/boss_loop.ogg) | hope_orchestral_battle_music_bpm165.ogg | MintoDog / [Hope (Orchestral battle music)](https://opengameart.org/content/hopeorchestral-battle-music) / CC0 |

메뉴(홈·선택 화면·멀티 대기실·멀티 스테이지 선택)는 기존 menu_loop, 싱글 퍼즐은 기존 gameplay_loop 그대로다.

### 직접 생성한 효과음

`sfx/gen/`의 WAV 33개는 모두 **직접 생성(tools/audio/generate_sfx.py)** 이다. 샘플을 쓰지 않고 numpy로 사각파·삼각파·노이즈를 합성했다(8비트 계열, 44.1 kHz 모노 16비트). 소리마다 노이즈 seed가 고정되어 있어 `python tools/audio/generate_sfx.py`를 다시 실행하면 같은 파일이 나온다. 라이선스는 프로젝트 자체 제작물이다. 이름과 음량(dB)은 `scripts/game_audio.gd` SOUNDS에 있다.

| 이벤트 | 파일 | 쓰는 곳 |
| --- | --- | --- |
| ui_move / ui_back | ui_move.wav / ui_back.wav | 키로 메뉴 포커스 이동(GameAudio 공통) / 뒤로·닫기·취소 |
| lever | lever.wav | 레버 |
| plate_press / plate_release | plate_press.wav / plate_release.wav | 압력판 |
| door_open / door_close | door_open.wav / door_close.wav | 차단문 |
| launcher | launcher.wav | 싱글 모험 화살 발사대(화면 근처만) |
| warning | warning.wav | 보스 공격 시작, 보스 분노(2단계), 문지기 공격 예고 |
| bomb / cannon | bomb.wav / cannon.wav | 폭탄 폭발 / 폭탄 발사대·싱글 대포 발사 |
| shield_block | shield_block.wav | 방어막·상자·절연 덮개로 막음 |
| teleport | teleport.wav | 연결 문 이동, 분신과 자리 바꾸기(C) |
| clone_spawn / clone_pop | clone_spawn.wav / clone_pop.wav | 분신 생성 / 분신 사라짐(싱글) |
| flag / zone / ready | flag.wav / zone.wav / ready.wav | 체크포인트 깃발 / 다음 구역 입장 / 탈출구 통과·준비·과녁 맞힘 |
| boss_hit / boss_defeat / hurt | boss_hit.wav / boss_defeat.wav / hurt.wav | 보스 피격 / 보스 격파 / 플레이어가 보스에게 맞음 |
| gravity / derivative / integral | gravity.wav / derivative.wav / integral.wav | 중력 전환 / 미분 적용 / 적분 적용 |
| mate_death | mate_death.wav | 보스전에서 상대가 쓰러짐 |
| edit_open / edit_confirm | edit_open.wav / edit_confirm.wav | 편집점 창 열기 / 그래프 확정 |
| laser / power_on / power_off / repair | laser.wav / power_on.wav / power_off.wav / repair.wav | 3-3 대포 레이저 / 전기 탑 켜짐·6-3 전자기파 / 꺼짐 / 다이얼·수리 적용 |
| join / leave | join.wav / leave.wav | 멀티 상대 접속 / 접속 끊김 |
