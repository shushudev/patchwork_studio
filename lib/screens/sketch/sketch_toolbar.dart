import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../geometry/bezier.dart';
import '../../geometry/segment.dart';
import '../../geometry/shapes.dart';
import '../../providers/project_provider.dart';
import '../../providers/sketch_provider.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/felt/felt_dialog.dart';
import '../../widgets/felt/felt_patch.dart';
import 'divide_dialog.dart';

class SketchToolbar extends ConsumerWidget {
  const SketchToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sketch = ref.watch(sketchProvider);
    final notifier = ref.read(sketchProvider.notifier);

    return SizedBox(
      width: 108,
      child: FeltPanel(
        seed: 41,
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _ToolButton(
                label: '연필',
                icon: const Icon(Icons.edit_rounded),
                selected: sketch.tool == SketchTool.pencil,
                onTap: () => notifier.selectTool(SketchTool.pencil),
              ),
              _ToolButton(
                label: '곡선 펜',
                icon: const Icon(Icons.draw_rounded),
                selected: sketch.tool == SketchTool.pen,
                onTap: () => notifier.selectTool(SketchTool.pen),
              ),
              _ToolButton(
                label: '도형',
                icon: const Icon(Icons.category_outlined),
                selected: sketch.tool == SketchTool.shape,
                onTap: () => _pickShape(context, ref),
              ),
              _ToolButton(
                label: '고치기',
                icon: const Icon(Icons.open_with_rounded),
                selected: sketch.tool == SketchTool.edit,
                onTap: () => notifier.selectTool(SketchTool.edit),
              ),
              _ToolButton(
                label: '지우개',
                icon: const CustomPaint(
                  size: Size.square(24),
                  painter: _EraserIconPainter(),
                ),
                selected: sketch.tool == SketchTool.eraser,
                onTap: () => notifier.selectTool(SketchTool.eraser),
              ),
              const Divider(color: AppColors.line, indent: 12, endIndent: 12),
              _ToolButton(
                label: '되돌리기',
                icon: const Icon(Icons.undo_rounded),
                onTap: sketch.canUndo ? notifier.undo : null,
              ),
              _ToolButton(
                label: '다시 하기',
                icon: const Icon(Icons.redo_rounded),
                onTap: sketch.canRedo ? notifier.redo : null,
              ),
              const Divider(color: AppColors.line, indent: 12, endIndent: 12),
              _ToolButton(
                label: '격자',
                icon: const Icon(Icons.grid_on_rounded),
                selected: sketch.showGrid,
                onTap: notifier.toggleGrid,
              ),
              _ToolButton(
                label: '똑같이 나누기',
                icon: const Icon(Icons.window_rounded),
                onTap: () => _divide(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _divide(BuildContext context, WidgetRef ref) async {
  final project = ref.read(currentProjectProvider);
  if (project == null) return;
  final lines = await showDialog<List<Segment>>(
    context: context,
    builder: (_) => DivideDialog(
      project: project,
      hasLines: ref.read(sketchProvider).lines.isNotEmpty,
    ),
  );
  if (lines != null) ref.read(sketchProvider.notifier).replaceLines(lines);
}

Future<void> _pickShape(BuildContext context, WidgetRef ref) async {
  final current = ref.read(sketchProvider).shape;
  final picked = await showDialog<ShapeKind>(
    context: context,
    builder: (context) => FeltDialog(
      title: '어떤 도형을 놓을까요?',
      seed: 23,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('그만둘래요'),
        ),
      ],
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final kind in ShapeKind.values)
            _ShapeChoice(
              kind: kind,
              selected: kind == current,
              onTap: () => Navigator.of(context).pop(kind),
            ),
        ],
      ),
    ),
  );
  if (picked != null) ref.read(sketchProvider.notifier).selectShape(picked);
}

class _ShapeChoice extends StatelessWidget {
  const _ShapeChoice({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final ShapeKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 92,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.pink : AppColors.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line, width: 1.5),
        ),
        child: Column(
          children: [
            CustomPaint(
              size: const Size.square(48),
              painter: _ShapeIconPainter(kind),
            ),
            const SizedBox(height: 6),
            Text(kind.label),
          ],
        ),
      ),
    );
  }
}

class _ShapeIconPainter extends CustomPainter {
  const _ShapeIconPainter(this.kind);

  final ShapeKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final box = shapeBoxAround(
      kind,
      Point(size.width / 2, size.height / 2),
      size.shortestSide * 0.9,
    );
    final path = Path();
    for (final (i, s) in flattenPath(
      shapeAnchors(kind, box),
      closed: true,
      tolerance: 0.2,
    ).indexed) {
      if (i == 0) path.moveTo(s.start.x, s.start.y);
      path.lineTo(s.end.x, s.end.y);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = AppColors.butter);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.pencil
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ShapeIconPainter old) => old.kind != kind;
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final Widget icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      width: double.infinity,
      height: 64,
      child: Padding(
        // 고른 도구의 부직포 칩에서도 글씨가 실 땀 안쪽에 들어오게 한다.
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTheme(
              data: const IconThemeData(color: AppColors.pencil),
              child: icon,
            ),
            const SizedBox(height: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: VintageText.label.copyWith(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // 고른 도구는 작은 부직포 조각을 덧댄 것처럼 보인다.
          child: selected
              ? FeltPatch(
                  color: Color.lerp(
                    VintageColors.dustyRose,
                    VintageColors.linenLight,
                    0.3,
                  )!,
                  seed: label.hashCode % 991,
                  padding: EdgeInsets.zero,
                  child: content,
                )
              : content,
        ),
      ),
    );
  }
}

/// 비스듬히 놓인 지우개.
class _EraserIconPainter extends CustomPainter {
  const _EraserIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = AppColors.pencil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-pi / 4);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 22, height: 12),
      const Radius.circular(3),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.card);
    canvas.drawRRect(body, outline);
    canvas.drawLine(const Offset(-3, -6), const Offset(-3, 6), outline);
  }

  @override
  bool shouldRepaint(_EraserIconPainter oldDelegate) => false;
}
