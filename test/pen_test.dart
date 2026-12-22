import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/geometry/bezier.dart';
import 'package:patchwork_studio/geometry/shapes.dart';
import 'package:patchwork_studio/models/sketch_line.dart';
import 'package:patchwork_studio/providers/pieces_provider.dart';
import 'package:patchwork_studio/providers/sketch_provider.dart';
import 'package:patchwork_studio/screens/sketch/sketch_painter.dart';
import 'package:patchwork_studio/screens/sketch/sketch_screen.dart';

final _paper = find.byKey(const Key('sketch-paper'));

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// 45×45 쿠션 커버의 밑그림을 열고 [tool]을 고른다.
Future<void> _open(WidgetTester tester, String tool) async {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
  await _tapText(tester, '쿠션 커버');
  await _tapText(tester, '밑그림 그리러 가기');
  // 격자에 붙지 않게 끄고 시작한다.
  await _tapText(tester, '격자');
  await _tapText(tester, tool);
}

Offset _at(WidgetTester tester, double x, double y) {
  final painter = tester.widget<CustomPaint>(_paper).painter! as SketchPainter;
  return tester.getTopLeft(_paper) + painter.view.toScreen(Point(x, y));
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SketchScreen)));

SketchState _sketch(WidgetTester tester) =>
    _container(tester).read(sketchProvider);

Future<void> _tap(WidgetTester tester, double x, double y) async {
  final gesture = await tester.startGesture(_at(tester, x, y));
  await gesture.up();
  await tester.pump();
}

/// [x],[y]에 점을 찍고 ([dx],[dy])만큼 끌어 손잡이를 만든다.
Future<void> _pull(
  WidgetTester tester,
  double x,
  double y,
  double dx,
  double dy,
) async {
  final gesture = await tester.startGesture(_at(tester, x, y));
  await gesture.moveTo(_at(tester, x + dx / 2, y + dy / 2));
  await gesture.moveTo(_at(tester, x + dx, y + dy));
  await gesture.up();
  await tester.pump();
}

Rectangle<double> _bounds(SketchLine line) =>
    anchorsBounds(line.anchors, closed: line.closed);

Matcher _near(double x, double y) => predicate<Point<double>>(
  (p) => p.distanceTo(Point(x, y)) < 0.01,
  '($x, $y) 근처',
);

