# 에셋 디자인 자료조사 (2026-10-16, Claude)

목표: PICO PARK처럼 **단순하고 직관적인** 도트 그림. 범위는 로드맵 6단계(에셋)이고, 이 문서는 조사와 제안만 담는다. Repository 코드는 고치지 않았다.

## 1. 지금 게임이 쓰는 그림 (읽은 결과)

| 대상 | 지금 그리는 방식 | 위치 |
|---|---|---|
| 플레이어·코인·문·가시·움직이는 위험물·타일 | Kenney Abstract Platformer PNG에 팔레트 셰이더를 씌움 | `scripts/stage_13_entity_visual.gd:5-11`, `scripts/world_entity_palette.gdshader` |
| 미분·적분·중력 아이콘 | Kenney UI 아이콘(반복 화살표·사각형·아래 화살표)으로 대신 표시 | `scripts/stage_13_entity_visual.gd:12-14` |
| 지형·위험물·차단막 색 | 코드 상수(Warm `#C4895A`, 윗면 `#E9C290`, 위험 `#E0604F`, 코인 `#EDC76B`) | `scripts/stage_13_entity_visual.gd:17-25` |
| 버튼·체크·화살표 | Kenney UI Grey PNG + 9-slice | `themes/*.tres` |
| 영문 타이틀 글꼴 | Kenney Future | `assets/ui/kenney_ui/Font/` |
| 멀티 퍼즐 코인 | 코드로 그린 픽셀 동전(작업 중인 coop_* 파일) | `scripts/coop_coin.gd`(미커밋, 멀티 퍼즐 Active) |

UI 규칙(UI_GUIDE): 크림·Ivory `#F4EFE3` 배경, Navy `#21384F` 글자, Teal 제목, 얇은 테두리, glow나 장식 없음, **Graph는 Sprite로 바꾸지 않고 선을 유지**, 시각 회전과 충돌은 분리한다.

→ 결론: 색과 단순함 방향은 이미 PICO PARK 쪽에 가깝다. 어색한 부분은 **남의 그림(Kenney 원래 모양)에 색만 입힌 것**과 **아이템이 의미 없는 UI 아이콘으로 표시되는 것** 두 가지다. 도트 작업의 효과가 가장 큰 곳도 여기다.

## 2. PICO PARK 스타일 정리

| 특징 | 근거 |
|---|---|
| 둥근 덩어리 몸 + 점 눈 정도의 캐릭터, 밝은 단색 | 리뷰·해설 글에서 "blob 같은 귀여운 캐릭터, 밝은 색, 미니멀"로 설명 |
| 플레이어를 **색 하나로 구분** | 게임 화면 관찰(Claude의 기존 지식, 공식 자료로는 확인 못 함) |
| 배경이 단순해서 퍼즐(열쇠·문·발판)에 시선이 감 | 해설 글: 깔끔한 그림이 플레이 메커니즘에 집중하게 한다 |
| 열쇠·문·버튼 같은 오브젝트는 실루엣만 보고도 의미를 앎 | 게임 화면 관찰(추정) |
| 개발자 1인(TECOPARK의 Teco)이 직접 그림. 그림 담당이 따로 없음 | Wikipedia 크레딧 |

개발자가 그림 방향을 직접 설명한 인터뷰는 찾지 못했다. 위 특징은 2차 해설과 화면 관찰을 바탕으로 했다.

## 3. 제안하는 그림 규칙 (고른 이유 포함)

1. **해상도: 기본 16×16, 큰 물체는 32×32. 게임에서는 정수 배율(×2·×3)로 확대.**
   이유: 칸 수가 적을수록 PICO PARK처럼 실루엣이 단순해진다. Claude가 글자 지도로 찍기에도 정확도가 높다.
2. **색: 물체 하나에 채움 1색 + 그림자 1색 + Navy `#21384F` 외곽선. 하이라이트는 많아야 1px.**
   이유: 지금 팔레트(크림 배경, Navy 글자)와 바로 맞는다. 그라데이션이나 glow를 금지하는 UI_GUIDE 규칙과도 맞는다.
3. **의미 색 고정**: P1 `#37CFC8`, P2 `#FF946B`, 공용 Navy·Mint, 위험 `#E0604F`, 코인 `#EDC76B`, 지형 `#C4895A`/`#E9C290`.
   이유: 이미 코드와 UI_GUIDE에 정해진 값이다. 새 색을 늘리지 않는다.
4. **캐릭터: 둥근 사각형 몸 + 흰 눈 2개(검은 눈동자 1px). 팔다리 없음. 걷기는 몸이 1px 눌리는 2프레임.**
   이유: PICO PARK의 핵심(색으로 구분하는 덩어리)을 따른다. 애니메이션이 단순해 Claude가 만들 수 있는 수준이다.
