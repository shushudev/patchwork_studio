import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../data/stitch_catalog.dart';
import '../../geometry/edge_finder.dart';
import '../../models/project.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/stitch_provider.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/paper_background.dart';
import '../../widgets/paper_view.dart';
import '../../widgets/screen_header.dart';
import '../arrange/arrange_canvas.dart';
import 'stitch_edge_painter.dart';
import 'stitch_guide_sheet.dart';

/// 조각의 변마다 바느질을 정하는 화면.
/// 변이나 조각을 눌러 고르고, 오른쪽 판에서 바느질 종류를 정한다.
class StitchScreen extends ConsumerWidget {
  const StitchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const Scaffold();

    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Column(
              children: [
                ScreenHeader(backLabel: '천 대 보기', project: project),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _StitchCanvas(project: project)),
                      const SizedBox(width: 20),
                      const SizedBox(width: 320, child: _StitchPanel()),
                    ],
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

/// 조각 번호를 ①②③으로. 스물이 넘으면 "21번".
String pieceLabel(int number) => number >= 1 && number <= 20
    ? String.fromCharCode(0x2460 + number - 1)
    : '$number번';

class _StitchPanel extends ConsumerWidget {
  const _StitchPanel();

  /// 지금 고른 대상을 한 줄로.
  static String describe(
    StitchTarget? target,
    List<PatchEdge> targetEdges,
    Map<String, int> numbers,
  ) {
    String name(String key) => pieceLabel(numbers[key] ?? 0);
    if (target == null) return '변을 톡 누르거나, 조각 안쪽을 눌러 보세요.';
    switch (target.kind) {
      case StitchTargetKind.edge:
        if (targetEdges.isEmpty) return '고른 변이 없어졌어요.';
        final edge = targetEdges.single;
        // 숫자를 읽은 끝소리에 받침이 있으면 "과"(일·삼·육·칠·팔·십), 없으면 "와".
        final first = numbers[edge.pieceKeys[0]] ?? 0;
        final particle = const {2, 4, 5, 9}.contains(first % 10) ? '와' : '과';
        return edge.kind == EdgeKind.seam
            ? '${name(edge.pieceKeys[0])}$particle ${name(edge.pieceKeys[1])} 사이 이음선'
            : '${name(edge.pieceKeys[0])}의 테두리';
      case StitchTargetKind.piece:
        return '${name(target.key!)}의 모든 변 · ${targetEdges.length}개';
      case StitchTargetKind.allSeams:
        return '모든 이음선 · ${targetEdges.length}개';
      case StitchTargetKind.allBorders:
        return '모든 테두리 · ${targetEdges.length}개';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stitch = ref.watch(stitchProvider);
    final notifier = ref.read(stitchProvider.notifier);
    final edges = ref.watch(edgesProvider);
    final numbers = {
      for (final piece in ref.watch(piecesProvider).pieces)
        piece.key: piece.number,
    };
    final target = stitch.target;
    final targetEdges = target?.edgesIn(edges) ?? const <PatchEdge>[];
    final hasSeam = targetEdges.any((e) => e.kind == EdgeKind.seam);
    final chosen = {
      for (final edge in targetEdges) stitch.choices[edge.key]?.style,
    };
    final current = chosen.length == 1 ? chosen.single : null;
    final decided = edges.where((e) => stitch.choices.containsKey(e.key));

    Widget group(String title, StitchGroup kind) {
      final enabled =
          targetEdges.isNotEmpty && (kind == StitchGroup.decorative || hasSeam);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: VintageText.label.copyWith(fontSize: 17)),
          if (kind == StitchGroup.seam && targetEdges.isNotEmpty && !hasSeam)
            Text(
              '테두리는 맞닿은 조각이 없어서 겉 장식만 쓸 수 있어요.',
              style: VintageText.bodySmall,
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final style in StitchStyle.values)
                if (style.info.group == kind)
                  ChoiceChip(
                    key: Key('stitch-style-${style.name}'),
                    label: Text(style.info.nameKo),
                    selected: style == current,
                    showCheckmark: false,
                    selectedColor: Color.lerp(
                      VintageColors.dustyRose,
                      VintageColors.linenLight,
                      0.35,
                    ),
                    backgroundColor: VintageColors.linenLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: VintageColors.kraftDeep),
                    ),
                    onSelected: enabled ? (_) => notifier.apply(style) : null,
                  ),
            ],
          ),
        ],
      );
    }

    Widget bulk(String label, StitchTarget? to, String key) => OutlinedButton(
      key: Key(key),
      // 묶음 버튼은 다시 눌러도 고르기가 풀리지 않는다.
      onPressed: to == null
          ? null
          : () {
              if (to != target) notifier.select(to);
            },
      style: OutlinedButton.styleFrom(
        backgroundColor: to != null && to == target
            ? Color.lerp(VintageColors.sage, VintageColors.linenLight, 0.45)
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label),
    );

    return FeltPanel(
      seed: 77,
      padding: const EdgeInsets.fromLTRB(22, 18, 14, 18),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(child: Text('바느질', style: VintageText.heading)),
                IconButton(
                  key: const Key('stitch-guide'),
                  tooltip: '바느질 도감',
                  onPressed: () => showStitchGuide(context),
                  icon: const Icon(Icons.info_outline_rounded),
                ),
              ],
            ),
            Text(
              describe(target, targetEdges, numbers),
              key: const Key('stitch-target'),
              style: VintageText.handNote.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                bulk(
                  '이 조각의 모든 변',
                  stitch.piece == null || !numbers.containsKey(stitch.piece)
                      ? null
                      : StitchTarget.piece(stitch.piece!),
                  'stitch-all-piece',
                ),
                bulk(
                  '모든 이음선',
                  const StitchTarget.allSeams(),
                  'stitch-all-seams',
                ),
                bulk(
                  '모든 테두리',
                  const StitchTarget.allBorders(),
                  'stitch-all-borders',
                ),
              ],
            ),
            const SizedBox(height: 16),
            group('조각 잇기', StitchGroup.seam),
            const SizedBox(height: 14),
            group('겉 꾸미기', StitchGroup.decorative),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('stitch-clear'),
                onPressed:
                    targetEdges.any((e) => stitch.choices.containsKey(e.key))
                    ? () => notifier.apply(null)
                    : null,
                icon: const Icon(Icons.backspace_outlined, size: 18),
                label: const Text('바느질 지우기'),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '바느질을 정한 변 ${decided.length} / ${edges.length}',
              key: const Key('stitch-count'),
              style: VintageText.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// 천을 채운 조각들 위에, 바느질을 정한 변과 고른 변을 덧그린다.
