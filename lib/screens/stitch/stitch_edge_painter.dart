import 'dart:math';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../geometry/edge_finder.dart';
import '../../models/stitch_choice.dart';
import '../../widgets/paper_view.dart';

/// 바느질을 정한 변과 지금 고른 변을 천 위에 덧그린다.
/// 진짜 바느질 모양은 다음 단계에서 그리고, 지금은 정한 변을 실 색 점선으로만 표시한다.
class StitchEdgePainter extends CustomPainter {
  const StitchEdgePainter({
    required this.view,
    required this.edges,
    required this.choices,
    required this.highlighted,
  });

  final SketchViewport view;
  final List<PatchEdge> edges;
  final Map<String, StitchChoice> choices;

  /// 강조할 변의 key.
  final Set<String> highlighted;

  Path pathOf(PatchEdge edge) {
    final path = Path();
    for (var i = 0; i < edge.points.length; i++) {
      final p = view.toScreen(edge.points[i]);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    if (edge.closed) path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final edge in edges) {
      final choice = choices[edge.key];
      if (choice == null) continue;
      final path = pathOf(edge);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = VintageColors.ink.withValues(alpha: 0.55),
      );
      _dashed(canvas, path, Color(choice.threadColor));
    }
    for (final edge in edges) {
      if (!highlighted.contains(edge.key)) continue;
      final path = pathOf(edge);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 12
          ..color = VintageColors.dustyRose.withValues(alpha: 0.45),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3.5
          ..color = VintageColors.rust,
      );
    }
  }

  void _dashed(Canvas canvas, Path path, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = color;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 11) {
        canvas.drawPath(
          metric.extractPath(d, min(d + 6, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(StitchEdgePainter old) =>
      old.view.scale != view.scale ||
      old.view.origin != view.origin ||
      old.edges != edges ||
      old.choices != choices ||
      !setEquals(old.highlighted, highlighted);
}
