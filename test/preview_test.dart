import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/geometry/face_finder.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/models/fabric_needs.dart';
import 'package:patchwork_studio/models/piece.dart';
import 'package:patchwork_studio/models/placement.dart';
import 'package:patchwork_studio/providers/arrange_provider.dart';
import 'package:patchwork_studio/screens/preview/preview_painter.dart';
import 'package:patchwork_studio/screens/preview/preview_screen.dart';
import 'package:patchwork_studio/services/export.dart';

class _FakeExport extends ExportService {
  final shared = <({String name, String mime, int bytes})>[];

  @override
  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    String? text,
    Rect? origin,
  }) async => shared.add((name: fileName, mime: mimeType, bytes: bytes.length));
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  group('필요한 천', () {
    // 40×20 틀을 반으로 나눈 두 조각.
    final pieces = [
      for (final (i, face) in findFaces(
        width: 40,
        height: 20,
        lines: const [Segment(Point(20, 0), Point(20, 20))],
      ).faces.indexed)
        Piece(number: i + 1, face: face),
    ];
    Placement put(String id) =>
        Placement(fabricId: id, offset: const Point(0, 0));

    test('천마다 시접 포함 넓이를 더하고, 많이 쓰는 천부터', () {
      final needs = fabricNeeds(pieces, {
        pieces[0].key: put('a'),
        pieces[1].key: put('a'),
      });
      final need = needs.single;
      expect(need.pieceNumbers, [1, 2]);
      // 20×20 조각에 시접 0.7cm를 두르면 21.4×21.4.
      expect(need.areaCm2, closeTo(2 * 21.4 * 21.4, 0.01));
      expect(need.withWasteCm2, closeTo(need.areaCm2 * 1.15, 1e-9));
      expect(need.squareSideCm, sqrt(need.withWasteCm2).ceil());
    });

    test('천을 안 놓은 조각은 세지 않는다', () {
      expect(fabricNeeds(pieces, const {}), isEmpty);
      final needs = fabricNeeds(pieces, {pieces[1].key: put('b')});
      expect(needs.single.pieceNumbers, [2]);
      expect(
        fabricNeeds(pieces, {
          pieces[1].key: put('b'),
        }, withSeam: false).single.areaCm2,
        closeTo(400, 1e-9),
      );
    });
  });

  testWidgets('바느질 화면에서 완성 보기로 가서 배경을 바꾸고 그림을 공유한다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final export = _FakeExport();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [exportServiceProvider.overrideWithValue(export)],
        child: const PatchworkApp(),
      ),
    );
    await _tapText(tester, '쿠션 커버');
    await _tapText(tester, '밑그림 그리러 가기');
    await _tapText(tester, '똑같이 나누기');
    await _tapText(tester, '이렇게 나누기');
    await _tapText(tester, '조각 나누기');
    await _tapText(tester, '천 대 보기');
    await tester.tap(find.byKey(const Key('plan-shuffle')));
    await tester.pumpAndSettle();
    await _tapText(tester, '바느질 정하기');
    await tester.tap(find.byKey(const Key('go-preview')));
    await tester.pumpAndSettle();
    expect(find.byType(PreviewScreen), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PreviewScreen)),
    );
    final used = {
      for (final p in container.read(arrangeProvider).fills.values) p.fabricId,
    };
    expect(find.textContaining('한 장이면 넉넉해요'), findsNWidgets(used.length));

    PreviewPainter painter() =>
        tester
                .widget<CustomPaint>(find.byKey(const Key('preview-stage')))
                .painter!
            as PreviewPainter;
    expect(painter().backdrop, PreviewBackdrop.desk);
    await tester.tap(find.byKey(const Key('backdrop-table')));
    await tester.pump();
    expect(painter().progress.value, lessThan(1), reason: '배경을 바꾸면 땀이 다시 나타난다');
    await tester.pumpAndSettle();
    expect(painter().backdrop, PreviewBackdrop.table);

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('preview-share')));
      for (var i = 0; i < 50 && export.shared.isEmpty; i++) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
    expect(export.shared.single.name, '나의 쿠션 커버.png');
    expect(export.shared.single.mime, 'image/png');
    expect(export.shared.single.bytes, greaterThan(1000));
  });
}
