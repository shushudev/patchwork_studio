import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme/vintage_colors.dart';
import '../data/stitch_catalog.dart';
import '../geometry/edge_finder.dart';
import '../geometry/face_finder.dart';
import '../models/stitch_choice.dart';
import '../widgets/paper_view.dart';
import 'stitch_painter.dart';

/// 어느 쪽에서 본 모습인지. 이음 방식의 땀은 안쪽에서만 보인다.
enum StitchView { outside, inside }

/// 화면에서 땀 간격이 이보다 좁으면 안 보여서, 작품이 커도 이만큼은 키워 그린다.
const minStitchSpacingPx = 10.0;

/// 1mm를 화면 몇 px로 그릴지. [scale]은 1cm당 px.
double stitchPxPerMm(double scale, double spacingMm) =>
    max(scale / 10, minStitchSpacingPx / spacingMm);

/// 다시 그려도 같은 땀이 나오도록, 변 이름표로 만든 고정 시드(FNV-1a).
int stitchSeed(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// 블랭킷 빗살처럼 한쪽으로 꽂히는 바느질이 [face] 안쪽을 향하려면
/// [paintStitch]의 side를 +1, -1 중 무엇으로 줘야 하는지.
double insideSide(PatchEdge edge, Face face) {
  final points = edge.points;
  // 가장 긴 토막의 가운데에서 왼쪽(+1 방향)으로 조금 나가 본다.
  var best = 0, bestLength = -1.0;
  final count = edge.closed ? points.length : points.length - 1;
  for (var i = 0; i < count; i++) {
    final l = points[i].distanceTo(points[(i + 1) % points.length]);
    if (l > bestLength) {
      best = i;
      bestLength = l;
    }
  }
  final a = points[best], b = points[(best + 1) % points.length];
  if (bestLength <= 0) return 1;
  final d = (b - a) * (1 / bestLength);
  final step = min(0.05, bestLength / 4);
  final probe = Point(
    (a.x + b.x) / 2 - d.y * step,
    (a.y + b.y) / 2 + d.x * step,
  );
  return face.contains(probe) ? 1 : -1;
}

/// 정한 바느질을 변마다 그린다. 바느질 화면과 완성 미리보기가 함께 쓴다.
///
/// [faces]는 조각 key → 조각 모양(테두리 바느질의 안쪽을 알아내는 데 쓴다).
void paintPatchStitches(
  Canvas canvas, {
  required SketchViewport view,
  required List<PatchEdge> edges,
  required Map<String, StitchChoice> choices,
  required Map<String, Face> faces,
  StitchView side = StitchView.outside,
  double progress = 1,
  bool showHidden = false,
}) {
  if (progress <= 0) return;
  for (final edge in edges) {
    final choice = choices[edge.key];
    if (choice == null) continue;
    var path = edgePath(view, edge);
    // 완성 화면에서 바늘이 지나가듯 땀이 차례로 나타난다.
    if (progress < 1) path = _partOf(path, progress);
    final style = choice.style;
    final hidden =
        side == StitchView.outside && style.info.group == StitchGroup.seam;
    if (hidden) {
      paintSeamCrease(canvas, path, faint: style == StitchStyle.ladder);
      if (!showHidden) continue;
      // 바느질을 고르는 화면에서는 숨은 땀도 흐리게 비쳐 보여 준다.
      canvas.saveLayer(null, Paint()..color = const Color(0xA6000000));
      paintStitch(
        canvas,
        path,
        style,
        color: Color(choice.threadColor),
        pxPerMm: stitchPxPerMm(view.scale, choice.spacingMm),
        spacingMm: choice.spacingMm,
        threadWidthMm: max(style.info.threadWidthMm, 0.6),
        seed: stitchSeed(edge.key),
      );
      canvas.restore();
      continue;
    }
    final face = faces[edge.pieceKeys.first];
    // 안쪽에서 보면 겉 장식은 바늘이 드나든 작은 땀만 보인다.
    final back =
        side == StitchView.inside && style.info.group == StitchGroup.decorative;
    paintStitch(
      canvas,
      path,
      back ? StitchStyle.handPiecing : style,
      // 이음 실은 아주 가늘어서(0.3~0.4mm) 화면에서는 조금 도톰하게 그린다.
      threadWidthMm: back
          ? style.info.threadWidthMm
          : max(style.info.threadWidthMm, 0.6),
      color: Color(choice.threadColor),
      pxPerMm: stitchPxPerMm(view.scale, choice.spacingMm),
      spacingMm: choice.spacingMm,
      seed: stitchSeed(edge.key),
      side: face == null ? 1 : insideSide(edge, face),
    );
  }
}

Path _partOf(Path path, double progress) {
  final part = Path();
  for (final metric in path.computeMetrics()) {
    part.addPath(metric.extractPath(0, metric.length * progress), Offset.zero);
  }
  return part;
}

/// 변을 따라 화면 좌표로 이은 선.
Path edgePath(SketchViewport view, PatchEdge edge) {
  final path = Path();
  for (var i = 0; i < edge.points.length; i++) {
    final p = view.toScreen(edge.points[i]);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  if (edge.closed) path.close();
  return path;
}

/// 겉에서 본 이음선: 땀은 숨고, 두 천이 맞물려 살짝 눌린 자국만 보인다.
void paintSeamCrease(Canvas canvas, Path path, {required bool faint}) {
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
      ..color = VintageColors.ink.withValues(alpha: faint ? 0.12 : 0.28),
  );
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = VintageColors.ink.withValues(alpha: faint ? 0.2 : 0.45),
  );
}
