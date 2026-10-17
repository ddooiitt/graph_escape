# Graph Escape — Roadmap

기준: **2026-10-06 현재 Repository**. DONE은 해당 기반 구현이 있음을 뜻하며 모든 직접 플레이 검증이 끝났다는 뜻은 아니다. 세부 실행은 [CURRENT_PLAN.md](CURRENT_PLAN.md), 증거와 제한은 [STATUS.md](STATUS.md)를 따른다.

**2026-10-07 방향 합의**: 퍼즐 모드 보존·보완 + 멀티 모험 모드 추가(아래 “모험 모드 Roadmap”, 계획이며 미구현). 이 합의는 아래 Phase 이력을 바꾸지 않는다.

최신 범위는 **MP9C 공동 R Toggle/Host 공동 EDIT 복귀 구현·localhost 두 peer 검증 및 Claude 리뷰 완료**다. Implementation Owner는 Codex, Review는 Claude다. MP8B2 실제 두 PC LAN Gameplay 정상은 사용자 보고이며 MP9A/MP9B/MP9C의 실제 LAN·인터넷 Gameplay 검증으로 확대하지 않는다. 아래 이전 Batch 요약은 이력이며, 다음 실제 남은 범위는 CURRENT 문서만 따른다. MP9B 실제 잔여 검증·Co-op 화면/R 입력·인터넷/장시간 손실·기존 SP/Audio/Build 잔여를 유지한다. 현재 Gameplay ACTIVE Batch와 다음 지정 Batch는 없으며 후속 후보 자동 진행·commit/push 없음.

| Phase | 상태 | 도달점 / 남은 범위 |
| --- | --- | --- |
| Core System | DONE | 함수 Parser, 실제 Graph Collision, 편집/Preview/Domain, Player 이동·경사, Item 변형과 attempt 복원 기반 |
| Stage System | DONE | Stage 1~16 등록, 선택·잠금·해금·Clear·Progress 저장 기반 |
| UI/UX | DONE | Home, Stage Select, 공통 Gameplay Workspace, Clear/Pause 및 입력 탐색, Home/Pause 공용 Audio Settings 구현 |
| Puzzle / Stage Refinement | CYCLE CLOSED | Stage 1~13 Cycle은 사용자 지시로 종료. 검증 이력과 미확인 플레이 항목 보존 |
| Remaining Content | DONE (IMPLEMENTATION / AUTOMATED) | Stage 14~16 구현·물리 경로 검증 및 후반 연결 점검 완료. 체감 난이도는 사용자 확인 필요 |
| Audio | DONE (IMPLEMENTATION / AUTOMATED) | BGM 2곡/SFX 8종·Audio Settings 구현 및 관련 자동 검증 완료. 실제 청취·종료 잔여 로그 영향 확인 필요 |
| Multiplayer Prototype / Online Co-op 확장 | CURRENT (MP1/MP2 COMPLETE / MP3 VERIFIED / MP5 / MP5.1 / MP6 IMPLEMENTED / MP7 COMPLETE / MP8A SHARED PLAY BARRIER COMPLETE / MP8B1 BASELINE COMPLETE / MP8B1.5 PRESENTATION COMPLETE / UDP7777 + TEST PORT LOCALHOST PASS / MP8B2 PREDICTION/RECONCILIATION/INTERPOLATION COMPLETE / SIMULATED RTT80/100 + JITTER PASS / LOCALHOST PASS / MP5 GUI USER VERIFIED / MP9A/MP9B/MP9C IMPLEMENTED + LOCALHOST VERIFIED / MP9C CLAUDE REVIEW COMPLETE / AUTOMATED CLEANUP LIMITATION) | 별도 모드의 ENet 2인 Listen Server. MP1 Transport → MP2 Lobby → MP3 실제 네트워크 검증으로 방 생성·참가·Ready 안정화. MP4 규칙 설계·사용자 승인 뒤 MP5 이후 상태 동기화 |
| Polish / Final Polish | TODO | 실제 사용 환경에서 확인된 가독성·조작 불편만 선별하여 마무리. 미확인 직접 플레이·Audio 청취 포함 |
| Regression | TODO | 기존 자동 검증 이력 보존. Stage 1~16·Audio 전체 회귀와 사용자 직접 플레이 잔여 유지. 멀티 변경마다 Single Player 영향 범위 회귀 |
| Build / Presentation | TODO | Export 설정·독립 실행 검증·대표 시연 흐름 준비. 기존 로컬 Build 산출물 존재를 검증 완료로 간주하지 않음 |

