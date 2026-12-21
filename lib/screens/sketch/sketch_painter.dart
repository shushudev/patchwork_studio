import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../geometry/segment.dart';
import '../../models/sketch_line.dart';

/// 종이 위의 cm 좌표와 화면 좌표를 서로 바꿔 준다.
class SketchViewport {
  const SketchViewport({required this.scale, required this.origin});

  /// 1cm가 화면에서 차지하는 길이.
  final double scale;

  /// 바깥 틀 왼쪽 위의 화면 위치.
  final Offset origin;

  Offset toScreen(Point<double> p) => origin + Offset(p.x, p.y) * scale;

  Point<double> toPaper(Offset position) {
    final p = (position - origin) / scale;
    return Point(p.dx, p.dy);
  }
}

class SketchPainter extends CustomPainter {
  const SketchPainter({
    required this.view,
    required this.frame,
    required this.lines,
    required this.gridStep,
    required this.trail,
    required this.preview,
  });

  final SketchViewport view;

  /// 바깥 틀의 크기(cm).
  final Size frame;
  final List<SketchLine> lines;

  /// null이면 격자를 그리지 않는다.
  final double? gridStep;

  /// 지금 손으로 긋고 있는 자취.
  final List<Point<double>> trail;

  /// 손을 떼면 남게 될 곧은 선.
  final Segment? preview;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final rect = view.origin & (frame * view.scale);
    canvas.drawRect(
      rect.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x225B5048)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRect(rect, Paint()..color = AppColors.card);
    _paintGrid(canvas, rect);

    for (final line in lines) {
      _paintPencil(canvas, line.segment);
    }
    canvas.drawRect(
      rect,
      Paint()
        ..color = AppColors.pencil
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );
    _paintStroke(canvas);
  }

  void _paintGrid(Canvas canvas, Rect rect) {
    final step = gridStep;
    if (step == null) return;
    final paint = Paint()
      ..color = AppColors.paperGrain
      ..strokeWidth = 1;
    for (var i = 1; i * step < frame.width; i++) {
      final x = rect.left + i * step * view.scale;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), paint);
    }
    for (var i = 1; i * step < frame.height; i++) {
      final y = rect.top + i * step * view.scale;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), paint);
    }
  }

  /// 진한 선 위에 옅은 선을 살짝 어긋나게 겹쳐 연필 느낌을 낸다.
  void _paintPencil(Canvas canvas, Segment segment) {
    final a = view.toScreen(segment.start), b = view.toScreen(segment.end);
    final paint = Paint()
      ..color = AppColors.pencil
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a, b, paint);
    canvas.drawLine(
      a + const Offset(0.8, 1),
      b + const Offset(-0.6, 1.2),
      paint
        ..color = AppColors.pencil.withValues(alpha: 0.35)
        ..strokeWidth = 1.6,
    );
  }

  void _paintStroke(Canvas canvas) {
    if (trail.length > 1) {
      final path = Path()
        ..addPolygon([for (final p in trail) view.toScreen(p)], false);
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.pencilLight.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final line = preview;
    if (line == null) return;
    _paintPencil(canvas, line);
    for (final end in [line.start, line.end]) {
      canvas.drawCircle(view.toScreen(end), 6, Paint()..color = AppColors.pink);
      canvas.drawCircle(
        view.toScreen(end),
        6,
        Paint()
          ..color = AppColors.pencil
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  // 긋는 동안 자취가 계속 바뀌고, 그 밖에는 위젯이 다시 만들어질 때만 불린다.
  @override
  bool shouldRepaint(SketchPainter oldDelegate) => true;
}
