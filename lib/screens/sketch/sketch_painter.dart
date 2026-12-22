import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../geometry/bezier.dart';
import '../../geometry/segment.dart';
import '../../models/piece.dart';
import '../../models/sketch_line.dart';
import 'pen_tool.dart';
import '../../widgets/paper_view.dart';

class SketchPainter extends CustomPainter {
  const SketchPainter({
    required this.view,
    required this.frame,
    required this.lines,
    required this.pieces,
    required this.gridStep,
    required this.trail,
    required this.preview,
    this.selected,
    this.draft = const [],
  });

  final SketchViewport view;

  /// 바깥 틀의 크기(cm).
  final Size frame;
  final List<SketchLine> lines;

  /// 선으로 닫힌 칸. 두 칸 이상이면 연하게 칠한다.
  final List<Piece> pieces;

  /// null이면 격자를 그리지 않는다.
  final double? gridStep;

  /// 지금 손으로 긋고 있는 자취.
  final List<Point<double>> trail;

  /// 손을 떼면 남게 될 곧은 선.
  final Segment? preview;

  /// 고치기 도구로 고른 선. 점과 손잡이를 보여 준다.
  final SketchLine? selected;

  /// 곡선 펜으로 그리고 있는 점들.
  final List<Anchor> draft;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final rect = view.origin & (frame * view.scale);
    paintPaperCard(canvas, rect);
    if (pieces.length > 1) {
      for (final piece in pieces) {
        canvas.drawPath(
          view.facePath(piece.face),
          Paint()
            ..color = pieceTints[(piece.number - 1) % pieceTints.length]
                .withValues(alpha: 0.4),
        );
      }
    }
    _paintGrid(canvas, rect);

    for (final line in lines) {
      _paintPencilPath(canvas, _anchorsPath(line.anchors, line.closed));
    }
    canvas.drawRect(rect, frameStroke);
    _paintStroke(canvas);
    if (selected case final line?) {
      _paintCorners(canvas, EditSession.cornersOf(line));
      _paintAnchors(canvas, line.anchors);
    }
    if (draft.isNotEmpty) {
      _paintPencilPath(canvas, _anchorsPath(draft, false));
      _paintAnchors(canvas, draft, closeHint: draft.length >= 2);
    }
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

  Path _anchorsPath(List<Anchor> anchors, bool closed) {
    final path = Path();
    if (anchors.isEmpty) return path;
    final first = view.toScreen(anchors.first.point);
    path.moveTo(first.dx, first.dy);
    final n = anchors.length;
    for (var i = 0; i < (closed ? n : n - 1); i++) {
      final a = anchors[i], b = anchors[(i + 1) % n];
      final end = view.toScreen(b.point);
      if (a.handleOut == null && b.handleIn == null) {
        path.lineTo(end.dx, end.dy);
      } else {
        final c1 = view.toScreen(a.handleOut ?? a.point);
        final c2 = view.toScreen(b.handleIn ?? b.point);
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
      }
    }
    if (closed) path.close();
    return path;
  }

  /// 점은 네모, 손잡이는 동그라미로 그린다. [closeHint]면 첫 점을 크게 그려 닫을 수 있다고 알린다.
  void _paintAnchors(
    Canvas canvas,
    List<Anchor> anchors, {
    bool closeHint = false,
  }) {
    final outline = Paint()
      ..color = AppColors.pencil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final fill = Paint()..color = AppColors.card;
    final arm = Paint()
      ..color = AppColors.pencilLight
      ..strokeWidth = 1.2;
    for (var i = 0; i < anchors.length; i++) {
      final a = anchors[i];
      final p = view.toScreen(a.point);
      for (final handle in [a.handleIn, a.handleOut]) {
        if (handle == null) continue;
        final h = view.toScreen(handle);
        canvas.drawLine(p, h, arm);
        canvas.drawCircle(h, 5, Paint()..color = AppColors.pink);
        canvas.drawCircle(h, 5, outline);
      }
      final half = i == 0 && closeHint ? 7.0 : 5.0;
      final box = Rect.fromCenter(center: p, width: half * 2, height: half * 2);
      canvas.drawRect(box, fill);
      canvas.drawRect(box, outline);
    }
  }

  /// 닫힌 모양을 감싸는 점선 네모와, 키우기·줄이기 귀퉁이.
  void _paintCorners(Canvas canvas, List<Point<double>> corners) {
    if (corners.isEmpty) return;
    final points = [for (final c in corners) view.toScreen(c)];
    paintDashedPath(
      canvas,
      Path()..addPolygon(points, true),
      Paint()
        ..color = AppColors.pencilLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (final p in points) {
      final box = Rect.fromCenter(center: p, width: 12, height: 12);
      canvas.drawRect(box, Paint()..color = AppColors.mint);
      canvas.drawRect(
        box,
        Paint()
          ..color = AppColors.pencil
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  void _paintPencil(Canvas canvas, Segment segment) => _paintPencilPath(
    canvas,
    Path()
      ..moveTo(view.toScreen(segment.start).dx, view.toScreen(segment.start).dy)
      ..lineTo(view.toScreen(segment.end).dx, view.toScreen(segment.end).dy),
  );

  /// 진한 선 위에 옅은 선을 살짝 어긋나게 겹쳐 연필 느낌을 낸다.
  void _paintPencilPath(Canvas canvas, Path path) {
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.pencil
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path.shift(const Offset(0.7, 1.1)),
      Paint()
        ..color = AppColors.pencil.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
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
