import 'dart:math';
import 'dart:ui';

import '../data/stitch_catalog.dart';
import '../widgets/felt/thread_stitch.dart';

/// 선 위의 한 점: 자리, 나아가는 방향(길이 1), 선 처음부터 잰 거리.
typedef PathSample = ({Offset position, Offset direction, double distance});

/// [path]를 따라 [spacing]마다 점을 찍는다. 첫 점은 [start] 거리에서 시작한다.
///
/// 닫힌 선은 끝점이 첫 점과 겹치지 않게 마지막 한 칸을 비우고,
/// 열린 선은 끝에서 [spacing]보다 짧게 남은 자리는 버린다.
List<PathSample> samplePath(Path path, double spacing, {double start = 0}) {
  assert(spacing > 0);
  final samples = <PathSample>[];
  var offset = 0.0;
  for (final metric in path.computeMetrics()) {
    final end = metric.isClosed
        ? metric.length - spacing * 0.5
        : metric.length + 1e-9;
    for (var at = start; at <= end; at += spacing) {
      final tangent = metric.getTangentForOffset(min(at, metric.length));
      if (tangent == null) continue;
      samples.add((
        position: tangent.position,
        direction: tangent.vector,
        distance: offset + at,
      ));
    }
    offset += metric.length;
  }
  return samples;
}

