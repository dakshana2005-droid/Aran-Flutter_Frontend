import 'package:flutter/material.dart';

import '../../disaster_info/screens/disaster_updates_screen.dart';
import '../../shelters/screens/find_shelters_screen.dart';
import '../../sos/screens/request_help_screen.dart';
import '../../widgets/rescuelink_background.dart';

// ======================================
// RESCUELINK LK COLOURS
// ======================================

class RescueLinkColors {
  RescueLinkColors._();

  static const darkTeal = Color(0xFF00A0A0);
  static const mainTeal = Color(0xFF00B0B0);
  static const brightTeal = Color(0xFF00C0B0);
  static const lightMint = Color(0xFFB0F0E0);
  static const aquaMint = Color(0xFFA0F0E0);
  static const background = Color(0xFFD0F0F0);
  static const navy = Color(0xFF002A50);
  static const white = Colors.white;
}

// ======================================
// RESCUELINK IMAGE PATHS
// ======================================

class RescueLinkAssets {
  RescueLinkAssets._();

  static const logo = 'assets/images/rescuelink/rescuelink_logo.png';

  static const flood = 'assets/images/rescuelink/rescuelink_flood_banner.png';

  static const relief = 'assets/images/rescuelink/rescuelink_relief_banner.png';

  static const requestHelp =
      'assets/images/rescuelink/RescueLink_request_help_HD_transparent.png';

  static const disasterUpdates =
      'assets/images/rescuelink/RescueLink_disaster_updates_HD_transparent.png';

  static const findShelters =
      'assets/images/rescuelink/RescueLink_find_shelters_HD_transparent.png';

  static const safetyGuide =
      'assets/images/rescuelink/RescueLink_safety_guide_HD_transparent.png';
}

// ======================================
// FEATURE MODEL
// ======================================

class _FeatureInfo {
  final String name;
  final String title;
  final String description;
  final String image;
  final IconData fallbackIcon;

  const _FeatureInfo({
    required this.name,
    required this.title,
    required this.description,
    required this.image,
    required this.fallbackIcon,
  });
}

// ======================================
// RESCUELINK HOME SCREEN
// ======================================

class RescueLinkHomeScreen extends StatelessWidget {
  const RescueLinkHomeScreen({super.key});

  static const List<_FeatureInfo> _features = [
    _FeatureInfo(
      name: 'Request Help',
      title: 'Request\nHelp',
      description: 'Report your need and get support.',
      image: RescueLinkAssets.requestHelp,
      fallbackIcon: Icons.support_rounded,
    ),
    _FeatureInfo(
      name: 'Disaster Updates',
      title: 'Disaster\nUpdates',
      description: 'Latest alerts and official information.',
      image: RescueLinkAssets.disasterUpdates,
      fallbackIcon: Icons.campaign_rounded,
    ),
    _FeatureInfo(
      name: 'Find Shelters',
      title: 'Find\nShelters',
      description: 'Locate shelter details near you.',
      image: RescueLinkAssets.findShelters,
      fallbackIcon: Icons.home_work_rounded,
    ),
    _FeatureInfo(
      name: 'Safety Guide',
      title: 'Safety\nGuide',
      description: 'Learn what to do before, during and after disasters.',
      image: RescueLinkAssets.safetyGuide,
      fallbackIcon: Icons.verified_user_rounded,
    ),
  ];

  // ======================================
  // NOT CONNECTED MESSAGE
  // ======================================

