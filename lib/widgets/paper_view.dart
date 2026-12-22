import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../geometry/face_finder.dart';
import '../geometry/polygon.dart';
import '../services/texture_cache.dart';
import 'felt/fasteners.dart';
import '../app/theme/vintage_text.dart';
import 'felt/texture_paint.dart';

/// 종이 위의 cm 좌표와 화면 좌표를 서로 바꿔 준다.
class SketchViewport {
  const SketchViewport({required this.scale, required this.origin});

  /// [area] 가운데에 [frame](cm)이 꽉 차게 놓이도록 맞춘다.
  factory SketchViewport.fit(Size area, Size frame, {double margin = 36}) =>
      SketchViewport.fitBounds(
        area,
        Rectangle(0, 0, frame.width, frame.height),
        margin: margin,
      );

  /// [area] 가운데에 종이 위의 [bounds](cm)가 꽉 차게 놓이도록 맞춘다.
  factory SketchViewport.fitBounds(
    Size area,
    Rectangle<double> bounds, {
    double margin = 36,
  }) {
    final scale = min(
      max(area.width - margin * 2, 1) / bounds.width,
      max(area.height - margin * 2, 1) / bounds.height,
    );
    final middle = Offset(
      bounds.left + bounds.width / 2,
      bounds.top + bounds.height / 2,
    );
    return SketchViewport(
      scale: scale,
      origin: area.center(Offset.zero) - middle * scale,
    );
  }

  /// 1cm가 화면에서 차지하는 길이.
  final double scale;

  /// 바깥 틀 왼쪽 위의 화면 위치.
  final Offset origin;

  Offset toScreen(Point<double> p) => origin + Offset(p.x, p.y) * scale;

  Point<double> toPaper(Offset position) {
    final p = (position - origin) / scale;
    return Point(p.dx, p.dy);
  }

  Path polygonPath(Polygon polygon) =>
      Path()..addPolygon([for (final p in polygon.points) toScreen(p)], true);

  /// 구멍까지 뚫린 칸 모양.
  Path facePath(Face face) {
    final path = polygonPath(face.outline)..fillType = PathFillType.evenOdd;
    for (final hole in face.holes) {
      path.addPath(polygonPath(hole), Offset.zero);
    }
    return path;
  }
}

/// 조각 번호마다 돌아가며 쓰는 연한 색.
const pieceTints = [
  AppColors.pink,
  AppColors.mint,
  AppColors.butter,
  AppColors.sky,
  AppColors.peach,
  AppColors.lavender,
];

/// 종이 카드 그림자와 바탕.
/// 리넨 바탕 위에 테이프 두 조각으로 붙여 둔 밑그림 종이.
void paintPaperCard(Canvas canvas, Rect rect) {
  canvas.drawRect(
    rect.shift(const Offset(1, 5)),
    Paint()
      ..color = AppColors.pencil.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );
  canvas.save();
  canvas.clipRect(rect);
  // 종이결은 리넨 결을 아주 옅게 겹쳐 낸다(바탕에서 이미 읽어 둔 사진).
  paintTexturedColor(
    canvas,
    rect,
    color: AppColors.card,
    texture: cachedTexture(Textures.linen),
    scale: 0.45,
    shift: const Offset(200, 120),
    strength: 0.22,
  );
  canvas.restore();
  // 위쪽 두 귀퉁이를 비스듬히 붙인 테이프.
  final random = Random(3);
  final tape = (rect.shortestSide * 0.16).clamp(44.0, 80.0);
  paintMaskingTape(
    canvas,
    rect.topLeft + Offset(tape * 0.22, tape * 0.12),
    angle: -40 * pi / 180,
    random: random,
    width: tape,
    height: tape * 0.27,
  );
  paintMaskingTape(
    canvas,
    rect.topRight + Offset(-tape * 0.22, tape * 0.12),
    angle: 38 * pi / 180,
    random: random,
    width: tape,
    height: tape * 0.27,
  );
}

final pencilStroke = Paint()
  ..color = AppColors.pencil
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2.4
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

final frameStroke = Paint()
  ..color = AppColors.pencil
  ..style = PaintingStyle.stroke
  ..strokeWidth = 3.5
  ..strokeJoin = StrokeJoin.round;

/// 동그라미 안의 조각 번호.
void paintPieceNumber(
  Canvas canvas,
  Offset center,
  int number, {
  double radius = 13,
}) {
  canvas.drawCircle(center, radius, Paint()..color = AppColors.card);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..color = AppColors.pencil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );
  paintLabel(
    canvas,
    '$number',
    center,
    TextStyle(
      fontSize: radius * (number < 100 ? 1.05 : 0.8),
      fontWeight: FontWeight.w700,
      color: AppColors.pencil,
    ),
  );
}

/// [center]를 가운데로 글자를 적는다.
void paintLabel(Canvas canvas, String text, Offset center, TextStyle style) {
  final painter = TextPainter(
    // 종이 위 번호·크기도 화면 글씨와 같은 고운바탕으로.
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: VintageText.serif,
        fontFamilyFallback: ['serif'],
      ).merge(style),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, center - painter.size.center(Offset.zero));
  painter.dispose();
}

/// 점선. 시접 테두리와 닿지 않은 선에 쓴다.
void paintDashedPath(Canvas canvas, Path path, Paint paint, {double dash = 6}) {
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += dash * 2) {
      canvas.drawPath(metric.extractPath(d, d + dash), paint);
    }
  }
}
