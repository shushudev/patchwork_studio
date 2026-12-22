import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../geometry/edge_finder.dart';
import '../../geometry/face_finder.dart';
import '../../models/stitch_choice.dart';
import '../../painters/patch_stitches.dart';
import '../../widgets/paper_view.dart';

/// 정한 바느질을 천 위에 그리는 겹. 변을 골라도 다시 그리지 않는다.
class StitchEdgePainter extends CustomPainter {
  const StitchEdgePainter({
    required this.view,
    required this.edges,
    required this.choices,
    required this.faces,
    this.side = StitchView.outside,
  });

  final SketchViewport view;
  final List<PatchEdge> edges;
  final Map<String, StitchChoice> choices;
  final Map<String, Face> faces;
  final StitchView side;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    if (side == StitchView.inside) {
      // 천 뒷면은 무늬가 바래 보인다.
      final wash = Paint()..color = VintageColors.linen.withValues(alpha: 0.5);
      for (final face in faces.values) {
        canvas.drawPath(view.facePath(face), wash);
      }
    }
    paintPatchStitches(
      canvas,
      view: view,
      edges: edges,
      choices: choices,
      faces: faces,
      side: side,
      showHidden: true,
    );
  }

  @override
  bool shouldRepaint(StitchEdgePainter old) =>
      old.view.scale != view.scale ||
      old.view.origin != view.origin ||
      old.edges != edges ||
      old.choices != choices ||
      old.side != side;
}

/// 고른 변을 반투명하게 빛나게 하는 겹. 아래 바느질이 비쳐 보인다.
class EdgeHighlightPainter extends CustomPainter {
  const EdgeHighlightPainter({
    required this.view,
    required this.edges,
    required this.highlighted,
  });

  final SketchViewport view;
  final List<PatchEdge> edges;

  /// 강조할 변의 key.
  final Set<String> highlighted;

  @override
  void paint(Canvas canvas, Size size) {
    for (final edge in edges) {
      if (!highlighted.contains(edge.key)) continue;
      final path = edgePath(view, edge);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 16
          ..color = VintageColors.dustyRose.withValues(alpha: 0.5),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2
          ..color = VintageColors.rust.withValues(alpha: 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(EdgeHighlightPainter old) =>
      old.view.scale != view.scale ||
      old.view.origin != view.origin ||
      old.edges != edges ||
      !setEquals(old.highlighted, highlighted);
}
