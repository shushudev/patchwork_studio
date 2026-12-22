import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/geometry/face_finder.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/models/piece.dart';
import 'package:patchwork_studio/models/project.dart';
import 'package:patchwork_studio/services/export.dart';
import 'package:patchwork_studio/services/pattern_pdf.dart';

List<Piece> _pieces(double width, double height, List<Segment> lines) => [
  for (final (i, face) in findFaces(
    width: width,
    height: height,
    lines: lines,
  ).faces.indexed)
    Piece(number: i + 1, face: face),
];

/// 3×3 쿠션 조각(15cm).
final _grid = _pieces(45, 45, const [
  Segment(Point(15, 0), Point(15, 45)),
  Segment(Point(30, 0), Point(30, 45)),
  Segment(Point(0, 15), Point(45, 15)),
  Segment(Point(0, 30), Point(45, 30)),
]);

class _FakeExport extends ExportService {
  final shared = <({String name, String mime, Uint8List bytes})>[];

  @override
  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    String? text,
    Rect? origin,
  }) async => shared.add((name: fileName, mime: mimeType, bytes: bytes));
}

void main() {
  group('도안을 A4에 늘어놓기', () {
    test('종이에 들어가는 조각은 모두 한 번씩, 여백 안에, 서로 겹치지 않게', () {
      final placements = layoutPattern(_grid);
      expect(placements.map((p) => p.piece.number).toSet(), {
        for (var i = 1; i <= 9; i++) i,
      });
      expect(placements, hasLength(9));
      for (final p in placements) {
        expect(p.tile, isNull);
        final box = Rectangle(p.at.x, p.at.y, p.window.width, p.window.height);
        expect(box.left, greaterThanOrEqualTo(pdfMarginCm - 1e-9));
        expect(box.top, greaterThanOrEqualTo(pdfMarginCm - 1e-9));
        expect(
          box.right,
          lessThanOrEqualTo(pdfPageWidthCm - pdfMarginCm + 1e-9),
        );
        expect(
          box.bottom,
          lessThanOrEqualTo(pdfPageHeightCm - pdfMarginCm + 1e-9),
        );
        // 실제 크기: 15cm 조각 + 시접 0.7cm 양쪽.
        expect(p.window.width, closeTo(16.4, 1e-9));
        for (final q in placements) {
          if (identical(p, q) || p.page != q.page) continue;
          final other = Rectangle(
            q.at.x,
            q.at.y,
            q.window.width,
            q.window.height,
          );
          expect(box.intersection(other)?.width ?? 0, lessThan(1e-9));
        }
      }
      // 첫 장은 제목 자리 아래에서 시작한다.
      expect(
        placements
            .where((p) => p.page == 0)
            .every((p) => p.at.y >= pdfMarginCm + pdfHeaderCm - 1e-9),
        isTrue,
      );
    });

    test('종이보다 큰 조각은 여러 장으로 나눠 빈틈없이 찍는다', () {
      // 45×45 한 조각(시접 포함 46.4cm) → 가로 3장 × 세로 2장.
      final placements = layoutPattern(_pieces(45, 45, const []));
      expect(placements, hasLength(6));
      expect(placements.map((p) => p.page).toSet(), hasLength(6));
      final tile = placements.first.tile!;
      expect((tile.rows, tile.columns), (2, 3));
      final area = placements.fold(
        0.0,
        (sum, p) => sum + p.window.width * p.window.height,
      );
      expect(area, closeTo(46.4 * 46.4, 1e-6));
    });
  });

  test('PDF 뼈대가 맞고(쪽 수, 위치표), 실제 크기 확인 네모가 있다', () {
    const project = Project(
      name: '봄 쿠션',
      kind: ProjectKind.cushion,
      widthCm: 45,
      heightCm: 45,
    );
    final bytes = patternPdf(project, _grid);
    final text = latin1.decode(bytes);
    expect(text, startsWith('%PDF-1.4'));
    expect(text.trimRight(), endsWith('%%EOF'));
    final pages = layoutPattern(_grid).map((p) => p.page).reduce(max) + 1;
    expect(RegExp(r'/Type /Page\b').allMatches(text), hasLength(pages));
    expect(text, contains('/Count $pages'));
    expect(text, contains('The square must measure 5 cm.'));
    expect(text, contains('15 x 15cm'));
    expect(text.contains('봄'), isFalse, reason: '기본 글꼴에 없는 글자는 넣지 않는다');

    // 위치표(xref)의 자리마다 그 번호의 객체가 있어야 PDF가 열린다.
    final xrefAt = int.parse(
      RegExp(r'startxref\n(\d+)').firstMatch(text)!.group(1)!,
    );
    expect(text.substring(xrefAt), startsWith('xref'));
    final entries = RegExp(r'(\d{10}) 00000 n').allMatches(text).toList();
    for (final (i, entry) in entries.indexed) {
      final offset = int.parse(entry.group(1)!);
      expect(text.substring(offset), startsWith('${i + 1} 0 obj'));
    }
    // 내용 길이(/Length)가 실제 stream 길이와 같다.
    for (final m in RegExp(r'/Length (\d+) >>\nstream\n').allMatches(text)) {
      final start = m.end;
      final length = int.parse(m.group(1)!);
      expect(text.substring(start + length), startsWith('endstream'));
    }
  });

  testWidgets('도안 화면에서 실제 크기 도안 PDF를 내보낸다', (tester) async {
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
    for (final text in ['쿠션 커버', '밑그림 그리러 가기', '조각 나누기']) {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('pattern-pdf')));
    await tester.pumpAndSettle();
    expect(export.shared.single.name, '나의 쿠션 커버 도안.pdf');
    expect(export.shared.single.mime, 'application/pdf');
    expect(latin1.decode(export.shared.single.bytes), startsWith('%PDF'));
  });
}
