# Current Plan — Multiplayer Cycle / MP9C 이후 남은 범위

기준: **2026-10-07**(방향 합의 반영, 문서만 갱신). 이전 기준일 2026-10-06 이력은 아래 각 Batch 절에 보존. [AGENTS.md](AGENTS.md), [GOAL.md](GOAL.md), [CURRENT_GOAL.md](CURRENT_GOAL.md), [STATUS.md](STATUS.md), [UI_GUIDE.md](UI_GUIDE.md)를 따른다. 완료된 MP1~MP9C의 상세 이력·검증은 STATUS/AI_WORKLOG에 보존하고, 이 문서는 다음 실제 남은 범위만 관리한다. MP8B2 실제 두 PC LAN Gameplay 정상은 사용자 보고이며 MP9A/MP9B/MP9C 원격 검증은 아직 없다.

## 현재 Cycle

공용 **Multiplayer Cycle**. Cycle 목표는 CURRENT_GOAL, 구현·검증 이력은 STATUS/AI_WORKLOG를 따른다. 사용자 지정 Gameplay Batch “Co-op 규칙 확장 및 Stage 2 기능 테스트”는 구현했으며, 그 알려진 실패 1건(부활 직후 Exit 재판정)은 멀티 모험 B0에서 수정했다. 이 Batch의 직접 확인은 남는다(아래 절). 다음 Gameplay Batch는 지정되지 않았다. 남은 Co-op 직접 확인은 아래 목록에서 이어간다. Batch / Owner / Status는 Agent가 임의로 바꾸지 않고 사용자의 최신 명시 결정을 따른다.

한글 IME/한글 이름 입력 실패는 사용자 결정으로 당분간 보류하여 현행 우선순위와 직접 확인 목록에서 제외한다. 미해결 이력은 STATUS/AI_WORKLOG에 보존하며 해결·PASS로 취급하지 않는다. 한국어 UI 문구·Unicode 이름 허용 규칙·이름 표시 가독성 확인은 유지한다.

## Codex Review 중단점 (2026-10-17 사용자 지시 — Codex 토큰 부족으로 Claude 서브에이전트 리뷰로 대신함)

- **마지막 Codex Review:** `b95371c`(W3-4b)까지. 그 리뷰의 지적 [P2] facing 기본값 수정(`scripts/coop_player.gd` `_restore_physics`)은 Codex 확인 전.
- **Codex Review 안 받은 범위:** `5cbbca5` 전체 + 그 뒤 미커밋 변경.
  - 공 물리(들기·던지기·차기, 8-2 계단 40px).
  - S1 모드별 키 설정(`key_bindings.gd`·`key_settings.gd`·분류형 설정 창·플레이 메뉴 설정).
  - S2 화면 흔들림.
  - S3 연필 색.
  - 서브에이전트 리뷰 수정.
  - 키 입력 계속 받기(미커밋).
  - 이 범위는 Claude 서브에이전트 2개(opus high / medium)가 리뷰했고 수정 반영, `-Only w3` PASS(STATUS "공·S1~S3 리뷰" 절).
- **다시 돌릴 때:** `git diff b95371c..HEAD`(+ 미커밋)를 대상으로 Codex Review 1회. 중점은 아래 세 가지(서브에이전트가 남긴 P3는 STATUS에 있음).
  - KeyBindings가 InputMap을 덮어쓰는 것이 모든 모드 입력 경로에 맞는지.
  - 설정 창이 열린 동안 게임 입력이 새지 않는지.
  - 공 Host/Client 일치와 8-2 풀이.
- **처리 후:** 이 절을 지우고 Batch Queue에 결과를 적음.

## UI 전면 개편 Batch (2026-10-17 사용자 지시)

- 목표: 홈·설정·싱글·멀티 화면을 "지금 풍은 유지, 완전히 새로"(PICO PARK처럼 단순·직관). 규칙은 프로젝트 스킬 [.claude/skills/graph-escape-ui/SKILL.md](.claude/skills/graph-escape-ui/SKILL.md), 시안은 Figma `Graph Escape UI 시안`(S1~S17). 디자인 판단은 사용자가 Claude에 맡김 — Claude가 만들어 적용하고, 사용자가 캡처를 보고 고칠 곳을 정함.
- 범위: 그림·UI 노드만. 충돌·판정·위치·네트워크 스냅샷·Host/Client 로직은 건드리지 않음. 입력·화면 전환 규칙을 바꿔야 하는 UX 개선은 후보로만 보고. 멀티 코인(`coop_coin.gd`)은 그대로, 싱글 코인 = 멀티 코인 모양 노란색.
- 검증: 바꾼 화면만 1280×720·1900×960 캡처(UI 회귀 안 함), 멀티는 localhost 두 인스턴스 캡처 1번.

| Batch | 범위 | Status | Implementation Owner | Review |
| --- | --- | --- | --- | --- |
| UI-0 | 공용 스타일(`scripts/ui_style.gd`)·도트 아이콘 PNG(`tools/`, `assets/sprites/`) | 구현 완료 · Codex Review 전 (STATUS UI-0~UI-2 절) | Claude | Codex |
| UI-1 | S1 홈 · S2 종료 확인·싱글 모드 창 · S3·S4 설정 | 구현 완료 · Codex Review 전 | Claude | Codex |
| UI-2 | S5 퍼즐 스테이지 선택 · S6 퍼즐 편집·실행 · S7 힌트 · S8 클리어·일시정지 | 구현 완료 · Codex Review 전 | Claude | Codex |
| UI-3 | S9 튜토리얼 · S10 싱글 모험 선택 · S11 싱글 모험 HUD·편집창 | 구현 완료 · Codex Review 전 (STATUS UI-3·UI-4 절) | Claude | Codex |
| UI-4 | S12 접속·대기실 · S13 모드 창 · S14 멀티 모험 선택 · S15 멀티 퍼즐 선택 · S16 멀티 퍼즐 HUD · S17 멀티 모험 HUD | 구현 완료 · Codex Review 전 (STATUS UI-3·UI-4 절) | Claude | Codex |
| UI-5 | 모험 맵 그림(싱글·멀티): 벽·장애물·문·장치·대포·발사대·방패·상자·공·폭탄·분신·보스 — 그림 노드만 (2026-10-17 사용자 지시) | 구현 완료 · Codex Review 전 (STATUS UI-5 절, 보스·탑 연출은 판단상 유지) | Claude | Codex |
| UI-6 | 맵 요소 아이콘 전체 · 노드 연결(멀티 퍼즐 미리보기·출구·가시·아이템, 모험 장치 전부, 길이 변하는 탑·차단막·압력판, 방패 선) (2026-10-17 사용자 지시) | 구현 완료 · Codex Review 전 (STATUS UI-6 절) | Claude | Codex |
| UI-7 | 애니메이션: 보스·캐릭터(대기·걷기·공중)·상호작용 장치(탑 불꽃·레버·분신 부스·폭탄·압력판·아이템) (2026-10-17 사용자 지시) | 구현 완료 · Codex Review 전 (STATUS UI-7 절) | Claude | Codex |
| UX-1 | 불편한 곳 조정: 싱글 모험 구역별 키 안내, 대기실 내 IP·쉬운 기록 문구, 멀티 모험 일시정지 버튼, 싱글 퍼즐 키 안내 위치·코인 아이콘 (2026-10-17 사용자 위임) | 구현 완료 · Codex Review 전 (STATUS UX-1 절) | Claude | Codex |
| UX-3 | 선택 화면 정리: 멀티 모험 월드 탭·↑↓, 멀티 퍼즐 양옆 미니 카드, 튜토리얼 기본/응용 이름 (2026-10-18 사용자 선택) | 구현 완료 · Codex Review 전 (STATUS UX-3 절) | Claude | Codex |
| UX-4 | 마무리 점검: 전체 화면 두 크기 캡처 확인, 모험 키 안내가 몸 근처에서 흐려짐 (2026-10-18) | 구현 완료 · Codex Review 전 (STATUS UX-4 절) | Claude | Codex |

