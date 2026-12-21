import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';

/// 스케치북 종이처럼 잔잔한 결이 있는 크림색 배경.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: CustomPaint(painter: _PaperPainter())),
        child,
      ],
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.paper);

    // 시드를 고정해서 다시 그려도 종이 결이 바뀌지 않게 한다.
    final random = Random(7);
    final grain = Paint()
      ..color = AppColors.paperGrain
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    final count = (size.width * size.height / 1800).round();
    for (var i = 0; i < count; i++) {
      final start = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final fiber = Offset.fromDirection(
        random.nextDouble() * pi,
        1 + random.nextDouble() * 5,
      );
      canvas.drawLine(start, start + fiber, grain);
    }
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => false;
}
