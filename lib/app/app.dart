import 'package:flutter/material.dart';

import '../screens/project_pick/project_pick_screen.dart';
import '../screens/sketch/sketch_screen.dart';
import 'theme.dart';

abstract final class AppRoutes {
  static const projectPick = '/';
  static const sketch = '/sketch';
}

class PatchworkApp extends StatelessWidget {
  const PatchworkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '조각조각',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: AppRoutes.projectPick,
      routes: {
        AppRoutes.projectPick: (_) => const ProjectPickScreen(),
        AppRoutes.sketch: (_) => const SketchScreen(),
      },
    );
  }
}
