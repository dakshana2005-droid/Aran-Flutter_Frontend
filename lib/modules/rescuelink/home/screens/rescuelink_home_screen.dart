import 'package:flutter/material.dart';

import '../../disaster_info/screens/disaster_updates_screen.dart';
import '../../disaster_info/screens/safety_guide_screen.dart';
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

class RescueLinkHomeScreen extends StatefulWidget {
  final int initialIndex;

  const RescueLinkHomeScreen({super.key, this.initialIndex = 0});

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

  @override
  State<RescueLinkHomeScreen> createState() => _RescueLinkHomeScreenState();
}

class _RescueLinkHomeScreenState extends State<RescueLinkHomeScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  // ======================================
  // NOT CONNECTED MESSAGE
  // ======================================

  void _showNotReady(BuildContext context, String name) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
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
    } else if (name == 'Safety Guide') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const SafetyGuideScreen(),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _buildCurrentTab(context),
          ),
        ),
      ),

      // Fixed bottom navigation restricted to the 3 main destinations
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _buildCurrentTab(BuildContext context) {
    if (_currentIndex == 1) {
      return _buildMyRequestsContent(context);
    } else if (_currentIndex == 2) {
      return _buildProfileContent(context);
    }
    return _buildContent(context);
  }

  // ======================================
  // RESPONSIVE SCROLLABLE HOME CONTENT
  // ======================================

  Widget _buildContent(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final horizontalPadding = width < 360 ? 12.0 : 16.0;
        final contentWidth = width - horizontalPadding * 2;
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final singleColumn = width < 330 || textScale > 1.25;
        final heroHeight = (contentWidth * 0.32).clamp(105.0, 138.0);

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
                _buildHeading(width),

                const SizedBox(height: 10),

                // Flood banner
                _buildFloodBanner(heroHeight, width),

                const SizedBox(height: 14),

                // Four feature cards
                _buildFeatureGrid(
                  context,
                  singleColumn: singleColumn,
                  textScale: textScale,
                ),

                const SizedBox(height: 14),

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
  // MY REQUESTS DESTINATION CONTENT
  // ======================================

  Widget _buildMyRequestsContent(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final horizontalPadding = width < 360 ? 12.0 : 16.0;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Text(
                  'My Requests',
                  style: TextStyle(
                    fontSize: width < 360 ? 22.0 : 25.0,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Track and review your emergency help requests.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF334A64),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildStatusChip('All', isSelected: true),
                    const SizedBox(width: 8),
                    _buildStatusChip('Active (0)', isSelected: false),
                    const SizedBox(width: 8),
                    _buildStatusChip('Demo / Offline (0)', isSelected: false),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: RescueLinkColors.navy.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: RescueLinkColors.aquaMint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: RescueLinkColors.darkTeal,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No Active SOS Requests',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: RescueLinkColors.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Emergency requests you prepare will be saved locally. Show your demonstration QR code to rescue responders for offline verification.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF66758D),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => _openFeature(context, 'Request Help'),
                      style: FilledButton.styleFrom(
                        backgroundColor: RescueLinkColors.darkTeal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text(
                        'New Help Request',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ======================================
  // PROFILE DESTINATION CONTENT
  // ======================================

  Widget _buildProfileContent(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final horizontalPadding = width < 360 ? 12.0 : 16.0;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: width < 360 ? 22.0 : 25.0,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Emergency contact details and app preferences.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF334A64),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: RescueLinkColors.navy.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: RescueLinkColors.aquaMint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: RescueLinkColors.darkTeal,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RescueLink User',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Offline Mode Active · Sri Lanka',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF66758D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildProfileOption(
                icon: Icons.contact_phone_outlined,
                title: 'Emergency Contacts',
                subtitle: '119, 110, 117 Hotline shortcuts',
                onTap: () => _openFeature(context, 'Disaster Updates'),
              ),
              const SizedBox(height: 10),
              _buildProfileOption(
                icon: Icons.language_outlined,
                title: 'App Language',
                subtitle: 'English (Sinhala & Tamil coming soon)',
                onTap: () => _showNotReady(context, 'Language Settings'),
              ),
              const SizedBox(height: 10),
              _buildProfileOption(
                icon: Icons.shield_outlined,
                title: 'Privacy & Demo Disclaimer',
                subtitle: 'Emergency data stored locally',
                onTap: () => _showNotReady(context, 'Privacy Details'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String label, {required bool isSelected}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? RescueLinkColors.darkTeal : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? RescueLinkColors.darkTeal : const Color(0xFFCBD5E1),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? Colors.white : RescueLinkColors.navy,
        ),
      ),
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: RescueLinkColors.aquaMint.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: RescueLinkColors.darkTeal, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: RescueLinkColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF66758D),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF94A3B8),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================
  // CENTER HEADER - BALANCED BRANDING & PROFILE
  // ======================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Centered RescueLink LK branding
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                RescueLinkAssets.logo,
                width: 38,
                height: 38,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.health_and_safety_rounded,
                    size: 34,
                    color: RescueLinkColors.darkTeal,
                  );
                },
              ),
              const SizedBox(width: 8),
              const Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'RescueLink '),
                    TextSpan(
                      text: 'LK',
                      style: TextStyle(color: RescueLinkColors.brightTeal),
                    ),
                  ],
                ),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: RescueLinkColors.navy,
                ),
              ),
            ],
          ),

          // Profile icon button aligned to the right
          Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 0,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  setState(() {
                    _currentIndex = 2;
                  });
                  _showNotReady(context, 'Profile');
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE2E9F0)),
                    boxShadow: [
                      BoxShadow(
                        color: RescueLinkColors.navy.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 22,
                    color: RescueLinkColors.navy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================
  // MAIN HEADING
  // ======================================

  Widget _buildHeading(double screenWidth) {
    final headingSize = screenWidth < 360 ? 22.0 : 25.0;

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: Text.rich(
        const TextSpan(
          children: [
            TextSpan(text: 'RescueLink '),
            TextSpan(
              text: 'LK',
              style: TextStyle(color: RescueLinkColors.brightTeal),
            ),
          ],
        ),
        style: TextStyle(
          fontSize: headingSize,
          fontWeight: FontWeight.w800,
          height: 1.15,
          color: RescueLinkColors.navy,
        ),
      ),
    );
  }

  // ======================================
  // FLOOD BANNER
  // ======================================

  Widget _buildFloodBanner(double height, double screenWidth) {
    final bannerFontSize = screenWidth < 360
        ? 19.0
        : (screenWidth < 400 ? 21.0 : 23.0);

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
              alignment: Alignment.center,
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
                    RescueLinkColors.navy.withValues(alpha: 0.52),
                    Colors.transparent,
                  ],
                ),
              ),
            ),

            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth < 360 ? 14 : 18,
                ),
                child: Text(
                  'Stay Informed,\nStay Safe',
                  style: TextStyle(
                    fontSize: bannerFontSize,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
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
        ? (120.0 * textScale).clamp(120.0, 220.0)
        : (140.0 * textScale).clamp(140.0, 185.0);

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
      itemCount: RescueLinkHomeScreen._features.length,
      itemBuilder: (context, index) {
        return _buildFeatureCard(context, RescueLinkHomeScreen._features[index]);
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
      shadowColor: RescueLinkColors.navy.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          _openFeature(context, feature.name);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth;
            final isVeryCompact = cardWidth < 170;
            final isCompact = cardWidth < 200;

            final iconSize = isVeryCompact ? 44.0 : (isCompact ? 48.0 : 54.0);
            final titleFont = isVeryCompact ? 13.5 : (isCompact ? 14.5 : 16.0);
            final bodyFont = isVeryCompact ? 11.0 : (isCompact ? 11.5 : 12.5);
            final horizontalPadding = isVeryCompact
                ? 7.0
                : (isCompact ? 8.0 : 10.0);
            final iconGap = isVeryCompact ? 6.0 : 8.0;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 8,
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
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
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
                            size: isVeryCompact ? 26 : 30,
                          );
                        },
                      ),
                    ),
                  ),

                  SizedBox(width: iconGap),

                  // Title and description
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
                            height: 1.12,
                            letterSpacing: -0.3,
                            color: RescueLinkColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          feature.description,
                          softWrap: true,
                          maxLines: isVeryCompact ? 2 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: bodyFont,
                            fontWeight: FontWeight.w500,
                            height: 1.18,
                            color: const Color(0xFF334A64),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 2),

                  Icon(
                    Icons.chevron_right_rounded,
                    color: RescueLinkColors.darkTeal,
                    size: isVeryCompact ? 15 : 18,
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
  // FIXED BOTTOM NAVIGATION (3 DESTINATIONS ONLY)
  // ======================================

  Widget _buildBottomNavigation(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final navHeight = (64.0 * textScale).clamp(64.0, 100.0).toDouble();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              height: navHeight,
              child: Row(
                children: [
                  _navItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    selected: _currentIndex == 0,
                    onTap: () {
                      if (_currentIndex != 0) {
                        setState(() {
                          _currentIndex = 0;
                        });
                      }
                    },
                  ),
                  _navItem(
                    icon: Icons.article_outlined,
                    label: 'My Requests',
                    selected: _currentIndex == 1,
                    onTap: () {
                      setState(() {
                        _currentIndex = 1;
                      });
                      _showNotReady(context, 'My Requests');
                    },
                  ),
                  _navItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Profile',
                    selected: _currentIndex == 2,
                    onTap: () {
                      setState(() {
                        _currentIndex = 2;
                      });
                      _showNotReady(context, 'Profile');
                    },
                  ),
                ],
              ),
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
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected
                  ? RescueLinkColors.mainTeal
                  : RescueLinkColors.navy,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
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
