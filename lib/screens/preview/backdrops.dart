import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../widgets/felt/thread_stitch.dart';

/// 회색 질감 사진을 이미 칠한 바탕 위에 겹쳐 결만 남긴다.
void overlayTexture(
  Canvas canvas,
  Rect area,
  ui.Image? texture, {
  double scale = 0.8,
  double strength = 0.5,
}) {
  if (texture == null) return;
  canvas.drawRect(
    area,
    Paint()
      ..shader = ui.ImageShader(
        texture,
        TileMode.mirror,
        TileMode.mirror,
        Float64List.fromList([
          scale, 0, 0, 0, //
          0, scale, 0, 0, //
          0, 0, 1, 0, //
          0, 0, 0, 1, //
        ]),
        filterQuality: FilterQuality.medium,
      )
      ..blendMode = BlendMode.overlay
      ..color = Color.fromRGBO(255, 255, 255, strength),
  );
}

/// 창 쪽(왼쪽 위)에서 들어오는 빛과 반대쪽의 옅은 그늘.
void _windowLight(Canvas canvas, Rect area) {
  canvas.drawRect(
    area,
    Paint()
      ..shader = ui.Gradient.linear(
        area.topLeft,
        area.bottomRight,
        [
          const Color(0x26FFF8EA),
          const Color(0x00FFF8EA),
          const Color(0x1F3B2F2A),
        ],
        [0, 0.55, 1],
      ),
  );
}

Paint _softShadow([double blur = 8, double alpha = 0.3]) => Paint()
  ..color = VintageColors.ink.withValues(alpha: alpha)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

// ───────────────────────────── 나무 ─────────────────────────────

/// 결과 옹이, 판자 이음새가 있는 나무 바닥(또는 책상 상판).
void paintWood(
  Canvas canvas,
  Rect area, {
  required int seed,
  required double plankHeight,
  Color light = const Color(0xFFB68C60),
  Color dark = const Color(0xFF94683F),
  ui.Image? texture,
}) {
  final random = Random(seed);
  canvas
    ..save()
    ..clipRect(area);
  var y = area.top - random.nextDouble() * plankHeight * 0.6;
  while (y < area.bottom) {
    final plank = Rect.fromLTRB(area.left, y, area.right, y + plankHeight);
    // 판자 끝 이음매: 한 판자를 둘로 나눠 결과 색을 따로 준다.
    final joint = area.left + area.width * (0.15 + random.nextDouble() * 0.7);
    for (final part in [
      Rect.fromLTRB(plank.left, plank.top, joint, plank.bottom),
      Rect.fromLTRB(joint, plank.top, plank.right, plank.bottom),
    ]) {
      canvas
        ..save()
        ..clipRect(part);
      canvas.drawRect(
        part,
        Paint()..color = Color.lerp(light, dark, random.nextDouble() * 0.8)!,
      );
      _grain(canvas, part, random, dark);
      canvas.restore();
    }
    // 이음매의 가는 틈과 바로 옆 밝은 모서리.
    final seam = Paint()
      ..color = const Color(0xFF4A3424).withValues(alpha: 0.55)
      ..strokeWidth = 1.6;
    final edge = Paint()
      ..color = const Color(0xFFF3E2C4).withValues(alpha: 0.22)
      ..strokeWidth = 1;
    canvas
      ..drawLine(Offset(joint, plank.top), Offset(joint, plank.bottom), seam)
      ..drawLine(
        Offset(joint + 1.5, plank.top),
        Offset(joint + 1.5, plank.bottom),
        edge,
      )
      ..drawLine(plank.bottomLeft, plank.bottomRight, seam)
      ..drawLine(
        plank.bottomLeft + const Offset(0, 1.6),
        plank.bottomRight + const Offset(0, 1.6),
        edge,
      );
    y += plankHeight;
  }
  // 부직포 결은 아주 옅게: 진하면 가죽처럼 보인다.
  overlayTexture(canvas, area, texture, scale: 1.4, strength: 0.14);
  canvas.restore();
}

