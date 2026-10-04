# Current Plan — Stage 14~16 / Audio / Build Readiness

기준: **2026-10-04 현재 Repository**. 목표는 [CURRENT_GOAL.md](CURRENT_GOAL.md), 기존 검증 근거는 [STATUS.md](STATUS.md)를 따른다. 이전 Cycle은 종료했고 미확인 플레이 항목은 새 전체 Regression/사용자 직접 플레이에서 함께 확인한다.

문서 전환·Batch A와 **Stage 15/16 좌우 구조 설계 보완은 완료**했다. B1 잔여 C7/Exit·전체/쉬운 Clear는 사용자 지정 Batch C에서 재검증을 완료했고 Stage 14 배치는 유지했다. **HZ1 Orbit 구현/공통 자동 검증은 완료**했다. **B2 Stage 15 구현/공통 및 경로 자동 검증도 완료**했다. **HZ2 Blink 구현/공통 자동 검증도 완료**했다. **B3 Stage 16 구현/전체 경로 자동 검증은 완료**했다. 마지막 재개에서 위 대기 Ground를 40px 올려 좌/우 순서 9/9 Coin·실제 Clear·3 Graph 100점/4 Graph 93점을 확인했다. 체감 난이도는 이후 C/G 직접 확인 범위이며 다음 Batch/Audio를 자동 시작하지 않는다. **Batch C의 구현/자동 검증 기준 콘텐츠 확정도 완료**했다. 실제 체감 난이도와 14/15 순서는 C/G 직접 플레이에서 판단한다. 한 번에 지정 Batch만 수행하며 Audio 적용은 콘텐츠 확정 뒤 Batch E에서 시작한다.

2026-10-04 별도 UI 수정: Stage Select Map Preview Grid를 공통 화면 간격으로 통일하고 1280×720의 Stage 1~16 렌더/표시 회귀를 확인했다. Preview Grid 완료 상태는 유지하며 상세 결과는 [STATUS.md](STATUS.md)를 따른다.

**Batch D 설계와 Batch E Audio/Audio Settings 구현·관련 자동 검증 완료.** 사용자가 제공한 원본을 분류해 BGM 2개/SFX 5개와 기존 Kenney 3개를 연결하고 원본 inbox를 제거했다. 다음 남은 범위는 별도 요청의 F 전체 Regression 및 G 사용자 플레이/청취다. D는 당시 설계 이력이며 실제 선정 파일/검증/제한은 E와 STATUS를 따른다.

## Batch A — 설계 완료 / B1~B3 구현 기준

2026-10-04 설계만 완료. Stage 14 수치는 초안 그대로 구현했으며 Batch C에서 Clear·전체 Coin·100점 경로를 실증했다. Stage 15는 B2 실제 경로 자동 검증을 완료했고 Stage 16은 B3에서 두 대기 Ground를 최소 보완하고 전체 경로 자동 검증을 완료했다. B1~B3에서 실제 입력·Collision으로 확인한 뒤 지정 Stage 안에서만 조정한다. 특정 정답 수식은 지정하지 않는다.

### 현재 구현에서 확인한 설계 제약

- [Stage 10](stages/stage_10.tscn)은 낮은 통로 뒤 적분/C 또는 처음부터 곡선 설계, [11](stages/stage_11.tscn)은 수평/수직 Hazard와 대기 발판, [12](stages/stage_12.tscn)는 선반 아래/위 수집과 선택적 미분/적분이다. [13](stages/stage_13.tscn)은 음수 X 시작·G 1개·UP 전환·연속 천장·두 MovingHazard이며 자동 경로 증거는 7/7 Coin·1 Graph Clear다. 신규 Stage는 이 조합 뒤의 경로 연결과 순서 계획을 강화한다.
- [Player](scripts/player.gd)는 Collision 30×30, 이동 250px/s, 점프 450px/s, 기본 중력 참조값 980px/s², 경사 45도 기준이다. 중력 전환은 속도를 초기화한다. 평지 점프의 단순 참고 높이는 약 103px, 같은 높이 이동은 약 230px지만 경사·충돌·프레임·천장 조건을 반영한 도달 보장이 아니다.
- [Graph](scripts/graph_platform.gd)는 0.1 수학 단위 샘플의 실제 Segment Collision이다. Domain은 유한 min<max와 Stage X 범위 내부만 허용하며 Graph 하나에 연속 구간 하나다. 표시/Collision 범위가 같고 일반 PLAY에서 Domain 재편집은 하지 않는다.
- [미분](scripts/math_derivative.gd)/[적분](scripts/math_integration.gd)은 지원 범위가 제한된다. 변형 후보는 상수·일차·다항식 합과 상수배부터 검토한다. 적분은 임의의 이동된 거듭제곱/곱을 모두 처리한다고 가정하지 않는다. 지원 불가 식은 실패/Cancel 대안으로 남긴다.
- [Item 적용](scripts/graph_editor.gd)은 수식을 바꾸며 Domain을 유지한다. 미분/적분은 고정 Ground 위에서 Preview/Apply하고 다음 구간 Graph를 바꾸는 후보를 우선한다. Inventory는 같은 Item 개수를 누적·소비하므로 Stage 16의 G 2개는 기존 기능이다. MovingHazard는 지정 축/거리의 왕복이며 Pause 중 멈추므로 UI 대기 시간으로 위험물 위상을 바꿀 수 없다.

### 좌표·Collision·점수 공통 기준

모든 `(X,Y)`는 **Stage 로컬 픽셀 좌표**, Ground는 **중심 / Rectangle 전체 크기**다. **Stage 14는 기존 배치 그대로 유지**한다. Stage 14의 수학 좌표는 `graph_origin=(120,560)`, `pixels_per_unit=50`, X=[-2,28], Y=[-2,9]로 환산한다: X=120+50x, Y=560-50y. `bounds_use_graph_range=true`의 Bounds는 `Rect2(20,110,1500,550)`이며 기본 중력 DOWN, Spawn=(100,545), spawn_uses_math_coordinates=false다. Stage 15/16은 `graph_origin=(780,560)`, `pixels_per_unit=50`, X=[-15,15], Y=[-2,9], Bounds=`Rect2(30,110,1500,550)`로 별도 설계한다. 환산은 X=780+50x, Y=560-50y이며 음수 X는 실제 왼쪽 수집/전환 구역이다. 두 Stage 모두 픽셀 Spawn과 기본 DOWN을 사용한다. 실제 Death 범위는 Player 반폭과 기존 death_margin_units=3(150px)만큼 확장되므로 지도 테두리를 즉사선처럼 설계하지 않는다.

세 Stage의 allowed_items는 differentiate/integrate/gravity만 사용한다. Domain은 기본 OFF이고 아래 구간은 플레이어가 EDIT에서 선택할 **전략 후보**다. 전환 통로에는 Player 폭에 여유를 둔 X 범위를 남기고, 그 안에서 출발 발판과 목표 천장 사이를 가로막는 Graph/지형이 없어야 한다. Graph의 높이와 Domain 끝점을 함께 검사한다. Ground 끝점을 수식 끝점과 무조건 일치시키거나 같은 높이에 겹쳐 끼임을 만들지 않는다.

