import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/models/project.dart';
import 'package:patchwork_studio/widgets/vintage/fabric_tag.dart';

const _nameField = Key('project-name');
const _widthField = Key('project-width');
const _heightField = Key('project-height');

Future<void> _openApp(
  WidgetTester tester, {
  Size size = const Size(1180, 820),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in const [
    Size(1024, 768),
    Size(1133, 744),
    Size(1376, 1032),
  ]) {
    testWidgets('$size 화면에 카드 여섯 장이 모두 들어온다', (tester) async {
      await _openApp(tester, size: size);

      expect(find.text('오늘은 뭘 만들어 볼까요?'), findsOneWidget);
      for (final kind in ProjectKind.values) {
        expect(find.text(kind.label), findsOneWidget);
        expect(
          tester.getRect(find.text(kind.tagline)).bottom,
          lessThan(size.height),
        );
      }
    });
  }

  testWidgets('이름을 비우면 기본 이름과 기본 크기로 시작한다', (tester) async {
    await _openApp(tester);
    await _tapText(tester, '쿠션 커버');
    await _tapText(tester, '밑그림 그리러 가기');

    expect(find.text('나의 쿠션 커버'), findsOneWidget);
    expect(find.text('45 × 45cm'), findsOneWidget);
  });

  testWidgets('이름과 크기를 고칠 수 있다', (tester) async {
    await _openApp(tester);
    await _tapText(tester, '지갑');
    await tester.enterText(find.byKey(_nameField), '엄마 선물');
    await tester.enterText(find.byKey(_widthField), '21.5');
    await tester.enterText(find.byKey(_heightField), '11');
    await _tapText(tester, '밑그림 그리러 가기');

    expect(find.text('엄마 선물'), findsOneWidget);
    expect(find.text('21.5 × 11cm'), findsOneWidget);
  });

  testWidgets('자유 크기는 빈칸으로 시작하고 크기를 적어야 넘어간다', (tester) async {
    await _openApp(tester);
    await _tapText(tester, '자유 크기');
    await _tapText(tester, '밑그림 그리러 가기');
    expect(find.text('몇 cm인지 적어 주세요'), findsNWidgets(2));

    await tester.enterText(find.byKey(_widthField), '300');
    await tester.enterText(find.byKey(_heightField), '1');
    await _tapText(tester, '밑그림 그리러 가기');
    expect(find.text('나의 패치워크'), findsOneWidget);
    expect(find.text('300 × 1cm'), findsOneWidget);
  });

  testWidgets('범위를 벗어난 크기는 알려 주고 넘어가지 않는다', (tester) async {
    await _openApp(tester);
    await _tapText(tester, '이불');
    for (final wrong in ['0', '0.9', '300.1', '.']) {
      await tester.enterText(find.byKey(_widthField), wrong);
      await _tapText(tester, '밑그림 그리러 가기');
      expect(find.text('1~300cm 사이로 적어 주세요'), findsOneWidget);
    }
  });

  testWidgets('창을 닫거나 임시 화면에서 돌아오면 다시 고를 수 있다', (tester) async {
    await _openApp(tester);
    await _tapText(tester, '파우치');
    await _tapText(tester, '다시 고를래요');
    expect(find.byKey(_nameField), findsNothing);

    await _tapText(tester, '파우치');
    await _tapText(tester, '밑그림 그리러 가기');
    await _tapText(tester, '다른 작품 고르기');
    expect(find.text('오늘은 뭘 만들어 볼까요?'), findsOneWidget);
  });

  testWidgets('키보드가 올라와도 시작 버튼이 가려지지 않는다', (tester) async {
    await _openApp(tester, size: const Size(1133, 744));
    await _tapText(tester, '지갑');
    tester.view.viewInsets = const FakeViewPadding(bottom: 400);
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FabricTagButton, '밑그림 그리러 가기');
    final dialog = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(Material),
    );
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(744 - 400));
    expect(
      tester.getRect(button).bottom,
      lessThanOrEqualTo(tester.getRect(dialog.first).bottom),
    );
    await _tapText(tester, '밑그림 그리러 가기');
    expect(find.text('나의 지갑'), findsOneWidget);
  });

  for (final (size, textScale) in const [
    (Size(1133, 744), 2.0),
    (Size(402, 874), 1.0),
  ]) {
    testWidgets('$size, 글자 $textScale배에서도 입력 창 버튼이 넘치지 않는다', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _openApp(tester, size: size);
      await _tapText(tester, '지갑');

      final dialog = tester.getRect(
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first,
      );
      for (final label in ['다시 고를래요', '밑그림 그리러 가기']) {
        final button = tester.getRect(find.text(label));
        expect(button.left, greaterThanOrEqualTo(dialog.left));
        expect(button.right, lessThanOrEqualTo(dialog.right));
        expect(button.bottom, lessThanOrEqualTo(dialog.bottom));
      }
    });
  }
}
