import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../geometry/segment.dart';
import '../../geometry/bezier.dart';
import '../../geometry/shapes.dart';
import '../../geometry/snap.dart';
import '../../models/project.dart';
import '../../models/sketch_line.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/sketch_provider.dart';
import '../../widgets/paper_view.dart';
import 'pen_tool.dart';
import 'sketch_painter.dart';

/// 지금 누른 손가락·펜이 하는 일.
enum _Mode { draw, erase, pen, shape, edit }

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
  static const _grabDistance = 14.0;
  static const _minPull = 6.0;

  Size _size = Size.zero;
  double _zoom = 1;
  Offset _pan = Offset.zero;

  final _touches = <int, Offset>{};

  /// 두 손가락을 쓴 뒤에는 손을 모두 뗄 때까지 그리지 않는다.
  bool _pinched = false;

  int? _strokePointer;
  bool _strokeByPen = false;
  _Mode _mode = _Mode.draw;
  bool get _erasing => _mode == _Mode.erase;
  final _trail = <Point<double>>[];
  final _erased = <int>{};

  final _draft = PenDraft();

  /// 도형 도구로 끌고 있는 도형.
  Point<double>? _shapeFrom;
  List<Anchor>? _shapeGhost;

  /// 고치기 도구로 고른 선과, 지금 끌고 있는 모습.
  int? _selectedId;
  EditSession? _edit;
  Snapper? _editSnapper;

  /// 선이 바뀌지 않았으면 스냅 계산을 다시 하지 않는다.
  Snapper? _snapperCache;
  List<SketchLine>? _snapperLines;
  double? _snapperScale;
  double? _snapperGrid;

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
    if (_strokePointer == null || _erasing || _trail.length < 2) {
      return null;
    }
    final view = _view;
    if (_trail.first.distanceTo(_trail.last) * view.scale < _minStroke) {
      return null;
    }
    return _snapper().straighten(_trail.first, _trail.last);
  }

  Snapper _snapper() {
    final lines = ref.read(sketchProvider).lines;
    final scale = _view.scale, grid = _gridStep;
    final cached = _snapperCache;
    if (cached != null &&
        identical(lines, _snapperLines) &&
        scale == _snapperScale &&
        grid == _snapperGrid) {
      return cached;
    }
    _snapperLines = lines;
    _snapperScale = scale;
    _snapperGrid = grid;
    return _snapperCache = _snapperFor(lines);
  }

  Snapper _snapperFor(List<SketchLine> lines) => Snapper(
    width: _frame.width,
    height: _frame.height,
    lines: [for (final line in lines) ...line.segments],
    ends: [for (final line in lines) ...line.corners],
    radius: _snapDistance / _view.scale,
    gridStep: _gridStep,
  );

  Point<double> _inFrame(Point<double> p) =>
      Point(p.x.clamp(0.0, _frame.width), p.y.clamp(0.0, _frame.height));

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
        switch (_mode) {
          case _Mode.pen:
            _draft.drag(to, minPull: _minPull / _view.scale);
          case _Mode.shape:
            _shapeGhost = _shapeAt(to);
          case _Mode.edit:
            _edit?.drag(to, snap: (p) => _editSnapper!.snap(_inFrame(p)));
          case _Mode.erase:
            _eraseAlong(Segment(_trail.last, to));
            _trail.add(to);
          case _Mode.draw:
            _trail.add(to);
        }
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
      if (_mode == _Mode.shape) {
        notifier.addPath(_shapeAt(to), closed: true);
      } else if (_mode == _Mode.pen) {
        _draft.up();
      } else if (_mode == _Mode.edit) {
        final edit = _edit;
        if (edit != null) notifier.reshape(edit.line.id, [...edit.anchors]);
      } else if (_erasing) {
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
      final tool = ref.read(sketchProvider).tool;
      _mode =
          event.kind == PointerDeviceKind.invertedStylus ||
              tool == SketchTool.eraser
          ? _Mode.erase
          : switch (tool) {
              SketchTool.pen => _Mode.pen,
              SketchTool.shape => _Mode.shape,
              SketchTool.edit => _Mode.edit,
              _ => _Mode.draw,
            };
      if (_mode == _Mode.pen) return _penDown(at);
      if (_mode == _Mode.shape) {
        _shapeFrom = at;
        _shapeGhost = _shapeAt(at);
        return;
      }
      if (_mode == _Mode.edit) return _editDown(at);
      _trail.add(at);
      if (_erasing) _eraseAlong(Segment(at, at));
    });
  }

  void _clearStroke() {
    _strokePointer = null;
    _trail.clear();
    _erased.clear();
    _draft.cancelPlacing();
    _edit = null;
    _shapeFrom = null;
    _shapeGhost = null;
  }

  /// 조금만 끌었으면(톡 누르면) 틀의 1/4 크기로 누른 곳 가운데에 놓는다.
  List<Anchor> _shapeAt(Point<double> to) {
    final kind = ref.read(sketchProvider).shape;
    final from = _shapeFrom!;
    final box = from.distanceTo(to) * _view.scale < _minStroke
        ? shapeBoxAround(kind, from, min(_frame.width, _frame.height) / 4)
        : shapeBoxFromDrag(kind, from, to);
    return shapeAnchors(kind, box);
  }

  void _penDown(Point<double> at) {
    final scale = _view.scale;
    final tap = _draft.down(
      at,
      place: _snapper().snap(_inFrame(at)),
      near: _grabDistance / scale,
    );
    if (tap != PenTap.added) {
      _strokePointer = null;
      _finishDraft(closed: tap == PenTap.close);
    }
  }

  /// 그리던 곡선을 저장한다. 점이 모자라면 버린다.
  void _finishDraft({required bool closed}) {
    if (_draft.canFinish(closed: closed)) {
      ref.read(sketchProvider.notifier).addPath([
        ..._draft.anchors,
      ], closed: closed);
    }
    _draft.clear();
  }

  void _editDown(Point<double> at) {
    final lines = ref.read(sketchProvider).lines;
    SketchLine? selected;
    for (final line in lines) {
      if (line.id == _selectedId) selected = line;
    }
    final edit = EditSession.grab(
      at,
      selected: selected,
      lines: lines,
      near: _grabDistance / _view.scale,
    );
    _edit = edit;
    _selectedId = edit?.line.id;
    if (edit != null) {
      _editSnapper = _snapperFor([
        for (final line in lines)
          if (line.id != edit.line.id) line,
      ]);
    }
  }

  void _eraseAlong(Segment rub) {
    final radius = _eraserRadius / _view.scale;
    for (final line in ref.read(sketchProvider).lines) {
      if (line.segments.any((s) => s.distanceToSegment(rub) <= radius)) {
        _erased.add(line.id);
      }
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
    ref.listen(sketchProvider.select((s) => s.tool), (previous, next) {
      // 다른 도구로 바꾸면 그리던 곡선은 열린 채로 저장한다.
      if (previous == SketchTool.pen && next != SketchTool.pen) {
        setState(() => _finishDraft(closed: false));
      }
      if (next != SketchTool.edit) setState(() => _selectedId = null);
    });
    final edit = _edit;
    final lines = [
      for (final line in sketch.lines)
        if (!_erased.contains(line.id))
          edit != null && line.id == edit.line.id
              ? line.withAnchors(edit.anchors)
              : line,
      if (_shapeGhost case final ghost?)
        SketchLine(id: -1, anchors: ghost, closed: true),
    ];
    SketchLine? selected;
    for (final line in lines) {
      if (line.id == _selectedId) selected = line;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        _pan = _clampPan(_pan);
        final listener = Listener(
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
                lines: lines,
                selected: selected,
                draft: [..._draft.anchors],
                gridStep: _gridStep,
                trail: _erasing ? const [] : _trail,
                preview: _straightened,
              ),
            ),
          ),
        );
        if (_draft.isEmpty) return listener;
        return Stack(
          children: [
            Positioned.fill(child: listener),
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(_draft.removeLast),
                      icon: const Icon(Icons.backspace_outlined),
                      label: const Text('한 점 지우기'),
                    ),
                    FilledButton.icon(
                      onPressed: () =>
                          setState(() => _finishDraft(closed: false)),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('다 그렸어요'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