| Stage | recommended / max 초안 | Graph 역할 / 효율 의도 |
| --- | --- | --- |
| 14 | 2 / 3 | 아래 수집·연결 1개 + 분리 천장 연결 1개. 3번째는 편한 대안, 기존 점수에서 효율 감점. |
| 15 | 2 / 3 | 수집 후 변형하는 아래 경로 1개 + 천장 연결/선택 Coin 경로 1개. 고정 발판에서 기존 Graph를 재사용하는 계획을 평가. |
| 16 | 3 / 4 | 초반 수집·변형, 천장 연결, DOWN 복귀 후 마지막 상승의 세 역할. 4번째는 여유 있는 대안. |

1개 이상 추천 수 이내·전체 Coin이면 기존 calculate_score의 100점 후보다. 이 값은 실제 경로 검증 뒤 확정하며, 1 Graph의 좋은 풀이를 금지하거나 기존 1~13 추천 수를 변경하지 않는다. 최대 수와 효율 기준은 구분하고 UI_GUIDE의 기존 Graph Count 표시를 그대로 사용한다.

### Stage 14 — 분리된 천장으로 연결

| 요소 | 배치 초안 |
| --- | --- |
| Spawn / Bounds | 공통 Spawn/Bounds. 음수 X 여유는 유지하되 시작부터 음수 X 퍼즐을 추가하지 않는다. |
| Ground | Start (130,580)/(220,40); 수집 선반 (430,440)/(260,30); 변형/대기 (660,580)/(120,40); G 출발 (820,580)/(160,40); 첫 천장 (850,210)/(180,30); 출구 천장 (1280,210)/(400,30). |
| Coin 7개 | C1 (260,535), C2 (470,535), C3 (470,390), C4 (720,490), C5 (860,240), C6 (1010,310), C7 (1290,240). C3 선반 위와 C6 천장 사이 아래쪽이 선택 난도 구간. |
| Exit | (1440,240), UP 상태의 출구 천장 끝쪽; 시각만 천장 방향으로 표시. |
| Item | 미분 (220,535), 적분 (280,535), G (820,535) 각 1개. allowed_items는 기존 세 종류만. |
| Static Hazard | (570,550), 기존 120×30의 scale=(0.5,0.75). 선반 끝 뒤 통과를 판단하게 하고 대기 발판과 분리. |
| MovingHazard | V: (990,430), axis=Vertical, distance=-160, speed=55; H: (1130,240), axis=Horizontal, distance=200, speed=65. 기존 원형 radius=19 사용. |
| Domain 후보 | 아래 X=220~740 → x=[2,12.4], 위 X=900~1120 → x=[15.6,20]. 아래 Graph 끝에서 G Ground로 점프/착지. 위 Graph는 첫 천장 끝~둘째 천장 시작과 C6의 아래쪽 우회 높이를 함께 계획. |
| 전환/대기 | X=790~850의 G Ground에서 UP, Y=560→225 통로를 비워 첫 천장 underside에 착지. 첫 천장 X=790~870과 둘째 천장 X=1390~1450은 Hazard sweep 밖 대기 후보. |

쉬운 Clear 후보: C3/C6 회수를 생략하고 아래 통로→G 발판→UP 착지→분리 천장을 잇는 Graph→H가 멀어질 때 Exit. 전체 Coin 후보: 아래 Coin을 먼저 회수하고 오른쪽에서 선반 위 C3로 되돌아간 뒤 G를 사용한다. 천장 간 Graph를 낮춰 C6를 점프/이동으로 회수하고 UP으로 재착지한다.

Item 경로 후보는 (660,580) 고정 발판에서 아래 Graph를 미분으로 완만한 연결로 바꾸거나 적분/C로 다음 발판 높이를 맞추는 두 선택이다. 대안은 미분/적분 없이 초기 Graph 형태를 준비하거나 세 번째 Graph로 수집/이동을 분리한다. G 미사용·다른 중력 방향도 자유 입력 경로로 샘플 검토하되 이번 주경로는 UP이다.

직선/상수식 한 개+G로 Exit에 도달하는 우회는 허용 후보다. 낮은 Coin·선반 위 C3·천장 gap 아래 C6를 같은 단순 경로로 모두 얻는지는 왕복/반복 점프까지 검사한다. 검증 전 불가능하다고 주장하지 않는다.

**B1 검증:** 낮은 경로와 선반 복귀 점프, 아래 Graph 끝→G 발판 착지, UP 시 같은 Graph에 다시 붙는 현상, 빈 전환 통로와 첫 착지, 천장 사이 140px gap 및 C6 점프 후 복귀, V/H 접촉 크기·대기 sweep, 미분/적분 각각 및 미사용 전체 Coin 후보, 2/3 Graph 점수·Death/R 복원.

### 신규 Hazard 선택과 기존 구조 재사용

이번 사용자 요청 범위에서 **Orbit와 Blink 두 종류만 실제 구현 대상으로 선택**한다. 새 함수/Item/Player Physics는 추가하지 않는다. Orbit/Blink 공통 구현은 HZ1/HZ2에서 완료했다. Stage 15는 B2 결과를 따르고 아래 Stage 16 배치는 B3 구현 기준이며 완료 판정은 B3 결과를 따른다. 실제 결과는 [STATUS.md](STATUS.md)의 HZ1 기록을 따른다.

| 후보 | 기존 구조 대비 구현 범위 / 결정 |
| --- | --- |
| Orbit | [MovingHazard](scripts/moving_hazard.gd)의 시간·정지·reset을 재사용하고 위치식만 중심+반지름×(cos,sin)으로 분리한다. 부담 낮음. HZ1 구현/자동 검증 완료, Stage 15 배치 후 16 재사용. |
| Blink | [Hazard](scripts/hazard.gd)의 실제 Area2D 접촉에 고정 지점 순환·경고/활성/숨김 상태를 추가한다. Collision 전환·겹침·경고 표시 검증이 필요해 부담 중간. HZ2 구현/자동 검증 완료, Stage 16에서 도입 예정. |
| Pop-up | Blink와 유사한 상태/Collision 작업이 필요하고 고정 지점 시간 관문의 역할이 겹친다. 이번 3개 Stage 범위에서는 구현하지 않는다. |
| Path/Sweeper | 직선 통로 왕복은 기존 MovingHazard로 가능하다. 다중 경로는 구간/속도/회귀 검증을 추가하지만 이번 퍼즐에 필수적이지 않아 신규 구현하지 않는다. |

