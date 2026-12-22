import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/bezier.dart';
import 'package:patchwork_studio/geometry/face_finder.dart';
import 'package:patchwork_studio/geometry/segment.dart';

/// 베지어 네 조각으로 만든 원.
List<Anchor> _circle(Point<double> c, double r) {
  final k = 0.5523 * r;
  Anchor at(double dx, double dy, double hx, double hy) => Anchor(
    c + Point(dx, dy),
    handleIn: c + Point(dx - hx, dy - hy),
    handleOut: c + Point(dx + hx, dy + hy),
  );
  return [at(r, 0, 0, k), at(0, r, -k, 0), at(-r, 0, 0, -k), at(0, -r, k, 0)];
}

List<Segment> _flat(List<Anchor> anchors, {bool closed = false}) =>
    flattenPath(anchors, closed: closed);

void main() {
  test('손잡이가 없으면 곧은 선분 그대로다', () {
    final segments = _flat(const [Anchor(Point(0, 0)), Anchor(Point(10, 0))]);
    expect(segments, hasLength(1));
    expect(segments.single.length, 10);
  });

  test('곡선은 0.05cm 안쪽 오차로 잘게 나뉜다', () {
    const c = Point(20.0, 10.0);
    final segments = _flat(_circle(c, 8), closed: true);
    expect(segments.length, greaterThan(16));
    for (final s in segments) {
      expect(s.start.distanceTo(c), closeTo(8, 0.01));
      expect(((s.start + s.end) * 0.5).distanceTo(c), closeTo(8, 0.05));
    }
    // 끝과 처음이 이어져 닫힌다.
    expect(segments.last.end, segments.first.start);
  });

  test('틀 안에 떠 있는 원은 원 조각과 구멍 난 바깥 조각이 된다', () {
    final result = findFaces(
      width: 40,
      height: 20,
      lines: _flat(_circle(const Point(20, 10), 8), closed: true),
    );
    final areas = [for (final f in result.faces) f.area]..sort();
    expect(areas, hasLength(2));
    expect(areas.first, closeTo(pi * 64, pi * 64 * 0.005));
    expect(areas.first + areas.last, closeTo(800, 1e-6));
  });

  test('틀 위에서 아래로 휘어진 곡선은 두 조각으로 나눈다', () {
    final result = findFaces(
      width: 40,
      height: 20,
      lines: _flat(const [
        Anchor(Point(10, 0), handleOut: Point(40, 5)),
        Anchor(Point(30, 20), handleIn: Point(0, 15)),
      ]),
    );
    expect(result.faces, hasLength(2));
    expect(
      result.faces.map((f) => f.area).reduce((a, b) => a + b),
      closeTo(800, 1e-6),
    );
    expect(result.looseEdges, isEmpty);
  });

  test('원 50개를 놓은 이불도 조각을 금방 찾는다', () {
    final lines = [
      for (var i = 0; i < 5; i++)
        for (var j = 0; j < 10; j++)
          ..._flat(
            _circle(Point(15.0 + i * 30, 10.0 + j * 20), 9),
            closed: true,
          ),
    ];
    final watch = Stopwatch()..start();
    final result = findFaces(width: 150, height: 200, lines: lines);
    watch.stop();
    // ignore: avoid_print
    print('원 50개(선분 ${lines.length}개): ${watch.elapsedMilliseconds}ms');
    expect(result.faces, hasLength(51));
    expect(watch.elapsedMilliseconds, lessThan(3000));
  });
}
