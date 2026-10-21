---
name: graph-escape-ui
description: Graph Escape(Godot 4.7.2) UI 전면 개편(2026-10-17)에서 확정한 화면 규칙 — 팔레트, 글자 크기, 버튼·패널·키 표시 모양, 도트 아이콘 크기와 PNG 제작 방법, Godot Theme/StyleBoxFlat 값, 화면 배치·포커스·문구 규칙. Graph Escape의 메뉴·HUD·창·버튼·아이콘을 만들거나 고칠 때, Figma 시안을 Godot으로 옮길 때, 새 도트 아이콘을 그릴 때, "UI", "화면", "버튼", "아이콘", "HUD", "창", "테마", "색" 같은 요청이 Graph Escape에 대한 것이면 반드시 이 스킬을 먼저 읽는다.
---

# Graph Escape UI 규칙

PICO PARK처럼 **단순하고 바로 읽히는** 화면이 목표다. 기존 풍(크림 배경·남색 글자·청록 제목·P1 청록/P2 주황)은 유지하고, 모양을 "평면 + 남색 테두리 + 아래쪽만 두꺼운 테두리(도트 그림자)"로 통일한다.
시안: Figma `Graph Escape UI 시안` (https://www.figma.com/design/L4QiSwaG44IVfjF622SI2X) — 00 규칙 페이지, 01 홈·설정, 02 싱글·멀티.

이 문서는 디자인 규칙만 담는다. 범위·Batch·검증·commit 규칙은 AGENTS.md / CLAUDE.md / CURRENT_PLAN.md가 우선한다.

## 1. 단위 — Figma px와 Godot px

- 프로젝트 viewport는 1900×960, `canvas_items` + `expand`. 1280×720 창에서는 화면이 0.75배로 보인다.
- Figma 시안은 **1280×720 프레임**(사용자가 실제로 보는 픽셀)으로 그렸다. 그래서 **Godot 값 = Figma 값 × 4/3**.
  - 예: Figma 글자 18 → Godot 24, Figma 테두리 2 → Godot 3.
- 1900×960 창 = Figma 1425×720. 가로가 145(Godot 194) 더 넓어지므로 앵커 규칙(5절)을 지킨다.

## 2. 색 (Godot 상수 이름 → 값)

| 이름 | 값 | 쓰는 곳 |
|---|---|---|
| BG | `#FCF0DD` | 화면 배경 |
| SURFACE | `#FFF8EC` | 패널·카드 |
| SURFACE_2 | `#F3E2C4` | 보조(중립) 버튼, 비선택 탭 |
| NAVY | `#21384F` | 글자·테두리·칩 바탕 |
| TEXT_SUB | `#5F6B73` | 보조 글 |
| TITLE | `#247B72` | 소제목(청록) |
| CORAL | `#E2725B` | 주요 행동(시작·실행·다음) |
| SECONDARY | `#5FC2B8` | 멀티·보조 행동(준비 등) |
| MINT | `#73E0CC` | 정상·준비 완료·확정·계속하기 |
| YELLOW | `#EDC76B` | 포커스 테두리·코인·힌트 버튼 |
| RED | `#D83A3A` | 종료·겹침 경고(위험 의미일 때만) |
| DISABLED | `#E3D9C6` / 글자 `#9A9A92` | 비활성·잠김 |
| IVORY | `#F4EFE3` | 좌표 공간(맵) — 기존 값 그대로 |
| P1 / P2 | `#37CFC8` / `#FF946B` | 플레이어 소유 표시 |

- 새 색을 늘리지 않는다. 의미가 같은 곳에는 같은 색을 쓴다(예: "준비 완료"는 어디서나 MINT 칩 + 체크 아이콘).
- 색만으로 상태를 알리지 않는다. 체크·잠금 아이콘이나 글자를 함께 둔다.
- 남색 칩(`NAVY` 바탕) 위의 강조 글자는 MINT 또는 YELLOW(기존 Graph 수·코인 규칙과 같다).

## 3. 글자 (Figma / Godot)

| 역할 | Figma | Godot | 굵기 |
|---|---|---|---|
| 로고 | 60 | 80 | Kenney Future (영문) |
| 화면 제목 | 30 | 40 | 가장 굵게 |
| 패널 제목·카드 이름 | 22~24 | 30~32 | 굵게 |
| 본문·버튼 | 18~19 | 24~26 | 굵게 |
| 작은 글(최소) | 14~15 | 19~20 | 보통 |

- **Godot에서 20 미만 글자는 쓰지 않는다**(1280×720에서 15px 아래는 읽기 어렵다 — 개편 전 화면의 가장 큰 문제였다).
- 글꼴: 영문 로고는 Kenney Future, 나머지는 프로젝트 기본 글꼴 Pretendard Bold(`assets/fonts/`, `project.godot` `gui/theme/custom_font`, 2026-10-21). 화면별로 글꼴을 지정하지 않는다. 도트 글꼴(Galmuri)은 20/24/30/40 크기에서 흐려 쓰지 않기로 했다. Figma의 Noto Sans KR·Orbitron은 대용일 뿐이다.
- 문구: 짧은 존댓말(~요). 키 이름은 영어(Enter, Esc, Space, ←). 기술 용어(UDP, 포트, phase)는 화면에 쓰지 않는다.

## 4. 모양 (StyleBoxFlat 값은 Godot 기준)

| 요소 | 채움 | 테두리 (좌·위·우 / 아래) | 모서리 | 안쪽 여백 |
|---|---|---|---|---|
| 버튼 | 종류별 색 | NAVY 3 / 7 | 8 | 좌우 32, 위아래 14 |
| 버튼 hover | 채움을 `lightened(0.12)` | 같음 | | |
| 버튼 pressed | 같은 채움 | NAVY 3 / 3, `content_margin_top` +4 | | 눌려 내려간 느낌 |
| 버튼 disabled | DISABLED | `#9A9A92` 3 / 3 | 8 | |
| 포커스 | `draw_center = false` | YELLOW 4 (사방) | 12 | `expand_margin` 4 사방 |
| 패널·대화창 | SURFACE | NAVY 3 / 8 | 13 | 32 |
| 카드(선택지) | 선택 중 흰색, 나머지 SURFACE/SURFACE_2 | NAVY 3 / 7 | 11 | 24~30 |
| 키 표시(Key) | 흰색 | NAVY 3 / 5 | 5 | 좌우 10, 위아래 2 |
| 칩(상태·카운터) | NAVY 또는 의미 색 | 없음 또는 NAVY 3 | 높이의 절반 | 좌우 16 |
| 입력칸 | 흰색 | NAVY 3 (포커스 시 YELLOW 바깥 4) | 8 | 좌우 18 |
| 어둡게 덮기(대화창 뒤) | NAVY 45% | — | — | — |

- 버튼 종류: `primary`(CORAL) · `secondary`(SECONDARY) · `neutral`(SURFACE_2) · `mint`(MINT, 계속하기·확정) · `yellow`(힌트·튜토리얼) · `danger`(RED, 흰 글자) · `disabled`.
- 한 화면에 primary는 하나. 시작/실행처럼 그 화면의 주된 행동만 CORAL.
- glow·그라데이션·흐린 그림자를 쓰지 않는다. "그림자"는 아래 테두리 두께로만 표현한다(StyleBoxFlat `border_width_bottom`).
- 포커스는 **모든 화면에서 같은 노란 바깥 테두리**다(개편 전의 화면별 Mint/gold/노랑 혼용을 대체). 마우스 hover와 키보드 포커스를 구분한다.

## 5. 배치

- **헤더**(목록·선택 화면): 왼쪽 위 (64, 43)에 `[← 아이콘 버튼] 제목 + 보조 한 줄`. 오른쪽 위에는 상태 칩(총 별, "호스트만 고를 수 있어요" 등).
- **키 안내**: 왼쪽 아래 (64, 화면 아래 -64)에 `[키] 설명` 묶음을 한 줄로. 게임 화면에서는 반투명 SURFACE 바탕.
- **대화창**: 화면 가운데, 뒤를 NAVY 45%로 덮는다. 제목은 아이콘 + 30(40) 글자.
- **게임 상단 바**(퍼즐): 높이 75, SURFACE + 아래 NAVY 3. 왼쪽 `[일시정지] 스테이지 이름`, 가운데 모드 칩(편집 NAVY / 실행 중 CORAL), 오른쪽 코인·그래프 칩.
- **모험 HUD**: 왼쪽 위 칩(구역·깃발 또는 P1/P2 이름), 오른쪽 위 일시정지 버튼, 가운데 위 보스 바(NAVY 바탕 — 밝은 맵에서도 이름이 보이게).
- **앵커**(1900×960 대비): 왼쪽 요소는 왼쪽, 오른쪽 요소는 오른쪽, 가운데 요소는 가운데에 고정. 맵·작업 영역처럼 넓은 영역은 가로로 늘린다. 월드 안의 물체는 카메라가 정하므로 앵커 대상이 아니다.
- 화면 가장자리 여백은 최소 21(Figma 16), 메뉴 화면은 64(Figma 48).

## 6. 포커스·입력 (UX)

- 화면이 열리면 **가장 자주 고르는 항목**에 포커스: 홈=싱글플레이, 종료 확인=계속하기, 클리어=다음 스테이지, 일시정지=계속하기, 스테이지 선택=마지막으로 고른 칸.
- 같은 위치에 같은 키: Esc = 뒤로/닫기, Enter = 선택, ←→ = 카드 넘기기. 화면에 키 안내를 항상 보인다.
- 선택지는 버튼 목록보다 **설명 한 줄이 있는 카드**를 우선한다(모드 선택 등).
- 입력 처리·화면 전환 규칙을 바꿔야 하는 UX 개선은 UI 작업에서 직접 하지 않고 후보로 보고한다.

## 7. 도트 아이콘

- 그리드: UI 아이콘 16×16, 문 16×24, 코인·아이템·월드 그림 16×16.
- 원본: `tools/pixel_icons/make_maps.py`(글자 지도·도형으로 아이콘 정의) → `icons.json`. PNG: `tools/pixel_icons/export_icons.gd`(Godot 헤드리스)가 `assets/sprites/ui/`·`assets/sprites/world/`에 1배 PNG를 쓴다.
- **단색 UI 아이콘(A)은 흰색 PNG**로 내보내고 Godot에서 색을 입힌다(Button `icon_*_color`, TextureRect `self_modulate`). 기본은 NAVY, 어두운 바탕 위에서는 흰색.
- **색 있는 그림(B)**: 코인·문·아이템·가시·위험물·플레이어·연필·깃발. 팔레트는 `make_maps.py`의 PALETTE만 쓴다.
- 싱글 코인 = 멀티 코인(`scripts/coop_coin.gd`)과 같은 모양·같은 명암 계산을 Coin Yellow `#EDC76B`에 적용. 멀티 코인은 그대로 둔다.
- 표시 크기는 16의 정수배(Godot 32·48·64). `texture_filter = NEAREST`는 **도트 노드에만** 준다(그래프 선·글자는 부드럽게 유지).
- 1280×720 창에서는 0.75배라 32 아이콘이 24px로 보여 픽셀이 고르지 않을 수 있다. 1900×960에서는 정확한 2배다.
- 싱글 퍼즐 그림(`scripts/stage_13_entity_visual.gd`)을 PNG로 바꾸면 인벤토리·Item Workspace 아이콘도 같은 PNG를 쓰고, 새 PNG 노드는 팔레트 셰이더를 끈다(`material = null`).
- 새 아이콘 추가 순서: `make_maps.py`에 정의 → 미리보기(`preview.png`)로 확인 → `export_icons.gd` 실행 → Figma 00 규칙 페이지의 아이콘 컴포넌트에도 추가.

## 8. Godot에 적용할 때

- 공용 값은 `scripts/ui_style.gd`(색 상수·StyleBoxFlat 만드는 함수·아이콘 경로)에 모으고, 코드로 만드는 UI와 `themes/*.tres`가 같은 값을 쓴다. 기존 Theme 파일은 지우거나 합치지 않는다(UI_GUIDE).
- **그림·UI 노드만 바꾼다.** 충돌·판정·위치·네트워크 스냅샷·Host/Client 로직, Player Physics, Graph Collision은 건드리지 않는다. 기존 NodePath·Signal·포커스 이웃·상태 전환을 보존한다.
- 화면 하나를 바꾸면 1280×720과 1900×960 두 크기로 캡처해 확인한다(바꾼 화면만, UI 회귀는 하지 않음). 멀티 화면은 localhost 두 인스턴스 캡처 1번.
- Figma에서 값을 옮길 때 ×4/3을 잊지 않는다. 애매하면 위 표의 Godot 값을 그대로 쓴다.
