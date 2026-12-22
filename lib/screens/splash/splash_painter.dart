import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../services/texture_cache.dart';
import '../../widgets/felt/texture_paint.dart';
import '../../widgets/felt/thread_stitch.dart';

/// 시작 화면의 순서(0~1). 조각이 놓이고 → 이음새가 꿰매지고 → 이름표가 붙는다.
abstract final class SplashTimeline {
  static const piecesEnd = 0.42;
  static const stitchStart = 0.38;
  static const stitchEnd = 0.8;
  static const labelStart = 0.6;
  static const labelEnd = 0.78;
  static const lettersStart = 0.7;
  static const lettersEnd = 0.96;

  static double part(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);
}

/// 패치워크 한 장의 조각(블록 안에서 0~1 비율).
typedef _Patch = ({Rect rect, Color color, String? photo});

final List<_Patch> _patches = [
  (
    rect: const Rect.fromLTRB(0, 0, 0.34, 0.55),
    color: _soft(VintageColors.dustyRose),
    photo: null,
  ),
  (
    rect: const Rect.fromLTRB(0.34, 0, 0.72, 0.38),
    color: VintageColors.linenLight,
    photo: 'assets/textures/app/fabric_pink_plaid.jpg',
  ),
  (
    rect: const Rect.fromLTRB(0.72, 0, 1, 0.6),
    color: _soft(VintageColors.sage),
    photo: null,
  ),
  (
    rect: const Rect.fromLTRB(0, 0.55, 0.34, 1),
    color: _soft(VintageColors.fadedDenim),
    photo: null,
  ),
  (
    rect: const Rect.fromLTRB(0.34, 0.38, 0.72, 1),
    color: _soft(VintageColors.mustard),
    photo: null,
  ),
  (
    rect: const Rect.fromLTRB(0.72, 0.6, 1, 1),
    color: _soft(VintageColors.rust),
    photo: null,
  ),
];

/// 원색이 되지 않도록 리넨색과 섞어 밝힌다.
Color _soft(Color color) => Color.lerp(color, VintageColors.linen, 0.22)!;

/// 시작 화면에 쓰는 질감 사진.
final splashTextures = [
  Textures.felt,
  for (final patch in _patches)
    if (patch.photo case final photo?) photo,
];

/// 블록 크기: 화면에 맞춰 가로세로 비율을 지킨다.
Rect splashBlock(Size size) {
  final width = min(size.width * 0.62, min(760.0, size.height * 1.15));
  final height = width * 0.58;
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height * 0.47),
    width: width,
    height: height,
  );
}

/// 블록 위에 붙는 크림색 이름표 자리.
Rect splashLabel(Rect block) => Rect.fromCenter(
  center: block.center,
  width: block.width * 0.62,
  height: block.height * 0.42,
);

class SplashPainter extends CustomPainter {
  SplashPainter({required this.progress, required this.textures})
    : super(repaint: progress);

  final Animation<double> progress;
  final Map<String, ui.Image> textures;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final block = splashBlock(size);
    final felt = textures[Textures.felt];

    // 1. 조각이 하나씩 톡 놓인다.
    for (final (i, patch) in _patches.indexed) {
      final start = i * 0.055;
      final p = SplashTimeline.part(t, start, start + 0.16);
      if (p <= 0) continue;
      final r = patch.rect;
      final rect = Rect.fromLTRB(
        block.left + r.left * block.width,
        block.top + r.top * block.height,
        block.left + r.right * block.width,
        block.top + r.bottom * block.height,
      ).inflate(1.5); // 옆 조각과 살짝 겹쳐 이음새에 그늘이 진다.
      final bounce = Curves.easeOutBack.transform(p);
      canvas
        ..save()
        ..translate(rect.center.dx, rect.center.dy - (1 - bounce) * 18)
        ..scale(1.06 - 0.06 * bounce)
        ..translate(-rect.center.dx, -rect.center.dy);
      _patch(canvas, rect, patch, i, felt, opacity: min(1, p * 2.5));
      canvas.restore();
    }

    // 2. 이음새와 둘레를 바늘이 지나가듯 꿰맨다.
    final stitch = SplashTimeline.part(
      t,
      SplashTimeline.stitchStart,
      SplashTimeline.stitchEnd,
    );
    if (stitch > 0) _stitches(canvas, block, stitch);

    // 3. 포인트 단추 하나.
    final button = SplashTimeline.part(t, 0.74, 0.84);
    if (button > 0) {
      _button(
        canvas,
        Offset(block.left + block.width * 0.9, block.top + block.height * 0.14),
        Curves.easeOutBack.transform(button),
      );
    }

