# 싱글 모험 1월드 자료조사 (Claude + Codex 통합, 2026-10-12)

> 조사 결과 모음이며 **확정 규칙이 아니다.** 규칙은 사용자가 정한 뒤 PLAN·CURRENT_PLAN에 옮긴다.
> 번호: **C** = Claude 안건(16개), **X** = Codex 안건(18개). 참고 사례는 출처에서 확인한 사실이고, 적용 방법·장단점·난이도는 설계 추정이다.

## 1. 문제 정의

- 멀티 모험의 재미 = 편집점에서 한 명이 그래프를 쓰는 동안 다른 한 명이 Q W E R로 **지켜 준다**.
- 싱글에는 지켜 줄 동료가 없다. 또 퍼즐 모드(편집 → 실행, 한 화면)와 **다른 재미**가 필요하다.
- 그래서 두 질문: ① 혼자 편집할 때의 안전·긴장을 어떻게 처리할까? ② 그래프가 길 말고 무슨 일을 더 할까?

## 2. 한눈에 보는 두 추천

| | Claude | Codex |
| --- | --- | --- |
| 방향 | 그래프가 나를 지켜 준다(전투·방어 중심) | 위협을 먼저 끄고, 그래프로 장치를 작동시킨다(탐험·장치 중심) |
| 기본 조합 | C1 편집점 정지 + C5 그래프 방패 + C12 위협 예고 + C15 촘촘한 체크포인트 | X1 위협 직접 끄기 + X13 계수 조절 장치 + X2 그래프로 전기 연결 |
| 추가 | 후반에 C2 쫓기며 편집, C13 함수 보스 | 보조로 C12 예고, C15 체크포인트. 공 운반(X3)은 한 구간에서 시험 |
| 둘 다 동의 | 위협 예고(C12), 빠른 재시도(C15), 큰 새 시스템(분신·되감기·움직이는 그래프)은 1월드에서 빼기 | |

## 3. 안건 전체 (주제별)

### A. 편집하는 동안의 안전·시간

| 번호 | 안건 | 참고 | 우리 게임 적용 | 장점 / 위험 | 난이도 |
| --- | --- | --- | --- | --- | --- |
| C1 | 편집점에서만 편집, 편집 중 위협 정지 | Max: The Curse of Brotherhood(빛나는 시작점에서만 마커) | 체크포인트마다 연필. 편집 중 위협 정지 | 멀티 코드 재사용, 안정적 / 퍼즐 모드와 비슷해질 수 있음 | 하 |
| X1 | 위협을 직접 끄고 편집 | The Talos Principle(드론 우회·포탑 무력화) | 이동·점프로 차단 스위치에 가서 누르면 그 편집점을 노리는 장치만 꺼짐 | 안전 확보 자체가 플레이 / 스위치가 늘 옆이면 반복 절차 | 하 |
| C2 | 몇 구간만 쫓기며 편집 | Max 추격·낙하 장면 | 대부분 정지 편집, 일부 구간만 다가오는 벽 속에서 편집 | 긴장 구간을 골라 넣음 / 입력이 느린 사람에게 가혹 | 중 |
| C3 | 편집 중 느린 시간 | 슬로모션 조준 기법 | 편집 창을 열면 세상이 10~20% 속도 | 완전 정지보다 긴장감 / 서툴면 억울함 | 하 |
| C4 | 계획 모드(예약 후 동시 실행) | Shadow Tactics(행동 예약 후 한 키로 동시 실행) | 그래프 여러 개를 예약해 두고 정한 순간에 한 키로 나타나게 | 실시간 퍼즐 손맛 / 새 시스템 | 상 |
| X10 | 설치한 장치가 편집자를 보호 | Orcs Must Die!(함정·동료 배치 방어) | 편집 전에 한 방향만 막는 방어 장치를 골라 설치 | 멀티의 보호 역할을 준비 행동으로 / 매번 같은 배치면 번거로움 | 중 |
| X9 | 한 캐릭터의 도구 전환(연필 ↔ 방패) | Trine 4(세 영웅 즉시 교대) | 위험 구간은 방패로 넘고, 안전 지점에서 연필 | 캐릭터 하나로 역할 차이 / 동시 편집·방어 문제는 남음 | 중 |

