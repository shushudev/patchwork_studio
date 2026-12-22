import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/placement.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/project_provider.dart';
import '../../widgets/paper_view.dart';
import 'arrange_canvas.dart';

/// 천 배치 하나를 그대로 그린 그림. 배치안 비교에 쓴다.
class ArrangementPreview extends ConsumerWidget {
  const ArrangementPreview({super.key, required this.fills});

  /// 조각 key마다 놓은 천.
  final Map<String, Placement> fills;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const SizedBox();
    final pieces = ref.watch(piecesProvider).pieces;
    final drawer = ref.watch(fabricDrawerProvider);
    final frame = Size(project.widthCm, project.heightCm);
    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        size: Size.infinite,
        painter: ArrangePainter(
          view: SketchViewport.fit(constraints.biggest, frame, margin: 16),
          frame: frame,
          pieces: pieces,
          fills: {
            for (final piece in pieces)
              if (fills[piece.key] case final placement?)
                if (drawer.byId(placement.fabricId) case final fabric?)
                  piece.key: (fabric: fabric, placement: placement),
          },
          images: drawer.images,
          hoverKey: null,
          bounceKey: null,
          bounce: kAlwaysCompleteAnimation,
        ),
      ),
    );
  }
}
