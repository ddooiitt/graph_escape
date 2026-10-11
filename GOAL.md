# Graph Escape — 최종 목표

함수를 직접 입력해 이동 경로를 설계하는 2D 수학 퍼즐 게임을 졸업작품으로 완성한다. 수식의 형태·기울기·변형이 실제 플레이 결과로 이어지는 경험을 제공한다.

## 모드 구조와 최종 방향 (2026-10-07 합의)

근거: [CLAUDE_RESEARCH_SYNTHESIS.md](CLAUDE_RESEARCH_SYNTHESIS.md)의 확정 항목(U01~U43). 이 절은 방향이며 구현 완료가 아니다. 현재 구현 사실은 [STATUS.md](STATUS.md)를 따른다.

- **퍼즐 모드(현재 “그래프 탈출 모드”, 이름 변경 예정)**: 아래 핵심 Gameplay Loop와 Stage 1~16을 보존하고 최종 보완한다.
- **멀티 모험 모드**: 두 사람이 역할을 나누어 편집자를 지키며 체크포인트 구역을 넘는 Online Co-op의 새 모드. 월드 > 스테이지 > 체크포인트 구조(3스테이지=1월드, 3의 배수 스테이지에서 보스). 기존 Co-op 맵은 새 모드 검증 후 정리한다.
- **싱글 모험 모드**: 정발 후 목표. 규칙은 미정이다.
- **튜토리얼(그래프 연습) 모드** (2026-10-11 추가): 그래프가 이 게임의 가장 큰 장벽이라, 자유 그래프 그리기와 함수별(상수부터) 연습 단계를 둔다. 세부는 [PLAN.md](PLAN.md) 최종 개발 Roadmap 절.
- **멀티 퍼즐 모드** (2026-10-11 방향): 기존 화면 분할 Co-op 대신 새 방식(색별 그래프·코인·개인 탈출구, 아이템 공유). 아이디어는 PLAN.md, 기존 Co-op은 `coop-legacy` 태그에 보관.
- 정발 후 최종 목표: 멀티 모험 2월드, 싱글 모험 2월드, 퍼즐 모드 최종 보완, 설정 등 모든 기능이 정상 동작하는 상태.
- 졸업 발표용 목표: 멀티 모험 1월드(Stage 1~3) 최종 구현, 퍼즐 모드 보완, 설정(오디오)·UI 한글화. 범위·순서·컷라인은 [PLAN.md](PLAN.md)를 따른다.
- Graph는 모든 모드에서 실제 Collision을 가진 지형이다. 보스 단계에서는 대포의 공격 경로로도 쓴다(세부 미정).

## 핵심 Gameplay Loop

Home → Stage Select → 지형·Coin·Exit 관찰 → EDIT에서 함수 입력과 Preview → PLAY에서 Graph 위 이동·점프 및 Item 활용 → Clear 결과 확인 또는 Death/R로 재시도 → 다음 Stage.

- Graph는 실제 Collision을 가진 지형이다. 수식 입력과 플레이 공간이 연결되어야 한다.
- 다중 Graph와 선택형 Domain으로 경로를 설계한다. 특정 정답 수식 하나를 강제하지 않는다.
- Coin 획득, Exit 도달, Graph 수, 경사, 위험물 사이에서 풀이를 선택한다.
- 미분·적분과 방향/중력 Item은 기존 Graph와 이동 전략을 바꾸는 퍼즐 수단으로 사용한다.
- Stage progression으로 기본 개념에서 복합 퍼즐까지 경험하고 진행도와 결과를 보존한다.

## 완성 기준

- 처음 접하는 사람이 화면 안내와 키보드/마우스로 Stage 진입, 편집, 플레이, 재시도, Clear까지 수행할 수 있다.
- 제공하는 Stage마다 도달 가능한 풀이가 있고, Coin과 효율을 고려할 이유가 있다. 재미와 난이도는 직접 플레이로 확인한다.
- Preview/실제 Graph/Collision이 일관되고, Item 사용·Death·Restart·Pause에서 상태가 안정적으로 유지·복원된다.
- 전체 흐름과 저장/불러오기에 치명적 회귀 오류가 없고, 알려진 제한 및 검증 결과가 문서화되어 있다.

