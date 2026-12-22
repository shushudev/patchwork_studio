import 'dart:math';

/// 조각 하나에 천을 어떻게 놓았는지.
class Placement {
  const Placement({
    required this.fabricId,
    required this.offset,
    this.scale = 1,
    this.rotation = 0,
  });

  final String fabricId;

  /// 무늬 한가운데가 놓인 종이 위 자리(cm).
  final Point<double> offset;

  /// 1이면 실제 크기.
  final double scale;

  /// 라디안.
  final double rotation;

  Placement copyWith({
    Point<double>? offset,
    double? scale,
    double? rotation,
  }) => Placement(
    fabricId: fabricId,
    offset: offset ?? this.offset,
    scale: scale ?? this.scale,
    rotation: rotation ?? this.rotation,
  );

  @override
  bool operator ==(Object other) =>
      other is Placement &&
      other.fabricId == fabricId &&
      other.offset == offset &&
      other.scale == scale &&
      other.rotation == rotation;

  @override
  int get hashCode => Object.hash(fabricId, offset, scale, rotation);
}