## QA-1 전체 점검 수정 (2026-10-18 사용자 지시, Owner Claude / Review Codex)

**구현 완료·Codex Review 전**(STATUS 2026-10-18 QA-1 절): 사용자 제보 + Codex 전체 조사 대조 수정, `docs/rules/` 규칙 문서, 싱글·멀티 동기화(공·공용 수치·화살·차단막), 멀티 퍼즐 4~6 움직이는 장애물(Host 시계). 다음: Codex Review → 난이도 조절(아래 순서).

## UI 수정 목록 (나중에 UI 세션에서 — 2026-10-18 수집, 지금은 고치지 않음)

1. (사용자) 함수를 바꾸고 y절편을 고치는 장치(싱글 모험 수리·다이얼 계열): 무슨 함수인지 잘 안 보임 → 다른 방식으로 보여 주기. 이 장치 UI를 바꿔 보고 괜찮으면 비슷한 장치(다이얼·미적분·범위 손잡이)도 같은 방식으로.
2. (Claude) 멀티 퍼즐 적분 창이 오른쪽 위 "함께 모은 코인" 칸을 가림.
3. (Claude) 멀티 퍼즐 순차 출현 장애물의 "NEXT A" 글자가 영어 → "다음 A".
4. (Claude) 마지막 스테이지(멀티 모험 9·멀티 퍼즐 6) 클리어 때 "모든 스테이지 클리어" 안내가 없음.
5. (Codex UX02) 문맥 안내 글자 크기 통일(F 안내 18 · 탑 15~16 · 퍼즐 대상 버튼 14).
6. (Codex UX03) 멀티 모험 키 안내에 바람 역할 Ctrl+R 없음(7-2에서 배울 곳 없음).
7. (Codex UX04) 싱글 미적분 장치 안내를 손잡이·다이얼·수리와 분리(F 미분/적분, F+↓ 초기화).
8. (Codex UX05) 몸 근처에서 좌상단 키 안내 전체가 흐려지는 정책 재검토.
9. (Codex UX06) 긴 F 안내가 화면 가장자리에서 잘릴 수 있음(좌우 끝 보정).
10. (Codex UX07) 보스 격파 후 "두 사람 모두 출구로"와 들어간 인원 표시.
11. (Claude) 멀티 퍼즐 아이템 칸 위치(아래 가운데) 확정 · 아이콘 크기 확인.
13. (사용자 2026-10-18) 멀티플레이 접속 화면이 많이 망가짐: 같은 내용이 여러 번 나옴(상태 칩 "방을 열었어요 · 친구는 … 로 참가해요" + 로컬 IP 줄 + 방 만들기 카드의 "내 IP", 대기실 아래 "방을 열었어요 …"가 두 번·"호스트 종료" 남음), 칸 맞추기(주소 줄·복사 버튼 정렬, 긴 안내가 아래 키 안내와 겹침, 제목 영역이 왼쪽 칸에 가림). 정리 방향: 참가하기를 고르면 "친구(호스트) IP" 입력만, 방 만들기를 고르면 "내(호스트) IP" 로컬·공인 + 복사만 보이게.
14. (Claude 2026-10-18) 편집 창 그래프 역할(일반·전선·바람)이 앞에 고른 역할로 남음 — 전선 다음에 다리를 그리면 전선이 됨. 현재 역할을 편집 창·연필 근처에 크게 보이게.
15. (사용자 2026-10-18) 9-3 문지기 보스 새 규칙(고정 높이 발사대·포물선 점선 궤적·폭탄 전용 번호 문·반사판 그래프)의 화면 다듬기: 점선·발사대·번호 문·키 안내 모양과 위치.
16. (사용자 2026-10-19) 좌상단 키 안내 창이 보스전·일반 맵에서 게임 화면을 가림(9-3에서는 3번 발사대와 "1 · 비어 있음" 글자를 덮음). 접기·작게·투명도 등 덜 거슬리게.
12. (테스트) online_lobby_validation "Lobby hidden before Host/Join"(UI 개편 후 대기실이 처음부터 보임). UI 회귀 검사 중 색·테마 기대가 UI 개편과 다른 것: post_play "Pause uses Stage 13 palette"·"Selected Card has the Coral edge", tutorial "Named 튜토리얼, in its own yellow".
17. (Claude 2026-10-19) 싱글 퍼즐 5·11·13~16 힌트 1·2·4 문구를 새로 씀(문 높이·안전 발판·예시 답) → UI 세션에서 길이·줄바꿈·말투 확인. 새 문 벽은 기존 위험물을 길게 늘인 공중 차단막 그림(새 아이콘 없음) — 세로로 긴 차단막이 어색하면 전용 "위험물 기둥" 도트 그림 검토.
18. (사용자 2026-10-19) 퍼즐 위험물 기둥(차단막)의 지지직 효과가 세로로만 움직임 → 세로로 길게 늘인 기둥은 가로 방향으로 지지직거리게. (기둥이 맵 밖으로 넘치던 것은 2026-10-19 격자 안으로 잘라 해결) 또 전기 차단막만 쓰지 말고 다른 장애물 모양(가시 기둥·톱니·레이저 등)으로도 표현해 맵마다 다르게 보이게(사용자 2026-10-19).

## 나중에 고칠 기능 버그 (2026-10-19 사용자 기록, 지금은 고치지 않음)

1. ~~멀티 모험: 스테이지에 들어가는 순간(페이드인 중) ESC를 누르면 로비로 나와 버림.~~ 2026-10-19 수정(STATUS 같은 날 절, commit 412ff76). 후보: 멀티 퍼즐도 입장 페이드 중 ESC가 대기실로 감(옛 Co-op 로딩 취소, 그대로 둠) — 같게 막을지 사용자 결정.

## 난이도 조절 D (2026-10-18 사용자, Owner Claude)

