# stage_geometry — 퍼즐 위험물 벽 생성 도구

2026-10-19 퍼즐 난이도 작업(세션 b3fb243d)에서 쓴 Python 스크립트를 scratchpad에서 **그대로** 옮겨 둔 것이다(내용 변경 없음, MD5 일치 확인). 게임 실행에는 쓰이지 않는다.

| 파일 | 대상 | 하는 일 |
| --- | --- | --- |
| `gen.py` | 싱글 퍼즐 5·11·13~16 (`stages/stage_N.tscn`) | 좁은 문(위험물 기둥) 벽·발판·코인·아이템·출구를 만들고, 예시 길의 기울기와 "상수 그래프 몇 조각이 필요한지"를 출력 |
| `fill.py` | 싱글 퍼즐 1~4·6~10·12 | 예시 길 둘레를 넉넉히 비운 쉬운 채움 벽(`FillWall*`, `hazard.tscn` 늘림)을 씬 끝에 붙임 |
| `family_gates.py` | 싱글 퍼즐 6·7·9 (R2 2026-10-20) | 함수 꼴(꺾인 선·코사인·가우시안)을 따라가는 문 벽(`GateWall*`). 다시 돌려도 같은 결과(`--write`로 씀). 코인·힌트는 손으로 바꿈 |
| `mpgates.py` | 멀티 퍼즐 1~6 (`scenes/coop_stage_N.tscn`) | 예시 길마다 틈이 있는 정적 가시 기둥(`GateWall*`, `coop_hazard`)을 붙임 |

## 실행

Python 3(표준 라이브러리만). 저장소 루트에서:

```bash
python tools/stage_geometry/gen.py 5        # 보고만 (번호 생략 시 6개 스테이지 전부)
python tools/stage_geometry/fill.py         # 보고만
python tools/stage_geometry/mpgates.py      # 보고만
```

`--write`를 붙이면 씬 파일을 고쳐 쓴다.

## 주의

- 세 스크립트 모두 `ROOT = r"C:\GodotProjects\graph-escape\graph_escape"`가 박혀 있다. 다른 경로에서 쓰려면 이 줄만 바꾼다.
- `gen.py --write`는 스테이지 씬을 **처음부터 다시 쓴다**. Codex Review 뒤 손으로 고친 배치(5 문 위치·13·14 출구 옆 위험물·16 곡선 등)가 스크립트에 모두 들어 있는지는 확인하지 않았다. 먼저 보고만 돌리고, `--write` 뒤에는 `git diff stages/`로 바뀐 줄을 반드시 본다.
- `fill.py`·`mpgates.py`는 다시 돌릴 수 있다(앞서 붙인 `FillWall1`·`GateWall1` 이후를 지우고 새로 붙임). 그 뒤에 손으로 붙인 노드가 있으면 함께 지워진다.
- `.tscn`에 `#` 주석 줄을 넣지 않는다. 바로 위 노드 속성이 깨진다. `tools/check/static_check.py`가 이 줄을 찾는다.
- 쓴 뒤 검사: `tests/puzzle_difficulty_validation.gd`(사용법은 `.claude/skills/godot-test/SKILL.md`).
