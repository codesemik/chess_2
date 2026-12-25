import 'package:flutter/material.dart';

/// Chess 2 — Özgün "İmparatorluk Yeşimi & Şampanya Altını" (Imperial Jade & Gold)
/// olgun, prestijli turnuva satrancı renk sistemi.
class AppColors {
  static const Color bg = Color(0xFF0E3436);
  static const Color bgDark = Color(0xFF082022);
  static const Color topBar = Color(0xFF071719);
  static const Color surface = Color(0xFF123C3F);
  static const Color surfaceHigh = Color(0xFF184C50);
  static const Color surfaceGlass = Color(0xFF1E5C60);
  static const Color border = Color(0xFF337A7B);

  static const Color gold = Color(0xFFE5B552);
  static const Color goldDark = Color(0xFFB58024);
  static const Color goldSoft = Color(0xFFF6DCA0);
  static const Color royalBlue = Color(0xFF2AA198);
  static const Color skyBlue = Color(0xFF4FD1C5);
  static const Color arcane = Color(0xFF9F7AEA);
  static const Color cyan = Color(0xFF38BDF8);
  static const Color emerald = Color(0xFF34D399);
  static const Color crimson = Color(0xFFE05263);
  static const Color ember = Color(0xFFEA7B3B);

  static const Color textPrimary = Color(0xFFF5F7F6);
  static const Color textSecondary = Color(0xFFB6D4D2);
  static const Color textMuted = Color(0xFF7CA6A4);
}

class AppTheme {
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.gold,
        onPrimary: Color(0xFF1A1205),
        secondary: AppColors.skyBlue,
        onSecondary: Color(0xFF071719),
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.crimson,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.topBar,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border, width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border, width: 1.4),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.border.withValues(alpha: 0.45),
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.topBar,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.gold, width: 1.2),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