설계 docs/adventure_difficulty_plan.md. **D1 싱글 월드 1 구현 완료**(자동 풀이 PASS, 사용자 플레이 확정 전). **D2 멀티 월드 1(뒤 구역 + 깃발) 구현 완료**(-Only w1 PASS, 사용자 플레이 확정 전). 멀티 목표(사용자 +1): 월드1 4·6·7, 월드2 4·7·8, 월드3 4·8·9, 보스·3-2 그대로. **D3 멀티 월드 2 구현 완료**(6-2 고장 연습·6-3 다시 시작 포함, 사용자 플레이 확정 전). **D4 멀티 월드 3 구현 완료**(-Only w1·w3 PASS, 사용자 플레이 확정 전). **D5 싱글 퍼즐 5·11·13~16 구현 완료**(설계 docs/puzzle_difficulty_plan.md, 좁은 문 벽 + 힌트 새로 씀, puzzle_difficulty 검사 PASS, 사용자 플레이 확정 전, Codex Review 전). 멀티 퍼즐은 힌트 그대로. 같은 날 후속: 나머지 싱글 맵 채움 벽, 스테이지 선택·편집 창 방향키. 싱글 Codex Review 후 commit 568b9e8. **D6 멀티 퍼즐 문 기둥 구현 완료**(스테이지마다 1~2개, 사용자 플레이 확정 전, Codex Review 전). **오디오 에셋 구현 완료**(2026-10-19, Codex Review 전, 사용자 청취 확인 전, STATUS 같은 날 절). 다음: 파일·빌드 안정화(다음 순서 3) — 사용자 지시 후.

## 다음 순서 (2026-10-17 사용자)

UI/UX 전면 개편(다른 세션) 끝난 뒤:
1. 전체 모드(싱글·멀티 모두) 난이도 조절 — 시작 때 모드별 기준·방식부터 확인.
2. 오디오 에셋 새로 만들거나 찾아 적용. → 구현 완료(2026-10-19, Codex Review·사용자 청취 전).
3. 파일·빌드 안정화(Roadmap 7).

## 멀티 모험 모드 Batch 후보 (2026-10-07 합의)

근거: [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md) §2(확정 U01~U43)·§7. **B0는 2026-10-07 사용자 지시로 진행해 IMPLEMENTED(두 PC LAN 사용자 확인 정상, Codex Review PASS, 완료 판정은 사용자 결정, 사실은 STATUS 2026-10-07 B0 절)이다. **B1도 IMPLEMENTED(Codex Review PASS·commit/push 85a8eb0, 두 PC 확인은 사용자 결정으로 생략, 사실은 STATUS 2026-10-07 B1 절)**이다. **B2·B3는 2026-10-08 사용자 지시로 진행해 IMPLEMENTED(Codex Review PASS·commit/push 완료, B3 두 PC 사용자 확인 정상, 사실은 STATUS 2026-10-08 B2·B3 절)**이다. **B4는 2026-10-08 사용자 지시(사용자 부재 중 진행)로 ACTIVE 지정 후 IMPLEMENTED(Codex Review 후 commit/push e72a537, 두 PC 확인은 사용자 결정으로 보류, 사실은 STATUS 2026-10-08 B4 절)**이고, **B5도 2026-10-08 사용자 지시로 IMPLEMENTED(Codex Review 후 commit/push e3c6bc3·414461e, 두 PC 확인 보류, STATUS 2026-10-08 B5 절)**이다. **B6는 IMPLEMENTED(Codex Review PASS·commit/push 6acc0ad, 두 PC 확인은 사용자 결정으로 보류, STATUS 2026-10-09 B6a·B6b 절)**이고, **B7은 IMPLEMENTED(Codex Review PASS·commit/push ceedc7e)**, **B8은 IMPLEMENTED(Codex Review PASS·commit/push dda8e56)**, **B9는 IMPLEMENTED(B9a~B9g, Codex Review 수정 반영 후 마지막 commit/push a67595e, 2026-10-10 사용자 종료 확인)**이며 B10은 CANDIDATE다.** Batch를 Active로 바꾸는 것은 사용자의 명시 지시로만 한다. Implementation Owner는 **Claude**, Review는 **Codex**로 사용자가 결정했다(물리·네트워크 Batch는 AGENTS의 High Risk 기본 추천과 다르지만 사용자 최신 결정이 우선이다). 일수는 가정이다.

