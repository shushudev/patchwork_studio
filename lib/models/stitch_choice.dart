import '../data/stitch_catalog.dart';

/// 바느질의 기본 실 색: 연한 고동색. 밝은 천과 빈 조각 위에서도 잘 보인다.
const defaultThreadColor = 0xFF5A463C;

/// 고를 수 있는 실 색: 고동, 크림, 더스티 로즈, 세이지, 머스터드, 바랜 데님, 러스트.
/// 테마 색을 실답게 조금 짙게 섞었다. 원색과 검정은 넣지 않는다.
const threadColors = [
  (name: '고동', color: defaultThreadColor),
  (name: '크림', color: 0xFFF3E6CF),
  (name: '더스티 로즈', color: 0xFFB8716C),
  (name: '세이지', color: 0xFF7E8E6E),
  (name: '머스터드', color: 0xFFC0912F),
  (name: '바랜 데님', color: 0xFF56708C),
  (name: '러스트', color: 0xFFA0532F),
];

/// 변 하나에 정한 바느질.
class StitchChoice {
  const StitchChoice({
    required this.style,
    this.threadColor = defaultThreadColor,
    required this.spacingMm,
  });

  /// 도감의 기본 땀 간격으로 시작한다.
  StitchChoice.of(StitchStyle style)
    : this(style: style, spacingMm: style.info.spacingMm);

  final StitchStyle style;

  /// 0xAARRGGBB.
  final int threadColor;
  final double spacingMm;

  @override
  bool operator ==(Object other) =>
      other is StitchChoice &&
      other.style == style &&
      other.threadColor == threadColor &&
      other.spacingMm == spacingMm;

  @override
  int get hashCode => Object.hash(style, threadColor, spacingMm);
}
