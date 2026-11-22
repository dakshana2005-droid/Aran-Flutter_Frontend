import 'package:flutter/material.dart';

/// App theme defining the visual language and NearFix brand tokens.
class AppTheme {
  AppTheme._();

  // Brand Colors
  static const Color primaryOrange = Color(0xFFFE5800);
  static const Color deepOrange = Color(0xFFE64E00);
  static const Color darkNavy = Color(0xFF0F172A);
  static const Color slateMuted = Color(0xFF64748B);
  static const Color lightGrey = Color(0xFF94A3B8);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color scaffoldBg = Color(0xFFF8F9FA);
  static const Color borderGrey = Color(0xFFE2E8F0);

  // Gradient for Hero Banner
  static const LinearGradient heroBannerGradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [Color(0xFFFE6B00), Color(0xFFFFA000), Color(0xFFFFB72B)],
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryOrange,
        primary: primaryOrange,
        surface: surfaceWhite,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: darkNavy),
        titleTextStyle: TextStyle(
          color: darkNavy,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
