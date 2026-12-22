import 'dart:math';
import 'dart:ui';

/// 실 한 땀을 그린다. 아래 그림자, 바늘구멍, 실 몸통, 아래쪽 어두운 면,
/// 위쪽 하이라이트 순서로 겹쳐 천 위에 살짝 떠 있는 둥근 실처럼 보이게 한다.
void paintThread(
  Canvas canvas,
  Offset a,
  Offset b, {
  required Color color,
  double width = 3.2,
}) {
  const ink = Color(0xFF2A1F1A);
  canvas.drawLine(
    a + const Offset(0.5, 1.6),
    b + const Offset(0.5, 1.6),
    Paint()
      ..color = ink.withValues(alpha: 0.5)
      ..strokeWidth = width + 0.6
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
  );

  // 바늘이 들어간 자리.
  final hole = Paint()..color = ink.withValues(alpha: 0.45);
  canvas
    ..drawCircle(a, width * 0.42, hole)
    ..drawCircle(b, width * 0.42, hole);

  canvas.drawLine(
    a,
    b,
    Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );

  final along = b - a;
  final length = along.distance;
  if (length < width * 1.5) return;
  final unit = along / length;
  var down = Offset(-unit.dy, unit.dx);
  if (down.dy < 0) down = -down;

  // 아래쪽 반은 조금 어둡게.
  canvas.drawLine(
    a + down * (width * 0.25),
    b + down * (width * 0.25),
    Paint()
      ..color = Color.lerp(color, ink, 0.3)!.withValues(alpha: 0.55)
      ..strokeWidth = width * 0.45
      ..strokeCap = StrokeCap.round,
  );

  // 위쪽에 비친 빛. 양 끝은 조금 비워 둔다.
  final lift = -down * (width * 0.2);
  canvas.drawLine(
    a + unit * (width * 0.6) + lift,
    b - unit * (width * 0.6) + lift,
    Paint()
      ..color = Color.lerp(
        color,
        const Color(0xFFFFFFFF),
        0.7,
      )!.withValues(alpha: 0.9)
      ..strokeWidth = width * 0.3
      ..strokeCap = StrokeCap.round,
  );
}

/// [path]를 따라 손으로 꿰맨 홈질을 그린다.
///
/// 땀 길이 ±20%, 간격 ±15%, 각도 ±4°가 [seed]로 정해져서, 다시 그려도 같은 모양이다.
void paintRunningStitch(
  Canvas canvas,
  Path path, {
  required Color color,
  required int seed,
  double stitch = 9,
  double gap = 6,
  double width = 3.2,
}) {
  final random = Random(seed);
  double vary(double base, double amount) =>
      base * (1 + (random.nextDouble() * 2 - 1) * amount);

  for (final metric in path.computeMetrics()) {
    var at = vary(gap, 0.5) / 2;
    while (true) {
      final length = vary(stitch, 0.2);
      if (at + length > metric.length - gap * 0.3) break;
      final start = metric.getTangentForOffset(at)!.position;
      final end = metric.getTangentForOffset(at + length)!.position;
      final angle = (random.nextDouble() * 2 - 1) * 4 * pi / 180;
      final middle = (start + end) / 2;
      Offset turn(Offset p) {
        final d = p - middle;
        return middle +
            Offset(
              d.dx * cos(angle) - d.dy * sin(angle),
              d.dx * sin(angle) + d.dy * cos(angle),
            );
      }

      paintThread(canvas, turn(start), turn(end), color: color, width: width);
      at += length + vary(gap, 0.15);
    }
  }
}

/// [path] 가장자리를 따라 블랭킷 스티치를 놓는다. 가장자리 위를 달리는 실과,
/// [inside] 쪽으로 꽂힌 짧은 빗살이 번갈아 이어진다.
void paintBlanketStitch(
  Canvas canvas,
  Path path, {
  required Path inside,
  required Color color,
  required int seed,
  double spacing = 5,
  double depth = 4,
  double width = 1.3,
}) {
  final random = Random(seed);
  double vary(double base, double amount) =>
      base * (1 + (random.nextDouble() * 2 - 1) * amount);

  for (final metric in path.computeMetrics()) {
    final count = max(3, (metric.length / spacing).round());
    final step = metric.length / count;
    Offset? previous;
    Offset? first;
    for (var i = 0; i < count; i++) {
      final at = i * step + (random.nextDouble() * 2 - 1) * step * 0.12;
      final tangent = metric.getTangentForOffset(at.clamp(0, metric.length))!;
      final edge = tangent.position;
      var normal = Offset(-tangent.vector.dy, tangent.vector.dx);
      if (!inside.contains(edge + normal * 1.5)) normal = -normal;
      final angle = (random.nextDouble() * 2 - 1) * 4 * pi / 180;
      final leg = Offset(
        normal.dx * cos(angle) - normal.dy * sin(angle),
        normal.dx * sin(angle) + normal.dy * cos(angle),
      );
      paintThread(
        canvas,
        edge,
        edge + leg * vary(depth, 0.2),
        color: color,
        width: width,
      );
      if (previous != null) {
        paintThread(canvas, previous, edge, color: color, width: width);
      }
      previous = edge;
      first ??= edge;
    }
    if (metric.isClosed && previous != null && first != null) {
      paintThread(canvas, previous, first, color: color, width: width);
    }
  }
}

/// 이어진 실 한 가닥([path])을 그림자·몸통·하이라이트로 그린다(사슬, 지그재그 등).
void paintThreadPath(
  Canvas canvas,
  Path path, {
  required Color color,
  double width = 3.2,
}) {
  const ink = Color(0xFF2A1F1A);
  canvas.drawPath(
    path.shift(const Offset(0.5, 1.4)),
    Paint()
      ..color = ink.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width + 0.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
  );
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawPath(
    path.shift(Offset(-width * 0.12, -width * 0.18)),
    Paint()
      ..color = Color.lerp(
        color,
        const Color(0xFFFFFFFF),
        0.65,
      )!.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.28
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}
