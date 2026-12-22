import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/data/stitch_catalog.dart';
import 'package:patchwork_studio/painters/stitch_painter.dart';
import 'package:patchwork_studio/providers/stitch_provider.dart';
import 'package:patchwork_studio/screens/stitch/stitch_edge_painter.dart';
import 'package:patchwork_studio/screens/stitch/stitch_guide_sheet.dart';
import 'package:patchwork_studio/screens/stitch/stitch_screen.dart';

Matcher _near(double x, double y) =>
    predicate<Offset>((p) => (p - Offset(x, y)).distance < 1e-4, '($x, $y) 근처');

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  group('선을 따라 점 찍기', () {
    test('곧은 선에 같은 간격으로 처음과 끝까지 찍는다', () {
      final samples = samplePath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(100, 0),
        25,
      );
      expect(samples, hasLength(5));
      for (var i = 0; i < samples.length; i++) {
        expect(samples[i].position, _near(i * 25.0, 0));
        expect(samples[i].distance, closeTo(i * 25.0, 1e-9));
        expect(samples[i].direction, _near(1, 0));
      }
    });

    test('남는 길이가 간격보다 짧으면 끝점은 찍지 않는다', () {
      final samples = samplePath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(0, 90),
        20,
        start: 5,
      );
      expect(samples.map((s) => s.position), [
        for (final y in [5.0, 25.0, 45.0, 65.0, 85.0]) _near(0, y),
      ]);
      expect(samples.first.direction, _near(0, 1));
    });

    test('꺾인 선은 꺾인 곳을 지나 선의 길이로 잰다', () {
      final samples = samplePath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(30, 0)
          ..lineTo(30, 30),
        20,
      );
      expect(samples.map((s) => s.position), [
        _near(0, 0),
        _near(20, 0),
        _near(30, 10),
        _near(30, 30),
      ]);
      expect(samples[2].direction, _near(0, 1));
    });

    test('닫힌 선은 끝과 처음이 겹치지 않게 한 바퀴를 고르게 찍는다', () {
      final samples = samplePath(
        Path()..addRect(const Rect.fromLTWH(0, 0, 40, 20)),
        10,
      );
      expect(samples, hasLength(12));
      final first = samples.first.position, last = samples.last.position;
      expect((first - last).distance, closeTo(10, 1e-6));
      // 이웃한 점 사이는 늘 선을 따라 10.
      for (var i = 1; i < samples.length; i++) {
        expect(
          samples[i].distance - samples[i - 1].distance,
          closeTo(10, 1e-9),
        );
      }
    });
  });

  test('도감에는 이음선 방식 3종, 겉 장식 9종이 빠짐없이 있다', () {
    expect(stitchCatalog.keys, unorderedEquals(StitchStyle.values));
    final seams = [
      for (final s in StitchStyle.values)
        if (s.info.group == StitchGroup.seam) s,
    ];
    expect(seams, [
      StitchStyle.handPiecing,
      StitchStyle.machineStraight,
      StitchStyle.ladder,
    ]);
    for (final style in StitchStyle.values) {
      final info = style.info;
      expect(info.difficulty, inInclusiveRange(1, 3));
      expect(info.stars.length, 3);
      expect(info.threadWidthMm, greaterThan(0));
      expect(info.spacingMm, greaterThan(0));
      expect(info.visibleOutside, info.group == StitchGroup.decorative);
      expect([
        info.nameKo,
        info.nameEn,
        info.summary,
        info.usedFor,
      ], everyElement(isNotEmpty));
    }
  });

  test('모든 바느질을 곧은 선·곡선·닫힌 선에 그릴 수 있고, 다시 그려도 같다', () {
    final paths = [
      Path()
        ..moveTo(0, 0)
        ..lineTo(200, 0),
      Path()
        ..moveTo(0, 0)
        ..cubicTo(60, -80, 140, 80, 200, 0),
      Path()..addOval(const Rect.fromLTWH(0, 0, 120, 80)),
      // 땀 하나보다 짧은 선.
      Path()
        ..moveTo(0, 0)
        ..lineTo(3, 0),
    ];
    for (final style in StitchStyle.values) {
      for (final path in paths) {
        final recorder = ui.PictureRecorder();
        paintStitch(
          Canvas(recorder),
          path,
          style,
          color: const Color(0xFFF3E6CF),
          pxPerMm: 3,
          seed: 4,
        );
        recorder.endRecording().dispose();
      }
    }
  });

  testWidgets('천 대 보기에서 바느질 화면으로 가서 도감을 펼친다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
    await _tapText(tester, '쿠션 커버');
    await _tapText(tester, '밑그림 그리러 가기');
    await _tapText(tester, '조각 나누기');
    await _tapText(tester, '천 대 보기');
    await _tapText(tester, '바느질 정하기');
    expect(find.byType(StitchScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('stitch-guide')));
    await tester.pumpAndSettle();
    expect(find.text('이음선 방식'), findsOneWidget);
    for (final style in StitchStyle.values) {
      final name = find.descendant(
        of: find.byType(StitchGuide),
        matching: find.text(style.info.nameKo),
      );
      await tester.scrollUntilVisible(
        name,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(name, findsOneWidget);
    }
    expect(find.text('겉 장식 스티치'), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('이음선 방식'), findsNothing);
  });

  group('변마다 바느질 정하기', () {
    // 쿠션 커버를 2×2로 나눠 바느질 화면까지 간다: 이음선 4, 테두리 8.
    Future<void> openStitch(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
      await _tapText(tester, '쿠션 커버');
      await _tapText(tester, '밑그림 그리러 가기');
      await _tapText(tester, '똑같이 나누기');
      await _tapText(tester, '이렇게 나누기');
      await _tapText(tester, '조각 나누기');
      await _tapText(tester, '천 대 보기');
      await _tapText(tester, '바느질 정하기');
    }

    Future<void> tapPaper(WidgetTester tester, double x, double y) async {
      final paper = find.byKey(const Key('stitch-paper'));
      final painter =
          tester.widget<CustomPaint>(paper).foregroundPainter!
              as StitchEdgePainter;
      await tester.tapAt(
        tester.getTopLeft(paper) + painter.view.toScreen(Point(x, y)),
      );
      await tester.pumpAndSettle();
    }

    StitchState state(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(StitchScreen)),
    ).read(stitchProvider);

    String target(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('stitch-target'))).data!;

    Future<void> choose(WidgetTester tester, StitchStyle style) async {
      final chip = find.byKey(Key('stitch-style-${style.name}'));
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    testWidgets('이음선은 어느 조각 쪽에서 정해도 한 번만 저장된다', (tester) async {
      await openStitch(tester);
      expect(find.text('바느질을 정한 변 0 / 12'), findsOneWidget);

      await tapPaper(tester, 22.2, 10);
      expect(target(tester), '①과 ② 사이 이음선');
      await choose(tester, StitchStyle.backstitch);
      expect(state(tester).choices, hasLength(1));

      await tapPaper(tester, 22.2, 10); // 다시 누르면 고르기가 풀린다.
      expect(state(tester).target, isNull);
      await tapPaper(tester, 22.8, 10); // 오른쪽 조각에서 같은 변을 고른다.
      expect(target(tester), '①과 ② 사이 이음선');
      await choose(tester, StitchStyle.whip);
      expect(state(tester).choices, hasLength(1));
      expect(state(tester).choices.values.single.style, StitchStyle.whip);
      expect(find.text('바느질을 정한 변 1 / 12'), findsOneWidget);
    });

    testWidgets('모든 테두리를 한꺼번에 정하고, 한 조각의 변만 지운다', (tester) async {
      await openStitch(tester);
      await tester.tap(find.byKey(const Key('stitch-all-borders')));
      await tester.pumpAndSettle();
      expect(target(tester), '모든 테두리 · 8개');
      // 테두리에는 이음 방식을 쓸 수 없다.
      final seamChip = tester.widget<ChoiceChip>(
        find.byKey(const Key('stitch-style-handPiecing')),
      );
      expect(seamChip.onSelected, isNull);
      await choose(tester, StitchStyle.blanket);
      expect(find.text('바느질을 정한 변 8 / 12'), findsOneWidget);

      await tapPaper(tester, 11, 11);
      expect(target(tester), '①의 모든 변 · 4개');
      await choose(tester, StitchStyle.handPiecing); // 이음선 둘에만 들어간다.
      expect(find.text('바느질을 정한 변 10 / 12'), findsOneWidget);
      final clear = find.byKey(const Key('stitch-clear'));
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(find.text('바느질을 정한 변 6 / 12'), findsOneWidget);

      await tester.tap(find.byKey(const Key('stitch-all-seams')));
      await tester.pumpAndSettle();
      expect(target(tester), '모든 이음선 · 4개');
      await tapPaper(tester, 44.9, 40); // ④의 테두리 변을 누르면 ④가 손댄 조각이 된다.
      await tester.tap(find.byKey(const Key('stitch-all-piece')));
      await tester.pumpAndSettle();
      expect(target(tester), '④의 모든 변 · 4개');
    });
  });
}