현재 사이클은 **Multiplayer Cycle**이다. 사용자 승인으로 기존 Single Player Stage 1~16과 저장/게임플레이를 보존하면서 Online Co-op을 별도 모드로 확장한다. 방 생성·참가·Ready 기반을 검증했으며 현재 목표는 MP9B/MP9C와 Co-op 화면·R 입력의 직접 확인 잔여를 이어가며 localhost/시뮬레이션 결과와 실제 LAN·인터넷 Gameplay를 구분하는 것이다. Gameplay 구현 완료는 아직 목표 달성으로 선언하지 않는다. MP0 문서 전환, MP1 Transport와 MP2 2인 Lobby/Ready 구현·localhost 검증을 완료했다. 사용자 직접 검증 보고로 **MP3 네트워크 기반 검증을 완료**했다: LAN 두 PC 역할 교환/Ping-Pong/Lobby/Ready 및 서로 다른 네트워크 UDP 7777 포워딩 + 공인 IP Direct Join/Ready, 인터넷 Ping 약 82ms. MP8B2 완료 당시에는 **MP4 사용자 결정 반영 / MP7/MP8A 완료·MP8B1 기본 포트 localhost baseline 검증·MP8B2 구현·SIMULATED LATENCY 검증 완료**까지 진행했다. 표시 이름 → Lobby 양쪽 Ready → Fade/Co-op Stage Select, 첫 Stage 각자 1개 교차 Graph/양쪽 유효 확정 필수, PLAY 중 R 요청 Toggle/양쪽 요청 시 공동 EDIT를 문서에 반영했다. 사용자 지정 MP5 이름 정책·Host 선택/Client 동기화·Lobby Fade/Stage Select·ENTER 입력 신호를 구현하고 필수 localhost 회귀를 통과했다. MP5 실제 GUI 정상은 사용자 확인, MP5.1 Carousel/입력·localhost 검증 완료. 자동 추가 창 cleanup 오류는 별도 제한으로 유지하며 MP6 별도 테스트 Stage 1/loaded barrier/공동 EDIT UI 진입을 구현·localhost 검증했다. MP7 slot/Host 확정 Graph EDIT는 DRAFT/CONFIRMED/READY 분리·Stage 1 자동 X 범위·공통 World 좌표로 수정하고 native GUI 키/마우스 및 신호 기반 localhost 회귀를 통과했다. MP8A Host 명시 PLAY·양쪽 준비 ACK/barrier·Editor/Grid 숨김·자기 영역 Camera/confirmed Graph 실제 Collision ON도 구현/localhost 검증했다. MP8B1은 별도 Player wrapper/기존 물리 step 재사용·Host 두 body/Client input intent·20Hz snapshot·하단 PLAY UI를 구현하고 테스트 UDP 17777에서 localhost/영향 범위 회귀를 통과했고, 사용자 기존 게임 창 종료 보고 뒤 원본 코드/기본 UDP 7777 pair도 PASS했다. MP8B1 당시 예측/보간/Fade/다른 Gameplay는 추가하지 않았으며 MP8B2를 후속 후보로 유지했다. 이후 구현 사실은 아래 MP8B2 이력과 최신 STATUS를 따른다. 일반 공유기 Host + Direct IP 기준이며 휴대폰 핫스팟 Host는 공식 지원 대상에서 제외한다. Ready 완료는 Gameplay 시작을 의미하지 않는다.

