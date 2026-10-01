# Graph Escape — 유지할 UI/UX 규칙

2026-10-01의 Scene·Theme·공통 UI 코드를 기준으로 정리했다. 화면별 구현 상태는 [STATUS.md](STATUS.md), 작업 일정은 CURRENT 문서에서 관리한다.

## 시각 체계

- Dark Navy 배경/패널, near-white 본문, 청회색 보조 설명, Mint 주요 행동/강조를 유지한다. Graph·Player·Coin이 배경보다 명확히 읽혀야 한다.
- 공통 기준색: Mint `#73E0CC`, Text `#E8F2F5`, Muted `#8FA8BD`, Coin Yellow `#EDC76B`. 실제 값은 [stage_13_ui.gd](scripts/stage_13_ui.gd)와 [stage_13_entity_visual.gd](scripts/stage_13_entity_visual.gd)를 따른다.
- Focus는 화면별 현행 스타일을 보존한다. **Clear/Pause는 민트 2px 외곽선**, Home과 공통 Theme의 기본 Focus는 노란 계열이다. 모든 화면이 Mint Focus라고 가정하지 않는다.
- 얇은 테두리·둥근 모서리·낮은 대비 격자를 사용한다. 과한 glow/장식을 추가하지 않는다.
- [home_theme.tres](themes/home_theme.tres)는 Home 전용, [prototype_ui_theme.tres](themes/prototype_ui_theme.tres)는 Stage Select 및 Gameplay 스타일 기반이다. [ui_theme.tres](ui_theme.tres)도 기존 코드에서 사용하므로 임의 삭제/통합하지 않는다.
- Kenney Future는 영문 타이틀에 사용하고 한글 본문은 기존 fallback을 유지한다. 실제 표시와 글꼴은 OS별 직접 확인이 필요하다.

## Asset과 World 표현

- 기존 [Kenney UI](assets/ui/kenney_ui) PNG/9-slice 스타일과 [Abstract Platformer](assets/world/kenney_abstract_platformer)를 재사용한다. 라이선스 원문은 각 폴더의 `License.txt`에 있다.
- Player/Coin/Exit/spikes/MovingHazard 시각과 미분·적분·중력 아이콘은 공통 Entity visual의 정의를 따른다. World·Inventory·Item Workspace의 식별을 일치시킨다.
- 시각 회전/반전과 Collision을 분리한다. Graph는 Sprite 발판으로 대체하지 않고 기존 Line/Color/Label을 유지한다.

## 화면 구성과 입력

- Home: 현재 두 버튼과 Stage Select 전환, 왼쪽 메뉴/오른쪽 그래프 장식, 초기 Focus를 유지한다.
- Stage Select: Card Grid + 지도/정보 Preview + PLAY/BACK. 잠긴 Card도 정보를 볼 수 있으나 실행은 차단한다. 방향키로 Card와 PLAY/BACK을 왕복하고 Enter/Space로 확인한다.
- Gameplay: Top HUD, Right Context, EDIT Bottom Workspace를 공통 구조로 사용한다. PLAY에서는 편집 영역을 접고 이동 공간과 최소 HUD를 우선한다.
- 수식 입력과 Graph 목록/선택/EDIT/DEL/PLAY의 구분을 유지한다. Domain은 선택 체크를 켰을 때 입력을 표시하며 기본은 OFF다.
- 미분·적분은 Bottom Item Workspace에서 대상을 선택하고 Map에서 Preview를 확인한다. 적분 C와 Apply/Cancel이 분명해야 한다. 중력 선택은 Map 영역 Overlay를 사용한다.
- Clear: 결과 Card와 Retry/Next/Stage Select, 초기 Retry Focus. 마지막 Stage에서는 Next를 제외한 탐색 순서를 구성한다.
- Pause: Resume/Restart/Stage Select, 초기 Resume Focus. ESC 재개와 방향키 순환을 유지한다.
- 키보드와 마우스 모두 지원한다. 입력창 편집, Item 선택, 메뉴 확인, PLAY 이동의 입력 문맥을 혼동하지 않는다. 메뉴의 Space 확인과 PLAY의 Space 점프는 서로 다른 문맥이다.

## 수정 시 확인

공통 Script/Theme를 우선 재사용하고 Stage마다 별도 디자인 규칙을 늘리지 않는다. 기존 NodePath·Signal·상태 전환을 보존한다. 프로젝트 기준 viewport는 1900×960, `canvas_items/expand`이며 1280×720과 실제 사용 화면에서도 겹침·잘림·Focus·마우스 조작을 확인한다. Headless rect 검사만으로 시각 품질을 확정하지 않는다.
