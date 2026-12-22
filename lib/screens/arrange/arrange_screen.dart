import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../models/fabric.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/project_provider.dart';
import '../../widgets/fabric_painter.dart';
import '../../widgets/paper_background.dart';
import '../../widgets/screen_header.dart';
import 'arrange_canvas.dart';

/// 조각마다 천을 대 보는 화면.
class ArrangeScreen extends ConsumerWidget {
  const ArrangeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const Scaffold();
    final arrange = ref.watch(arrangeProvider);
    final notifier = ref.read(arrangeProvider.notifier);
    final selected = arrange.selectedId;
    final hint = switch (selected) {
      null => '아래 천을 조각으로 쏙 끌어다 놓아 보세요. 천을 골라 조각을 톡 눌러도 돼요.',
      emptyFabricId => '비울 조각을 톡 눌러 보세요.',
      final id => '${fabricsById[id]?.name ?? ''} 천을 넣을 조각을 톡 눌러 보세요.',
    };

    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Column(
              children: [
                ScreenHeader(
                  backLabel: '도안 보기',
                  project: project,
                  actions: [
                    IconButton(
                      tooltip: '되돌리기',
                      onPressed: arrange.canUndo ? notifier.undo : null,
                      icon: const Icon(Icons.undo_rounded),
                    ),
                    IconButton(
                      tooltip: '다시 하기',
                      onPressed: arrange.canRedo ? notifier.redo : null,
                      icon: const Icon(Icons.redo_rounded),
                    ),
                  ],
                ),
                Expanded(child: ArrangeCanvas(project: project)),
                Text(
                  hint,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const _FabricTray(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FabricTray extends ConsumerWidget {
  const _FabricTray();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(arrangeProvider.select((s) => s.selectedId));
    return Container(
      height: 128,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        children: [
          _TrayItem(
            id: emptyFabricId,
            name: '비우기',
            selected: selected == emptyFabricId,
            swatch: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line, width: 1.5),
              ),
              child: const Icon(
                Icons.layers_clear_rounded,
                color: AppColors.pencilLight,
              ),
            ),
          ),
          for (final fabric in builtInFabrics)
            _TrayItem(
              id: fabric.id,
              name: fabric.name,
              selected: selected == fabric.id,
              swatch: FabricSwatch(fabric: fabric),
            ),
        ],
      ),
    );
  }
}

/// 톡 누르면 고르고, 길게 끌면 조각으로 옮길 수 있는 천 한 장.
class _TrayItem extends ConsumerWidget {
  const _TrayItem({
    required this.id,
    required this.name,
    required this.selected,
    required this.swatch,
  });

  final String id;
  final String name;
  final bool selected;
  final Widget swatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tile = SizedBox(
      width: 92,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.pencil : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: swatch,
          ),
          const SizedBox(height: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(name, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: GestureDetector(
        onTap: () => ref.read(arrangeProvider.notifier).select(id),
        child: Draggable<String>(
          data: id,
          // 옆으로 밀면 천 서랍이 넘어가고, 위로 끌면 천이 따라온다.
          affinity: Axis.vertical,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: Transform.translate(
            offset: const Offset(-36, -36),
            child: Material(
              color: Colors.transparent,
              elevation: 6,
              borderRadius: BorderRadius.circular(18),
              child: Transform.rotate(angle: -0.08, child: swatch),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.4, child: tile),
          child: tile,
        ),
      ),
    );
  }
}
