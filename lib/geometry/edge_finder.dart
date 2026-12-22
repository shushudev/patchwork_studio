import 'dart:math';

import 'face_finder.dart';

/// 두 조각이 맞닿은 변은 이음선, 바깥 틀(또는 한 조각만)에 닿은 변은 테두리.
enum EdgeKind { seam, border }

/// 바느질을 정하는 단위인 변 하나. 단위는 cm.
///
/// 두 조각이 함께 쓰는 이음선도 변은 하나뿐이다.
class PatchEdge {
  PatchEdge({
    required this.key,
    required List<Point<double>> points,
    required this.closed,
    required this.kind,
    required List<String> pieceKeys,
  }) : points = List.unmodifiable(points),
       pieceKeys = List.unmodifiable(pieceKeys);

  /// 자리로 만든 이름표. 선을 고쳐도 같은 자리의 변이면 그대로다.
  final String key;

  /// 변을 따라 차례로 놓인 점. [closed]면 마지막 점에서 첫 점으로 이어진다.
  final List<Point<double>> points;
  final bool closed;
  final EdgeKind kind;

  /// 이 변을 둘레로 가진 조각(Piece.key). 이음선이면 둘, 테두리면 하나.
  final List<String> pieceKeys;

  double get length {
    var sum = 0.0;
    for (var i = 1; i < points.length; i++) {
      sum += points[i - 1].distanceTo(points[i]);
    }
    if (closed && points.length > 1) {
      sum += points.last.distanceTo(points.first);
    }
    return sum;
  }

  /// [p]에서 변까지 가장 가까운 거리.
  double distanceTo(Point<double> p) {
    var best = double.infinity;
    final count = closed ? points.length : points.length - 1;
    for (var i = 0; i < count; i++) {
      best = min(
        best,
        _distanceToSegment(p, points[i], points[(i + 1) % points.length]),
      );
    }
    return best;
  }
}

/// 이만큼 넘게 꺾이면 변을 나눈다. 매끈한 곡선은 한 변으로 남는다.
const cornerAngleDegrees = 40.0;