- Orbit: 기존 원형 Collision radius=19, 반지름 65px, 주기 6초, 시작 각도 π/2. 일정 각속도·방향으로 반복하며 궤도를 사전에 표시한다. 원 둘레뿐 아니라 Hazard 반경과 Player 반폭을 포함한 각 축 최대 약 99px 범위를 안전 공간 검사에 사용한다. 물리 접촉 판정은 기존 Area2D를 유지한다.
- Blink: radius=19의 한 몸체가 Scene 지정 A→B→C를 고정 순환한다. 지점마다 숨김 1.5초 → 해당 지점 경고 1.0초 → 활성 1.25초 → 다음 지점. 숨김/경고 동안 Collision 비활성, 활성 동안만 실제 접촉 Death. 다음 지점/순서와 경고 범위를 미리 볼 수 있고 한 번에 한 지점만 활성화한다. 활성 순간 이미 겹친 Player도 처리하되 경고 중 접촉·비활성 잔여 신호로 Death가 발생하지 않아야 한다.
- 두 종류 모두 기존 `moving_hazards`/`attempt_resettable` 계약에 맞춰 EDIT 정지·접촉 비활성, PLAY 진행, Pause/Item Preview 위상 정지, Death/R 위상 초기화, Clear 정지를 제공한다. reset 직후 Spawn에 닿지 않으며 Blink는 숨김부터 다시 시작한다. 임의 좌표/추적 AI/경고 없는 출현은 없다.
- [Stage 시각 부착](scripts/stage.gd)은 정확한 Script 비교이므로 새 상속 Script가 자동 표시된다고 가정하지 않는다. 기존 Entity 스타일을 명시 연결하고 [Map Preview](scripts/stage_map_preview.gd)는 실행 없는 snapshot에 궤도·모든 Blink 지점/순서를 표시하도록 최소 보완한다. [UI_GUIDE.md](UI_GUIDE.md)에 맞춰 경고는 윤곽/기호/시간, 활성은 위험 색과 채운 형태로 구분한다. Audio 없이도 판독 가능해야 한다.

### Stage 15 — 중앙 허브에서 좌우 수집 후 반대편 천장으로

| 요소 | 배치 초안 |
| --- | --- |
| Spawn / Bounds | (780,390), 수학 (0,3.4). Stage 15/16 전용 Bounds. 중앙 중간 높이의 안전 Ground에서 좌우를 관찰한다. |
| Ground | 중앙 (780,420)/(200,30); 왼쪽 낮은 수집 (250,500)/(160,30), 변형 (450,470)/(160,30), 연결 (580,410)/(100,20); 오른쪽 관찰 (900,500)/(120,30), G 출발 (1260,480)/(160,40); 오른쪽 천장 (1240,210)/(240,30), 왼쪽 출구 천장 (340,210)/(280,30). |
| Coin 8개 | 왼쪽 C1 (230,455), C2 (390,535), C3 (550,375); 오른쪽 C4 (1000,520), C5 (1070,330); 위 C6 (1250,240), C7 (820,240), C8 (650,300). C2는 선반 아래, C3는 선반 위, C5는 Orbit 높이 분기, C8은 천장 연결 아래의 선택 수집. |
| Item / Exit | 왼쪽 미분 (450,430), 오른쪽 적분 (1200,445), G (1260,445). Exit (240,240), 음수 X 쪽 천장 underside. 변형·G 모두 선택한 안전 Ground에서 사용한다. |
| Hazard | **Orbit 1개만**: 중심 (1080,390), 반지름 65, 주기 6초. 오른쪽 높은 C5와 낮은 C4 접근 순서/Graph 높이를 바꾸게 한다. 기존 Static Hazard (510,550), scale=(0.4,0.75)는 왼쪽 낮은 수집 접근을 제약한다. 새 종류를 추가로 섞지 않는다. |
| Domain 후보 | 아래 양측 연결 X=220~1210 → x=[-11.2,8.6]; 위 천장 연결 X=480~1100 → x=[-6,6.4]. 아래 Graph는 중앙 발판 아래를 지나고 좌우 경사/선반 진입을 준비한다. 각각 한 연속 Domain이며 G 축 X=1230~1290에는 Graph를 넣지 않는다. |
| 중력 / 대기 | 기본 DOWN. 오른쪽 G 축의 Y=460→225를 비워 UP 후 오른쪽 천장에 착지한다. 중앙, 왼쪽 변형 Ground 중심, 오른쪽 (900,500)/(1260,480), 천장 양끝은 Orbit 위험 범위 밖의 대기 후보. 중앙→좌/우→중앙 왕복을 실제 입력으로 확인했다. 왼쪽 낮은 Ground 폭은 B2에서 180→160px로 줄여 인접 Ground와 40px 틈(30px Player에 총 10px 여유)을 확보했다. 위 Domain 끝 1100은 검증 경로 후보이며 자유 Domain 사용을 제한하지 않는다. |

오른쪽 먼저 C4/적분/G를 보유하고 중앙으로 돌아와 왼쪽 미분/수집을 하는 순서와, 왼쪽 먼저 수집/변형 뒤 오른쪽으로 가는 순서를 모두 검증한다. G 사용은 오른쪽 천장에서 왼쪽 Exit로 넘어가는 시점에 선택한다. 전체 수집은 Orbit 위/아래 경로와 C2/C3 재진입을 추가하고, 쉬운 Clear는 선택 Coin을 생략한다. 미분 또는 적분/C로 아래 Graph를 고정 발판에서 바꾸는 대안과 초기 곡선/추가 Graph 대안을 유지한다. 특정 함수나 두 변형 모두의 소비는 강제하지 않는다.

**B2 검증:** 중앙에서 양측 진입/복귀, 음수 X의 C1~C3/미분 실제 접촉, 좌우 먼저 시작하는 두 순서, Orbit C4/C5 대기·우회와 안전 Ground, 변형 후 지지/재개, G 축/천장 연결 640px 구간·C8 복귀, 2/3 Graph와 직선/상수식 우회·쉬운 Clear/전체 Coin·attempt 복원. 중앙 Spawn/발판이 초기 Graph와 겹치거나 즉시 Exit에 닿지 않게 확인한다.

### Stage 16 — 왼쪽 UP, 오른쪽 DOWN, 중앙 상단 귀환

