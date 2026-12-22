import 'dart:math';

import '../geometry/face_finder.dart';
import 'project.dart';

/// 바느질할 때 조각 둘레에 더하는 여유(cm).
const seamAllowanceCm = 0.7;

/// 도안의 조각 하나. 번호는 1부터.
class Piece {
  const Piece({required this.number, required this.face});

  final int number;
  final Face face;

  String get key => face.key;

  Rectangle<double> bounds({required bool withSeam}) => withSeam
      ? face.outline.offset(seamAllowanceCm).bounds
      : face.outline.bounds;

  String sizeLabel({required bool withSeam}) {
    final box = bounds(withSeam: withSeam);
    return formatSize(box.width, box.height);
  }
}
