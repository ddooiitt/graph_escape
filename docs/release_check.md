# 출시·시연 전 점검 (R5-5, 2026-10-20 Claude)

빌드: `build/r5/GraphEscape.exe`(R5-4, 개발 폴더 제외, 헤드리스 실행 확인). 배포·시연 때는 같은 폴더에 [THIRD_PARTY_NOTICES.txt](../THIRD_PARTY_NOTICES.txt)를 함께 둔다.

## 1. 저장 파일

모두 `%APPDATA%\Godot\app_userdata\GraphEscape\`(project.godot `config/name`). 편집기 실행과 빌드 실행이 **같은 폴더를 쓴다** — 개발 중 저장이 시연 PC 빌드에 섞이지 않게, 시연 PC에서는 아래 파일을 지우고 시작하면 "처음 하는 사람" 상태가 된다.

| 파일 | 내용 | 만드는 곳 |
| --- | --- | --- |
| `stage_progress.cfg` | 싱글 퍼즐 클리어·코인·별 | `scripts/stage_progress.gd` (손상 파일은 `.broken-<시각>`으로 보관, R5-1) |
| `puzzle_progress.cfg` | 멀티 퍼즐 해금(Host 파일 기준) | `scripts/puzzle_progress.gd` |
| `single_adventure_progress.cfg` | 싱글 모험 클리어·마지막 스테이지 | 싱글 모험 |
| `adventure_progress.cfg` | 멀티 모험 해금(Host 파일 기준) | `scripts/adventure_progress.gd` |
| `tutorial_progress.cfg` | 튜토리얼 단계 클리어 | 튜토리얼 |
| `key_settings.cfg` | 키 설정·창 크기·흔들림 | `scripts/key_bindings.gd` |
| `audio_settings.cfg` | 음량 | `scripts/audio_settings.gd` |

- 키 설정이 기본값과 다르면 자동 키 입력 검사가 실패할 수 있다(godot-test 스킬). 시연 PC는 기본값 권장.
- 멀티 해금은 **Host PC의 파일**이 정한다(Client 파일은 안 봄). 시연 때 Host가 될 PC의 진행을 맞춰 둔다.

## 2. 라이선스

| 대상 | 라이선스 | 기록 |
| --- | --- | --- |
| Godot Engine 4.7.2와 엔진 속 서드파티 | MIT 등(엔진이 직접 낸 문구) | `THIRD_PARTY_NOTICES.txt` 아래쪽(`Engine.get_license_text()`·`get_copyright_info()`·`get_license_info()`로 뽑음) |
| Kenney UI·소리·배경·월드 팩, Kenney Future 글꼴 | CC0 | 각 폴더의 License.txt, `assets/audio/licenses/` |
| Pretendard 1.3.9 Bold 글꼴(기본 글꼴, 2026-10-21) | SIL OFL 1.1 | `assets/fonts/Pretendard-OFL.txt`, `THIRD_PARTY_NOTICES.txt`에 전문 |
| 음악 8곡(MintoDog) | CC0 | `assets/audio/README.md`, `assets/audio/licenses/mintodog-SOURCE.txt` |
| 효과음 33개(`sfx/gen/`) | 직접 생성 | `tools/audio/generate_sfx.py` |
| 도트 그림·R4 견본·후보 | 직접 제작 | `tools/pixel_icons/` 스크립트 |

- 게임 안 크레딧 화면은 없다. Godot MIT 고지는 배포 파일과 함께 두는 것으로 충족(화면 추가는 후보).
- 한글 글꼴(2026-10-21): Pretendard 1.3.9 Bold(OFL, `assets/fonts/Pretendard-Bold.otf`, 1.5 MB)를 프로젝트 기본 글꼴(`project.godot` `gui/theme/custom_font`)로 넣었다. 시스템 글꼴에 기대지 않아 한글 글꼴이 없는 PC에서도 같은 글자로 보인다(화면에 쓰는 기호 ⌫ ∫ ★ ▶ ◀ ✓ ← → · × √ π ² ≤ 등도 글꼴 파일에 있음을 fontTools로 확인. 글꼴에 없는 글자만 시스템 글꼴로 대체됨). 영문 로고는 그대로 Kenney Future. 내보내기 제외 목록(`tests/*, tools/*, docs/*, UI_Imageset/*, build/*`)에 `assets/fonts/`는 없어 빌드에 들어간다.

## 3. 시연 순서 제안 (약 10분, 발표 11/05)

| 순서 | 화면 | 보여 줄 것 | 시간 |
| --- | --- | --- | --- |
| 1 | 홈 → 튜토리얼 자유 그래프 | 식을 쓰면 그래프가 바로 땅이 됨, 휠 확대 | 1분 |
| 2 | 싱글 퍼즐 1 → 5 | 편집 → 실행, 함수 꼴로 문 벽 통과, 힌트 단계 | 2분 |
| 3 | 싱글 모험 1-5 | 다이얼·수리 카드(식 + 미니 그래프), 극값 스위치·접선 다리·넓이 승강기 | 2분 |
| 4 | 멀티 모험(같은 PC 두 창 또는 두 PC) 월드 1 뒤 구역 → 3-3 보스 | 역할 분담, 전선·바람 그래프, 보스 | 3분 |
| 5 | 멀티 퍼즐 1 | 사람마다 그래프 수·아이템, 함께 모은 코인 | 1분 |
| 6 | (여유) 설정 화면 | 창 크기·키 설정·음량 | 30초 |

- 미리 할 일: 저장 파일 정리 뒤 시연용 진행을 한 번 만들어 둔다(잠긴 스테이지 없이 바로 들어가게) — 또는 개발자 모드로 열기.
- 두 PC 시연이면 같은 공유기·방화벽 허용을 미리 확인(멀티 접속 화면의 내 IP + 복사).

## 4. 남은 확인 (사용자)

- 빌드 창 모드로 켜서 첫 화면·창 크기 바꾸기·한 판씩(헤드리스 확인은 그림을 보지 못함).
- 두 PC 묶음: CURRENT_PLAN "추후 검증 필요 — 두 PC 묶음".
- 다른 PC에서 글자가 Pretendard로 보이는지 한 번 확인(빌드에 글꼴이 들어간 것은 내보내기 설정으로만 확인).