기본 방향은 Godot 4.7.2 Stable ENet, Host authoritative, Host PC가 서버이자 Player 1인 2인 Listen Server, MP1 기본 UDP 7777과 IP 직접 입력 Join이다. localhost/LAN/공인 IP/가상 LAN IP를 동일 Join 구조로 취급한다. Hamachi/Tailscale 전용 코드, 전용 서버·Relay·Matchmaking·Room Code 서버·NAT Punch-through 및 모든 제한 환경 우회는 현재 범위 밖이다. 멀티 전용 규칙/맵·Graph 공유·EDIT/PLAY는 MP4에서 처음 결정하고 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.

기존 마무리 흐름인 **전체 Regression → 사용자 직접 플레이/청취 → 재현 문제의 최종 Polish → Build Readiness / Presentation**은 유지한다. 이전 Cycle의 F 전체 Regression, G 직접 플레이/청취, H 최종 Polish/Build 잔여는 완료로 바꾸지 않고 이 Roadmap에서 관리한다. 새 기능 범위와 실행 순서는 사용자 지정 Batch를 따르며 자동 진행하지 않는다. 이전 PHASE/TASK 및 종료된 Cycle Batch 번호는 이력이며 현재 실행 명령으로 사용하지 않는다.

MP8B1.5는 같은 Stage/World의 EDIT 표시와 전체 창 PLAY·Ivory/ownership 색만 정리하고 1280×720/1900×960 양쪽 렌더·localhost 및 영향 범위 회귀를 완료했다. Host Physics/input/20Hz snapshot/Spawn/실제 Graph Collision·barrier·session 정리는 그대로다. 색감/가독성 사용자 확인 잔여와 기존 cleanup 제한을 유지하며 MP8B2는 최신 사용자 요청으로 구현·자동 검증 완료이며 실제 원격 Gameplay/직접 체감 검증은 남는다.

MP8B2 기반 이력: Client P2 공통 Physics 예측/Host 실제 소비 sequence ACK·replay, visual correction/P1 보간 및 SIMULATED LATENCY RTT80/100ms·jitter/역행 snapshot 검사 완료. 이전 문단의 예측 없음은 MP8B1 당시 baseline 이력이다. 실행 근거/제한은 STATUS, 다음에 실제 남은 검증은 CURRENT_GOAL/CURRENT_PLAN을 따른다. 이후 Gameplay 자동 착수·commit/push 없음.

## 모험 모드 Roadmap (2026-10-07 합의 / 계획이며 구현 완료 아님)

근거: [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md). 위 표의 Phase와 MP1~MP9C 이력은 그대로 보존한다. 아래는 그 위에 추가하는 방향이며 Batch 상세·Owner·Review·Status는 [CURRENT_PLAN.md](CURRENT_PLAN.md)가 관리한다. 일수는 사용자 목표(1주/2주)에 맞춘 **가정**이며 작업량 보증이 아니다. Agent가 다음 Batch를 자동 진행하지 않는다.

| 단계 | 목표 | 범위 요약 |
| --- | --- | --- |
| 1주 목표 | 멀티 모험 1월드(Stage 1~3) 최종 구현 | 체크포인트 구조, 편집점·편집창, 플레이어 충돌·입력 변경, Stage 1(1-1~1-3), Stage 2(화살+방어), Stage 3(방해 요소 1종, 대포 편집창, 보스 최소 패턴 1개), Home·호스팅·모드 창, Host 해금 저장 |
| 2주 목표 | 위 안정화 + 퍼즐 모드 보완 + 설정 | 퍼즐 모드 최종 보완(이름 변경 포함), 설정(오디오), UI 전체 한글화(키 이름은 영어), 베타 회귀, 기존 Co-op 맵 정리(검증 후), Build/문서 |
| 정발 후 | 최종 목표 | 멀티 모험 2월드, 싱글 모험 2월드, 퍼즐 모드 최종 보완, 언어 선택, 에셋·스타일 최종, 연필 색 소유, 키 재배치 |

**컷라인(사용자 승인)** — 필수: 체크포인트 구조, Stage 1·2, 화살·방어, Home·호스팅·해금 저장, 플레이어 충돌, 3-1 방해 요소 1종, 3-2 대포 편집창, 3-3 보스 최소 패턴 1개. 줄이는 순서: 보스 패턴 수 → 3-1 방해 종류 → 이펙트·연출 → 충돌 보정 정교화.

