import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/vintage_colors.dart';
import '../../widgets/felt/thread_stitch.dart';
import '../../models/project.dart';
import '../../services/texture_cache.dart';
import '../../widgets/felt/applique.dart';

/// 천 사진 조각을 이어 붙여 꿰맨 작품 그림.
class AppliqueIllustration extends StatefulWidget {
  const AppliqueIllustration({super.key, required this.kind});

  final ProjectKind kind;

  @override
  State<AppliqueIllustration> createState() => _AppliqueIllustrationState();
}

class _AppliqueIllustrationState extends State<AppliqueIllustration> {
  final _images = <String, ui.Image>{};

  @override
  void initState() {
    super.initState();
    loadTexturesInto(Textures.fabrics, _images, () {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final design = _designs[widget.kind]!;
    return FittedBox(
      // 그림 둘레만 조금 남기고 잘라서 크게 보이게 한다.
      child: CustomPaint(
        size: design.size,
        painter: AppliquePainter(
          origin: design.origin,
          silhouette: design.silhouette,
          pieces: design.pieces,
          fabrics: [for (final asset in Textures.fabrics) _images[asset]],
          fallbackColors: const [
            VintageColors.dustyRose,
            VintageColors.sage,
            VintageColors.fadedDenim,
            VintageColors.mustard,
            VintageColors.rust,
            VintageColors.kraftDeep,
          ],
          seed: widget.kind.index * 13 + 5,
          extras: design.extras,
          border: design.border,
        ),
      ),
    );
  }
}

/// 아플리케 그림 하나: 160×110 도화지 위의 모양과, 잘라 보여 줄 범위.
typedef _Design = ({
  Size size,
  Offset origin,
  Path silhouette,
  List<AppliquePiece> pieces,
  void Function(Canvas canvas)? extras,
  void Function(Canvas canvas, Path silhouette)? border,
});

// 천 번호는 [Textures.fabrics] 순서: 0 깅엄, 1 꽃무늬, 2 데님, 3 분홍 체크, 4 러스트 체크, 5 리넨.

/// [rect]를 [cols]×[rows] 조각으로 나눈다. 이음선은 조금씩 비뚤고, 조각끼리 살짝 겹친다.
List<AppliquePiece> _grid(
  Rect rect,
  int cols,
  int rows,
  List<int> fabrics, {
  required int seed,
  Path? within,
}) {
  final random = Random(seed);
  double wobble() => (random.nextDouble() * 2 - 1) * 2;
  final xs = [
    rect.left - 4,
    for (var c = 1; c < cols; c++) rect.left + rect.width * c / cols + wobble(),
    rect.right + 4,
  ];
  final ys = [
    rect.top - 4,
    for (var r = 1; r < rows; r++) rect.top + rect.height * r / rows + wobble(),
    rect.bottom + 4,
  ];
  const overlap = 1.5;
  return [
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < cols; c++)
        (
          path: _cut(
            Path()..addRect(
              Rect.fromLTRB(
                xs[c],
                ys[r],
                xs[c + 1] + overlap,
                ys[r + 1] + overlap,
              ),
            ),
            within,
          ),
          fabric: fabrics[(r * cols + c) % fabrics.length],
        ),
  ];
}

Path _cut(Path piece, Path? within) => within == null
    ? piece
    : Path.combine(PathOperation.intersect, piece, within);

Path _rounded(Rect rect, double radius) =>
    Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

/// 작은 지퍼 손잡이.
void _zipperPull(Canvas canvas, Offset at) {
  const ink = VintageColors.ink;
  const metal = Color(0xFFC9BFAE);
  final tab = RRect.fromRectAndRadius(
    Rect.fromCenter(center: at + const Offset(5, 7), width: 7, height: 13),
    const Radius.circular(2.5),
  );
  canvas.drawRRect(
    tab.shift(const Offset(0.6, 1.4)),
    Paint()
      ..color = ink.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
  );
  canvas.drawRRect(tab, Paint()..color = metal);
  canvas.drawRRect(
    tab,
    Paint()
      ..color = Color.lerp(metal, ink, 0.4)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7,
  );
  canvas.drawCircle(
    at + const Offset(5, 10),
    1.4,
    Paint()..color = Color.lerp(metal, ink, 0.5)!,
  );
  canvas.drawCircle(
    at,
    2.4,
    Paint()
      ..color = Color.lerp(metal, ink, 0.3)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2,
  );
}

final Map<ProjectKind, _Design> _designs = () {
  final cushion = Path()
    ..moveTo(36, 12)
    ..quadraticBezierTo(80, 21, 124, 12)
    ..quadraticBezierTo(116, 55, 124, 98)
    ..quadraticBezierTo(80, 90, 36, 98)
    ..quadraticBezierTo(44, 55, 36, 12)
    ..close();

  // 식탁보: 끝이 물결처럼 늘어진 천 + 다리 둘.
  final cloth = Path()
    ..moveTo(12, 24)
    ..lineTo(148, 24)
    ..lineTo(148, 62);
  for (var i = 0; i < 6; i++) {
    final x0 = 148 - i * 136 / 6, x1 = 148 - (i + 1) * 136 / 6;
    cloth.quadraticBezierTo((x0 + x1) / 2, 72, x1, 62);
  }
  cloth.close();
  final legs = Path()
    ..addRect(const Rect.fromLTWH(30, 56, 7, 46))
    ..addRect(const Rect.fromLTWH(123, 56, 7, 46));

  final pouch = _rounded(const Rect.fromLTWH(22, 30, 114, 64), 8);
  final band = _cut(
    Path()..addRect(const Rect.fromLTWH(18, 26, 122, 15)),
    pouch,
  );

  const free = Rect.fromLTWH(28, 16, 104, 78);

  return {
    ProjectKind.wallet: (
      size: const Size(136, 74),
      origin: const Offset(12, 24),
      silhouette: _rounded(const Rect.fromLTWH(18, 30, 124, 58), 7),
      pieces: <AppliquePiece>[
        // 조각끼리 1~2px씩 겹치게 오려서 이음새에 그림자가 지게 한다.
        (
          path: Path()
            ..addPolygon(const [
              Offset(14, 26),
              Offset(60, 26),
              Offset(57, 92),
              Offset(14, 92),
            ], true),
          fabric: 5,
        ),
        (
          path: Path()
            ..addPolygon(const [
              Offset(56, 26),
              Offset(104, 26),
              Offset(101, 92),
              Offset(54, 92),
            ], true),
          fabric: 1,
        ),
        (
          path: Path()
            ..addPolygon(const [
              Offset(100, 26),
              Offset(146, 26),
              Offset(146, 92),
              Offset(99, 92),
            ], true),
          fabric: 4,
        ),
        // 덮개: 아래쪽 가운데가 둥글게 내려온다.
        (
          path: Path()
            ..moveTo(14, 26)
            ..lineTo(146, 26)
            ..lineTo(146, 49)
            ..quadraticBezierTo(112, 52, 80, 66)
            ..quadraticBezierTo(48, 52, 14, 49)
            ..close(),
          fabric: 2,
        ),
      ],
      extras: (canvas) => paintSewnButton(canvas, const Offset(80, 61)),
      border: null,
    ),
    ProjectKind.pouch: (
      size: const Size(132, 74),
      origin: const Offset(16, 24),
      silhouette: pouch,
      pieces: [
        ..._grid(const Rect.fromLTWH(22, 41, 114, 53), 3, 1, const [
          3,
          1,
          4,
        ], seed: 2),
        (path: band, fabric: 2),
      ],
      extras: (canvas) => _zipperPull(canvas, const Offset(140, 34)),
      border: null,
    ),
    ProjectKind.cushion: (
      size: const Size(100, 98),
      origin: const Offset(30, 6),
      silhouette: cushion,
      pieces: _grid(const Rect.fromLTWH(34, 10, 92, 90), 3, 3, const [
        0,
        5,
        1,
        3,
        2,
        4,
        1,
        4,
        5,
      ], seed: 3),
      extras: (canvas) => paintSewnButton(
        canvas,
        const Offset(80, 55),
        color: VintageColors.fadedDenim,
      ),
      border: null,
    ),
    ProjectKind.tablecloth: (
      size: const Size(146, 86),
      origin: const Offset(7, 19),
      silhouette: Path.combine(PathOperation.union, cloth, legs),
      pieces: [
        (path: legs, fabric: 5),
        ..._grid(
          const Rect.fromLTWH(12, 24, 136, 48),
          5,
          2,
          const [0, 1, 3, 2, 4, 3, 4, 0, 1, 2],
          seed: 4,
          within: cloth,
        ),
      ],
      extras: null,
      border: null,
    ),
    ProjectKind.blanket: (
      size: const Size(86, 106),
      origin: const Offset(37, 2),
      silhouette: _rounded(const Rect.fromLTWH(43, 6, 74, 98), 4),
      pieces: _grid(const Rect.fromLTWH(43, 6, 74, 98), 3, 4, const [
        3,
        2,
        5,
        1,
        0,
        4,
        5,
        4,
        3,
        2,
        1,
        0,
      ], seed: 5),
      extras: null,
      border: null,
    ),
    ProjectKind.custom: (
      size: const Size(116, 90),
      origin: const Offset(22, 10),
      silhouette: _rounded(free, 6),
      pieces: [(path: Path()..addRect(free.inflate(4)), fabric: 5)],
      // 아직 정하지 않은 크기라 홈질 점선 테두리와 + 한 땀.
      extras: (canvas) {
        const center = Offset(80, 55);
        paintThread(
          canvas,
          center - const Offset(0, 11),
          center + const Offset(0, 11),
          color: VintageColors.rust,
          width: 2.6,
        );
        paintThread(
          canvas,
          center - const Offset(11, 0),
          center + const Offset(11, 0),
          color: VintageColors.rust,
          width: 2.6,
        );
      },
      border: (canvas, silhouette) => paintRunningStitch(
        canvas,
        _rounded(free.deflate(5), 3),
        color: VintageColors.rust,
        seed: 17,
        stitch: 6,
        gap: 4,
        width: 1.8,
      ),
    ),
  };
}();
