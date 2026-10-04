# Current Plan — Stage 14~16 / Audio / Build Readiness

기준: **2026-10-04 현재 Repository**. 목표는 [CURRENT_GOAL.md](CURRENT_GOAL.md), 기존 검증 근거는 [STATUS.md](STATUS.md)를 따른다. 이전 Cycle은 종료했고 미확인 플레이 항목은 새 전체 Regression/사용자 직접 플레이에서 함께 확인한다.

문서 전환과 **Batch A 설계는 완료**했고 B1 이후는 미착수다. 다음 실행 대상은 **Batch B1 — Stage 14 구현 / 물리 검증**이다. 한 번에 사용자가 지정한 Batch 하나만 수행하고 다음 Batch를 자동 진행하지 않는다. Audio 적용은 Batch E에서 시작한다.

## Batch A — 설계 완료 / B1~B3 구현 기준

2026-10-04 설계만 완료. 아래 수치는 **미구현 배치 초안**이며 Clear·전체 Coin·100점 경로는 아직 실증되지 않았다. B1~B3에서 실제 입력·Collision으로 확인한 뒤 지정 Stage 안에서만 조정한다. 특정 정답 수식은 지정하지 않는다.

### 현재 구현에서 확인한 설계 제약

- [Stage 10](stages/stage_10.tscn)은 낮은 통로 뒤 적분/C 또는 처음부터 곡선 설계, [11](stages/stage_11.tscn)은 수평/수직 Hazard와 대기 발판, [12](stages/stage_12.tscn)는 선반 아래/위 수집과 선택적 미분/적분이다. [13](stages/stage_13.tscn)은 음수 X 시작·G 1개·UP 전환·연속 천장·두 MovingHazard이며 자동 경로 증거는 7/7 Coin·1 Graph Clear다. 신규 Stage는 이 조합 뒤의 경로 연결과 순서 계획을 강화한다.
- [Player](scripts/player.gd)는 Collision 30×30, 이동 250px/s, 점프 450px/s, 기본 중력 참조값 980px/s², 경사 45도 기준이다. 중력 전환은 속도를 초기화한다. 평지 점프의 단순 참고 높이는 약 103px, 같은 높이 이동은 약 230px지만 경사·충돌·프레임·천장 조건을 반영한 도달 보장이 아니다.
- [Graph](scripts/graph_platform.gd)는 0.1 수학 단위 샘플의 실제 Segment Collision이다. Domain은 유한 min<max와 Stage X 범위 내부만 허용하며 Graph 하나에 연속 구간 하나다. 표시/Collision 범위가 같고 일반 PLAY에서 Domain 재편집은 하지 않는다.
- [미분](scripts/math_derivative.gd)/[적분](scripts/math_integration.gd)은 지원 범위가 제한된다. 변형 후보는 상수·일차·다항식 합과 상수배부터 검토한다. 적분은 임의의 이동된 거듭제곱/곱을 모두 처리한다고 가정하지 않는다. 지원 불가 식은 실패/Cancel 대안으로 남긴다.
- [Item 적용](scripts/graph_editor.gd)은 수식을 바꾸며 Domain을 유지한다. 미분/적분은 고정 Ground 위에서 Preview/Apply하고 다음 구간 Graph를 바꾸는 후보를 우선한다. Inventory는 같은 Item 개수를 누적·소비하므로 Stage 16의 G 2개는 기존 기능이다. MovingHazard는 지정 축/거리의 왕복이며 Pause 중 멈추므로 UI 대기 시간으로 위험물 위상을 바꿀 수 없다.

### 좌표·Collision·점수 공통 기준

모든 `(X,Y)`는 **Stage 로컬 픽셀 좌표**, Ground는 **중심 / Rectangle 전체 크기**다. 수학 좌표는 공통 `graph_origin=(120,560)`, `pixels_per_unit=50`, X=[-2,28], Y=[-2,9]로 환산한다: X=120+50x, Y=560-50y. `bounds_use_graph_range=true`의 Bounds는 `Rect2(20,110,1500,550)`이며 기본 중력 DOWN, Spawn=(100,545), spawn_uses_math_coordinates=false를 초안으로 둔다. 실제 Death 범위는 Player 반폭과 기존 death_margin_units=3(150px)만큼 확장되므로 지도 테두리를 즉사선처럼 설계하지 않는다.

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

### Stage 15 — 수집을 끝낸 뒤 경로 변형