**의존 순서**: B0 안정화 → B1 월드 모델·Home 구조 → B2 편집점·편집창 → B3 플레이어 충돌·입력 → B4 Stage 1 → B5 Stage 2 → B6 Stage 3(보스 구상 확정 후) → B7 한글화 → B8 베타 안정화·회귀 → B9 퍼즐 모드 보완 → B10 기존 Co-op 정리(검증 후). 에셋·글꼴·스타일은 기능 구현 후 사용자가 선택한다.

**보류/미정**: 보스 세부(공격 방식·아군 피해·보스 피해·클리어 조건), 화살 패턴, 3-1 방해 종류, 대포 함수 최종 목록, 싱글 모험 규칙, 정발용 Save 정책, 영어/언어 선택. 플레이 재미는 플레이테스트로만 확인하며 조사나 자동 검증으로 확정하지 않는다.

## 최종 개발 Roadmap (2026-10-11 사용자 결정 / 계획이며 구현 완료 아님)

2주 목표(멀티 모험 1월드 안정화·퍼즐 보완·설정·한글화)는 완료(STATUS 2026-10-11 B8b~B8d·B10). 아래 순서로 진행하며, 시간이 모자라면 **단계별로 언제든 건너뛸 수 있다**(사용자 결정). 최종 목표는 아이디어가 생기면 추가한다. Batch Active 지정은 여전히 사용자 지시로만 한다.

| 순서 | 단계 | 범위 요약 |
| --- | --- | --- |
| 1 | 튜토리얼(그래프 연습) 모드 | 아래 절. 다음 작업(B8d Codex Review 후 바로) |
| 2 | 싱글 모험 1월드 | 싱글 모험 2월드 중 1월드 먼저. 규칙 미정(편집자를 지켜 줄 상대가 없음). 자료조사 [docs/single_adventure_research.md](docs/single_adventure_research.md), 최종 결정안 [docs/single_adventure_plan.md](docs/single_adventure_plan.md)(2026-10-13, Host 없는 싱글 전용 코드, Batch SA0~SA6) |
| 3 | 멀티 모험 2월드 | Stage 4~6, 2월드 보스. 주제·기믹·보스 미정. 끝난 뒤: Client 움직임 보정(같은 네트워크·로컬에서도 떨림 → 측정한 지연에 따라 보간·보정 조정, 두 PC 검증 필요 — 2026-10-12 사용자) |
| 4 | 멀티 퍼즐 모드 | 아래 아이디어 절. `coop-legacy` 태그는 참고만, transport의 잠든 Co-op 코드는 이때 정리 |
| 4.5 | 멀티 모험 3월드 | (2026-10-16 사용자) 상호작용 블럭(상자 등 물체)·텔레포트(연결 문)·분신을 더 활용하는 새 월드. 멀티 퍼즐이 끝난 뒤 빠르게. 함께: 멀티 모험 선택 화면을 싱글처럼 **월드 → 스테이지** 선택으로 |
| 5 | 설정·편의 | (2026-10-17 사용자: 언어 선택은 뺌, 키는 모드별 — S1 키 설정·S2 화면 흔들림·S3 연필 색 구현 완료) 언어 선택, 키 재배치(겹치는 키는 빨간색, 빨간색이 있으면 저장 불가 — 2026-10-12 사용자), 연필 색 소유, 연출(보스 피격 화면 진동 등) |
| 6 | 에셋 | 크게 바꾸지 않고 보기 편할 정도(졸업 논문·발표용). **Claude가 직접 도트로 제작**(아래 "에셋 단계 메모" 절) |
| 6.5 | 난이도 조절 → 오디오 | (2026-10-17 사용자) UI/UX 끝난 뒤 우선: ① 싱글·멀티 모든 모드(튜토리얼·싱글 퍼즐·싱글 모험·멀티 퍼즐·멀티 모험 1~3월드) 난이도 조절, ② 오디오 에셋 새로 만들거나 찾아 적용(라이선스 기록), ③ 그다음 7 빌드·파일 안정화 |
| 7 | 빌드 안정화 | 독립 실행 Build, 저장 확인, 시연 순서, 라이선스 |
| 8 | 플레이 테스트 | 논문 Ⅳ장 자료(설문). 논문 작성은 사용자가 시작을 지시할 때 |

