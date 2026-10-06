# Current Plan — Multiplayer Cycle / MP9B 이후 남은 범위

기준: **2026-10-06**. [AGENTS.md](AGENTS.md), [GOAL.md](GOAL.md), [CURRENT_GOAL.md](CURRENT_GOAL.md), [STATUS.md](STATUS.md), [UI_GUIDE.md](UI_GUIDE.md)를 따른다. 완료된 MP1~MP9B의 상세 이력·검증은 STATUS/AI_WORKLOG에 보존하고, 이 문서는 다음 실제 남은 범위만 관리한다. MP8B2 실제 두 PC LAN Gameplay 정상은 사용자 보고이며 MP9A/MP9B 원격 검증은 아직 없다.

## 현재 Cycle

공용 **Multiplayer Cycle**. Cycle 목표는 CURRENT_GOAL, 구현·검증 이력은 STATUS/AI_WORKLOG를 따른다. 현재 Gameplay 구현 ACTIVE Batch는 없으며, 이번 하네스 문서 정리는 MP9C 착수가 아니다. Batch / Owner / Status는 Agent가 임의로 바꾸지 않고 사용자의 최신 명시 결정을 따른다.

## 다음 실행 Batch — MP9C 공동 R Toggle / 양쪽 요청 시 EDIT

- Status: **NEXT** (미착수, 별도 실행 요청 대기)
- Implementation Owner: **Codex**
- Review: **Claude**
- Handoff: 실행 요청 시 reset 세부 정책을 사용자 지정 범위로 확정하고, 구현 결과를 Claude가 리뷰한다.
- 목표: PLAY 중 각자의 EDIT 요청을 Toggle하고 양쪽 요청 시 Host가 공동 EDIT를 확정한다.

### 완료 조건

- R 1회=본인 EDIT 요청 ON, 다시 R=OFF. 한 명 요청 동안 gameplay 지속, 둘 다 ON이면 Host 공동 EDIT 확정. 좌측 HUD의 이름 아래 수정 요청 아이콘은 MP9C에서만 추가한다. reset 세부 정책은 해당 Batch에서 지정한다.

### 범위 밖 / 후속 후보

MP9C의 reset 세부 정책·검증 범위는 실행 요청에서 지정한다. 아래 항목은 후속 방향이며 이번 문서 Batch나 MP9C로 자동 승격하지 않는다.

- Formula Composer는 직접 키보드 수식 입력과 버튼 입력 혼용을 유지한다. 숫자/x/+/-/×/÷/^/괄호, sin/cos/tan/sqrt/abs/exp/log; 방향키 이동+Enter 선택·마우스 클릭, caret ←/→, Backspace/Clear/가능하면 Undo. sin() 같은 함수 삽입은 괄호 안으로 caret 이동. Warm EDIT 시각 구조/비활성 후보 버튼은 완료했으며 실제 입력 동작은 후속 UX Batch에서만 구현한다.
- Stage 2 수동 Domain·숫자키 Item slot/후속 Item Stage는 이전 방향만 유지하며 구현/맵 개수 승인이 아니다.
- Item/Pause/팀 Score/Co-op 영구 Save/Retry·Next·Stage Select Clear UX/Stage 1 완성 퍼즐은 별도 범위·설계가 필요하다. SP Score를 Co-op에 강결합하지 않는다.

## 별도 Batch — Co-op UI 시안 반영 (MP9C와 분리)

- Status: **IMPLEMENTED / 검증 잔여** — 구현 사실과 FAIL 항목은 STATUS 2026-10-06 Co-op UI 시안 반영 절. 완료 판정은 사용자 결정.
- Implementation Owner: **Claude**
- Review: 미정 (사용자 지정 없음)
- 남은 확인: 비-headless pair의 Client 1900×960 창 정지/연결 끊김, MP8A headless 시점 경쟁(원본 HEAD는 PASS), MP9B headless 새 세션 실패. 화면 가독성/1280 EDIT Preview 크기/이름표 분리는 사용자 직접 확인.
- 범위: Home(Cyan/Coral 그래프 장식·작은 키 안내, SP 메뉴/동작/Focus 보존), Co-op Stage Select(실제 Stage 1만·실제 참가자 이름/Ready·편집 담당 영역·“EDIT 시작”), Co-op Edit(Preview/수식 영역 분리·간결한 헤더·담당/교차 안내·Composer 비활성 유지·Host PLAY 비활성 이유·Preview 비율 유지는 표시용 Camera/Viewport만), Co-op Play HUD(한 줄 이름/상태·Team Coin·겹친 이름표 식별·Co-op Exit 인스턴스 색).
- 범위 밖: 새 Stage, 미구현 Gameplay/네트워크/Composer 동작, SP Scene·Theme·흐름 개편, Host authority·Physics·Graph Collision·Prediction/Reconciliation/Interpolation·Respawn·Follow Camera 동작 변경, MP9C.

## Batch Queue

