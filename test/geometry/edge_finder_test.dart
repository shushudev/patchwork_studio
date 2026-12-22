import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/geometry/bezier.dart';
import 'package:patchwork_studio/geometry/edge_finder.dart';
import 'package:patchwork_studio/geometry/face_finder.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/geometry/shapes.dart';

Segment _line(double ax, double ay, double bx, double by) =>
    Segment(Point(ax, ay), Point(bx, by));

List<PatchEdge> _edges(
  List<Segment> lines, {
  double width = 40,
  double height = 20,
}) => findEdges(findFaces(width: width, height: height, lines: lines).faces);

List<PatchEdge> _of(List<PatchEdge> edges, EdgeKind kind) => [
  for (final edge in edges)
    if (edge.kind == kind) edge,
];

void main() {
  test('사각형 하나는 테두리 네 변', () {
    final edges = _edges(const []);
    expect(edges, hasLength(4));
    expect(_of(edges, EdgeKind.border), hasLength(4));
    expect(edges.map((e) => e.length).toList()..sort(), [20, 20, 40, 40]);
    expect(edges.every((e) => e.pieceKeys.length == 1), isTrue);
  });

  test('반으로 나누면 이음선 하나를 두 조각이 함께 쓴다', () {
    final faces = findFaces(
      width: 40,
      height: 20,
      lines: [_line(20, 0, 20, 20)],
    ).faces;
    final edges = findEdges(faces);
    // 위·아래 테두리는 이음선 끝에서 나뉜다: 2 + 2 + 양옆 2 = 테두리 6.
    expect(_of(edges, EdgeKind.border), hasLength(6));
    final seam = _of(edges, EdgeKind.seam).single;
    expect(seam.pieceKeys.toSet(), {faces[0].key, faces[1].key});
    expect(seam.length, closeTo(20, 1e-9));
  });

  test('십자선은 이음선 넷, 테두리 여덟', () {
    final edges = _edges([_line(20, 0, 20, 20), _line(0, 10, 40, 10)]);
    expect(_of(edges, EdgeKind.seam), hasLength(4));
    expect(_of(edges, EdgeKind.border), hasLength(8));
    expect(
      _of(edges, EdgeKind.seam).every((e) => e.pieceKeys.length == 2),
      isTrue,
    );
  });

  test('큰 조각 옆에 작은 조각 둘이 붙으면 이음선이 갈래에서 나뉜다', () {
    // 왼쪽 큰 조각 하나, 오른쪽은 위아래 두 조각(T자 이음).
    final faces = findFaces(
      width: 40,
      height: 20,
      lines: [_line(20, 0, 20, 20), _line(20, 10, 40, 10)],
    ).faces;
    expect(faces, hasLength(3));
    final edges = findEdges(faces);
    final seams = _of(edges, EdgeKind.seam);
    expect(seams, hasLength(3));
    final big = faces.firstWhere((f) => f.area == 400).key;
    expect(seams.where((e) => e.pieceKeys.contains(big)), hasLength(2));
    for (final seam in seams) {
      expect(
        seam.length,
        closeTo(seam.pieceKeys.contains(big) ? 10 : 20, 1e-9),
      );
    }
  });

  test('사각형 안의 원은 닫힌 이음선 하나', () {
    final circle = flattenPath(
      shapeAnchors(ShapeKind.circle, const Rectangle(12, 2, 16, 16)),
      closed: true,
    );
    final edges = _edges(circle);
    final seam = _of(edges, EdgeKind.seam).single;
    expect(seam.closed, isTrue);
    expect(seam.length, closeTo(pi * 16, 0.3));
    expect(_of(edges, EdgeKind.border), hasLength(4));
  });

  test('하트는 꺾인 두 곳에서 나뉘어 두 변', () {
    final heart = flattenPath(
      shapeAnchors(ShapeKind.heart, const Rectangle(12, 2, 16, 16)),
      closed: true,
    );
    final seams = _of(_edges(heart), EdgeKind.seam);
    expect(seams, hasLength(2));
    expect(seams.every((e) => !e.closed), isTrue);
  });

  test('이름표는 자리로만 정해져서 다시 찾아도 같고, 서로 겹치지 않는다', () {
    final lines = [_line(20, 0, 20, 20), _line(0, 10, 40, 10)];
    final first = _edges(lines).map((e) => e.key).toList();
    final again = _edges(lines.reversed.toList()).map((e) => e.key).toList();
    expect(again, first);
    expect(first.toSet(), hasLength(first.length));
  });

  test('변까지 거리', () {
    final seam = _of(_edges([_line(20, 0, 20, 20)]), EdgeKind.seam).single;
    expect(seam.distanceTo(const Point(23, 5)), closeTo(3, 1e-9));
    expect(seam.distanceTo(const Point(20, 25)), closeTo(5, 1e-9));
  });
}