| 요소 | 배치 초안 |
| --- | --- |
| Spawn / Bounds | (780,375), 수학 (0,3.7). 전용 Bounds 안 중앙 안전 Ground에서 시작. Stage 15 전체 좌표 이동이 아니라 좌측 중력 출발·우측 복귀·중앙 최종 목표 구조다. |
| Ground | 중앙 (780,405)/(220,30); 왼쪽 관찰/변형 (570,470)/(120,30), G1 (260,510)/(200,30); 왼쪽 천장 (300,210)/(200,30), 위 대기 (560,210)/(100,30), 위 오른쪽 대기 (1040,170)/(100,30), G2 천장 (1280,210)/(280,30); DOWN 착지 (1260,500)/(180,30), 오른쪽 사전 수집 (1080,550)/(120,20); 중앙 최종 Goal (780,235)/(160,30). |
| Coin 9개 | 왼쪽 C1 (190,470), C2 (520,525), C3 (450,330); 천장 C4 (300,240), C5 (650,240), C6 (940,300), C7 (1300,240); 오른쪽 C8 (1320,465), C9 (1080,505). 음수 X 수집과 양의 X 수집을 독립 왕복 분기로 제공한다. |
| Item / Exit | 미분 (580,430), 적분 (1080,515), G1 (260,470), G2 (1260,240). G는 기존 Item 2개 누적/소비. Exit (780,190), 중앙 Goal 위. 시작 Ground와는 높이/지지가 달라 평지 점프만으로 바로 도달하는 배치를 피한다. |
| Hazard | **Orbit 1개 재사용**: 중심 (450,350), 반지름 65, 주기 6초. 왼쪽 높은 C3 접근에 적용. **Blink 1개 신규 도입**: A (650,240), B (940,300), C (1200,440)를 고정 순환; A/B는 위 Graph의 높이/출발 대기, C는 DOWN 이후 오른쪽 회수·귀환 순서에 의미를 준다. 다른 새 Hazard/추가 MovingHazard는 넣지 않는다. |
| Domain 후보 | 아래 양측 X=360~1180 → x=[-8.4,8]; 위 X=400~1140 → x=[-7.6,7.2]; 마지막 귀환 X=650~1200 → x=[-2.6,8.4]. 세 역할은 서로 다른 연속 Domain이다. 위 Graph는 중앙 Goal 아래(Y≥280 후보)를 통과하고, 마지막 Graph는 Goal 상단(Y≤220 후보)으로 접근해 DOWN 착지한다. 같은 X 영역에서 두 Graph의 지지/중력 간섭과 초기 상승 우회를 검사한다. |
| 중력 / 대기 | G1 축 X=230~290/Y=495→225에서 UP, G2 축 X=1230~1290/Y=225→485에서 DOWN. 세 Domain은 두 축을 침범하지 않는다. 왼쪽 G1/관찰 중심은 Orbit 밖, (560,240)/(1040,240)/(1260,470)은 Blink 위험 지점과 떨어진 대기 후보. 중앙 최종 Goal이 G1 축을 막지 않는다. |

오른쪽 먼저 적분/C8/C9를 보유한 뒤 중앙→왼쪽 수집/G1로 가는 순서와 왼쪽 먼저 수집 후 중앙으로 돌아와 오른쪽을 준비하는 순서를 허용한다. 주경로는 왼쪽 G1에서 UP→음수 X 천장→Blink A/B 관찰하며 우측 G2→DOWN 착지→남은 오른쪽 Coin→중앙 상단 Goal 귀환이다. 전체 수집은 Orbit 높이 분기와 B/C 경고 창을 고려하고, 쉬운 Clear는 선택 Coin을 생략한다. 한 번의 UP 이동에서 모든 순서를 강제하지 않고 G 사용 전 양측 분기를 완료하거나 DOWN 후 오른쪽을 회수할 수 있게 한다.

변형은 (580,470)/(1080,550) 또는 DOWN 착지 Ground에서 선택한다. 초기/귀환 Graph에 미분 또는 적분/C를 쓰는 후보와 3개 초기 Graph/4번째 여유 경로를 비교한다. G 0/1개·다른 중력·직선/상수식의 자유 풀이도 샘플 검토하며 강제 정답으로 막지 않는다.

**B3 검증:** 양쪽 사전 수집 순서·중앙 복귀, G 2개 보유/소비/취소, G1/G2 통로의 실제 Collision·착지, Orbit 높은 Coin 후 안전 복귀, Blink A/B/C 전 지점의 경고 관측·활성 순간 겹침·비활성 접촉, UP 이동 중 경고 탈출/대기, DOWN 후 C9 낮은 분기와 중앙 Goal 상단 착지, 초기 직접 점프 Clear 우회 및 3/4 Graph 점수·전체 Coin/쉬운 Clear·Death/R 복원. Blink 창을 놓쳐도 안전 Ground에서 다음 주기를 기다릴 수 있어야 한다.

### 난이도 차이와 구현 판정

13의 연속 천장·한 번 UP 전환에서, 14는 분리 천장 연결과 전환 전 수집 복귀를 추가한다. 15는 중앙에서 좌우 수집 순서를 선택하고 Orbit의 위/아래 경로를 계획한 뒤 반대편 천장 Exit로 이동한다. 16은 좌우 준비 순서에 왼쪽 UP→오른쪽 DOWN→중앙 상단 귀환과 고정 순서 Blink의 경고 창을 더한다. 이동 위험을 무작정 늘리기보다 경로/순서/효율 의존성이 **13 < 14 < 15 < 16**이 되도록 설계했다. 이는 목표이며 체감 난이도 순서는 Batch C/G에서 판단한다.

B1~B3에서는 각 Stage의 쉬운 Clear·전체 Coin·미분/적분/미사용 후보와 직선/상수식 우회 샘플을 실제 입력으로 검증한다. Domain OFF/ON, Graph 끝점±샘플 간격, 전환 통로의 Collision 여유, Hazard 왕복 끝점/Player 크기를 포함한 sweep, 실제 이동/점프/착지와 Bounds를 확인한다. 고정 Ground라도 Graph 겹침으로 안전하지 않을 수 있으므로 지지/끼임·변형 후 재개를 검사한다. 후보가 실패하면 해당 배치/검증 입력만 최대 2회 보완하고 남은 실패를 보고한다. 구현·자동 물리 성공·사용자 직접 확인을 구분한다.

## Batch B1 — Stage 14 구현 / 물리 자동 검증 (C에서 잔여 완료)

처음에는 후반 Hazard 접촉으로 전체 경로 검증을 중단했으나, 사용자 지정 Batch C에서 배치 변경 없이 실제 입력을 보완했다. 천장 점프 출발 X=1265→1230으로 바꾸고 Hazard가 왼쪽으로 간 뒤 C7을 회수해 Exit에 접촉한다. **7/7 Coin·2 Graph Clear 100점**, 쉬운 **5/7 Coin·2 Graph Clear 80점** 및 Death/R/Pause·Save 검증 PASS. 쉬운 점수는 Coin 총수=7로 계산했다. 초기 실패와 최신 명령/결과는 [STATUS.md](STATUS.md)를 따른다. 남은 체감 항목은 아래 C/G에 포함한다.

## Batch HZ1 — Orbit 구현 / 공통 상태 검증 (완료)

2026-10-04 [Orbit Script](scripts/orbit_hazard.gd)/[Scene](scenes/orbit_hazard.tscn)을 MovingHazard 상속으로 추가했다. 중심·반지름·시작 각도·방향·주기, 실제 접촉 Death, EDIT 충돌 비활성, PLAY 이동, Pause/Item Preview/Clear 정지, Death/R 초기화와 World/Map Preview 궤도를 단독 fixture에서 검증했다. 초기 실패는 테스트의 Death 후 attempt 번호 갱신 누락으로 1회 보완 후 PASS. 기존 Hazard 상태/기존 Stage 경로·fix 회귀, parse와 fixture 로딩 PASS. 환경 로그/인증서/editor settings 오류는 STATUS에 구분 기록했다. Stage 14/Player/Graph Physics 변경 없음.

