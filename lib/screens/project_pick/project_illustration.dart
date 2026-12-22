import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../widgets/vintage/stitch_border.dart';
import '../../models/project.dart';

/// 작품 종류를 연필로 끄적인 듯한 그림으로 보여 준다.
class ProjectIllustration extends StatelessWidget {
  const ProjectIllustration({super.key, required this.kind});

  final ProjectKind kind;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      child: CustomPaint(
        size: const Size(160, 110),
        painter: _IllustrationPainter(kind),
      ),
    );
  }
}

/// 160×110 크기의 도화지를 기준으로 그린다.
class _IllustrationPainter extends CustomPainter {
  _IllustrationPainter(this.kind);

  final ProjectKind kind;

  static final _pencil = Paint()
    ..color = VintageColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(kind.index + 1);
    switch (kind) {
      case ProjectKind.wallet:
        _patches(canvas, random, const Rect.fromLTWH(20, 28, 120, 60), 4, 2);
        _line(canvas, random, const Offset(20, 48), const Offset(140, 48));
        _button(canvas, const Offset(80, 50));
      case ProjectKind.pouch:
        _patches(canvas, random, const Rect.fromLTWH(26, 32, 108, 66), 3, 2);
        _line(canvas, random, const Offset(26, 26), const Offset(134, 26));
        _line(canvas, random, const Offset(26, 26), const Offset(26, 32));
        _line(canvas, random, const Offset(134, 26), const Offset(134, 32));
        _line(canvas, random, const Offset(134, 26), const Offset(146, 38));
        canvas.drawCircle(const Offset(148, 42), 4, _pencil);
      case ProjectKind.cushion:
        final cushion = Path()
          ..moveTo(36, 12)
          ..quadraticBezierTo(80, 21, 124, 12)
          ..quadraticBezierTo(116, 55, 124, 98)
          ..quadraticBezierTo(80, 90, 36, 98)
          ..quadraticBezierTo(44, 55, 36, 12)
          ..close();
        canvas.save();
        canvas.clipPath(cushion);
        _patches(canvas, random, const Rect.fromLTWH(32, 8, 96, 94), 3, 3);
        canvas.restore();
        canvas.drawPath(cushion, _pencil);
      case ProjectKind.tablecloth:
        _line(canvas, random, const Offset(34, 60), const Offset(30, 104));
        _line(canvas, random, const Offset(126, 60), const Offset(130, 104));
        _patches(canvas, random, const Rect.fromLTWH(14, 24, 132, 48), 5, 2);
      case ProjectKind.blanket:
        _patches(canvas, random, const Rect.fromLTWH(43, 6, 74, 98), 3, 4);
      case ProjectKind.custom:
        const frame = Rect.fromLTWH(28, 16, 104, 78);
        _dashed(canvas, frame.topLeft, frame.topRight);
        _dashed(canvas, frame.topRight, frame.bottomRight);
        _dashed(canvas, frame.bottomRight, frame.bottomLeft);
        _dashed(canvas, frame.bottomLeft, frame.topLeft);
        _line(canvas, random, const Offset(80, 42), const Offset(80, 68));
        _line(canvas, random, const Offset(67, 55), const Offset(93, 55));
    }
  }

  void _patches(Canvas canvas, Random random, Rect rect, int cols, int rows) {
    const colors = [
      VintageColors.dustyRose,
      VintageColors.mustard,
      VintageColors.sage,
      VintageColors.fadedDenim,
      VintageColors.kraftDeep,
    ];
    final w = rect.width / cols, h = rect.height / rows;
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        canvas.drawRect(
          Rect.fromLTWH(rect.left + col * w, rect.top + row * h, w, h),
          Paint()..color = colors[(col + row * 2 + kind.index) % colors.length],
        );
      }
    }
    // 조각 사이 솔기는 실땀으로, 바깥 둘레는 진한 선으로.
    for (var col = 1; col < cols; col++) {
      final x = rect.left + col * w;
      _seam(canvas, Offset(x, rect.top), Offset(x, rect.bottom));
    }
    for (var row = 1; row < rows; row++) {
      final y = rect.top + row * h;
      _seam(canvas, Offset(rect.left, y), Offset(rect.right, y));
    }
    _line(canvas, random, rect.topLeft, rect.topRight);
    _line(canvas, random, rect.topRight, rect.bottomRight);
    _line(canvas, random, rect.bottomRight, rect.bottomLeft);
    _line(canvas, random, rect.bottomLeft, rect.topLeft);
  }

  void _seam(Canvas canvas, Offset a, Offset b) {
    paintRunningStitch(
      canvas,
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy),
      color: VintageColors.linenLight,
      stitch: 4,
      gap: 3,
      width: 1.6,
    );
  }

  /// 손으로 그은 것처럼 살짝 휜 선.
  void _line(Canvas canvas, Random random, Offset a, Offset b) {
    double wobble() => (random.nextDouble() - 0.5) * 4;
    final middle = (a + b) / 2 + Offset(wobble(), wobble());
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(middle.dx, middle.dy, b.dx, b.dy),
      _pencil,
    );
  }

  void _dashed(Canvas canvas, Offset a, Offset b) {
    final length = (b - a).distance;
    final direction = (b - a) / length;
    for (var d = 0.0; d < length; d += 11) {
      canvas.drawLine(
        a + direction * d,
        a + direction * min(d + 6, length),
        _pencil,
      );
    }
  }

  void _button(Canvas canvas, Offset center) {
    canvas.drawCircle(center, 7, Paint()..color = VintageColors.linenLight);
    canvas.drawCircle(center, 7, _pencil);
  }

  @override
  bool shouldRepaint(_IllustrationPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
