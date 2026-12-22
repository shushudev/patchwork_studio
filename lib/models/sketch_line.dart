import 'dart:math';

import '../geometry/bezier.dart';
import '../geometry/segment.dart';

/// 밑그림에 그은 선 하나. 직선은 점 두 개, 곡선은 손잡이가 있는 점 여러 개다.
class SketchLine {
  SketchLine({
    required this.id,
    required List<Anchor> anchors,
    this.closed = false,
  }) : anchors = List.unmodifiable(anchors);

  SketchLine.straight({required int id, required Segment segment})
    : this(id: id, anchors: [Anchor(segment.start), Anchor(segment.end)]);

  final int id;
  final List<Anchor> anchors;

  /// 첫 점과 마지막 점이 이어진 닫힌 모양인지.
  final bool closed;

  /// 조각 찾기·스냅·지우개에 쓰는 잘게 나눈 선분들.
  late final List<Segment> segments = flattenPath(anchors, closed: closed);

  bool get isStraight =>
      !closed && anchors.length == 2 && !anchors.any((a) => a.isSmooth);

  /// 스냅할 때 붙는 점들.
  Iterable<Point<double>> get corners => anchors.map((a) => a.point);

  SketchLine withAnchors(List<Anchor> anchors) =>
      SketchLine(id: id, anchors: anchors, closed: closed);

  double distanceTo(Point<double> p) =>
      segments.map((s) => s.distanceToPoint(p)).fold(double.infinity, min);
}