### B. 그래프의 역할 넓히기

| 번호 | 안건 | 참고 | 우리 게임 적용 | 장점 / 위험 | 난이도 |
| --- | --- | --- | --- | --- | --- |
| C5 | 그래프가 방패 | Kirby 캔버스의 저주(선이 탄환·레이저를 막음) | 화살·대포가 그래프에 맞으면 막힘 | 혼자서도 "지켜 주는 것"이 생김 / 화살–그래프 충돌 새로 필요 | 중 |
| X2 | 그래프로 전기 연결 | ElecHead(접촉한 바닥·장치로 전기 전달) | 그래프가 전원 단자와 문 단자에 모두 닿으면 문 열림. 발판으로도 씀 | 위치·정의역·연결을 함께 생각 / 연결 판정이 불명확하면 납득 어려움 | 중 |
| X3 | 공·열쇠를 굴려 운반 | Crayon Physics Deluxe(그림이 물리 물체) | 공이 그래프를 따라 굴러 소켓을 누름. 사람 길과 공 길이 다름 | 기울기 효과가 눈에 보임 / 튕김·마찰·끼임 재현성 | 상 |
| X6 | 지형을 잘라내기 | Snipperclips(모양을 잘라 해결) | 설치된 그래프의 정의역 일부를 잘라 공을 떨어뜨리거나 통로를 엶 | 정의역을 "남길 범위"로 체감 / 무엇을 자를지 숨기면 시행착오 과다 | 중 |
| X18 | 양 끝을 받침에 걸어야 하는 그래프 | World of Goo(구조물·다리) | 그래프 양 끝이 지정 받침에 닿아야 설치 확정 | 시작점·끝점·정의역을 함께 고려 / 허용 범위가 좁으면 좌표 맞추기 | 중 |
| C6 | 편집 자원(잉크) 제한 | Kirby(잉크 소모, 땅에서 빨리 충전) | 연필 횟수나 그래프 길이 예산, 체크포인트에서 충전 | 막 쓰기 방지 / 숫자 조정 필요 | 중 |
| C7 | 함수 모양 공격 | Graphwar(함수 모양 탄도) | 함수 모양으로 쏴서 스위치를 맞히거나 적을 기절시킴 | 멀티 대포 재사용 / 판정 범위 확대 | 중 |
| C9 | 시간 t로 움직이는 그래프 | SineRider 후반(시간에 따라 바뀌는 곡선) | y = sin(x + t) 같은 오르내리는 발판 | 수식의 새 쓰임 / 매 프레임 충돌 변경, 위험 큼 | 상 |
| X12 | 그래프 두 상태 전환 | Hue(배경과 같은 색의 장애물이 사라짐) | A·B 묶음 중 하나만 충돌을 켜고 이동 중 전환 | 한 공간에 두 길 / 발밑 그래프를 끄면 낙사, 몸 안 충돌 처리 | 중 |

### C. 수식 입력 방식

| 번호 | 안건 | 참고 | 우리 게임 적용 | 장점 / 위험 | 난이도 |
| --- | --- | --- | --- | --- | --- |
| X13 | 현장 계수 조절 장치 | GeoGebra 슬라이더 | y = ax + b의 a·b를 레버·다이얼로 조절, 자유 입력도 유지 | 타이핑 부담 감소, 계수 효과 체감 / 플레이 중 발밑이 바뀌면 끼임 | 중 |
| X14 | 고장 난 수식 수리 | DragonBox Algebra 12+(부호·괄호 조작) | 주어진 식의 부호·계수·괄호 한 곳을 고쳐 길을 복구 | 시작 부담 적음 / 답이 하나면 객관식 느낌 | 하 |
| C8 | 새 함수 = 새 능력 | 메트로배니아 능력 획득, Max(기능이 차례로 열림) | 1월드 진행에 따라 sin·abs·exp 등을 하나씩 획득. 튜토리얼과 연결 | 진행 동기와 학습 순서 일치 / 월드 설계가 순서에 묶임 | 중 |