void main() {
  testWidgets('톡톡 찍고 첫 점을 누르면 닫힌 모양이 되고 조각이 생긴다', (tester) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 10, 10);
    await _tap(tester, 30, 10);
    expect(find.text('다 그렸어요'), findsOneWidget);
    await _tap(tester, 20, 30);
    await _tap(tester, 10.2, 10.1);

    final line = _sketch(tester).lines.single;
    expect(line.closed, isTrue);
    expect(line.anchors, hasLength(3));
    expect(line.anchors.every((a) => !a.isSmooth), isTrue);
    final areas = [
      for (final p in _container(tester).read(piecesProvider).pieces)
        p.face.area,
    ]..sort();
    expect(areas.first, closeTo(200, 1e-6));
    expect(find.text('다 그렸어요'), findsNothing);
  });

  testWidgets('끌면 둥근 점이 되고, 틀을 잇는 곡선이 조각을 나눈다', (tester) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 15, 0.3);
    await _pull(tester, 22, 22, 6, 0);
    await _tap(tester, 30, 44.8);
    await _tapText(tester, '다 그렸어요');

    final line = _sketch(tester).lines.single;
    expect(line.closed, isFalse);
    expect(line.anchors.first.point, _near(15, 0), reason: '틀에 붙는다');
    expect(line.anchors.last.point, _near(30, 45));
    final middle = line.anchors[1];
    expect(middle.handleOut, _near(28, 22));
    expect(middle.handleIn, _near(16, 22));
    expect(_container(tester).read(piecesProvider).pieces, hasLength(2));
  });

  testWidgets('한 점 지우기, 도구를 바꾸면 그리던 곡선이 저장된다', (tester) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 10, 10);
    await _tap(tester, 20, 20);
    await _tap(tester, 30, 10);
    await _tapText(tester, '한 점 지우기');
    expect(_sketch(tester).lines, isEmpty);
    await _tapText(tester, '연필');
    expect(_sketch(tester).lines.single.anchors, hasLength(2));
  });

  testWidgets('두 손가락이 닿으면 놓던 점은 빠진다', (tester) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 10, 10);
    final one = await tester.startGesture(_at(tester, 20, 20));
    final two = await tester.startGesture(_at(tester, 30, 30));
    await one.up();
    await two.up();
    await tester.pump();
    await _tapText(tester, '다 그렸어요');
    expect(_sketch(tester).lines, isEmpty, reason: '점이 하나뿐이라 저장하지 않는다');
  });

  testWidgets('고치기: 점을 끌어 옮기고, 손잡이는 마주 보게 따라오며, 되돌리기 한 번에 돌아온다', (
    tester,
  ) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 15, 0);
    await _pull(tester, 22, 22, 6, 0);
    await _tap(tester, 30, 45);
    await _tapText(tester, '다 그렸어요');
    final before = _sketch(tester).lines.single;

    await _tapText(tester, '고치기');
    // 몸통을 눌러 고른다(아무것도 바뀌지 않는다).
    await _tap(tester, 22, 22);
    expect(_sketch(tester).canRedo, isFalse);
    expect(_sketch(tester).lines.single.anchors, before.anchors);

    // 오른쪽 손잡이를 위로 끈다.
    final handle = await tester.startGesture(_at(tester, 28, 22));
    await handle.moveTo(_at(tester, 28, 18));
    await handle.moveTo(_at(tester, 28, 16));
    await handle.up();
    await tester.pump();
    final bent = _sketch(tester).lines.single.anchors[1];
    expect(bent.handleOut, _near(28, 16));
    expect(bent.handleIn, _near(16, 28));

    // 가운데 점을 옮기면 손잡이도 따라온다.
    final anchor = await tester.startGesture(_at(tester, 22, 22));
    await anchor.moveTo(_at(tester, 24, 22));
    await anchor.moveTo(_at(tester, 26, 22));
    await anchor.up();
    await tester.pump();
    final moved = _sketch(tester).lines.single.anchors[1];
    expect(moved.point, _near(26, 22));
    expect(moved.handleOut, _near(32, 16));

    await _tapText(tester, '되돌리기');
    await _tapText(tester, '되돌리기');
    expect(_sketch(tester).lines.single.anchors, before.anchors);
  });

  testWidgets('고치기: 몸통을 끌면 선 전체가 옮겨진다', (tester) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 10, 10);
    await _tap(tester, 20, 10);
    await _tap(tester, 15, 20);
    await _tap(tester, 10, 10);
    await _tapText(tester, '고치기');
    final gesture = await tester.startGesture(_at(tester, 15, 10));
    await gesture.moveTo(_at(tester, 18, 12));
    await gesture.moveTo(_at(tester, 20, 15));
    await gesture.up();
    await tester.pump();
    expect(_sketch(tester).lines.single.anchors.first.point, _near(15, 15));
    expect(_sketch(tester).lines.single.closed, isTrue);
  });

  testWidgets('지우개로 곡선을 문지르면 지워진다', (tester) async {
    await _open(tester, '곡선 펜');
    await _tap(tester, 15, 0);
    await _pull(tester, 22, 22, 6, 0);
    await _tap(tester, 30, 45);
    await _tapText(tester, '다 그렸어요');
    await _tapText(tester, '지우개');
    final rub = await tester.startGesture(_at(tester, 18, 22));
    await rub.moveTo(_at(tester, 26, 22));
    await rub.up();
    await tester.pump();
    expect(_sketch(tester).lines, isEmpty);
  });

  testWidgets('도형: 하트를 골라 끌면 그 크기로 놓이고 조각이 된다', (tester) async {
    await _open(tester, '도형');
    expect(find.text('어떤 도형을 놓을까요?'), findsOneWidget);
    await _tapText(tester, '하트');
    final gesture = await tester.startGesture(_at(tester, 10, 10));
    await gesture.moveTo(_at(tester, 20, 18));
    await gesture.moveTo(_at(tester, 30, 30));
    await gesture.up();
    await tester.pump();

    final line = _sketch(tester).lines.single;
    expect(line.closed, isTrue);
    final b = _bounds(line);
    expect(b.left, closeTo(10, 1e-6));
    expect(b.top, closeTo(10, 1e-6));
    expect(b.width / b.height, closeTo(ShapeKind.heart.aspect, 1e-6));
    expect(_container(tester).read(piecesProvider).pieces, hasLength(2));
  });

  testWidgets('도형: 톡 누르면 틀의 1/4 크기로 놓인다', (tester) async {
    await _open(tester, '도형');
    await _tapText(tester, '원');
    await _tap(tester, 20, 20);
    final b = _bounds(_sketch(tester).lines.single);
    expect(b.width, closeTo(45 / 4, 1e-6));
    expect(b.left + b.width / 2, closeTo(20, 1e-6));
  });

  testWidgets('고치기: 귀퉁이를 끌면 맞은편을 붙잡고 비율대로 커진다', (tester) async {
    await _open(tester, '도형');
    await _tapText(tester, '별');
    final place = await tester.startGesture(_at(tester, 10, 10));
    await place.moveTo(_at(tester, 15, 15));
    await place.moveTo(_at(tester, 20, 20));
    await place.up();
    await tester.pump();
    final before = _bounds(_sketch(tester).lines.single);

    await _tapText(tester, '고치기');
    // 별의 가운데 쪽 몸통을 눌러 고른다.
    final top = _sketch(tester).lines.single.anchors.first.point;
    await _tap(tester, top.x, top.y);
    final corner = before.bottomRight;
    final drag = await tester.startGesture(_at(tester, corner.x, corner.y));
    await drag.moveTo(_at(tester, corner.x + 5, corner.y + 5));
    await drag.moveTo(
      _at(
        tester,
        before.left + before.width * 2,
        before.top + before.height * 2,
      ),
    );
    await drag.up();
    await tester.pump();

    final after = _bounds(_sketch(tester).lines.single);
    expect(after.left, closeTo(before.left, 1e-6));
    expect(after.top, closeTo(before.top, 1e-6));
    expect(after.width, closeTo(before.width * 2, 1e-6));
    expect(after.height, closeTo(before.height * 2, 1e-6));

    await _tapText(tester, '되돌리기');
    expect(
      _bounds(_sketch(tester).lines.single).width,
      closeTo(before.width, 1e-6),
    );
  });

  testWidgets('고치기: 하트 끝의 꺾인 손잡이는 혼자 움직인다', (tester) async {
    await _open(tester, '도형');
    await _tapText(tester, '하트');
    await _tap(tester, 22, 22);
    final tip = _sketch(tester).lines.single.anchors.first;
    await _tapText(tester, '고치기');
    await _tap(tester, tip.point.x, tip.point.y);
    final h = tip.handleOut!;
    final drag = await tester.startGesture(_at(tester, h.x, h.y));
    await drag.moveTo(_at(tester, h.x + 1, h.y));
    await drag.moveTo(_at(tester, h.x + 2, h.y));
    await drag.up();
    await tester.pump();
    final moved = _sketch(tester).lines.single.anchors.first;
    expect(moved.handleOut, _near(h.x + 2, h.y));
    expect(moved.handleIn, tip.handleIn);
  });
}
