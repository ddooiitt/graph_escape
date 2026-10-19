# Current Goal — 멀티 모험 1월드 베타 + 퍼즐 모드 보완 (Multiplayer Cycle 계속)

기준: **2026-10-07**. 최종 목표는 [GOAL.md](GOAL.md), Roadmap은 [PLAN.md](PLAN.md), 다음 남은 범위는 [CURRENT_PLAN.md](CURRENT_PLAN.md), 구현·실행 근거는 [STATUS.md](STATUS.md)를 따른다.

## 2026-10-07 Cycle 목표 갱신 (방향 합의, 구현 아님)

근거: [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md)(확정 U01~U43). 사용자 일정 목표는 아래와 같으며 가정이다.

- **1주 목표**: 멀티 모험 모드 1월드(Stage 1~3) 최종 구현. 체크포인트(1-1~1-3 형태) 구조, 연필 편집점, 편집자 보호(화살+방어 7키), 대포 편집창, 보스 최소 패턴 1개.
- **2주 목표**: 위 안정화, 퍼즐 모드(현 그래프 탈출 모드) 최종 보완, 설정(오디오), UI 전체 한글화(키 이름은 영어).
- 구현은 Claude Code, 리뷰는 Codex(사용자 결정). 에셋·글꼴·스타일은 기능 구현 후 사용자가 선택한다.
- 기존 Co-op 맵·규칙은 새 모드 검증이 끝난 뒤 정리한다. 그때까지 삭제하지 않는다.
- 보스 세부·화살 패턴·3-1 방해 요소는 미정이며 확정으로 쓰지 않는다. 컷라인과 Batch는 [CURRENT_PLAN.md](CURRENT_PLAN.md)를 따른다.

아래 절은 이 갱신 이전 Multiplayer Cycle(MP9C까지)의 목표와 직접 확인 잔여이며 여전히 유효하다.

## 공용 Cycle 목표

Codex/Claude가 공유하는 **Multiplayer Cycle** 목표다. 기존 Single Player를 보존하면서 별도 Online Co-op을 사용자 지정 Batch 단위로 확장한다. Batch별 실행·Owner·Review·세부 확인 목록은 CURRENT_PLAN에서 관리한다.

MP9B 공통 Exit 1개 / 개인 낙사·Spawn Respawn / Local Player Follow Camera와 MP9C 공동 R Toggle / Host 공동 EDIT 복귀는 구현 및 localhost 두 peer 검증을 완료했다. MP9C 구현 Owner는 Codex, Claude Review는 완료했다. 사용자 보고의 **MP8B2 실제 두 PC LAN Gameplay 정상**은 반영하며, MP9A/MP9B/MP9C의 LAN/인터넷 검증 결과로 확대하지 않는다.

- MP9B의 공유 Exit·개인 Respawn·로컬 Camera, MP9C R Toggle·공동 EDIT 복귀와 Warm UI·이름 표시 가독성을 실제 두 PC 및 사용자 입력 환경에서 직접 확인한다. 세부 확인 목록은 CURRENT_PLAN을 따른다.
- 인터넷 Gameplay·장시간 손실/backlog·예측 보정/보간 체감 검증은 남는다. SIMULATED RTT100ms 자동 PASS는 실제 인터넷 Gameplay PASS가 아니다.
- Co-op 직접 확인 잔여는 CURRENT_PLAN에 이어서 관리한다. 사용자 지정 “Co-op 규칙 확장 및 Stage 2 기능 테스트”는 구현했으며 알려진 실패 1건·직접 확인이 남는다. 다음 Gameplay Batch는 지정되지 않았다. Warm UI 시각 Batch는 구현되었고 검증 잔여가 있으며, 활성 Formula Composer/EDIT 입력 UX는 후속 후보로 둔다.
- 이전 SP 전체 Regression/Stage 1~16 직접 플레이·Audio 청취·Polish/Build 잔여는 유지한다.

## 보존할 기반

Host=P1은 두 실제 CharacterBody2D와 Coin/공유 Exit/Clear/Item·지형 변형·중력/공동 Death·리셋의 최종 authority다. Client P2는 기존 공통 Physics 예측/ACK replay, P1은 시각 보간을 사용하며 slot generation으로 이전 생명 입력/상태를 거부한다. Graph는 실제 StaticBody2D/SegmentShape2D이며 SP Stage 1~16·Save·45도/급경사·Parser/Editor를 보존한다. PLAY는 Ivory/자기 Player Follow Camera/전체 창, 최소 상태 HUD만 표시한다.

**다음 Gameplay Batch 자동 진행 및 commit/push 없음.** Item·위험물 Death·공동 Pause·Stage 2 테스트맵은 구현했다(CURRENT_PLAN 잔여 참조). Score/활성 Composer 입력 UX는 미구현이다.

## Cycle 완료 기준

사용자가 지정한 Co-op Batch의 완료 조건을 충족하고, 기존 SP 기반의 회귀 여부와 환경별 검증 결과를 STATUS에 구분해 기록한다. 직접 확인 잔여·알려진 제한은 CURRENT_PLAN에 유지하며 자동 검증 성공만으로 Cycle 전체 완료를 선언하지 않는다. 후속 범위와 Cycle 종료는 사용자 결정에 따른다.
