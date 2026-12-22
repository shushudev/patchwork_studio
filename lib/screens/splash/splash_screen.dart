import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme/vintage_text.dart';
import '../../services/texture_cache.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/linen_background.dart';
import '../project_pick/project_pick_screen.dart';
import 'splash_painter.dart';

/// 앱을 켜면 먼저 나오는 화면: 부직포 조각이 꿰매지고 '조각조각' 이름표가 붙는다.
/// 누르거나 잠시 기다리면 '무엇을 만들까?' 화면으로 넘어간다.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// 조각이 놓이고 이름이 다 붙기까지.
  static const playTime = Duration(milliseconds: 2800);

  /// 다 꿰매진 뒤 저절로 넘어가기까지.
  static const autoNext = Duration(seconds: 4);

  static const _name = '조각조각';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _play = AnimationController(
    vsync: this,
    duration: SplashScreen.playTime,
  );
  final _textures = <String, ui.Image>{};
  Timer? _timer;
  var _leaving = false;

  @override
  void initState() {
    super.initState();
    loadTexturesInto(splashTextures, _textures, () {
      if (mounted) setState(() {});
    });
    _play
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _timer = Timer(SplashScreen.autoNext, _next);
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _play.dispose();
    super.dispose();
  }

  void _next() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: AppRoutes.projectPick),
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => const ProjectPickScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        key: const Key('splash'),
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: LinenBackground(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final label = splashLabel(splashBlock(size));
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: SplashPainter(
                        progress: _play,
                        textures: Map.of(_textures),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: label,
                    child: Transform.rotate(
                      angle: -0.026,
                      child: _Name(play: _play, height: label.height),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: size.height * 0.08,
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _play,
                        curve: const Interval(0.92, 1),
                      ),
                      child: Text(
                        '콕 눌러서 시작해요',
                        key: const Key('splash-hint'),
                        textAlign: TextAlign.center,
                        style: VintageText.handNote.copyWith(fontSize: 22),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 이름표 안: 천 글씨가 한 글자씩 붙고, 아래에 손글씨 한 줄.
class _Name extends StatelessWidget {
  const _Name({required this.play, required this.height});

  final Animation<double> play;
  final double height;

  @override
  Widget build(BuildContext context) {
    final letters = SplashScreen._name.characters.toList();
    const span = SplashTimeline.lettersEnd - SplashTimeline.lettersStart;
    final step = span / (letters.length + 1);
    return Padding(
      padding: EdgeInsets.all(height * 0.12),
      child: FittedBox(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, letter) in letters.indexed)
                  _Pop(
                    animation: CurvedAnimation(
                      parent: play,
                      curve: Interval(
                        SplashTimeline.lettersStart + step * i,
                        SplashTimeline.lettersStart + step * (i + 2),
                        curve: Curves.easeOutBack,
                      ),
                    ),
                    child: FabricLetters(letter, fontSize: 72, seed: i + 1),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            FadeTransition(
              opacity: CurvedAnimation(
                parent: play,
                curve: const Interval(0.86, 1),
              ),
              child: Text(
                '패치워크 스케치북',
                style: VintageText.handNote.copyWith(fontSize: 26),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 위에서 톡 떨어져 살짝 튕기며 붙는다.
class _Pop extends AnimatedWidget {
  const _Pop({required Animation<double> animation, required this.child})
    : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1 - t) * -24),
        child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
      ),
    );
  }
}
