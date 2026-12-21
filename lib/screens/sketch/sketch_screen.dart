import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../geometry/snap.dart';
import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../providers/sketch_provider.dart';
import '../../widgets/paper_background.dart';
import 'sketch_canvas.dart';
import 'sketch_toolbar.dart';

/// 바깥 틀 안에 조각 나눌 선을 그리는 화면.
class SketchScreen extends ConsumerWidget {
  const SketchScreen({super.key});

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('그리던 밑그림이 있어요'),
        content: const Text('지금 나가면 그린 선이 사라져요. 정말 나갈까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('나갈래요'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('계속 그릴래요'),
          ),
        ],
      ),
    );
    if (leave == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const Scaffold();
    final hasLines = ref.watch(
      sketchProvider.select((sketch) => sketch.lines.isNotEmpty),
    );

    return PopScope(
      canPop: !hasLines,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(context);
      },
      child: Scaffold(
        body: PaperBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Column(
                children: [
                  _Header(project: project),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: [
                        const SketchToolbar(),
                        const SizedBox(width: 12),
                        Expanded(child: SketchCanvas(project: project)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _Hint(project: project),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('다른 작품 고르기'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            project.name,
            style: text.headlineSmall,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 14),
        Text(project.sizeLabel, style: text.bodyLarge),
      ],
    );
  }
}

class _Hint extends ConsumerWidget {
  const _Hint({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sketch = ref.watch(sketchProvider);
    final step = formatCm(gridStepFor(project.widthCm, project.heightCm));
    final hint = switch (sketch.tool) {
      SketchTool.eraser => '지우고 싶은 선을 쓱쓱 문질러 보세요.',
      SketchTool.pencil when sketch.lines.isEmpty =>
        '틀 안에 조각 나눌 선을 쓱 그어 보세요. 반듯하게 펴 드릴게요.',
      SketchTool.pencil => '선 끝을 틀이나 다른 선 가까이에 대면 착 붙어요.',
    };
    return Text(
      sketch.showGrid ? '$hint  ·  격자 한 칸은 ${step}cm' : hint,
      style: Theme.of(context).textTheme.bodyLarge,
      textAlign: TextAlign.center,
    );
  }
}
