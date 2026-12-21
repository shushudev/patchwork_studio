import 'package:flutter/material.dart';

abstract final class AppColors {
  static const paper = Color(0xFFFBF5E6);
  static const paperGrain = Color(0xFFEDE2CB);
  static const card = Color(0xFFFFFCF5);
  static const pencil = Color(0xFF5B5048);
  static const pencilLight = Color(0xFF7D7064);
  static const line = Color(0xFFD9CBB3);
  static const error = Color(0xFFB4533F);

  static const pink = Color(0xFFF6CFCB);
  static const peach = Color(0xFFF9DDBB);
  static const butter = Color(0xFFF7EBB0);
  static const mint = Color(0xFFCDE6D3);
  static const sky = Color(0xFFCBE0EE);
  static const lavender = Color(0xFFDDD3EC);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.pink).copyWith(
    primary: AppColors.pencil,
    onPrimary: AppColors.card,
    surface: AppColors.paper,
    onSurface: AppColors.pencil,
    error: AppColors.error,
  );

  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
      titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 17, height: 1.5),
      bodyMedium: TextStyle(fontSize: 15, height: 1.4),
    ).apply(bodyColor: AppColors.pencil, displayColor: AppColors.pencil),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.pink,
        foregroundColor: AppColors.pencil,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 26),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.pencilLight,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      errorMaxLines: 2,
      hintStyle: const TextStyle(color: AppColors.pencilLight),
      enabledBorder: border(AppColors.line),
      focusedBorder: border(AppColors.pencil, 2),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 2),
    ),
  );
}