/// [path]를 따라 [style] 바느질을 그린다.
///
/// [pxPerMm]는 1mm를 화면 몇 px로 그릴지. 땀 간격과 실 굵기는 카탈로그 기본값을 쓰고,
/// [spacingMm]·[threadWidthMm]으로 바꿀 수 있다. 손바느질은 [seed]로 정해진 만큼
/// 조금씩 비뚤고(길이 ±20%, 간격 ±15%, 각도 ±4°), 재봉틀은 반듯하다.
/// [side]는 블랭킷 빗살처럼 한쪽으로 꽂히는 바느질이 선의 왼쪽(+1)·오른쪽(-1) 중
/// 어디로 향할지.
void paintStitch(
  Canvas canvas,
  Path path,
  StitchStyle style, {
  required Color color,
  required double pxPerMm,
  double? spacingMm,
  double? threadWidthMm,
  int seed = 0,
  double side = 1,
}) {
  final info = style.info;
  final s = (spacingMm ?? info.spacingMm) * pxPerMm;
  // 실은 너무 가늘면 안 보여서 1px 아래로는 줄이지 않는다.
  final w = max(1.0, (threadWidthMm ?? info.threadWidthMm) * pxPerMm * 1.6);
  if (s < 2) return;
  final hand =
      style != StitchStyle.machineStraight &&
      style != StitchStyle.machineZigzag;
  final random = Random(seed);
  double jitter(double amount) =>
      hand ? (random.nextDouble() * 2 - 1) * amount : 0;
  Offset turn(Offset v, double degrees) {
    final a = degrees * pi / 180;
    return Offset(v.dx * cos(a) - v.dy * sin(a), v.dx * sin(a) + v.dy * cos(a));
  }

  void thread(Offset a, Offset b) {
    // 땀마다 가운데를 축으로 ±4° 돌린다.
    final angle = jitter(4);
    if (angle != 0) {
      final m = (a + b) / 2;
      a = m + turn(a - m, angle);
      b = m + turn(b - m, angle);
    }
    paintThread(canvas, a, b, color: color, width: w);
  }

  Offset normalOf(Offset d) => Offset(-d.dy, d.dx) * side;

  /// 길이 [length], 틈 [gap]인 점선. 손바느질은 길이 ±20%, 틈 ±15%.
  void dashes(double length, double gap) {
    for (final metric in path.computeMetrics()) {
      var at = gap / 2;
      while (true) {
        final l = length * (1 + jitter(0.2));
        if (at + l > metric.length) break;
        final a = metric.getTangentForOffset(at)!.position;
        final b = metric.getTangentForOffset(at + l)!.position;
        thread(a, b);
        at += l + gap * (1 + jitter(0.15));
      }
    }
  }

  switch (style) {
    case StitchStyle.handPiecing:
      dashes(s * 0.55, s * 0.45);
    case StitchStyle.running:
      dashes(s * 0.6, s * 0.4);
    case StitchStyle.sashiko:
      dashes(s * 0.7, s * 0.3);
    case StitchStyle.machineStraight:
      dashes(s * 0.88, s * 0.12);
    case StitchStyle.backstitch:
      dashes(s * 0.86, s * 0.14);
    case StitchStyle.ladder:
      // 이음선을 가로지르는 사다리 가로대.
      final d = s * 0.35;
      for (final p in samplePath(path, s, start: s / 2)) {
        final n = normalOf(p.direction);
        thread(p.position - n * d, p.position + n * d);
      }
    case StitchStyle.whip:
      // 가장자리를 비스듬히 감아 넘긴 실.
      final d = s * 0.45;
      for (final p in samplePath(path, s, start: s / 2)) {
        final n = normalOf(p.direction);
        final t = p.direction * (s * 0.3);
        thread(p.position - n * d - t, p.position + n * d + t);
      }
    case StitchStyle.blanket:
      // 가장자리를 달리는 실 + 안쪽으로 꽂힌 빗살.
      final d = s * 0.8;
      final points = samplePath(path, s);
      for (var i = 0; i < points.length; i++) {
        final p = points[i];
        final n = normalOf(p.direction);
        thread(p.position, p.position + n * d * (1 + jitter(0.2)));
        if (i > 0) thread(points[i - 1].position, p.position);
      }
    case StitchStyle.feather:
      // 좌우로 번갈아 놓인 V자 가지.
      final d = s * 0.5;
      var left = true;
      for (final p in samplePath(path, s, start: s / 2)) {
        final n = normalOf(p.direction);
        final root = p.position + n * (left ? d * 0.45 : -d * 0.45);
        final tip = p.direction * (s * 0.55);
        thread(root, root + tip + n * d * 0.6);
        thread(root, root + tip - n * d * 0.6);
        left = !left;
      }
    case StitchStyle.herringbone:
      // 위아래를 오가며 끝이 엇갈린 X자.
      final d = s * 0.4;
      final points = samplePath(path, s / 2);
      for (var i = 0; i + 2 < points.length; i += 1) {
        final a = points[i], b = points[i + 2];
        final up = i.isEven ? 1.0 : -1.0;
        thread(
          a.position + normalOf(a.direction) * d * up,
          b.position - normalOf(b.direction) * d * up,
        );
      }
    case StitchStyle.chain:
      // 선을 따라 이어진 작은 물방울 고리.
      for (final p in samplePath(path, s)) {
        final t = p.direction, n = normalOf(t);
        final a = p.position, b = p.position + t * (s * 1.02);
        final r = s * 0.32;
        final loop = Path()
          ..moveTo(a.dx, a.dy)
          ..cubicTo(
            (a + t * (s * 0.2) + n * r).dx,
            (a + t * (s * 0.2) + n * r).dy,
            (b + n * r * 1.1).dx,
            (b + n * r * 1.1).dy,
            b.dx,
            b.dy,
          )
          ..cubicTo(
            (b - n * r * 1.1).dx,
            (b - n * r * 1.1).dy,
            (a + t * (s * 0.2) - n * r).dx,
            (a + t * (s * 0.2) - n * r).dy,
            a.dx,
            a.dy,
          );
        paintThreadPath(canvas, loop, color: color, width: w * 0.85);
      }
    case StitchStyle.machineZigzag:
      final d = s * 0.7;
      final points = samplePath(path, s / 2);
      if (points.length < 2) return;
      final zig = Path();
      for (var i = 0; i < points.length; i++) {
        final p = points[i];
        final q = p.position + normalOf(p.direction) * (i.isEven ? d : -d) / 2;
        i == 0 ? zig.moveTo(q.dx, q.dy) : zig.lineTo(q.dx, q.dy);
      }
      paintThreadPath(canvas, zig, color: color, width: w);
  }
}
