import '../data/stitch_catalog.dart';

/// 바느질의 기본 실 색: 바랜 크림색.
const defaultThreadColor = 0xFFF3E6CF;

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
