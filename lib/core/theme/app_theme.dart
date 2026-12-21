import 'package:flutter/material.dart';

class AppColors {
  static const Color navy = Color(0xFF0B1530);
  static const Color card = Color(0xFF14234A);
  static const Color border = Color(0xFF2A3F78);
  static const Color gold = Color(0xFFF5C542);
  static const Color blue = Color(0xFF3E8BFF);
  static const Color cream = Color(0xFFFAF3E0);
  static const Color muted = Color(0xFFA9B4D0);
}

class AppTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.navy,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.gold,
        onPrimary: AppColors.navy,
        secondary: AppColors.blue,
        surface: AppColors.card,
        onSurface: AppColors.cream,
      ),
      textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: AppColors.cream,
            displayColor: AppColors.cream,
          ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.card,
        contentTextStyle: const TextStyle(color: AppColors.cream),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
