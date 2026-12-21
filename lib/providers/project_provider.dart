import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project.dart';

/// 지금 작업 중인 프로젝트. 아직 저장하지 않으므로 앱을 끄면 사라진다.
final currentProjectProvider =
    NotifierProvider<CurrentProjectNotifier, Project?>(
      CurrentProjectNotifier.new,
    );

class CurrentProjectNotifier extends Notifier<Project?> {
  @override
  Project? build() => null;

  void start(Project project) => state = project;
}