/// 조각들의 둘레를 변으로 나눈다.
///
/// 1. 모든 둘레를 다른 조각의 꼭짓점에서 잘게 쪼갠다(T자 이음 처리).
/// 2. 토막마다 주인 조각을 센다: 둘이면 이음선, 하나면 테두리.
/// 3. 주인이 같은 토막을 잇되, 세 갈래 이상 만나는 곳, 주인이 바뀌는 곳,
///    [cornerAngleDegrees]보다 많이 꺾인 곳에서 끊는다.
List<PatchEdge> findEdges(List<Face> faces, {double tolerance = 1e-4}) {
  // 꼭짓점을 tolerance 격자로 합친다.
  final vertices = <Point<double>>[];
  final vertexIds = <(int, int), int>{};
  (int, int) cellOf(Point<double> p) =>
      ((p.x / tolerance).round(), (p.y / tolerance).round());
  int vertexOf(Point<double> p) {
    final cell = cellOf(p);
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        final id = vertexIds[(cell.$1 + dx, cell.$2 + dy)];
        if (id != null) return id;
      }
    }
    vertices.add(p);
    return vertexIds[cell] = vertices.length - 1;
  }

  final rings = <({int owner, List<int> ids})>[];
  for (var i = 0; i < faces.length; i++) {
    for (final polygon in [faces[i].outline, ...faces[i].holes]) {
      rings.add((owner: i, ids: [for (final p in polygon.points) vertexOf(p)]));
    }
  }

  // 꼭짓점을 1cm 칸에 나눠 담아, 토막 위에 놓인 꼭짓점을 빨리 찾는다.
  final buckets = <(int, int), List<int>>{};
  for (var i = 0; i < vertices.length; i++) {
    final v = vertices[i];
    buckets.putIfAbsent((v.x.floor(), v.y.floor()), () => []).add(i);
  }
  List<int> verticesOn(int a, int b) {
    final p = vertices[a], q = vertices[b];
    final found = <({int id, double t})>[];
    final length2 = (q.x - p.x) * (q.x - p.x) + (q.y - p.y) * (q.y - p.y);
    if (length2 == 0) return const [];
    for (
      var x = (min(p.x, q.x) - tolerance).floor();
      x <= (max(p.x, q.x) + tolerance).floor();
      x++
    ) {
      for (
        var y = (min(p.y, q.y) - tolerance).floor();
        y <= (max(p.y, q.y) + tolerance).floor();
        y++
      ) {
        for (final id in buckets[(x, y)] ?? const <int>[]) {
          if (id == a || id == b) continue;
          final v = vertices[id];
          final t =
              ((v.x - p.x) * (q.x - p.x) + (v.y - p.y) * (q.y - p.y)) / length2;
          if (t <= 0 || t >= 1) continue;
          if (_distanceToSegment(v, p, q) <= tolerance) {
            found.add((id: id, t: t));
          }
        }
      }
    }
    found.sort((m, n) => m.t.compareTo(n.t));
    return [for (final f in found) f.id];
  }

  // 토막(꼭짓점 둘) → 주인 조각들.
  final owners = <(int, int), Set<int>>{};
  (int, int) pairOf(int a, int b) => a < b ? (a, b) : (b, a);
  for (final ring in rings) {
    for (var i = 0; i < ring.ids.length; i++) {
      final a = ring.ids[i], b = ring.ids[(i + 1) % ring.ids.length];
      if (a == b) continue;
      final chain = [a, ...verticesOn(a, b), b];
      for (var j = 1; j < chain.length; j++) {
        owners
            .putIfAbsent(pairOf(chain[j - 1], chain[j]), () => {})
            .add(ring.owner);
      }
    }
  }

  final around = <int, List<int>>{};
  for (final (a, b) in owners.keys) {
    around.putIfAbsent(a, () => []).add(b);
    around.putIfAbsent(b, () => []).add(a);
  }
  String ownerKey((int, int) pair) =>
      (owners[pair]!.toList()..sort()).join(',');

  final cosLimit = cos(cornerAngleDegrees * pi / 180);
  // 이어 가지 않고 변을 끊어야 하는 꼭짓점인지.
  bool breaksAt(int v) {
    final next = around[v]!;
    if (next.length != 2) return true;
    final a = next[0], b = next[1];
    if (ownerKey(pairOf(a, v)) != ownerKey(pairOf(v, b))) return true;
    final p = vertices[a], o = vertices[v], q = vertices[b];
    final d1 = o - p, d2 = q - o;
    final dot = d1.x * d2.x + d1.y * d2.y;
    return dot < cosLimit * d1.magnitude * d2.magnitude;
  }

  final used = <(int, int)>{};
  final chains = <({List<int> ids, bool closed})>[];
  List<int> walk(int start, int next) {
    final ids = [start];
    var previous = start, current = next;
    used.add(pairOf(start, next));
    while (true) {
      ids.add(current);
      if (current == start || breaksAt(current)) break;
      final following = around[current]!.firstWhere((v) => v != previous);
      final pair = pairOf(current, following);
      if (used.contains(pair)) break;
      used.add(pair);
      previous = current;
      current = following;
    }
    return ids;
  }

  final sortedVertices = around.keys.toList()..sort();
  for (final v in sortedVertices) {
    if (!breaksAt(v)) continue;
    for (final next in around[v]!) {
      if (used.contains(pairOf(v, next))) continue;
      chains.add((ids: walk(v, next), closed: false));
    }
  }
  // 끊을 곳이 하나도 없는 고리(원 같은 매끈한 닫힌 곡선).
  for (final v in sortedVertices) {
    for (final next in around[v]!) {
      if (used.contains(pairOf(v, next))) continue;
      final ids = walk(v, next);
      chains.add((ids: ids..removeLast(), closed: true));
    }
  }

  final pieceKeys = [for (final face in faces) face.key];
  final edges = [
    for (final chain in chains)
      () {
        final pair = pairOf(chain.ids[0], chain.ids[1]);
        final keys = [for (final i in owners[pair]!) pieceKeys[i]]..sort();
        final points = [for (final id in chain.ids) vertices[id]];
        return PatchEdge(
          key: _edgeKey(points, chain.closed),
          points: points,
          closed: chain.closed,
          kind: keys.length >= 2 ? EdgeKind.seam : EdgeKind.border,
          pieceKeys: keys,
        );
      }(),
  ]..sort((a, b) => a.key.compareTo(b.key));
  return edges;
}

String _pointKey(Point<double> p) =>
    '${(p.x * 100).round()},${(p.y * 100).round()}';

/// 방향과 상관없이 같은 변이면 같은 이름표.
String _edgeKey(List<Point<double>> points, bool closed) {
  if (closed) {
    var left = double.infinity, top = double.infinity;
    var right = -double.infinity, bottom = -double.infinity;
    for (final p in points) {
      left = min(left, p.x);
      top = min(top, p.y);
      right = max(right, p.x);
      bottom = max(bottom, p.y);
    }
    return 'o ${_pointKey(Point(left, top))} ${_pointKey(Point(right, bottom))}';
  }
  final ends = [_pointKey(points.first), _pointKey(points.last)]..sort();
  final a = points[(points.length - 1) ~/ 2], b = points[points.length ~/ 2];
  final middle = _pointKey(Point((a.x + b.x) / 2, (a.y + b.y) / 2));
  return '${ends[0]} $middle ${ends[1]}';
}

double _distanceToSegment(Point<double> p, Point<double> a, Point<double> b) {
  final ab = b - a;
  final length2 = ab.x * ab.x + ab.y * ab.y;
  if (length2 == 0) return p.distanceTo(a);
  final t = (((p.x - a.x) * ab.x + (p.y - a.y) * ab.y) / length2).clamp(
    0.0,
    1.0,
  );
  return p.distanceTo(Point(a.x + ab.x * t, a.y + ab.y * t));
}