void _grain(Canvas canvas, Rect part, Random random, Color dark) {
  final ink = Color.lerp(dark, VintageColors.ink, 0.5)!;
  // 길게 흐르는 결.
  for (
    var y = part.top + 2;
    y < part.bottom;
    y += 2.5 + random.nextDouble() * 4
  ) {
    final phase = random.nextDouble() * 2 * pi;
    final frequency = 0.004 + random.nextDouble() * 0.01;
    final amplitude = 0.8 + random.nextDouble() * 2.6;
    final path = Path()..moveTo(part.left, y);
    for (var x = part.left; x <= part.right + 8; x += 8) {
      path.lineTo(
        x,
        y +
            sin(x * frequency + phase) * amplitude +
            sin(x * frequency * 3.1 + phase * 2) * amplitude * 0.3,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5 + random.nextDouble() * 1.3
        ..color = ink.withValues(alpha: 0.07 + random.nextDouble() * 0.17),
    );
  }
  // 산 모양 무늬(널결) 하나.
  if (random.nextDouble() < 0.7) {
    final center = Offset(
      part.left + part.width * (0.2 + random.nextDouble() * 0.6),
      part.center.dy + (random.nextDouble() - 0.5) * part.height * 0.3,
    );
    for (var k = 1; k <= 6; k++) {
      final w = 30.0 + k * 22 + random.nextDouble() * 10;
      final h = 4.0 + k * 3.2;
      canvas.drawArc(
        Rect.fromCenter(center: center, width: w * 2, height: h * 2),
        pi * 1.05,
        pi * 0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ink.withValues(alpha: 0.2 - k * 0.022),
      );
    }
  }
  // 옹이.
  if (random.nextDouble() < 0.3) {
    final knot = Offset(
      part.left + part.width * random.nextDouble(),
      part.top + part.height * (0.3 + random.nextDouble() * 0.4),
    );
    final r = 4.0 + random.nextDouble() * 4;
    canvas.drawOval(
      Rect.fromCenter(center: knot, width: r * 2.6, height: r * 1.6),
      Paint()..color = ink.withValues(alpha: 0.35),
    );
    for (var k = 1; k <= 3; k++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: knot,
          width: r * 2.6 + k * 9,
          height: r * 1.6 + k * 5,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = ink.withValues(alpha: 0.16 - k * 0.04),
      );
    }
  }
}

// ───────────────────────────── 책상 ─────────────────────────────

/// 나무 책상 위 초록 재단 매트, 연필·실패·시침핀·줄자.
/// [work]는 작품이 놓일 자리, [scale]은 1cm당 px(매트 눈금과 줄자에 쓴다).
void paintDesk(
  Canvas canvas,
  Rect area,
  Rect work,
  double scale, {
  ui.Image? felt,
}) {
  paintWood(
    canvas,
    area,
    seed: 21,
    plankHeight: max(80, area.height / 5.5),
    texture: felt,
  );
  _windowLight(canvas, area);

  // 재단 매트: 작품보다 조금 크게, 작품과는 다른 각도로.
  final mat = work.inflate(max(26, scale * 2.2));
  canvas
    ..save()
    ..translate(mat.center.dx, mat.center.dy)
    ..rotate(1.4 * pi / 180)
    ..translate(-mat.center.dx, -mat.center.dy);
  _cuttingMat(canvas, mat, scale, felt);
  canvas.restore();

  final random = Random(5);
  // 시침핀 몇 개: 매트 왼쪽 위 모서리 근처.
  for (final (i, color) in [
    VintageColors.mustard,
    VintageColors.dustyRose,
    VintageColors.fadedDenim,
    VintageColors.sage,
  ].indexed) {
    final head = Offset(
      mat.left - 18 + random.nextDouble() * 50,
      mat.top - 30 + i * 13 + random.nextDouble() * 8,
    );
    _pin(canvas, head, -0.4 + random.nextDouble() * 0.9, color);
  }

  // 연필: 매트 왼쪽 아래 모서리에 비스듬히 걸친다.
  _pencil(
    canvas,
    Offset(mat.left - 46, mat.bottom - 6),
    -0.62,
    min(190, area.width * 0.26),
  );

  // 실패: 오른쪽 위, 실이 풀려 매트 위로 늘어진다.
  final spool = Offset(mat.right + 6, mat.top - 8);
  paintThreadPath(
    canvas,
    Path()
      ..moveTo(spool.dx - 10, spool.dy + 10)
      ..cubicTo(
        spool.dx - 60,
        spool.dy + 70,
        spool.dx + 20,
        spool.dy + 120,
        spool.dx - 40,
        spool.dy + 190,
      ),
    color: const Color(0xFFB8716C),
    width: 2,
  );
  _spool(canvas, spool, -0.5, const Color(0xFFB8716C));

  // 줄자: 매트 오른쪽 아래로 길게.
  _tapeMeasure(
    canvas,
    Offset(mat.right + 30, mat.bottom - 10),
    -pi / 2 - 0.08,
    min(area.height * 0.55, 420),
    scale,
  );
}

