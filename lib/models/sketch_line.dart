import '../geometry/segment.dart';

/// 밑그림에 그은 선 하나.
class SketchLine {
  const SketchLine({required this.id, required this.segment});

  final int id;
  final Segment segment;
}
