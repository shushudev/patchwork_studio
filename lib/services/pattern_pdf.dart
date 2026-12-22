import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../geometry/polygon.dart';
import '../models/piece.dart';
import '../models/project.dart';

/// A4 세로(cm).
const pdfPageWidthCm = 21.0;
const pdfPageHeightCm = 29.7;

/// 종이 가장자리 여백(cm). 프린터가 못 찍는 곳을 비운다.
const pdfMarginCm = 1.0;

/// 조각 사이 틈(cm).
const pdfGapCm = 0.6;

/// 첫 장 위쪽의 제목과 크기 확인 네모 자리(cm).
const pdfHeaderCm = 5.8;

const _ptPerCm = 72 / 2.54;

/// 종이 한 장에 놓인 조각 한 토막.
class PdfPlacement {
  const PdfPlacement({
    required this.piece,
    required this.page,
    required this.at,
    required this.window,
    this.tile,
  });

  final Piece piece;

  /// 0부터 센 쪽.
  final int page;

  /// 조각(시접 포함) 상자의 왼쪽 위가 놓일 종이 위 자리(cm).
  final Point<double> at;

  /// 이 쪽에 보이는 조각 상자 안의 부분(cm, 조각 상자 기준).
  final Rectangle<double> window;

  /// 종이보다 큰 조각을 나눠 찍을 때 (몇째 줄, 몇째 칸, 줄 수, 칸 수).
  final ({int row, int column, int rows, int columns})? tile;
}

Rectangle<double> _cutBox(Piece piece) => piece.bounds(withSeam: true);

/// 조각을 실제 크기로 A4 종이에 늘어놓는다.
///
/// 종이에 들어가는 조각은 선반처럼 줄지어 놓고, 종이보다 큰 조각은
/// 여러 장으로 나눠 찍어 이어 붙이게 한다.
List<PdfPlacement> layoutPattern(List<Piece> pieces) {
  const usableWidth = pdfPageWidthCm - pdfMarginCm * 2;
  const usableHeight = pdfPageHeightCm - pdfMarginCm * 2;
  final placements = <PdfPlacement>[];
  var page = 0;
  var x = 0.0, y = pdfHeaderCm, shelf = 0.0;

  final small = <Piece>[], large = <Piece>[];
  for (final piece in pieces) {
    final box = _cutBox(piece);
    (box.width <= usableWidth && box.height <= usableHeight ? small : large)
        .add(piece);
  }
  // 키 큰 조각부터 놓아야 선반 사이 빈틈이 적다.
  small.sort((a, b) => _cutBox(b).height.compareTo(_cutBox(a).height));

  for (final piece in small) {
    final box = _cutBox(piece);
    if (x > 0 && x + box.width > usableWidth) {
      x = 0;
      y += shelf + pdfGapCm;
      shelf = 0;
    }
    if (y + box.height > usableHeight) {
      page++;
      x = 0;
      y = 0;
      shelf = 0;
    }
    placements.add(
      PdfPlacement(
        piece: piece,
        page: page,
        at: Point(pdfMarginCm + x, pdfMarginCm + y),
        window: Rectangle(0, 0, box.width, box.height),
      ),
    );
    x += box.width + pdfGapCm;
    shelf = max(shelf, box.height);
  }

  if (placements.isNotEmpty) page++;
  for (final piece in large) {
    final box = _cutBox(piece);
    final columns = (box.width / usableWidth).ceil();
    final rows = (box.height / usableHeight).ceil();
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        final window = Rectangle(
          c * usableWidth,
          r * usableHeight,
          min(usableWidth, box.width - c * usableWidth),
          min(usableHeight, box.height - r * usableHeight),
        );
        placements.add(
          PdfPlacement(
            piece: piece,
            page: page++,
            at: Point(pdfMarginCm - window.left, pdfMarginCm - window.top),
            window: window,
            tile: (row: r, column: c, rows: rows, columns: columns),
          ),
        );
      }
    }
  }
  return placements;
}

