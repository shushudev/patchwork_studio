import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/bezier.dart';
import 'package:patchwork_studio/geometry/face_finder.dart';
import 'package:patchwork_studio/geometry/shapes.dart';

List<Face> _faces(List<List<Anchor>> shapes, {double w = 40, double h = 40}) =>
    findFaces(
      width: w,
      height: h,
      lines: [for (final s in shapes) ...flattenPath(s, closed: true)],
    ).faces;

void main() {
  test('도형마다 고른 네모에 꼭 맞게 놓인다', () {
    const box = Rectangle(5.0, 6.0, 20.0, 12.0);
    for (final kind in ShapeKind.values) {
      final b = anchorsBounds(shapeAnchors(kind, box), closed: true);
      expect(b.left, closeTo(5, 1e-9), reason: kind.label);
      expect(b.top, closeTo(6, 1e-9), reason: kind.label);
      expect(b.width, closeTo(20, 1e-9), reason: kind.label);
      expect(b.height, closeTo(12, 1e-9), reason: kind.label);
    }
  });

  test('끌어서 놓으면 도형 비율을 지키고, 거꾸로 끌어도 된다', () {
    for (final kind in ShapeKind.values) {
      final box = shapeBoxFromDrag(
        kind,
        const Point(30, 30),
        const Point(20, 10),
      );
      expect(box.width / box.height, closeTo(kind.aspect, 1e-9));
      expect(box.right, closeTo(30, 1e-9));
      expect(box.bottom, closeTo(30, 1e-9));
      expect(
        box.width >= 10 - 1e-9 && box.height >= 20 - 1e-9,
        isTrue,
        reason: '끈 범위를 덮는다',
      );
    }
    expect(ShapeKind.circle.aspect, closeTo(1, 1e-3));
  });

  test('틀 안에 놓은 도형은 도형 조각과 구멍 난 바깥 조각이 된다', () {
    for (final kind in ShapeKind.values) {
      final shape = shapeAnchors(
        kind,
        shapeBoxAround(kind, const Point(20, 20), 16),
      );
      final faces = _faces([shape]);
      expect(faces, hasLength(2), reason: kind.label);
      final areas = [for (final f in faces) f.area]..sort();
      expect(areas.first + areas.last, closeTo(1600, 1e-6));
    }
  });

  test('도형 넓이가 그럴듯하다', () {
    double area(ShapeKind kind) {
      final faces = _faces([
        shapeAnchors(kind, const Rectangle(10.0, 10.0, 20.0, 20.0)),
      ]);
      return faces.map((f) => f.area).reduce(min);
    }

    expect(area(ShapeKind.circle), closeTo(pi * 100, 1));
    // 별은 원보다 훨씬 작고, 육각형·꽃은 그 사이.
    expect(area(ShapeKind.star), lessThan(area(ShapeKind.flower)));
    expect(area(ShapeKind.flower), lessThan(area(ShapeKind.circle)));
    expect(area(ShapeKind.heart), greaterThan(150));
  });

  test('겹친 원 두 개는 겹친 곳까지 네 조각으로 나뉜다', () {
    final a = shapeAnchors(
      ShapeKind.circle,
      shapeBoxAround(ShapeKind.circle, const Point(16, 20), 16),
    );
    final b = shapeAnchors(
      ShapeKind.circle,
      shapeBoxAround(ShapeKind.circle, const Point(24, 20), 16),
    );
    expect(_faces([a, b]), hasLength(4));
  });

  test('틀에 걸친 도형은 틀 안쪽만 조각이 된다', () {
    final heart = shapeAnchors(
      ShapeKind.heart,
      shapeBoxAround(ShapeKind.heart, const Point(40, 20), 16),
    );
    final result = findFaces(
      width: 40,
      height: 40,
      lines: [
        for (final s in flattenPath(heart, closed: true))
          if (s.clipToFrame(40, 40) case final inside?) inside,
      ],
    );
    expect(result.faces, hasLength(2));
    expect(result.looseEdges, isEmpty);
  });
}
