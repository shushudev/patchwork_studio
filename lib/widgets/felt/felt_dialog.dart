import 'package:flutter/material.dart';

import '../../app/theme/vintage_text.dart';
import 'fabric_letters.dart';
import 'felt_button.dart';

/// 밝은 부직포 판을 꿰매 붙인 창. 제목은 천 글씨, 아래에 버튼들.
class FeltDialog extends StatelessWidget {
  const FeltDialog({
    super.key,
    required this.title,
    required this.child,
    required this.actions,
    this.seed = 0,
    this.maxWidth = 520,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final int seed;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: FeltPanel(
        seed: seed,
        padding: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          // 키보드가 올라오거나 글자가 커져도 버튼은 늘 보이도록 내용만 스크롤한다.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: FabricLetters(
                            title,
                            fontSize: 30,
                            seed: seed + 9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      child,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 12, 32, 24),
                // 자리가 모자라면 버튼을 위아래로 놓는다.
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  children: actions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 예/아니오를 묻는 부직포 창. [confirmLabel]을 누르면 true.
/// 권하는 쪽([keepLabel])이 부직포 버튼, 되돌리기 어려운 쪽이 글자 버튼이다.
Future<bool?> showFeltConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String keepLabel,
  int seed = 0,
}) => showDialog<bool>(
  context: context,
  builder: (context) => FeltDialog(
    title: title,
    seed: seed,
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: Text(confirmLabel),
      ),
      FeltButton(
        label: keepLabel,
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
    child: Text(message, style: VintageText.body),
  ),
);