    // 4. 이름표.
    final label = SplashTimeline.part(
      t,
      SplashTimeline.labelStart,
      SplashTimeline.labelEnd,
    );
    if (label > 0) _label(canvas, splashLabel(block), label, felt);
  }

  void _patch(
    Canvas canvas,
    Rect rect,
    _Patch patch,
    int seed,
    ui.Image? felt, {
    required double opacity,
  }) {
    final outline = _scissorCut(rect, seed);
    canvas.drawPath(
      outline.shift(const Offset(1.5, 3)),
      Paint()
        ..color = VintageColors.ink.withValues(alpha: 0.22 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas
      ..save()
      ..clipPath(outline)
      ..saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    final photo = patch.photo == null ? null : textures[patch.photo];
    if (photo != null) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ImageShader(
            photo,
            TileMode.repeated,
            TileMode.repeated,
            Float64List.fromList([
              0.5, 0, 0, 0, //
              0, 0.5, 0, 0, //
              0, 0, 1, 0, //
              0, 0, 0, 1, //
            ]),
          ),
      );
      // 사진 천은 리넨빛을 살짝 얹어 부직포들과 톤을 맞춘다.
      canvas.drawRect(
        rect,
        Paint()..color = VintageColors.linen.withValues(alpha: 0.3),
      );
    } else {
      paintTexturedColor(
        canvas,
        rect,
        color: patch.color,
        texture: felt,
        shift: Offset(seed * 137.0, seed * 59.0),
      );
    }
    canvas
      ..restore()
      ..restore();
  }

  /// 가위로 자른 듯 살짝 울퉁불퉁한 네모.
  Path _scissorCut(Rect rect, int seed) {
    final random = Random(seed * 31 + 7);
    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
    ];
    final path = Path();
    for (var c = 0; c < 4; c++) {
      final a = corners[c], b = corners[(c + 1) % 4];
      final steps = max(2, ((b - a).distance / 22).round());
      for (var s = 0; s < steps; s++) {
        final p = Offset.lerp(a, b, s / steps)!;
        final jitter = Offset(
          (random.nextDouble() - 0.5) * 1.8,
          (random.nextDouble() - 0.5) * 1.8,
        );
        if (c == 0 && s == 0) {
          path.moveTo(p.dx + jitter.dx, p.dy + jitter.dy);
        } else {
          path.lineTo(p.dx + jitter.dx, p.dy + jitter.dy);
        }
      }
    }
    return path..close();
  }

  void _stitches(Canvas canvas, Rect block, double progress) {
    Offset at(double x, double y) =>
        Offset(block.left + x * block.width, block.top + y * block.height);
    Path line(Offset a, Offset b) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy);
    final seams = [
      line(at(0.34, 0), at(0.34, 1)),
      line(at(0.72, 0), at(0.72, 1)),
      line(at(0, 0.55), at(0.34, 0.55)),
      line(at(0.34, 0.38), at(0.72, 0.38)),
      line(at(0.72, 0.6), at(1, 0.6)),
    ];
    final border = Path()..addRect(block.deflate(9));
    final paths = [...seams, border];

    final lengths = [
      for (final path in paths)
        path.computeMetrics().fold(0.0, (sum, m) => sum + m.length),
    ];
    var left = lengths.fold(0.0, (a, b) => a + b) * progress;
    for (final (i, path) in paths.indexed) {
      if (left <= 0) break;
      final shown = min(left, lengths[i]);
      left -= shown;
      final part = Path();
      var remaining = shown;
      for (final metric in path.computeMetrics()) {
        if (remaining <= 0) break;
        final take = min(remaining, metric.length);
        part.addPath(metric.extractPath(0, take), Offset.zero);
        remaining -= take;
      }
      paintRunningStitch(
        canvas,
        part,
        color: const Color(0xFFF3E6CF),
        seed: 40 + i,
        stitch: 10,
        gap: 7,
        width: 3,
      );
    }
  }

  void _button(Canvas canvas, Offset center, double grow) {
    final r = 13.0 * grow;
    canvas.drawCircle(
      center + const Offset(1.5, 3),
      r,
      Paint()
        ..color = VintageColors.ink.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          center - Offset(r * 0.3, r * 0.3),
          r,
          [
            Color.lerp(VintageColors.mustard, Colors.white, 0.35)!,
            VintageColors.mustard,
            Color.lerp(VintageColors.mustard, VintageColors.ink, 0.3)!,
          ],
          [0, 0.6, 1],
        ),
    );
    canvas.drawCircle(
      center,
      r * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = VintageColors.ink.withValues(alpha: 0.25),
    );
    final hole = r * 0.26;
    final holes = [
      center + Offset(-hole, -hole),
      center + Offset(hole, -hole),
      center + Offset(hole, hole),
      center + Offset(-hole, hole),
    ];
    // 실이 X자로 단추를 붙잡는다.
    if (grow >= 1) {
      paintThread(canvas, holes[0], holes[2], color: VintageColors.ink);
      paintThread(canvas, holes[1], holes[3], color: VintageColors.ink);
    }
    for (final h in holes) {
      canvas.drawCircle(
        h,
        r * 0.1,
        Paint()..color = VintageColors.ink.withValues(alpha: 0.55),
      );
    }
  }

  void _label(Canvas canvas, Rect rect, double progress, ui.Image? felt) {
    final bounce = Curves.easeOutBack.transform(progress);
    canvas
      ..save()
      ..translate(rect.center.dx, rect.center.dy)
      ..rotate(-1.5 * pi / 180)
      ..scale(0.9 + 0.1 * bounce)
      ..translate(-rect.center.dx, -rect.center.dy);
    final outline = _scissorCut(rect, 99);
    final opacity = min(1.0, progress * 2);
    canvas.drawPath(
      outline.shift(const Offset(2, 5)),
      Paint()
        ..color = VintageColors.ink.withValues(alpha: 0.3 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas
      ..save()
      ..clipPath(outline)
      ..saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    paintTexturedColor(
      canvas,
      rect,
      color: const Color(0xFFF8F0E2),
      texture: felt,
      strength: 0.55,
    );
    canvas
      ..restore()
      ..restore();
    if (progress >= 1) {
      paintRunningStitch(
        canvas,
        Path()..addRRect(
          RRect.fromRectAndRadius(rect.deflate(10), const Radius.circular(6)),
        ),
        color: VintageColors.dustyRose,
        seed: 77,
        stitch: 9,
        gap: 6,
        width: 2.6,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SplashPainter oldDelegate) =>
      oldDelegate.textures.length != textures.length;
}
