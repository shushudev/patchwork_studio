import 'package:flutter/material.dart';

import '../models/project.dart';

/// 화면 위쪽 줄: 돌아가기, 프로젝트 이름과 크기, 다음으로 가는 버튼.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.backLabel,
    required this.project,
    this.actions = const [],
  });

  final String backLabel;
  final Project project;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
          label: Text(backLabel),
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
        for (final action in actions) ...[const SizedBox(width: 16), action],
      ],
    );
  }
}
