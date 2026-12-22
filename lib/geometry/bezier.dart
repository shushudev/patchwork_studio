import 'dart:math';

import 'segment.dart';

/// 곡선 위의 점 하나. 손잡이는 점의 절대 위치(cm)이고, 없으면 그 쪽은 꺾인 모서리다.
class Anchor {
  const Anchor(this.point, {this.handleIn, this.handleOut});

  final Point<double> point;

  /// 앞 점에서 들어오는 곡선을 당기는 손잡이.
  final Point<double>? handleIn;

  /// 다음 점으로 나가는 곡선을 당기는 손잡이.
  final Point<double>? handleOut;

  bool get isSmooth => handleIn != null || handleOut != null;

  Anchor shifted(Point<double> by) => Anchor(
    point + by,
    handleIn: handleIn == null ? null : handleIn! + by,
    handleOut: handleOut == null ? null : handleOut! + by,
  );

  /// 점만 옮기고 손잡이는 점을 따라오게 한다.
  Anchor movedTo(Point<double> to) => shifted(to - point);

  @override
  bool operator ==(Object other) =>
      other is Anchor &&
      other.point == point &&
      other.handleIn == handleIn &&
      other.handleOut == handleOut;

  @override
  int get hashCode => Object.hash(point, handleIn, handleOut);
}

/// 점들을 이은 선을 짧은 선분으로 잘게 나눈다. 곡선과의 차이는 [tolerance](cm) 이하.
List<Segment> flattenPath(
  List<Anchor> anchors, {
  bool closed = false,
  double tolerance = 0.03,
}) {
  final result = <Segment>[];
  final n = anchors.length;
  if (n < 2) return result;
  for (var i = 0; i < (closed ? n : n - 1); i++) {
    final a = anchors[i], b = anchors[(i + 1) % n];
    final c1 = a.handleOut ?? a.point, c2 = b.handleIn ?? b.point;
    final points = [a.point];
    if (c1 == a.point && c2 == b.point) {
      points.add(b.point);
    } else {
      _subdivide(a.point, c1, c2, b.point, tolerance, points, 0);
    }
    for (var k = 1; k < points.length; k++) {
      if (points[k - 1].distanceTo(points[k]) > geometryEpsilon) {
        result.add(Segment(points[k - 1], points[k]));
      }
    }
  }
  return result;
}

/// 충분히 평평해질 때까지 반으로 나눈다(드 카스텔조).
void _subdivide(
  Point<double> p0,
  Point<double> p1,
  Point<double> p2,
  Point<double> p3,
  double tolerance,
  List<Point<double>> out,
  int depth,
) {
  final chord = Segment(p0, p3);
  final flatness = max(chord.distanceToPoint(p1), chord.distanceToPoint(p2));
  if (depth >= 12 || flatness <= tolerance) {
    out.add(p3);
    return;
  }
  Point<double> mid(Point<double> a, Point<double> b) => (a + b) * 0.5;
  final p01 = mid(p0, p1), p12 = mid(p1, p2), p23 = mid(p2, p3);
  final p012 = mid(p01, p12), p123 = mid(p12, p23);
  final m = mid(p012, p123);
  _subdivide(p0, p01, p012, m, tolerance, out, depth + 1);
  _subdivide(m, p123, p23, p3, tolerance, out, depth + 1);
}

/// 곡선을 정확히 감싸는 네모(잘게 나누지 않고 곡선의 끝·꺾임점에서 계산).
Rectangle<double> anchorsBounds(List<Anchor> anchors, {bool closed = false}) {
  final xs = <double>[], ys = <double>[];
  for (final a in anchors) {
    xs.add(a.point.x);
    ys.add(a.point.y);
  }
  final n = anchors.length;
  for (var i = 0; i < (closed ? n : n - 1); i++) {
    final a = anchors[i], b = anchors[(i + 1) % n];
    final p0 = a.point, p1 = a.handleOut ?? a.point;
    final p2 = b.handleIn ?? b.point, p3 = b.point;
    for (final t in [
      ..._extremes(p0.x, p1.x, p2.x, p3.x),
      ..._extremes(p0.y, p1.y, p2.y, p3.y),
    ]) {
      final u = 1 - t;
      final p =
          p0 * (u * u * u) +
          p1 * (3 * u * u * t) +
          p2 * (3 * u * t * t) +
          p3 * (t * t * t);
      xs.add(p.x);
      ys.add(p.y);
    }
  }
  if (xs.isEmpty) return const Rectangle(0, 0, 0, 0);
  final left = xs.reduce(min), top = ys.reduce(min);
  return Rectangle(left, top, xs.reduce(max) - left, ys.reduce(max) - top);
}

/// 3차 베지어 한 축의 기울기가 0이 되는 t (0~1 사이).
List<double> _extremes(double a, double b, double c, double d) {
  // 미분: 3[(b-a)(1-t)² + 2(c-b)(1-t)t + (d-c)t²] = qa t² + qb t + qc
  final qa = -a + 3 * b - 3 * c + d;
  final qb = 2 * (a - 2 * b + c);
  final qc = b - a;
  final roots = <double>[];
  if (qa.abs() < 1e-12) {
    if (qb.abs() > 1e-12) roots.add(-qc / qb);
  } else {
    final disc = qb * qb - 4 * qa * qc;
    if (disc >= 0) {
      final r = sqrt(disc);
      roots
        ..add((-qb + r) / (2 * qa))
        ..add((-qb - r) / (2 * qa));
    }
  }
  return [
    for (final t in roots)
      if (t > 0 && t < 1) t,
  ];
}