### D. 혼자서 협동 역할 하기

| 번호 | 안건 | 참고 | 우리 게임 적용 | 장점 / 위험 | 난이도 |
| --- | --- | --- | --- | --- | --- |
| X7 | 과거 행동을 재생하는 분신 | Lemnis Gate(이전 루프의 행동이 누적) | 이동·방어를 녹화하면 분신이 반복하고, 그동안 본체가 편집 | 혼자 보호자 → 편집자 / 그래프가 바뀌면 녹화가 무의미해짐 | 상 |
| X8 | 분신을 남기고 몸 바꾸기 | The Swapper(분신 생성, 의식 이동) | 한 몸은 압력판·방어 장치 앞에, 다른 몸으로 편집 | 녹화 없이 두 장소 사용 / 분신·카메라·사망 규칙 증가 | 상 |
| X4 | 작은 동료를 데리고 탈출 | Mario vs. Donkey Kong(Mini-Mario 안내) | 낮은 턱만 넘는 동료가 걸을 길을 그래프로 만듦 | "나만 도착"과 다른 목표 / 동료 AI가 답답하면 그래프보다 AI와 싸움 | 상 |

### E. 구간·목표 설계

| 번호 | 안건 | 참고 | 우리 게임 적용 | 장점 / 위험 | 난이도 |
| --- | --- | --- | --- | --- | --- |
| C10 | 통과 점을 순서대로 지나면 문 열림 | SineRider(점을 순서대로·시간 안에 통과) | 이미 만든 통과 점을 모험 목표로 | 튜토리얼·힌트 코드 재사용 / 퍼즐 성격 강해짐 | 하 |
| C11 | 쫓아오는 벽·자동 스크롤 | 플랫포머 추격 구간, Max 추격 | 벽이 다가와서 그리며 전진 | 퍼즐 모드와 확실히 구별 / 가장 어려운 구간 | 중 |
| C12 | 위협 경로 예고 | Into the Breach(적 공격을 미리 표시) | 화살·대포 경로를 미리 선으로 보여 주고 막을 그래프를 그림. Codex 보강: 실시간이라 **발사까지 남은 시간**도 표시 | 혼자서도 읽고 대비 / 표시가 많으면 복잡 | 중 |
| C13 | 보스 = 함수 문제 | Graphwar(함수 탄도) | 보스 공격이 함수 모양, 맞서는 그래프를 그림 | 1월드 마무리 / 보스 세부는 멀티도 미정 | 상 |
| X5 | 스위치–장치 배선 바꾸기 | Gunpoint(장치 배선 변경) | 스위치가 어느 문·대포·발판을 움직일지 바꾸고, 그래프는 거기 가는 길 | 같은 공간에서 다른 해결 순서 / 함수보다 배선이 중심이 될 위험 | 중 |
| X17 | 연결 문(포털) | Portal(자신·물체를 공간 사이로 이동) | 고정된 두 문에 그래프로 접근, 공을 보내 반대편 장치 작동 | 닿을 수 없는 공간 연결 / 속도·재진입·끼임 규칙 | 상 |
| X15 | 중력 전환으로 천장도 길 | VVVVVV(중력 반전 중심) | 장치에서 중력을 뒤집어 같은 그래프의 위·아래 면을 다른 길로 | 그래프 추가 없이 공간 재해석 / 경사·카메라·전환 직후 충돌. (퍼즐 13~16에 중력 아이템이 이미 있음) | 중 |
| X16 | 작은 모형과 실제 공간 연결 | Maquette(모형 조작이 다른 크기 공간에 반영) | 편집점의 작은 모형에 그린 그래프가 다른 구역에 확대되어 나타남 | 평행이동·확대의 공간적 의미 / 좌표 단위 혼란 | 상 |
| C16 | 해답이 여러 개인 구간 | SineRider("답은 무한하지만 개념 하나를 전달") | 통과 점·위협만 정하고 수식은 자유, 짧은 식에 보너스 | 탐색·학습 / 쉬운 우회 차단 검증 필요 | 중 |

### F. 난이도·실패 처리

