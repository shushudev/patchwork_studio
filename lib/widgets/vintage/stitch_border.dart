import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_theme.dart';

/// [path]를 따라 러닝 스티치(짧은 실땀)를 놓는다.
void paintRunningStitch(
  Canvas canvas,
  Path path, {
  Color color = VintageColors.inkSoft,
  double stitch = 7,
  double gap = 5,
  double width = 1.6,
}) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
  for (final metric in path.computeMetrics()) {
    for (var d = gap / 2; d < metric.length; d += stitch + gap) {
      canvas.drawPath(metric.extractPath(d, d + stitch), paint);
    }
  }
}

/// 가장자리 안쪽에 손바느질 점선 테두리를 두른다.
class StitchBorder extends StatelessWidget {
  const StitchBorder({
    super.key,
    required this.child,
    this.color = VintageColors.inkSoft,
    this.inset = 6,
    this.radius = VintageRadius.small,
  });

  final Widget child;
  final Color color;

  /// 바깥 가장자리에서 실땀까지의 거리.
  final double inset;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _StitchPainter(color, inset, radius),
      child: child,
    );
  }
}

class _StitchPainter extends CustomPainter {
  const _StitchPainter(this.color, this.inset, this.radius);

  final Color color;
  final double inset;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(inset);
    if (rect.isEmpty) return;
    paintRunningStitch(
      canvas,
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
      color: color,
    );
  }

  @override
  bool shouldRepaint(_StitchPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.inset != inset ||
      oldDelegate.radius != radius;
}