| Batch | 목표 | 범위 요약 | 제외 | 완료 기준 요약 |
| --- | --- | --- | --- | --- |
| B0 | 부활 직후 Exit 재접촉 수정 | **IMPLEMENTED(2026-10-07).** 원인을 진단으로 확인했다(순간이동한 kinematic body의 물리 서버 transform은 다음 step에서 확정되는데, 같은 프레임에 Collision을 다시 켜 이전 위치 Exit와 겹침). 리셋·부활 body의 Collision을 다음 physics frame 첫 simulate에서 켠다. **Coin은 모험 모드에서 제외되어 범위 밖**(같은 수정으로 재획득이 사라진 것은 STATUS에 기록만). 바닥에 붙인 Spawn의 recovery/replay는 B4 검증 대상 | 새 규칙, Coin 관련 작업 | 재현 검사 + MP 회귀 PASS(달성) |
| B1 | 모험 월드 모델·Home 구조 | **IMPLEMENTED(2026-10-07).** 월드/스테이지/체크포인트 데이터, Home 3버튼, 싱글(퍼즐만) 창, 멀티 모드 창(모험 + 기존 Co-op 검증용 버튼, B10까지), 호스트만 선택, Host 해금 저장(`user://adventure_progress.cfg`, Clear 호출은 B4), 임시 1-1에서 EDIT 없이 PLAY | 기존 맵 삭제, 콘텐츠 | 호스팅→모드→스테이지 선택→입장(달성) |
| B2 | 편집점·편집창(1-x형) | 연필 지점·E 진입·“편집 사용 중”, 편집자 정지, 양쪽 전체 맵 줌아웃/복귀, 입력+버튼 편집창, `\` 확정, 취소는 초안만 폐기, 실제 Collision, 재수정 | 대포·화살 | 두 인스턴스 확정·취소·재수정 |
| B3 | 플레이어 충돌·입력 변경 | 올라서기·옆은 막히되 밀 수 있음(2026-10-08 사용자 정정)·비실림, 방향키 전용 이동, ASDF 인벤토리 4칸, 재시작 제거(새 모드 한정, 별도 action), 반투명 키 안내 틀 | SP 키 변경 | 충돌·입력·예측 회귀 |
| B4 | Stage 1(1-1~1-3) | **IMPLEMENTED(2026-10-08, Review 전).** 지형·탈출구·구역 전환 연출(페이드+벽 등장)·체크포인트 사망 규칙·제목 연출. **구역 크기 2800×700(56×14 단위, 2026-10-07 사용자 결정, `adventure_rules.gd` ZONE_SIZE)**. B1 임시 1-1을 실제 배치로 교체하고 Exit Clear에서 `adventure_progress.record_clear` 호출 | 위협 | 1월드 첫 베타 플레이 가능 |
| B5 | Stage 2(화살+방어) | **IMPLEMENTED(2026-10-08, Review 전).** Host tick 화살, 방어 Q~U(최대 2키), 키 안내 표시, 1회 피격 패배 | 보스 | 방어 가능/불가 방향 검증 |
| B6 | Stage 3 | 3-1 방해 1종, 3-2 대포 편집창(버튼식·즉시 확정)·회전(Shift, 90°/초)·레이저·이펙트, 3-3 보스 최소 패턴 1개. **보스 구상 확정 후 착수** | 다중 패턴 | World 1 끝까지 플레이 |
| B7 | 한글화·UI 정리 | 모험·Home·설정·정지 메뉴 한글(키 이름은 영어). 언어 선택 항목 없음 | 언어 전환 | 화면 확인 |
| B8 | 베타 안정화·회귀 | 기존 SP/Co-op 영향 범위 회귀, 알려진 문제 정리 | 신규 기능 | 회귀 PASS |
| B9 | 퍼즐 모드 보완 | 이름 변경, 사용자 개선점 | 모험 | SP 회귀 PASS |
| B10 | 기존 Co-op 정리 | 기존 Co-op Stage 1·2, 미분·적분·교차 규칙, 공동 R 코드·검증 정리 | — | B8 검증 완료 후에만 |

- **컷라인**: 필수 = 체크포인트 구조, Stage 1·2, 화살·방어, Home·호스팅·해금 저장, 플레이어 충돌, 3-1 방해 1종, 3-2 대포 편집창, 3-3 보스 최소 패턴 1개. 줄이는 순서 = 보스 패턴 수 → 3-1 방해 종류 → 이펙트·연출 → 충돌 보정 정교화.
- **운용**: 한 Batch의 Owner는 하나, Review는 Codex(읽기 전용). 자율 범위 = Batch 안의 함수·파일 선택, 타입 명시, 자동 검증 수정(최대 2회), 작은 UI 값, 위임된 값(레이저 길이 등). 사용자 결정 = 보스 규칙, 에셋·글꼴·스타일, 방향 변경, 비용, Batch Active 지정, 삭제 시점, commit/push. 중단 = 자동 보완 2회 실패, SP/Co-op 회귀, Host authority 변경 필요, 범위 밖 파일 변경 필요, 컷라인 이탈. B0·B2·B3·B5는 Review 필수.
- **검증·협업 지침(2026-10-07, 2026-10-08 보완)**: 멀티플레이는 localhost 두 인스턴스 검증이 기본이다. 두 PC 검증은 네트워크 동작 코드(패킷 타이밍·예측/보정/보간·authority 등)를 고쳤을 때만 요청한다(두 PC는 push가 필요하다). 기존 네트워크 코드 변경으로 문제가 생길 수 있다고 판단하면 Claude가 멈추고 사용자에게 두 PC 검증을 요청한다. 코드 리뷰와 commit은 사용자가 Codex와 함께 진행하므로 Claude는 작업 후 필요할 때 사용자에게 요청한다. 서브에이전트(필요 시 Opus)는 Claude 판단으로 분석·조사·리뷰 보조에 쓸 수 있으며 같은 영역 동시 구현은 하지 않는다. 상세는 [AGENTS.md](AGENTS.md)·[CLAUDE.md](CLAUDE.md).
- **입력 주의**: InputMap은 전역이므로 모험 모드는 별도 action을 쓰고 퍼즐 모드(SP)의 키 배치는 변경하지 않는다(가정).
- **미정(확정 아님)**: 보스 세부(공격 방식·무작위 이동·유도탄·아군/자기 피해·보스 피해·클리어 조건·공격 키 1/2/3 동작), 화살 패턴·속도·예고·방어 불가 방향, 3-1 방해 종류, 대포 함수 최종 목록과 log 보정식, Shift+방향키 회전 부호, 방어 각도 기준(수학 좌표 가정)과 중력 반전 시 방어 회전, 싱글 모험 규칙, 4스테이지 이후 연필 색 소유, 에셋·글꼴·스타일, 정발용 Save.

## 후속 후보

아래 항목은 후속 방향이며 별도 지정 없이 자동 승격하지 않는다.

- Formula Composer는 직접 키보드 수식 입력과 버튼 입력 혼용을 유지한다. 숫자/x/+/-/×/÷/^/괄호, sin/cos/tan/sqrt/abs/exp/log; 방향키 이동+Enter 선택·마우스 클릭, caret ←/→, Backspace/Clear/가능하면 Undo. sin() 같은 함수 삽입은 괄호 안으로 caret 이동. Warm EDIT 시각 구조/비활성 후보 버튼은 완료했으며 실제 입력 동작은 후속 UX Batch에서만 구현한다.
- Stage 2 수동 Domain/Stage 3 이상 Item Stage는 이전 방향만 유지하며 구현/맵 개수 승인이 아니다. 숫자키 Item·Pause·Clear RETRY/NEXT/STAGE SELECT는 아래 Batch에서 구현했다.
- 팀 Score/Co-op 영구 Save/Stage 1 완성 퍼즐/다중 Graph는 별도 범위·설계가 필요하다. SP Score를 Co-op에 강결합하지 않는다.

## Gameplay Batch — Co-op 규칙 확장 및 Stage 2 기능 테스트

- Status: **IMPLEMENTED / 직접 확인 잔여** (알려진 실패 1건은 멀티 모험 B0에서 수정) — 구현·검증 사실은 STATUS 2026-10-06 같은 이름의 절, B0 수정은 STATUS 2026-10-07 B0 절. 완료 판정은 사용자 결정.
- Implementation Owner: **Claude**
- Review: 미정
- 남은 실패: 탈출 후 상대 Death 시 부활 Player의 Exit 재판정은 멀티 모험 B0에서 수정했다(IMPLEMENTED, localhost 자동 PASS, 두 PC LAN 사용자 확인 정상, Codex Review PASS, STATUS 2026-10-07 B0 절).
- 남은 확인: Stage 1 Clear → NEXT → Stage 2 전환, Pause의 STAGE SELECT·방 나가기, 이동 위험물 접촉 Death는 자동 실행하지 않았다. 두 PC 실제 조작(Item·미리보기 구분·줌아웃 가독성·상대 화면 무간섭·공동 중력 조작감·공동 Death 체감·Dialog/Clear Focus·Stage Select 버튼 배치·Stage 2 난이도)과 1900×960 비-headless는 미확인.
- 규칙: 개인 인벤토리(필드 획득·숫자키 사용·Host가 획득자 확정) / 미분·적분은 양쪽 Graph 대상, 적용 성공 때만 1개 소비, 소유자·색·Domain 유지 / 중력은 공동 적용 / Item 선택·미리보기 중 World는 계속 진행(정지·무적 없음), 사용자 Camera만 전체 맵 줌아웃, 미리보기는 두 화면에 Collision 없이 표시, APPLY는 상대 동의 없이 확정 / 한 명 Death(낙사·위험물) = 공동 초기화(위치·Coin·인벤토리·필드 Item·PLAY 시작 수식·중력·위험물·탈출·R 요청, PLAY 유지) / EDIT 시작 위치 표시 / 흐름: Lobby → Stage Select → EDIT → PLAY → 공동 Clear(재도전·다음 Stage·Stage Select), ESC는 Item 취소 → 공동 Pause, EDIT 뒤로 = Stage Select, Stage Select 뒤로 = Lobby, 방 나가기 별도 / Stage마다 공동 Exit 1개 / 플레이어당 Graph 1개(대상 ID는 소유자 기반).
- 범위: Stage 데이터 일반화(Stage 1 퍼즐·배치 보존), 작은 Stage 2 테스트맵.
- 범위 밖: SP 동작 변경, Formula Composer, Co-op Score·영구 Save, Stage 3 이상, 다중 Graph·Graph 추가 UI, 1900×960 진단.

## 별도 Batch — Co-op UI 시안 반영 (MP9C와 분리)

- Status: **IMPLEMENTED / 검증 잔여** — 구현 사실과 FAIL 항목은 STATUS 2026-10-06 Co-op UI 시안 반영 절. 완료 판정은 사용자 결정.
- Implementation Owner: **Claude**
- Review: 미정 (사용자 지정 없음)
- 남은 확인: 비-headless pair의 Client 1900×960 창 정지/연결 끊김, MP9B headless 새 세션 실패. 화면 가독성/1280 EDIT Preview 크기/이름표 분리는 사용자 직접 확인.
- 범위: Home(Cyan/Coral 그래프 장식·작은 키 안내, SP 메뉴/동작/Focus 보존), Co-op Stage Select(실제 Stage 1만·실제 참가자 이름/Ready·편집 담당 영역·“EDIT 시작”), Co-op Edit(Preview/수식 영역 분리·간결한 헤더·담당/교차 안내·Composer 비활성 유지·Host PLAY 비활성 이유·Preview 비율 유지는 표시용 Camera/Viewport만), Co-op Play HUD(한 줄 이름/상태·Team Coin·겹친 이름표 식별·Co-op Exit 인스턴스 색).
- 범위 밖: 새 Stage, 미구현 Gameplay/네트워크/Composer 동작, SP Scene·Theme·흐름 개편, Host authority·Physics·Graph Collision·Prediction/Reconciliation/Interpolation·Respawn·Follow Camera 동작 변경, MP9C.

## 별도 Batch — SP Warm UI 정리

- Status: **IMPLEMENTED / 사용자 직접 확인 잔여** — 구현·자동 검증 사실은 STATUS 2026-10-06 SP Warm UI 정리 절. 완료 판정은 사용자 결정.
- Implementation Owner: **Claude**
- Review: 미정
- 남은 확인: Cream 위 Navy/Teal 글자와 Navy chip(COINS·Graph 수) 가독성, gold 2px Focus 식별, Pause/Clear dim 구분, Audio slider 색, Item Workspace·중력 Overlay 실제 화면, 실제 창 크기 색감.
- 범위: SP Stage Select / Gameplay EDIT·PLAY chrome / Pause·Clear / Audio Settings(Gameplay 호출)에 Warm Cream·Soft Beige·Navy·Coral·Mint 체계 적용. 이미 Warm인 Home은 다시 바꾸지 않는다. 기존 의미 색(Graph 수 Mint/Coin Yellow, Coin, 오류 Red)과 기능·입력·Focus 이동·점수·저장을 보존한다.
- 범위 밖: Camera/World 확대·배치, Physics·Graph Collision/좌표, Stage 배치·퍼즐·수식, 미구현 기능 표시, Online Co-op, 대규모 Scene 재편/Theme 통합.

## 별도 Batch — SP World 및 맵 Preview 시각 정리

- Status: **IMPLEMENTED / 사용자 직접 확인 잔여** — 사실은 STATUS 2026-10-06 SP World 및 맵 Preview 시각 정리 절. 완료 판정은 사용자 결정.
- Implementation Owner: **Claude**
- Review: 미정
- 남은 확인: EDIT→PLAY World 이동과 Item Workspace 재정렬 체감, Warm 지형·밟는 윗면·Graph·Coin·위험물 대비, 중력 Overlay 회색 dim, Stage Select Preview 작은 요소 식별, 대표 외 Stage와 측면·천장 중력 상태 화면, 실제 색감.
- 범위: 고정 바닥/플랫폼 표면 Warm화, 장애물·Coin·Inventory/Item Workspace를 기존 로컬 Asset(CC0)으로 조화, PLAY에서 World 표시 중앙 정렬 및 좌표 격자·축·숫자 숨김(EDIT 유지), Stage Select 미니 Preview를 SP 맵 팔레트와 일치. 표시 색·Asset·위치만 변경한다.
- 범위 밖: Stage 데이터·배치·수식, 점수, Physics·Collision·spawn, Save/Progress, 입력·Focus·상태 전환, Graph 수식별 색, Cyan Player, Online Co-op, 미구현 Item/Composer 표시.

## 별도 Batch — SP 좌표 공간 Ivory 색 체계

- Status: **IMPLEMENTED / 사용자 직접 확인 잔여** — 사실은 STATUS 2026-10-06 SP 좌표 공간 Ivory 색 체계 절. 완료 판정은 사용자 결정.
- Implementation Owner: **Claude**
- Review: 미정
- 남은 확인: EDIT 반투명 Graph 미리보기·Graph label, Blink A/B/C·Orbit 궤도 옅은 대비, Cyan Player와 Mint Exit 구분, 1280×720 좌표 숫자, 중력 Overlay·미분/적분 미리보기의 Ivory 표시, 실제 색감.
- 범위: SP Gameplay 좌표 공간(Stage 1~16, EDIT/PLAY)의 배경 Ivory `#F4EFE3`, Grid `#DDD6C8`, Axis `#8C928F`, 좌표 글자 `#4D5654`를 Co-op과 일치시킨다. 대비가 부족한 SP World 시각 요소 색만 필요 시 최소 조정한다.
- 범위 밖: Stage Select 미니 Preview(Dark Navy 유지), Stage 데이터·배치·수식, Graph 좌표·Collision, Player Physics, Camera, UI layout·입력·Focus, 점수·저장·진행도, Co-op 파일.

