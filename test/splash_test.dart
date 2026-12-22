import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/screens/project_pick/project_pick_screen.dart';
import 'package:patchwork_studio/screens/splash/splash_screen.dart';
import 'package:patchwork_studio/widgets/felt/fabric_letters.dart';

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const ProviderScope(child: PatchworkApp(showSplash: true)),
  );
  // 애니메이션 시계는 다음 화면부터 간다.
  await tester.pump();
}

void main() {
  testWidgets('앱을 켜면 이름표가 붙은 시작 화면부터 나온다', (tester) async {
    await _open(tester);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(ProjectPickScreen), findsNothing);
    await tester.pump(SplashScreen.playTime);
    for (final letter in ['조', '각']) {
      expect(
        find.descendant(
          of: find.byType(SplashScreen),
          matching: find.byWidgetPredicate(
            (w) => w is FabricLetters && w.text == letter,
          ),
        ),
        findsNWidgets(2),
      );
    }
    expect(find.text('패치워크 스케치북'), findsOneWidget);
    expect(find.text('콕 눌러서 시작해요'), findsOneWidget);
  });

  testWidgets('누르면 첫 화면으로 넘어가고, 뒤로 가도 돌아오지 않는다', (tester) async {
    await _open(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('splash')));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(ProjectPickScreen), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(ProjectPickScreen))).canPop(),
      isFalse,
    );
  });

  testWidgets('누르지 않아도 다 꿰매지고 잠시 뒤 저절로 넘어간다', (tester) async {
    await _open(tester);
    Future<void> walk(Duration time) async {
      for (var t = 0; t < time.inMilliseconds; t += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // 다 꿰매진 뒤에도 한동안은 시작 화면에 머문다.
    await walk(SplashScreen.playTime + const Duration(seconds: 3));
    expect(find.byType(SplashScreen), findsOneWidget);
    await walk(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(ProjectPickScreen), findsOneWidget);
  });

  testWidgets('테스트와 시연은 시작 화면 없이 첫 화면에서 시작한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(ProjectPickScreen), findsOneWidget);
  });
}
