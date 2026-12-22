import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../app/theme/vintage_theme.dart';
import '../../widgets/vintage/fabric_tag.dart';
import '../../widgets/vintage/pinked_edge_card.dart';
import '../../models/project.dart';
import 'project_illustration.dart';

/// 누르면 살짝 눌렸다가 통 튀어 오르는 작품 카드.
class ProjectCard extends StatefulWidget {
  const ProjectCard({
    super.key,
    required this.kind,
    required this.onTap,
    this.tilt = 0,
  });

  final ProjectKind kind;
  final VoidCallback onTap;

  /// 라디안. 1도 안쪽으로 살짝 기울인다.
  final double tilt;

  @override
  State<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<ProjectCard> {
  bool _pressed = false;

  void _setPressed(bool value) => setState(() => _pressed = value);

  /// 작품마다 바랜 천 조각 색 하나.
  Color get _tint => switch (widget.kind) {
    ProjectKind.wallet => VintageColors.dustyRose,
    ProjectKind.pouch => VintageColors.sage,
    ProjectKind.cushion => VintageColors.mustard,
    ProjectKind.tablecloth => VintageColors.fadedDenim,
    ProjectKind.blanket => VintageColors.rust,
    ProjectKind.custom => VintageColors.kraftDeep,
  };

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;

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
          // 스크랩북에 붙인 것처럼 카드마다 살짝 기울인다.
          child: Transform.rotate(
            angle: widget.tilt,
            child: PinkedEdgeCard(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _tint.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(
                          VintageRadius.small,
                        ),
                      ),
                      child: ProjectIllustration(kind: kind),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // 자리가 모자라면 이름과 크기 태그를 조금 줄인다.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(kind.label, style: VintageText.heading),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: FabricTag(
                      compact: true,
                      child: Text(
                        kind.sizeLabel,
                        style: VintageText.label.copyWith(fontSize: 17),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    kind.tagline,
                    style: VintageText.handNote.copyWith(fontSize: 20),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