## Batch Queue

| Batch | Status | Implementation Owner | Review |
| --- | --- | --- | --- |
| Co-op 규칙 확장 및 Stage 2 기능 테스트 | IMPLEMENTED / 직접 확인 잔여 (알려진 실패는 B0에서 수정) | Claude | 미정 |
| SP World 및 맵 Preview 시각 정리 | IMPLEMENTED / 직접 확인 잔여 | Claude | 미정 |
| SP 좌표 공간 Ivory 색 체계 | IMPLEMENTED / 직접 확인 잔여 | Claude | 미정 |
| SP Warm UI 정리 | IMPLEMENTED / 직접 확인 잔여 | Claude | 미정 |
| Co-op UI 시안 반영 | IMPLEMENTED / 검증 잔여 | Claude | 미정 |
| MP9C | DONE / Claude Review PASS | Codex | Claude |
| 멀티 모험 B0 부활 재접촉 수정 | IMPLEMENTED / 두 PC LAN 사용자 확인 정상 · Codex Review PASS | Claude | Codex |
| 멀티 모험 B1 월드 모델·Home 구조 | IMPLEMENTED / Codex Review PASS | Claude | Codex |
| 멀티 모험 B2 편집점·편집창 | IMPLEMENTED / Codex Review PASS | Claude | Codex |
| 멀티 모험 B3 플레이어 충돌·입력 | IMPLEMENTED / Codex Review PASS · 두 PC 사용자 확인 정상 | Claude | Codex |
| 멀티 모험 B4 Stage 1 | IMPLEMENTED / Codex Review 후 commit/push e72a537 (두 PC 확인은 사용자 결정으로 보류) | Claude | Codex |
| 멀티 모험 B5 Stage 2 화살·방어 | IMPLEMENTED / Codex Review 후 commit/push e3c6bc3·414461e (두 PC 확인은 사용자 결정으로 보류) | Claude | Codex |
| 멀티 모험 B6 Stage 3 대포·보스 | IMPLEMENTED / Codex Review PASS · commit/push 6acc0ad (두 PC 확인은 사용자 결정으로 보류, 다음 네트워크 동작 변경 전 또는 B10 전에 묶어서 확인) | Claude | Codex |
| 멀티 모험 B7 한글화·UI | IMPLEMENTED / Codex Review PASS · commit/push ceedc7e (STATUS 2026-10-09 B7 절) — 범위: Home·모드 선택·오디오 설정·온라인 접속/로비·모험 전체(정지 메뉴 포함). 제목 로고만 영어, 키 이름 영어. 싱글 퍼즐 화면은 B9, 기존 Co-op 화면은 B10 | Claude | Codex |
| 멀티 모험 B8 베타 안정화·회귀 | IMPLEMENTED / Codex Review PASS · commit/push dda8e56 (두 PC 확인은 보류, STATUS 2026-10-09 B8 절) — 전체 SP·온라인 회귀, 알려진 문제 정리(신규 기능 없음) | Claude | Codex |
| 멀티 모험 B9 퍼즐 모드 보완 | IMPLEMENTED (2026-10-10 사용자 종료 확인, 마지막 commit/push a67595e) — 싱글 형식 유지(그래프 먼저 → 실행, R = 처음 편집으로), UI 디자인은 멀티 모험처럼, 버튼은 마우스(키는 ESC·Enter·H·P만). 하위 단계: **B9a 조작·한글**(이동 방향키, 아이템 A S D F, 글자 단축키 정리, 마우스 전용 버튼, 싱글 화면 한글화 — IMPLEMENTED, Codex Review PASS·commit/push 492afad, STATUS 2026-10-09 B9a 절) → **B9b 편집 UI 교체**(모험식 수식 창·그래프 슬롯·키 안내 — IMPLEMENTED, commit/push edf86f5, STATUS 2026-10-09 B9b 절) → **B9c 창 정리**(정지·클리어·아이템 창·스테이지 선택 — IMPLEMENTED, commit/push 546bd96, STATUS 2026-10-09 B9c 절) → **B9d 재미 요소**(별점 3개·단계별 힌트 — IMPLEMENTED, Codex Review 수정 반영·commit/push a10a1ed 이후, STATUS 2026-10-10 B9d 절) → **B9e 사용자 피드백 수정**(2026-10-10 사용자 지시, B9 후속으로 처리 — 큰 힌트 창·예시 그래프 버튼, 키패드 커서 키 제거·x 범위 입력, 공중 위험물 모양, 아이템 한글 이름·효과 — Codex Review 수정 반영·commit/push a67595e, STATUS 2026-10-10 B9e 절) → **B9f 2차 피드백**(퍼즐 턱 6px 오르기, 편집 화살표 = 선택·점선 표시, 힌트 3 열면 최대 ★★, 스테이지 선택 위치·미리보기 장벽, 멀티 모험 키패드 ◀▶ 제거 — Codex Review 수정 반영·commit/push a67595e, STATUS 2026-10-10 B9f 절) → **B9g 상태 패널·키 안내·수식 도움말·싱글 점프**(Codex Review 수정 반영·commit/push a67595e, STATUS 2026-10-10 B9g 절). 각 단계 Codex Review | Claude | Codex |
| 멀티 모험 B8b 피드백 수정 | IMPLEMENTED / Codex Review PASS · commit/push fe3e114 (2026-10-11 사용자 지시, STATUS 2026-10-11 B8b 절) — 방어 Q W E R 4방향·한 번에 1키(먼저 누른 키 유지), 방어막 원 안 화살 언제든 차단, 대포 레버 조절 중 밀리지 않음, 편집 키 E → G. 보스 피격 화면 진동은 제외(사용자가 요청할 때) | Claude | Codex |
| 멀티 모험 B8c 점프·화살 표시 | IMPLEMENTED / Codex Review 수정 반영 · commit/push 01f260d · 두 PC 사용자 확인 정상 (2026-10-11 사용자 지시, STATUS 2026-10-11 B8c 절) — 멀티 점프를 싱글과 같게(누르고 있으면 착지마다 재점프, 코요테·예약 0.1초, 타이머는 Host 스냅샷에 포함), Client 화면에서 방어막·몸에 닿은 화살은 바로 사라짐(판정은 Host). 입력 패킷 `held`·스냅샷 `coyote`/`buffer` 추가 → 두 PC 확인 권장 | Claude | Codex |
| 멀티 모험 월드 2 W2-0~W2-4 | 설계안 승인(2026-10-14, [docs/multi_adventure_world2.md](docs/multi_adventure_world2.md) "사용자 결정" 절 — 싱글 장치 일부를 멀티로: 레버·압력판·차단막, 가시 그래프, 전선·탑, 다이얼·수리·A/B; 보스 = 발전기 보스; 역할 Ctrl+Q/W/E/R). **W2-0 완료·Codex Review 후 commit/push 완료(c2c2bd7, 두 PC 확인은 사용자 결정으로 생략 — W2-4에서 묶음)**, **W2-1 완료·Codex Review 후 commit/push 완료(fd2ecd5; 이어서 공용 점프 수정 f4d00be)**, W2-2 완료·Codex Review 후 commit/push 완료(bc134ed), W2-3a 완료·commit/push 완료, W2-3b 완료·Codex Review 후 commit/push 완료(751a3e7, 6-3 발전기 보스), W2-4 Client 떨림 보정 commit/push 완료(631a363), 두 PC 확인 완료(사용자, 2026-10-16), W2-4b 두 PC 후속 수정 Codex Review 후 commit/push 완료(f4a8126, 두 PC 재확인은 멀티 퍼즐 끝난 뒤 묶음)(스테이지 4 회로: 역할 단순/전기·탑·전선·감전·가시 그래프, STATUS W2-1 절)(월드 2 틀 + 레버·압력판·차단막, Host 판정, 새 메시지 `adv_devices`·`adv_lever`, 아이템 칸 제거·F = 상호작용, 임시 스테이지 4; STATUS W2-0 절). 이후 W2-1 스테이지 4 → W2-2 스테이지 5 → W2-3 스테이지 6·보스 → W2-4 두 PC 확인 묶음·Client 떨림 보정 | Claude | Codex |
| 멀티 모험 3월드 W3-0~W3-4 | 설계안 승인(2026-10-16, [docs/multi_adventure_world3.md](docs/multi_adventure_world3.md) — 장치 4종·물체 Client 예측·분신 각자·스테이지 7~9, 보스 A 문지기, 공격 키 쿨타임 공유(3-3·6-3에도 — W3-4에서), 공격용 새 물체). **W3-0 구현 완료·Codex Review 전**(월드 → 스테이지 선택, 스테이지 7~9 칸, 7-1, 연결 문 — 입력 `door`·스냅샷 `flight`/`warp`·Host 상태 `world` 추가, STATUS W3-0 절, 두 PC는 3월드 끝난 뒤 1회). W3-0 Codex Review 수정·commit/push 완료(15d6021 이후). **W3-1 구현 완료·Codex Review 전**(바람 역할 Ctrl+R(월드 3)·자동이동 편집점·7-2·7-3, 스냅샷 `ride` 등 추가, STATUS W3-1 절). W3-1 Codex Review 수정·commit/push 완료(8b3e1ad 이후). W3-2는 사용자 결정으로 W3-2a 상자 → W3-2b 공, 물리는 Host 강체 + 든 상자만 예측(docs 9절). **W3-2a 구현 완료·Codex Review 전**(상자·8-1, 입력 `grab`·스냅샷 `objects`, STATUS W3-2a 절). W3-2a 사용자 직접 확인 정상. **W3-2b 구현 완료·Codex Review 전**(공·전선 끊기·8-2, 검사 `-Only w3` 추가, STATUS W3-2b 절). W3-2 Codex Review 후 commit/push 완료(fc0818a 이후). **W3-3 구현 완료·Codex Review 전**(분신·C 맞바꾸기·8-3, Shift 수정, 입력 `swap`·스냅샷 `clones`, STATUS W3-3 절). W3-3 Codex Review 후 commit/push 완료(111bbcd 이후). W3-4는 사용자 결정으로 W3-4a → W3-4b(docs 11절). **W3-4a 구현 완료·Codex Review 전**(9-1·9-2, 폭탄·발사대 1·2·3·과녁, 1·2·3 쿨타임 공유 — 3-3·6-3 포함, 분신 장치 하나, 스냅샷 `launch`, STATUS W3-4a 절). W3-4a Codex Review 후 commit/push 완료. **W3-4b 구현 완료·Codex Review 전**(9-3 문지기 보스 — 유도 화살·문 짝 바꾸기·폭탄 명중, 스냅샷 `homing`, STATUS W3-4b 절) → **3월드 구현 완료**. W3-4b Codex Review 후 commit/push 완료, **두 PC 확인 정상(2026-10-17 사용자)**. 피드백으로 공 물리 개선(STATUS 두 PC 확인 절, 사용자 지시로 검사 없이 다음으로). 다음: PLAN.md Roadmap 5 설정·편의 | Claude | Codex |
| 설정·편의 S1~S3 | (2026-10-17 사용자) 순서 키 설정 → 연출 → 연필 색(편집 중인 사람 색), 언어 선택은 뺌. **S1 모드별 키 설정 구현 완료**(피드백: 탭 순서·분류형 설정 창·플레이 메뉴 설정 반영), **S2 연출(화면 흔들림·화면 분류) 구현 완료** , **S3 연필 색(편집 중인 사람 색) 구현 완료** — 모두 Codex Review 전(STATUS S1~S3 절). 설정·편의 단계 완료. 다음: Codex Review → Roadmap 6 에셋(시작 때 PLAN.md 에셋 메모 목록부터 알림) | Claude | Codex |
| 멀티 퍼즐 모드 MPZ-0~MPZ-2 | 설계안 승인(2026-10-16 "우선 만들어보고 수정", [docs/multi_puzzle_plan.md](docs/multi_puzzle_plan.md)), MPZ-0 틀 Codex Review 후 commit/push 완료, MPZ-1 아이템 규칙 + 스테이지 1~3 구현, MPZ-2 스테이지 4~6·해금·점수 구현 — **멀티 퍼즐 모드 완료: Codex 전체 Review 수정 반영, 두 PC 확인 완료(사용자, W2-4b 재확인 포함), 마지막 피드백 수정 반영(commit/push 대기)**. 다음: 멀티 모험 3월드. 두 PC 확인은 멀티 퍼즐이 모두 끝난 뒤 1회(W2-4b 재확인 포함). 이후 멀티 모험 3월드(상호작용 블럭·텔레포트·분신, 월드 → 스테이지 선택) | Claude | Codex |
| 싱글 모험 SA0~SA6 | SA0·SA1 완료·Codex Review 후 commit/push 완료(2026-10-13, STATUS SA0·SA1 절), SA2 완료·Codex Review 후 commit/push 완료(a9a918f, STATUS SA2 절), SA3 완료·Codex Review 후 commit/push 완료(STATUS SA3 절), SA4는 사용자 결정으로 SA4a 다이얼·함수 수리·A/B 전환 → SA4b 중력·미분·적분 장치 → SA4c 대포·연결 문으로 나눔, SA4a 완료·Codex Review 후 commit/push 완료(4f69918), SA4b 완료·Codex Review 후 commit/push 완료(5eae47a), SA4c 완료·Codex Review 후 commit/push 완료(8f62240), SA5 완료·Codex Review 후 commit/push 완료(ab0e529), SA6 월드 1 스테이지 설계안 승인(2026-10-14, [docs/single_adventure_world1.md](docs/single_adventure_world1.md) "사용자 결정" 절 — 6개 스테이지·각 3구역, "(월드1) 1 - 1" 표시, 편집점 G 안내, 1-6 구역 3은 복합 난이도), SA6 완료·Codex Review 후 commit/push 완료(a159e55, STATUS SA6 절) (2026-10-13 사용자 결정, [docs/single_adventure_plan.md](docs/single_adventure_plan.md) 11절) — SA0 뼈대 → SA1 상호작용 기본 → SA2 편집점 종류 → SA3 그래프 역할 → SA4 장치 → SA5 분신 → SA6 월드 1 스테이지. 싱글 전용 파일, 멀티·퍼즐 코드 미변경 원칙 | Claude | Codex |
| SP 퍼즐 힌트 개편 H1 | 완료·Codex Review 후 commit/push 완료(85f8bb9) (2026-10-12 사용자 지시, STATUS 2026-10-12 H1 절) — 힌트 3 = 경로 통과 점(편집 화면만, 지나면 초록, 실행 제한 없음, 여러 그래프면 글자·색, 최대 ★★), 힌트 4 = 예시 답(최대 ★). 요구사항 PLAN.md "SP 퍼즐 힌트 개편" 절 | Claude | Codex |
| 튜토리얼 T3 남은 10단계 | 완료·Codex Review 후 commit/push 완료(226e473) (2026-10-11 사용자 지시, STATUS 2026-10-11 T3 절) — 이차~x 범위 10단계, 설명 글 공백 줄바꿈, 튜토리얼 그래프 격자 밖 자르기, 편집 줄 키 표시·자유 그래프 ESC 메뉴(소수정). | Claude | Codex |
| 튜토리얼 T2 함수별 연습 틀 | 완료·Codex Review 수정 반영·commit/push 완료(ac4019c) (2026-10-11 사용자 지시, STATUS 2026-10-11 T2 절) — 퍼즐 편집기 재사용, 통과 점·단계 함수 제한·배경 설명·튜토리얼 기록, 상수·일차 단계. 다음 T3(나머지 10단계) | Claude | Codex |
| 튜토리얼 T1 진입·단계 선택·자유 그래프 | 완료·Codex Review 수정 반영·commit/push 완료(ac4019c) (2026-10-11 사용자 지시, STATUS 2026-10-11 T1 절) — 홈 구석 버튼, 단계 카드 화면(모두 열림), 자유 그래프(Desmos 참고, 최대 6식, 휠 확대·드래그 이동, 추가 함수는 튜토리얼에서만). 요구사항은 PLAN.md 최종 개발 Roadmap 절. 이후 T2(연습 틀)·T3(단계 내용) | Claude | Codex |
| 2주 마무리 B8d | 구현 완료·Codex Review 전 (2026-10-11, STATUS B8d 절) — 3-2 문 안내 바탕, 로비 ESC(방 없으면 홈). 사용자 실행 확인 정상. 2주 목표 완료, 다음은 PLAN.md 최종 개발 Roadmap(튜토리얼부터) | Claude | Codex |
| 멀티 모험 B10 기존 Co-op 정리 | IMPLEMENTED / commit/push 353725f (2026-10-11 사용자 지시, STATUS 2026-10-11 B10 절) — 방식 (A) 연결만 끊기: `coop-legacy` 태그(fe3e114)에 보관 후 Co-op 전용 스크립트 8·씬 3·검사 17(+실행 스크립트 3) 삭제, 모드 창 Co-op 버튼·멀티 화면의 Co-op 경로 제거, transport 모드 목록에서 "coop" 제외. transport 안의 Co-op 처리 코드와 `coop_graph_rules.gd`는 쓰이지 않는 채 유지(멀티 퍼즐 모드 때 정리). Co-op 코드는 평소 작업·리뷰 대상에서 제외 | Claude | Codex |
| Formula Composer / EDIT 입력 UX | CANDIDATE (별도 지정 대기) | 미정 | 미정 |
| Stage 3 이상 / 후속 Item Stage | CANDIDATE (범위·설계 승인 대기) | 미정 | 미정 |


