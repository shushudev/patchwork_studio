import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/face_finder.dart';
import 'package:patchwork_studio/geometry/segment.dart';

Segment _line(double ax, double ay, double bx, double by) =>
    Segment(Point(ax, ay), Point(bx, by));

FaceResult _find(
  List<Segment> lines, {
  double width = 40,
  double height = 20,
}) => findFaces(width: width, height: height, lines: lines);

List<double> _areas(FaceResult result) => [
  for (final face in result.faces) face.area,
];

void main() {
  test('선이 없으면 틀 하나가 한 조각이다', () {
    final result = _find(const []);
    expect(_areas(result), [800]);
    expect(result.faces.single.outline.points, hasLength(4));
    expect(result.looseEdges, isEmpty);
  });

  test('십자선은 네 조각, 위에서 아래·왼쪽에서 오른쪽 순서', () {
    final result = _find([_line(20, 0, 20, 20), _line(0, 10, 40, 10)]);
    expect(_areas(result), [200, 200, 200, 200]);
    expect(
      [for (final f in result.faces) f.outline.bounds.topLeft],
      const [Point(0, 0), Point(20, 0), Point(0, 10), Point(20, 10)],
    );
    // 쪼개진 변 가운데의 꼭짓점은 남지 않는다.
    for (final face in result.faces) {
      expect(face.outline.points, hasLength(4));
    }
  });

  test('대각선은 세모 두 조각', () {
    final result = _find([_line(0, 0, 40, 20)]);
    expect(_areas(result), [400, 400]);
    expect(result.faces.every((f) => f.outline.points.length == 3), isTrue);
  });

  test('T자로 만난 선도 칸을 닫는다', () {
    final result = _find([_line(20, 0, 20, 20), _line(20, 10, 40, 10)]);
    expect(_areas(result)..sort(), [200, 200, 400]);
  });

  test('어디에도 닿지 않은 선은 조각을 나누지 않고 따로 알려 준다', () {
    final result = _find([
      _line(20, 0, 20, 12),
      _line(5, 5, 9, 9),
      _line(20, 10, 40, 10),
    ]);
    expect(_areas(result)..sort(), [200, 600]);
    final loose = result.looseEdges.fold(0.0, (sum, e) => sum + e.length);
    expect(loose, closeTo(2 + sqrt(32), 1e-6));
  });

  test('겹쳐 그은 선은 한 번만 센다', () {
    final result = _find([_line(0, 10, 30, 10), _line(10, 10, 40, 10)]);
    expect(_areas(result), [400, 400]);
  });

  test('칸 안에 떠 있는 칸은 바깥 칸에 구멍을 낸다', () {
    final result = _find([
      _line(10, 5, 20, 5),
      _line(20, 5, 20, 15),
      _line(20, 15, 10, 15),
      _line(10, 15, 10, 5),
    ]);
    expect(_areas(result)..sort(), [100, 700]);
    final outer = result.faces.firstWhere((f) => f.holes.isNotEmpty);
    expect(outer.contains(const Point(15, 10)), isFalse);
    expect(outer.contains(const Point(5, 10)), isTrue);
  });

  test('모양이 같으면 같은 key, 번호 자리는 칸 안에 있다', () {
    final a = _find([_line(20, 0, 20, 20)]).faces.first;
    final b = _find([_line(20, 0, 20, 20), _line(30, 0, 30, 20)]).faces.first;
    expect(a.key, b.key);
    final spot = a.labelSpot;
    expect(a.contains(spot.point), isTrue);
    expect(spot.room, greaterThan(8));
  });

  test('똑같이 나눈 선에서도 칸 수가 맞다', () {
    final lines = [
      for (var i = 1; i < 7; i++) _line(45 * i / 7, 0, 45 * i / 7, 45),
      for (var j = 1; j < 7; j++) _line(0, 45 * j / 7, 45, 45 * j / 7),
    ];
    final result = findFaces(width: 45, height: 45, lines: lines);
    expect(result.faces, hasLength(49));
    for (final face in result.faces) {
      expect(face.area, closeTo(45 * 45 / 49, 1e-6));
    }
  });
}
