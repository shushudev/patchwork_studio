import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../geometry/bezier.dart';
import '../geometry/segment.dart';
import '../geometry/shapes.dart';
import '../models/sketch_line.dart';
import 'project_provider.dart';

/// 연필(직선), 곡선 펜, 도형, 고치기, 지우개.
enum SketchTool { pencil, pen, shape, edit, eraser }

class SketchState {
  const SketchState({
    this.lines = const [],
    this.undoStack = const [],
    this.redoStack = const [],
    this.tool = SketchTool.pencil,
    this.showGrid = true,
    this.shape = ShapeKind.circle,
  });

  final List<SketchLine> lines;
  final List<List<SketchLine>> undoStack;
  final List<List<SketchLine>> redoStack;
  final SketchTool tool;
  final bool showGrid;

  /// 도형 도구로 놓을 도형.
  final ShapeKind shape;

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  SketchState copyWith({
    List<SketchLine>? lines,
    List<List<SketchLine>>? undoStack,
    List<List<SketchLine>>? redoStack,
    SketchTool? tool,
    bool? showGrid,
    ShapeKind? shape,
  }) => SketchState(
    lines: lines ?? this.lines,
    undoStack: undoStack ?? this.undoStack,
    redoStack: redoStack ?? this.redoStack,
    tool: tool ?? this.tool,
    showGrid: showGrid ?? this.showGrid,
    shape: shape ?? this.shape,
  );
}

final sketchProvider = NotifierProvider<SketchNotifier, SketchState>(
  SketchNotifier.new,
);

class SketchNotifier extends Notifier<SketchState> {
  var _nextId = 0;

  /// 프로젝트를 새로 시작하면 빈 종이로 돌아간다.
  @override
  SketchState build() {
    ref.watch(currentProjectProvider);
    return const SketchState();
  }

  void selectTool(SketchTool tool) => state = state.copyWith(tool: tool);

  void selectShape(ShapeKind shape) =>
      state = state.copyWith(tool: SketchTool.shape, shape: shape);

  void toggleGrid() => state = state.copyWith(showGrid: !state.showGrid);

  /// 저장해 둔 선으로 되살린다(되돌리기 기록은 비운다).
  void restore(List<SketchLine> lines) {
    _nextId = lines.fold(
      0,
      (next, line) => line.id >= next ? line.id + 1 : next,
    );
    state = SketchState(lines: List.unmodifiable(lines));
  }

  void addLine(Segment segment) => _change([
    ...state.lines,
    SketchLine.straight(id: _nextId++, segment: segment),
  ]);

  /// 지금 선을 모두 [segments]로 바꾼다. 되돌리기 한 번이면 돌아온다.
  void replaceLines(List<Segment> segments) => _change([
    for (final segment in segments)
      SketchLine.straight(id: _nextId++, segment: segment),
  ]);

  /// 곡선 펜으로 그린 선을 넣는다.
  void addPath(List<Anchor> anchors, {bool closed = false}) => _change([
    ...state.lines,
    SketchLine(id: _nextId++, anchors: anchors, closed: closed),
  ]);

  /// 고치기 도구로 바꾼 점들을 저장한다. 한 번 끈 것은 되돌리기 한 번에 돌아온다.
  void reshape(int id, List<Anchor> anchors) {
    final index = state.lines.indexWhere((line) => line.id == id);
    if (index < 0 || _same(state.lines[index].anchors, anchors)) return;
    _change(
      [...state.lines]..[index] = state.lines[index].withAnchors(anchors),
    );
  }

  static bool _same(List<Anchor> a, List<Anchor> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// 한 번 문질러 지운 선들은 실행 취소도 한 번에 된다.
  void erase(Set<int> ids) {
    final left = [
      for (final line in state.lines)
        if (!ids.contains(line.id)) line,
    ];
    if (left.length != state.lines.length) _change(left);
  }

  void undo() {
    if (!state.canUndo) return;
    state = state.copyWith(
      lines: state.undoStack.last,
      undoStack: state.undoStack.sublist(0, state.undoStack.length - 1),
      redoStack: [...state.redoStack, state.lines],
    );
  }

  void redo() {
    if (!state.canRedo) return;
    state = state.copyWith(
      lines: state.redoStack.last,
      undoStack: [...state.undoStack, state.lines],
      redoStack: state.redoStack.sublist(0, state.redoStack.length - 1),
    );
  }

  void _change(List<SketchLine> lines) => state = state.copyWith(
    lines: lines,
    undoStack: [...state.undoStack, state.lines],
    redoStack: const [],
  );
}

/// Apple Pencil을 한 번이라도 썼는지. 쓴 뒤로는 손가락으로 그려지지 않는다.
final pencilSeenProvider = NotifierProvider<PencilSeenNotifier, bool>(
  PencilSeenNotifier.new,
);

class PencilSeenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markSeen() => state = true;
}
