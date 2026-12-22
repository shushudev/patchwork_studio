import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/sketch_provider.dart';
import '../../providers/stitch_provider.dart';
import '../../services/storage.dart';
import '../../widgets/felt/felt_dialog.dart';
import '../../widgets/felt/sewn_label.dart';

/// 저장해 둔 작품을 다시 연다. 밑그림·천 배치·배치안·바느질을 모두 되살린다.
void openSavedProject(WidgetRef ref, SavedProject saved) {
  // 작품을 먼저 바꾸면 나머지가 빈 상태로 돌아가고, 그 위에 되살린다.
  ref.read(currentProjectProvider.notifier).start(saved.project);
  ref.read(sketchProvider.notifier).restore(saved.lines);
  ref.read(arrangeProvider.notifier).restore(saved.fills, saved.plans);
  ref.read(stitchProvider.notifier).restore(saved.stitches);
}

String _when(DateTime time) {
  final now = DateTime.now();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(time.year, time.month, time.day)).inDays;
  final clock = '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  return switch (days) {
    0 => '오늘 $clock',
    1 => '어제 $clock',
    _ => '${time.month}월 ${time.day}일',
  };
}

/// 저장해 둔 작품 목록. 고르면 밑그림 화면으로 간다.
Future<void> showSavedProjects(BuildContext context) => showDialog<void>(
  context: context,
  barrierColor: VintageColors.ink.withValues(alpha: 0.35),
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      ref.watch(storeVersionProvider);
      final store = ref.read(projectStoreProvider);
      final projects = store.projects();
      return FeltDialog(
        title: '이어서 만들기',
        seed: 71,
        maxWidth: 620,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기'),
          ),
        ],
        child: projects.isEmpty
            ? Text(
                '아직 저장한 작품이 없어요.',
                style: VintageText.handNote.copyWith(fontSize: 19),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final saved in projects)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Material(
                        color: VintageColors.linenLight,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          key: Key('saved-${saved.project.id}'),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            openSavedProject(ref, saved);
                            Navigator.of(context)
                              ..pop()
                              ..pushNamed(AppRoutes.sketch);
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        saved.project.name,
                                        style: VintageText.heading.copyWith(
                                          fontSize: 19,
                                        ),
                                      ),
                                      Text(
                                        '${saved.project.kind.label} · '
                                        '조각 선 ${saved.lines.length}개 · '
                                        '${_when(saved.updatedAt)}',
                                        style: VintageText.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                SewnLabel(
                                  seed: saved.project.id.hashCode,
                                  child: Text(
                                    saved.project.sizeLabel,
                                    style: VintageText.label,
                                  ),
                                ),
                                IconButton(
                                  key: Key('delete-${saved.project.id}'),
                                  tooltip: '${saved.project.name} 지우기',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                  onPressed: () async {
                                    final remove = await showFeltConfirm(
                                      context,
                                      title: '이 작품을 지울까요?',
                                      message:
                                          '${saved.project.name}을(를) 지우면 되돌릴 수 없어요.',
                                      confirmLabel: '지울래요',
                                      keepLabel: '그냥 둘래요',
                                      seed: 72,
                                    );
                                    if (remove != true) return;
                                    store.delete(saved.project.id);
                                    ref
                                        .read(storeVersionProvider.notifier)
                                        .bump();
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      );
    },
  ),
);
