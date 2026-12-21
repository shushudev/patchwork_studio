import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../widgets/paper_background.dart';
import 'project_card.dart';
import 'project_setup_dialog.dart';

class ProjectPickScreen extends ConsumerWidget {
  const ProjectPickScreen({super.key});

  static const _gap = 22.0;

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    ProjectKind kind,
  ) async {
    final project = await showDialog<Project>(
      context: context,
      builder: (_) => ProjectSetupDialog(kind: kind),
    );
    if (project == null || !context.mounted) return;
    ref.read(currentProjectProvider.notifier).start(project);
    Navigator.of(context).pushNamed(AppRoutes.sketch);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      // 입력 창 키보드가 올라와도 뒤의 카드가 찌그러지지 않게 한다.
      resizeToAvoidBottomInset: false,
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(40, 28, 40, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('오늘은 뭘 만들어 볼까요?', style: text.headlineLarge),
                const SizedBox(height: 4),
                Text('마음에 드는 카드를 콕 눌러 보세요.', style: text.bodyLarge),
                const SizedBox(height: 22),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const bottom = 28.0;
                      final fitted =
                          (constraints.maxHeight - bottom - _gap) / 2;
                      return GridView.count(
                        clipBehavior: Clip.none,
                        padding: const EdgeInsets.only(bottom: bottom),
                        crossAxisCount: 3,
                        mainAxisSpacing: _gap,
                        crossAxisSpacing: _gap,
                        childAspectRatio:
                            (constraints.maxWidth - _gap * 2) /
                            3 /
                            max(fitted, 230),
                        children: [
                          for (final kind in ProjectKind.values)
                            ProjectCard(
                              kind: kind,
                              onTap: () => _pick(context, ref, kind),
                            ),
                        ],
                      );
                    },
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