### 에셋 단계 메모 (2026-10-16 사용자 — 단계 시작 때 Claude가 이 목록부터 알림)

- 방식: Claude가 **직접 도트(픽셀 아트)로 제작**. 픽셀 배치를 글자 지도로 적고 스크립트로 PNG를 만들어 `assets/`에 둠(싱글·멀티 공용, 나중에 교체 쉬움). 외부 스톡 이미지는 쓰지 않음(라이선스). 정해진 팔레트(P1 파랑 `37cfc8`, P2 주황 `ff946b`, 크림 배경, 남색 글자)로 통일.
- 순서: ① 팔레트·대상 목록 확정 → ② **견본 3개(코인·문·아이템)** 를 만들어 사용자 확인 → ③ 같은 규칙으로 나머지 → ④ 캡처로 확인·수정.
- 대상 후보(단계 시작 때 사용자와 고름):
  - 아이콘(16~32px): 코인(멀티 퍼즐은 지금 코드로 그린 픽셀 동전 — PNG로 옮김), 출구 문(P1/P2·공용), 미분·적분·중력 아이템, 가시, 화살·발사대, 레버, 압력판, 차단막, 전기 탑·전원, 다이얼·수리 장치, 분신 장치, 상자·공, 깃발.
  - 타일: 바닥·발판(이어 붙이기), 벽.
  - 캐릭터: P1/P2 몸(눈 정도) + 걷기·점프 2~4프레임, 싱글 플레이어.
  - 보스: 3-3 마왕 성, 6-3 발전기.
  - 기타: 방어막(Q W E R) 표시, 대포, 절연 구슬·전자기파 고리.
- 작업량 추정(확인·수정 1~2회 포함): 단순 아이콘 1개 5~15분, 타일 세트 1종 20~40분, 캐릭터 1종+짧은 애니메이션 40~90분, 보스 1종 40~80분. 전체 20~30개면 약 5~10시간(아이콘·타일만이면 절반 이하). 토큰은 대화가 길수록 매 호출마다 앞 내용을 다시 읽어 늘어나므로, 새 세션에서 시작하는 편이 적게 듦.
- 한계: 표정 있는 캐릭터·자연스러운 애니메이션은 단순한 수준. 느낌은 사용자 확인으로 맞춤.

### 튜토리얼(그래프 연습) 모드 요구사항 (2026-10-11 사용자)

