import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project.dart';

/// 지금 작업 중인 프로젝트. 바뀔 때마다 기기에 저장한다(autosave_provider).
final currentProjectProvider =
    NotifierProvider<CurrentProjectNotifier, Project?>(
      CurrentProjectNotifier.new,
    );

class CurrentProjectNotifier extends Notifier<Project?> {
  @override
  Project? build() => null;

  /// 이름표가 없으면 새로 붙여서 시작한다.
  void start(Project project) => state = project.id.isEmpty
      ? project.withId('p${DateTime.now().microsecondsSinceEpoch}')
      : project;
}