5. **아이템은 기호로 표시**: 미분 = `d/dx` 또는 접선 모양, 적분 = `∫`, 중력 = 아래 화살표와 무게추.
   이유: 지금은 반복 화살표나 빈 사각형이라 의미가 안 보인다. 수학 게임이라는 정체성도 드러난다.
6. **Godot 설정 주의**: 도트를 쓰는 노드에만 `texture_filter = Nearest`를 준다. 프로젝트 전체에 적용하지 않는다(그래프 선과 글자는 부드럽게 유지해야 하므로).
7. **크기·충돌은 그대로**: 지금 Sprite가 그려지는 크기(scale)에 맞춰 PNG를 교체한다. 충돌 모양은 손대지 않는다.

팔레트 참고(복사하지 않고 감만 참고): Lospec의 "Pastle Cute Minimal Lofi Colors"(14색, 파랑·초록 중심에 회색 외곽선), "Pastel Pop-16". 우리 팔레트는 이미 정해져 있으니 **명도 차이 잡는 법**만 참고한다.

## 4. Godot에서 쓸 수 있는 무료 에셋·도구

| 이름 | 종류 | 라이선스 | 추천 이유 | 주의 |
|---|---|---|---|---|
| Kenney Pixel Platformer | 16px 타일·캐릭터·아이템 200여 개 | CC0 | 이미 Kenney를 쓰고 있어 분위기가 맞다. 막히는 그림이 생겼을 때 대체용 | PLAN 규칙은 "외부 이미지 안 씀". 쓰려면 사용자 결정 필요 |
| Kenney Pixel Platformer Blocks | 4색 블록 80개 | CC0 | 바닥·벽 타일 참고 | 위와 같음 |
| (보유) Kenney UI Pack, Abstract Platformer | UI·월드 | CC0 | 이미 프로젝트 안에 있다. 버튼 9-slice는 그대로 두는 편이 안전 | — |
| Galmuri (갈무리) | 한글 도트 글꼴(7/9/11/14) | SIL OFL 1.1 | 한글을 지원하는 픽셀 글꼴이라 도트 그림과 글자 톤이 맞는다. 논문·발표 화면에도 무난 | 글꼴은 이미지가 아니지만 외부 에셋이다. 사용자 결정 필요. 지금의 한글 fallback을 바꾸면 UI 크기 재확인 필요 |
| Pixelorama | Godot로 만든 무료 도트 편집기 | MIT | 사용자가 Claude가 찍은 PNG를 직접 조금 고칠 때 쓰기 좋다 | 도구일 뿐 에셋이 아님 |

## 5. Claude 추천 순서

1. 견본 3개를 그린다: **코인(16px), 출구 문(32px, P1/P2/공용 색만 바꿈), 적분 아이템(16px)**. 지금 코드가 그 PNG를 쓰는 자리(`stage_13_entity_visual.gd`의 const)만 교체해서 캡처한다.
2. 승인되면 다음을 그린다: 미분·중력 아이콘 → 가시·위험물 → 플레이어 → 타일. 보스는 마지막이고, 필요할 때만.
3. 멀티 퍼즐 `coop_coin.gd`는 Active 작업 파일이므로 PNG로 옮기기 전에 사용자 확인을 받는다.
4. 외부 에셋(Kenney Pixel Platformer, Galmuri)은 **쓰지 않는 것이 기본**이다. 글꼴만 따로 결정을 받는다.

## 출처

- [Pico Park — Wikipedia](https://en.wikipedia.org/wiki/Pico_Park) (개발자·크레딧)
- [Pico Park: Fun Co-op Puzzle Adventure](https://grandavehousing.calpoly.edu/news/pico-park-fun-co-op) (그림 스타일 해설, 2차 자료)
- [PICO PARK sales exceed 1 million units — AUTOMATON](https://automaton-media.com/en/?p=3784)
- [Famitsu PICO PARK 2 인터뷰](https://www.famitsu.com/article/202411/20689) (일본어, 그림 관련 부분은 확인 못 함)
- [Kenney Pixel Platformer — itch.io](https://kenney-assets.itch.io/pixel-platformer) / [OpenGameArt](https://opengameart.org/content/pixel-platformer-0) / [Pixel Platformer Blocks](https://opengameart.org/content/pixel-platformer-blocks)
- [Kenney's Assets (CC0) — Godot Forum](https://forum.godotengine.org/t/kenneys-assets-free-and-creative-commons-cc0/36658)
- [Lospec minimal 태그 팔레트](https://lospec.com/palette-list/tag/minimal) / [Pastel Pop-16 — itch.io](https://axulart.itch.io/pastel-pop-16-color-palette)
- [Galmuri — GitHub](https://github.com/quiple/galmuri)
