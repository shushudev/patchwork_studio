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
import '../../widgets/felt/thread_stitch.dart';
import '../../widgets/paper_view.dart';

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

  /// 작품이 놓일 자리(완성 그림 안에서). 테스트와 저장에 쓴다.
  static SketchViewport viewFor(Size size, Size frame) =>
      SketchViewport.fit(size, frame, margin: size.shortestSide * 0.13);

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.clipRect(area);
    switch (backdrop) {
      case PreviewBackdrop.desk:
        _desk(canvas, area);
      case PreviewBackdrop.bed:
        _bed(canvas, area);
      case PreviewBackdrop.table:
        _table(canvas, area);
    }

    final view = viewFor(size, frame);
    final work = view.origin & (frame * view.scale);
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

  void _desk(Canvas canvas, Rect area) {
    paintTexturedColor(
      canvas,
      area,
      color: const Color(0xFFB99A74),
      texture: textures[Textures.felt],
      scale: 1.3,
      strength: 0.55,
    );
    // 나뭇결.
    final random = Random(11);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF6B4E33).withValues(alpha: 0.12);
    for (
      var y = area.top + 8.0;
      y < area.bottom;
      y += 14 + random.nextDouble() * 22
    ) {
      final path = Path()..moveTo(area.left, y);
      for (var x = area.left; x <= area.right; x += 40) {
        path.lineTo(x, y + sin(x / 90 + y) * 3);
      }
      canvas.drawPath(path, grain);
    }
    // 오른쪽 위에 놓인 실패에서 실이 풀려 나온다.
    final spool = Offset(area.right - 70, area.top + 70);
    paintThreadPath(
      canvas,
      Path()
        ..moveTo(spool.dx - 14, spool.dy + 6)
        ..cubicTo(
          spool.dx - 90,
          spool.dy + 40,
          spool.dx - 40,
          spool.dy + 110,
          spool.dx - 150,
          spool.dy + 130,
        ),
      color: const Color(0xFFB8716C),
      width: 2.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: spool + const Offset(3, 6),
          width: 46,
          height: 60,
        ),
        const Radius.circular(6),
      ),
      Paint()
        ..color = VintageColors.shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: spool, width: 30, height: 44),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFB8716C),
    );
    for (final dy in [-24.0, 24.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: spool + Offset(0, dy), width: 44, height: 9),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFD9BE96),
      );
    }
  }

  void _bed(Canvas canvas, Rect area) {
    paintTexturedColor(
      canvas,
      area,
      color: Color.lerp(
        VintageColors.dustyRose,
        VintageColors.linenLight,
        0.55,
      )!,
      texture: textures[Textures.linen],
      scale: 0.9,
      strength: 0.7,
    );
    // 이불에 진 주름 그늘.
    for (final (from, to) in [
      (Offset(area.width * 0.05, area.height), Offset(area.width * 0.45, 0)),
      (
        Offset(area.width * 0.7, area.height),
        Offset(area.width, area.height * 0.3),
      ),
    ]) {
      canvas.drawLine(
        from,
        to,
        Paint()
          ..strokeWidth = 40
          ..color = VintageColors.ink.withValues(alpha: 0.05)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
    // 왼쪽 위 베개 모서리.
    final pillow = RRect.fromRectAndRadius(
      Rect.fromLTWH(area.left - 60, area.top - 50, area.width * 0.32, 130),
      const Radius.circular(40),
    );
    canvas.drawRRect(
      pillow.shift(const Offset(0, 8)),
      Paint()
        ..color = VintageColors.shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(pillow, Paint()..color = VintageColors.linenLight);
    paintRunningStitch(
      canvas,
      Path()..addRRect(pillow.deflate(12)),
      color: Color.lerp(VintageColors.dustyRose, VintageColors.ink, 0.2)!,
      seed: 4,
      width: 2.2,
    );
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
