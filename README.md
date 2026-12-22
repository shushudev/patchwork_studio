# 조각조각: 패치워크 스케치북

패치워크를 시작하기 전에 연필로 밑그림을 그리고, 가진 천을 이리저리 대 보던 과정을 아이패드로 옮긴 앱이에요.
부직포 위에 실로 꿰매 붙인 수공예 보드처럼 따뜻한 분위기로 만들었어요.

**흐름**: 시작 화면 → 무엇을 만들지 고르기 → 밑그림 그리기 → 도안 자동 분할 → 천 대 보기 → 바느질 정하기 → 완성 미리보기

- Flutter, iPad 가로 화면 우선(Chrome에서도 실행 가능)
- 로그인 없이 기기 안에만 저장

## 화면별 기능

| 화면 | 할 수 있는 것 |
|---|---|
| 시작 | 부직포 조각이 놓이고 꿰매진 뒤 "조각조각" 이름표가 붙어요. 누르거나 잠시 기다리면 넘어가요 |
| 무엇을 만들까? | 지갑·파우치·쿠션 커버·식탁보·이불·자유 크기 중에서 고르고, 이름과 크기(cm)를 정해요. 저장한 작품은 "이어서 만들기"로 열어요 |
| 밑그림 | 연필 직선(틀이나 다른 선 근처 10px 안에서 스냅), 곡선 펜, 도형(원·하트·별·육각형·꽃), 고치기, 지우개, 되돌리기·다시 하기, 격자, 똑같이 나누기(가로×세로 칸 수) |
| 도안 | 닫힌 영역을 조각으로 나눠 번호와 실제 크기(cm)를 보여 줘요. 시접 0.7cm를 넣거나 뺄 수 있고, 실제 크기 도안을 A4 PDF로 내보내요 |
| 천 대 보기 | 서랍의 천을 조각에 끌어다 놓고 무늬를 옮기고·키우고·돌려요. 섞어 보기(맞닿은 조각은 다른 천), 배치안 A/B 담기·비교, 사진으로 내 천 추가(크롭, 이름, 실제 가로 cm) |
| 바느질 | 변·조각·모든 이음선·모든 테두리를 골라 바느질 12가지(이음 방식 3가지 + 겉 장식 9가지), 실 색, 땀 간격을 정해요. 겉/안 보기, 바느질 도감 |
| 완성 보기 | 책상·침대·식탁 위에서 실 땀이 차례로 나타나요. 천마다 필요한 대략적인 양을 보여 주고, 이미지로 저장·공유해요 |

## 실행

```bash
flutter pub get
flutter run -d chrome      # Chrome
flutter run                # 연결된 iPad 또는 시뮬레이터
```

- Apple Pencil로 그리고, 손가락 두 개로 이동·확대해요. Chrome에서는 마우스로 그릴 수 있지만 확대·이동은 안 돼요.
- Chrome에서 PDF와 이미지는 공유 창 대신 내려받기로 저장돼요.
- 저장한 내용을 지우고 처음부터 보려면 브라우저의 사이트 데이터를 지우거나 시크릿 창에서 열어요.

## 확인

```bash
flutter analyze
flutter test
```

조각 찾기 같은 기하 계산은 `test/geometry/`에, 화면 동작은 `test/`의 위젯 테스트에 있어요.

## 구조

```
lib/
  main.dart     # 저장소(hive) 열기, 시작 화면 켜기
  app/          # 라우팅, 테마 토큰(VintageColors·VintageText 등), 자동 저장
  models/       # Project, SketchLine, Piece, Fabric, Placement, 바느질 선택
  data/         # 바느질 카탈로그
  geometry/     # 선분 교차, 스냅, 닫힌 영역·변 찾기, 나누기, 도형 (순수 Dart)
  providers/    # Riverpod 상태
  painters/     # 바느질 그리기(여러 화면에서 함께 씀)
  screens/      # splash, project_pick, sketch, pattern, arrange, fabric_drawer, stitch, preview
  services/     # 저장, 질감 캐시, 이미지 공유, 도안 PDF
  widgets/felt/ # 부직포 디자인 위젯(FeltPatch, FabricLetters, SewnLabel, 실 그리기 등)
test/
```

- **조각 찾기**: 선분을 평면 그래프로 만들고 교차점에서 쪼갠 뒤 닫힌 면을 찾아요(`lib/geometry/`).
- **천 채우기**: 천 이미지로 `ImageShader`를 만들고 조각 Path로 잘라요.
- **저장**: `hive_ce` 상자에 작품은 JSON 글로, 천 사진은 바이트 그대로 넣어요. 바뀔 때마다 자동으로 저장하고, 테스트에서는 `MemoryProjectStore`를 써요.
- **PDF**: 패키지 없이 `services/pattern_pdf.dart`에서 직접 써요(A4, 큰 조각은 여러 장으로 나눠요).

자세한 디자인 규칙과 작업 방식은 [CLAUDE.md](CLAUDE.md)에 있어요.

## 쓰인 자료

- **글꼴**
  - 대상: Jua, Gaegu, 고운바탕(Gowun Batang)
  - 라이선스: SIL Open Font License
  - 위치: `assets/fonts/`의 `*-OFL.txt`
  - 앱 정보 화면에도 함께 보여 줘요.
- **질감·천 사진**
  - 앱에서 쓰는 사진은 `assets/textures/app/`에 있어요. 긴 쪽을 1024px 이하로 줄인 사본이에요.
  - 원본은 `assets/textures/fabric/`과 `assets/textures/felt/`에 있어요.
  - 앱을 배포하기 전에 원본 사진마다 출처와 라이선스를 확인해 주세요.