남은 것은 B2 배치에서 Spawn/대기 발판의 실제 안전 여유, 궤도 가독성(창 크기/Preview), 속도/방향 예측과 플레이 체감이다. 공통 자동 PASS가 Stage 15 물리 경로·체감 난이도 성공을 뜻하지 않는다. HZ1 당시 Blink·Stage 15/16은 미구현이었다. 이후 Stage 15 B2 결과는 아래와 STATUS를 따른다.

## Batch B2 — Stage 15 구현 / 물리 자동 검증 (완료)

2026-10-04 Stage 15 Scene/Resource와 15개 Main/Select/Progress 등록을 구현했다. Spawn (780,390)·음수 X 좌측 수집/미분·우측 적분/G·Orbit (1080,390)/65px/6초·왼쪽 천장 Exit·추천/최대 2/3을 유지했다. 왼쪽 낮은 Ground 폭만 180→160px로 줄여 Coin 아래 접근 틈을 확보했다.

초기+최대 2회 보완 후 좌/우 먼저 시작하는 두 실제 입력 경로 모두 중앙 발판 복귀·8/8 Coin·2 Graph Clear 100점 PASS. 3 Graph 전체 수집 Clear 90점, 쉬운 2 Graph Clear 6/8 Coin·83점 PASS. 안전 Ground Orbit 대기/우회·적분/C 후 경로 사용·UP 천장 착지/연결, 별도 미분 Apply/소비·Death 수식 복원·Pause·R/중력/Orbit reset·13/14개 Save 기록 보존과 15 기록 재로드 PASS. 미분은 왼쪽 분기/상태 검증이며 미분 적용 전체 Clear의 별도 증거는 없다. 세 번째 Graph는 동일 경로에 여유 Graph를 추가한 실제 효율 점수 검증이다. 모든 상세 입력/검사/제한은 [STATUS.md](STATUS.md)를 따른다.

관련 Orbit/기존 Hazard 상태·기존 1/9/13 경로·fix/UI/15번째 Card Focus 회귀, parse/Scene 로딩 PASS. 남은 것은 궤도/대기·탈출 체감과 좌우 순서·수집/변형 가치·13~15 체감 난이도의 사용자 직접 확인이다. Stage 1~14 배치와 Player/Graph Physics는 보존했고 B1 전체 경로는 보류를 유지한다. B2 당시 Blink/Stage 16/Audio는 시작하지 않았다. Blink의 이후 구현은 HZ2 기록을 따른다.

## Batch HZ2 — Blink 구현 / 공통 상태 검증 (완료)

2026-10-04 [Blink Script](scripts/blink_hazard.gd)/[Scene](scenes/blink_hazard.tscn)을 MovingHazard 상속과 기존 접촉/reset 계약으로 추가했다. Scene 고정 A→B→C, 숨김 1.5초→경고 1초→활성 1.25초, 실제 충돌 활성 구간, 잔여 신호 방어와 활성 순간 이미 겹친 접촉을 단독 fixture로 검증했다. 공통 Entity는 Blink 내부에서 재사용하며 World의 A/B/C·NEXT·경고 윤곽/기호/카운트다운과 정적 Map Preview 전체 지점/순서를 표시한다.

초기 테스트 대기 한도가 숨김+경고보다 짧았던 것을 1회 보완한 뒤 전체 PASS. EDIT/PLAY·Pause/Item Preview/Clear·Death/R hidden A 초기화, 기존 Orbit/Hazard 및 Stage 15 두 순서/전체 수집/점수/상태 회귀, parse/Scene 로딩 PASS. 상세 명령·환경 제한은 [STATUS.md](STATUS.md)를 따른다.

남은 것은 Stage 16 배치에서 경고/활성의 실제 구분과 작은 Preview/창 크기 가독성, A/B/C·NEXT 예측, UP 이동 및 경고 1초의 대기/탈출 여유를 사용자 직접 플레이로 확인하는 일이다. Stage 16은 미구현이며 Stage 15/Orbit 배치·Player/Graph Physics는 보존했다.

## Batch B3 — Stage 16 구현 / 물리 자동 검증 (완료)

최종 재개에서 [Stage 16](stages/stage_16.tscn)의 UpperWaitB만 **(1040,210)→(1040,170)**으로 40px 올렸다. 크기 100×30·X 범위는 유지하며 마지막 DOWN 점프의 천장 간섭을 제거했다. 이전 LeftWait 10px 이동은 유지하고 다른 Ground/Coin/Item/G/Hazard/Exit·추천/최대 3/4·중앙 Spawn 컨셉은 그대로다. Physics/Stage 1~15/Orbit/Blink/Preview Grid 변경 없음.

[실제 입력 검사](tests/stage_16_validation.gd)에서 좌/우 두 시작 순서 모두 중앙 복귀·G1 UP·Orbit 수집·Blink A/B/C 통과/안전 대기·G2 DOWN·중앙 Goal/Exit 실제 접촉까지 **9/9 Coin·3 Graph Clear 100점** PASS. 4 Graph 9/9 Clear 93점, 미분/적분 적용 3 Graph 9/9 Clear 100점, 쉬운 3 Graph 7/9 Clear 84점도 PASS. Clear에서 두 Hazard 정지·실제 R의 EDIT/Coin/Item/중력/수식/Hazard 복원, 별도 Death/Pause/reset, 저장/Preview·기존 관련 회귀·parse/Scene/링크/diff 확인 완료. 이번 재개의 첫 배치 보완에서 통과해 추가 보완은 하지 않았다.

B3 자동 검증은 완료이며 남은 것은 C/G에서 사용자 직접 플레이로 좌우 준비/중력 전환·Orbit/Blink 경고와 점프/탈출 여유·난이도를 판단하는 일이다. 테스트 수식/Domain은 가능한 샘플이며 강제 정답이 아니다. 상세 수식·명령·환경 제한은 [STATUS.md](STATUS.md). B1 잔여 검증은 이후 사용자 지정 Batch C에서 완료했다. 다음 Batch를 자동 진행하지 않는다.

### B1~B3 공통 완료 조건

- 대상 Stage Scene/Resource와 기존 Main 목록·Stage Select·Progress의 최소 등록을 함께 처리한다. Batch별 등록 수와 마지막 Stage Next 처리를 일치시키고 13개 기준 저장의 기존 기록 보존을 확인한다. 필요한 기존 테스트 기대값만 갱신한다.
- Player 좌표/속도나 Coin/Exit 상태를 강제로 바꾸지 않는 실제 입력 경로로 Clear/전체 Coin을 확인한다. Graph·Domain·Item·점수 및 검증한 대안/우회 샘플을 기록한다.
- 실제 Segment 경사·Player 크기·점프·Graph 끝점·Bounds를 확인하고 기존 Physics/Collision 구조를 유지한다.
- EDIT/PLAY, Death는 PLAY Respawn, R은 수식 복원 후 EDIT 복귀, Coin/Item/중력/Hazard reset, Pause/Clear/Next와 추천 수 기반 점수를 검사한다.
- 관련 기존 회귀·parse/Scene 로딩·diff 검사를 수행한다. 오류 수정/재검증은 [AGENTS.md](AGENTS.md)의 최대 2회를 따르고 실패 시 남은 오류·재현·미완료 범위를 기록한다.
- 직접 확인할 점프/착지/Hazard 여유·난이도·UI 항목을 남긴다. 자동 PASS를 체감 난이도 검증으로 취급하지 않는다.

