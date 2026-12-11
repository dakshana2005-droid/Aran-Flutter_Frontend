import 'package:flutter/material.dart';

/// Central application-level constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'Aran';
}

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

  // RescueLink compatibility palette
  static const Color primary = Color(0xFF016C7E);
  static const Color navy = Color(0xFF002A50);
  static const Color turquoise = Color(0xFF12A8B5);
  static const Color lightAqua = Color(0xFFB0E0E8);
  static const Color white = Color(0xFFFFFFFF);
  static const Color emergency = Color(0xFFFF7043);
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

  static const String logo = 'assets/images/aran_login/aran_logo.png';

  static const String aranEmblem =
      'assets/images/aran_login/aran_emblem_reference.png';

  static const String aranWordmark =
      'assets/images/aran_login/aran_wordmark_reference.png';

  static const String aranTamilWordmark =
      'assets/images/aran_login/aran_tamil_wordmark.png';
  static const String aranBrandLockup =
      'assets/images/aran_login/aran_brand_lockup_reference.png';
  static const String welcomeHero = 'assets/images/aran_login/welcome_hero.png';
  static const String welcomeTopLeft =
      'assets/images/aran_login/welcome_top_left.png';
  static const String welcomeBottomLeft =
      'assets/images/aran_login/welcome_bottom_left.png';
  static const String welcomeRightAccent =
      'assets/images/aran_login/welcome_right_accent.png';
  static const String loginBackground =
      'assets/images/aran_login/login_background.png';
  static const String loginGoogleIcon =
      'assets/icons/aran_login/login_google_icon.png';
  static const String loginAppleIcon =
      'assets/icons/aran_login/login_apple_icon.png';
  static const String loginFacebookIcon =
      'assets/icons/aran_login/login_facebook_icon.png';
  static const String loginTopRight =
      'assets/images/aran_login/login_top_right.png';
  static const String loginBottomLeft =
      'assets/images/aran_login/login_bottom_left.png';
  static const String loginBottomRightGear =
      'assets/images/aran_login/login_bottom_right_gear.png';
  static const String otpResendIcon =
      'assets/icons/aran_login/otp_resend_icon.png';
  static const String sriLankaFlag =
      'assets/icons/aran_login/sri_lanka_flag.png';
  static const String rescuelinkHomeLogo =
      'assets/images/aran_login/rescuelink_lk_home_logo.png';
  static const String nearfixHomeLogo =
      'assets/images/aran_login/nearfix_home_logo.png';
}

/// RescueLink LK design system colour constants.
///
/// Follows the official RescueLink LK reference palette:
/// - Navy: #071B4D
/// - Teal: #009F9F
/// - Dark Teal: #007D83
/// - Background: #F8FCFF
/// - Surface: #FFFFFF
/// - Mint: #D2F1E9
class RescueLinkColors {
  RescueLinkColors._();

  // Primary brand palette
  static const Color navy = Color(0xFF071B4D);
  static const Color teal = Color(0xFF009F9F);
  static const Color darkTeal = Color(0xFF007D83);
  static const Color background = Color(0xFFF8FCFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color mint = Color(0xFFD2F1E9);

  // Supporting UI tints and neutrals
  static const Color border = Color(0xFFD4E5E9);
  static const Color lightMint = Color(0xFFE2F9F8);
  static const Color divider = Color(0xFFE0E8F0);
  static const Color greyText = Color(0xFF4C596F);
  static const Color warningText = Color(0xFF805400);
}

/// RescueLink LK image asset paths.
///
/// Refers directly to existing files in `assets/images/rescuelink/`.
class RescueLinkAssets {
  RescueLinkAssets._();

  static const String logo = 'assets/images/rescuelink/rescuelink_logo.png';
  static const String flood =
      'assets/images/rescuelink/rescuelink_flood_banner.png';
  static const String floodBanner = flood;

  static const String relief =
      'assets/images/rescuelink/rescuelink_relief_banner.png';
  static const String reliefBanner = relief;

  static const String requestHelp =
      'assets/images/rescuelink/RescueLink_request_help_HD_transparent.png';
  static const String disasterUpdates =
      'assets/images/rescuelink/RescueLink_disaster_updates_HD_transparent.png';
  static const String disasterUpdatesBannerArt =
      'assets/images/rescuelink/disaster_updates_banner_art.png';
  static const String findShelters =
      'assets/images/rescuelink/RescueLink_find_shelters_HD_transparent.png';
  static const String safetyGuide =
      'assets/images/rescuelink/RescueLink_safety_guide_HD_transparent.png';

  // Disaster Safety Guide Banner Photographs
  static const String floodSafetyPhoto =
      'assets/images/rescuelink/flood_safety_photo.png';
  static const String cycloneSafetyPhoto =
      'assets/images/rescuelink/cyclone_safety_photo.png';
  static const String earthquakeSafetyPhoto =
      'assets/images/rescuelink/earthquake_safety_photo.png';
  static const String fireSafetyPhoto =
      'assets/images/rescuelink/fire_safety_photo.png';
  static const String landslideSafetyPhoto =
      'assets/images/rescuelink/landslide_safety_photo.png';

  // Government Organization Logos for Disaster Updates
  static const String dmcLogo = 'assets/images/rescuelink/dmc_logo.jpg';
  static const String meteorologyLogo =
      'assets/images/rescuelink/meteorology_logo.jpg';
  static const String irrigationLogo =
      'assets/images/rescuelink/irrigation_logo.jpg';

  // Find Shelters Original Illustrations
  static const String findSheltersLocationPin =
      'assets/images/rescuelink/find_shelters_location_pin.png';
  static const String findSheltersMedicalTent =
      'assets/images/rescuelink/find_shelters_medical_tent.png';

  // Active Safe Zones Shelter Photo Assets (when approved photos are provided)
  static const String shelterVadamarachchiCollege =
      'assets/images/rescuelink/shelter_vadamarachchi_college.jpg';
  static const String shelterVaddukoddaiCollege =
      'assets/images/rescuelink/shelter_vaddukoddai_college.jpg';
  static const String shelterStAntonysChurch =
      'assets/images/rescuelink/shelter_st_antonys_church.jpg';
}