| 번호 | 안건 | 참고 | 우리 게임 적용 | 장점 / 위험 | 난이도 |
| --- | --- | --- | --- | --- | --- |
| C14 | 도움 모드 | Celeste(게임 속도 50%까지 10% 단위, 무적 등 선택) | 설정에서 편집 중 정지/느리게/그대로, 게임 속도 조절 | 서툰 사람도 진행 / 별·기록 처리 결정 필요 | 하 |
| C15 | 촘촘한 체크포인트 | Celeste(짧은 방 단위 재시작). Codex 보강: 빠른 부활은 확인, 간격은 미확인 | 실패 시 직전 편집점, 작성한 식은 다시 쓸 수 있게 | 실패 스트레스 감소 / 수식 유지·위험물 초기화 범위 결정 | 하 |
| X11 | 실패한 순간 되감기 | Braid(시간 되감기) | 사망 후 최근 몇 초를 되돌림(수식·물체·위험물 함께) | 가까운 시점에서 다시 시험 / 모든 상태를 일관되게 복원해야 함 | 상 |

## 4. Codex가 보강한 Claude 안건

| 안건 | 추가 근거 | 보강 판단 |
| --- | --- | --- |
| C1 편집점 안전 작성 | Max 개발자 Q&A: 환경 조작 퍼즐 플랫포머임은 확인, **편집 중 월드 전체 정지는 확인 안 됨** | 안전 작성은 채택하되 기본은 X1(직접 끄기), 전체 정지는 간단한 대안 |
| C12 위협 예고 | Into the Breach 공식 소개: 적 공격 미리 표시(턴제) | 실시간에서는 경로 + 남은 시간이 필요. 턴제 성공이 실시간 입력까지 보장하진 않음 |
| C15 빠른 재시도 | Celeste 공식 설명: 빠른 부활 강조 | 직전 편집점 복귀 + 식 재사용. 수식 유지·위험물 초기화 범위는 함께 결정 |

## 5. 비슷하지만 다른 안건 구분

- **C1 vs X1**: C1은 편집을 시작하면 위협이 멈춤. X1은 편집 **전에** 플레이어가 직접 위협을 꺼야 함.
- **C4 vs X7**: C4는 그래프를 예약했다 동시 실행. X7은 플레이어 **행동**을 녹화·재생.
- **X7 vs X8 vs X9**: 녹화한 분신 / 남겨 두는 몸 / 한 몸의 도구 전환.
- **C9 vs X13**: C9는 시간 t로 그래프가 저절로 움직임. X13은 플레이어가 계수를 직접 조작.
- **C6 vs X18**: C6은 그릴 양의 예산. X18은 구조가 받침에 연결되어야 한다는 조건.
- **X2 vs X5**: X2는 그래프가 전기를 실제로 잇는 문제. X5는 장치의 입력·출력 연결을 바꾸는 문제.

## 6. 결합 예시 (참고용)

| 1월드 구간 | Claude 안 | Codex 안 | 섞는다면 |
| --- | --- | --- | --- |
| 초반 | 편집점 정지 편집으로 길 만들기 | 안전한 편집점에서 기울기·높이 조절 | 편집점 + 계수 조절 장치(X13)로 시작 |
| 중반 | 예고된 화살을 그래프 방패로 막기 | 위협 전원을 끄고 그래프로 두 단자 연결 | 위협 끄기(X1) 또는 방패(C5) 중 하나 + 전기 연결(X2) |
| 후반 | 몇 구간 쫓기며 편집, 함수 보스 | 이동·차단·연결 조합, 예고와 빠른 재시도 | 앞의 규칙 조합 + 예고(C12) + 체크포인트(C15), 보스는 선택 |

## 7. 사용자가 정할 질문 (두 조사 통합)

1. **중심**: 전투·방어(그래프가 지켜 줌, Claude) vs 탐험·장치 해결(그래프로 장치 작동, Codex) — 섞을 수도 있음.
2. **편집 안전**: 편집 중 정지(C1) / 느리게(C3) / 위협을 직접 끈 뒤 작성(X1) / 구간마다 다르게.
3. **입력**: 자유 수식 중심 vs 기본식 + 계수 조절(X13) 중심에 일부 자유 입력.
4. **그래프 방패(C5)**: 싱글 전용으로 할지, 나중에 멀티에도 넣을지.

