# Home 디자인 기준

## 1. 범위와 기존 구조

Home만 새로 구성했다. 기존 Home은 중앙 타이틀과 START 버튼, 공유 ui_theme.tres로 구성되어 있었다.
START → start_requested → _on_start_requested → Stage Select 흐름을 유지했다.
기존 NodePath CenterContainer/Menu/StartButton도 유지했다. 새 스테이지 선택 버튼은 같은 기존 핸들러에 연결했다.
따라서 게임 시작도 기존 동작대로 스테이지 선택 화면을 연다. 별도 새 게임/진행도 초기화 동작은 없다.
종료 버튼은 기존에 없었으며 이번에도 추가하지 않았다.
Home 전용 테마를 사용하므로 Stage Select / Gameplay / Result의 테마는 변경되지 않는다.

## 2. 사용한 Kenney 에셋

프로젝트 루트 기준 경로:

- assets/ui/kenney_ui/PNG/Grey/Double/button_rectangle_depth_flat.png
  - 게임 시작 Normal / Hover. 9-slice, 가장자리 12px.
- assets/ui/kenney_ui/PNG/Grey/Double/button_rectangle_flat.png
  - 게임 시작 Pressed. 깊이 없는 표면으로 눌림 표현.
- assets/ui/kenney_ui/Font/Kenney Future.ttf
  - 영문 GRAPH ESCAPE 타이틀에만 사용.

PNG 원본을 직접 확인하고 광택/그라데이션 없는 회색 버튼을 선택했다.
회색 원본을 민트색으로 곱셈 틴트하므로 PNG 내부의 명암은 유지된다.
한글은 Godot 기본 글꼴/시스템 fallback을 사용한다. 실행 OS가 달라지면 한글 모양은 달라질 수 있다.
에셋 라이선스: assets/ui/kenney_ui/License.txt, Kenney UI Pack 2.0, CC0.
큰 장식 이미지는 추가하지 않았다. 그래프/캐릭터/코인은 Home 전용 Control에 선과 도형으로 그린다.

## 3. 색상

| 역할 | 색상 |
| --- | --- |
| 배경 | #0B1420 |
| 패널 | #111E2D |
| 패널/구분선 테두리 | #2E475C |
| 기본 텍스트 | #E8F2F5 |
| 보조 텍스트 | #8FA8BD |
| 민트 강조/그래프 | #73E0CC |
| 코인 포인트 | #EDC76B |
| 키보드 포커스 | #F7CC63 |
| 기본 버튼 글자 | #0A1F29 |
| 그래프 격자 | #203448 |

노란색은 작은 코인과 접근성 포커스에 제한한다. 발광, 글로우, 배경 그라데이션은 사용하지 않는다.

## 4. Panel 스타일

- StyleBoxFlat, 불투명 남색, 1px 테두리, 12px 모서리.
- 내부 좌우 여백 24px / 상하 16px.
- 그림자나 네온 없이 배경보다 한 단계 밝게 구분.
- 그래프는 설명용이며 실제 Player나 물리 노드를 실행하지 않는다.

## 5. Button 상태

| 상태 | 주요 버튼 | 보조 버튼 |
| --- | --- | --- |
| Normal | depth_flat PNG, tint #73E0CC | #142333 배경 / #3D596E 테두리 |
| Hover | 동일 PNG, tint #96FAE6 | #1C3345 배경 / 민트 테두리 |
| Pressed | flat PNG, tint #5CBDAD | #0E1B29 배경 / #59A6A1 테두리 |
| Focus | 노란 외곽선, 바깥 5px | 동일 |
| Disabled | 테마의 어두운 배경/흐린 글자 | 동일 |

- 주요 버튼 580×76, 보조 버튼 580×68 (1900px 기준 논리 크기).
- 주요 버튼 내부 좌우 28px, 상하 16px.
- Pressed 텍스트 여백 상단 19px / 하단 13px로 3px 눌림 효과.
- 보조 버튼 모서리 8px, 테두리 1px.
- 기본 키보드 포커스는 게임 시작. Tab/위아래 이동을 위한 이웃 NodePath 지정.

## 6. Font 크기 체계

| 용도 | 크기 |
| --- | --- |
| Kenney 영문 타이틀 | 76px |
| 버튼 | 24px |
| 설명 | 22px |
| 수식/기본 본문 | 20px |
| 패널 하단 단계 안내 | 18px |
| 상단 브랜드/보조 안내/하단 문구 | 16px |

