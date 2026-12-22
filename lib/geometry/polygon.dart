import 'dart:math';

import 'segment.dart';

/// 꼭짓점을 차례로 이은 닫힌 도형. 단위는 cm.
class Polygon {
  Polygon(List<Point<double>> points) : points = List.unmodifiable(points);

  final List<Point<double>> points;

  Iterable<Segment> get edges sync* {
    for (var i = 0; i < points.length; i++) {
      yield Segment(points[i], points[(i + 1) % points.length]);
    }
  }

  /// 신발끈 공식. 바깥 틀과 같은 방향으로 돌면 양수다.
  double get signedArea {
    var sum = 0.0;
    for (final edge in edges) {
      sum += edge.start.x * edge.end.y - edge.end.x * edge.start.y;
    }
    return sum / 2;
  }

  double get area => signedArea.abs();

  Rectangle<double> get bounds {
    var left = double.infinity, top = double.infinity;
    var right = -double.infinity, bottom = -double.infinity;
    for (final p in points) {
      left = min(left, p.x);
      top = min(top, p.y);
      right = max(right, p.x);
      bottom = max(bottom, p.y);
    }
    return Rectangle(left, top, right - left, bottom - top);
  }

  bool contains(Point<double> p) {
    var inside = false;
    for (final edge in edges) {
      final a = edge.start, b = edge.end;
      if ((a.y > p.y) != (b.y > p.y) &&
          p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
        inside = !inside;
      }
    }
    return inside;
  }

  double distanceToEdge(Point<double> p) =>
      edges.map((edge) => edge.distanceToPoint(p)).reduce(min);

  /// 바깥으로 [distance]만큼 넓힌 도형. 너무 뾰족한 모서리는 비스듬히 자른다.
  Polygon offset(double distance) {
    final outward = signedArea >= 0 ? 1.0 : -1.0;
    Point<double> normal(Point<double> a, Point<double> b) {
      final d = b - a;
      final length = a.distanceTo(b);
      return Point(d.y / length, -d.x / length) * outward;
    }

    final result = <Point<double>>[];
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final a = points[(i - 1 + n) % n], b = points[i], c = points[(i + 1) % n];
      final n1 = normal(a, b), n2 = normal(b, c);
      final sum = n1 + n2;
      final sumLength = sum.magnitude;
      final cosHalf = sumLength / 2;
      if (cosHalf < 1 / 3) {
        result
          ..add(b + n1 * distance)
          ..add(b + n2 * distance);
      } else {
        result.add(b + sum * (distance / (sumLength * cosHalf)));
      }
    }
    return Polygon(result);
  }
}
