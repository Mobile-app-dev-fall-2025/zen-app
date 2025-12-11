import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF050816);
  static const surfaceDark = Color(0xFF111827);
  static const cardDark = Color(0xFF111827);

  static const headerGradientStart = Color(0xFF6366F1);
  static const headerGradientEnd = Color(0xFF8B5CF6);

  static const accentBlue = Color(0xFF4F46E5);
  static const accentYellow = Color(0xFFFCD34D);

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFFCBD5F5);

  static const divider = Color(0xFF374151);
}

class MentalZenTheme {
  static ThemeData get dark {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accentBlue,
        secondary: AppColors.accentYellow,
        surface: AppColors.surfaceDark,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFF020617),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: Color(0xFF1F2937)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: Color(0xFF1F2937)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: AppColors.accentBlue),
        ),
        labelStyle: TextStyle(color: Colors.white70),
      ),
    );
  }
}
