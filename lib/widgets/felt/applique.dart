import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'thread_stitch.dart';

/// 아플리케 한 조각: 모양과, 몇 번째 천을 쓸지.
typedef AppliquePiece = ({Path path, int fabric});

/// 천 사진 조각들을 이어 붙여 꿰맨 작은 그림.
///
/// [pieces]는 순서대로 겹쳐 붙이고([silhouette] 밖은 잘라 낸다),
/// 둘레는 블랭킷 스티치로 꿰맨다. [extras]는 단추 같은 작은 장식을 그린다.
class AppliquePainter extends CustomPainter {
  AppliquePainter({
    required this.silhouette,
    required this.pieces,
    required this.fabrics,
    required this.fallbackColors,
    required this.seed,
    this.threadColor = const Color(0xFFF3E6CF),
    this.fabricScale = 0.09,
    this.extras,
    this.origin = Offset.zero,
    this.border,
  });

  final Path silhouette;
  final List<AppliquePiece> pieces;

  /// 아직 못 읽은 천은 null. 그 조각은 [fallbackColors]로 칠한다.
  final List<ui.Image?> fabrics;
  final List<Color> fallbackColors;
  final int seed;
  final Color threadColor;

  /// 천 사진 1px을 그림에서 몇 px로 그릴지.
  final double fabricScale;
  final void Function(Canvas canvas)? extras;

  /// 그림 좌표에서 캔버스 왼쪽 위가 될 곳(여백을 잘라 낼 때).
  final Offset origin;

  /// 둘레 바느질. 없으면 블랭킷 스티치로 꿰맨다.
  final void Function(Canvas canvas, Path silhouette)? border;

  static const _ink = Color(0xFF3B2F2A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(-origin.dx, -origin.dy);
    // 바닥에서 살짝 떠 있는 그림자.
    canvas.drawPath(
      silhouette.shift(const Offset(1.2, 2.6)),
      Paint()
        ..color = _ink.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );

    canvas.save();
    canvas.clipPath(silhouette);
    final random = Random(seed);
    for (final piece in pieces) {
      // 앞서 붙인 조각 위로 이 조각의 그림자가 얇게 진다.
      canvas.drawPath(
        piece.path.shift(const Offset(0.5, 1.1)),
        Paint()
          ..color = _ink.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
      );
      canvas.drawPath(piece.path, _fabricPaint(piece.fabric, random));
      // 가위로 자른 면.
      canvas.drawPath(
        piece.path,
        Paint()
          ..color = _ink.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5,
      );
    }
    canvas.restore();

    if (border case final border?) {
      border(canvas, silhouette);
    } else {
      paintBlanketStitch(
        canvas,
        silhouette,
        inside: silhouette,
        color: threadColor,
        seed: seed + 11,
      );
    }
    extras?.call(canvas);
  }

  Paint _fabricPaint(int index, Random random) {
    final image = fabrics.isEmpty ? null : fabrics[index % fabrics.length];
    if (image == null) {
      return Paint()..color = fallbackColors[index % fallbackColors.length];
    }
    // 조각마다 천을 조금씩 돌리고 옮겨서 같은 천도 다르게 보이게 한다.
    final angle = (random.nextDouble() * 2 - 1) * 8 * pi / 180;
    final k = fabricScale;
    final dx = random.nextDouble() * 300, dy = random.nextDouble() * 300;
    final c = cos(angle) * k, s = sin(angle) * k;
    return Paint()
      ..shader = ImageShader(
        image,
        TileMode.mirror,
        TileMode.mirror,
        Float64List.fromList([
          c, s, 0, 0, //
          -s, c, 0, 0, //
          0, 0, 1, 0, //
          -(c * dx - s * dy), -(s * dx + c * dy), 0, 1, //
        ]),
        filterQuality: FilterQuality.medium,
      );
  }

  @override
  bool shouldRepaint(AppliquePainter old) =>
      old.seed != seed ||
      old.threadColor != threadColor ||
      old.origin != origin ||
      !_sameImages(old.fabrics, fabrics);

  static bool _sameImages(List<ui.Image?> a, List<ui.Image?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }
}

/// 실로 꿰맨 단추 하나.
void paintSewnButton(
  Canvas canvas,
  Offset center, {
  double radius = 6.5,
  Color color = const Color(0xFFD4A84B),
  Color thread = const Color(0xFFF3E6CF),
}) {
  const ink = Color(0xFF3B2F2A);
  canvas.drawCircle(
    center + const Offset(0.6, 1.4),
    radius,
    Paint()
      ..color = ink.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
  );
  canvas.drawCircle(center, radius, Paint()..color = color);
  // 테두리는 도톰하게 솟은 느낌으로 조금 어둡게, 안쪽 고리는 밝게.
  canvas.drawCircle(
    center,
    radius - 0.4,
    Paint()
      ..color = Color.lerp(color, ink, 0.35)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8,
  );
  canvas.drawCircle(
    center,
    radius * 0.68,
    Paint()
      ..color = Color.lerp(color, const Color(0xFFFFFFFF), 0.25)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6,
  );
  final d = radius * 0.28;
  final holes = [
    center + Offset(-d, -d),
    center + Offset(d, -d),
    center + Offset(d, d),
    center + Offset(-d, d),
  ];
  paintThread(canvas, holes[0], holes[2], color: thread, width: 1.1);
  paintThread(canvas, holes[1], holes[3], color: thread, width: 1.1);
}
