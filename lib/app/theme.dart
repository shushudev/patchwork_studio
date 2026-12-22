import 'package:flutter/material.dart';

/// 그리기 화면들이 쓰는 색. 이름은 예전 그대로 두고 값은 리넨·고동·바랜 천 색으로 맞췄다
/// (`VintageColors`와 같은 팔레트).
abstract final class AppColors {
  static const paper = Color(0xFFF3EBDD); // 리넨
  static const paperGrain = Color(0xFFE2D3B8); // 크라프트
  static const card = Color(0xFFF8F2E7);
  static const pencil = Color(0xFF3B2F2A); // 고동
  static const pencilLight = Color(0xFF6B5A4E);
  static const line = Color(0xFFD5C5A6);
  static const error = Color(0xFFB4633F); // 러스트

  // 조각을 칠하는 바랜 천 색: 더스티 로즈, 러스트, 머스터드, 세이지, 바랜 데님, 모브.
  static const pink = Color(0xFFE0C0B6);
  static const peach = Color(0xFFDBB7A1);
  static const butter = Color(0xFFE5CD9B);
  static const mint = Color(0xFFCBCDB7);
  static const sky = Color(0xFFB7BEC2);
  static const lavender = Color(0xFFD2C2C3);
}
