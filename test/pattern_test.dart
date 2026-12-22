import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/providers/arrange_provider.dart';
import 'package:patchwork_studio/providers/pieces_provider.dart';
import 'package:patchwork_studio/providers/sketch_provider.dart';
import 'package:patchwork_studio/screens/arrange/arrange_canvas.dart';
import 'package:patchwork_studio/widgets/paper_view.dart';

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).last));

/// 45×45 쿠션 커버의 밑그림 화면을 연다.
Future<void> _openSketch(
  WidgetTester tester, {
  Size size = const Size(1180, 820),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
  await _tapText(tester, '쿠션 커버');
  await _tapText(tester, '밑그림 그리러 가기');
}

void _drawLines(WidgetTester tester, List<Segment> lines) =>
    _container(tester).read(sketchProvider.notifier).replaceLines(lines);

const _cross = [
  Segment(Point(15, 0), Point(15, 45)),
  Segment(Point(0, 20), Point(45, 20)),
];

/// 천 대 보기 화면에서 [x], [y](cm) 자리의 화면 위치.
Offset _arrangeAt(WidgetTester tester, double x, double y) {
  final paper = find.byKey(const Key('arrange-paper'));
  final painter = tester.widget<CustomPaint>(paper).painter! as ArrangePainter;
  return tester.getTopLeft(paper) + painter.view.toScreen(Point(x, y));
}

/// 조각 key마다 놓인 천의 id.
Map<String, String> _fills(WidgetTester tester) => {
  for (final MapEntry(:key, :value) in _container(
    tester,
  ).read(arrangeProvider).fills.entries)
    key: value.fabricId,
};

/// 천 맞추기 창에서 그대로 놓는다.
Future<void> _placeAsIs(WidgetTester tester) async {
  expect(find.text('천 맞추기'), findsOneWidget);
  await _tapText(tester, '이대로 놓기');
}

String _keyOfPieceAt(WidgetTester tester, double x, double y) =>
    _container(tester)
        .read(piecesProvider)
        .pieces
        .firstWhere((p) => p.face.contains(Point(x, y)))
        .key;

void main() {
  group('똑같이 나누기', () {
    testWidgets('정사각형 3×3으로 나누면 아홉 조각, 되돌리기 한 번에 돌아온다', (tester) async {
      await _openSketch(tester);
      _drawLines(tester, const [Segment(Point(5, 0), Point(5, 45))]);
      await tester.pump();

      await _tapText(tester, '똑같이 나누기');
      expect(
        find.text('지금 그린 선은 지우고 새로 나눠요. 되돌리기로 돌아올 수 있어요.'),
        findsOneWidget,
      );
      await _tapText(tester, '3 × 3 · 15cm');
      expect(find.text('한 칸 15 × 15cm 정사각형 · 모두 9조각'), findsOneWidget);
      await _tapText(tester, '이렇게 나누기');

      expect(_container(tester).read(sketchProvider).lines, hasLength(4));
      expect(_container(tester).read(piecesProvider).pieces, hasLength(9));

      await _tapText(tester, '되돌리기');
      expect(_container(tester).read(sketchProvider).lines, hasLength(1));
    });

    testWidgets('칸 수를 직접 고르면 직사각형으로도 나눈다', (tester) async {
      await _openSketch(tester);
      await _tapText(tester, '똑같이 나누기');
      await _tapText(tester, '2 × 2 · 22.5cm');
      await tester.tap(find.byKey(const Key('divide-columns-plus')));
      await tester.pump();
      expect(find.text('한 칸 15 × 22.5cm · 모두 6조각'), findsOneWidget);
      await _tapText(tester, '이렇게 나누기');
      expect(_container(tester).read(piecesProvider).pieces, hasLength(6));
    });

    testWidgets('그만두면 아무것도 바뀌지 않는다', (tester) async {
      await _openSketch(tester);
      await _tapText(tester, '똑같이 나누기');
      await _tapText(tester, '그만둘래요');
      expect(_container(tester).read(sketchProvider).canUndo, isFalse);
    });
  });

  group('도안', () {
    testWidgets('닫힌 칸이 생기면 밑그림에서 연하게 칠해진다', (tester) async {
      await _openSketch(tester);
      _drawLines(tester, _cross);
      await tester.pump();
      expect(_container(tester).read(piecesProvider).pieces, hasLength(4));
    });

    testWidgets('조각마다 번호와 크기를 보여 주고, 시접을 켜면 1.4cm씩 커진다', (tester) async {
      await _openSketch(tester);
      _drawLines(tester, _cross);
      await tester.pump();
      await _tapText(tester, '조각 나누기');

      expect(find.text('조각 4개'), findsOneWidget);
      for (final size in ['15 × 20cm', '30 × 20cm', '15 × 25cm', '30 × 25cm']) {
        expect(find.text(size), findsOneWidget);
      }

      await tester.tap(find.byKey(const Key('seam-switch')));
      await tester.pumpAndSettle();
      expect(find.text('16.4 × 21.4cm'), findsOneWidget);
      expect(find.text('31.4 × 26.4cm'), findsOneWidget);
    });

    testWidgets('어디에도 닿지 않은 선은 알려 준다', (tester) async {
      await _openSketch(tester);
      _drawLines(tester, const [Segment(Point(10, 10), Point(30, 30))]);
      await tester.pump();
      await _tapText(tester, '조각 나누기');
      expect(find.text('조각 1개'), findsOneWidget);
      expect(find.textContaining('어디에도 닿지 않은 선'), findsOneWidget);
    });

    testWidgets('조각이 아주 많아도 화면이 넘치지 않는다', (tester) async {
      await _openSketch(tester);
      await _tapText(tester, '똑같이 나누기');
      for (var i = 0; i < 30; i++) {
        await tester.tap(find.byKey(const Key('divide-columns-plus')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('divide-rows-plus')));
        await tester.pump();
      }
      await tester.pump();
      await _tapText(tester, '이렇게 나누기');
      await _tapText(tester, '조각 나누기');
      expect(find.text('조각 900개'), findsOneWidget);
      await _tapText(tester, '천 대 보기');
      expect(tester.takeException(), isNull);
    });
  });

  group('천 대 보기', () {
    Future<void> openArrange(WidgetTester tester) async {
      await _openSketch(tester);
      _drawLines(tester, _cross);
      await tester.pump();
      await _tapText(tester, '조각 나누기');
      await _tapText(tester, '천 대 보기');
    }

    testWidgets('천을 끌어다 놓으면 그 조각에 들어간다', (tester) async {
      await openArrange(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('민트 체크')) - const Offset(0, 40),
      );
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveTo(_arrangeAt(tester, 30, 10));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_fills(tester), isEmpty, reason: '맞추기 전에는 들어가지 않는다');
      await _placeAsIs(tester);

      expect(_fills(tester), {_keyOfPieceAt(tester, 30, 10): 'mint-gingham'});
    });

    testWidgets('천을 골라 조각을 누르면 채워지고, 비우기와 되돌리기도 된다', (tester) async {
      await openArrange(tester);
      await tester.tapAt(_arrangeAt(tester, 5, 5));
      await tester.pump();
      expect(_fills(tester), isEmpty, reason: '고른 천이 없으면 아무 일도 없다');

      await _tapText(tester, '분홍 물방울');
      expect(find.text('분홍 물방울 천을 넣을 조각을 톡 눌러 보세요.'), findsOneWidget);
      for (final (x, y) in [(5.0, 5.0), (40.0, 40.0)]) {
        await tester.tapAt(_arrangeAt(tester, x, y));
        await tester.pumpAndSettle();
        await _placeAsIs(tester);
      }
      expect(_fills(tester), hasLength(2));

      await _tapText(tester, '비우기');
      await tester.tapAt(_arrangeAt(tester, 5, 5));
      await tester.pumpAndSettle();
      expect(_fills(tester).values, ['pink-dots']);

      await tester.tap(find.byTooltip('되돌리기'));
      await tester.pumpAndSettle();
      expect(_fills(tester), hasLength(2));
    });

    testWidgets('선을 고쳐도 모양이 그대로인 조각의 천은 남는다', (tester) async {
      await openArrange(tester);
      await _tapText(tester, '청 데님');
      await tester.tapAt(_arrangeAt(tester, 5, 5));
      await tester.pumpAndSettle();
      await _placeAsIs(tester);

      // 오른쪽 아래 조각만 둘로 나눈다.
      _container(tester)
          .read(sketchProvider.notifier)
          .addLine(const Segment(Point(30, 20), Point(30, 45)));
      await tester.pump();

      final pieces = _container(tester).read(piecesProvider).pieces;
      final filled = [
        for (final piece in pieces)
          if (_fills(tester).containsKey(piece.key)) piece.number,
      ];
      expect(filled, [1]);
    });
  });

  testWidgets('천 맞추기에서 크기·방향·위치를 바꿔 놓고, 다시 눌러 고칠 수 있다', (tester) async {
    await _openSketch(tester);
    _drawLines(tester, _cross);
    await tester.pump();
    await _tapText(tester, '조각 나누기');
    await _tapText(tester, '천 대 보기');
    await _tapText(tester, '버터 줄무늬');
    await tester.tapAt(_arrangeAt(tester, 30, 30));
    await tester.pumpAndSettle();

    expect(find.text('무늬 크기 · 실제의 100%'), findsOneWidget);
    await tester.drag(find.byKey(const Key('fit-scale')), const Offset(60, 0));
    await tester.drag(
      find.byKey(const Key('fit-rotation')),
      const Offset(-40, 0),
    );
    await tester.drag(
      find.byKey(const Key('fit-preview')),
      const Offset(50, 0),
    );
    await tester.pumpAndSettle();
    await _tapText(tester, '이대로 놓기');

    final key = _keyOfPieceAt(tester, 30, 30);
    final placed = _container(tester).read(arrangeProvider).fills[key]!;
    expect(placed.scale, greaterThan(1));
    expect(placed.rotation, lessThan(0));
    expect(placed.offset.x, greaterThan(30));

    // 고른 천을 풀고 채운 조각을 누르면 놓인 모습 그대로 다시 열린다.
    await _tapText(tester, '버터 줄무늬');
    await tester.tapAt(_arrangeAt(tester, 30, 30));
    await tester.pumpAndSettle();
    expect(
      find.text('무늬 크기 · 실제의 ${(placed.scale * 100).round()}%'),
      findsOneWidget,
    );
    await _tapText(tester, '처음대로');
    expect(find.text('무늬 크기 · 실제의 100%'), findsOneWidget);
    await _tapText(tester, '그만둘래요');
    expect(
      _container(tester).read(arrangeProvider).fills[key],
      placed,
      reason: '그만두면 바뀌지 않는다',
    );
  });

  test('종이는 화면 가장자리에서 여백만큼 떨어져 놓인다', () {
    final view = SketchViewport.fit(const Size(400, 400), const Size(45, 45));
    expect(view.toScreen(const Point(0, 0)).dx, closeTo(36, 1e-9));
  });
}
