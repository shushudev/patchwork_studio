import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/placement.dart';
import 'project_provider.dart';

/// 천 대신 고르면 칸을 비우는 도구.
const emptyFabricId = 'empty';

class ArrangeState {
  const ArrangeState({
    this.fills = const {},
    this.undoStack = const [],
    this.redoStack = const [],
    this.selectedId,
    this.saved = const {},
  });

  /// 조각 모양(Piece.key)마다 놓은 천. 선을 고쳐도 모양이 같으면 남는다.
  final Map<String, Placement> fills;
  final List<Map<String, Placement>> undoStack;
  final List<Map<String, Placement>> redoStack;

  /// 고른 천의 id, 또는 [emptyFabricId]. 아무것도 안 골랐으면 null.
  final String? selectedId;

  /// 담아 둔 배치안("A", "B")마다의 천 배치.
  final Map<String, Map<String, Placement>> saved;

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  ArrangeState copyWith({
    Map<String, Placement>? fills,
    List<Map<String, Placement>>? undoStack,
    List<Map<String, Placement>>? redoStack,
    String? Function()? selectedId,
    Map<String, Map<String, Placement>>? saved,
  }) => ArrangeState(
    fills: fills ?? this.fills,
    undoStack: undoStack ?? this.undoStack,
    redoStack: redoStack ?? this.redoStack,
    selectedId: selectedId == null ? this.selectedId : selectedId(),
    saved: saved ?? this.saved,
  );
}

final arrangeProvider = NotifierProvider<ArrangeNotifier, ArrangeState>(
  ArrangeNotifier.new,
);

class ArrangeNotifier extends Notifier<ArrangeState> {
  @override
  ArrangeState build() {
    ref.watch(currentProjectProvider);
    return const ArrangeState();
  }

  /// 같은 것을 다시 누르면 고르기를 푼다.
  void select(String id) => state = state.copyWith(
    selectedId: () => state.selectedId == id ? null : id,
  );

  /// [placement]가 null이면 칸을 비운다. 바뀐 게 없으면 false.
  bool put(String pieceKey, Placement? placement) {
    if (state.fills[pieceKey] == placement) return false;
    final fills = {...state.fills};
    if (placement == null) {
      fills.remove(pieceKey);
    } else {
      fills[pieceKey] = placement;
    }
    state = state.copyWith(
      fills: fills,
      undoStack: [...state.undoStack, state.fills],
      redoStack: const [],
    );
    return true;
  }

  /// 배치 전체를 한꺼번에 바꾼다(되돌리기 한 번에 돌아온다). 바뀐 게 없으면 false.
  bool replaceAll(Map<String, Placement> fills) {
    if (mapEquals(fills, state.fills)) return false;
    state = state.copyWith(
      fills: Map.unmodifiable(fills),
      undoStack: [...state.undoStack, state.fills],
      redoStack: const [],
    );
    return true;
  }

  /// 저장해 둔 배치와 배치안으로 되살린다.
  void restore(
    Map<String, Placement> fills,
    Map<String, Map<String, Placement>> saved,
  ) => state = ArrangeState(fills: fills, saved: saved);

  /// 지금 배치를 [slot] 배치안에 담는다.
  void saveSlot(String slot) =>
      state = state.copyWith(saved: {...state.saved, slot: state.fills});

  /// [slot] 배치안을 불러온다.
  bool loadSlot(String slot) {
    final fills = state.saved[slot];
    return fills != null && replaceAll(fills);
  }

  void undo() {
    if (!state.canUndo) return;
    state = state.copyWith(
      fills: state.undoStack.last,
      undoStack: state.undoStack.sublist(0, state.undoStack.length - 1),
      redoStack: [...state.redoStack, state.fills],
    );
  }

  void redo() {
    if (!state.canRedo) return;
    state = state.copyWith(
      fills: state.redoStack.last,
      undoStack: [...state.undoStack, state.fills],
      redoStack: state.redoStack.sublist(0, state.redoStack.length - 1),
    );
  }
}