| Batch | Status | Implementation Owner | Review |
| --- | --- | --- | --- |
| Co-op UI 시안 반영 | IMPLEMENTED / 검증 잔여 | Claude | 미정 |
| MP9C | NEXT | Codex | Claude |
| Formula Composer / EDIT 입력 UX | CANDIDATE (별도 지정 대기) | 미정 | 미정 |
| Stage 2 / Item 등 후속 기능 | CANDIDATE (범위·설계 승인 대기) | 미정 | 미정 |

## 직접 확인 잔여

1. MP9B 실제 두 PC Coin(P1/P2·같은 Coin 경쟁)/하나의 공유 Exit 정순·역순·동시/남은 Player 이동/단일 Clear. 개인·동시 낙사와 Coin 유지, P2 history/ACK 초기화 후 새 입력·점프, P1 Spawn 표시, 로컬 Camera follow/bounds/Exit 정지/Respawn 정렬, disconnect/Host 종료/fresh session/load를 확인한다. HUD 한글 이름/소유 색/✓·탈출 완료·초록 테두리/Team Coin을 유지한다. localhost GUI/InputMap 이벤트 검사는 사람의 OS 키보드·IME 조합과 구분한다.
2. 실제 인터넷 Gameplay·장시간 packet loss/backlog·250ms 입력 expiry·120 unacked history 한도·예측 correction/P1 interpolation 체감. 이전 MP3 인터넷 Ping 약82ms는 Transport/Lobby 증거이며 Gameplay 증거가 아니다.
3. MP9B 실사용 창의 Ivory/ownership 대비·12자 이름/HUD·서로 만났을 때 이름표 겹침·Camera smoothing 체감. 기존 자동 추가 창 cleanup 제한과 certificate/editor settings·일부 SP 종료 경고를 해결된 것으로 처리하지 않는다.
4. 이전 SP 전체 Regression/Stage 1~16 직접 플레이·Audio 청취·Polish/Build는 [PLAN.md](PLAN.md)에 유지한다.

- Warm UI 직접 확인 잔여: Home/Hosting·Join·2인 Lobby/Stage1 Preview/EDIT 비활성 Composer/PLAY 이름·상태 HUD의 실제 가독성·IME·마우스/Focus. 자동 두 해상도 렌더와 비-headless MP9B는 PASS, 추가 headless fresh EDIT 시점 검사는 실패 이력으로 STATUS에 유지한다.

## 유지할 확정 경계

- 별도 Online Co-op, ENet UDP7777/IP 직접 Join, 2인 Listen Server. 일반 공유기 Host+Direct IP 기준; 휴대폰 핫스팟 Host·모든 NAT/방화벽 우회는 목표 밖이다.
- Lobby 이름 trim 후 Unicode 문자 1~12자/blank 금지/중복 허용/저장 없음. identity는 이름이 아닌 slot/peer/session.
- 이름/Lobby Ready → 양쪽 Fade barrier → Host Carousel Stage 선택 → 양쪽 load/Fade barrier → EDIT. 선택 UI에는 실제 Stage 1만 표시하며 Stage 2 Transport placeholder는 진입 불가다. Stage 1은 각자 1개 교차 Graph(P1-owned x14~28, P2-owned x0~14), DRAFT/CONFIRMED/READY 분리·양쪽 확정/READY 후 Host PLAY/barrier.
- Coin stable ID/Host 실제 Area 접촉/공유 count, **공유 Exit 정확히 1개**의 개별 exited·body hide/Collision/prediction 정리, 둘 다 exited 시 Host Joint Clear. 일부 Coin만 모아도 둘 다 Exit면 Clear다. 이번 attempt에서 탈출 취소/재등장 없음. 이미 exited인 slot은 개인 Death 대상에서 제외한다.
- 개인 낙사는 Host 실제 body의 기존 StageData play bounds + shape/margin으로 판정한다. 해당 slot만 원래 Spawn 복귀, Coin/Graph/상대/Exit 유지. reliable channel0 Respawn의 slot generation/session/load/transition/tick, 입력/이동 generation 검증, P2 queue/history/ACK reset 및 P1 remote buffer reset을 보존한다.
- Coin/Exit/Clear reliable channel0 monotonic gameplay revision. 입력 reliable channel1 / movement snapshot unreliable_ordered channel2 20Hz, ACK/120 history/250ms expiry 유지. 오래된 session/load/transition·revision은 무시한다.
- PLAY Ivory/전체 창/Grid·Editor·상단 네트워크 UI 숨김, P1 Cyan/Mint·P2 Coral/Orange. 각 peer의 자기 Player Camera follow·Stage grid limit·가벼운 smoothing, Exit 후 마지막 유효 화면 정지·Respawn 즉시 정렬을 유지한다. Camera가 World/Player/Graph 물리를 변경하지 않는다. HUD는 좌측 상단 P1 이름/상태 → P2 이름/상태 → Team Coin, Clear는 STAGE CLEAR만 표시한다.

**완료된 Batch의 실행 근거는 STATUS/AI_WORKLOG를 우선한다. MP9C 자동 진행·commit/push 없음.**
