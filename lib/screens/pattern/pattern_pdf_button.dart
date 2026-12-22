import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/vintage_colors.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/project_provider.dart';
import '../../services/export.dart';
import '../../services/pattern_pdf.dart';
import '../../widgets/felt/felt_button.dart';

/// 실제 크기 도안을 PDF로 만들어 공유(웹에서는 내려받기)한다.
class PatternPdfButton extends ConsumerStatefulWidget {
  const PatternPdfButton({super.key});

  @override
  ConsumerState<PatternPdfButton> createState() => _PatternPdfButtonState();
}

class _PatternPdfButtonState extends ConsumerState<PatternPdfButton> {
  var _busy = false;

  Future<void> _export() async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;
    setState(() => _busy = true);
    try {
      final pdf = patternPdf(project, ref.read(piecesProvider).pieces);
      await ref
          .read(exportServiceProvider)
          .share(
            pdf,
            fileName: '${project.name} 도안.pdf',
            mimeType: 'application/pdf',
          );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('도안을 만들지 못했어요. 다시 한 번 눌러 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FeltButton(
    key: const Key('pattern-pdf'),
    label: _busy ? '도안 만드는 중…' : '실제 크기 도안 PDF',
    icon: Icons.picture_as_pdf_outlined,
    color: VintageColors.kraftDeep,
    onPressed: _busy ? null : _export,
  );
}