| 요소 | 배치 초안 |
| --- | --- |
| Spawn / Bounds | 공통 Spawn/Bounds. |
| Ground | Start (130,580)/(220,40); 통로 지붕/상층 선반 (500,430)/(400,30); 변형 대기 (780,510)/(160,20); G 출발 (980,480)/(160,40); 첫 천장 (1000,210)/(160,30); 출구 천장 (1340,260)/(280,30). |
| Coin 8개 | C1 (260,535), C2 (380,535), C3 (620,535), C4 (600,390), C5 (850,445), C6 (1020,240), C7 (1140,335), C8 (1370,290). C4 재진입과 C7 낮은 천장 gap 경로가 추가 수집 부담. |
| Exit | (1440,290), 둘째 천장 underside. |
| Item | 적분 (250,535), 미분 (680,535), G (980,435) 각 1개. 적분은 초반 보유 후 사용 시점을 선택하고 미분은 통로 끝에서 획득. |
| Static Hazard | (730,550), scale=(0.5,0.75). 선반 끝의 빠른 전진을 제약하되 변형 대기 Ground와 닿지 않음. |
| MovingHazard | H-low: (410,535), Horizontal, distance=240, speed=70; V-entry: (870,410), Vertical, distance=-150, speed=55; H-upper: (1240,290), Horizontal, distance=140, speed=65. |
| Domain 후보 | 아래 X=220~900 → x=[2,15.6]; 천장 X=1040~1240 → x=[18.4,22.4]. 아래 Graph는 수집 완료 후 변형하되 G 통로 X=950~1010까지 연장하지 않는다. |
| 전환/대기 | 변형 Ground X=740~790은 H-low/V-entry sweep 밖 후보. G Ground X=950~1010에서 UP, Y=460→225를 비운다. 첫 천장 X=960~1020, 마지막 천장 X=1420~1450에서 대기. |

쉬운 Clear 후보: 낮은 Coin 일부만 회수→고정 변형 Ground→준비된 Graph 또는 적분/C 연결로 G Ground→UP→높이가 다른 두 천장 연결→Exit. 전체 Coin 후보는 C2/C3를 H-low가 멀어지는 순서로 먼저 회수하고, 오른쪽에서 선반 위 C4에 재진입한 뒤 고정 발판에서 변형한다. C5를 회수하고 V-entry 통과→G→C6→C7를 아래로 점프해 회수→둘째 천장 재착지→C8/Exit.

Item 경로는 초기 낮은 수집 Graph를 적분/C로 다음 상승 경로로 바꾸거나, 미분 가능한 다른 초기 형태를 준비해 같은 고정 발판에서 미분하는 대안이다. 두 변형을 모두 소비하도록 강제하지 않는다. 비미적분 대안은 처음부터 저층·상층 연결을 만족하는 곡선이나 추가 Graph다. Preview에서 대기해도 Hazard 위상은 멈추므로 Apply 후 관찰하고 출발한다.

단순 상수식은 낮은 통로를 쉽게 지나도 상층 C4와 UP 이후 C7/높이가 다른 천장 연결을 함께 해결해야 한다. 일차식+점프+G, 적분된 상수식, 세 Graph 우회도 샘플에 포함한다. 쉬운 Clear 대안은 남기되 단순 왕복만으로 전부 수집되면 B2 안에서 수집 위치·연결 높이를 재검토한다.

**B2 검증:** 낮은 통로 clearance와 H-low 대기/회수, 변형 전 C3/C4 복귀 가능성, 고정 발판 Apply 후 발밑 소실/끼임 없음, 적분 C·미분·미사용 대안 각각, C5/V-entry 경로, G 통로·착지, 두 천장 높이 50px 차이와 120px gap/C7 하강 점프 후 복귀, Pause/Preview 전후 Hazard 위상·2/3 Graph 점수·attempt 복원.

### Stage 16 — UP→DOWN 복귀를 포함한 종합 경로

| 요소 | 배치 초안 |
| --- | --- |
| Spawn / Bounds | 공통 Spawn/Bounds. |
| Ground | Start (130,580)/(220,40); 수집 선반 (430,430)/(260,30); 변형 대기 (600,580)/(100,40); G1 출발 (720,480)/(160,40); 첫 천장 (730,210)/(180,30); G2 천장 (1080,210)/(200,30); DOWN 복귀 (1110,490)/(160,20); 후반 관찰 (1280,470)/(100,20); Goal (1420,360)/(160,40). |
| Coin 9개 | C1 (260,535), C2 (450,535), C3 (460,390), C4 (720,435), C5 (780,240), C6 (900,315), C7 (1060,240), C8 (1240,500), C9 (1370,300). C3/C6/C8은 Clear만 하면 건너뛸 수 있는 수집 분기. |
| Exit | (1440,290), 최종 Goal 위. 기본 DOWN으로 돌아온 이후 Graph 상승/점프로 접근. |
| Item | 적분 (250,535), 미분 (600,535), G1 (720,435), G2 (1100,240). G 2개 모두 기존 gravity Item이고 각 1회 소비. |
| Static Hazard | early (530,550), scale=(0.4,0.75); late (1310,530), scale=(0.4,0.75). 고정 대기 Ground의 안전 면과 분리. |
| MovingHazard | H-low: (330,535), Horizontal, distance=180, speed=65; V-gap: (880,390), Vertical, distance=-120, speed=55; H-late: (1180,410), Horizontal, distance=180, speed=65. |
| Domain 후보 | 초반 X=220~650 → x=[2,10.6]; 천장 X=790~1010 → x=[13.4,17.8]; 후반 X=1170~1480 → x=[21,27.2]. 하나의 Graph에 불연속 Domain을 요구하지 않고 세 역할을 분리한다. |
| 전환/대기 | G1 통로 X=690~750, Y=460→225를 비운다. G2에서 X=1080~1130의 Y=225→480 통로로 DOWN 복귀하며 천장 Graph는 X≤1010, 후반 Graph는 X≥1170으로 간섭을 줄인다. 첫 천장 X=690~750, G2 천장 X=1050~1130, 복귀 Ground X=1070~1120, 관찰 Ground X=1250~1270이 sweep 밖 후보. |