크기는 Godot 논리 좌표 기준. 프로젝트의 기존 canvas_items/expand 설정에 따라 창 크기에 맞춰 표시된다.

## 7. Margin / Gap

- 화면 바깥 기준 여백 96px, 그래프 패널 우측 120px.
- 상단 브랜드 y=52, 구분선 y=112.
- 메뉴/버튼 및 패널 요소 간격 16px.
- 설명과 버튼 사이 추가 spacer 24px.
- 메뉴는 왼쪽 영역 중앙, 패널은 오른쪽 53% 지점부터 배치.
- 그래프 패널 높이 576px, 내부 다이어그램 최소 높이 420px.
- 고정된 캐릭터/그래프 좌표를 가진 기존 Gameplay와 독립적인 Home 구성이다.

## 8. 이후 화면에 재사용할 규칙

1. 배경 → 패널 → 텍스트의 3단 명도 차를 유지한다.
2. 화면마다 주요 행동 하나에 민트를 사용하고 보조 행동은 남색 윤곽 버튼을 쓴다.
3. 노란색은 보상/포커스처럼 작고 중요한 요소에만 쓴다.
4. Kenney PNG는 9-slice로 가장자리 형태를 보존한다.
5. 그래프·캐릭터가 읽히도록 격자는 낮은 대비, 그래프는 단색 민트로 표현한다.
6. 16px 간격을 기본으로 24px/48px 단위로 섹션을 구분한다.
7. 한글 본문에는 가독성 좋은 기본 글꼴, 영문 브랜드에만 Kenney Future를 쓴다.
8. 다음 화면 적용 시 현재 화면의 NodePath/Signal/상태 로직을 유지하고 테마를 명시적으로 적용한다.

이 규칙은 향후 재사용 기준이다. 이번 작업에서 다른 화면에 테마를 적용하지 않았다.

## 9. 수정/추가 파일

- scenes/home.tscn — Home 구성/텍스트/버튼/테마/Signal.
- scripts/home.gd — 초기 버튼 포커스 한 줄 추가. 기존 화면 전환 함수 동일.
- themes/home_theme.tres — Home 전용 Panel/Button 테마.
- scripts/home_graph_art.gd — Home 전용 정적 그래프 예시.
- tests/home_validation.gd — NodePath/Signal/화면 전환 및 실제 렌더 검증.
- HOME_DESIGN.md — 이 문서.
- STATUS.md — 진행 상태 기록 (기존 .gitignore에서 제외된 로컬 문서).
- Godot가 생성한 신규 .gd.uid 파일은 해당 스크립트의 리소스 식별자.

원래 존재하던 main.tscn / graph_editor.gd / fix_validation.gd 변경은 이번 작업 이전 FIX 변경이다.
assets 폴더는 사용자가 제공한 원본을 그대로 사용했다.

## 10. 검증 및 직접 확인

자동 확인:
- Godot 4.7.2 headless editor import / parse 성공.
- Home을 실제 로드하고 기존/신규 버튼의 Signal 연결과 start_requested 연결 확인.
- 두 버튼을 각각 실행하여 Stage Select 씬 경로로 전환되는 것을 확인.
- 초기 키보드 포커스 및 Home 전용 Theme 경로 확인.
- 실제 OpenGL 렌더러로 Normal/Hover/Pressed/Focus 이미지 생성.
- 1900×960 및 1280×720 이미지를 직접 검토; 텍스트 잘림/메뉴-패널 겹침 없음.
- git diff --check 성공.
- 렌더링 실행에서 스크립트/씬/리소스 오류 없음.
- 제한된 headless 실행에서는 사용자 설정/로그/인증서 환경 메시지가 발생했으나, 실제 렌더 실행은 오류 없이 종료.

재실행:
Godot 4.7.2 --headless --path . --script res://tests/home_validation.gd
실제 이미지 렌더: headless 없이 위 명령 뒤에 -- --render-home 추가.
출력 이미지는 .godot/home-normal.png, home-hover.png, home-pressed.png, home-focus.png, home-1280.png.

사용자 직접 확인 필요:
1. F5로 Home을 열어 실제 모니터에서 글자 크기와 여백을 확인.
2. 두 버튼에 마우스를 올리고 눌러 반응/전환을 확인.
3. Tab/Shift+Tab, 위아래 방향키, Enter로 버튼 선택과 실행 확인.
4. Stage Select에서 Home으로 돌아왔을 때 포커스와 디자인 유지 확인.
5. 평소 사용하는 창 크기/전체 화면에서 시인성과 한글 글꼴 확인.
