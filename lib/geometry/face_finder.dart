import 'dart:math';

import 'polygon.dart';
import 'segment.dart';

/// 선으로 닫힌 칸 하나. 칸 안에 따로 떠 있는 칸이 있으면 [holes]로 뚫려 있다.
class Face {
  Face(this.outline, [List<Polygon> holes = const []])
    : holes = List.unmodifiable(holes);

  final Polygon outline;
  final List<Polygon> holes;

  double get area =>
      outline.area - holes.fold(0.0, (sum, hole) => sum + hole.area);

  bool contains(Point<double> p) =>
      outline.contains(p) && !holes.any((hole) => hole.contains(p));

  /// 같은 모양이면 같은 값. 선을 고쳐도 그대로인 칸을 알아보는 데 쓴다.
  late final String key = [
    _shapeKey(outline),
    for (final hole in holes) _shapeKey(hole),
  ].join('|');

  static String _shapeKey(Polygon polygon) {
    final corners = [
      for (final p in polygon.points)
        '${(p.x * 100).round()},${(p.y * 100).round()}',
    ]..sort();
    return corners.join(' ');
  }

  /// 번호를 적기 좋은 자리와, 그 자리에서 가장 가까운 테두리까지의 거리.
  ({Point<double> point, double room}) get labelSpot {
    final box = outline.bounds;
    var best = Point(box.left + box.width / 2, box.top + box.height / 2);
    var bestRoom = -1.0;
    const steps = 16;
    for (var i = 0; i < steps; i++) {
      for (var j = 0; j < steps; j++) {
        final p = Point(
          box.left + box.width * (i + 0.5) / steps,
          box.top + box.height * (j + 0.5) / steps,
        );
        if (!contains(p)) continue;
        final room = [
          outline.distanceToEdge(p),
          for (final hole in holes) hole.distanceToEdge(p),
        ].reduce(min);
        if (room > bestRoom) {
          best = p;
          bestRoom = room;
        }
      }
    }
    return (point: best, room: max(bestRoom, 0));
  }
}

class FaceResult {
  const FaceResult({required this.faces, required this.looseEdges});

  /// 위에서 아래, 왼쪽에서 오른쪽 순서로 놓인 칸들.
  final List<Face> faces;

  /// 어느 칸도 닫지 못한 선 조각들.
  final List<Segment> looseEdges;
}

