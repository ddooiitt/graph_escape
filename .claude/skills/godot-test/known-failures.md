# 알려진 실패 목록

자동 검사의 알려진 실패를 모으는 **유일한** 곳이다. STATUS에는 이 파일 링크만 둔다. 여기 없는 실패는 새 실패로 본다. 고쳤으면 줄을 지우고, 새로 남길 때는 이유·날짜·없앨 시점을 함께 적는다.

| 검사 | 실패 항목 | 이유 | 확인 날짜 | 없앨 시점 |
| --- | --- | --- | --- | --- |
| `-Online adventure`(전체) | 가끔 첫 검사 "Both start at the zone spawn" 실패 후 Client가 따라 실패(5회 중 1회) | 스폰 직후 정확한 좌표를 보는 검사가 물리 틱 수에 민감한 것으로 추정. 오디오 변경과의 관련 **미확정**(HEAD 2회 PASS) | 2026-10-19 | 원인 확인 또는 3회 연속 PASS 확인 시 |
| `single_adventure` | 가끔 F 안내 관련 1건 | 타이밍 흔들림(재실행 2회 PASS) | 2026-10-19 | 같은 항목이 2회 연속 실패하면 새 실패로 보고 조사 |

## 경고(실패 아님)

- 모든 headless 실행 끝의 `WARNING: N ObjectDB instances were leaked at exit` — 기존부터 있음, 종료 코드에 영향 없음.
- PASS라도 `.err`에 `SCRIPT ERROR`가 있으면 그 함수가 중간에 멈춰 뒤 검사가 안 돌았을 수 있다(2026-10-20 `online_lobby` `_screen`이 이 상태로 PASS를 찍고 있었음). 고친 검사는 `.err`의 `SCRIPT ERROR` 수도 본다.
- `static_check`의 untracked `.uid` WARN — 원본 스크립트와 함께 commit하면 사라짐(2026-10-19 기준 6개).
