import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../data/stitch_catalog.dart';
import '../../geometry/edge_finder.dart';
import '../../models/project.dart';
import '../../models/stitch_choice.dart';
import '../../painters/patch_stitches.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/stitch_provider.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/felt/felt_patch.dart';
import '../../widgets/felt/sewn_label.dart';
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
                ScreenHeader(
                  backLabel: '천 대 보기',
                  project: project,
                  actions: [
                    const _ViewToggle(),
                    const SizedBox(width: 10),
                    FeltButton(
                      key: const Key('go-preview'),
                      label: '완성 보기',
                      icon: Icons.auto_awesome_rounded,
                      color: VintageColors.sage,
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.preview),
                    ),
                  ],
                ),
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
          if (kind == StitchGroup.seam &&
              stitch.view == StitchView.outside &&
              current?.info.group == StitchGroup.seam)
            Text(
              '이음 방식은 겉에서는 거의 안 보여서 흐리게 보여 드려요. '
              '진짜 땀은 "안쪽에서 보기"에서 볼 수 있어요.',
              key: const Key('stitch-hidden-hint'),
              style: VintageText.handNote.copyWith(fontSize: 16),
            ),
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
              bulk('모든 이음선', const StitchTarget.allSeams(), 'stitch-all-seams'),
              bulk(
                '모든 테두리',
                const StitchTarget.allBorders(),
                'stitch-all-borders',
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 위쪽(대상·묶음 버튼)은 고정하고, 바느질 고르기만 스크롤한다.
          Expanded(
            child: SingleChildScrollView(
              key: const Key('stitch-panel-scroll'),
              padding: const EdgeInsets.only(right: 8, top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  group('조각 잇기', StitchGroup.seam),
                  const SizedBox(height: 14),
                  group('겉 꾸미기', StitchGroup.decorative),
                  const SizedBox(height: 16),
                  _ThreadAndSpacing(
                    stitched: [
                      for (final edge in targetEdges)
                        if (stitch.choices[edge.key] case final choice?) choice,
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('stitch-clear'),
                      onPressed:
                          targetEdges.any(
                            (e) => stitch.choices.containsKey(e.key),
                          )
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
          ),
        ],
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
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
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
                          if (drawer.byId(placement.fabricId)
                              case final fabric?)
                            piece.key: (fabric: fabric, placement: placement),
                    },
                    images: drawer.images,
                    hoverKey: null,
                    bounceKey: null,
                    bounce: kAlwaysCompleteAnimation,
                    softOutline: true,
                  ),
                ),
              ),
              // 고른 변의 빛은 바느질 아래에 깔아서 실이 가려지지 않게 한다.
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: const Key('stitch-highlight'),
                    painter: EdgeHighlightPainter(
                      view: view,
                      edges: edges,
                      highlighted: highlighted,
                    ),
                  ),
                ),
              ),
              // 바느질 겹: 정한 바느질이 바뀔 때만 다시 그린다.
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: const Key('stitch-layer'),
                    painter: StitchEdgePainter(
                      view: view,
                      edges: edges,
                      choices: stitch.choices,
                      side: stitch.view,
                      faces: {
                        for (final piece in pieces) piece.key: piece.face,
                      },
                    ),
                  ),
                ),
              ),
              if (stitch.view == StitchView.inside)
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: SewnLabel(
                        seed: 5,
                        child: Text(
                          '안쪽에서 본 모습',
                          style: VintageText.handNote.copyWith(fontSize: 17),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 겉에서 보기 / 안쪽에서 보기.
class _ViewToggle extends ConsumerWidget {
  const _ViewToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(stitchProvider.select((s) => s.view));
    Widget option(StitchView value, String label, IconData icon) {
      final selected = view == value;
      final content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: VintageColors.ink),
            const SizedBox(width: 6),
            Text(label, style: VintageText.label.copyWith(fontSize: 17)),
          ],
        ),
      );
      return Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          key: Key('stitch-view-${value.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => ref.read(stitchProvider.notifier).setView(value),
          child: selected
              ? FeltPatch(
                  color: Color.lerp(
                    VintageColors.sage,
                    VintageColors.linenLight,
                    0.3,
                  )!,
                  seed: value.index + 17,
                  padding: EdgeInsets.zero,
                  child: content,
                )
              : Opacity(opacity: 0.7, child: content),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        option(StitchView.outside, '겉에서 보기', Icons.visibility_outlined),
        const SizedBox(width: 4),
        option(StitchView.inside, '안쪽에서 보기', Icons.flip_rounded),
      ],
    );
  }
}

