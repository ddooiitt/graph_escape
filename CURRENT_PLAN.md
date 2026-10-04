# Current Plan — Stage 14~16 / Audio / Build Readiness

기준: **2026-10-04 현재 Repository**. 목표는 [CURRENT_GOAL.md](CURRENT_GOAL.md), 기존 검증 근거는 [STATUS.md](STATUS.md)를 따른다. 이전 Cycle은 종료했고 미확인 플레이 항목은 새 전체 Regression/사용자 직접 플레이에서 함께 확인한다.

이번 문서 전환은 완료 범위이며 아래 Batch는 모두 **미착수**다. 다음 실행 대상은 **Batch A — 신규 Stage 설계**다. 한 번에 사용자가 지정한 Batch 하나만 수행하고 다음 Batch를 자동 진행하지 않는다. Audio 적용은 Batch E에서 시작한다.

## Batch A — Stage 14~16 설계

- 현재 Stage 10~13 Scene/Resource와 Graph/Domain, 미분/적분 지원 범위, 중력·Hazard·Player Collision/점프/경사를 확인한다.
- 14 구간 연결 → 15 변형·이동 순서 → 16 종합 경로 계획으로 설계한다. 현재 13보다 점진적으로 어려워지는 이유를 경로 선택·순서·효율로 설명한다.
- Stage별 Spawn/Bounds/Ground/Coin/Exit/Hazard/Item 배치안, 추천/최대 Graph 수, Domain 끝점과 중력 전환 전후 착지·대기 공간을 정리한다.
- 쉬운 Clear와 전체 Coin 경로, 직선/상수식 우회 샘플, Item 사용/대안 전략을 구분한다. 특정 함수 강제나 신규 함수/Item/Physics를 제안하지 않고 지원하지 않는 변형 식을 풀이 전제로 삼지 않는다.

완료 조건: 세 Stage의 역할·배치안·풀이 후보·난이도 증가 근거·물리 검증 항목이 있다. 좌표 계산만으로 Clear 가능성을 확정하지 않는다. 설계는 현재 문서 안에서 갱신하며 별도 기능 GOAL/PLAN이나 지속형 Prompt 문서를 만들지 않는다.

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
