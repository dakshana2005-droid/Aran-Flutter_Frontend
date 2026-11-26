import 'package:flutter/material.dart';

/// Central application-level constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'Aran';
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
