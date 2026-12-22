import 'dart:typed_data';

/// 천 무늬의 종류와 무늬 한 번이 반복되는 길이(cm).
enum FabricPattern {
  solid(1),
  dots(2),
  gingham(1.2),
  stripes(1.5),
  flowers(3),
  crosses(1.5),
  diagonal(1.2),
  linen(0.5),

  /// 내가 찍거나 고른 사진. 무늬는 사진 그대로다.
  photo(1);

  const FabricPattern(this.periodCm);

  final double periodCm;
}

class Fabric {
  const Fabric({
    required this.id,
    required this.name,
    required this.pattern,
    required this.base,
    required this.ink,
    this.photo,
    this.photoWidthCm,
  });

  final String id;
  final String name;
  final FabricPattern pattern;

  /// 바탕색과 무늬색 (0xAARRGGBB).
  final int base;
  final int ink;

  /// 사진 천의 이미지(PNG)와, 그 사진 가로의 실제 길이(cm).
  final Uint8List? photo;
  final double? photoWidthCm;

  bool get isPhoto => photo != null;
}

/// 내 천을 넣기 전에 바로 대 볼 수 있는 기본 천.
const builtInFabrics = [
  Fabric(
    id: 'pink-dots',
    name: '분홍 물방울',
    pattern: FabricPattern.dots,
    base: 0xFFF6CFCB,
    ink: 0xFFFFFFFF,
  ),
  Fabric(
    id: 'mint-gingham',
    name: '민트 체크',
    pattern: FabricPattern.gingham,
    base: 0xFFF4FAF5,
    ink: 0xFF9CCBAA,
  ),
  Fabric(
    id: 'butter-stripes',
    name: '버터 줄무늬',
    pattern: FabricPattern.stripes,
    base: 0xFFFFF8DD,
    ink: 0xFFE9CF6B,
  ),
  Fabric(
    id: 'sky-flowers',
    name: '하늘 꽃무늬',
    pattern: FabricPattern.flowers,
    base: 0xFFCBE0EE,
    ink: 0xFFFFFFFF,
  ),
  Fabric(
    id: 'lavender-solid',
    name: '라벤더 민무늬',
    pattern: FabricPattern.solid,
    base: 0xFFDDD3EC,
    ink: 0xFFDDD3EC,
  ),
  Fabric(
    id: 'peach-crosses',
    name: '복숭아 십자',
    pattern: FabricPattern.crosses,
    base: 0xFFF9DDBB,
    ink: 0xFFE08F6A,
  ),
  Fabric(
    id: 'cream-diagonal',
    name: '크림 사선',
    pattern: FabricPattern.diagonal,
    base: 0xFFFFFCF5,
    ink: 0xFFF0A9A0,
  ),
  Fabric(
    id: 'denim',
    name: '청 데님',
    pattern: FabricPattern.linen,
    base: 0xFF7F9BB8,
    ink: 0xFF9DB5CC,
  ),
];
