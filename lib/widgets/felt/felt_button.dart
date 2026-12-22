import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import 'felt_patch.dart';

/// 실로 꿰맨 작은 부직포 버튼. 누르면 살짝 기울며 눌린다.
class FeltButton extends StatefulWidget {
  const FeltButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = VintageColors.dustyRose,
    this.seed = 0,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final int seed;

  @override
  State<FeltButton> createState() => _FeltButtonState();
}

class _FeltButtonState extends State<FeltButton> {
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
            scale: _pressed ? 0.96 : 1,
            duration: const Duration(milliseconds: 120),
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: FeltPatch(
                  color: Color.lerp(
                    widget.color,
                    VintageColors.linenLight,
                    0.2,
                  )!,
                  seed: widget.seed + widget.label.hashCode % 997,
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, size: 22, color: VintageColors.ink),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          widget.label,
                          style: VintageText.label,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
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

/// 창·시트·도구 막대 바탕으로 쓰는 밝은 부직포 판.
class FeltPanel extends StatelessWidget {
  const FeltPanel({
    super.key,
    required this.child,
    this.seed = 0,
    this.color = const Color(0xFFF0E6D4),
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final int seed;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return FeltPatch(
      color: color,
      seed: seed,
      threadColor: VintageColors.dustyRose,
      padding: padding,
      child: child,
    );
  }
}