void _cuttingMat(Canvas canvas, Rect mat, double scale, ui.Image? felt) {
  final rrect = RRect.fromRectAndRadius(mat, const Radius.circular(8));
  canvas.drawRRect(rrect.shift(const Offset(3, 7)), _softShadow(9, 0.35));
  canvas
    ..save()
    ..clipRRect(rrect)
    ..drawRect(mat, Paint()..color = const Color(0xFF5E7A62));
  overlayTexture(canvas, mat, felt, scale: 1, strength: 0.3);

  // 눈금 간격: 1cm가 너무 촘촘하면 2cm, 5cm로.
  var step = 1.0;
  for (final candidate in [1.0, 2.0, 5.0, 10.0]) {
    step = candidate;
    if (candidate * scale >= 14) break;
  }
  final spacing = step * scale;
  final inner = mat.deflate(16);
  final thin = Paint()
    ..strokeWidth = 0.8
    ..color = const Color(0xFFEDE6C9).withValues(alpha: 0.28);
  final bold = Paint()
    ..strokeWidth = 1.3
    ..color = const Color(0xFFEDE6C9).withValues(alpha: 0.5);
  var i = 0;
  for (var x = inner.left; x <= inner.right + 0.1; x += spacing, i++) {
    canvas.drawLine(
      Offset(x, inner.top),
      Offset(x, inner.bottom),
      i % 5 == 0 ? bold : thin,
    );
    // 가장자리 눈금.
    canvas.drawLine(
      Offset(x, mat.top + 4),
      Offset(x, mat.top + (i % 5 == 0 ? 13 : 9)),
      bold,
    );
  }
  i = 0;
  for (var y = inner.top; y <= inner.bottom + 0.1; y += spacing, i++) {
    canvas.drawLine(
      Offset(inner.left, y),
      Offset(inner.right, y),
      i % 5 == 0 ? bold : thin,
    );
    canvas.drawLine(
      Offset(mat.left + 4, y),
      Offset(mat.left + (i % 5 == 0 ? 13 : 9), y),
      bold,
    );
  }
  // 45° 사선.
  final diagonal = Paint()
    ..strokeWidth = 0.9
    ..color = const Color(0xFFEDE6C9).withValues(alpha: 0.22);
  canvas.drawLine(inner.topLeft, inner.bottomRight, diagonal);
  canvas.drawLine(inner.bottomLeft, inner.topRight, diagonal);
  canvas.restore();
  // 매트 두께: 위쪽 가장자리의 밝은 선.
  canvas.drawRRect(
    rrect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF3F5544),
  );
}

void _pin(Canvas canvas, Offset head, double angle, Color color) {
  final dir = Offset(cos(angle), sin(angle));
  final tip = head + dir * 34;
  canvas.drawLine(
    head + const Offset(2, 3),
    tip + const Offset(2, 3),
    Paint()
      ..strokeWidth = 1.6
      ..color = VintageColors.ink.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
  );
  canvas.drawLine(
    head,
    tip,
    Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB9B1A3),
  );
  canvas.drawCircle(head + const Offset(1.5, 2.5), 5, _softShadow(2, 0.35));
  canvas.drawCircle(
    head,
    5,
    Paint()
      ..shader = ui.Gradient.radial(
        head - const Offset(1.5, 1.5),
        6,
        [
          Color.lerp(color, Colors.white, 0.45)!,
          color,
          Color.lerp(color, VintageColors.ink, 0.35)!,
        ],
        [0, 0.5, 1],
      ),
  );
}

