import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/geometry/snap.dart';

Segment _line(double ax, double ay, double bx, double by) =>
    Segment(Point(ax, ay), Point(bx, by));

Snapper _snapper({List<Segment> lines = const [], double? gridStep}) =>
    Snapper(width: 45, height: 45, lines: lines, radius: 1, gridStep: gridStep);

/// 소수 계산 오차는 봐준다.
Matcher _near(Point<double> p) =>
    predicate<Point<double>>((q) => q.distanceTo(p) < 1e-9, '$p 근처');

void main() {
  test('작품 크기에 맞춰 격자 칸을 고른다', () {
    expect(gridStepFor(20, 10), 1);
    expect(gridStepFor(45, 45), 5);
    expect(gridStepFor(150, 200), 10);
  });

  test('가까운 모서리와 틀에 붙고, 멀면 그대로 둔다', () {
    final snapper = _snapper();
    expect(snapper.snap(const Point(0.5, 0.5)), _near(const Point(0.0, 0.0)));
    expect(snapper.snap(const Point(12.3, 0.8)), _near(const Point(12.3, 0.0)));
    expect(
      snapper.snap(const Point(44.4, 20.2)),
      _near(const Point(45.0, 20.2)),
    );
    expect(snapper.snap(const Point(12.3, 1.2)), _near(const Point(12.3, 1.2)));
  });

  test('선 끝과 교차점이 선 중간보다 먼저다', () {
    final snapper = _snapper(
      lines: [_line(10, 0, 10, 45), _line(0, 20, 30, 20)],
    );
    expect(
      snapper.snap(const Point(30.6, 20.1)),
      _near(const Point(30.0, 20.0)),
    );
    expect(
      snapper.snap(const Point(10.1, 20.7)).distanceTo(const Point(10, 20)),
      lessThan(1e-9),
    );
    expect(snapper.snap(const Point(10.6, 33)), _near(const Point(10.0, 33.0)));
  });

  test('격자를 켜면 틀 위의 눈금과 격자점에 붙는다', () {
    final snapper = _snapper(gridStep: 5);
    expect(snapper.snap(const Point(15.6, 0.4)), _near(const Point(15.0, 0.0)));
    expect(
      snapper.snap(const Point(20.4, 24.7)),
      _near(const Point(20.0, 25.0)),
    );
    expect(
      snapper.snap(const Point(22.4, 22.6)),
      _near(const Point(22.4, 22.6)),
    );
  });

  test('다른 선 위에서도 격자 눈금에 먼저 붙는다', () {
    final snapper = _snapper(
      lines: [_line(15, 20, 45, 20), _line(0, 0, 15, 20)],
      gridStep: 5,
    );
    expect(snapper.snap(const Point(30.4, 20.3)), _near(const Point(30, 20)));
    expect(snapper.snap(const Point(32.4, 20.3)), _near(const Point(32.4, 20)));
    expect(snapper.snap(const Point(7.4, 10.1)), _near(const Point(7.5, 10)));
  });

  test('칸이 딱 떨어지지 않아도 틀 밖의 격자점에는 붙지 않는다', () {
    final snapper = Snapper(
      width: 20.5,
      height: 10,
      lines: const [],
      radius: 0.6,
      gridStep: 1,
    );
    expect(
      snapper.snap(const Point(20.45, 5.1)),
      _near(const Point(20.5, 5.0)),
    );
  });

  test('선을 펴서 틀 안에 맞춘다', () {
    final line = _snapper().straighten(
      const Point(15, -8),
      const Point(15, 44.5),
    )!;
    expect(line.isSameAs(_line(15, 0, 15, 45)), isTrue);
  });

  test('쓸모없는 선은 남기지 않는다', () {
    final snapper = _snapper(lines: [_line(10, 0, 10, 45)]);
    // 틀과 겹치는 선, 이미 있는 선(반대 방향), 틀 밖의 선, 한 점으로 모이는 선
    expect(snapper.straighten(const Point(3, 0.4), const Point(40, 0.3)), null);
    expect(snapper.straighten(const Point(10, 45), const Point(10, 0)), null);
    expect(snapper.straighten(const Point(-3, 0), const Point(-3, 9)), null);
    expect(
      snapper.straighten(const Point(0.1, 0.1), const Point(0.6, 0.6)),
      null,
    );
  });
}
