import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/models/arrangement.dart';
import 'package:patchwork_studio/providers/arrange_provider.dart';
import 'package:patchwork_studio/providers/pieces_provider.dart';
import 'package:patchwork_studio/screens/arrange/arrange_screen.dart';

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// 쿠션 커버를 3×3으로 나눠 천 대 보기 화면까지 간다.
Future<ProviderContainer> _openArrange(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: PatchworkApp()));
  await _tapText(tester, '쿠션 커버');
  await _tapText(tester, '밑그림 그리러 가기');
  await _tapText(tester, '똑같이 나누기');
  await _tapText(tester, '3 × 3 · 15cm');
  await _tapText(tester, '이렇게 나누기');
  await _tapText(tester, '조각 나누기');
  await _tapText(tester, '천 대 보기');
  return ProviderScope.containerOf(tester.element(find.byType(ArrangeScreen)));
}

void main() {
  group('천 섞기', () {
    // 3×3 격자: 조각 0~8, 위아래·옆이 이웃.
    final keys = [for (var i = 0; i < 9; i++) 'p$i'];
    final neighbors = neighborsFrom([
      for (var r = 0; r < 3; r++)
        for (var c = 0; c < 3; c++) ...[
          if (c < 2) ['p${r * 3 + c}', 'p${r * 3 + c + 1}'],
          if (r < 2) ['p${r * 3 + c}', 'p${(r + 1) * 3 + c}'],
        ],
    ]);

    test('천이 넉넉하면 맞닿은 조각에는 늘 다른 천', () {
      for (var seed = 0; seed < 50; seed++) {
        final picks = shuffleFabrics(
          pieceKeys: keys,
          // 넉넉하지 않아도(이웃 넷인 가운데 조각에 천 셋) 격자는 겹치지 않는다.
          fabricIds: const ['a', 'b', 'c'],
          neighbors: neighbors,
          random: Random(seed),
        );
        expect(picks.keys.toSet(), keys.toSet());
        for (final MapEntry(:key, :value) in neighbors.entries) {
          for (final other in value) {
            expect(picks[key], isNot(picks[other]), reason: 'seed $seed');
          }
        }
      }
    });

    test('천을 고르게 돌려 쓴다', () {
      final picks = shuffleFabrics(
        pieceKeys: keys,
        fabricIds: const ['a', 'b', 'c'],
        neighbors: const {},
        random: Random(1),
      );
      final counts = <String, int>{};
      for (final id in picks.values) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
      expect(counts.values, everyElement(3));
    });

    test('같은 시드면 같은 결과, 천이 없으면 아무것도 안 놓는다', () {
      Map<String, String> run(int seed) => shuffleFabrics(
        pieceKeys: keys,
        fabricIds: const ['a', 'b', 'c', 'd', 'e'],
        neighbors: neighbors,
        random: Random(seed),
      );
      expect(run(7), run(7));
      expect(
        shuffleFabrics(
          pieceKeys: keys,
          fabricIds: const [],
          neighbors: neighbors,
          random: Random(1),
        ),
        isEmpty,
      );
    });
  });

  testWidgets('섞어 보기는 모든 조각을 채우고, 되돌리기 한 번에 돌아온다', (tester) async {
    final container = await _openArrange(tester);
    await _tapKey(tester, 'plan-shuffle');
    final fills = container.read(arrangeProvider).fills;
    expect(fills, hasLength(container.read(piecesProvider).pieces.length));
    await tester.tap(find.byTooltip('되돌리기'));
    await tester.pumpAndSettle();
    expect(container.read(arrangeProvider).fills, isEmpty);
  });

  testWidgets('배치안 A와 B를 담고, 비교해서 A로 돌아간다', (tester) async {
    final container = await _openArrange(tester);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('plan-compare')))
          .onPressed,
      isNull,
    );
    await _tapKey(tester, 'plan-shuffle');
    final a = container.read(arrangeProvider).fills;
    await _tapKey(tester, 'plan-slot-A');
    await _tapKey(tester, 'plan-save-A');

    do {
      await _tapKey(tester, 'plan-shuffle');
    } while (container.read(arrangeProvider).fills == a);
    final b = container.read(arrangeProvider).fills;
    await _tapKey(tester, 'plan-slot-B');
    await _tapKey(tester, 'plan-save-B');
    expect(container.read(arrangeProvider).saved.keys, ['A', 'B']);

    await _tapKey(tester, 'plan-compare');
    expect(find.text('A로 할래요'), findsOneWidget);
    await _tapKey(tester, 'plan-pick-A');
    expect(container.read(arrangeProvider).fills, a);

    await _tapKey(tester, 'plan-slot-B');
    await _tapKey(tester, 'plan-load-B');
    expect(container.read(arrangeProvider).fills, b);
  });
}
