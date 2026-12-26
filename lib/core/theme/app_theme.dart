import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get darkTheme => _buildTheme(isLight: false);
  static ThemeData get lightTheme => _buildTheme(isLight: true);

  static ThemeData _buildTheme({required bool isLight}) {
    final bg = isLight ? const Color(0xFFF3EFE7) : const Color(0xFF0B0E14);
    final surface = isLight ? const Color(0xFFFAF7F1) : const Color(0xFF10131C);
    final primary = isLight ? const Color(0xFF0E7490) : const Color(0xFF00F2FE);
    final secondary = isLight ? const Color(0xFF0B875B) : const Color(0xFF10B981);
    final error = isLight ? const Color(0xFF9F1D36) : const Color(0xFFA81D37);
    final textPrimary =
        isLight ? const Color(0xFF171614) : const Color(0xFFF1F5FD);
    final textSecondary =
        isLight ? const Color(0xFF59544C) : const Color(0xFF8E9BB5);
    final textMuted =
        isLight ? const Color(0xFF857D70) : const Color(0xFF5B667D);

    return ThemeData(
      brightness: isLight ? Brightness.light : Brightness.dark,
      scaffoldBackgroundColor: bg,
      primaryColor: primary,
      fontFamily: 'PlusJakartaSans',
      colorScheme: isLight
          ? ColorScheme.light(
              primary: primary,
              secondary: secondary,
              surface: surface,
              error: error,
              onSurface: textPrimary,
            )
          : ColorScheme.dark(
              primary: primary,
              secondary: secondary,
              surface: surface,
              error: error,
              onSurface: textPrimary,
            ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          color: textPrimary,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: textPrimary,
        ),
        headlineLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: textSecondary,
        ),
        bodySmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textMuted,
        ),
      ),
    );
  }
}