## Batch C — 후반 난이도 연결 / 콘텐츠 확정 (구현·자동 검증 완료)

Stage 10~16의 쉬운 Clear·전체 Coin·추천 Graph 수·Item/Domain/Hazard 역할을 실제 입력 표본으로 비교했다. B1 C7/Exit 잔여까지 완료했고 [Stage 12](stages/stage_12.tres)의 제목만 “경로 합류 퍼즐”로 바꿨다. Stage 배치/추천 수, Player/Graph Physics와 완료된 Preview Grid는 유지한다. 비교 결과·정확한 점수·제한은 [STATUS.md](STATUS.md), 추가 표본은 [Cycle 검사](tests/late_stage_cycle_validation.gd)를 따른다.

13→14는 연속 천장/1 G에서 분리 Domain·선반 회수·2 Graph로, 15는 중앙 좌우 왕복/Orbit·변형 계획으로, 16은 2 G·Blink·중앙 상단 귀환/3 Graph로 공간·순서 설계 부담이 증가한다. 이 구조상 근거로 현재 콘텐츠를 고정하되 **실제 13<14<15<16 체감 순서는 미확정**, 특히 14의 빠른 Hazard 접근이 15보다 어렵게 느껴질 가능성이 있다. 직선/상수+반복 점프 표본은 10/11에서 부분 Clear만 성공했고 12~16 전체 Clear는 성공하지 않았다. 모든 우회가 불가능함을 증명한 것은 아니며 낮은 점수 Clear를 이유로 수식 자유도를 제한하지 않는다.

남은 사용자 직접 플레이: 10/11의 기본 Clear와 전체 수집 차이·적분 가치, 12의 1 Graph 효율/선반/변형 대안, 13 G/음수 X·14 gap/C7 Hazard 창·15 좌우 선택/Orbit·16 두 중력 전환/Blink/마지막 점프 체감 및 14↔15 난이도 비교. G에서 재현된 불편만 다시 조정한다. 콘텐츠 구현/자동 검증 오류는 해소되어 다음 별도 요청 범위는 D Audio 최소 설계다. 이번 Batch에서 Audio나 다음 Batch를 자동 진행하지 않는다.

## Batch D — Audio 최소 구성 / Audio Settings 설계 (완료, 미구현)

2026-10-04 Repository 조사: [Home](scripts/home.gd)와 [Stage Select](scripts/stage_select.gd)는 Scene을 교체하며 지속 Root/Autoload가 없다. [project.godot](project.godot)에 Audio Bus 설정이 없고 코드/Scene의 AudioStreamPlayer·AudioServer 연결도 없다. [Kenney Sounds](assets/ui/kenney_ui/Sounds)는 click-a/b, switch-a/b, tap-a/b의 OGG 6개이며 현재 import는 loop=false다. [원문 License](assets/ui/kenney_ui/License.txt)는 UI Pack 2.0 CC0다. 아래는 구현 결정이며 이번 Batch는 문서만 변경했다. 청취 적합성/실제 AudioServer 적용은 E/G에서 확인한다.

### 파일과 이벤트 연결

모두 **OGG Vorbis**로 통일한다. 아래 외부 파일은 아직 없으며 사용자가 준비한다. Kenney 파일은 기존 경로에서 직접 사용하고 복사/이름 변경하지 않는다. dB는 AudioStreamPlayer의 **초기 clip gain**이며 Bus 기본값과 별개다. 최종 균형은 실제 장치 청취로 조정한다.

| 소리 | 파일 / 출처 | 기존 연결 위치 / 성공 조건 | 초기 clip gain |
| --- | --- | --- | --- |
| 메뉴 BGM | `assets/audio/bgm/menu_loop.ogg` / 외부 | Home 및 Stage Select `_ready()`에서 같은 메뉴 트랙 요청 | -12 dB |
| Gameplay BGM | `assets/audio/bgm/gameplay_loop.ogg` / 외부 | GraphEditor `_ready()`에서 요청. Stage 1~16·EDIT/PLAY 공통 | -12 dB |
| UI 확인 | `assets/ui/kenney_ui/Sounds/click-a.ogg` / Kenney | Home Start/Settings/종료 Dialog, Select PLAY/BACK/Card 클릭, Editor의 기존 확인/취소·Pause/Clear 버튼, Settings MUTE/BACK의 실제 허용된 행동 handler | -10 dB |
| Jump | `assets/audio/sfx/jump.ogg` / 외부 | [Player](scripts/player.gd) `_physics_process()`의 착지/끼임 지지 검사 후 실제 점프가 승인되는 분기. 입력 감지 자체에는 연결하지 않음 | -8 dB |
| Coin 획득 | `assets/audio/sfx/coin_pickup.ogg` / 외부 | [Coin](scripts/coin.gd) `_on_body_entered()`의 PLAY/collected 검사와 `add_coin` 처리 후 1회 | -10 dB |
| Item 획득 | `assets/ui/kenney_ui/Sounds/tap-b.ogg` / Kenney | [MathItem](scripts/math_item.gd) `_on_body_entered()`에서 `add_math_item` 성공 및 collected 확정 후 1회 | -10 dB |
| Item 적용 | `assets/ui/kenney_ui/Sounds/switch-a.ogg` / Kenney | [GraphEditor](scripts/graph_editor.gd) `_commit_math_item`, `_apply_integration_preview`, `_apply_gravity_selection`의 적용/소비 성공 후 각각 1회 | -8 dB |
| Death | `assets/audio/sfx/death.ogg` / 외부 | GraphEditor `respawn_player()`의 `is_play_active()` 승인 후 transition_pending 설정 시 1회. Player/Hazard마다 추가 재생하지 않음 | -6 dB |
| Respawn | `assets/audio/sfx/respawn.ogg` / 외부 | `_finish_respawn()`의 두 physics frame 이후 실제 PLAY 재활성 완료 시 1회 요청. 최초 Spawn/R/Retry에는 재생하지 않음 | -10 dB |
| Clear | `assets/audio/sfx/clear.ogg` / 외부 | `clear_stage()`의 승인 및 stage_cleared 확정 후 1회. `_finish_clear()`/Exit에서 중복 재생하지 않음 | -6 dB |

UI는 Button.pressed와 직접 키보드 호출이 합류하는 행동 handler 한 곳에 연결한다. Stage Card의 focus_entered/Preview 갱신·잠긴 PLAY·disabled 버튼·키 repeat·Slider 이동은 무음이다. Item Apply 성공은 전용 SFX만 재생하고 UI 확인음을 겹치지 않는다. 실패한 적용/Preview/Cancel에서는 Item 적용음이 없다. `coin_count_changed`는 reset 시 0도 emit하므로 Coin SFX 연결에 쓰지 않는다. Jump에는 승인 지점의 작은 재생 호출만 추가하고 이동/Graph 물리는 바꾸지 않는다.