## 8. 출처

**Claude 조사**
- [Max: The Curse of Brotherhood 리뷰 (God is a Geek)](https://godisageek.com/2014/01/max-curse-brotherhood-review/) · [Nintendo Life](https://www.nintendolife.com/reviews/switch-eshop/max_the_curse_of_brotherhood) · [Pure Nintendo](https://purenintendo.com/review-max-the-curse-of-brotherhood-nintendo-switch/)
- [SineRider (Kottke)](https://Kottke.org/tag/SineRider) · [Gigazine](https://www.gigazine.net/gsc_news/en/20141117-sinerider) · [GitHub](https://github.com/53142/sinerider)
- [Kirby: Canvas Curse (Wikipedia)](https://en.wikipedia.org/wiki/Kirby:_Canvas_Curse) · [Rainbow Line (WiKirby)](https://wikirby.com/wiki/Ink)
- [Graphwar (TV Tropes)](https://www.tvtropes.org/pmwiki/pmwiki.php/VideoGame/Graphwar) · [Graphwar II (itch.io)](https://graphwar.itch.io/graphwar-ii)
- [Celeste Assist Mode (New Normative)](https://newnormative.com/2018/01/25/celestes-assist-mode-brings-welcome-accessibility-options) · [The Rookies 분석](https://www.therookies.co/projects/63141)
- [Shadow Tactics (Destructoid)](https://www.destructoid.com/review-shadow-tactics-blades-of-the-shogun/) · [Push Square](https://www.pushsquare.com/reviews/ps4/shadow_tactics_blades_of_the_shogun)
- Into the Breach, 메트로배니아 능력 획득, 슬로모션 조준, 추격 구간: 출처 없는 Claude 기존 지식(Into the Breach는 Codex가 공식 소개로 확인)

**Codex 조사**
- [The Talos Principle](https://www.croteam.com/talosprinciple/) · [ElecHead](https://www.nintendo.com/en-ca/store/products/elechead-switch/) · [Crayon Physics Deluxe](https://store.steampowered.com/app/26900/Crayon_Physics_Deluxe/)
- [Mario vs. Donkey Kong](https://www.nintendo.com/en-ca/whatsnew/donkey-kong-has-toy-napped-the-mini-marios-can-you-get-them-back/) · [Gunpoint](https://www.gunpointgame.com/) · [Snipperclips](https://www.nintendo.com/us/store/products/snipperclips-cut-it-out-together-switch/)
- [Lemnis Gate 개발자 설명](https://blog.playstation.com/2021/09/21/lemnis-gate-fusing-tactical-time-travel-with-strategic-shooting/) · [The Swapper](https://store.steampowered.com/app/231160/The_Swapper/) · [Trine 4 개발자 설명](https://news.xbox.com/en-us/2019/10/11/co-op-trine-4-available-now-xbox-one/)
- [Orcs Must Die!](https://store.steampowered.com/app/102600/Orcs_Must_Die/) · [Braid](https://www.playstation.com/en-us/games/braid-anniversary-edition/) · [Hue](https://store.steampowered.com/app/383270/Hue/)
- [GeoGebra 슬라이더](https://geogebra.github.io/docs/manual/en/tools/Slider/) · [DragonBox Algebra 12+](https://www.dragonbox.com/products/algebra-12) · [VVVVVV](https://store.steampowered.com/app/70300/VVVVVV/)
- [Maquette 개발자 설명](https://blog.playstation.com/2020/07/01/the-recursive-world-simulation-puzzle-making-process-in-maquette/) · [Portal](https://store.steampowered.com/app/400/Portal/) · [World of Goo](https://store.steampowered.com/app/22000/World_of_Goo/)
- [Max 개발자 Q&A](https://news.xbox.com/en-us/2013/12/20/games-max-launch-qa/) · [Into the Breach 공식](https://subsetgames.com/itb.html) · [Celeste 공식](https://store.steampowered.com/app/504230/Celeste/)