void _pencil(Canvas canvas, Offset start, double angle, double length) {
  canvas
    ..save()
    ..translate(start.dx, start.dy)
    ..rotate(angle);
  const h = 11.0;
  // 그림자.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(4, -h / 2 + 6, length, h),
      const Radius.circular(3),
    ),
    _softShadow(4, 0.3),
  );
  const eraser = 14.0, ferrule = 12.0, cone = 22.0;
  final body = length - eraser - ferrule - cone;
  // 지우개.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, -h / 2, eraser + 3, h),
      const Radius.circular(3),
    ),
    Paint()..color = VintageColors.dustyRose,
  );
  // 쇠테.
  final ring = Rect.fromLTWH(eraser, -h / 2 - 0.5, ferrule, h + 1);
  canvas.drawRect(
    ring,
    Paint()
      ..shader = ui.Gradient.linear(
        ring.topCenter,
        ring.bottomCenter,
        [
          const Color(0xFFE2CB8E),
          const Color(0xFFB0924F),
          const Color(0xFFE2CB8E),
        ],
        [0, 0.5, 1],
      ),
  );
  for (var x = eraser + 3; x < eraser + ferrule; x += 3) {
    canvas.drawLine(
      Offset(x, -h / 2),
      Offset(x, h / 2),
      Paint()
        ..strokeWidth = 0.7
        ..color = const Color(0xFF8F7438),
    );
  }
  // 육각 몸통: 세 면이 보이게 위·가운데·아래 띠.
  final left = eraser + ferrule;
  for (final (top, height, color) in [
    (-h / 2, h * 0.3, const Color(0xFFE3BE62)),
    (-h / 2 + h * 0.3, h * 0.4, VintageColors.mustard),
    (h / 2 - h * 0.3, h * 0.3, const Color(0xFFB58A35)),
  ]) {
    canvas.drawRect(
      Rect.fromLTWH(left, top, body, height),
      Paint()..color = color,
    );
  }
  // 깎은 나무 끝과 심.
  final tipStart = left + body;
  canvas.drawPath(
    Path()
      ..moveTo(tipStart, -h / 2)
      ..lineTo(tipStart + cone, -1.6)
      ..lineTo(tipStart + cone, 1.6)
      ..lineTo(tipStart, h / 2)
      ..close(),
    Paint()..color = const Color(0xFFE8CFA6),
  );
  canvas.drawPath(
    Path()
      ..moveTo(tipStart + cone - 7, -1.9)
      ..lineTo(tipStart + cone, 0)
      ..lineTo(tipStart + cone - 7, 1.9)
      ..close(),
    Paint()..color = VintageColors.ink,
  );
  canvas.restore();
}

/// 옆으로 누운 나무 실패.
void _spool(Canvas canvas, Offset center, double angle, Color thread) {
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..rotate(angle);
  const length = 64.0, radius = 17.0, rim = 22.0;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: const Offset(4, 9),
        width: length,
        height: rim * 2,
      ),
      const Radius.circular(8),
    ),
    _softShadow(7, 0.35),
  );
  final body = Rect.fromCenter(
    center: Offset.zero,
    width: length - 14,
    height: radius * 2,
  );
  canvas.drawRect(
    body,
    Paint()
      ..shader = ui.Gradient.linear(
        body.topCenter,
        body.bottomCenter,
        [
          Color.lerp(thread, VintageColors.ink, 0.35)!,
          Color.lerp(thread, Colors.white, 0.25)!,
          thread,
          Color.lerp(thread, VintageColors.ink, 0.45)!,
        ],
        [0, 0.3, 0.6, 1],
      ),
  );
  // 감긴 실 결.
  for (var x = body.left + 2; x < body.right; x += 2.2) {
    canvas.drawLine(
      Offset(x, body.top),
      Offset(x + 1.2, body.bottom),
      Paint()
        ..strokeWidth = 0.6
        ..color = Color.lerp(
          thread,
          VintageColors.ink,
          0.3,
        )!.withValues(alpha: 0.5),
    );
  }
  // 양 끝 나무 테.
  for (final dx in [-length / 2 + 4, length / 2 - 4]) {
    final r = Rect.fromCenter(center: Offset(dx, 0), width: 9, height: rim * 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(3)),
      Paint()
        ..shader = ui.Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          [
            const Color(0xFFC29A6B),
            const Color(0xFFE6CCA3),
            const Color(0xFFA47A4D),
          ],
          [0, 0.35, 1],
        ),
    );
  }
  canvas.restore();
}