## 직접 확인 잔여

1. MP9B 실제 두 PC Coin(P1/P2·같은 Coin 경쟁)/하나의 공유 Exit 정순·역순·동시/남은 Player 이동/단일 Clear. 개인·동시 낙사와 Coin 유지, P2 history/ACK 초기화 후 새 입력·점프, P1 Spawn 표시, 로컬 Camera follow/bounds/Exit 정지/Respawn 정렬, disconnect/Host 종료/fresh session/load를 확인한다. HUD 한글 이름/소유 색/✓·탈출 완료·초록 테두리/Team Coin을 유지한다. localhost GUI/InputMap 이벤트 검사는 사람의 OS 키보드 조작과 구분한다.
2. 실제 인터넷 Gameplay·장시간 packet loss/backlog·250ms 입력 expiry·120 unacked history 한도·예측 correction/P1 interpolation 체감. 이전 MP3 인터넷 Ping 약82ms는 Transport/Lobby 증거이며 Gameplay 증거가 아니다.
3. MP9B 실사용 창의 Ivory/ownership 대비·12자 이름/HUD·서로 만났을 때 이름표 겹침·Camera smoothing 체감. 기존 자동 추가 창 cleanup 제한과 certificate/editor settings·일부 SP 종료 경고를 해결된 것으로 처리하지 않는다.
4. MP9C 실제 두 PC의 OS R 키/반복 입력·한쪽 요청 중 PLAY 지속·양쪽 요청 후 공동 EDIT·Warm HUD 요청 행 가독성·EDIT 복귀 조작감을 확인한다. RTT fixture는 이동/input snapshot만 지연시킨 결과이며 R control packet의 실제 인터넷 지연 검증은 아니다.
5. 이전 SP 전체 Regression/Stage 1~16 직접 플레이·Audio 청취·Polish/Build는 [PLAN.md](PLAN.md)에 유지한다.