/// 실 색 실패와 땀 간격 슬라이더. 바느질을 정한 변에만 쓴다.
class _ThreadAndSpacing extends ConsumerWidget {
  const _ThreadAndSpacing({required this.stitched});

  /// 고른 대상 가운데 바느질을 정한 변들의 바느질.
  final List<StitchChoice> stitched;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(stitchProvider.notifier);
    final enabled = stitched.isNotEmpty;
    final colors = {for (final c in stitched) c.threadColor};
    final current = colors.length == 1 ? colors.single : null;
    final scales = [
      for (final c in stitched) c.spacingMm / c.style.info.spacingMm,
    ];
    final scale = scales.isEmpty
        ? 1.0
        : (scales.reduce((a, b) => a + b) / scales.length).clamp(
            minSpacingScale,
            maxSpacingScale,
          );
    final styles = {for (final c in stitched) c.style};
    final spacingText = !enabled
        ? '땀 간격'
        : styles.length == 1
        ? '땀 간격 · ${_mm(styles.single.info.spacingMm * scale)}mm'
        : '땀 간격 · 기본의 ${(scale * 100).round()}%';

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('실 색', style: VintageText.label.copyWith(fontSize: 17)),
          if (!enabled) Text('바느질을 먼저 골라 주세요.', style: VintageText.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var i = 0; i < threadColors.length; i++)
                Semantics(
                  button: true,
                  selected: threadColors[i].color == current,
                  label: '${threadColors[i].name} 실',
                  child: Tooltip(
                    message: threadColors[i].name,
                    child: GestureDetector(
                      key: Key('thread-$i'),
                      onTap: enabled
                          ? () => notifier.setThreadColor(threadColors[i].color)
                          : null,
                      child: CustomPaint(
                        size: const Size(34, 44),
                        painter: _SpoolPainter(
                          Color(threadColors[i].color),
                          selected: threadColors[i].color == current,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            spacingText,
            key: const Key('stitch-spacing-label'),
            style: VintageText.label.copyWith(fontSize: 17),
          ),
          Slider(
            key: const Key('stitch-spacing'),
            value: scale.toDouble(),
            min: minSpacingScale,
            max: maxSpacingScale,
            onChanged: enabled ? notifier.setSpacingScale : null,
          ),
        ],
      ),
    );
  }

  static String _mm(double mm) {
    final rounded = (mm * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? '${rounded.round()}'
        : rounded.toStringAsFixed(1);
  }
}

/// 나무 실패에 감긴 실 한 타래.
class _SpoolPainter extends CustomPainter {
  const _SpoolPainter(this.color, {required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
        Paint()..color = VintageColors.dustyRose.withValues(alpha: 0.35),
      );
    }
    final wood = Paint()..color = const Color(0xFFC9A77C);
    final woodEdge = Paint()
      ..color = const Color(0xFF8C6A48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final body = Rect.fromLTRB(w * 0.24, h * 0.2, w * 0.76, h * 0.8);
    // 감긴 실.
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(3)),
      Paint()..color = color,
    );
    final line = Paint()
      ..color = Color.lerp(color, VintageColors.ink, 0.25)!
      ..strokeWidth = 0.8;
    for (var y = body.top + 3; y < body.bottom - 1; y += 3) {
      canvas.drawLine(Offset(body.left, y), Offset(body.right, y - 1.2), line);
    }
    // 위아래 나무 테.
    for (final top in [h * 0.08, h * 0.8]) {
      final rim = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, top, w * 0.72, h * 0.12),
        const Radius.circular(2),
      );
      canvas.drawRRect(rim, wood);
      canvas.drawRRect(rim, woodEdge);
    }
  }

  @override
  bool shouldRepaint(_SpoolPainter old) =>
      old.color != color || old.selected != selected;
}