/// 크림색 줄자. 눈금은 화면 위 실제 cm에 맞춘다.
void _tapeMeasure(
  Canvas canvas,
  Offset start,
  double angle,
  double length,
  double scale,
) {
  canvas
    ..save()
    ..translate(start.dx, start.dy)
    ..rotate(angle);
  const h = 22.0;
  final strip = Rect.fromLTWH(0, -h / 2, length, h);
  canvas.drawRect(strip.shift(const Offset(2, 5)), _softShadow(4, 0.28));
  canvas.drawRect(strip, Paint()..color = const Color(0xFFEFE0B0));
  // 끝의 쇠 고리.
  canvas.drawRect(
    Rect.fromLTWH(-6, -h / 2 - 1, 8, h + 2),
    Paint()..color = const Color(0xFFC9AC64),
  );
  final tick = Paint()
    ..strokeWidth = 0.9
    ..color = VintageColors.ink.withValues(alpha: 0.75);
  final step = scale >= 6 ? 1 : 5;
  for (var cm = 0; cm * scale < length - 4; cm += step) {
    final x = cm * scale + 2;
    final long = cm % 5 == 0;
    canvas.drawLine(
      Offset(x, -h / 2),
      Offset(x, -h / 2 + (long ? 8 : 5)),
      tick,
    );
    if (cm % 10 == 0 && cm > 0) {
      final label = TextPainter(
        text: TextSpan(
          text: '$cm',
          style: VintageText.label.copyWith(
            fontSize: 9,
            fontFamily: VintageText.serif,
            color: VintageColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(x - label.width / 2, 0));
    }
  }
  canvas.restore();
}

// ───────────────────────────── 침대 ─────────────────────────────

/// 위에서 내려다본 침대: 머리판, 베개 둘, 접어 내린 시트, 누빔 이불, 침대 아래 바닥.
/// 작품은 [bedTop] 아래 이불 위에 놓인다.
void paintBed(Canvas canvas, Rect area, {ui.Image? linen, ui.Image? felt}) {
  final w = area.width, h = area.height;
  final bedBottom = area.top + h * 0.93;
  // 침대 아래 바닥.
  paintWood(
    canvas,
    Rect.fromLTRB(area.left, bedBottom - 20, area.right, area.bottom),
    seed: 8,
    plankHeight: 36,
    light: const Color(0xFFA9815A),
    dark: const Color(0xFF86603E),
    texture: felt,
  );

  // 이불: 아래 끝이 침대 옆으로 늘어져 살짝 물결진다.
  final duvetColor = Color.lerp(
    VintageColors.dustyRose,
    VintageColors.linenLight,
    0.5,
  )!;
  final duvetTop = area.top + h * 0.25;
  final hem = Path()..moveTo(area.left, duvetTop);
  hem.lineTo(area.right, duvetTop);
  hem.lineTo(area.right, bedBottom);
  for (var x = area.right; x >= area.left; x -= 30) {
    hem.lineTo(x, bedBottom + sin(x / 47) * 5 + 4);
  }
  hem.close();
  canvas.drawPath(hem.shift(const Offset(0, 10)), _softShadow(10, 0.4));
  canvas
    ..save()
    ..clipPath(hem)
    ..drawRect(area, Paint()..color = duvetColor);
  overlayTexture(canvas, area, linen, scale: 0.9, strength: 0.7);

  // 누빈 칸: 가로로 도톰한 줄마다 가운데는 밝고 이음 쪽은 어둡다.
  final channel = max(64.0, h / 9);
  for (var y = duvetTop; y < bedBottom + channel; y += channel) {
    final band = Rect.fromLTWH(area.left, y, w, channel);
    canvas.drawRect(
      band,
      Paint()
        ..shader = ui.Gradient.linear(
          band.topCenter,
          band.bottomCenter,
          [
            VintageColors.ink.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.1),
            Colors.white.withValues(alpha: 0.06),
            VintageColors.ink.withValues(alpha: 0.14),
          ],
          [0, 0.35, 0.65, 1],
        ),
    );
    if (y > duvetTop) {
      paintRunningStitch(
        canvas,
        Path()
          ..moveTo(area.left, y)
          ..lineTo(area.right, y),
        color: Color.lerp(duvetColor, Colors.white, 0.45)!,
        seed: y.round(),
        stitch: 8,
        gap: 6,
        width: 1.8,
      );
    }
  }
  // 이불 주름: 그늘과 바로 옆 밝은 등.
  for (final (from, to) in [
    (Offset(w * 0.04, bedBottom), Offset(w * 0.3, duvetTop + 40)),
    (Offset(w * 0.78, bedBottom), Offset(w * 0.98, duvetTop + 90)),
  ]) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..strokeWidth = 34
        ..color = VintageColors.ink.withValues(alpha: 0.07)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawLine(
      from + const Offset(22, 0),
      to + const Offset(22, 0),
      Paint()
        ..strokeWidth = 14
        ..color = Colors.white.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }
  canvas.restore();

  // 이불 아래 끝(침대 옆면)의 그늘.
  canvas.drawRect(
    Rect.fromLTRB(area.left, bedBottom - 14, area.right, bedBottom + 8),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, bedBottom - 14),
        Offset(0, bedBottom + 8),
        [Colors.transparent, VintageColors.ink.withValues(alpha: 0.16)],
      ),
  );

  // 머리판.
  final headboard = Rect.fromLTRB(
    area.left,
    area.top,
    area.right,
    area.top + h * 0.07,
  );
  paintWood(
    canvas,
    headboard,
    seed: 3,
    plankHeight: headboard.height / 2,
    light: const Color(0xFF8A6544),
    dark: const Color(0xFF6E4E33),
    texture: felt,
  );
  canvas.drawRect(
    Rect.fromLTRB(
      area.left,
      headboard.bottom,
      area.right,
      headboard.bottom + 12,
    ),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, headboard.bottom),
        Offset(0, headboard.bottom + 12),
        [VintageColors.ink.withValues(alpha: 0.35), Colors.transparent],
      ),
  );

  // 접어 내린 시트: 이불 위쪽 끝을 덮는 띠.
  final sheet = Rect.fromLTWH(area.left, duvetTop - 6, w, h * 0.06);
  canvas.drawRect(sheet.shift(const Offset(0, 6)), _softShadow(6, 0.3));
  canvas.drawRect(sheet, Paint()..color = VintageColors.linenLight);
  overlayTexture(canvas, sheet, linen, scale: 0.8, strength: 0.45);
  for (final dy in [0.3, 0.55]) {
    canvas.drawRect(
      Rect.fromLTWH(sheet.left, sheet.top + sheet.height * dy, w, 3),
      Paint()..color = VintageColors.sage.withValues(alpha: 0.8),
    );
  }
  canvas.drawLine(
    sheet.bottomLeft,
    sheet.bottomRight,
    Paint()
      ..strokeWidth = 1.2
      ..color = VintageColors.ink.withValues(alpha: 0.2),
  );
  // 베개 둘. 오른쪽 것이 왼쪽 위에 살짝 겹친다.
  final pillowTop = headboard.bottom + 4;
  final pillowHeight = h * 0.2;
  for (final (left, tilt) in [(0.05, -0.02), (0.5, 0.025)]) {
    _pillow(
      canvas,
      Rect.fromLTWH(area.left + w * left, pillowTop, w * 0.45, pillowHeight),
      tilt,
      linen,
    );
  }

  _windowLight(canvas, area);
}

