import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';

/// 카드를 바닥에 고정한 것: 시침핀이나 마스킹테이프.
enum Fastener { pin, tape }

/// 카드 위쪽에 얹는 시침핀이나 마스킹테이프. [seed]로 자리와 기울기가 정해진다.
class FastenerPainter extends CustomPainter {
  const FastenerPainter({
    required this.kind,
    required this.seed,
    this.color = VintageColors.dustyRose,
  });

  final Fastener kind;
  final int seed;

  /// 핀 머리 색.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final x = size.width * (0.3 + random.nextDouble() * 0.4);
    switch (kind) {
      case Fastener.tape:
        _tape(canvas, Offset(x, 2), random);
      case Fastener.pin:
        _pin(canvas, Offset(x, 14), random);
    }
  }

  void _tape(Canvas canvas, Offset center, Random random) => paintMaskingTape(
    canvas,
    center,
    angle: (random.nextDouble() * 2 - 1) * 7 * pi / 180,
    random: random,
  );

  void _pin(Canvas canvas, Offset head, Random random) {
    final angle = (25 + random.nextDouble() * 30) * pi / 180;
    final tip = head + Offset(cos(angle), sin(angle)) * 26;
    const ink = VintageColors.ink;
    // 바늘 그림자, 바늘, 머리 그림자, 머리, 머리 하이라이트.
    canvas.drawLine(
      head + const Offset(1, 2.5),
      tip + const Offset(1, 2.5),
      Paint()
        ..color = ink.withValues(alpha: 0.25)
        ..strokeWidth = 1.6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
    );
    canvas.drawLine(
      head,
      tip,
      Paint()
        ..color = const Color(0xFFB9B2A8)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      head + const Offset(1, 2.4),
      5.6,
      Paint()
        ..color = ink.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
    );
    canvas.drawCircle(head, 5.6, Paint()..color = color);
    canvas.drawCircle(
      head,
      5.6,
      Paint()
        ..color = Color.lerp(color, ink, 0.3)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(
      head + const Offset(-1.8, -1.8),
      1.6,
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(FastenerPainter old) =>
      old.kind != kind || old.seed != seed || old.color != color;
}

/// 손으로 찢은 마스킹테이프 한 조각.
void paintMaskingTape(
  Canvas canvas,
  Offset center, {
  required double angle,
  required Random random,
  double width = 74,
  double height = 20,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  // 손으로 찢은 양 끝.
  final path = Path()..moveTo(-width / 2, -height / 2);
  path.lineTo(width / 2, -height / 2);
  for (var i = 1; i <= 5; i++) {
    path.lineTo(
      width / 2 + (i.isOdd ? -2.2 : 0.4) + random.nextDouble(),
      -height / 2 + height * i / 5,
    );
  }
  path.lineTo(-width / 2, height / 2);
  for (var i = 4; i >= 0; i--) {
    path.lineTo(
      -width / 2 + (i.isOdd ? 2.2 : -0.4) - random.nextDouble(),
      -height / 2 + height * i / 5,
    );
  }
  path.close();
  canvas.drawPath(
    path.shift(const Offset(0.5, 1.4)),
    Paint()
      ..color = VintageColors.ink.withValues(alpha: 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
  );
  canvas.drawPath(
    path,
    Paint()..color = VintageColors.kraft.withValues(alpha: 0.82),
  );
  // 테이프 종이결.
  final grain = Paint()
    ..color = VintageColors.kraftDeep.withValues(alpha: 0.35)
    ..strokeWidth = 0.6;
  for (var i = 0; i < 6; i++) {
    final y = -height / 2 + 3 + random.nextDouble() * (height - 6);
    canvas.drawLine(
      Offset(-width / 2 + 3, y),
      Offset(width / 2 - 3, y + random.nextDouble() - 0.5),
      grain,
    );
  }
  canvas.restore();
}
