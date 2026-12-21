import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/project_provider.dart';
import '../../widgets/paper_background.dart';

/// 2단계에서 밑그림 캔버스가 들어올 임시 화면.
class SketchScreen extends ConsumerWidget {
  const SketchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (project != null) ...[
                  Text(project.name, style: text.headlineLarge),
                  const SizedBox(height: 8),
                  Text(project.sizeLabel, style: text.titleLarge),
                  const SizedBox(height: 20),
                ],
                Text('여기에 곧 스케치북이 펼쳐질 거예요.', style: text.bodyLarge),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('다른 작품 고르기'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
