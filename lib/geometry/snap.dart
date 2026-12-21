import 'dart:math';

import 'segment.dart';

/// 작품 크기에 어울리는 격자 한 칸의 크기(cm).
double gridStepFor(double width, double height) {
  final longest = max(width, height);
  if (longest <= 30) return 1;
  if (longest <= 100) return 5;
  return 10;
}

/// 선 끝이 가까이 오면 붙여 주는 도우미.
class Snapper {
  Snapper({
    required this.width,
    required this.height,
    required this.lines,
    required this.radius,
    this.gridStep,
  });

  final double width;
  final double height;
  final List<Segment> lines;

  /// 이 거리(cm) 안에 있으면 붙는다.
  final double radius;

  /// null이면 격자에는 붙지 않는다.
  final double? gridStep;

  late final List<Segment> _frame = [
    Segment(const Point(0, 0), Point(width, 0)),
    Segment(Point(width, 0), Point(width, height)),
    Segment(Point(width, height), Point(0, height)),
    Segment(Point(0, height), const Point(0, 0)),
  ];

  /// 틀 모서리, 선 끝, 선끼리 만나는 점.
  late final List<Point<double>> _corners = [
    for (final edge in _frame) edge.start,
    for (final line in lines) ...[line.start, line.end],
    for (var i = 0; i < lines.length; i++)
      for (var j = i + 1; j < lines.length; j++)
        if (lines[i].intersection(lines[j]) case final crossing?) crossing,
  ];

  /// 모서리·선 끝 → 틀·다른 선 위의 격자 눈금 → 틀·다른 선 → 격자점 순서로 붙는다.
  Point<double> snap(Point<double> p) =>
      _nearest(p, _corners) ??
      _nearest(p, _ticks(p)) ??
      _nearest(p, [
        for (final edge in [..._frame, ...lines]) edge.closestPointTo(p),
      ]) ??
      _nearest(p, _gridPoint(p)) ??
      p;

  /// 손으로 그은 선을 틀 안의 곧은 선으로 편다. 남길 선이 없으면 null.
  Segment? straighten(Point<double> from, Point<double> to) {
    final clipped = Segment(from, to).clipToFrame(width, height);
    if (clipped == null) return null;
    final line = Segment(snap(clipped.start), snap(clipped.end));
    if (line.length < geometryEpsilon || _liesOnFrame(line)) return null;
    if (lines.any(line.isSameAs)) return null;
    return line;
  }

  Point<double>? _nearest(Point<double> p, Iterable<Point<double>> targets) {
    Point<double>? best;
    var bestDistance = radius;
    for (final target in targets) {
      final distance = target.distanceTo(p);
      if (distance <= bestDistance) {
        best = target;
        bestDistance = distance;
      }
    }
    return best;
  }

  double _tick(double value, double step) => (value / step).round() * step;

  /// 틀이나 다른 선이 가까운 격자 줄과 만나는 점.
  List<Point<double>> _ticks(Point<double> p) {
    final step = gridStep;
    if (step == null) return const [];
    final x = _tick(p.x, step), y = _tick(p.y, step);
    final gridLines = [
      if (x >= 0 && x <= width) Segment(Point(x, 0), Point(x, height)),
      if (y >= 0 && y <= height) Segment(Point(0, y), Point(width, y)),
    ];
    return [
      for (final edge in [..._frame, ...lines])
        for (final gridLine in gridLines)
          if (edge.intersection(gridLine) case final tick?) tick,
    ];
  }

  List<Point<double>> _gridPoint(Point<double> p) {
    final step = gridStep;
    if (step == null) return const [];
    final x = _tick(p.x, step), y = _tick(p.y, step);
    return [if (x >= 0 && x <= width && y >= 0 && y <= height) Point(x, y)];
  }

  /// 틀과 겹치는 선은 조각을 나누지 않는다.
  bool _liesOnFrame(Segment line) => _frame.any(
    (edge) =>
        edge.distanceToPoint(line.start) < geometryEpsilon &&
        edge.distanceToPoint(line.end) < geometryEpsilon,
  );
}
