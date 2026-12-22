import 'package:flutter/material.dart';

import '../app/theme/vintage_colors.dart';
import '../app/theme/vintage_text.dart';
import '../models/project.dart';
import 'felt/fabric_letters.dart';
import 'felt/sewn_label.dart';

/// 화면 위쪽 줄: 돌아가기, 프로젝트 이름(천 글씨)과 크기 라벨, 다음으로 가는 버튼.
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
    return Row(
      children: [
        _BackTab(
          label: backLabel,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: FabricLetters(project.name, fontSize: 30, seed: 7),
            ),
          ),
        ),
        const SizedBox(width: 14),
        SewnLabel(
          seed: 2,
          child: Text(
            project.sizeLabel,
            style: VintageText.label.copyWith(fontSize: 17),
          ),
        ),
        for (final action in actions) ...[const SizedBox(width: 16), action],
      ],
    );
  }
}

/// 손글씨로 적은 "← 돌아가기" 쪽지.
class _BackTab extends StatelessWidget {
  const _BackTab({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.arrow_back_rounded,
                color: VintageColors.inkSoft,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: VintageText.label.copyWith(color: VintageColors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