/// 실제 크기 도안 PDF. 조각마다 자르는 선(시접 포함, 실선)과 꿰매는 선(점선),
/// 번호와 크기를 적는다. 첫 장의 5cm 네모로 인쇄 배율을 확인할 수 있다.
Uint8List patternPdf(Project project, List<Piece> pieces) {
  final placements = layoutPattern(pieces);
  final pageCount = placements.isEmpty
      ? 1
      : placements.map((p) => p.page).reduce(max) + 1;
  final pages = [for (var i = 0; i < pageCount; i++) StringBuffer()];

  String n(double v) => v.toStringAsFixed(2);
  // cm(종이 왼쪽 위 기준) → PDF 점(왼쪽 아래 기준).
  String pt(double xCm, double yCm) =>
      '${n(xCm * _ptPerCm)} ${n((pdfPageHeightCm - yCm) * _ptPerCm)}';
  void text(StringBuffer out, double xCm, double yCm, double size, String s) {
    // 기본 글꼴은 ASCII만 쓴다. 다른 글자는 ?로 바꿔 파일이 깨지지 않게 한다.
    final safe = String.fromCharCodes(
      s.runes.map((r) => r < 32 || r > 126 ? 63 : r),
    ).replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
    out.writeln('BT /F1 ${n(size)} Tf ${pt(xCm, yCm)} Td ($safe) Tj ET');
  }

  void polygon(StringBuffer out, Polygon polygon, Point<double> shift) {
    for (final (i, p) in polygon.points.indexed) {
      out.writeln('${pt(p.x + shift.x, p.y + shift.y)} ${i == 0 ? 'm' : 'l'}');
    }
    out.writeln('h S');
  }

  // 첫 장: 제목, 안내, 5cm 확인 네모.
  final first = pages.first;
  text(first, pdfMarginCm, pdfMarginCm + 0.6, 14, 'Patchwork pattern - 1:1');
  text(
    first,
    pdfMarginCm,
    pdfMarginCm + 1.2,
    9,
    '${formatCm(project.widthCm)} x ${formatCm(project.heightCm)} cm  /  '
    '${pieces.length} pieces  /  solid: cut line (seam '
    '${seamAllowanceCm}cm)  dashed: sewing line',
  );
  text(
    first,
    pdfMarginCm,
    pdfMarginCm + 1.7,
    9,
    'Print at 100% (actual size). The square must measure 5 cm.',
  );
  // 제목 오른쪽에 5cm 네모. 자로 재서 5cm면 실제 크기로 찍힌 것이다.
  first.writeln('0.8 w [] 0 d');
  final square = pdfPageWidthCm - pdfMarginCm - 5;
  first.writeln(
    '${pt(square, pdfMarginCm + 5)} ${n(5 * _ptPerCm)} ${n(5 * _ptPerCm)} re S',
  );
  text(first, square + 1.9, pdfMarginCm + 2.7, 11, '5 cm');

  for (final place in placements) {
    final out = pages[place.page];
    final box = _cutBox(place.piece);
    // 조각 좌표(cm) → 종이 좌표(cm).
    final shift = Point(place.at.x - box.left, place.at.y - box.top);
    final face = place.piece.face;
    final window = place.window;
    out
      ..writeln('q')
      // 이 쪽에 보일 부분만 그린다.
      ..writeln(
        '${pt(place.at.x + window.left, place.at.y + window.top + window.height)} '
        '${n(window.width * _ptPerCm)} ${n(window.height * _ptPerCm)} re W n',
      )
      ..writeln('1 w [] 0 d 0.23 0.18 0.16 RG');
    polygon(out, face.outline.offset(seamAllowanceCm), shift);
    for (final hole in face.holes) {
      final box = hole.bounds;
      if (box.width > seamAllowanceCm * 3 && box.height > seamAllowanceCm * 3) {
        polygon(out, hole.offset(-seamAllowanceCm), shift);
      }
    }
    out.writeln('0.6 w [4 3] 0 d');
    polygon(out, face.outline, shift);
    for (final hole in face.holes) {
      polygon(out, hole, shift);
    }
    final spot = face.labelSpot.point;
    final label = place.piece.sizeLabel(withSeam: false).replaceAll('×', 'x');
    out.writeln('0.23 0.18 0.16 rg');
    text(
      out,
      spot.x + shift.x - 0.3,
      spot.y + shift.y,
      16,
      '${place.piece.number}',
    );
    text(out, spot.x + shift.x - 1.2, spot.y + shift.y + 0.6, 8, label);
    out.writeln('Q');
    if (place.tile case final tile?) {
      // 나눠 찍은 쪽: 몇 번째 토막인지와 이어 붙일 자리.
      text(
        out,
        pdfMarginCm,
        pdfPageHeightCm - pdfMarginCm + 0.6,
        9,
        'Piece ${place.piece.number}: row ${tile.row + 1}/${tile.rows}, '
        'column ${tile.column + 1}/${tile.columns}. '
        'Tape pages edge to edge.',
      );
      out.writeln('0.4 w [2 2] 0 d');
      out.writeln(
        '${pt(pdfMarginCm, pdfMarginCm + window.height)} '
        '${n(window.width * _ptPerCm)} ${n(window.height * _ptPerCm)} re S',
      );
    }
  }
  for (final (i, out) in pages.indexed) {
    text(
      out,
      pdfPageWidthCm - pdfMarginCm - 1.4,
      pdfPageHeightCm - pdfMarginCm + 0.6,
      9,
      '${i + 1} / $pageCount',
    );
  }
  return _writePdf([for (final page in pages) page.toString()]);
}

/// 글꼴 하나(Helvetica)와 쪽들로 된 가장 작은 PDF를 만든다.
Uint8List _writePdf(List<String> contents) {
  final objects = <String>[];
  final pageIds = <int>[];
  // 1: 목록, 2: 쪽 묶음, 3: 글꼴, 그 뒤로 쪽마다 (쪽, 내용) 두 개씩.
  objects
    ..add('<< /Type /Catalog /Pages 2 0 R >>')
    ..add('')
    ..add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
  final width = (pdfPageWidthCm * _ptPerCm).toStringAsFixed(2);
  final height = (pdfPageHeightCm * _ptPerCm).toStringAsFixed(2);
  for (final content in contents) {
    final pageId = objects.length + 1;
    pageIds.add(pageId);
    objects
      ..add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $width $height] '
        '/Resources << /Font << /F1 3 0 R >> >> /Contents ${pageId + 1} 0 R >>',
      )
      ..add('<< /Length ${content.length} >>\nstream\n${content}endstream');
  }
  objects[1] =
      '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] '
      '/Count ${pageIds.length} >>';

  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (i, body) in objects.indexed) {
    // 모두 ASCII라 글자 수가 곧 바이트 수다.
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n$body\nendobj\n');
  }
  final xref = out.length;
  out
    ..write('xref\n0 ${objects.length + 1}\n')
    ..write('0000000000 65535 f \n');
  for (final offset in offsets) {
    out.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return latin1.encode(out.toString());
}
