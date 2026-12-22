import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import 'dart:ui' as ui;

import '../../models/fabric.dart';
import '../../models/piece.dart';
import '../../models/placement.dart';
import '../../models/project.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../widgets/fabric_painter.dart';
import '../../widgets/paper_view.dart';
import 'fit_fabric_dialog.dart';

/// 조각에 천을 끌어다 놓거나, 고른 천으로 조각을 톡 눌러 채우는 종이.
/// 놓기 전에 천 맞추기 창에서 위치·크기·방향을 맞춘다.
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

  /// [fabricId]를 [piece]에 놓는다. [emptyFabricId]면 비운다.
  Future<void> _put(Piece piece, String fabricId) async {
    final notifier = ref.read(arrangeProvider.notifier);
    if (fabricId == emptyFabricId) {
      notifier.put(piece.key, null);
      return;
    }
    final drawer = ref.read(fabricDrawerProvider);
    final fabric = drawer.byId(fabricId);
    if (fabric == null) return;
    final placed = ref.read(arrangeProvider).fills[piece.key];
    final placement = await showDialog<Placement>(
      context: context,
      builder: (_) => FitFabricDialog(
        piece: piece,
        fabric: fabric,
        image: drawer.images[fabricId],
        initial: placed?.fabricId == fabricId
            ? placed!
            : FitFabricDialog.startFor(piece, fabricId),
      ),
    );
    if (placement == null || !mounted) return;
    if (notifier.put(piece.key, placement)) {
      _bounceKey = piece.key;
      _bounce.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pieces = ref.watch(piecesProvider).pieces;
    final fills = ref.watch(arrangeProvider.select((s) => s.fills));
    final drawer = ref.watch(fabricDrawerProvider);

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
              final arrange = ref.read(arrangeProvider);
              final piece = _pieceAt(details.localPosition);
              if (piece == null) return;
              // 고른 천이 없으면 이미 놓인 천을 다시 맞춘다.
              final id =
                  arrange.selectedId ?? arrange.fills[piece.key]?.fabricId;
              if (id != null) _put(piece, id);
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
                      if (fills[piece.key] case final placement?)
                        if (drawer.byId(placement.fabricId) case final fabric?)
                          piece.key: (fabric: fabric, placement: placement),
                  },
                  images: drawer.images,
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
    required this.images,
    required this.hoverKey,
    required this.bounceKey,
    required this.bounce,
    this.softOutline = false,
  }) : super(repaint: bounce);

  final SketchViewport view;
  final Size frame;
  final List<Piece> pieces;

  /// 조각 key마다 놓인 천.
  final Map<String, ({Fabric fabric, Placement placement})> fills;

  /// 사진 천의 그림.
  final Map<String, ui.Image> images;
  final String? hoverKey;
  final String? bounceKey;
  final Animation<double> bounce;

  /// 바느질 화면처럼 실을 올릴 때는 조각 둘레 연필 선을 가늘고 옅게 그린다.
  final bool softOutline;

  static final _softStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..strokeJoin = StrokeJoin.round
    ..color = AppColors.pencil.withValues(alpha: 0.35);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final rect = view.origin & (frame * view.scale);
    paintPaperCard(canvas, rect);

    for (final piece in pieces) {
      final path = view.facePath(piece.face);
      final fill = fills[piece.key];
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
      if (fill != null) {
        paintPlacedFabric(
          canvas,
          clip: path,
          view: view,
          fabric: fill.fabric,
          placement: fill.placement,
          image: images[fill.fabric.id],
        );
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
      canvas.drawPath(path, softOutline ? _softStroke : pencilStroke);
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
    canvas.drawRect(rect, softOutline ? _softStroke : frameStroke);
  }

  @override
  bool shouldRepaint(ArrangePainter oldDelegate) => true;
}
