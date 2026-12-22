import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';

/// 바랜 리넨 위에 아주 옅은 실결과 종이 얼룩이 보이는 배경.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: CustomPaint(painter: _LinenPainter())),
        child,
      ],
    );
  }
}

class _LinenPainter extends CustomPainter {
  const _LinenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = VintageColors.linen);
    // 시드를 고정해서 다시 그려도 결이 바뀌지 않게 한다.
    final random = Random(5);
    final thread = Paint()..strokeWidth = 1;

    // 리넨의 가로·세로 실. 실마다 굵기가 고르지 않아 진하기를 조금씩 다르게 한다.
    for (var y = 0.0; y < size.height; y += 3) {
      thread.color = VintageColors.kraftDeep.withValues(
        alpha: 0.04 + random.nextDouble() * 0.06,
      );
      canvas.drawLine(Offset(0, y), Offset(size.width, y), thread);
    }
    for (var x = 0.0; x < size.width; x += 3) {
      thread.color = VintageColors.kraftDeep.withValues(
        alpha: 0.03 + random.nextDouble() * 0.05,
      );
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), thread);
    }

    // 실이 뭉친 자리(슬럽)
    final slub = Paint()
      ..color = VintageColors.kraftDeep.withValues(alpha: 0.18)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final count = (size.width * size.height / 9000).round();
    for (var i = 0; i < count; i++) {
      final start = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final length = 3 + random.nextDouble() * 9;
      final across = random.nextBool();
      canvas.drawLine(
        start,
        start + (across ? Offset(length, 0) : Offset(0, length)),
        slub,
      );
    }

    // 오래된 종이의 옅은 얼룩
    final stain = Paint()
      ..color = VintageColors.kraft.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        60 + random.nextDouble() * 90,
        stain,
      );
    }
  }

  @override
  bool shouldRepaint(_LinenPainter oldDelegate) => false;
}
