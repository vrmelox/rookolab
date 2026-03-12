import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: GoogleFonts.inter().fontFamily,
    colorScheme: const ColorScheme.light(
      primary: AppColors.blue,
      secondary: AppColors.green,
      tertiary: AppColors.orange,
      surface: AppColors.surfaceLight,
      onSurface: AppColors.textLight,
    ),
    scaffoldBackgroundColor: AppColors.surfaceLight,
    dividerColor: AppColors.borderLight,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surfaceLight,
      foregroundColor: AppColors.textLight,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppTypography.appBarTitle.copyWith(
        color: AppColors.textLight,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceLight,
      selectedItemColor: AppColors.blue,
      unselectedItemColor: AppColors.textMuted,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    textTheme: AppTypography.textTheme(Brightness.light),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: GoogleFonts.inter().fontFamily,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.blue,
      secondary: AppColors.green,
      tertiary: AppColors.orange,
      surface: AppColors.surfaceDark,
      onSurface: AppColors.textDark,
    ),
    scaffoldBackgroundColor: AppColors.surfaceDark,
    dividerColor: AppColors.borderDark,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surfaceDark,
      foregroundColor: AppColors.textDark,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppTypography.appBarTitle.copyWith(
        color: AppColors.textDark,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceDark,
      selectedItemColor: AppColors.blue,
      unselectedItemColor: Color(0xFF555555),
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    textTheme: AppTypography.textTheme(Brightness.dark),
  );
}
