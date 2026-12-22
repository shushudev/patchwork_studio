import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import 'stitch_border.dart';

/// 위·아래 가장자리를 핑킹가위로 자른 듯한 지그재그 모양.
Path pinkedPath(Size size, {double tooth = 10, double depth = 5}) {
  final w = size.width, h = size.height;
  final count = max(2, (w / tooth).round());
  final step = w / count;
  final path = Path()..moveTo(0, depth);
  for (var i = 0; i < count; i++) {
    path
      ..lineTo(step * (i + 0.5), 0)
      ..lineTo(step * (i + 1), depth);
  }
  path.lineTo(w, h - depth);
  for (var i = count - 1; i >= 0; i--) {
    path
      ..lineTo(step * (i + 0.5), h)
      ..lineTo(step * i, h - depth);
  }
  return path..close();
}

/// 핑킹 가장자리 천 조각 같은 카드. 안쪽에는 스티치를 두른다.
class PinkedEdgeCard extends StatelessWidget {
  const PinkedEdgeCard({
    super.key,
    required this.child,
    this.color = VintageColors.kraft,
    this.stitchColor = VintageColors.inkSoft,
    this.padding = const EdgeInsets.fromLTRB(16, 18, 16, 18),
  });

  final Widget child;
  final Color color;

  /// null이면 스티치를 두르지 않는다.
  final Color? stitchColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PinkedPainter(color, stitchColor),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _PinkedPainter extends CustomPainter {
  const _PinkedPainter(this.color, this.stitchColor);

  final Color color;
  final Color? stitchColor;

  static const _depth = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = pinkedPath(size, depth: _depth);
    canvas.drawPath(
      shape.shift(const Offset(0, 4)),
      Paint()
        ..color = VintageColors.shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(shape, Paint()..color = color);

    final stitch = stitchColor;
    if (stitch == null) return;
    final inner = Rect.fromLTRB(
      9,
      _depth + 7,
      size.width - 9,
      size.height - _depth - 7,
    );
    if (inner.isEmpty) return;
    paintRunningStitch(
      canvas,
      Path()
        ..addRRect(RRect.fromRectAndRadius(inner, const Radius.circular(4))),
      color: stitch,
    );
  }

  @override
  bool shouldRepaint(_PinkedPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.stitchColor != stitchColor;
}
