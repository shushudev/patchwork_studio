import 'dart:math';

import 'piece.dart';
import 'placement.dart';

/// 천을 자를 때 버려지는 몫까지 넉넉히 더하는 비율.
const fabricWasteRatio = 0.15;

/// 천 한 가지에 필요한 양.
class FabricNeed {
  const FabricNeed({
    required this.fabricId,
    required this.pieceNumbers,
    required this.areaCm2,
  });

  final String fabricId;

  /// 이 천을 쓰는 조각 번호.
  final List<int> pieceNumbers;

  /// 시접 포함 조각 넓이의 합(cm²).
  final double areaCm2;

  /// 버려지는 몫까지 더한 넓이.
  double get withWasteCm2 => areaCm2 * (1 + fabricWasteRatio);

  /// 이만한 정사각형 천 한 장이면 넉넉하다(cm, 1cm 단위로 올림).
  int get squareSideCm => sqrt(withWasteCm2).ceil();
}

/// 천마다 필요한 대략적인 넓이. 많이 쓰는 천부터.
List<FabricNeed> fabricNeeds(
  List<Piece> pieces,
  Map<String, Placement> fills, {
  bool withSeam = true,
}) {
  final byFabric = <String, ({List<int> numbers, double area})>{};
  for (final piece in pieces) {
    final fill = fills[piece.key];
    if (fill == null) continue;
    final outline = withSeam
        ? piece.face.outline.offset(seamAllowanceCm)
        : piece.face.outline;
    final area =
        outline.area -
        piece.face.holes.fold(0.0, (sum, hole) => sum + hole.area);
    final before = byFabric[fill.fabricId];
    byFabric[fill.fabricId] = (
      numbers: [...?before?.numbers, piece.number],
      area: (before?.area ?? 0) + area,
    );
  }
  return [
    for (final MapEntry(:key, :value) in byFabric.entries)
      FabricNeed(
        fabricId: key,
        pieceNumbers: value.numbers,
        areaCm2: value.area,
      ),
  ]..sort((a, b) => b.areaCm2.compareTo(a.areaCm2));
}
