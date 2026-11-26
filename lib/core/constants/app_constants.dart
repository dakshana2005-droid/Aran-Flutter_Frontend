import 'package:flutter/material.dart';

/// Centralized application constants and design system tokens for ARAN.
class AppColors {
  AppColors._();

  // Core brand palette
  static const Color primaryBlue = Color(0xFF397DBD);
  static const Color actionBlue = Color(0xFF28669E);
  static const Color orange = Color(0xFFFF9702);
  static const Color gold = Color(0xFFFFBC04);
  static const Color darkNavy = Color(0xFF173B60);

  // Background and surface
  static const Color background = Color(0xFFF5F8FD);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF3F9);

  // Typography & content
  static const Color primaryText = Color(0xFF173B60);
  static const Color secondaryText = Color(0xFF526579);
  static const Color disabledText = Color(0xFF94A3B8);

  // Borders & Dividers
  static const Color border = Color(0xFFD4DFEB);
  static const Color borderFocused = Color(0xFF397DBD);

  // Feedback & Status
  static const Color success = Color(0xFF15803D);
  static const Color error = Color(0xFFB42318);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF2563EB);

  // Accents and Shadows
  static const Color shadow = Color(0x14173B60);
  static const Color overlay = Color(0x66000000);

  // Gradients
  static const LinearGradient orangeGoldGradient = LinearGradient(
    colors: [orange, gold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [darkNavy, actionBlue],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [actionBlue, primaryBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Spacing and layout dimension tokens.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 40.0;
  static const double xxxl = 48.0;

  // Maximum content width for mobile-viewport containment on desktop/web
  static const double maxContentWidth = 480.0;
}

/// Border radius tokens.
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double card = 20.0;
  static const double pill = 999.0;

  static const BorderRadius radiusSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius radiusMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius radiusLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius radiusCard = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius radiusPill = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// Asset paths used across the application.
class AppAssets {
  AppAssets._();

  static const String logo = 'assets/images/aran_logo.png';
  static const String aranEmblem = 'assets/images/aran_emblem_reference.png';
  static const String aranWordmark = 'assets/images/aran_wordmark_reference.png';
  static const String aranTamilWordmark =
      'assets/images/aran_tamil_wordmark.png';
  static const String aranBrandLockup =
      'assets/images/aran_brand_lockup_reference.png';
  static const String welcomeHero = 'assets/images/welcome_hero.png';
  static const String welcomeTopLeft = 'assets/images/welcome_top_left.png';
  static const String welcomeBottomLeft =
      'assets/images/welcome_bottom_left.png';
  static const String welcomeRightAccent =
      'assets/images/welcome_right_accent.png';
  static const String loginBackground = 'assets/images/login_background.png';
  static const String loginGoogleIcon = 'assets/images/login_google_icon.png';
  static const String loginAppleIcon = 'assets/images/login_apple_icon.png';
  static const String loginTopRight = 'assets/images/login_top_right.png';
  static const String loginBottomLeft = 'assets/images/login_bottom_left.png';
  static const String loginBottomRightGear =
      'assets/images/login_bottom_right_gear.png';
  static const String sriLankaFlag = 'assets/images/sri_lanka_flag.png';
}
