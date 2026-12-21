import 'package:flutter/material.dart';

abstract final class AirColors {
  static const navy = Color(0xFF142B4A);
  static const blue = Color(0xFF2563EB);
  static const cyan = Color(0xFF22C5D9);
  static const sky = Color(0xFFEAF3FF);
  static const cloud = Color(0xFFF7F9FC);
  static const graphite = Color(0xFF344256);
  static const success = Color(0xFF16A36A);
  static const border = Color(0xFFE1E7EF);
  static const muted = Color(0xFF667085);
  static const error = Color(0xFFB42318);
}

ThemeData buildTheme() {
  final textTheme = ThemeData.light().textTheme.apply(fontFamily: 'Inter');
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    brightness: Brightness.light,
    scaffoldBackgroundColor: AirColors.cloud,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AirColors.blue,
      brightness: Brightness.light,
      primary: AirColors.blue,
      secondary: AirColors.cyan,
      surface: Colors.white,
      error: AirColors.error,
    ),
    textTheme: textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: AirColors.navy,
        letterSpacing: -1.8,
      ),
      headlineLarge: textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: AirColors.navy,
        letterSpacing: -0.8,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: AirColors.navy,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: AirColors.navy,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: AirColors.navy,
      ),
      bodyLarge: textTheme.bodyLarge?.copyWith(
        color: AirColors.graphite,
        height: 1.55,
      ),
      bodyMedium: textTheme.bodyMedium?.copyWith(
        color: AirColors.muted,
        height: 1.55,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AirColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AirColors.border),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: AirColors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AirColors.navy,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        side: const BorderSide(color: AirColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AirColors.border),
      ),
    ),
    dividerColor: AirColors.border,
  );
}
