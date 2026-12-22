import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../geometry/face_finder.dart';
import '../geometry/segment.dart';
import '../models/piece.dart';
import 'project_provider.dart';
import 'sketch_provider.dart';

class PieceLayout {
  const PieceLayout({this.pieces = const [], this.looseEdges = const []});

  final List<Piece> pieces;

  /// 어느 조각도 닫지 못한 선 조각들.
  final List<Segment> looseEdges;
}

/// 밑그림 선이 바뀔 때마다 조각을 다시 찾는다.
final piecesProvider = Provider<PieceLayout>((ref) {
  final project = ref.watch(currentProjectProvider);
  final lines = ref.watch(sketchProvider.select((sketch) => sketch.lines));
  if (project == null) return const PieceLayout();
  final result = findFaces(
    width: project.widthCm,
    height: project.heightCm,
    // 곡선은 잘게 나눈 선분으로, 틀 밖으로 나간 부분은 잘라서 넣는다.
    lines: [
      for (final line in lines)
        for (final segment in line.segments)
          if (segment.clipToFrame(project.widthCm, project.heightCm)
              case final inside?)
            inside,
    ],
  );
  return PieceLayout(
    pieces: [
      for (var i = 0; i < result.faces.length; i++)
        Piece(number: i + 1, face: result.faces[i]),
    ],
    looseEdges: result.looseEdges,
  );
});
