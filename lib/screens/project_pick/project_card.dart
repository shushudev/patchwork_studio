import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/project.dart';
import 'project_illustration.dart';

/// 누르면 살짝 눌렸다가 통 튀어 오르는 작품 카드.
class ProjectCard extends StatefulWidget {
  const ProjectCard({super.key, required this.kind, required this.onTap});

  final ProjectKind kind;
  final VoidCallback onTap;

  @override
  State<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<ProjectCard> {
  bool _pressed = false;

  void _setPressed(bool value) => setState(() => _pressed = value);

  Color get _tint => switch (widget.kind) {
    ProjectKind.wallet => AppColors.pink,
    ProjectKind.pouch => AppColors.mint,
    ProjectKind.cushion => AppColors.butter,
    ProjectKind.tablecloth => AppColors.sky,
    ProjectKind.blanket => AppColors.lavender,
    ProjectKind.custom => AppColors.peach,
  };

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1,
          duration: Duration(milliseconds: _pressed ? 90 : 500),
          curve: _pressed ? Curves.easeOut : Curves.elasticOut,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.line, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A5B5048),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _tint.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ProjectIllustration(kind: kind),
                  ),
                ),
                const SizedBox(height: 10),
                Text(kind.label, style: text.titleLarge),
                Text(kind.sizeLabel, style: text.bodyMedium),
                Text(
                  kind.tagline,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.pencilLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
