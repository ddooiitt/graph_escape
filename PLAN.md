# Graph Escape — Roadmap

기준: 2026-10-01, 코드 기준 `4384be4`. DONE은 해당 기반 구현이 있음을 뜻하며 모든 직접 플레이 검증이 끝났다는 뜻은 아니다. 세부 실행은 [CURRENT_PLAN.md](CURRENT_PLAN.md), 증거와 제한은 [STATUS.md](STATUS.md)를 따른다.

| Phase | 상태 | 도달점 / 남은 범위 |
| --- | --- | --- |
| Core System | DONE | 함수 Parser, 실제 Graph Collision, 편집/Preview/Domain, Player 이동·경사, Item 변형과 attempt 복원 기반 |
| Stage System | DONE | 13개 Stage, 선택·잠금·해금·Clear·Progress 저장 기반 |
| UI/UX | DONE | Home, Stage Select, 공통 Gameplay Workspace, Clear/Pause 및 입력 탐색 구현 |
| Puzzle / Stage Refinement | IN PROGRESS | 배치와 추천 안내가 존재함. Stage별 실제 풀이·Coin·난이도·우회 검증을 마무리해야 함 |
| Remaining Content | TODO | 직접 플레이 결과로 콘텐츠 부족 여부를 결정. 확정된 신규 Stage/기능 계획은 없음 |
| Polish | TODO | 실제 사용 환경에서 확인된 가독성·조작 불편만 선별하여 마무리 |
| Regression | IN PROGRESS | 기존 자동 테스트와 최근 수정용 회귀 테스트가 있음. 최종 전체 실행 및 수동 검증 기록은 미완료 |
| Build / Presentation | TODO | Export 설정·독립 실행 검증·대표 시연 흐름 준비 |

현재 사이클은 플레이 검증 근거 확보와 재현된 문제 정리에 집중한다. Remaining Content는 자동 구현 단계가 아니며 필요가 없다고 확인되면 추가 없이 종료할 수 있다. 이전 문서의 PHASE/TASK 번호는 Archive의 역사적 표기이며 이 Roadmap의 실행 명령으로 사용하지 않는다.
