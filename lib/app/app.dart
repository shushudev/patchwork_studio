import 'package:flutter/material.dart';

import '../screens/arrange/arrange_screen.dart';
import '../screens/pattern/pattern_screen.dart';
import '../screens/preview/preview_screen.dart';
import '../screens/project_pick/project_pick_screen.dart';
import '../screens/sketch/sketch_screen.dart';
import '../screens/splash/splash_screen.dart';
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
  const PatchworkApp({super.key, this.showSplash = false});

  /// 앱을 켤 때 '조각조각' 시작 화면부터 보여 줄지. 테스트는 바로 첫 화면에서 시작한다.
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '조각조각',
      debugShowCheckedModeBanner: false,
      theme: buildVintageTheme(),
      builder: (context, child) => Autosave(child: child!),
      initialRoute: AppRoutes.projectPick,
      // 시작 화면은 첫 화면으로 바뀌며 사라져서, 뒤로 가도 돌아오지 않는다.
      onGenerateInitialRoutes: showSplash
          ? (_) => [
              MaterialPageRoute<void>(builder: (_) => const SplashScreen()),
            ]
          : null,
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
