import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../models/project.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../providers/project_provider.dart';
import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../app/theme/vintage_theme.dart';
import '../../widgets/felt/linen_background.dart';
import '../../services/storage.dart';
import '../../widgets/felt/felt_button.dart';
import 'project_card.dart';
import 'saved_projects_dialog.dart';
import 'project_setup_dialog.dart';

class ProjectPickScreen extends ConsumerWidget {
  const ProjectPickScreen({super.key});

  static const _gap = 26.0;

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    ProjectKind kind,
  ) async {
    final project = await showDialog<Project>(
      context: context,
      barrierColor: VintageColors.ink.withValues(alpha: 0.35),
      builder: (_) => ProjectSetupDialog(kind: kind),
    );
    if (project == null || !context.mounted) return;
    ref.read(currentProjectProvider.notifier).start(project);
    Navigator.of(context).pushNamed(AppRoutes.sketch);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 부직포 디자인은 우선 이 화면에만 입힌다.
    return Theme(
      data: buildVintageTheme(),
      child: Scaffold(
        // 입력 창 키보드가 올라와도 뒤의 카드가 찌그러지지 않게 한다.
        resizeToAvoidBottomInset: false,
        body: LinenBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 28, 40, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: FabricLetters(
                                '오늘은 뭘 만들어 볼까요?',
                                fontSize: 44,
                                seed: 3,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                '마음에 드는 카드를 콕 눌러 보세요.',
                                style: VintageText.handNote.copyWith(
                                  fontSize: 19,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _ContinueButton(),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const bottom = 28.0;
                        // 좁은 화면에서는 두 장씩 놓는다.
                        final columns = constraints.maxWidth < 700 ? 2 : 3;
                        // 글자를 키워도 카드 안 글자가 넘치지 않을 만큼은 높게 둔다.
                        final textScale = MediaQuery.textScalerOf(
                          context,
                        ).scale(1);
                        final minHeight = max(230.0, 140 + 80 * textScale);
                        final fitted =
                            (constraints.maxHeight - bottom - _gap) / 2;
                        return GridView.count(
                          clipBehavior: Clip.none,
                          padding: const EdgeInsets.only(bottom: bottom),
                          crossAxisCount: columns,
                          mainAxisSpacing: _gap,
                          crossAxisSpacing: _gap,
                          childAspectRatio:
                              (constraints.maxWidth - _gap * (columns - 1)) /
                              columns /
                              max(fitted, minHeight),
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
      ),
    );
  }
}

/// 저장해 둔 작품이 있으면 이어서 만들 수 있다.
class _ContinueButton extends ConsumerWidget {
  const _ContinueButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(storeVersionProvider);
    final count = ref.read(projectStoreProvider).count;
    if (count == 0) return const SizedBox();
    return FeltButton(
      key: const Key('continue-projects'),
      label: '이어서 만들기 · $count',
      icon: Icons.history_rounded,
      color: VintageColors.mustard,
      onPressed: () => showSavedProjects(context),
    );
  }
}
