import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// 회색 질감 사진을 [color] 위에 겹쳐 칠한다. 색은 그대로 두고 결과 얼룩만 남는다.
///
/// [scale]은 사진 1px을 화면 몇 px로 그릴지, [shift]는 사진 안에서 어디부터 쓸지,
/// [strength]는 결이 얼마나 진하게 보일지(0~1).
void paintTexturedColor(
  Canvas canvas,
  Rect area, {
  required Color color,
  required ui.Image? texture,
  double scale = 0.55,
  Offset shift = Offset.zero,
  double strength = 0.85,
}) {
  canvas.drawRect(area, Paint()..color = color);
  final image = texture;
  if (image == null) return;
  canvas.drawRect(
    area,
    Paint()
      ..shader = ImageShader(
        image,
        TileMode.mirror,
        TileMode.mirror,
        Float64List.fromList([
          scale, 0, 0, 0, //
          0, scale, 0, 0, //
          0, 0, 1, 0, //
          -shift.dx * scale, -shift.dy * scale, 0, 1, //
        ]),
        filterQuality: FilterQuality.medium,
      )
      ..blendMode = BlendMode.overlay
      ..color = Color.fromRGBO(255, 255, 255, strength),
  );
}
