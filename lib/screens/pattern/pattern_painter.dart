import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../geometry/segment.dart';
import '../../models/piece.dart';
import '../../widgets/paper_view.dart';

/// 조각마다 번호와 크기를 적은 도안.
class PatternPainter extends CustomPainter {
  const PatternPainter({
    required this.frame,
    required this.pieces,
    required this.looseEdges,
    required this.withSeam,
  });

  final Size frame;
  final List<Piece> pieces;
  final List<Segment> looseEdges;
  final bool withSeam;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final view = SketchViewport.fit(size, frame, margin: 40);
    final rect = view.origin & (frame * view.scale);
    paintPaperCard(canvas, rect);

    for (final piece in pieces) {
      final path = view.facePath(piece.face);
      canvas.drawPath(
        path,
        Paint()
          ..color = pieceTints[(piece.number - 1) % pieceTints.length]
              .withValues(alpha: 0.55),
      );
      canvas.drawPath(path, pencilStroke);
    }
    if (withSeam) {
      final seam = Paint()
        ..color = AppColors.pencilLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      for (final piece in pieces) {
        paintDashedPath(
          canvas,
          view.polygonPath(piece.face.outline.offset(seamAllowanceCm)),
          seam,
          dash: 4,
        );
      }
    }
    final loose = Paint()
      ..color = AppColors.error
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (final edge in looseEdges) {
      paintDashedPath(
        canvas,
        Path()
          ..moveTo(view.toScreen(edge.start).dx, view.toScreen(edge.start).dy)
          ..lineTo(view.toScreen(edge.end).dx, view.toScreen(edge.end).dy),
        loose,
      );
    }
    canvas.drawRect(rect, frameStroke);

    for (final piece in pieces) {
      final spot = piece.face.labelSpot;
      final room = spot.room * view.scale;
      if (room < 9) continue;
      final center = view.toScreen(spot.point);
      final radius = room.clamp(9.0, 14.0);
      // 크기 글자가 테두리를 넘지 않을 만큼 넉넉한 칸에만 적는다. 목록에는 늘 있다.
      final showSize = room > 56;
      final numberAt = showSize ? center - const Offset(0, 11) : center;
      paintPieceNumber(canvas, numberAt, piece.number, radius: radius);
      if (showSize) {
        paintLabel(
          canvas,
          piece.sizeLabel(withSeam: withSeam),
          center + const Offset(0, 15),
          const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.pencil,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(PatternPainter oldDelegate) =>
      oldDelegate.pieces != pieces ||
      oldDelegate.withSeam != withSeam ||
      oldDelegate.frame != frame;
}
