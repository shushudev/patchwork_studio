import 'dart:math';

/// 이만큼(cm)보다 가까우면 같은 자리로 본다.
const geometryEpsilon = 1e-6;

/// 두 점을 잇는 선분. 단위는 cm이고 바깥 틀의 왼쪽 위가 (0, 0)이다.
class Segment {
  const Segment(this.start, this.end);

  final Point<double> start;
  final Point<double> end;

  double get length => start.distanceTo(end);

  Point<double> closestPointTo(Point<double> p) {
    final d = end - start;
    final lengthSquared = d.x * d.x + d.y * d.y;
    if (lengthSquared == 0) return start;
    final t = ((p.x - start.x) * d.x + (p.y - start.y) * d.y) / lengthSquared;
    if (t <= 0) return start;
    if (t >= 1) return end;
    return start + d * t;
  }

  double distanceToPoint(Point<double> p) => closestPointTo(p).distanceTo(p);

  /// 두 선분이 만나는 점. 나란하거나 만나지 않으면 null.
  Point<double>? intersection(Segment other) {
    final d = end - start, e = other.end - other.start;
    final cross = d.x * e.y - d.y * e.x;
    if (cross.abs() <= 1e-9 * length * other.length) return null;
    final gap = other.start - start;
    final t = (gap.x * e.y - gap.y * e.x) / cross;
    final u = (gap.x * d.y - gap.y * d.x) / cross;
    final tSlack = geometryEpsilon / length;
    final uSlack = geometryEpsilon / other.length;
    if (t < -tSlack || t > 1 + tSlack || u < -uSlack || u > 1 + uSlack) {
      return null;
    }
    return start + d * t.clamp(0.0, 1.0);
  }

  double distanceToSegment(Segment other) {
    if (intersection(other) != null) return 0;
    return [
      distanceToPoint(other.start),
      distanceToPoint(other.end),
      other.distanceToPoint(start),
      other.distanceToPoint(end),
    ].reduce(min);
  }

  /// 0~[width], 0~[height] 틀 안에 있는 부분만 남긴다. 하나도 없으면 null.
  Segment? clipToFrame(double width, double height) {
    final d = end - start;
    var enter = 0.0, leave = 1.0;
    for (final (step, room) in [
      (-d.x, start.x),
      (d.x, width - start.x),
      (-d.y, start.y),
      (d.y, height - start.y),
    ]) {
      if (step == 0) {
        if (room < 0) return null;
      } else if (step < 0) {
        enter = max(enter, room / step);
      } else {
        leave = min(leave, room / step);
      }
    }
    if (enter > leave) return null;
    Point<double> at(double t) {
      final p = start + d * t;
      return Point(p.x.clamp(0.0, width), p.y.clamp(0.0, height));
    }

    return Segment(at(enter), at(leave));
  }

  /// 방향이 반대여도 같은 자리에 있으면 같은 선으로 본다.
  bool isSameAs(Segment other) {
    bool near(Point<double> a, Point<double> b) =>
        a.distanceTo(b) < geometryEpsilon;
    return (near(start, other.start) && near(end, other.end)) ||
        (near(start, other.end) && near(end, other.start));
  }

  @override
  String toString() => 'Segment($start, $end)';
}
