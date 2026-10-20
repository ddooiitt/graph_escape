# 알려진 실패 목록

자동 검사의 알려진 실패를 모으는 **유일한** 곳이다. STATUS에는 이 파일 링크만 둔다. 여기 없는 실패는 새 실패로 본다. 고쳤으면 줄을 지우고, 새로 남길 때는 이유·날짜·없앨 시점을 함께 적는다.

| 검사 | 실패 항목 | 이유 | 확인 날짜 | 없앨 시점 |
| --- | --- | --- | --- | --- |
| `-Online adventure`(전체) | 가끔 첫 검사 "Both start at the zone spawn" 실패 후 Client가 따라 실패(5회 중 1회) | 스폰 직후 정확한 좌표를 보는 검사가 물리 틱 수에 민감한 것으로 추정. 오디오 변경과의 관련 **미확정**(HEAD 2회 PASS) | 2026-10-19 | 원인 확인 또는 3회 연속 PASS 확인 시 |
| `-Online adventure -Only w3 -Capture`(창 모드) | "Both through the 8-2 door → 8-3"·"uphill carry is slower" 실패 후 멈춤(Host .err에 `_wire_live` 해제된 무대 SCRIPT ERROR 1) | 창 모드는 고정 FPS가 아니라 타이밍 검사가 흔들림으로 추정, 같은 검사 헤드리스는 PASS | 2026-10-20 | 캡처가 필요할 때 원인 확인 |
| `-Online adventure -Capture`(전체, 창 모드) | 월드 2 스테이지 5 "Both across B and out of the exit: Stage 5 Clear"(Host)·"Both peers reached w22-clear"(Client) 대기 실패 | 창 모드 타이밍 흔들림으로 추정(걷기 흉내 입력). 2026-10-20 R4-13C에서 1회 실패 → 같은 검사 헤드리스 재실행 PASS. 바뀐 것은 3-1 창 그림뿐 | 2026-10-20 | 같은 항목이 헤드리스에서 실패하면 새 실패로 보고 조사 |
| `single_adventure -Window --render-ui`(캡처) | `--only=world1-5` 등 월드 1 경로가 중간에 실패("no unplanned deaths", `_w1_5` 배열 index SCRIPT ERROR) | 캡처의 창 크기 바꾸기가 입력·물리 틱을 빼먹음(R3 교훈과 같음). 같은 경로 헤드리스는 PASS | 2026-10-20 | 캡처를 흐름 끝으로 옮기거나 캡처 때 입력을 다시 누를 때 |
| `single_adventure --only=menu` | 가끔 "Key guide: folded into the K tab after a few seconds" 1건 | 타이밍 흔들림으로 추정(접힘은 시각 기준, 2 프레임 뒤 확인). 2026-10-20 R5-1에서 1회 실패 → 재실행 PASS | 2026-10-20 | 같은 항목이 2회 연속 실패하면 새 실패로 보고 조사 |
| `single_adventure` | 가끔 F 안내 관련 1건 | 타이밍 흔들림(재실행 2회 PASS) | 2026-10-19 | 같은 항목이 2회 연속 실패하면 새 실패로 보고 조사 |

## 경고(실패 아님)

- 모든 headless 실행 끝의 `WARNING: N ObjectDB instances were leaked at exit` — 기존부터 있음, 종료 코드에 영향 없음.
- PASS라도 `.err`에 `SCRIPT ERROR`가 있으면 그 함수가 중간에 멈춰 뒤 검사가 안 돌았을 수 있다(2026-10-20 `online_lobby` `_screen`이 이 상태로 PASS를 찍고 있었음). 고친 검사는 `.err`의 `SCRIPT ERROR` 수도 본다.
- `late_stage_cycle --bypass-only` 끝의 `ERROR: Resumed function '_finish_respawn()' after await, but class instance is gone` 12줄 — PASS·SCRIPT ERROR 0, 검사가 편집기를 지우는 동안 부활 대기 중이던 함수가 깨어나는 종료 시점 줄로 보임. 2026-10-20 R2-5에서 처음 기록(이 검사가 도는 10~16은 바꾸지 않음, 원인 미확인). 실패가 아님.
- 여러 headless 실행 끝의 `ERROR: N resources still in use at exit` — 종료 코드 0·SCRIPT ERROR 0. 2026-10-20 R4-12(그림 적용)에서 ge-qa가 처음 적음(world_visual·single_adventure·온라인 검사). 그림만 바꾼 변경이라 원인으로 보지 않으나 이전부터 있었는지는 미확인. 실패가 아님.
- `static_check`의 untracked `.uid` WARN — 원본 스크립트와 함께 commit하면 사라짐(2026-10-19 기준 6개).