class _StitchCanvas extends ConsumerWidget {
  const _StitchCanvas({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pieces = ref.watch(piecesProvider).pieces;
    final fills = ref.watch(arrangeProvider.select((s) => s.fills));
    final drawer = ref.watch(fabricDrawerProvider);
    final edges = ref.watch(edgesProvider);
    final stitch = ref.watch(stitchProvider);
    final frame = Size(project.widthCm, project.heightCm);
    final highlighted = {
      for (final edge in stitch.target?.edgesIn(edges) ?? const <PatchEdge>[])
        edge.key,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final view = SketchViewport.fit(constraints.biggest, frame);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final at = view.toPaper(details.localPosition);
            final inside = pieces.where((p) => p.face.contains(at));
            final piece = inside.isEmpty ? null : inside.first.key;
            // 손가락 굵기만큼(화면에서 16px) 가까운 변을 먼저 고른다.
            PatchEdge? nearest;
            var best = 16 / view.scale;
            for (final edge in edges) {
              final d = edge.distanceTo(at);
              if (d < best) {
                best = d;
                nearest = edge;
              }
            }
            final notifier = ref.read(stitchProvider.notifier);
            if (nearest != null) {
              notifier.select(
                StitchTarget.edge(nearest.key),
                piece: piece ?? nearest.pieceKeys.first,
              );
            } else if (piece != null) {
              notifier.select(StitchTarget.piece(piece), piece: piece);
            } else if (stitch.target != null) {
              notifier.select(stitch.target);
            }
          },
          child: RepaintBoundary(
            child: CustomPaint(
              key: const Key('stitch-paper'),
              size: Size.infinite,
              painter: ArrangePainter(
                view: view,
                frame: frame,
                pieces: pieces,
                fills: {
                  for (final piece in pieces)
                    if (fills[piece.key] case final placement?)
                      if (drawer.byId(placement.fabricId) case final fabric?)
                        piece.key: (fabric: fabric, placement: placement),
                },
                images: drawer.images,
                hoverKey: null,
                bounceKey: null,
                bounce: kAlwaysCompleteAnimation,
              ),
              foregroundPainter: StitchEdgePainter(
                view: view,
                edges: edges,
                choices: stitch.choices,
                highlighted: highlighted,
              ),
            ),
          ),
        );
      },
    );
  }
}
