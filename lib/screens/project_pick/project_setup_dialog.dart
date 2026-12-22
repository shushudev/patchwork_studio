import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/project.dart';
import '../../app/theme/vintage_text.dart';
import '../../widgets/cm_field.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/felt_button.dart';

/// 이름과 크기를 적는 창. 다 적으면 [Project]를 돌려준다.
class ProjectSetupDialog extends StatefulWidget {
  const ProjectSetupDialog({super.key, required this.kind});

  final ProjectKind kind;

  @override
  State<ProjectSetupDialog> createState() => _ProjectSetupDialogState();
}

class _ProjectSetupDialogState extends State<ProjectSetupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _width = _sizeController(widget.kind.widthCm);
  late final _height = _sizeController(widget.kind.heightCm);

  static TextEditingController _sizeController(double? cm) =>
      TextEditingController(text: cm == null ? '' : formatCm(cm));

  @override
  void dispose() {
    _name.dispose();
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _name.text.trim();
    Navigator.of(context).pop(
      Project(
        name: name.isEmpty ? widget.kind.defaultName : name,
        kind: widget.kind,
        widthCm: double.parse(_width.text),
        heightCm: double.parse(_height.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Dialog(
      // 밝은 부직포 판을 꿰매 붙인 창.
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: FeltPanel(
        seed: widget.kind.index + 50,
        padding: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          // 키보드가 올라와도 버튼은 늘 보이도록 입력 칸만 스크롤한다.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: FabricLetters(
                              widget.kind == ProjectKind.custom
                                  ? '어떤 크기로 만들까요?'
                                  : '${widget.kind.label}, 좋아요!',
                              fontSize: 30,
                              seed: widget.kind.index + 9,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '이름을 붙이고 크기를 정해 주세요.',
                          style: VintageText.handNote,
                        ),
                        const SizedBox(height: 22),
                        Text('이름', style: text.bodyMedium),
                        const SizedBox(height: 6),
                        TextFormField(
                          key: const Key('project-name'),
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(20),
                          ],
                          decoration: InputDecoration(
                            hintText: widget.kind.defaultName,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: CmField(
                                key: const Key('project-width'),
                                label: '가로',
                                controller: _width,
                                action: TextInputAction.next,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: CmField(
                                key: const Key('project-height'),
                                label: '세로',
                                controller: _height,
                                action: TextInputAction.done,
                                onSubmitted: _submit,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('다시 고를래요'),
                    ),
                    FeltButton(label: '밑그림 그리러 가기', onPressed: _submit),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