  void _showNotReady(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name screen is not connected yet.'),
        backgroundColor: RescueLinkColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ======================================
  // FEATURE NAVIGATION
  // ======================================

  void _openFeature(BuildContext context, String name) {
    if (name == 'Request Help') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const RequestHelpScreen(),
        ),
      );
    } else if (name == 'Disaster Updates') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const DisasterUpdatesScreen(),
        ),
      );
    } else if (name == 'Find Shelters') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const FindSheltersScreen(),
        ),
      );
    } else {
      _showNotReady(context, name);
    }
  }

  // ======================================
  // RESPONSIVE MAIN PAGE
  // ======================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),

      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pageWidth = constraints.maxWidth > 480
                ? 480.0
                : constraints.maxWidth;

            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: pageWidth,
                height: constraints.maxHeight,
                child: _buildContent(context),
              ),
            );
          },
        ),
      ),

      // Fixed bottom navigation
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  // ======================================
  // RESPONSIVE SCROLLABLE HOME CONTENT
  // ======================================

  Widget _buildContent(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final horizontalPadding = width < 360 ? 10.0 : 14.0;

        final contentWidth = width - horizontalPadding * 2;

        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;

        final singleColumn = width < 340 || textScale > 1.22;

        final heroHeight = (contentWidth * 0.30).clamp(100.0, 125.0);

        // Scroll enabled for all screen sizes.
        // Bottom navigation stays fixed.
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: RescueLinkBackground(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              8,
              horizontalPadding,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header and logo
                _buildHeader(context),

                const SizedBox(height: 10),

                // Page title
                _buildHeading(),

                const SizedBox(height: 12),

                // Flood banner
                _buildFloodBanner(heroHeight),

                const SizedBox(height: 12),

                // Four feature cards
                _buildFeatureGrid(
                  context,
                  singleColumn: singleColumn,
                  textScale: textScale,
                ),

                const SizedBox(height: 12),

                // Full relief image
                _buildReliefBanner(),
              ],
            ),
          ),
        );
      },
    );
  }

  // ======================================
  // CENTER HEADER - 26 PX BOLD TITLE
  // ======================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Row(
        children: [
          const SizedBox(width: 46),

          Expanded(
            child: Opacity(
              opacity: 0.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    RescueLinkAssets.logo,
                    width: 48,
                    height: 48,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,

                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.health_and_safety_rounded,
                        size: 38,
                        color: RescueLinkColors.darkTeal,
                      );
                    },
                  ),

                  const SizedBox(width: 7),

                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,

                      child: Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'RescueLink '),
                            TextSpan(
                              text: 'LK',
                              style: TextStyle(
                                color: RescueLinkColors.brightTeal,
                              ),
                            ),
                          ],
                        ),

                        maxLines: 1,

                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                          color: RescueLinkColors.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(
            width: 46,
            child: IconButton(
              tooltip: 'Profile',

              onPressed: () {
                _showNotReady(context, 'Profile');
              },

              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: RescueLinkColors.navy,
                shape: const CircleBorder(),
              ),

              icon: const Icon(Icons.person_rounded, size: 27),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================
  // MAIN HEADING
  // ======================================

  Widget _buildHeading() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'RescueLink '),
              TextSpan(
                text: 'LK',
                style: TextStyle(color: RescueLinkColors.brightTeal),
              ),
            ],
          ),

          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            height: 1.12,
            color: RescueLinkColors.navy,
          ),
        ),

        SizedBox(height: 4),
      ],
    );
  }

  // ======================================
  // FLOOD BANNER
  // ======================================

  Widget _buildFloodBanner(double height) {
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),

        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              RescueLinkAssets.flood,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,

              errorBuilder: (context, error, stackTrace) {
                debugPrint('Flood banner: $error');

                return const ColoredBox(color: RescueLinkColors.darkTeal);
              },
            ),

            // Gradient over banner image
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,

                  colors: [
                    RescueLinkColors.navy.withValues(alpha: 0.48),
                    Colors.transparent,
                  ],
                ),
              ),
            ),

            const Align(
              alignment: Alignment.centerLeft,

              child: Padding(
                padding: EdgeInsets.only(left: 18),

                child: Text(
                  'Stay Informed,\nStay Safe',

                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.13,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================
  // FOUR EQUAL-SIZE FEATURE CARDS
  // ======================================

  Widget _buildFeatureGrid(
    BuildContext context, {
    required bool singleColumn,
    required double textScale,
  }) {
    final cardHeight = singleColumn
        ? (144.0 * textScale).clamp(144.0, 260.0)
        : 145.0;

    return GridView.builder(
      shrinkWrap: true,

      // Only the main page scrolls.
      physics: const NeverScrollableScrollPhysics(),

      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: singleColumn ? 1 : 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: cardHeight,
      ),

      itemCount: _features.length,

      itemBuilder: (context, index) {
        return _buildFeatureCard(context, _features[index]);
      },
    );
  }

  // ======================================
  // FEATURE CARD
  // ======================================

  Widget _buildFeatureCard(BuildContext context, _FeatureInfo feature) {
    return Material(
      color: RescueLinkColors.white,
      elevation: 1.5,

      shadowColor: RescueLinkColors.navy.withValues(alpha: 0.10),

      borderRadius: BorderRadius.circular(18),

      child: InkWell(
        borderRadius: BorderRadius.circular(18),

        onTap: () {
          _openFeature(context, feature.name);
        },

        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 200;

            final iconSize = compact ? 54.0 : 66.0;

            final titleFont = compact ? 14.5 : 18.0;

            final bodyFont = compact ? 11.8 : 13.5;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 7 : 12,
                vertical: 10,
              ),

              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // HD feature image
                  Container(
                    width: iconSize,
                    height: iconSize,

                    decoration: BoxDecoration(
                      color: RescueLinkColors.aquaMint,

                      borderRadius: BorderRadius.circular(13),
                    ),

                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),

                      child: Transform.scale(
                        scale: 1.10,

                        child: Image.asset(
                          feature.image,
                          width: iconSize,
                          height: iconSize,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,

                          errorBuilder: (context, error, stackTrace) {
                            debugPrint('Image error: ${feature.image}');

                            return Icon(
                              feature.fallbackIcon,
                              color: RescueLinkColors.darkTeal,
                              size: compact ? 33 : 39,
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: compact ? 6 : 10),

                  // Centered title and description
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          feature.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,

                          style: TextStyle(
                            fontSize: titleFont,
                            fontWeight: FontWeight.w900,
                            height: 1.10,
                            letterSpacing: -0.35,
                            color: RescueLinkColors.navy,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          feature.description,
                          softWrap: true,
                          maxLines: 8,
                          overflow: TextOverflow.ellipsis,

                          style: TextStyle(
                            fontSize: bodyFont,
                            fontWeight: FontWeight.w500,
                            height: 1.18,
                            color: RescueLinkColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 2),

                  const Icon(
                    Icons.chevron_right_rounded,
                    color: RescueLinkColors.darkTeal,
                    size: 17,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ======================================
  // RELIEF BANNER - FULL IMAGE
  // ======================================

  Widget _buildReliefBanner() {
    // No fixed height.
    // The image keeps its original aspect ratio.
    // BoxFit.contain prevents image cropping.

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),

      child: Image.asset(
        RescueLinkAssets.relief,
        width: double.infinity,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,

        errorBuilder: (context, error, stackTrace) {
          debugPrint('Relief banner image error: $error');

          return const SizedBox(
            height: 140,
            child: Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                color: RescueLinkColors.darkTeal,
                size: 40,
              ),
            ),
          );
        },
      ),
    );
  }

  // ======================================
  // FIXED BOTTOM NAVIGATION
  // ======================================

  Widget _buildBottomNavigation(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;

    final navHeight = (64.0 * textScale).clamp(64.0, 104.0).toDouble();

    return SafeArea(
      top: false,

      child: Center(
        heightFactor: 1,

        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),

          child: Container(
            height: navHeight,

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),

              boxShadow: [
                BoxShadow(
                  color: RescueLinkColors.navy.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),

            child: Row(
              children: [
                _navItem(
                  icon: Icons.home_outlined,
                  label: 'Home',
                  selected: true,
                  onTap: () {},
                ),

                _navItem(
                  icon: Icons.article_outlined,
                  label: 'My Requests',
                  selected: false,

                  onTap: () {
                    _showNotReady(context, 'My Requests');
                  },
                ),

                _navItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  selected: false,

                  onTap: () {
                    _showNotReady(context, 'Profile');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ======================================
  // BOTTOM NAVIGATION ITEM
  // ======================================

  Widget _navItem({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 25,

              color: selected
                  ? RescueLinkColors.mainTeal
                  : RescueLinkColors.navy,
            ),

            const SizedBox(height: 2),

            Text(
              label,

              style: TextStyle(
                fontSize: 12,

                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,

                color: selected
                    ? RescueLinkColors.mainTeal
                    : RescueLinkColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
