import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../services/texture_cache.dart';
import 'texture_paint.dart';
import 'thread_stitch.dart';

/// 옷 안쪽에 붙은 천 라벨처럼, 양 끝을 실 두 땀으로 꿰맨 작은 라벨.
class SewnLabel extends StatefulWidget {
  const SewnLabel({
    super.key,
    required this.child,
    this.seed = 0,
    this.color = const Color(0xFFF6EEDD),
    this.threadColor = VintageColors.rust,
  });

  final Widget child;
  final int seed;
  final Color color;
  final Color threadColor;

  @override
  State<SewnLabel> createState() => _SewnLabelState();
}

class _SewnLabelState extends State<SewnLabel> {
  ui.Image? _linen = cachedTexture(Textures.linen);

  @override
  void initState() {
    super.initState();
    if (_linen == null) {
      loadTexture(Textures.linen).then((image) {
        if (mounted) setState(() => _linen = image);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final angle = (Random(widget.seed).nextDouble() * 2 - 1) * 2.5 * pi / 180;
    return Transform.rotate(
      angle: angle,
      child: CustomPaint(
        painter: _LabelPainter(
          color: widget.color,
          threadColor: widget.threadColor,
          linen: _linen,
          seed: widget.seed,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 3, 22, 4),
          child: widget.child,
        ),
      ),
    );
  }
}

class _LabelPainter extends CustomPainter {
  const _LabelPainter({
    required this.color,
    required this.threadColor,
    required this.linen,
    required this.seed,
  });

  final Color color;
  final Color threadColor;
  final ui.Image? linen;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(2));
    canvas.drawRRect(
      shape.shift(const Offset(0.6, 1.8)),
      Paint()
        ..color = VintageColors.ink.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
    canvas.save();
    canvas.clipRRect(shape);
    paintTexturedColor(
      canvas,
      rect,
      color: color,
      texture: linen,
      scale: 0.35,
      shift: Offset(seed * 37.0 % 300, seed * 53.0 % 300),
      strength: 0.5,
    );
    // 라벨 양 끝을 접어 넣은 자국.
    final fold = Paint()
      ..color = VintageColors.ink.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    canvas
      ..drawLine(Offset(6, 0), Offset(6, size.height), fold)
      ..drawLine(
        Offset(size.width - 6, 0),
        Offset(size.width - 6, size.height),
        fold,
      );
    canvas.restore();

    // 양 끝을 실 두 땀씩 세로로 꿰맨다.
    final random = Random(seed + 3);
    for (final x in [11.0, size.width - 11]) {
      for (final t in [0.22, 0.58]) {
        final y = size.height * t;
        final length = size.height * (0.24 + random.nextDouble() * 0.05);
        final lean = (random.nextDouble() * 2 - 1) * 1.2;
        paintThread(
          canvas,
          Offset(x - lean, y),
          Offset(x + lean, y + length),
          color: threadColor,
          width: 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LabelPainter old) =>
      old.color != color ||
      old.threadColor != threadColor ||
      old.linen != linen ||
      old.seed != seed;
}
