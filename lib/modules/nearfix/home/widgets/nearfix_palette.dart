import 'package:flutter/material.dart';

/// Established NearFix brand color palette matched to Image 2 design
class NearFixPalette {
  NearFixPalette._();

  /// Vivid orange for primary accents: logo accent, metric values, icons,
  /// chevrons, "View All", and selected Home icon & label.
  static const Color orange = Color(0xFFFE5800);

  /// Saturated vivid orange alias
  static const Color vividOrange = Color(0xFFFE5800);

  /// Deep orange for badge borders and emphasized text
  static const Color deepOrange = Color(0xFFE64E00);

  /// Warm gold strictly for wave layers and decorative highlights
  static const Color gold = Color(0xFFFEBA35);

  /// Lighter gold wave highlight
  static const Color lightGold = Color(0xFFFDD47E);

  /// Deep navy text and primary headings
  static const Color navy = Color(0xFF0F1531);

  /// Slate-grey supporting text ("Manage your jobs...", "Plumbing • Electrical...", etc.)
  static const Color slate = Color(0xFF64748B);

  /// Supporting text alias
  static const Color navyMuted = Color(0xFF64748B);

  /// Warm ivory scaffold background
  static const Color ivory = Color(0xFFFAF7F2);

  /// Off-white / warm ivory page alias
  static const Color offWhite = Color(0xFFFAF7F2);

  /// White surface for cards
  static const Color white = Color(0xFFFFFFFF);

  /// Peach-cream for icon tiles, badge chips, and selected Home pill
  static const Color cream = Color(0xFFFDF0E5);

  /// Peach-cream alias
  static const Color peachCream = Color(0xFFFDF0E5);

  /// Selected Home pill background
  static const Color selectedPillBg = Color(0xFFFDE8D4);

  /// Verified green indicator
  static const Color verifiedGreen = Color(0xFF0C9736);

  /// Soft warm card shadow
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0C161B35),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  /// Subtle header card shadow
  static const List<BoxShadow> profileCardShadow = [
    BoxShadow(
      color: Color(0x0E161B35),
      blurRadius: 18,
      offset: Offset(0, 5),
    ),
  ];

  /// Card corner gradient decoration
  static const LinearGradient cardCornerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [vividOrange, gold],
  );

  /// Header subtle ambient gradient
  static const LinearGradient ambientGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x1FFEBA35),
      Color(0x00FAF7F2),
    ],
  );
}

