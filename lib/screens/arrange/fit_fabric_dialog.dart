import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/fabric.dart';
import '../../models/piece.dart';
import '../../models/placement.dart';
import '../../widgets/fabric_painter.dart';
import '../../app/theme/vintage_colors.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/paper_view.dart';

/// 조각에 넣기 전에 천의 위치·크기·방향을 맞추는 창. 놓으면 [Placement]를 돌려준다.
class FitFabricDialog extends StatefulWidget {
  const FitFabricDialog({
    super.key,
    required this.piece,
    required this.fabric,
    required this.initial,
    this.image,
  });

  final Piece piece;
  final Fabric fabric;
  final Placement initial;
  final ui.Image? image;

  /// 조각 한가운데에 실제 크기로 놓은 처음 모습.
  static Placement startFor(Piece piece, String fabricId) {
    final box = piece.face.outline.bounds;
    return Placement(
      fabricId: fabricId,
      offset: Point(box.left + box.width / 2, box.top + box.height / 2),
    );
  }

  @override
  State<FitFabricDialog> createState() => _FitFabricDialogState();
}

class _FitFabricDialogState extends State<FitFabricDialog> {
  static const _minScale = 0.125;
  static const _maxScale = 8.0;

  late Placement _placement = widget.initial;
  Placement? _gestureStart;

  void _set(Placement placement) => setState(
    () => _placement = placement.copyWith(
      scale: placement.scale.clamp(_minScale, _maxScale),
      rotation: _wrap(placement.rotation),
    ),
  );

  /// -π~π 사이로 맞춘다.
  static double _wrap(double angle) => (angle + pi) % (2 * pi) - pi;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final screen = MediaQuery.sizeOf(context);
    final degrees = (_placement.rotation * 180 / pi).round();

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: FeltPanel(
        seed: 95,
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          width: min(screen.width - 48, 1000),
          height: min(screen.height - 48, 700),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ColoredBox(
                      color: AppColors.paper,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final view = SketchViewport.fitBounds(
                            constraints.biggest,
                            widget.piece.face.outline.bounds,
                            margin: 48,
                          );
                          return GestureDetector(
                            key: const Key('fit-preview'),
                            behavior: HitTestBehavior.opaque,
                            onScaleStart: (_) => _gestureStart = _placement,
                            onScaleUpdate: (details) {
                              final start = _gestureStart ?? _placement;
                              final move = details.focalPointDelta / view.scale;
                              _set(
                                _placement.copyWith(
                                  offset:
                                      _placement.offset +
                                      Point(move.dx, move.dy),
                                  scale: start.scale * details.scale,
                                  rotation: start.rotation + details.rotation,
                                ),
                              );
                            },
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: _FitPainter(
                                view: view,
                                piece: widget.piece,
                                fabric: widget.fabric,
                                placement: _placement,
                                image: widget.image,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 300,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(8, 28, 28, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: FabricLetters(
                                '천 맞추기',
                                fontSize: 30,
                                seed: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.fabric.name} 천을 끌어서 옮기고, 두 손가락으로 키우거나 돌려 보세요.',
                              style: text.bodyLarge,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              '무늬 크기 · 실제의 ${(_placement.scale * 100).round()}%',
                              key: const Key('fit-scale-label'),
                              style: text.bodyMedium,
                            ),
                            Slider(
                              key: const Key('fit-scale'),
                              value: log(_placement.scale) / ln2,
                              min: log(_minScale) / ln2,
                              max: log(_maxScale) / ln2,
                              onChanged: (v) => _set(
                                _placement.copyWith(
                                  scale: pow(2, v).toDouble(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '돌리기 · $degrees°',
                              key: const Key('fit-rotation-label'),
                              style: text.bodyMedium,
                            ),
                            Slider(
                              key: const Key('fit-rotation'),
                              value: _placement.rotation.clamp(-pi, pi),
                              min: -pi,
                              max: pi,
                              onChanged: (v) =>
                                  _set(_placement.copyWith(rotation: v)),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _set(
                                    _placement.copyWith(
                                      offset: FitFabricDialog.startFor(
                                        widget.piece,
                                        widget.fabric.id,
                                      ).offset,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.center_focus_strong_rounded,
                                  ),
                                  label: const Text('가운데로'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _set(
                                    FitFabricDialog.startFor(
                                      widget.piece,
                                      widget.fabric.id,
                                    ),
                                  ),
                                  icon: const Icon(Icons.restart_alt_rounded),
                                  label: const Text('처음대로'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 28, 24),
                      child: OverflowBar(
                        alignment: MainAxisAlignment.end,
                        overflowAlignment: OverflowBarAlignment.end,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('그만둘래요'),
                          ),
                          FeltButton(
                            onPressed: () =>
                                Navigator.of(context).pop(_placement),
                            label: '이대로 놓기',
                            color: VintageColors.sage,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FitPainter extends CustomPainter {
  const _FitPainter({
    required this.view,
    required this.piece,
    required this.fabric,
    required this.placement,
    required this.image,
  });

  final SketchViewport view;
  final Piece piece;
  final Fabric fabric;
  final Placement placement;
  final ui.Image? image;

  @override
  void paint(Canvas canvas, Size size) {
    final whole = Path()..addRect(Offset.zero & size);
    final shape = view.facePath(piece.face);

    // 조각 밖으로 넘친 천은 흐리게 보여 줘서 어디가 잘리는지 알 수 있게 한다.
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = const Color(0x55FFFFFF),
    );
    paintPlacedFabric(
      canvas,
      clip: whole,
      view: view,
      fabric: fabric,
      placement: placement,
      image: image,
    );
    canvas.restore();

    canvas.drawPath(
      shape.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x225B5048)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    paintPlacedFabric(
      canvas,
      clip: shape,
      view: view,
      fabric: fabric,
      placement: placement,
      image: image,
    );
    canvas.drawPath(
      shape,
      Paint()
        ..color = AppColors.pencil
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_FitPainter oldDelegate) =>
      oldDelegate.placement != placement || oldDelegate.view != view;
}
