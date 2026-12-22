import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/fabric.dart';
import '../models/placement.dart';
import 'paper_view.dart';

/// [area]를 천 무늬로 채운다. [scale]은 1cm의 화면 길이라서 무늬가 실제 크기로 보인다.
/// 무늬는 [anchor]에서 시작해 반복되므로 이웃한 칸과 어긋나지 않는다.
void paintFabric(
  Canvas canvas,
  Fabric fabric,
  Rect area, {
  required double scale,
  Offset anchor = Offset.zero,
}) {
  final base = Color(fabric.base), ink = Color(fabric.ink);
  canvas.drawRect(area, Paint()..color = base);
  // 사진 천은 그림이 준비되기 전까지 사진의 평균색으로 칠해 둔다.
  if (fabric.pattern == FabricPattern.solid ||
      fabric.pattern == FabricPattern.photo) {
    return;
  }

  final period = fabric.pattern.periodCm * scale;
  // 너무 작게 보이면 무늬 대신 섞인 색으로 칠한다.
  if (period < 4) {
    canvas.drawRect(area, Paint()..color = Color.lerp(base, ink, 0.3)!);
    return;
  }

  final firstColumn = ((area.left - anchor.dx) / period).floor() - 1;
  final lastColumn = ((area.right - anchor.dx) / period).ceil() + 1;
  final firstRow = ((area.top - anchor.dy) / period).floor() - 1;
  final lastRow = ((area.bottom - anchor.dy) / period).ceil() + 1;
  double x(int column) => anchor.dx + column * period;
  double y(int row) => anchor.dy + row * period;
  final paint = Paint()..color = ink;

  switch (fabric.pattern) {
    case FabricPattern.solid || FabricPattern.photo:
      break;
    case FabricPattern.dots:
      for (var row = firstRow; row <= lastRow; row++) {
        final shift = row.isOdd ? period / 2 : 0;
        for (var column = firstColumn; column <= lastColumn; column++) {
          canvas.drawCircle(
            Offset(x(column) + shift, y(row)),
            0.35 * scale,
            paint,
          );
        }
      }
    case FabricPattern.gingham:
      paint.color = ink.withValues(alpha: 0.45);
      for (var column = firstColumn; column <= lastColumn; column++) {
        canvas.drawRect(
          Rect.fromLTWH(x(column), area.top, period / 2, area.height),
          paint,
        );
      }
      for (var row = firstRow; row <= lastRow; row++) {
        canvas.drawRect(
          Rect.fromLTWH(area.left, y(row), area.width, period / 2),
          paint,
        );
      }
    case FabricPattern.stripes:
      for (var column = firstColumn; column <= lastColumn; column++) {
        canvas.drawRect(
          Rect.fromLTWH(x(column), area.top, 0.5 * scale, area.height),
          paint,
        );
      }
    case FabricPattern.flowers:
      final middle = Paint()..color = const Color(0xFFF2C66D);
      for (var row = firstRow; row <= lastRow; row++) {
        final shift = row.isOdd ? period / 2 : 0;
        for (var column = firstColumn; column <= lastColumn; column++) {
          final center = Offset(x(column) + shift, y(row));
          for (var petal = 0; petal < 5; petal++) {
            canvas.drawCircle(
              center + Offset.fromDirection(petal * 2 * pi / 5, 0.38 * scale),
              0.3 * scale,
              paint,
            );
          }
          canvas.drawCircle(center, 0.18 * scale, middle);
        }
      }
    case FabricPattern.crosses:
      paint
        ..strokeWidth = 0.14 * scale
        ..strokeCap = StrokeCap.round;
      final arm = 0.25 * scale;
      for (var row = firstRow; row <= lastRow; row++) {
        for (var column = firstColumn; column <= lastColumn; column++) {
          final c = Offset(x(column), y(row));
          canvas.drawLine(c - Offset(arm, 0), c + Offset(arm, 0), paint);
          canvas.drawLine(c - Offset(0, arm), c + Offset(0, arm), paint);
        }
      }
    case FabricPattern.diagonal:
      paint.strokeWidth = 0.22 * scale;
      final start = ((area.left + area.top - anchor.dx - anchor.dy) / period)
          .floor();
      final end = ((area.right + area.bottom - anchor.dx - anchor.dy) / period)
          .ceil();
      for (var k = start; k <= end; k++) {
        final sum = anchor.dx + anchor.dy + k * period;
        canvas.drawLine(
          Offset(sum - area.top, area.top),
          Offset(sum - area.bottom, area.bottom),
          paint,
        );
      }
    case FabricPattern.linen:
      paint
        ..color = ink.withValues(alpha: 0.5)
        ..strokeWidth = max(1, 0.06 * scale);
      for (var column = firstColumn; column <= lastColumn; column++) {
        canvas.drawLine(
          Offset(x(column), area.top),
          Offset(x(column), area.bottom),
          paint,
        );
      }
      for (var row = firstRow; row <= lastRow; row++) {
        canvas.drawLine(
          Offset(area.left, y(row)),
          Offset(area.right, y(row)),
          paint,
        );
      }
  }
}

/// [clip] 모양 안에 [placement]대로 천을 놓는다. [image]는 사진 천의 그림.
void paintPlacedFabric(
  Canvas canvas, {
  required Path clip,
  required SketchViewport view,
  required Fabric fabric,
  required Placement placement,
  ui.Image? image,
}) {
  final bounds = clip.getBounds();
  final center = view.toScreen(placement.offset);
  final radius =
      [
        bounds.topLeft,
        bounds.topRight,
        bounds.bottomLeft,
        bounds.bottomRight,
      ].map((corner) => (corner - center).distance).reduce(max) +
      2;
  final pixelsPerCm = view.scale * placement.scale;

  canvas.save();
  canvas.clipPath(clip);
  canvas.translate(center.dx, center.dy);
  canvas.rotate(placement.rotation);
  final area = Rect.fromCircle(center: Offset.zero, radius: radius);
  final widthCm = fabric.photoWidthCm;
  if (image != null && widthCm != null) {
    // 사진 한가운데가 [placement.offset]에 오고, 사진 가로가 실제 [widthCm]가 되게 한다.
    final k = widthCm / image.width * pixelsPerCm;
    final matrix = Matrix4.diagonal3Values(k, k, 1)
      ..translate(-image.width / 2, -image.height / 2);
    canvas.drawRect(
      area,
      Paint()
        ..shader = ui.ImageShader(
          image,
          TileMode.repeated,
          TileMode.repeated,
          matrix.storage,
          filterQuality: FilterQuality.medium,
        ),
    );
  } else {
    paintFabric(canvas, fabric, area, scale: pixelsPerCm);
  }
  canvas.restore();
}

/// 천 서랍의 작은 견본.
class FabricSwatch extends StatelessWidget {
  const FabricSwatch({super.key, required this.fabric, this.size = 64});

  final Fabric fabric;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = fabric.photo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: photo != null
          ? Image.memory(
              photo,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => ColoredBox(color: Color(fabric.base)),
            )
          : CustomPaint(
              size: Size.square(size),
              painter: _SwatchPainter(fabric),
            ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.fabric);

  final Fabric fabric;

  @override
  void paint(Canvas canvas, Size size) =>
      paintFabric(canvas, fabric, Offset.zero & size, scale: size.width / 5);

  @override
  bool shouldRepaint(_SwatchPainter oldDelegate) =>
      oldDelegate.fabric != fabric;
}
