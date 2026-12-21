import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/segment.dart';

Segment _line(double ax, double ay, double bx, double by) =>
    Segment(Point(ax, ay), Point(bx, by));

void main() {
  test('점에서 가장 가까운 곳은 선분을 벗어나지 않는다', () {
    final line = _line(0, 0, 10, 0);
    expect(line.closestPointTo(const Point(4, 3)), const Point(4.0, 0.0));
    expect(line.closestPointTo(const Point(-5, 3)), const Point(0.0, 0.0));
    expect(line.distanceToPoint(const Point(13, 4)), 5);
    expect(_line(2, 2, 2, 2).distanceToPoint(const Point(2, 5)), 3);
  });

  test('만나는 점을 찾는다', () {
    final cross = _line(0, 0, 10, 10).intersection(_line(0, 10, 10, 0))!;
    expect(cross.distanceTo(const Point(5, 5)), lessThan(1e-9));
    // 한쪽 끝이 다른 선에 닿기만 해도 만난 것이다.
    expect(_line(5, 0, 5, 5).intersection(_line(0, 5, 10, 5)), isNotNull);
    expect(_line(0, 0, 1, 1).intersection(_line(0, 10, 10, 0)), isNull);
    expect(_line(0, 0, 10, 0).intersection(_line(0, 1, 10, 1)), isNull);
  });

  test('선분 사이의 거리를 잰다', () {
    expect(_line(0, 0, 10, 0).distanceToSegment(_line(5, -5, 5, 5)), 0);
    expect(_line(0, 0, 10, 0).distanceToSegment(_line(0, 3, 10, 3)), 3);
    expect(_line(0, 0, 10, 0).distanceToSegment(_line(5, 2, 5, 9)), 2);
  });

  test('틀 밖으로 나간 부분을 자른다', () {
    final clipped = _line(-10, 5, 30, 5).clipToFrame(20, 10)!;
    expect(clipped.isSameAs(_line(0, 5, 20, 5)), isTrue);
    expect(
      _line(1, 1, 9, 9).clipToFrame(20, 10)!.isSameAs(_line(1, 1, 9, 9)),
      isTrue,
    );
    expect(_line(-5, -1, 30, -1).clipToFrame(20, 10), isNull);
    expect(_line(-6, 3, 3, -6).clipToFrame(20, 10), isNull);
  });
}