/// 바깥 틀과 [lines]를 평면 그래프로 만들어 닫힌 칸을 모두 찾는다.
///
/// 1. 선이 만나는 곳마다 쪼갠다. 2. 끝이 어디에도 닿지 않은 선을 걷어 낸다.
/// 3. 꼭짓점마다 다음 선을 각도 순서로 골라 가며 칸을 한 바퀴씩 돈다.
FaceResult findFaces({
  required double width,
  required double height,
  required List<Segment> lines,
  double tolerance = 1e-4,
}) {
  final segments = [
    Segment(const Point(0, 0), Point(width, 0)),
    Segment(Point(width, 0), Point(width, height)),
    Segment(Point(width, height), Point(0, height)),
    Segment(Point(0, height), const Point(0, 0)),
    for (final line in lines)
      if (line.length > tolerance) line,
  ];

  // 1. 쪼개기
  final vertices = <Point<double>>[];
  int vertexAt(Point<double> p) {
    for (var i = 0; i < vertices.length; i++) {
      if (vertices[i].distanceTo(p) <= tolerance) return i;
    }
    vertices.add(p);
    return vertices.length - 1;
  }

  final around = <int, Set<int>>{};
  for (var i = 0; i < segments.length; i++) {
    final s = segments[i];
    final d = s.end - s.start;
    final lengthSquared = d.x * d.x + d.y * d.y;
    double at(Point<double> p) =>
        (((p.x - s.start.x) * d.x + (p.y - s.start.y) * d.y) / lengthSquared)
            .clamp(0.0, 1.0);

    final cuts = <double>{0, 1};
    for (var j = 0; j < segments.length; j++) {
      if (i == j) continue;
      final other = segments[j];
      if (s.intersection(other) case final crossing?) cuts.add(at(crossing));
      for (final end in [other.start, other.end]) {
        if (s.distanceToPoint(end) <= tolerance) cuts.add(at(end));
      }
    }
    final sorted = cuts.toList()..sort();
    var previous = vertexAt(s.start);
    for (final t in sorted.skip(1)) {
      final next = vertexAt(t == 1 ? s.end : s.start + d * t);
      if (next != previous) {
        around.putIfAbsent(previous, () => {}).add(next);
        around.putIfAbsent(next, () => {}).add(previous);
      }
      previous = next;
    }
  }

  // 2. 끝이 떠 있는 선 걷어 내기
  final looseEdges = <Segment>[];
  final dangling = [
    for (final entry in around.entries)
      if (entry.value.length <= 1) entry.key,
  ];
  while (dangling.isNotEmpty) {
    final v = dangling.removeLast();
    final neighbors = around[v];
    if (neighbors == null || neighbors.length > 1) continue;
    for (final w in neighbors) {
      looseEdges.add(Segment(vertices[v], vertices[w]));
      around[w]!.remove(v);
      if (around[w]!.length <= 1) dangling.add(w);
    }
    around.remove(v);
  }

  // 이어진 덩어리 나누기. 바깥 틀과 이어지지 않은 덩어리는 칸 안의 섬이다.
  final group = <int, int>{};
  for (final start in around.keys) {
    if (group.containsKey(start)) continue;
    final stack = [start];
    group[start] = start;
    while (stack.isNotEmpty) {
      for (final w in around[stack.removeLast()]!) {
        if (group.containsKey(w)) continue;
        group[w] = start;
        stack.add(w);
      }
    }
  }
  final frameGroup = group[vertexAt(const Point(0, 0))];

  // 3. 칸 돌기
  double angle(int from, int to) => atan2(
    vertices[to].y - vertices[from].y,
    vertices[to].x - vertices[from].x,
  );
  final sortedAround = {
    for (final entry in around.entries)
      entry.key: entry.value.toList()
        ..sort((a, b) => angle(entry.key, a).compareTo(angle(entry.key, b))),
  };

  final visited = <(int, int)>{};
  final faces = <({Polygon polygon, int group})>[];
  final islands = <({Polygon polygon, int group})>[];
  final minArea = tolerance * tolerance;
  for (final entry in sortedAround.entries) {
    for (final first in entry.value) {
      var a = entry.key, b = first;
      final cycle = <Point<double>>[];
      while (visited.add((a, b))) {
        cycle.add(vertices[a]);
        final next = sortedAround[b]!;
        final c = next[(next.indexOf(a) - 1 + next.length) % next.length];
        a = b;
        b = c;
      }
      if (cycle.length < 3) continue;
      final polygon = _withoutStraightCorners(cycle);
      final area = Polygon(cycle).signedArea;
      final owner = group[entry.key]!;
      if (area > minArea) {
        faces.add((polygon: polygon, group: owner));
      } else if (area < -minArea && owner != frameGroup) {
        islands.add((polygon: polygon, group: owner));
      }
    }
  }

  // 섬은 그 섬을 감싼 가장 작은 칸에 구멍으로 뚫는다.
  final holes = {for (var i = 0; i < faces.length; i++) i: <Polygon>[]};
  for (final island in islands) {
    int? owner;
    for (var i = 0; i < faces.length; i++) {
      final face = faces[i];
      if (face.group == island.group ||
          !face.polygon.contains(island.polygon.points.first)) {
        continue;
      }
      if (owner == null || face.polygon.area < faces[owner].polygon.area) {
        owner = i;
      }
    }
    if (owner != null) holes[owner]!.add(island.polygon);
  }

  final result = [
    for (var i = 0; i < faces.length; i++) Face(faces[i].polygon, holes[i]!),
  ];
  int rounded(double v) => (v * 100).round();
  result.sort((a, b) {
    final boxA = a.outline.bounds, boxB = b.outline.bounds;
    final byTop = rounded(boxA.top).compareTo(rounded(boxB.top));
    return byTop != 0 ? byTop : boxA.left.compareTo(boxB.left);
  });
  return FaceResult(faces: result, looseEdges: looseEdges);
}

/// 곧은 변 가운데에 생긴 쓸데없는 꼭짓점을 뺀다.
Polygon _withoutStraightCorners(List<Point<double>> points) {
  final kept = [...points];
  var changed = true;
  while (changed && kept.length > 3) {
    changed = false;
    for (var i = 0; i < kept.length && kept.length > 3; i++) {
      final a = kept[(i - 1 + kept.length) % kept.length];
      final b = kept[i];
      final c = kept[(i + 1) % kept.length];
      final ab = b - a, bc = c - b;
      final cross = ab.x * bc.y - ab.y * bc.x;
      final dot = ab.x * bc.x + ab.y * bc.y;
      if (dot > 0 && cross.abs() <= 1e-9 * ab.magnitude * bc.magnitude) {
        kept.removeAt(i);
        changed = true;
      }
    }
  }
  return Polygon(kept);
}
