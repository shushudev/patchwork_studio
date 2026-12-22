import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../models/project.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/fasteners.dart';
import '../../widgets/felt/felt_patch.dart';
import '../../widgets/felt/sewn_label.dart';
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

  /// 작품마다 바랜 천 조각 색 하나.
  Color get _tint => switch (widget.kind) {
    ProjectKind.wallet => VintageColors.dustyRose,
    ProjectKind.pouch => VintageColors.sage,
    ProjectKind.cushion => VintageColors.mustard,
    ProjectKind.tablecloth => VintageColors.fadedDenim,
    ProjectKind.blanket => VintageColors.rust,
    ProjectKind.custom => VintageColors.kraftDeep,
  };

  /// 카드마다 조금씩 다른 놓임새. 시드가 고정이라 다시 그려도 같다.
  late final _look = () {
    final random = Random(widget.kind.index * 977 + 13);
    double between(double a, double b) => a + random.nextDouble() * (b - a);
    return (
      // -2°~+2°
      tilt: between(-2, 2) * pi / 180,
      shift: Offset(between(-4, 4), between(-4, 4)),
      // 카드 크기가 똑같아 보이지 않도록 둘레를 조금씩 다르게 줄인다.
      inset: EdgeInsets.fromLTRB(
        between(0, 10),
        between(0, 8),
        between(0, 10),
        between(0, 8),
      ),
      fastener: random.nextBool() ? Fastener.tape : Fastener.pin,
      pin: const [
        VintageColors.mustard,
        VintageColors.fadedDenim,
        VintageColors.rust,
        VintageColors.sage,
      ][random.nextInt(4)],
    );
  }();

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final look = _look;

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
          child: Padding(
            padding: look.inset,
            child: Transform.translate(
              offset: look.shift,
              child: Transform.rotate(
                angle: look.tilt,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: FeltPatch(
                        color: Color.lerp(
                          _tint,
                          VintageColors.linenLight,
                          0.38,
                        )!,
                        seed: kind.index * 31 + 7,
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: AppliqueIllustration(kind: kind),
                              ),
                            ),
                            const SizedBox(height: 4),
                            // 자리가 모자라면 이름과 크기 라벨을 조금 줄인다.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: FabricLetters(
                                kind.label,
                                fontSize: 30,
                                seed: kind.index * 5 + 1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: SewnLabel(
                                seed: kind.index,
                                child: Text(
                                  kind.sizeLabel,
                                  style: VintageText.label.copyWith(
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              kind.tagline,
                              style: VintageText.handNote.copyWith(
                                fontSize: 17,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // 바닥에 고정한 시침핀이나 마스킹테이프.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -10,
                      height: 40,
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: FastenerPainter(
                            kind: look.fastener,
                            seed: kind.index + 40,
                            color: look.pin,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
