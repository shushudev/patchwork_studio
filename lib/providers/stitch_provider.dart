import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/stitch_catalog.dart';
import '../geometry/edge_finder.dart';
import '../models/stitch_choice.dart';
import 'pieces_provider.dart';
import 'project_provider.dart';

/// 조각이 바뀔 때마다 변을 다시 찾는다.
final edgesProvider = Provider<List<PatchEdge>>(
  (ref) => findEdges([
    for (final piece in ref.watch(piecesProvider).pieces) piece.face,
  ]),
);

/// 바느질을 정할 대상.
enum StitchTargetKind { edge, piece, allSeams, allBorders }

class StitchTarget {
  const StitchTarget.edge(String this.key) : kind = StitchTargetKind.edge;
  const StitchTarget.piece(String this.key) : kind = StitchTargetKind.piece;
  const StitchTarget.allSeams() : kind = StitchTargetKind.allSeams, key = null;
  const StitchTarget.allBorders()
    : kind = StitchTargetKind.allBorders,
      key = null;

  final StitchTargetKind kind;

  /// 변 또는 조각의 key.
  final String? key;

  /// [edges] 가운데 이 대상에 드는 변들.
  List<PatchEdge> edgesIn(List<PatchEdge> edges) => [
    for (final edge in edges)
      if (switch (kind) {
        StitchTargetKind.edge => edge.key == key,
        StitchTargetKind.piece => edge.pieceKeys.contains(key),
        StitchTargetKind.allSeams => edge.kind == EdgeKind.seam,
        StitchTargetKind.allBorders => edge.kind == EdgeKind.border,
      })
        edge,
  ];

  @override
  bool operator ==(Object other) =>
      other is StitchTarget && other.kind == kind && other.key == key;

  @override
  int get hashCode => Object.hash(kind, key);
}

/// 이음 방식은 두 조각 사이에만 쓴다. 테두리에는 겉 장식만.
bool canUse(StitchStyle style, PatchEdge edge) =>
    style.info.group == StitchGroup.decorative || edge.kind == EdgeKind.seam;

class StitchState {
  const StitchState({this.choices = const {}, this.target, this.piece});

  /// 변의 key마다 정한 바느질. 이음선도 변이 하나라 한 번만 들어간다.
  final Map<String, StitchChoice> choices;
  final StitchTarget? target;

  /// 마지막으로 손댄 조각("이 조각의 모든 변"에 쓴다).
  final String? piece;
}

final stitchProvider = NotifierProvider<StitchNotifier, StitchState>(
  StitchNotifier.new,
);

class StitchNotifier extends Notifier<StitchState> {
  @override
  StitchState build() {
    ref.watch(currentProjectProvider);
    return const StitchState();
  }

  /// 같은 대상을 다시 고르면 고르기를 푼다. [piece]는 손댄 조각.
  void select(StitchTarget? target, {String? piece}) => state = StitchState(
    choices: state.choices,
    target: target == state.target ? null : target,
    piece: piece ?? state.piece,
  );

  /// 고른 대상의 변에 [style]을 정한다. null이면 지운다.
  /// 쓸 수 없는 변(테두리에 이음 방식)은 건너뛴다. 정한 변 수를 돌려준다.
  int apply(StitchStyle? style) {
    final target = state.target;
    if (target == null) return 0;
    final choices = {...state.choices};
    var count = 0;
    for (final edge in target.edgesIn(ref.read(edgesProvider))) {
      if (style == null) {
        if (choices.remove(edge.key) != null) count++;
      } else if (canUse(style, edge)) {
        final before = choices[edge.key];
        choices[edge.key] = before == null
            ? StitchChoice.of(style)
            : StitchChoice(
                style: style,
                threadColor: before.threadColor,
                spacingMm: before.style == style
                    ? before.spacingMm
                    : style.info.spacingMm,
              );
        count++;
      }
    }
    state = StitchState(choices: choices, target: target, piece: state.piece);
    return count;
  }
}
