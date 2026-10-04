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