- **진입**: 홈 화면 3버튼(싱글·멀티·설정)에는 넣지 않고, **홈 구석의 작은 버튼**으로 들어간다(사용자 선택).
- **화면 흐름**: 모험 모드 스테이지 선택처럼 단계 카드를 넘기며 고른다. **모든 단계 처음부터 열림**, 클리어한 단계는 카드에 표시.
- **첫 단계 — 자유 그래프**: Desmos 계산기(https://www.desmos.com/calculator?lang=ko)를 참고해 우리 UI에 맞게. 여러 함수를 자유롭게 작성, 마우스(휠)로 확대·축소(그리드 크기 변화). 지금 함수(sin cos tan sqrt abs exp log)에 **자주 쓰는 함수 추가**(예: ln, asin·acos·atan, floor·ceil, sign 등) — 이 화면에서만 허용, 플레이 모드 규칙은 그대로.
- **두 번째 단계부터 — 함수별 연습**: 싱글 퍼즐 형식(편집 → 실행)으로, 그 단계의 함수만 쓴다(sin 단계는 sin만 등). **상수 그래프부터** 차례로. **코인 없음**. 클리어 조건은 **탈출구 + 통과 점**(그래프가 지나야 할 점이 맵에 표시되고, 지나면 표시가 바뀜).
- **설명**: 편집 화면과 플레이 화면에서 바로 보이게. 맵 배경에 개념과 그리는 법(예: a·sin(bx)에서 a·b의 뜻).
- 확정(2026-10-11 사용자): 단계 = 자유 그래프 + 기본 10(상수 → 일차 → 이차 → 절댓값 → 제곱근 → 지수 → 로그 → sin → cos → tan) + 응용 2(평행이동, x 범위 자르기). 자유 그래프 추가 함수 = ln·log10, asin·acos·atan, floor·ceil·round·sign, cbrt·sec·csc·cot 전부(튜토리얼에서만, 각 함수 설명 포함). 자유 그래프 = y = f(x) 최대 6개(색·켜기/끄기·삭제), 휠 확대·축소, 드래그 이동, 마우스 위치 좌표. 화면 버튼은 두지 않고 ESC 메뉴(계속하기·단계 선택으로)로 나간다(2026-10-11 사용자 지시). 통과 점 판정 = 점의 x에서 그래프 y가 ±0.25칸 이내. 힌트 = 퍼즐 모드처럼 단계별 힌트.
- 작업 순서: T1 진입·단계 선택·자유 그래프 → T2 함수별 연습 틀(편집·실행·통과 점·설명·힌트) → T3 단계 내용. 미정: 단계별 설명 문구.

### SP 퍼즐 힌트 개편 요구사항 (2026-10-11 사용자 — 2026-10-12 H1으로 구현, STATUS H1 절)

- **힌트 3(새로 추가)**: 정답 그래프가 지나는 경로를 튜토리얼처럼 **원(통과 점)**으로 보여 준다. 연 스테이지는 최대 ★★.
- **힌트 4**: 지금의 힌트 3(예시 답 그래프 버튼)을 그대로 옮긴다. 연 스테이지는 최대 ★.
- 통과 점 세부(사용자):
  1. 그래프가 통과 점 안에 들어오지 않아도 실행할 수 있다(튜토리얼과 달리 참고용).
  2. 힌트 3을 연 순간부터 편집 화면에 통과 점이 표시된다.
  3. 정답 그래프가 여러 개면 통과 점마다 어느 그래프의 점인지 알 수 있게 알파벳 동그라미(A·B·C…)와 색으로 구분한다(색은 정해서 쓴다).
  4. 플레이 중에는 통과 점을 지우고 편집 화면에서만 보인다(싱글 퍼즐). 튜토리얼은 플레이 중에도 남겨도 된다.
- 결정(2026-10-12 사용자): 통과 점은 예시 답에서 자동, 어색한 스테이지만 직접 좌표. 그래프가 지나면 초록 체크.

두 PC 확인 시점(2026-10-16 사용자): **멀티 퍼즐 작업이 모두 끝난 뒤 한 번**, **멀티 모험 3월드가 끝난 뒤 한 번**(W2-4b 재확인도 첫 번째에 함께). 그 사이 Batch는 localhost 두 인스턴스로.

### 멀티 퍼즐 모드 아이디어 (2026-10-11 사용자, 제작 전 메모 — 모호성은 제작 시작 때 확인)

1. 플레이어 아이콘 색과 같은 색의 그래프는 그 플레이어만 밟는다. 다른 플레이어는 통과. 각자 화면에서 상대 그래프는 그 색으로 반투명.
2. 플레이어마다 자기 색 코인이 있다. 점수는 둘의 코인을 합쳐 함께 계산(개인 점수 없음).
3. 아이템(미분·적분·중력)은 공유. 내 코인·아이템은 내가 갈 수 있는 곳에 놓이고, 상대가 자기 그래프로 그 아이템 위치에 갈 수 없으면 내가 대신 먹고 아이템으로 상대를 돕는다.
4. 탈출구는 플레이어마다 따로.
5. 진행은 싱글 퍼즐처럼(편집 → 실행), 각자 R로 자기 편집 화면으로 돌아간다.
6. 편집 화면의 플레이 공간은 둘이 함께 쓴다(공유).
