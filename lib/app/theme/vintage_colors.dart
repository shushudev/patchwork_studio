import 'package:flutter/material.dart';

/// 바랜 리넨과 크라프트지, 오래된 퀼트에서 가져온 색. 원색·형광·순백은 쓰지 않는다.
abstract final class VintageColors {
  // 바탕
  static const linen = Color(0xFFF3EBDD);
  static const linenLight = Color(0xFFF8F2E7);
  static const kraft = Color(0xFFE2D3B8);
  static const kraftDeep = Color(0xFFCDB993);

  // 글자와 실 (검정 대신 짙은 고동)
  static const ink = Color(0xFF3B2F2A);
  static const inkSoft = Color(0xFF6B5A4E);
  static const inkFaint = Color(0xFFA6937F);

  // 포인트
  static const dustyRose = Color(0xFFC98B86);
  static const sage = Color(0xFF9AA889);
  static const mustard = Color(0xFFD4A84B);
  static const fadedDenim = Color(0xFF6E86A0);
  static const rust = Color(0xFFB4633F);

  /// 부드러운 갈색 그림자.
  static const shadow = Color(0x2E3B2F2A);

  static const accents = [dustyRose, sage, mustard, fadedDenim, rust];
}
