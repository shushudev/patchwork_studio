import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';

/// 화면 귀퉁이에 놓는 작은 장식: 나무 실타래와 시침핀 하나.
class SpoolAndPin extends StatelessWidget {
  const SpoolAndPin({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(size: Size.square(size), painter: const _Painter()),
    );
  }
}

class _Painter extends CustomPainter {
  const _Painter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72);
    final outline = Paint()
      ..color = VintageColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // 실타래: 나무 머리 둘과 감긴 실
    canvas.save();
    canvas.translate(28, 36);
    canvas.rotate(-0.25);
    final thread = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12, -16, 24, 32),
      const Radius.circular(3),
    );
    canvas.drawRRect(thread, Paint()..color = VintageColors.dustyRose);
    final wound = Paint()
      ..color = VintageColors.rust.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var y = -13.0; y < 16; y += 3) {
      canvas.drawLine(Offset(-12, y), Offset(12, y + 1.5), wound);
    }
    canvas.drawRRect(thread, outline);
    for (final y in [-19.0, 19.0]) {
      final end = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, y), width: 32, height: 6),
        const Radius.circular(2),
      );
      canvas.drawRRect(end, Paint()..color = VintageColors.kraftDeep);
      canvas.drawRRect(end, outline);
    }
    canvas.restore();

    // 풀려 나온 실 한 가닥
    canvas.drawPath(
      Path()
        ..moveTo(38, 44)
        ..cubicTo(50, 54, 58, 40, 66, 58),
      Paint()
        ..color = VintageColors.dustyRose
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );

    // 시침핀
    canvas.drawLine(
      const Offset(44, 10),
      const Offset(68, 30),
      Paint()
        ..color = VintageColors.inkSoft
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(43, 9),
      4.5,
      Paint()..color = VintageColors.mustard,
    );
    canvas.drawCircle(const Offset(43, 9), 4.5, outline);
  }

  @override
  bool shouldRepaint(_Painter oldDelegate) => false;
}
