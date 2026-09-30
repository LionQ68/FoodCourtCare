import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  static const Color primaryColor = Color(0xFFF58B1F);
  static const Color backgroundColor = Color(0xFFF8F6F3);
  static const Color textDarkGray = Color(0xFF2C2C2C);
  static const Color textMediumGray = Color(0xFF6E6E6E);
  static const Color textLightGray = Color(0xFFB0B0B0);
  static const Color cardColor = Colors.white;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        surface: cardColor,
        onSurface: textDarkGray,
      ),
      scaffoldBackgroundColor: backgroundColor,
      textTheme: GoogleFonts.kanitTextTheme(
        ThemeData.light().textTheme.copyWith(
          titleLarge: const TextStyle(
            color: textDarkGray,
            fontWeight: FontWeight.bold,
          ),
          titleMedium: const TextStyle(
            color: textDarkGray,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: const TextStyle(color: textDarkGray),
          bodyMedium: const TextStyle(color: textMediumGray),
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 15,
      offset: const Offset(0, 5),
    ),
  ];
}
