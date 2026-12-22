import 'package:flutter/material.dart';

import '../screens/arrange/arrange_screen.dart';
import '../screens/pattern/pattern_screen.dart';
import '../screens/preview/preview_screen.dart';
import '../screens/project_pick/project_pick_screen.dart';
import '../screens/sketch/sketch_screen.dart';
import '../screens/stitch/stitch_screen.dart';
import 'autosave.dart';
import 'theme/vintage_theme.dart';

abstract final class AppRoutes {
  static const projectPick = '/';
  static const sketch = '/sketch';
  static const pattern = '/pattern';
  static const arrange = '/arrange';
  static const stitch = '/stitch';
  static const preview = '/preview';
}

class PatchworkApp extends StatelessWidget {
  const PatchworkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '조각조각',
      debugShowCheckedModeBanner: false,
      theme: buildVintageTheme(),
      builder: (context, child) => Autosave(child: child!),
      initialRoute: AppRoutes.projectPick,
      routes: {
        AppRoutes.projectPick: (_) => const ProjectPickScreen(),
        AppRoutes.sketch: (_) => const SketchScreen(),
        AppRoutes.pattern: (_) => const PatternScreen(),
        AppRoutes.arrange: (_) => const ArrangeScreen(),
        AppRoutes.stitch: (_) => const StitchScreen(),
        AppRoutes.preview: (_) => const PreviewScreen(),
      },
    );
  }
}
