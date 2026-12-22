import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../models/piece.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/project_provider.dart';
import '../../widgets/paper_background.dart';
import '../../widgets/screen_header.dart';
import '../../app/theme/vintage_colors.dart';
import '../../widgets/felt/felt_button.dart';
import 'pattern_painter.dart';
import 'pattern_pdf_button.dart';

/// 선으로 나뉜 조각마다 번호와 실제 크기를 보여 주는 화면.
class PatternScreen extends ConsumerStatefulWidget {
  const PatternScreen({super.key});

  @override
  ConsumerState<PatternScreen> createState() => _PatternScreenState();
}

class _PatternScreenState extends ConsumerState<PatternScreen> {
  bool _withSeam = false;

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const Scaffold();
    final layout = ref.watch(piecesProvider);

    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Column(
              children: [
                ScreenHeader(
                  backLabel: '밑그림 고치기',
                  project: project,
                  actions: [
                    FeltButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.arrange),
                      icon: Icons.checkroom_rounded,
                      label: '천 대 보기',
                      color: VintageColors.sage,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            key: const Key('pattern-paper'),
                            size: Size.infinite,
                            painter: PatternPainter(
                              frame: Size(project.widthCm, project.heightCm),
                              pieces: layout.pieces,
                              looseEdges: layout.looseEdges,
                              withSeam: _withSeam,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      _PiecePanel(
                        layout: layout,
                        withSeam: _withSeam,
                        onSeamChanged: (v) => setState(() => _withSeam = v),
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

class _PiecePanel extends StatelessWidget {
  const _PiecePanel({
    required this.layout,
    required this.withSeam,
    required this.onSeamChanged,
  });

  final PieceLayout layout;
  final bool withSeam;
  final ValueChanged<bool> onSeamChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pieces = layout.pieces;

    return SizedBox(
      width: 300,
      child: FeltPanel(
        seed: 61,
        padding: const EdgeInsets.fromLTRB(24, 24, 22, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('조각 ${pieces.length}개', style: text.titleLarge),
            const SizedBox(height: 4),
            Text(
              '조각마다 번호와 크기를 붙였어요.',
              style: text.bodyMedium?.copyWith(color: AppColors.pencilLight),
            ),
            const SizedBox(height: 8),
            Material(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(8),
              child: SwitchListTile(
                key: const Key('seam-switch'),
                value: withSeam,
                onChanged: onSeamChanged,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                title: Text(
                  '시접 ${seamAllowanceCm}cm 포함',
                  style: text.bodyLarge,
                ),
              ),
            ),
            if (layout.looseEdges.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '어디에도 닿지 않은 선이 있어요. 빨간 점선은 조각을 나누지 않아요.',
                style: text.bodyMedium?.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: pieces.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.line),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      _NumberBadge(pieces[i].number),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          pieces[i].sizeLabel(withSeam: withSeam),
                          style: text.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const PatternPdfButton(),
          ],
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge(this.number);

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.paper,
        border: Border.all(color: AppColors.pencil, width: 1.5),
      ),
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            '$number',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