### 재생 수명과 상태 정책

- Scene 교체 사이에 유지할 **작은 Autoload Node 하나**를 E에서 `scripts/game_audio.gd`로 추가한다. BGM AudioStreamPlayer 1개와 고정 SFX 8종별 Player(각 max_polyphony=1)를 보유하고 트랙 요청·SFX 요청·설정 load/save/apply만 담당한다. 이벤트 검색/범용 Event Bus/새 Manager 계층·동적 음악·공간 음향은 만들지 않는다. Settings는 별도 Panel Scene/Script이며 이 Node를 재사용한다.
- BGM은 loop=true. 같은 트랙 요청은 현재 재생을 유지한다. Home↔Select는 끊지 않고, 메뉴↔Gameplay만 기존 트랙 stop→stream 교체→play하여 동시에 한 곡만 재생한다. Stage Next/load·EDIT↔PLAY·Death·R·Retry·Clear에서는 Gameplay BGM을 처음부터 다시 시작하지 않는다. Quit은 종료와 함께 중단한다. Fade/ducking은 넣지 않는다.
- 공통 Audio Node는 PROCESS_MODE_ALWAYS. **Pause/Item Preview/Settings/Clear에서도 BGM은 계속** 재생한다. Pause/Preview 진입은 기존 Gameplay SFX tail을 중단하며 World의 상태 검사로 새 Jump/Coin/Item 획득/Death를 차단한다. UI 확인은 일시정지에서도 허용하고, Item 적용은 실제 적용/재개 성공 시 허용한다. Clear는 Gameplay tail을 정리하고 Clear SFX 1회를 재생한다. Hazard 위상/물리 pause 계약은 그대로다.
- Death에서 기존 Gameplay tail/대기 Respawn을 취소하고 Death 1회. Respawn 완료가 Death 소리보다 빠르면 현재 Death의 finished 뒤에 Respawn을 **최대 1건만** 재생한다(물리 Respawn은 지연하지 않음). Pause/Preview·R/Retry·Clear·Next/Scene 이탈은 대기 Respawn을 취소해 이전 attempt 소리가 뒤늦게 나오지 않게 한다. R/Retry에는 별도 Respawn/Death 음을 넣지 않는다.
- Audio 정리는 승인된 상태 전환 지점에서 구분한다. Death 내부에서도 호출하는 공통 `reset_attempt_state()`에 모든 소리를 중단하는 처리를 넣어 Death 음까지 잘라버리지 않는다. R/Retry/Next 등에서만 해당 tail/대기 요청을 취소한다.
- 각 SFX는 loop=false. 동일 종류는 중첩하지 않고 최신 유효 사건으로 재시작한다. 같은 frame의 같은 종류 요청은 한 번으로 합친다. Coin/Item collected 및 기존 transition_pending/stage_cleared를 그대로 중복 방어에 활용한다. 다른 종류는 겹칠 수 있으나 Death/Clear의 우선 정리 정책을 적용한다. Scene 이탈 시 World SFX·대기 요청을 정리하며 UISFX 확인 tail은 지속 Node에서 끝까지 재생한다.

### Audio Bus / 저장 / Settings

- E에서 `default_bus_layout.tres`를 추가한다. **BGM → Master, SFX → Master, Master → 출력**. 세 Bus 외 추가 Bus/Effect는 없다. 기본 **MASTER=80, BGM=50, SFX=80, MUTE=false**. clip gain과 Master/하위 Bus gain이 함께 적용된다.
- Slider는 정수 0~100/step=1, 값 숫자를 함께 표시한다. 변경 즉시 Bus 이름으로 index를 찾아 `AudioServer.set_bus_volume_db(index, linear_to_db(value / 100.0))`를 적용한다. 0은 해당 Bus mute로 처리하여 log(0)을 피한다. Master mute 조건은 `MUTE 또는 MASTER=0`; BGM/SFX=0은 각각 자기 Bus만 mute한다. MUTE는 볼륨 숫자를 보존하며 해제 시 복원한다. MUTE 상태에서 Slider를 바꿔도 전체 mute는 유지된다.
- `ConfigFile`로 **`user://audio_settings.cfg`**, `[audio]`의 `schema_version=1`, `master`, `bgm`, `sfx`, `muted`만 저장한다. [Stage Progress](scripts/stage_progress.gd)의 `user://stage_progress.cfg`와 완전히 별개이며 Progress 코드/파일을 변경하지 않는다. 시작 시 첫 소리 전에 load/apply. 누락/잘못된 값은 기본값, 유한 숫자는 0~100 clamp. 저장 실패는 현재 세션 적용을 유지하고 경고만 기록한다.
- 볼륨은 즉시 적용하고 0.25초 debounce로 저장한다(일시정지 중에도 동작). drag 종료·MUTE·BACK/ESC·정상 Quit에서는 pending 값을 바로 저장한다. BACK은 취소가 아니며 조정값을 유지한다. 재실행 복원·mute 중 값 유지·0/100·잘못된 cfg·저장 실패를 E에서 검증한다.
- E의 `scenes/audio_settings.tscn` + `scripts/audio_settings.gd`는 **MASTER/BGM/SFX Slider 3개, MUTE toggle, BACK**만 가진 Modal Panel이다. Home Start 아래 AUDIO SETTINGS 버튼으로 열고, Pause의 RESUME/RESTART/STAGE SELECT 사이에 AUDIO SETTINGS를 추가해 **같은 Panel**을 재사용한다. Home 진입 시 Settings 버튼으로, Pause 진입 시 Pause Settings 버튼으로 Focus를 복원한다. Pause에서 닫아도 Tree는 paused=true를 유지하고 RESUME에서만 재개한다.
- [UI_GUIDE.md](UI_GUIDE.md)의 Navy/Mint·기존 버튼/Theme/Focus를 적용한다(Home 노란 Focus, Pause 민트 2px Focus). Panel은 호출 화면 Theme를 받는다. 1280×720에 세 Slider/숫자·MUTE/BACK이 잘림 없이 보여야 한다. 처음 MASTER Focus, Tab/Shift+Tab과 명시적 상하 Focus 순서, 좌우 Slider 조절·Enter/Space 버튼, ESC=BACK. 배경 입력을 차단하고 Settings ESC를 먼저 소비하여 Home 종료 Dialog/Pause 해제가 같이 실행되지 않게 한다. Home 기존 최초 Start Focus는 유지한다. 그래픽/키 설정 탭·테스트 소리 버튼은 추가하지 않는다.

