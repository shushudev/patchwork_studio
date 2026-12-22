import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/models/sketch_line.dart';
import 'package:patchwork_studio/providers/sketch_provider.dart';
import 'package:patchwork_studio/screens/sketch/sketch_painter.dart';
import 'package:patchwork_studio/screens/sketch/sketch_screen.dart';

final _paper = find.byKey(const Key('sketch-paper'));

/// 직선의 두 끝.
Segment _straight(SketchLine line) =>
    Segment(line.anchors.first.point, line.anchors.last.point);

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// 45×45 쿠션 커버의 밑그림 화면을 연다. 격자 한 칸은 5cm.
Future<void> _openSketch(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
  await _tapText(tester, '쿠션 커버');
  await _tapText(tester, '밑그림 그리러 가기');
}

SketchPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_paper).painter! as SketchPainter;

Offset _at(WidgetTester tester, double x, double y) =>
    tester.getTopLeft(_paper) + _painter(tester).view.toScreen(Point(x, y));

SketchState _sketch(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(SketchScreen)),
).read(sketchProvider);

Future<void> _drag(
  WidgetTester tester,
  (double, double) from,
  (double, double) to, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final a = _at(tester, from.$1, from.$2), b = _at(tester, to.$1, to.$2);
  final gesture = await tester.startGesture(a, kind: kind);
  await gesture.moveTo(Offset.lerp(a, b, 0.5)! + const Offset(7, 5));
  await gesture.moveTo(b);
  await gesture.up();
  await tester.pump();
}

void _expectLine(Segment actual, Segment expected) =>
    expect(actual.isSameAs(expected), isTrue, reason: '$actual ≠ $expected');

const _middle = Segment(Point(20, 0), Point(20, 45));

void main() {
  testWidgets('삐뚤게 그은 선이 펴지고 틀에 붙는다', (tester) async {
    await _openSketch(tester);
    await _drag(tester, (20.3, 0.4), (19.8, 44.6));

    _expectLine(_straight(_sketch(tester).lines.single), _middle);
  });

  testWidgets('톡 건드린 것은 선이 되지 않는다', (tester) async {
    await _openSketch(tester);
    await tester.tapAt(_at(tester, 20, 20));
    await tester.pump();
    expect(_sketch(tester).lines, isEmpty);
    expect(_sketch(tester).canUndo, isFalse);
  });

  testWidgets('격자를 끄면 격자점에 붙지 않는다', (tester) async {
    await _openSketch(tester);
    await _tapText(tester, '격자');
    expect(_painter(tester).gridStep, isNull);
    await _drag(tester, (20.4, 0), (20.4, 45));

    final line = _straight(_sketch(tester).lines.single);
    expect(line.start.x, closeTo(20.4, 0.01));
    expect(line.start.y, 0);
  });

  testWidgets('한 번 문질러 지운 선들은 한 번에 되돌아온다', (tester) async {
    await _openSketch(tester);
    await _drag(tester, (10, 0), (10, 45));
    await _drag(tester, (20, 0), (20, 45));
    await _drag(tester, (40, 0), (40, 45));
    await _tapText(tester, '지우개');
    await _drag(tester, (5, 22), (25, 22));
    _expectLine(
      _straight(_sketch(tester).lines.single),
      const Segment(Point(40, 0), Point(40, 45)),
    );

    await _tapText(tester, '되돌리기');
    expect(_sketch(tester).lines, hasLength(3));
    await _tapText(tester, '다시 하기');
    expect(_sketch(tester).lines, hasLength(1));
  });

  testWidgets('되돌린 뒤 새로 그으면 다시 하기는 비워진다', (tester) async {
    await _openSketch(tester);
    await _drag(tester, (20, 0), (20, 45));
    await _tapText(tester, '되돌리기');
    expect(_sketch(tester).lines, isEmpty);
    expect(_sketch(tester).canRedo, isTrue);
    await _drag(tester, (0, 20), (45, 20));
    expect(_sketch(tester).canRedo, isFalse);
  });

  testWidgets('두 손가락은 선을 긋지 않고 확대하며, 확대해도 제자리에 그려진다', (tester) async {
    await _openSketch(tester);
    final before = _painter(tester).view.scale;
    final center = _at(tester, 22.5, 22.5);
    final one = await tester.startGesture(center - const Offset(40, 0));
    final two = await tester.startGesture(center + const Offset(40, 0));
    await one.moveTo(center - const Offset(80, 0));
    await two.moveTo(center + const Offset(80, 0));
    await one.up();
    // 남은 한 손가락이 움직여도 그려지지 않는다.
    await two.moveBy(const Offset(0, 90));
    await two.up();
    await tester.pump();

    expect(_sketch(tester).lines, isEmpty);
    expect(_painter(tester).view.scale, closeTo(before * 2, 0.01));

    await _drag(tester, (15.1, 20.1), (30.1, 24.9));
    _expectLine(
      _straight(_sketch(tester).lines.single),
      const Segment(Point(15, 20), Point(30, 25)),
    );
  });

  testWidgets('Apple Pencil을 쓴 뒤에는 손가락으로 그려지지 않는다', (tester) async {
    await _openSketch(tester);
    await _drag(tester, (10, 0), (10, 45));
    await _drag(tester, (20, 0), (20, 45), kind: PointerDeviceKind.stylus);
    expect(_sketch(tester).lines, hasLength(2));
    await _drag(tester, (30, 0), (30, 45));
    expect(_sketch(tester).lines, hasLength(2));
  });

  testWidgets('손바닥이 먼저 닿아 있어도 펜으로 그을 수 있다', (tester) async {
    await _openSketch(tester);
    final palm = await tester.startGesture(_at(tester, 40, 40));
    await _drag(tester, (20, 0), (20, 45), kind: PointerDeviceKind.stylus);
    await palm.moveBy(const Offset(30, 0));
    await palm.up();
    await tester.pump();
    _expectLine(_straight(_sketch(tester).lines.single), _middle);
  });

  testWidgets('그린 선이 있으면 나가기 전에 물어보고, 새로 시작하면 빈 종이다', (tester) async {
    await _openSketch(tester);
    await _drag(tester, (20, 0), (20, 45));
    await _tapText(tester, '다른 작품 고르기');
    await _tapText(tester, '계속 그릴래요');
    expect(_sketch(tester).lines, hasLength(1));

    await _tapText(tester, '다른 작품 고르기');
    await _tapText(tester, '나갈래요');
    expect(find.text('오늘은 뭘 만들어 볼까요?'), findsOneWidget);

    await _tapText(tester, '쿠션 커버');
    await _tapText(tester, '밑그림 그리러 가기');
    expect(_sketch(tester).lines, isEmpty);
    expect(_sketch(tester).canUndo, isFalse);
  });

  testWidgets('글자를 크게 키워도 화면이 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _openSketch(tester);
    expect(tester.takeException(), isNull);
  });
}
