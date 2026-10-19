# 알려진 실패 목록

자동 검사의 알려진 실패를 모으는 **유일한** 곳이다. STATUS에는 이 파일 링크만 둔다. 여기 없는 실패는 새 실패로 본다. 고쳤으면 줄을 지우고, 새로 남길 때는 이유·날짜·없앨 시점을 함께 적는다.

| 검사 | 실패 항목 | 이유 | 확인 날짜 | 없앨 시점 |
| --- | --- | --- | --- | --- |
| `post_play_fix` | "Pause uses Stage 13 palette", "Selected Card has the Coral edge" (2건) | UI 전면 개편(2026-10-17) 뒤 색·테마 기대값 미갱신 | 2026-10-19 | UI 세션에서 CURRENT_PLAN "UI 수정 목록" 12번 처리 시 |
| `tutorial` | "Named 튜토리얼, in its own yellow" (1건) | 같은 이유(UI 개편 색 기대) | 2026-10-19 | UI 수정 목록 12번 |
| `home` | 테마 기대 실패(항목 이름 미기록) | 같은 이유. HEAD에서도 같음 | 2026-10-19 | UI 수정 목록 12번(그때 항목 이름을 여기 먼저 적을 것) |
| `audio` | 설정 창 관련 9건(예: "설정 열면 전체 음량에 포커스") | S1(2026-10-17) 설정 창을 분류 구조로 바꾼 뒤 기대값 미갱신. HEAD에서도 같음 | 2026-10-19 | UI 수정 목록 12번 또는 설정 재설계 작업 |
| `online_lobby` | "Lobby hidden before Host/Join" | UI 개편 뒤 대기실이 처음부터 보임 | 2026-10-18 | UI 수정 목록 12·13번 |
| `-Online adventure`(전체) | 가끔 첫 검사 "Both start at the zone spawn" 실패 후 Client가 따라 실패(5회 중 1회) | 스폰 직후 정확한 좌표를 보는 검사가 물리 틱 수에 민감한 것으로 추정. 오디오 변경과의 관련 **미확정**(HEAD 2회 PASS) | 2026-10-19 | 원인 확인 또는 3회 연속 PASS 확인 시 |
| `single_adventure` | 가끔 F 안내 관련 1건 | 타이밍 흔들림(재실행 2회 PASS) | 2026-10-19 | 같은 항목이 2회 연속 실패하면 새 실패로 보고 조사 |

## 경고(실패 아님)

- 모든 headless 실행 끝의 `WARNING: N ObjectDB instances were leaked at exit` — 기존부터 있음, 종료 코드에 영향 없음.
- `static_check`의 untracked `.uid` WARN — 원본 스크립트와 함께 commit하면 사라짐(2026-10-19 기준 6개).
