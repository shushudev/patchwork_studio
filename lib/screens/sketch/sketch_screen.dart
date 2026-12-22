import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../geometry/snap.dart';
import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../providers/sketch_provider.dart';
import '../../app/theme/vintage_colors.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/felt/felt_dialog.dart';
import '../../widgets/paper_background.dart';
import '../../widgets/screen_header.dart';
import 'pen_tool.dart';
import 'sketch_canvas.dart';
import 'sketch_toolbar.dart';

/// 바깥 틀 안에 조각 나눌 선을 그리는 화면.
class SketchScreen extends ConsumerStatefulWidget {
  const SketchScreen({super.key});

  @override
  ConsumerState<SketchScreen> createState() => _SketchScreenState();
}

class _SketchScreenState extends ConsumerState<SketchScreen> {
  /// 곡선을 그리는 동안 아래쪽에 띄울 두 버튼.
  final _draft = ValueNotifier<PenDraftActions?>(null);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showFeltConfirm(
      context,
      title: '그리던 밑그림이 있어요',
      message: '지금 나가면 그린 선이 사라져요. 정말 나갈까요?',
      confirmLabel: '나갈래요',
      keepLabel: '계속 그릴래요',
      seed: 12,
    );
    if (leave == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
                  ScreenHeader(
                    backLabel: '다른 작품 고르기',
                    project: project,
                    actions: [
                      FeltButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed(AppRoutes.pattern),
                        icon: Icons.content_cut_rounded,
                        label: '조각 나누기',
                        color: VintageColors.sage,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: [
                        const SketchToolbar(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SketchCanvas(
                            project: project,
                            draftActions: _draft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // 안내 줄은 높이가 늘 같아서, 버튼이 나타나도 종이 크기가 바뀌지 않는다.
                  SizedBox(
                    height: 58,
                    child: ValueListenableBuilder(
                      valueListenable: _draft,
                      builder: (context, actions, _) => actions == null
                          ? Center(child: _Hint(project: project))
                          : _PenActions(actions: actions),
                    ),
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

class _Hint extends ConsumerWidget {
  const _Hint({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sketch = ref.watch(sketchProvider);
    final step = formatCm(gridStepFor(project.widthCm, project.heightCm));
    final hint = switch (sketch.tool) {
      SketchTool.eraser => '지우고 싶은 선을 쓱쓱 문질러 보세요.',
      SketchTool.pen => '톡 누르면 꺾인 점, 누른 채 끌면 둥근 점이 생겨요. 첫 점을 누르면 닫혀요.',
      SketchTool.shape =>
        '종이 위에서 끌면 ${sketch.shape.label}이(가) 그 크기로 놓여요. 톡 누르면 알맞은 크기로 놓여요.',
      SketchTool.edit => '선을 눌러 고르고, 점(■)이나 손잡이(●)를 끌어 고쳐 보세요.',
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

/// 곡선을 그리는 동안의 두 버튼.
class _PenActions extends StatelessWidget {
  const _PenActions({required this.actions});

  final PenDraftActions actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            '첫 점을 누르면 닫혀요.',
            style: Theme.of(context).textTheme.bodyLarge,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 16),
        FeltButton(
          label: '한 점 지우기',
          icon: Icons.backspace_outlined,
          color: VintageColors.kraftDeep,
          onPressed: actions.removeLast,
        ),
        const SizedBox(width: 12),
        FeltButton(
          label: '다 그렸어요',
          icon: Icons.check_rounded,
          color: VintageColors.sage,
          onPressed: actions.finish,
        ),
      ],
    );
  }
}
