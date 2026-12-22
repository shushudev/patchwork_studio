import 'package:flutter/material.dart';

import 'vintage_colors.dart';

/// 제목과 본문은 고운바탕, 안내 문구와 라벨은 손글씨 Gaegu.
abstract final class VintageText {
  static const serif = 'GowunBatang';
  static const hand = 'Gaegu';

  static const title = TextStyle(
    fontFamily: serif,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: VintageColors.ink,
    height: 1.25,
  );

  static const heading = TextStyle(
    fontFamily: serif,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: VintageColors.ink,
    height: 1.3,
  );

  static const body = TextStyle(
    fontFamily: serif,
    fontSize: 16,
    color: VintageColors.ink,
    height: 1.5,
  );

  static const bodySmall = TextStyle(
    fontFamily: serif,
    fontSize: 14,
    color: VintageColors.inkSoft,
    height: 1.4,
  );

  /// 손으로 적은 안내 문구. 손글씨는 글자가 작아 보여서 조금 크게 쓴다.
  static const handNote = TextStyle(
    fontFamily: hand,
    // 손글씨 글꼴에 없는 글자(×, ~ 등)는 고운바탕으로 그린다.
    fontFamilyFallback: [serif],
    fontSize: 23,
    letterSpacing: -0.8,
    color: VintageColors.inkSoft,
    height: 1.3,
  );

  /// 태그·버튼 라벨.
  static const label = TextStyle(
    fontFamily: hand,
    fontFamilyFallback: [serif],
    fontSize: 21,
    letterSpacing: -0.6,
    fontWeight: FontWeight.w700,
    color: VintageColors.ink,
    height: 1.1,
  );
}
