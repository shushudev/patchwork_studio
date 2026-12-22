import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../geometry/segment.dart';
import '../../geometry/snap.dart';
import '../../models/project.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/sketch_provider.dart';
import '../../widgets/paper_view.dart';
import 'sketch_painter.dart';

/// 펜이나 한 손가락으로 긋고, 두 손가락으로 이동·확대하는 종이.
class SketchCanvas extends ConsumerStatefulWidget {
  const SketchCanvas({super.key, required this.project});

  final Project project;

  @override
  ConsumerState<SketchCanvas> createState() => _SketchCanvasState();
}

class _SketchCanvasState extends ConsumerState<SketchCanvas> {
  static const _margin = 36.0;
  static const _maxZoom = 8.0;

  // 화면에서 잰 거리(px). 확대해도 손끝의 느낌이 같도록 cm로 바꿔 쓴다.
  static const _snapDistance = 10.0;
  static const _eraserRadius = 14.0;
  static const _minStroke = 12.0;

  Size _size = Size.zero;
  double _zoom = 1;
  Offset _pan = Offset.zero;

  final _touches = <int, Offset>{};

  /// 두 손가락을 쓴 뒤에는 손을 모두 뗄 때까지 그리지 않는다.
  bool _pinched = false;

  int? _strokePointer;
  bool _strokeByPen = false;
  bool _strokeErases = false;
  final _trail = <Point<double>>[];
  final _erased = <int>{};

  Size get _frame => Size(widget.project.widthCm, widget.project.heightCm);

  double get _fitScale => min(
    max(_size.width - _margin * 2, 1) / _frame.width,
    max(_size.height - _margin * 2, 1) / _frame.height,
  );

  SketchViewport get _view {
    final scale = _fitScale * _zoom;
    return SketchViewport(
      scale: scale,
      origin:
          _size.center(Offset.zero) + _pan - _frame.center(Offset.zero) * scale,
    );
  }

  double? get _gridStep => ref.read(sketchProvider).showGrid
      ? gridStepFor(_frame.width, _frame.height)
      : null;

  Segment? get _straightened {
    if (_strokePointer == null || _strokeErases || _trail.length < 2) {
      return null;
    }
    final view = _view;
    if (_trail.first.distanceTo(_trail.last) * view.scale < _minStroke) {
      return null;
    }
    return Snapper(
      width: _frame.width,
      height: _frame.height,
      lines: [for (final line in ref.read(sketchProvider).lines) line.segment],
      radius: _snapDistance / view.scale,
      gridStep: _gridStep,
    ).straighten(_trail.first, _trail.last);
  }

  static bool _isPen(PointerEvent event) =>
      event.kind == PointerDeviceKind.stylus ||
      event.kind == PointerDeviceKind.invertedStylus;

  void _onDown(PointerDownEvent event) {
    if (_isPen(event)) {
      if (_strokePointer != null && _strokeByPen) return;
      ref.read(pencilSeenProvider.notifier).markSeen();
      _startStroke(event, byPen: true);
      return;
    }
    // 펜으로 긋는 동안 닿은 손바닥은 못 본 척한다.
    if (_strokePointer != null && _strokeByPen) return;
    _touches[event.pointer] = event.localPosition;
    if (_touches.length > 1) {
      _pinched = true;
      setState(_clearStroke);
    } else if (!ref.read(pencilSeenProvider)) {
      _startStroke(event, byPen: false);
    }
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer == _strokePointer) {
      final to = _view.toPaper(event.localPosition);
      setState(() {
        if (_strokeErases) _eraseAlong(Segment(_trail.last, to));
        _trail.add(to);
      });
    }
    if (_touches.containsKey(event.pointer)) {
      final before = _touches.values.take(2).toList();
      _touches[event.pointer] = event.localPosition;
      final after = _touches.values.take(2).toList();
      final penDrawing = _strokePointer != null && _strokeByPen;
      if (after.length == 2 && !penDrawing) _pinch(before, after);
    }
  }

  void _onUp(PointerUpEvent event) {
    if (event.pointer == _strokePointer) {
      final to = _view.toPaper(event.localPosition);
      final notifier = ref.read(sketchProvider.notifier);
      if (_strokeErases) {
        notifier.erase({..._erased});
      } else {
        _trail.add(to);
        final line = _straightened;
        if (line != null) notifier.addLine(line);
      }
      setState(_clearStroke);
    }
    _forget(event.pointer);
  }

  void _onCancel(PointerCancelEvent event) {
    if (event.pointer == _strokePointer) setState(_clearStroke);
    _forget(event.pointer);
  }

  void _forget(int pointer) {
    _touches.remove(pointer);
    if (_touches.isEmpty) _pinched = false;
  }

  void _startStroke(PointerDownEvent event, {required bool byPen}) {
    if (!byPen && _pinched) return;
    final at = _view.toPaper(event.localPosition);
    setState(() {
      _clearStroke();
      _strokePointer = event.pointer;
      _strokeByPen = byPen;
      _strokeErases =
          event.kind == PointerDeviceKind.invertedStylus ||
          ref.read(sketchProvider).tool == SketchTool.eraser;
      _trail.add(at);
      if (_strokeErases) _eraseAlong(Segment(at, at));
    });
  }

  void _clearStroke() {
    _strokePointer = null;
    _trail.clear();
    _erased.clear();
  }

  void _eraseAlong(Segment rub) {
    final radius = _eraserRadius / _view.scale;
    for (final line in ref.read(sketchProvider).lines) {
      if (line.segment.distanceToSegment(rub) <= radius) _erased.add(line.id);
    }
  }

  void _pinch(List<Offset> before, List<Offset> after) {
    final gapBefore = (before[0] - before[1]).distance;
    final gapAfter = (after[0] - after[1]).distance;
    // 두 손가락 가운데에 있던 종이가 손가락을 따라오게 한다.
    final held = _view.toPaper((before[0] + before[1]) / 2);
    setState(() {
      if (gapBefore > 1) {
        _zoom = (_zoom * gapAfter / gapBefore).clamp(1.0, _maxZoom);
      }
      _pan += (after[0] + after[1]) / 2 - _view.toScreen(held);
      _pan = _clampPan(_pan);
    });
  }

  /// 종이를 화면 밖으로 잃어버리지 않게 한다.
  Offset _clampPan(Offset pan) {
    final room = _frame.center(Offset.zero) * _fitScale * (_zoom - 1);
    return Offset(
      pan.dx.clamp(-room.dx, room.dx),
      pan.dy.clamp(-room.dy, room.dy),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sketch = ref.watch(sketchProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        _pan = _clampPan(_pan);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: _onCancel,
          child: RepaintBoundary(
            child: CustomPaint(
              key: const Key('sketch-paper'),
              size: Size.infinite,
              painter: SketchPainter(
                view: _view,
                frame: _frame,
                pieces: ref.watch(piecesProvider).pieces,
                lines: [
                  for (final line in sketch.lines)
                    if (!_erased.contains(line.id)) line,
                ],
                gridStep: _gridStep,
                trail: _strokeErases ? const [] : _trail,
                preview: _straightened,
              ),
            ),
          ),
        );
      },
    );
  }
}
