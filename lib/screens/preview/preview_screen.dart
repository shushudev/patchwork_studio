import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../models/fabric_needs.dart';
import '../../models/project.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/stitch_provider.dart';
import '../../services/export.dart';
import '../../services/texture_cache.dart';
import '../../widgets/fabric_painter.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/felt/felt_patch.dart';
import '../../widgets/paper_background.dart';
import '../../widgets/screen_header.dart';
import '../stitch/stitch_screen.dart' show pieceLabel;
import '../pattern/pattern_pdf_button.dart';
import 'preview_painter.dart';

/// 천을 잇고 꿰맨 완성 모습을 책상·침대·식탁 위에 놓아 보는 화면.
class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key});

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen>
    with SingleTickerProviderStateMixin {
  final _captureKey = GlobalKey();
  var _backdrop = PreviewBackdrop.desk;
  final _textures = <String, ui.Image>{};
  var _sharing = false;

  /// 바늘이 지나가듯 실 땀이 차례로 나타난다.
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();

  @override
  void initState() {
    super.initState();
    loadTexturesInto(
      [Textures.felt, Textures.linen, Textures.fabrics.first],
      _textures,
      () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  void _pick(PreviewBackdrop backdrop) {
    if (backdrop == _backdrop) return;
    setState(() => _backdrop = backdrop);
    _reveal.forward(from: 0);
  }

  Future<void> _share(Project project) async {
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;
    setState(() => _sharing = true);
    try {
      _reveal.value = 1;
      await WidgetsBinding.instance.endOfFrame;
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (png == null) return;
      await ref
          .read(exportServiceProvider)
          .share(
            png.buffer.asUint8List(),
            fileName: '${project.name}.png',
            mimeType: 'image/png',
            text: '조각조각으로 만든 ${project.name}',
          );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('그림을 내보내지 못했어요. 다시 한 번 눌러 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const Scaffold();
    final pieces = ref.watch(piecesProvider).pieces;
    final fills = ref.watch(arrangeProvider.select((s) => s.fills));
    final drawer = ref.watch(fabricDrawerProvider);
    final edges = ref.watch(edgesProvider);
    final choices = ref.watch(stitchProvider.select((s) => s.choices));

    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Column(
              children: [
                ScreenHeader(backLabel: '바느질 정하기', project: project),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: RepaintBoundary(
                            key: _captureKey,
                            child: CustomPaint(
                              key: const Key('preview-stage'),
                              size: Size.infinite,
                              painter: PreviewPainter(
                                backdrop: _backdrop,
                                frame: Size(project.widthCm, project.heightCm),
                                pieces: pieces,
                                fills: {
                                  for (final piece in pieces)
                                    if (fills[piece.key] case final placement?)
                                      if (drawer.byId(placement.fabricId)
                                          case final fabric?)
                                        piece.key: (
                                          fabric: fabric,
                                          placement: placement,
                                        ),
                                },
                                images: drawer.images,
                                edges: edges,
                                choices: choices,
                                progress: _reveal,
                                textures: _textures,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      SizedBox(
                        width: 320,
                        child: FeltPanel(
                          seed: 91,
                          padding: const EdgeInsets.fromLTRB(22, 20, 16, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                '어디에 놓아 볼까요?',
                                style: VintageText.heading,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  for (final backdrop in PreviewBackdrop.values)
                                    Expanded(
                                      child: _BackdropChip(
                                        backdrop: backdrop,
                                        selected: backdrop == _backdrop,
                                        onTap: () => _pick(backdrop),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              const Text('필요한 천', style: VintageText.heading),
                              Text(
                                '시접 0.7cm와 자투리 15%를 더한 대략적인 양이에요.',
                                style: VintageText.bodySmall,
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: _FabricNeedsList(
                                  needs: fabricNeeds(pieces, fills),
                                  empty: pieces
                                      .where((p) => !fills.containsKey(p.key))
                                      .length,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const PatternPdfButton(),
                              const SizedBox(height: 8),
                              FeltButton(
                                key: const Key('preview-share'),
                                label: _sharing ? '그림 만드는 중…' : '이미지로 저장·공유',
                                icon: Icons.ios_share_rounded,
                                color: VintageColors.sage,
                                onPressed: _sharing
                                    ? null
                                    : () => _share(project),
                              ),
                            ],
                          ),
                        ),
                      ),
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

class _BackdropChip extends StatelessWidget {
  const _BackdropChip({
    required this.backdrop,
    required this.selected,
    required this.onTap,
  });

  final PreviewBackdrop backdrop;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      height: 68,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(backdrop.icon, color: VintageColors.ink),
          const SizedBox(height: 2),
          Text(backdrop.label, style: VintageText.label.copyWith(fontSize: 16)),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        key: Key('backdrop-${backdrop.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: selected
            ? FeltPatch(
                color: Color.lerp(
                  VintageColors.mustard,
                  VintageColors.linenLight,
                  0.4,
                )!,
                seed: backdrop.index + 30,
                padding: EdgeInsets.zero,
                child: content,
              )
            : Opacity(opacity: 0.75, child: content),
      ),
    );
  }
}

class _FabricNeedsList extends ConsumerWidget {
  const _FabricNeedsList({required this.needs, required this.empty});

  final List<FabricNeed> needs;

  /// 천을 안 놓은 조각 수.
  final int empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drawer = ref.watch(fabricDrawerProvider);
    return ListView(
      children: [
        for (final need in needs)
          if (drawer.byId(need.fabricId) case final fabric?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  FabricSwatch(fabric: fabric, size: 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fabric.name, style: VintageText.body),
                        Text(
                          '${need.pieceNumbers.map(pieceLabel).join()} · '
                          '약 ${need.withWasteCm2.round()}cm²',
                          style: VintageText.bodySmall,
                        ),
                        Text(
                          '${need.squareSideCm} × ${need.squareSideCm}cm 한 장이면 넉넉해요',
                          style: VintageText.handNote.copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        if (empty > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '아직 천을 안 놓은 조각이 $empty개 있어요. 무명천으로 보여 드려요.',
              style: VintageText.handNote.copyWith(fontSize: 16),
            ),
          ),
      ],
    );
  }
}
