import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import 'stitch_border.dart';

/// 원단 가게 종이 라벨 태그. 왼쪽 끝은 비스듬히 잘렸고 구멍에 끈이 꿰어 있다.
class FabricTag extends StatelessWidget {
  const FabricTag({
    super.key,
    required this.child,
    this.color = VintageColors.linenLight,
    this.compact = false,
  });

  final Widget child;
  final Color color;

  /// 카드 안의 작은 태그. 끈과 스티치를 빼고 작게 그린다.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final notch = compact ? 10.0 : 16.0;
    return CustomPaint(
      painter: _TagPainter(color: color, notch: notch, compact: compact),
      child: Padding(
        padding: compact
            ? EdgeInsets.fromLTRB(notch + 10, 3, 10, 4)
            : EdgeInsets.fromLTRB(notch + 30, 10, 22, 12),
        child: child,
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  const _TagPainter({
    required this.color,
    required this.notch,
    required this.compact,
  });

  final Color color;
  final double notch;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    // 끈이 들어갈 자리를 왼쪽에 비워 둔다.
    final left = compact ? 0.0 : 14.0;
    final h = size.height;
    final body = Path()
      ..moveTo(left + notch, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, h)
      ..lineTo(left + notch, h)
      ..lineTo(left, h * 0.7)
      ..lineTo(left, h * 0.3)
      ..close();
    canvas.drawPath(
      body.shift(const Offset(0, 2)),
      Paint()
        ..color = VintageColors.shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawPath(body, Paint()..color = color);
    canvas.drawPath(
      body,
      Paint()
        ..color = VintageColors.inkSoft.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final hole = Offset(left + notch * 0.75, h / 2);
    final holeRadius = compact ? 2.5 : 4.0;
    canvas.drawCircle(hole, holeRadius, Paint()..color = VintageColors.linen);
    canvas.drawCircle(
      hole,
      holeRadius,
      Paint()
        ..color = VintageColors.inkSoft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    if (compact) return;

    // 구멍에 꿴 끈
    canvas.drawPath(
      Path()
        ..moveTo(hole.dx, hole.dy)
        ..cubicTo(hole.dx - 10, hole.dy - 18, 2, h * 0.1, 0, -4),
      Paint()
        ..color = VintageColors.rust
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    paintRunningStitch(
      canvas,
      Path()
        ..addRect(Rect.fromLTRB(left + notch + 4, 5, size.width - 5, h - 5)),
      color: VintageColors.ink.withValues(alpha: 0.35),
      stitch: 5,
      gap: 4,
      width: 1.2,
    );
  }

  @override
  bool shouldRepaint(_TagPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.notch != notch ||
      oldDelegate.compact != compact;
}

/// 종이 태그 모양의 버튼. 누르면 끈에 매달린 듯 살짝 흔들린다.
class FabricTagButton extends StatefulWidget {
  const FabricTagButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = VintageColors.dustyRose,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;

  @override
  State<FabricTagButton> createState() => _FabricTagButtonState();
}

class _FabricTagButtonState extends State<FabricTagButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onPressed != null) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onPressed,
        child: AnimatedRotation(
          turns: _pressed ? -0.006 : 0,
          duration: const Duration(milliseconds: 120),
          child: AnimatedScale(
            scale: _pressed ? 0.97 : 1,
            duration: const Duration(milliseconds: 120),
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: FabricTag(
                  color: widget.color,
                  child: Text(
                    widget.label,
                    style: VintageText.label,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
