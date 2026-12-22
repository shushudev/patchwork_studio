import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';

/// 살짝 기울여 붙인 반투명 마스킹테이프 띠. 양 끝은 손으로 찢은 모양이다.
class TapeLabel extends StatelessWidget {
  const TapeLabel({
    super.key,
    required this.child,
    this.color = VintageColors.mustard,
    this.angle = -0.03,
  });

  final Widget child;
  final Color color;

  /// 라디안. 기본은 왼쪽으로 2도쯤 기운다.
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: CustomPaint(
        painter: _TapePainter(color),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 8, 26, 10),
          child: child,
        ),
      ),
    );
  }
}

class _TapePainter extends CustomPainter {
  const _TapePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(11);
    const tear = 5.0;
    final path = Path()..moveTo(tear, 0);
    path.lineTo(size.width - tear, 0);
    for (var y = 0.0; y < size.height; y += 4) {
      path.lineTo(size.width - random.nextDouble() * tear, y);
    }
    path
      ..lineTo(size.width - tear, size.height)
      ..lineTo(tear, size.height);
    for (var y = size.height; y > 0; y -= 4) {
      path.lineTo(random.nextDouble() * tear, y);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.55));

    // 테이프의 결
    final grain = Paint()
      ..color = VintageColors.linenLight.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (var y = 5.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(tear, y), Offset(size.width - tear, y), grain);
    }
  }

  @override
  bool shouldRepaint(_TapePainter oldDelegate) => oldDelegate.color != color;
}