쉬운 Clear 후보: 상층 C3/gap C6/낮은 C8을 생략하고 초반 연결→G1 UP→천장 연결→G2 DOWN→복귀 Ground→후반 관찰 발판→상승 Graph/점프→Goal. 전체 Coin 후보는 G1 전에 저층·상층 C1~C4를 끝내고 천장 gap 아래 C6까지 회수한다. C7/G2를 얻어 DOWN으로 돌아온 뒤 낮은 C8로 내려갔다가 H-late/Static Hazard를 관찰하고 C9/Exit로 상승한다.

Item 경로는 초반 수집 완료 후 고정 (600,580) 발판에서 적분/C 또는 미분으로 G1 접근 Graph를 재사용하고, 필요하면 남겨둔 다른 변형을 DOWN 복귀 Ground에서 후반 Graph에 적용한다. 적분 하나·미분 하나를 서로 다른 Graph에 쓰는 종합 후보와 각각 미사용 후보를 구분한다. 미적분 없이 세 Graph를 미리 준비하거나 네 번째로 수집/상승을 분리하는 대안도 둔다. G1/G2는 주경로의 방향 전환이며, G 미사용·1개·LEFT/RIGHT 우회는 B3에서 자유 풀이 샘플로 확인한다.

상수/직선 한 개가 저층·상층·천장 gap·DOWN 후 낮은 C8·높은 Goal을 동시에 커버하는지 검증한다. G2를 먼저 소비하거나 C6를 건너뛰는 쉬운 Clear 자체는 금지하지 않는다. 전 Coin이 두 단순 직선과 반복 점프로 너무 쉽게 수집되면 신규 Stage 범위 안에서 분기 높이/순서만 재검토한다.

**B3 검증:** 초기 선반 왕복과 두 변형 대상/소비 순서, G1 착지, 160px 천장 gap/C6와 V-gap 타이밍, G2 획득·남은 개수·DOWN 선택/취소/소비, DOWN 통로에서 중간 Graph 충돌 없이 복귀 발판 착지, C8 하강 후 관찰 선반 아래를 지나 오른쪽 끝에서 재상승할 공간·경사/점프 여유, H-late와 C9/Goal 접근, 3/4 Graph 효율·100점 후보와 모든 상태 reset. 잘못된 G 소비는 Death/R의 기존 복원으로 재시도하며 새 rewind 기능을 만들지 않는다.

### 난이도 차이와 구현 판정

13의 연속 천장·한 번 UP 전환에서, 14는 분리 천장 연결과 전환 전 수집 복귀를 추가한다. 15는 낮은 수집→고정 발판 변형→높이 다른 천장 이동의 순서와 서로 다른 Hazard 관찰 시점을 추가한다. 16은 UP 천장 수집 후 DOWN 복귀와 별도 마지막 상승까지 앞서 계획해야 한다. 이동 위험을 무작정 늘리기보다 경로/순서/효율 의존성이 **13 < 14 < 15 < 16**이 되도록 설계했다. 이는 목표이며 체감 난이도 순서는 Batch C/G에서 판단한다.

B1~B3에서는 각 Stage의 쉬운 Clear·전체 Coin·미분/적분/미사용 후보와 직선/상수식 우회 샘플을 실제 입력으로 검증한다. Domain OFF/ON, Graph 끝점±샘플 간격, 전환 통로의 Collision 여유, Hazard 왕복 끝점/Player 크기를 포함한 sweep, 실제 이동/점프/착지와 Bounds를 확인한다. 고정 Ground라도 Graph 겹침으로 안전하지 않을 수 있으므로 지지/끼임·변형 후 재개를 검사한다. 후보가 실패하면 해당 배치/검증 입력만 최대 2회 보완하고 남은 실패를 보고한다. 구현·자동 물리 성공·사용자 직접 확인을 구분한다.

