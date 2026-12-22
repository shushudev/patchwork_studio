import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../data/stitch_catalog.dart';
import '../../painters/stitch_painter.dart';
import '../../services/texture_cache.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/felt_patch.dart';
import '../../widgets/felt/texture_paint.dart';

/// 바느질 종류를 하나씩 배워 보는 바느질 도감.
Future<void> showStitchGuide(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // 아이패드 가로 화면에서는 넓게 펼쳐 세 장씩 보여 준다.
      constraints: const BoxConstraints(maxWidth: 1080),
      builder: (context) =>
          FractionallySizedBox(heightFactor: 0.9, child: const StitchGuide()),
    );

class StitchGuide extends StatelessWidget {
  const StitchGuide({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 넓으면 세 장씩, 좁으면 두 장이나 한 장씩.
        const gap = 18.0, pad = 28.0;
        final inner = constraints.maxWidth - pad * 2;
        final columns = inner > 900 ? 3 : (inner > 560 ? 2 : 1);
        final cardWidth = (inner - gap * (columns - 1)) / columns;

        return Column(
          children: [
            // 제목과 닫기 버튼은 내려도 늘 위에 있다.
            Padding(
              padding: const EdgeInsets.fromLTRB(pad, 18, pad - 8, 0),
              child: Row(
                children: [
                  const FabricLetters('바느질 도감', fontSize: 36, seed: 21),
                  const Spacer(),
                  IconButton(
                    tooltip: '닫기',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(pad, 4, pad, 32),
                children: [
                  Text(
                    '조각을 이을 때와, 겉을 꾸밀 때 쓰는 바느질을 모았어요.',
                    style: VintageText.handNote.copyWith(fontSize: 19),
                  ),
                  for (final group in StitchGroup.values) ...[
                    const SizedBox(height: 26),
                    Text(group.label, style: VintageText.heading),
                    const SizedBox(height: 2),
                    Text(group.summary, style: VintageText.bodySmall),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final style in StitchStyle.values)
                          if (style.info.group == group)
                            SizedBox(
                              width: cardWidth,
                              child: StitchCard(style: style),
                            ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 도감 한 장: 미리보기, 이름, 난이도, 설명, 쓰는 곳.
class StitchCard extends StatelessWidget {
  const StitchCard({super.key, required this.style});

  final StitchStyle style;

  @override
  Widget build(BuildContext context) {
    final info = style.info;
    return FeltPatch(
      color: const Color(0xFFF0E6D4),
      threadColor: VintageColors.kraftDeep,
      seed: style.index * 17 + 3,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StitchPreview(style: style, height: 70),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  info.nameKo,
                  style: VintageText.heading.copyWith(fontSize: 19),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  info.nameEn,
                  style: VintageText.bodySmall.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Semantics(
            label: '난이도 ${info.difficulty}',
            child: ExcludeSemantics(
              child: Text(
                info.stars,
                style: const TextStyle(
                  color: VintageColors.mustard,
                  fontSize: 16,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(info.summary, style: VintageText.body.copyWith(fontSize: 14.5)),
          const SizedBox(height: 6),
          Text(
            '쓰는 곳: ${info.usedFor}',
            style: VintageText.handNote.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}

/// 짧은 선에 실제로 그린 바느질.
///
/// 이음선 방식은 두 천이 맞닿은 곳(안쪽에서 본 모습)에, 겉 장식은 천 한 장 위에 그린다.
class StitchPreview extends StatefulWidget {
  const StitchPreview({super.key, required this.style, this.height = 70});

  final StitchStyle style;
  final double height;

  @override
  State<StitchPreview> createState() => _StitchPreviewState();
}

class _StitchPreviewState extends State<StitchPreview> {
  ui.Image? _felt = cachedTexture(Textures.felt);

  @override
  void initState() {
    super.initState();
    if (_felt == null) {
      loadTexture(Textures.felt).then((image) {
        if (mounted) setState(() => _felt = image);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: CustomPaint(
          painter: _PreviewPainter(style: widget.style, felt: _felt),
        ),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter({required this.style, required this.felt});

  final StitchStyle style;
  final ui.Image? felt;

  static const _pxPerMm = 3.5;

  @override
  void paint(Canvas canvas, Size size) {
    final seam = style.info.group == StitchGroup.seam;
    final middle = size.height / 2;
    if (seam) {
      paintTexturedColor(
        canvas,
        Rect.fromLTWH(0, 0, size.width, middle),
        color: Color.lerp(VintageColors.dustyRose, VintageColors.linen, 0.35)!,
        texture: felt,
        shift: const Offset(120, 40),
      );
      paintTexturedColor(
        canvas,
        Rect.fromLTWH(0, middle, size.width, size.height - middle),
        color: Color.lerp(VintageColors.sage, VintageColors.linen, 0.3)!,
        texture: felt,
        shift: const Offset(400, 300),
      );
    } else {
      paintTexturedColor(
        canvas,
        Offset.zero & size,
        color: Color.lerp(VintageColors.fadedDenim, VintageColors.linen, 0.15)!,
        texture: felt,
        shift: Offset(style.index * 61.0, style.index * 37.0),
      );
    }
    final line = Path()
      ..moveTo(14, middle)
      ..lineTo(size.width - 14, middle);
    paintStitch(
      canvas,
      line,
      style,
      color: seam ? const Color(0xFF5A3E33) : const Color(0xFFF3E6CF),
      pxPerMm: _pxPerMm,
      seed: style.index + 1,
    );
  }

  @override
  bool shouldRepaint(_PreviewPainter old) =>
      old.style != style || old.felt != felt;
}
