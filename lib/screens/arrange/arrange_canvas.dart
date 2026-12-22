import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../models/fabric.dart';
import '../../models/piece.dart';
import '../../models/project.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../widgets/fabric_painter.dart';
import '../../widgets/paper_view.dart';

/// 조각에 천을 끌어다 놓거나, 고른 천으로 조각을 톡 눌러 채우는 종이.
class ArrangeCanvas extends ConsumerStatefulWidget {
  const ArrangeCanvas({super.key, required this.project});

  final Project project;

  @override
  ConsumerState<ArrangeCanvas> createState() => _ArrangeCanvasState();
}

class _ArrangeCanvasState extends ConsumerState<ArrangeCanvas>
    with SingleTickerProviderStateMixin {
  late final _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  String? _bounceKey;
  String? _hoverKey;
  SketchViewport? _view;

  Size get _frame => Size(widget.project.widthCm, widget.project.heightCm);

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  Piece? _pieceAt(Offset local) {
    final view = _view;
    if (view == null) return null;
    final p = view.toPaper(local);
    for (final piece in ref.read(piecesProvider).pieces) {
      if (piece.face.contains(p)) return piece;
    }
    return null;
  }

  Offset _local(Offset global) =>
      (context.findRenderObject()! as RenderBox).globalToLocal(global);

  void _put(Piece piece, String fabricId) {
    final changed = ref.read(arrangeProvider.notifier).put(piece.key, fabricId);
    if (changed && fabricId != emptyFabricId) {
      _bounceKey = piece.key;
      _bounce.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pieces = ref.watch(piecesProvider).pieces;
    final fills = ref.watch(arrangeProvider.select((s) => s.fills));

    return LayoutBuilder(
      builder: (context, constraints) {
        final view = SketchViewport.fit(constraints.biggest, _frame);
        _view = view;
        return DragTarget<String>(
          onMove: (details) {
            final key = _pieceAt(_local(details.offset))?.key;
            if (key != _hoverKey) setState(() => _hoverKey = key);
          },
          onLeave: (_) => setState(() => _hoverKey = null),
          onAcceptWithDetails: (details) {
            final piece = _pieceAt(_local(details.offset));
            if (piece != null) _put(piece, details.data);
            setState(() => _hoverKey = null);
          },
          builder: (context, _, _) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final selected = ref.read(arrangeProvider).selectedId;
              final piece = _pieceAt(details.localPosition);
              if (selected != null && piece != null) _put(piece, selected);
            },
            child: RepaintBoundary(
              child: CustomPaint(
                key: const Key('arrange-paper'),
                size: Size.infinite,
                painter: ArrangePainter(
                  view: view,
                  frame: _frame,
                  pieces: pieces,
                  fills: {
                    for (final piece in pieces)
                      if (fabricsById[fills[piece.key]] case final fabric?)
                        piece.key: fabric,
                  },
                  hoverKey: _hoverKey,
                  bounceKey: _bounceKey,
                  bounce: _bounce,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class ArrangePainter extends CustomPainter {
  ArrangePainter({
    required this.view,
    required this.frame,
    required this.pieces,
    required this.fills,
    required this.hoverKey,
    required this.bounceKey,
    required this.bounce,
  }) : super(repaint: bounce);

  final SketchViewport view;
  final Size frame;
  final List<Piece> pieces;

  /// 조각 key마다 들어간 천.
  final Map<String, Fabric> fills;
  final String? hoverKey;
  final String? bounceKey;
  final Animation<double> bounce;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final rect = view.origin & (frame * view.scale);
    paintPaperCard(canvas, rect);

    for (final piece in pieces) {
      final path = view.facePath(piece.face);
      final fabric = fills[piece.key];
      canvas.save();
      if (piece.key == bounceKey) {
        // 쏙 들어가며 살짝 튕긴다.
        final scale = 0.86 + 0.14 * Curves.elasticOut.transform(bounce.value);
        final center = view.toScreen(piece.face.labelSpot.point);
        canvas
          ..translate(center.dx, center.dy)
          ..scale(scale)
          ..translate(-center.dx, -center.dy);
      }
      if (fabric != null) {
        canvas.save();
        canvas.clipPath(path);
        paintFabric(
          canvas,
          fabric,
          path.getBounds(),
          scale: view.scale,
          anchor: view.origin,
        );
        canvas.restore();
      } else {
        canvas.drawPath(path, Paint()..color = AppColors.card);
        final spot = piece.face.labelSpot;
        if (spot.room * view.scale >= 9) {
          paintPieceNumber(
            canvas,
            view.toScreen(spot.point),
            piece.number,
            radius: (spot.room * view.scale).clamp(9.0, 13.0),
          );
        }
      }
      canvas.drawPath(path, pencilStroke);
      canvas.restore();
    }

    for (final piece in pieces) {
      if (piece.key != hoverKey) continue;
      canvas.drawPath(
        view.facePath(piece.face),
        Paint()
          ..color = AppColors.pink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawRect(rect, frameStroke);
  }

  @override
  bool shouldRepaint(ArrangePainter oldDelegate) => true;
}