void _pillow(Canvas canvas, Rect rect, double tilt, ui.Image? linen) {
  canvas
    ..save()
    ..translate(rect.center.dx, rect.center.dy)
    ..rotate(tilt)
    ..translate(-rect.center.dx, -rect.center.dy);
  // 네 귀가 살짝 뾰족하고 옆이 오목한 베개 모양.
  final r = rect;
  // 옆이 안쪽으로 오목하게 들어가 네 귀가 뾰족해 보인다.
  final inset = r.height * 0.2;
  final path = Path()
    ..moveTo(r.left + 10, r.top + 6)
    ..quadraticBezierTo(r.center.dx, r.top + inset, r.right - 10, r.top + 6)
    ..quadraticBezierTo(r.right - inset, r.center.dy, r.right - 8, r.bottom - 6)
    ..quadraticBezierTo(r.center.dx, r.bottom - inset, r.left + 8, r.bottom - 6)
    ..quadraticBezierTo(r.left + inset, r.center.dy, r.left + 10, r.top + 6)
    ..close();
  canvas.drawPath(path.shift(const Offset(2, 9)), _softShadow(10, 0.35));
  canvas
    ..save()
    ..clipPath(path)
    ..drawRect(r, Paint()..color = const Color(0xFFF8F0E2));
  overlayTexture(canvas, r, linen, scale: 0.8, strength: 0.4);
  // 도톰한 볼륨: 가장자리 안쪽으로 번지는 그늘과 왼쪽 위 밝은 등.
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r.height * 0.35
      ..color = const Color(0xFF8C6E5E).withValues(alpha: 0.34)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.height * 0.12),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: r.center - Offset(r.width * 0.1, r.height * 0.12),
      width: r.width * 0.55,
      height: r.height * 0.45,
    ),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.height * 0.15),
  );
  // 가운데로 진 주름 하나.
  canvas.drawLine(
    Offset(r.left + r.width * 0.3, r.center.dy + 4),
    Offset(r.left + r.width * 0.62, r.center.dy - 6),
    Paint()
      ..strokeWidth = 6
      ..color = VintageColors.ink.withValues(alpha: 0.06)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  canvas.restore();
  // 테두리 파이핑.
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = Color.lerp(VintageColors.dustyRose, VintageColors.ink, 0.1)!,
  );
  canvas.restore();
}