## 발표 가능한 Build 기준

- 정한 대상 OS의 독립 실행 Build를 준비하고, 에디터가 없는 환경에서 실행·입력·화면·진행도 저장을 확인한다.
- 처음 시작하는 흐름과 대표 퍼즐/Item을 재현할 수 있는 시연 순서를 준비한다.
- 사용한 외부 Asset의 라이선스를 보존하고, AI 활용 범위와 사람이 검증한 내용을 설명할 수 있다.
- 발표 중 막히는 오류를 해결하고 미검증 항목은 명확하게 남긴다.

## Online Co-op 확장 목표

2026-10-05 사용자 승인으로 온라인 2인 멀티플레이를 작품 범위에 추가한다. 기존 Single Player Stage 1~16과 저장/게임플레이를 보존하고 **Online Co-op을 별도 모드**로 개발한다. 멀티 규칙/구현 범위는 [CURRENT_PLAN.md](CURRENT_PLAN.md)의 사용자 지정 Batch별로 확정한다. MP8B2 Host 실제 Physics·Client 예측/보정·상대 보간과 MP9A 공유 Coin/개별 Exit/공동 Clear/이름 Status HUD, MP9B 공통 Exit 1개·개인 낙사/Spawn Respawn·로컬 Follow Camera까지 구현·localhost 검증했다(MP9B의 개인 Respawn은 당시 이력이며 현재 구현 규칙은 한 명 Death = 공동 리셋이다. 멀티 모험에서는 체크포인트 시작 위치로 공동 복귀하는 것으로 합의했다). MP8B2 실제 두 PC LAN Gameplay 정상은 사용자 보고이며 MP9A/MP9B 원격 검증은 아직 없다. 이후 공동 R(MP9C), 실제 맵/UX는 별도 지정 범위만 구현한다.

- 먼저 네트워크와 Lobby 기반을 구축한다. 두 사람이 방을 만들고 참가해 Ready 상태까지 안정적으로 도달하는 기반은 MP1~MP3에서 검증했다. 승인한 범위만 단계적으로 확장하며 전체 Co-op Gameplay 완료를 선언하지 않는다. 실제 검증 환경/제한은 STATUS를 따른다.
- Godot **4.7.2 Stable**의 ENet 기반 Host/Join, **2인 Listen Server**를 사용한다. Host PC가 서버이자 Player 1이며 Client는 Player 2다. 공유 상태는 **Host authoritative** 원칙을 따른다.
- 현재 기본 포트는 **UDP 7777**, Join은 IP 직접 입력으로 시작한다. localhost / LAN / 공인 IP / 가상 LAN IP를 동일 Join 구조로 취급하며 주소 종류가 연결 성공을 보장하지는 않는다.
- Hamachi/Tailscale 전용 코드를 만들지 않는다. 실제 연결 가능성은 방화벽/NAT 등 환경과 게임 로직을 구분해 검증한다.
- Transport → Lobby → 실제 네트워크 검증 → 게임 규칙 설계·사용자 승인 → 단계적 상태 동기화 순서로 진행한다. 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.

## 하지 않을 범위

완전한 CAS/범용 Symbolic Math Engine, 무제한 Stage 확장, 전면적인 물리 엔진 교체를 목표로 삼지 않는다. 온라인 확장의 현재 범위에서 전용 서버, Relay, Matchmaking, Room Code 서버, NAT Punch-through는 제외한다. 네트워크 제한 환경까지 게임이 모두 우회하는 것을 목표로 삼지 않는다. 승인한 범위 밖의 새 시스템은 별도 사용자 결정 없이 추가하지 않는다.

현재 구현 사실은 [STATUS.md](STATUS.md), 단계별 진행은 [PLAN.md](PLAN.md)에서 관리한다.