- Warm UI 직접 확인 잔여: Home/Hosting·Join·2인 Lobby/Stage1 Preview/EDIT 비활성 Composer/PLAY 이름·상태 HUD의 실제 가독성·이름 표시·마우스/Focus. 자동 두 해상도 렌더와 비-headless MP9B는 PASS, 추가 headless fresh EDIT 시점 검사는 실패 이력으로 STATUS에 유지한다.

## 유지할 확정 경계

- 별도 Online Co-op, ENet UDP7777/IP 직접 Join, 2인 Listen Server. 일반 공유기 Host+Direct IP 기준; 휴대폰 핫스팟 Host·모든 NAT/방화벽 우회는 목표 밖이다.
- Lobby 이름 trim 후 Unicode 문자 1~12자/blank 금지/중복 허용/저장 없음. identity는 이름이 아닌 slot/peer/session.
- 이름/Lobby Ready → 양쪽 Fade barrier → Host Carousel Stage 선택 → 양쪽 load/Fade barrier → EDIT. Stage Select는 실제 Stage 1·2를 표시하고 Host가 확정하며 Client는 요청한다. Stage 1은 각자 1개 교차 Graph(P1-owned x14~28, P2-owned x0~14), DRAFT/CONFIRMED/READY 분리·양쪽 확정/READY 후 Host PLAY/barrier.
- Coin stable ID/Host 실제 Area 접촉/공유 count, **공유 Exit 정확히 1개**의 개별 exited·body hide/Collision/prediction 정리, 둘 다 exited 시 Host Joint Clear. 일부 Coin만 모아도 둘 다 Exit면 Clear다. 이번 attempt에서 탈출 취소/재등장 없음(공동 리셋은 예외). 이미 exited인 slot의 body는 Death 판정 대상에서 제외하며, 남은 Player가 죽으면 둘 다 다시 시작한다.
- 낙사는 Host 실제 body의 기존 StageData play bounds + shape/margin으로, 위험물 Death는 Host 실제 Area 접촉으로 판정한다. 한 명 Death = 공동 리셋(두 Player 이번 PLAY Spawn, Coin 0, 인벤토리·필드 Item·PLAY 시작 수식·기본 중력·위험물·탈출·R 요청 초기화, PLAY 유지). MP9B의 개인 Respawn·Coin 유지는 당시 이력이다. reliable channel0 Respawn의 slot generation/session/load/transition/tick, 입력/이동 generation 검증, P2 queue/history/ACK reset 및 P1 remote buffer reset을 보존한다.
- Coin/Exit/Clear reliable channel0 monotonic gameplay revision. 입력 reliable channel1 / movement snapshot unreliable_ordered channel2 20Hz, ACK/120 history/250ms expiry 유지. 오래된 session/load/transition·revision은 무시한다.
- PLAY Ivory/전체 창/Grid·Editor·상단 네트워크 UI 숨김, P1 Cyan/Mint·P2 Coral/Orange. 각 peer의 자기 Player Camera follow·Stage grid limit·가벼운 smoothing, Exit 후 마지막 유효 화면 정지·Respawn 즉시 정렬을 유지한다. Camera가 World/Player/Graph 물리를 변경하지 않는다. HUD는 좌측 상단 P1 이름/상태 → P2 이름/상태 → Team Coin, Clear는 STAGE CLEAR만 표시한다.

**완료된 Batch의 실행 근거는 STATUS/AI_WORKLOG를 우선한다. 다음 Batch 자동 진행·commit/push 없음.**
