import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../geometry/segment.dart';
import '../../providers/project_provider.dart';
import '../../providers/sketch_provider.dart';
import 'divide_dialog.dart';

class SketchToolbar extends ConsumerWidget {
  const SketchToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sketch = ref.watch(sketchProvider);
    final notifier = ref.read(sketchProvider.notifier);

    return Container(
      width: 96,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Column(
          children: [
            _ToolButton(
              label: '연필',
              icon: const Icon(Icons.edit_rounded),
              selected: sketch.tool == SketchTool.pencil,
              onTap: () => notifier.selectTool(SketchTool.pencil),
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
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: Material(
          color: selected ? AppColors.pink : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: double.infinity,
              height: 70,
              child: Padding(
                padding: const EdgeInsets.all(6),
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
                        child: Text(label),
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
