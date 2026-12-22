import 'package:flutter/material.dart';

import 'vintage_colors.dart';
import 'vintage_text.dart';

abstract final class VintageSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 40.0;
}

abstract final class VintageRadius {
  /// 너무 둥글지 않은 모서리(6~10px).
  static const small = 6.0;
  static const medium = 8.0;
  static const large = 10.0;
}

abstract final class VintageShadow {
  static const soft = [
    BoxShadow(
      color: VintageColors.shadow,
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
  ];
}

/// 머티리얼 기본 보라색·물결·둥근 버튼을 모두 덮어쓴 빈티지 테마.
ThemeData buildVintageTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: VintageColors.dustyRose)
      .copyWith(
        primary: VintageColors.ink,
        onPrimary: VintageColors.linen,
        secondary: VintageColors.dustyRose,
        onSecondary: VintageColors.ink,
        surface: VintageColors.linen,
        onSurface: VintageColors.ink,
        surfaceTint: Colors.transparent,
        error: VintageColors.rust,
        onError: VintageColors.linen,
        outline: VintageColors.inkFaint,
      );

  OutlineInputBorder border(Color color, [double width = 1.4]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(VintageRadius.small),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: VintageText.serif,
    scaffoldBackgroundColor: VintageColors.linen,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme:
        const TextTheme(
          headlineLarge: VintageText.title,
          headlineSmall: VintageText.heading,
          titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          bodyLarge: VintageText.body,
          bodyMedium: TextStyle(fontSize: 14.5, height: 1.4),
          labelLarge: VintageText.label,
        ).apply(
          fontFamily: VintageText.serif,
          bodyColor: VintageColors.ink,
          displayColor: VintageColors.ink,
        ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: VintageColors.ink,
      selectionColor: Color(0x55C98B86),
      selectionHandleColor: VintageColors.dustyRose,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: VintageColors.inkSoft,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: VintageText.label,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VintageRadius.small),
        ),
      ),
    ),
    // 부직포 버튼(FeltButton)을 못 쓰는 곳의 기본 버튼도 바랜 천 색·각진 모서리로.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: VintageColors.dustyRose,
        foregroundColor: VintageColors.ink,
        disabledBackgroundColor: VintageColors.kraft,
        disabledForegroundColor: VintageColors.inkFaint,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: VintageText.label,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VintageRadius.medium),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: VintageColors.ink,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: VintageText.label,
        side: const BorderSide(color: VintageColors.kraftDeep, width: 1.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VintageRadius.medium),
        ),
      ),
    ),
    iconTheme: const IconThemeData(color: VintageColors.inkSoft),
    dividerTheme: const DividerThemeData(color: VintageColors.kraftDeep),
    sliderTheme: const SliderThemeData(
      activeTrackColor: VintageColors.dustyRose,
      inactiveTrackColor: VintageColors.kraft,
      thumbColor: VintageColors.ink,
      overlayColor: Color(0x22C98B86),
      valueIndicatorColor: VintageColors.ink,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? VintageColors.linenLight
            : VintageColors.inkFaint,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? VintageColors.sage
            : VintageColors.kraft,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(VintageColors.kraftDeep),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: VintageColors.dustyRose,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: VintageColors.linen,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(VintageRadius.large),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: VintageColors.ink,
      contentTextStyle: VintageText.body.copyWith(color: VintageColors.linen),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VintageRadius.medium),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: VintageColors.linen,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VintageRadius.large),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VintageColors.linenLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      errorMaxLines: 2,
      hintStyle: VintageText.body.copyWith(color: VintageColors.inkFaint),
      errorStyle: VintageText.bodySmall.copyWith(color: VintageColors.rust),
      suffixStyle: VintageText.body.copyWith(color: VintageColors.inkSoft),
      enabledBorder: border(VintageColors.kraftDeep),
      focusedBorder: border(VintageColors.ink, 1.8),
      errorBorder: border(VintageColors.rust),
      focusedErrorBorder: border(VintageColors.rust, 1.8),
    ),
  );
}
