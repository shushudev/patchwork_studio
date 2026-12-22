import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/arrange_provider.dart';
import '../providers/project_provider.dart';
import '../providers/sketch_provider.dart';
import '../providers/stitch_provider.dart';
import '../services/storage.dart';

/// 지금 작품이 바뀔 때마다 기기에 저장한다.
///
/// 아무것도 하지 않은 새 작품은 저장하지 않는다. 그래서 저장해 둔 작품을 열 때
/// 잠깐 빈 상태가 되어도 덮어쓰지 않는다.
class Autosave extends ConsumerWidget {
  const Autosave({super.key, required this.child});

  final Widget child;

  static void _save(WidgetRef ref) {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;
    final lines = ref.read(sketchProvider).lines;
    final arrange = ref.read(arrangeProvider);
    final stitches = ref.read(stitchProvider).choices;
    if (lines.isEmpty &&
        arrange.fills.isEmpty &&
        arrange.saved.isEmpty &&
        stitches.isEmpty) {
      return;
    }
    ref
        .read(projectStoreProvider)
        .save(
          SavedProject(
            project: project,
            updatedAt: DateTime.now(),
            lines: lines,
            fills: arrange.fills,
            plans: arrange.saved,
            stitches: stitches,
          ),
        );
    ref.read(storeVersionProvider.notifier).bump();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..listen(currentProjectProvider, (_, _) => _save(ref))
      ..listen(sketchProvider.select((s) => s.lines), (_, _) => _save(ref))
      ..listen(arrangeProvider.select((s) => s.fills), (_, _) => _save(ref))
      ..listen(arrangeProvider.select((s) => s.saved), (_, _) => _save(ref))
      ..listen(stitchProvider.select((s) => s.choices), (_, _) => _save(ref));
    return child;
  }
}
