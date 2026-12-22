import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/project_provider.dart';
import '../../services/image_import.dart';
import '../../widgets/fabric_painter.dart';
import '../../widgets/paper_background.dart';
import '../../widgets/screen_header.dart';
import '../fabric_drawer/add_fabric_screen.dart';
import '../../app/theme/vintage_colors.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/felt/felt_dialog.dart';
import 'arrange_canvas.dart';
import 'plan_bar.dart';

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
      null => '아래 천을 조각으로 쏙 끌어다 놓아 보세요. 채운 조각을 누르면 다시 맞출 수 있어요.',
      emptyFabricId => '비울 조각을 톡 눌러 보세요.',
      final id =>
        '${ref.watch(fabricDrawerProvider).byId(id)?.name ?? ''} 천을 넣을 조각을 톡 눌러 보세요.',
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
                    const SizedBox(width: 8),
                    FeltButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.stitch),
                      icon: Icons.gesture_rounded,
                      label: '바느질 정하기',
                      color: VintageColors.sage,
                    ),
                  ],
                ),
                Expanded(child: ArrangeCanvas(project: project)),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        hint,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const PlanBar(),
                  ],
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
    final fabrics = ref.watch(fabricDrawerProvider).all;
    return SizedBox(
      height: 136,
      child: FeltPanel(
        seed: 83,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          children: [
            const _AddFabricTile(),
            _TrayItem(
              id: emptyFabricId,
              name: '비우기',
              selected: selected == emptyFabricId,
              swatch: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.line, width: 1.5),
                ),
                child: const Icon(
                  Icons.layers_clear_rounded,
                  color: AppColors.pencilLight,
                ),
              ),
            ),
            for (final fabric in fabrics)
              _TrayItem(
                id: fabric.id,
                name: fabric.name,
                selected: selected == fabric.id,
                swatch: FabricSwatch(fabric: fabric),
                onLongPress: fabric.isPhoto
                    ? () => _confirmRemove(context, ref, fabric.id, fabric.name)
                    : null,
              ),
          ],
        ),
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
    this.onLongPress,
  });

  final String id;
  final String name;
  final bool selected;
  final Widget swatch;

  /// 내가 넣은 천만 길게 눌러 뺄 수 있다.
  final VoidCallback? onLongPress;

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
              borderRadius: BorderRadius.circular(10),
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
        onLongPress: onLongPress,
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
              borderRadius: BorderRadius.circular(8),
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

Future<void> _confirmRemove(
  BuildContext context,
  WidgetRef ref,
  String id,
  String name,
) async {
  final remove = await showFeltConfirm(
    context,
    title: '$name 천을 뺄까요?',
    message: '서랍에서 빼면 이 천을 놓은 조각은 비워져요.',
    confirmLabel: '뺄래요',
    keepLabel: '그냥 둘래요',
    seed: 44,
  );
  if (remove != true) return;
  final arrange = ref.read(arrangeProvider);
  if (arrange.selectedId == id) ref.read(arrangeProvider.notifier).select(id);
  ref.read(fabricDrawerProvider.notifier).remove(id);
}

/// 사진을 찍거나 사진첩에서 골라 새 천을 넣는 칸.
class _AddFabricTile extends ConsumerWidget {
  const _AddFabricTile();

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('사진 찍기'),
                onTap: () => Navigator.of(context).pop(PhotoSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('사진첩에서 고르기'),
                subtitle: const Text('인터넷에서 본 원단은 사진첩에 저장하거나 화면을 캡처해서 골라 주세요.'),
                onTap: () => Navigator.of(context).pop(PhotoSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    final Uint8List? photo;
    try {
      photo = await ref.read(photoPickerProvider).pick(source);
    } on PlatformException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('사진을 가져오지 못했어요. 설정에서 카메라와 사진 접근을 허락해 주세요.'),
          ),
        );
      }
      return;
    }
    if (photo == null || !context.mounted) return;

    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => AddFabricScreen(photo: photo!)),
    );
    if (id != null) ref.read(arrangeProvider.notifier).select(id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      label: '천 추가',
      child: GestureDetector(
        onTap: () => _add(context, ref),
        child: SizedBox(
          width: 92,
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.pink.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.pencil, width: 1.5),
                ),
                child: const Icon(
                  Icons.add_a_photo_rounded,
                  color: AppColors.pencil,
                ),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '천 추가',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
