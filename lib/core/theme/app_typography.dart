import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  static TextStyle get body => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.6,
      );

  static TextStyle get bodySmall => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
      );

  static TextStyle get label => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get labelSmall => GoogleFonts.inter(
        fontSize: 9,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      );

  static TextStyle get h1 => GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get h2 => GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get h3 => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get appBarTitle => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      );

  /// Police monospace pour le code — JetBrains Mono
  static TextStyle get code => GoogleFonts.jetBrainsMono(
        fontSize: 12.5,
        height: 1.7,
        fontWeight: FontWeight.w400,
      );

  static TextTheme textTheme(Brightness brightness) {
    final color = brightness == Brightness.light
        ? AppColors.textLight
        : AppColors.textDark;
    return GoogleFonts.interTextTheme(
      TextTheme(
        bodyMedium: body.copyWith(color: color),
        bodySmall:  bodySmall.copyWith(color: color),
        labelMedium: label.copyWith(color: color),
      ),
    );
  }
}
