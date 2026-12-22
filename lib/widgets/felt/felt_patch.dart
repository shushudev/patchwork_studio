import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../services/texture_cache.dart';
import 'texture_paint.dart';
import 'thread_stitch.dart';

/// 부직포 조각을 가위로 오려 바닥에 꿰매 붙인 듯한 카드.
///
/// 부직포 사진 결에 [color]를 입히고, 가장자리는 살짝 울퉁불퉁하게 자르고,
/// 안쪽으로 실 홈질을 두른다. 모양은 [seed]로 정해져 다시 그려도 흔들리지 않는다.
class FeltPatch extends StatefulWidget {
  const FeltPatch({
    super.key,
    required this.color,
    required this.seed,
    required this.child,
    this.threadColor = const Color(0xFFF3E6CF),
    this.padding = const EdgeInsets.fromLTRB(20, 22, 20, 20),
  });

  final Color color;
  final Color threadColor;
  final int seed;
  final EdgeInsets padding;
  final Widget child;

  @override
  State<FeltPatch> createState() => _FeltPatchState();
}

class _FeltPatchState extends State<FeltPatch> {
  ui.Image? _texture = cachedTexture(Textures.felt);

  @override
  void initState() {
    super.initState();
    if (_texture == null) {
      loadTexture(Textures.felt).then((image) {
        if (mounted) setState(() => _texture = image);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: FeltPatchPainter(
        color: widget.color,
        threadColor: widget.threadColor,
        seed: widget.seed,
        texture: _texture,
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );
  }
}

class FeltPatchPainter extends CustomPainter {
  const FeltPatchPainter({
    required this.color,
    required this.threadColor,
    required this.seed,
    required this.texture,
  });

  final Color color;
  final Color threadColor;
  final int seed;

  /// 회색 부직포 결. 아직 못 읽었으면 단색으로 그린다.
  final ui.Image? texture;

  static const _radius = 10.0;
  static const _stitchInset = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = _scissorCut(size);

    // 바닥에서 살짝 뜬 그림자.
    canvas.drawPath(
      outline.shift(const Offset(1.5, 5)),
      Paint()
        ..color = const Color(0xFF3B2F2A).withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(
      outline.shift(const Offset(0, 1.5)),
      Paint()
        ..color = const Color(0xFF3B2F2A).withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    canvas.save();
    canvas.clipPath(outline);
    final random = Random(seed);
    paintTexturedColor(
      canvas,
      Offset.zero & size,
      color: color,
      texture: texture,
      shift: Offset(random.nextDouble() * 700, random.nextDouble() * 700),
    );
    canvas.restore();

    // 가위로 자른 면이 살짝 어둡게 보인다.
    canvas.drawPath(
      outline,
      Paint()
        ..color = Color.lerp(
          color,
          const Color(0xFF3B2F2A),
          0.35,
        )!.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    paintRunningStitch(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(_stitchInset),
          const Radius.circular(_radius - 3),
        ),
      ),
      color: threadColor,
      seed: seed + 1,
    );
  }

  /// 둥근 네모 둘레를 따라가며 0.4~1.4px씩 들쭉날쭉하게 오린 가장자리.
  Path _scissorCut(Size size) {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(_radius),
        ),
      );
    final metric = base.computeMetrics().first;
    final random = Random(seed);
    // 긴 물결 두 개 + 짧은 가위질 자국.
    final waves = [
      for (var i = 0; i < 2; i++)
        (
          freq: (2 + random.nextInt(4)) * 2 * pi / metric.length,
          phase: random.nextDouble() * 2 * pi,
          amp: 0.5 + random.nextDouble() * 0.4,
        ),
    ];
    final path = Path();
    const step = 5.0;
    final count = (metric.length / step).floor();
    var snip = 0.0;
    for (var i = 0; i < count; i++) {
      final at = i * metric.length / count;
      final tangent = metric.getTangentForOffset(at)!;
      // 가위가 한 번 닫힐 때마다(약 30px) 칼날 자국이 살짝 바뀐다.
      if (i % 6 == 0) snip = (random.nextDouble() * 2 - 1) * 0.5;
      var offset = snip;
      for (final w in waves) {
        offset += w.amp * sin(w.freq * at + w.phase);
      }
      // 바깥쪽 법선(시계 방향 둘레라 왼쪽이 바깥).
      final normal = Offset(tangent.vector.dy, -tangent.vector.dx);
      final p = tangent.position + normal * offset;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(FeltPatchPainter old) =>
      old.color != color ||
      old.threadColor != threadColor ||
      old.seed != seed ||
      old.texture != texture;
}
