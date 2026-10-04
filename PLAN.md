# Graph Escape — Roadmap

기준: 2026-10-04 현재 Repository. DONE은 해당 기반 구현이 있음을 뜻하며 모든 직접 플레이 검증이 끝났다는 뜻은 아니다. 세부 실행은 [CURRENT_PLAN.md](CURRENT_PLAN.md), 증거와 제한은 [STATUS.md](STATUS.md)를 따른다.

| Phase | 상태 | 도달점 / 남은 범위 |
| --- | --- | --- |
| Core System | DONE | 함수 Parser, 실제 Graph Collision, 편집/Preview/Domain, Player 이동·경사, Item 변형과 attempt 복원 기반 |
| Stage System | DONE | 14개 Stage 등록(14 전체 경로 검증 미완료), 선택·잠금·해금·Clear·Progress 저장 기반 |
| UI/UX | DONE | Home, Stage Select, 공통 Gameplay Workspace, Clear/Pause 및 입력 탐색 구현 |
| Puzzle / Stage Refinement | CYCLE CLOSED | Stage 1~13 Cycle은 사용자 지시로 종료. 검증 이력과 미확인 플레이 항목 보존; 필요 시 10~13만 소규모 연결 보완 |
| Remaining Content | TODO | 기존 시스템으로 Stage 14~16 세 개 설계·제작·물리 검증, 후반 연결 점검 후 콘텐츠 확정 |
| Audio | TODO | 콘텐츠 확정 후 메뉴/Gameplay BGM 및 핵심 이벤트 SFX 최소 설계·적용 |
| Polish | TODO | 실제 사용 환경에서 확인된 가독성·조작 불편만 선별하여 마무리 |
| Regression | TODO (NEW CYCLE) | 기존 자동 검증 이력 보존. 신규 Stage·Audio 적용 후 Stage 1~16 전체 회귀 및 사용자 직접 플레이 |
| Build / Presentation | TODO | Export 설정·독립 실행 검증·대표 시연 흐름 준비 |

현재 사이클: Stage 14~16 설계 → Stage별 구현/물리 검증 → 후반 난이도 연결·콘텐츠 확정 → Audio 최소 설계/적용 → 전체 Regression → 사용자 직접 플레이 → 최종 Polish / Build Readiness. Stage 14는 등록/부분 검증 후 미완료 보류, Stage 15/16과 Audio는 미구현이다. 사용자 지정 설계 보완에 따라 중앙·좌우 구조와 Orbit/Blink의 단계별 최소 구현 Batch를 CURRENT_PLAN에 반영했다. 이전 문서의 PHASE/TASK 번호는 Archive의 역사적 표기이며 실행 명령으로 사용하지 않는다.
