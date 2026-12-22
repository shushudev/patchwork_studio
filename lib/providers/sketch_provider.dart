import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../geometry/segment.dart';
import '../models/sketch_line.dart';
import 'project_provider.dart';

enum SketchTool { pencil, eraser }

class SketchState {
  const SketchState({
    this.lines = const [],
    this.undoStack = const [],
    this.redoStack = const [],
    this.tool = SketchTool.pencil,
    this.showGrid = true,
  });

  final List<SketchLine> lines;
  final List<List<SketchLine>> undoStack;
  final List<List<SketchLine>> redoStack;
  final SketchTool tool;
  final bool showGrid;

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  SketchState copyWith({
    List<SketchLine>? lines,
    List<List<SketchLine>>? undoStack,
    List<List<SketchLine>>? redoStack,
    SketchTool? tool,
    bool? showGrid,
  }) => SketchState(
    lines: lines ?? this.lines,
    undoStack: undoStack ?? this.undoStack,
    redoStack: redoStack ?? this.redoStack,
    tool: tool ?? this.tool,
    showGrid: showGrid ?? this.showGrid,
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

  void toggleGrid() => state = state.copyWith(showGrid: !state.showGrid);

  void addLine(Segment segment) =>
      _change([...state.lines, SketchLine(id: _nextId++, segment: segment)]);

  /// 지금 선을 모두 [segments]로 바꾼다. 되돌리기 한 번이면 돌아온다.
  void replaceLines(List<Segment> segments) => _change([
    for (final segment in segments) SketchLine(id: _nextId++, segment: segment),
  ]);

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