기술 근거는 Godot 공식 [AudioServer](https://docs.godotengine.org/en/stable/classes/class_audioserver.html), [ConfigFile](https://docs.godotengine.org/en/stable/classes/class_configfile.html), [AudioStreamPlayer](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer.html) API와 현재 코드 상태 검사를 대조했다. 실행 검증은 E에서 설치된 Godot 4.7.2로 수행한다.

### 사용자가 준비할 파일 / 출처 기록

위 표의 외부 **7개 OGG**를 정확한 경로/이름으로 준비한다. BGM 2곡은 보컬 없이 반복 청취에 적합한 메뉴/퍼즐 음악, 45~120초의 매끄러운 loop를 권장한다. SFX는 단발 Jump 0.1~0.3초·Coin 0.1~0.4초·Death 0.1~0.4초·Respawn 0.1~0.4초·Clear 0.6~1.5초를 기준으로 한다. 확정 길이는 재생 중복/Death→Respawn 청취 확인으로 판단한다. MP3를 섞지 않고, 잘림/clipping/긴 무음 없는 파일을 사용한다.

사용자는 각 파일의 제작자·원본 출처 URL·라이선스/원문도 제공한다(직접 제작이면 제작자와 사용 허가). 졸업작품 Build 재배포 가능한 CC0 또는 attribution을 보존할 수 있는 CC BY를 우선한다. E에서 `assets/audio/README.md`에 실제 파일명/역할/제작자/출처/라이선스/가공 여부/필요 credit를 기록하고 원문은 `assets/audio/licenses/<source-id>-LICENSE.txt`에 보존한다. Kenney는 기존 License 원문을 참조해 기록한다. 이번 Batch는 폴더·README·Audio를 생성하지 않는다.

## Batch E — Audio 적용 / Audio Settings (구현·관련 자동 검증 완료)

2026-10-04 [Audio 목록/License](assets/audio/README.md)에 선정 원본·프로젝트 경로·제작자/CC0·해시 기록을 보존했다. 메뉴 Cozy Puzzle Stage Select 100 BPM, Gameplay Magic Puzzle In-Game 1 110 BPM을 사용한다. Cozy In-Game 118 BPM은 미사용/미복사. ZIP에서 pluck_001/glass_001/open_001/confirmation_004 및 impactSoft_heavy_000만 추출해 Jump/Coin/Respawn/Clear/Death로 이름을 바꿨다. UI/Item 획득/적용은 기존 click-a/tap-b/switch-a 재사용. 보존 파일/License와 원본 해시 일치를 검사하고 사용자 지시에 따라 audio_inbox/ZIP/OGG/import를 삭제했다.

[GameAudio](scripts/game_audio.gd) 작은 Autoload Node의 BGM 1 Player/SFX 8종 Player, [Bus](default_bus_layout.tres)의 Master/BGM/SFX, 기본 80/50/80·MUTE OFF를 구현했다. [공용 Settings](scenes/audio_settings.tscn)/[Script](scripts/audio_settings.gd)는 Home/Pause에서 열고 Slider/숫자·MUTE/BACK·즉시 적용·별도 cfg/debounce 저장·ESC/Focus 복원·Pause 유지를 처리한다. 일반 실행은 `user://audio_settings.cfg`, 검증은 `.godot` 별도 경로를 사용한다. Coin reset signal은 재생에 쓰지 않고 승인 Jump/접촉/Item Apply/Death/Respawn/Clear 및 UI 행동 지점에서 재생한다. Physics/Collision/배치 변경은 없다.

[Audio 검사](tests/audio_validation.gd)에서 Home↔Select 음악 유지/Gameplay 전환, Pause/Resume/Settings·0/100/즉시 gain/MUTE·keyboard/mouse·cfg malformed fallback/clamp/별도 프로세스 복원, Death→Respawn·실제 R·실제 Stage 10 적분 경로 4/4 Coin+Clear 100점·Clear Retry·SFX 사건/중복 억제 PASS. 기존 UI/Home/ESC/post-play·Orbit/Blink·Stage 15/16 전체 경로/상태·Preview Grid와 parse/Scene 로딩 PASS. standalone 검사 초기 Autoload 식별자 문제는 Root Node 접근으로 보완했고 기존 Pause 검사 3개 기대값만 4개/Settings 탐색으로 갱신했다. 1280×720 실제 Home/Pause Panel 렌더 및 입력 검사 PASS. 로그/잔여 종료 경고 등 정확한 범위는 [STATUS.md](STATUS.md).

남은 범위: 실제 장치에서 두 곡 적합성/loop 경계·볼륨 균형·Jump/Coin/Item 식별·Death→Respawn 간격·Clear/반복 피로·MUTE 체감, 다른 창 크기의 Settings Focus/가독성을 G에서 확인한다. 이번 E는 청취 품질 완료나 F 전체 Regression 완료를 선언하지 않는다. 다음 Batch를 자동 진행하지 않으며 commit/push 없음.

## Batch F — 전체 Regression

Stage 1~16 로딩·실제 Clear/전체 Coin 경로와 관련 기존 테스트를 실행한다. Parser/미분/적분, Graph Add/Edit/Delete/Domain·표시/Collision, 이동·점프·경사/중력, Hazard·Death/R·Item 복원, Home/Stage Select/해금/Save, Clear/Pause/Focus·키보드/마우스·EDIT Count 및 Audio 상태를 확인한다.

완료 조건: 실행 검사·성공/실패·환경 오류·미실행 범위를 STATUS에 구분해 기록한다. 기존 save fixture로 실제 사용자 진행도를 보호한다. 신규 세 Stage의 도달 가능성 근거와 기존 Stage 회귀를 확보한다.

## Batch G — 사용자 직접 플레이

사용자가 Stage 1~16을 플레이하며 특히 10~16 난이도 연결, Clear/전체 Coin·Graph 수, Item 가치·우회, 경사·점프·착지·Hazard 여유, 불합리하거나 재미없는 구간을 기록한다. 실제 창 크기/전체 화면의 한글·Focus·Workspace/Help와 Home ESC도 확인한다. BGM/SFX 균형·반복 피로·Pause/전환·음량 제어는 실제 장치로 청취한다.

완료 조건: 직접 플레이 결과와 재현 가능한 문제 목록이 있다. 자동 검증으로 사용자의 확인을 대신하지 않는다.

## Batch H — 최종 Polish / Build Readiness

Batch G에서 재현된 문제만 최소 수정하고 영향 범위의 회귀를 수행한다. 새 Stage/기능이나 전면 UI 개편을 추가하지 않는다. [GOAL.md](GOAL.md)의 발표 Build 기준에 맞춰 대상 OS·Export 설정·독립 실행·입력/화면/진행도 저장과 대표 시연 순서를 점검한다. Asset 라이선스와 AI 활용 기록을 정리한다.

완료 조건: Build/Presentation 진입 준비 상태·실제 독립 실행 검증·남은 오류/제한을 구분한다. Export 또는 에디터 없는 환경에서 실행하지 않았다면 Build 검증 완료로 선언하지 않는다. commit/push/외부 배포는 별도 사용자 요청이 있을 때만 수행한다.

완료 Batch의 사실은 [STATUS.md](STATUS.md), 작업 요약은 [AI_WORKLOG.md](AI_WORKLOG.md)에 반영하고 CURRENT 문서에는 실제 남은 범위만 유지한다.
