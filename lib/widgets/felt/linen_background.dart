import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../services/texture_cache.dart';
import 'texture_paint.dart';

/// 리넨 사진 결 위에 아주 옅은 비네팅을 얹은 바탕.
class LinenBackground extends StatefulWidget {
  const LinenBackground({super.key, required this.child});

  final Widget child;

  @override
  State<LinenBackground> createState() => _LinenBackgroundState();
}

class _LinenBackgroundState extends State<LinenBackground> {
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
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _LinenPainter(_linen))),
        widget.child,
      ],
    );
  }
}

class _LinenPainter extends CustomPainter {
  const _LinenPainter(this.linen);

  final ui.Image? linen;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    paintTexturedColor(
      canvas,
      area,
      color: VintageColors.linen,
      texture: linen,
      scale: 0.7,
      strength: 0.45,
    );
    // 가장자리로 갈수록 아주 살짝 어두워지는 비네팅.
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          radius: 0.85,
          colors: [
            VintageColors.ink.withValues(alpha: 0),
            VintageColors.ink.withValues(alpha: 0.10),
          ],
          stops: const [0.6, 1],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_LinenPainter old) => old.linen != linen;
}
