import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/divide.dart';
import 'package:patchwork_studio/geometry/polygon.dart';

final _square = Polygon(const [
  Point(0, 0),
  Point(10, 0),
  Point(10, 10),
  Point(0, 10),
]);

void main() {
  test('넓이, 크기, 안쪽 판별', () {
    expect(_square.area, 100);
    expect(_square.bounds, const Rectangle<double>(0, 0, 10, 10));
    expect(_square.contains(const Point(5, 5)), isTrue);
    expect(_square.contains(const Point(11, 5)), isFalse);
  });

  test('시접만큼 넓히면 사방으로 0.7cm씩 커진다', () {
    for (final polygon in [
      _square,
      Polygon(_square.points.reversed.toList()),
    ]) {
      final box = polygon.offset(0.7).bounds;
      expect(box.left, closeTo(-0.7, 1e-9));
      expect(box.width, closeTo(11.4, 1e-9));
      expect(box.height, closeTo(11.4, 1e-9));
    }
  });

  test('뾰족한 모서리는 시접이 너무 길어지지 않게 자른다', () {
    final sharp = Polygon(const [Point(0, 0), Point(40, 0), Point(0, 2)]);
    final box = sharp.offset(0.7).bounds;
    expect(box.right, lessThan(40 + 0.7 * 3));
  });

  test('딱 맞는 정사각형 나누기를 찾는다', () {
    expect(squareDivisions(45, 45).take(3).toList(), [
      (columns: 2, rows: 2),
      (columns: 3, rows: 3),
      (columns: 4, rows: 4),
    ]);
    expect(squareDivisions(120, 80).first, (columns: 3, rows: 2));
    expect(squareDivisions(20, 10).first, (columns: 2, rows: 1));
    expect(squareDivisions(21.3, 10), isEmpty);
  });

  test('나누기 선을 만든다', () {
    final lines = divisionLines(30, 20, (columns: 3, rows: 2));
    expect(lines, hasLength(3));
    expect(lines.first.start, const Point(10.0, 0.0));
  });
}
