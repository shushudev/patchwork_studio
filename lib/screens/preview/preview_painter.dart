import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../geometry/edge_finder.dart';
import '../../models/fabric.dart';
import '../../models/piece.dart';
import '../../models/placement.dart';
import '../../models/stitch_choice.dart';
import '../../painters/patch_stitches.dart';
import '../../services/texture_cache.dart';
import '../../widgets/fabric_painter.dart';
import '../../widgets/felt/texture_paint.dart';
import '../../widgets/paper_view.dart';
import 'backdrops.dart';

/// 완성 작품을 놓아 볼 자리.
enum PreviewBackdrop {
  desk('책상', Icons.desk_rounded),
  bed('침대', Icons.bed_rounded),
  table('식탁', Icons.table_restaurant_rounded);

  const PreviewBackdrop(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// 배경 위에 천을 이어 꿰맨 완성 작품을 그린다.
class PreviewPainter extends CustomPainter {
  PreviewPainter({
    required this.backdrop,
    required this.frame,
    required this.pieces,
    required this.fills,
    required this.images,
    required this.edges,
    required this.choices,
    required this.progress,
    required this.textures,
  }) : super(repaint: progress);

  final PreviewBackdrop backdrop;
  final Size frame;
  final List<Piece> pieces;
  final Map<String, ({Fabric fabric, Placement placement})> fills;
  final Map<String, ui.Image> images;
  final List<PatchEdge> edges;
  final Map<String, StitchChoice> choices;

  /// 땀이 나타나는 정도(0~1).
  final Animation<double> progress;

  /// 질감 사진(Textures 경로 → 그림).
  final Map<String, ui.Image> textures;

  /// 작품이 놓일 자리. 침대에서는 베개가 보이도록 이불 위쪽 아래로 내린다.
  static SketchViewport viewFor(
    Size size,
    Size frame,
    PreviewBackdrop backdrop,
  ) {
    final region = switch (backdrop) {
      PreviewBackdrop.bed => Rect.fromLTRB(
        0,
        size.height * 0.29,
        size.width,
        size.height * 0.93,
      ),
      PreviewBackdrop.desk => Offset.zero & size,
      PreviewBackdrop.table => Offset.zero & size,
    };
    final margin = switch (backdrop) {
      PreviewBackdrop.bed => size.shortestSide * 0.07,
      PreviewBackdrop.desk => size.shortestSide * 0.16,
      PreviewBackdrop.table => size.shortestSide * 0.13,
    };
    final view = SketchViewport.fit(region.size, frame, margin: margin);
    return SketchViewport(
      scale: view.scale,
      origin: view.origin + region.topLeft,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.clipRect(area);
    final view = viewFor(size, frame, backdrop);
    final work = view.origin & (frame * view.scale);
    switch (backdrop) {
      case PreviewBackdrop.desk:
        paintDesk(
          canvas,
          area,
          work,
          view.scale,
          felt: textures[Textures.felt],
        );
      case PreviewBackdrop.bed:
        paintBed(
          canvas,
          area,
          linen: textures[Textures.linen],
          felt: textures[Textures.felt],
        );
      case PreviewBackdrop.table:
        _table(canvas, area);
    }

    // 작품을 살짝 비스듬히 내려놓는다.
    canvas
      ..save()
      ..translate(work.center.dx, work.center.dy)
      ..rotate(-1.2 * pi / 180)
      ..translate(-work.center.dx, -work.center.dy);

    // 바닥에서 살짝 뜬 그림자.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        work.shift(const Offset(2, 9)),
        const Radius.circular(6),
      ),
      Paint()
        ..color = VintageColors.shadow.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    final muslin = textures[Textures.linen];
    for (final piece in pieces) {
      final path = view.facePath(piece.face);
      final fill = fills[piece.key];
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
        // 아직 천을 안 정한 조각은 무명천으로.
        canvas
          ..save()
          ..clipPath(path);
        paintTexturedColor(
          canvas,
          path.getBounds(),
          color: VintageColors.linenLight,
          texture: muslin,
          strength: 0.4,
        );
        canvas.restore();
      }
    }

    // 둘레는 살짝 도톰하게 말린 듯 안쪽 그늘.
    canvas.drawRect(
      work.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = VintageColors.ink.withValues(alpha: 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // 바느질을 정하지 않은 이음선도 꿰맨 자국은 있다.
    for (final edge in edges) {
      if (edge.kind == EdgeKind.seam && !choices.containsKey(edge.key)) {
        paintSeamCrease(canvas, edgePath(view, edge), faint: false);
      }
    }
    paintPatchStitches(
      canvas,
      view: view,
      edges: edges,
      choices: choices,
      faces: {for (final piece in pieces) piece.key: piece.face},
      progress: Curves.easeInOut.transform(progress.value.clamp(0, 1)),
    );
    canvas.restore();
  }

  void _table(Canvas canvas, Rect area) {
    final gingham = textures[Textures.fabrics.first];
    if (gingham == null) {
      canvas.drawRect(area, Paint()..color = VintageColors.linen);
      return;
    }
    const scale = 0.6;
    final matrix = Float64List(16)
      ..[0] = scale
      ..[5] = scale
      ..[10] = 1
      ..[15] = 1;
    canvas.drawRect(
      area,
      Paint()
        ..shader = ui.ImageShader(
          gingham,
          TileMode.mirror,
          TileMode.mirror,
          matrix,
        ),
    );
    // 바랜 식탁보처럼 살짝 밝게.
    canvas.drawRect(
      area,
      Paint()..color = VintageColors.linenLight.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(PreviewPainter old) => true;
}