## Batch B1 — Stage 14 구현 / 물리 검증

기존 StageData/Scene/Entity/공통 UI를 재사용해 Stage 14만 구현한다. 실제 입력과 Collision으로 구간 연결, Domain 끝점, 중력 전환 후 착지, Hazard 대기·통과, 전체 Coin/Exit 경로를 확인한다.

## Batch B2 — Stage 15 구현 / 물리 검증

Stage 14 결과를 기준으로 Stage 15만 구현한다. 변형 Preview/Apply/Cancel·적분 C·Item 소비/재개, 수집·이동 순서, 중력 전환과 Hazard 출발 타이밍의 실제 경로를 확인한다.

## Batch B3 — Stage 16 구현 / 물리 검증

Stage 15 결과를 기준으로 Stage 16만 구현한다. 종합 경로의 Clear/전체 Coin·효율 선택, 구간 간 연결과 안전한 관찰·대기 공간을 실제 물리로 확인한다.

### B1~B3 공통 완료 조건

- 대상 Stage Scene/Resource와 기존 Main 목록·Stage Select·Progress의 최소 등록을 함께 처리한다. Batch별 등록 수와 마지막 Stage Next 처리를 일치시키고 13개 기준 저장의 기존 기록 보존을 확인한다. 필요한 기존 테스트 기대값만 갱신한다.
- Player 좌표/속도나 Coin/Exit 상태를 강제로 바꾸지 않는 실제 입력 경로로 Clear/전체 Coin을 확인한다. Graph·Domain·Item·점수 및 검증한 대안/우회 샘플을 기록한다.
- 실제 Segment 경사·Player 크기·점프·Graph 끝점·Bounds를 확인하고 기존 Physics/Collision 구조를 유지한다.
- EDIT/PLAY, Death는 PLAY Respawn, R은 수식 복원 후 EDIT 복귀, Coin/Item/중력/Hazard reset, Pause/Clear/Next와 추천 수 기반 점수를 검사한다.
- 관련 기존 회귀·parse/Scene 로딩·diff 검사를 수행한다. 오류 수정/재검증은 [AGENTS.md](AGENTS.md)의 최대 2회를 따르고 실패 시 남은 오류·재현·미완료 범위를 기록한다.
- 직접 확인할 점프/착지/Hazard 여유·난이도·UI 항목을 남긴다. 자동 PASS를 체감 난이도 검증으로 취급하지 않는다.

## Batch C — 후반 난이도 연결 / Stage 콘텐츠 확정

Stage 10→11→12→13→14→15→16의 Clear와 전체 Coin·Graph 효율 난이도를 각각 비교한다. 역할 중복·급격한 난이도 차이·쉬운 우회·연결 부족을 점검한다.

필요할 때만 Stage 10~13의 Coin/Hazard/Exit/Spawn/Bounds/Hint/추천 수를 소규모 보완하고 관련 물리 경로를 재검증한다. Stage 12의 기존 “최종” 제목도 새 진행과의 불일치를 점검한다. Stage 1~9 재설계나 공통 시스템 확장은 하지 않는다.

완료 조건: 신규 세 Stage의 제작·물리 검증이 끝났고 13 < 14 < 15 < 16의 설계 근거와 직접 플레이 확인 항목이 정리되어 콘텐츠를 확정한다. Audio에 앞서 남은 콘텐츠 오류를 처리한다.

## Batch D — Audio 최소 구성 설계

Batch C 이후 메뉴 1곡/Gameplay 공통 1곡 BGM과 UI 확인·점프·Coin·Item 획득/적용·Death/Respawn·Clear SFX를 설계한다. 기존 Kenney UI Sounds의 적합성, 추가 Asset 출처/라이선스, 이벤트 연결 위치, BGM 전환, Pause/Retry 정책, 음량·음소거/볼륨 제어를 정한다.

완료 조건: 사용할 소리·이벤트 연결·재생/중단·중복 방지·음량·라이선스·청취 검증 기준이 있다. Stage별 전용곡·동적 음악·대형 Audio Manager/설정 화면은 범위 밖이다.

## Batch E — Audio 적용 / 검증

확정된 최소 Audio를 기존 이벤트와 화면 구조에 연결한다. Scene 전환·Retry·Death·Pause·Clear의 BGM 겹침과 반복 SFX를 검사하고 Asset/라이선스를 보존한다.

완료 조건: 이벤트/상태 회귀와 parse 검사를 통과하고 음량·음소거/볼륨 제어가 작동한다. 실제 장치 청취는 Batch G에서 확인하며 headless 실행으로 소리 품질을 보증하지 않는다.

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
