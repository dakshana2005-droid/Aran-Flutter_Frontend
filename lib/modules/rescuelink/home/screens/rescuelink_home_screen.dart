import 'package:flutter/material.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../../disaster_info/screens/disaster_updates_screen.dart';
import '../../disaster_info/screens/safety_guide_screen.dart';
import '../../shelters/screens/find_shelters_screen.dart';
import '../../sos/screens/request_help_screen.dart';
import '../../widgets/rescuelink_background.dart';
import '../models/rescue_user_profile_model.dart';
import '../repositories/rescue_profile_repository.dart';
import 'my_profile_screen.dart';
import 'my_requests_screen.dart';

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
// FEATURE CARD DATA MODEL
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
// RESCUELINK MAIN SCREEN
// ======================================

class RescueLinkHomeScreen extends StatefulWidget {
  final int initialIndex;

  const RescueLinkHomeScreen({super.key, this.initialIndex = 0});

  /// Global notifier to allow child workflows to switch to Home (tab 0) upon completion.
  static final ValueNotifier<int> tabNotifier = ValueNotifier<int>(0);

  /// Helper to programmatically select a tab on the active RescueLinkHomeScreen.
  static void selectTab(int index) {
    tabNotifier.value = index;
  }

  static const List<_FeatureInfo> _features = [
    _FeatureInfo(
      name: 'Request Help',
      title: 'Request\nHelp',
      description: 'Report your need and get support.',
      image: RescueLinkAssets.requestHelp,
      fallbackIcon: Icons.sos_rounded,
    ),
    _FeatureInfo(
      name: 'Disaster Updates',
      title: 'Disaster\nUpdates',
      description: 'Latest alerts and official information.',
      image: RescueLinkAssets.disasterUpdates,
      fallbackIcon: Icons.warning_amber_rounded,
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
    RescueLinkHomeScreen.tabNotifier.value = widget.initialIndex;
    RescueLinkHomeScreen.tabNotifier.addListener(_handleTabNotifier);
  }

  void _handleTabNotifier() {
    if (mounted && _currentIndex != RescueLinkHomeScreen.tabNotifier.value) {
      setState(() {
        _currentIndex = RescueLinkHomeScreen.tabNotifier.value;
      });
    }
  }

  @override
  void dispose() {
    RescueLinkHomeScreen.tabNotifier.removeListener(_handleTabNotifier);
    super.dispose();
  }

  // ======================================
  // ACTION HANDLERS
  // ======================================

  void _showNotReady(BuildContext context, String name) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name screen is not connected yet.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openFeature(BuildContext context, String name) {
    if (name == 'Request Help') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/request-help'),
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
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(profile.preferredLanguage);

        return Scaffold(
          backgroundColor: const Color(0xFFECF7FD),
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _buildCurrentTab(context, l10n),
              ),
            ),
          ),

          // Fixed bottom navigation restricted to the 3 main destinations
          bottomNavigationBar: _buildBottomNavigation(context, l10n),
        );
      },
    );
  }

  Widget _buildCurrentTab(BuildContext context, RescueLinkLocalizations l10n) {
    if (_currentIndex == 1) {
      return _buildMyRequestsContent(context);
    } else if (_currentIndex == 2) {
      return _buildProfileContent(context);
    }
    return _buildContent(context, l10n);
  }

  // ======================================
  // RESPONSIVE SCROLLABLE HOME CONTENT
  // ======================================

  Widget _buildContent(BuildContext context, RescueLinkLocalizations l10n) {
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
                // Section A: Header and logo
                _buildHeader(context),

                const SizedBox(height: 10),

                // Section B: Page title
                _buildHeading(width),

                const SizedBox(height: 10),

                // Section C: Flood banner
                _buildFloodBanner(heroHeight, width, l10n),

                const SizedBox(height: 14),

                // Section D: Four feature cards
                _buildFeatureGrid(
                  context,
                  singleColumn: singleColumn,
                  textScale: textScale,
                  l10n: l10n,
                ),

                const SizedBox(height: 14),

                // Section E: Relief banner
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
    return MyRequestsScreen(
      onBack: () {
        setState(() {
          _currentIndex = 0;
        });
      },
    );
  }

  // ======================================
  // PROFILE DESTINATION CONTENT
  // ======================================

  Widget _buildProfileContent(BuildContext context) {
    return MyProfileScreen(
      onBack: () {
        setState(() {
          _currentIndex = 0;
        });
      },
    );
  }

  // ======================================
  // SECTION A: HEADER - LOGO, NOTIFICATION, PROFILE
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
                      style: TextStyle(
                        color: RescueLinkColors.brightTeal,
                      ),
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

          // Notification and Profile buttons
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildNotificationButton(context),
                const SizedBox(width: 8),
                _buildProfileButton(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ======================================
  // NOTIFICATION BUTTON
  // ======================================

  Widget _buildNotificationButton(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          _showNotReady(context, 'Notifications');
        },
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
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
                  Icons.notifications_outlined,
                  size: 22,
                  color: RescueLinkColors.navy,
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: const Center(
                    child: Text(
                      '3',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================
  // PROFILE BUTTON
  // ======================================

  Widget _buildProfileButton(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          setState(() {
            _currentIndex = 2;
          });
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
    );
  }

  // ======================================
  // SECTION B: MAIN HEADING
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
              style: TextStyle(
                color: RescueLinkColors.brightTeal,
              ),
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
  // SECTION C: FLOOD BANNER
  // ======================================

  Widget _buildFloodBanner(
    double height,
    double screenWidth,
    RescueLinkLocalizations l10n,
  ) {
    final bannerFontSize = screenWidth < 360 ? 19.0 : (screenWidth < 400 ? 21.0 : 23.0);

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
                return const ColoredBox(
                  color: RescueLinkColors.darkTeal,
                );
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
                padding: EdgeInsets.symmetric(horizontal: screenWidth < 360 ? 14 : 18),
                child: Text(
                  l10n.stayInformedStaySafe,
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
  // SECTION D: FOUR EQUAL-SIZE FEATURE CARDS
  // ======================================

  Widget _buildFeatureGrid(
    BuildContext context, {
    required bool singleColumn,
    required double textScale,
    required RescueLinkLocalizations l10n,
  }) {
    final cardHeight = singleColumn
        ? (94.0 * textScale).clamp(94.0, 160.0)
        : (108.0 * textScale).clamp(108.0, 150.0);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: singleColumn ? 1 : 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: cardHeight,
      ),
      itemCount: RescueLinkHomeScreen._features.length,
      itemBuilder: (context, index) {
        return _buildFeatureCard(
          context,
          RescueLinkHomeScreen._features[index],
          l10n,
        );
      },
    );
  }

  String _getFeatureTitle(String name, RescueLinkLocalizations l10n) {
    switch (name) {
      case 'Request Help':
        return l10n.requestHelpCardTitle;
      case 'Disaster Updates':
        return l10n.disasterUpdatesCardTitle;
      case 'Find Shelters':
        return l10n.findSheltersCardTitle;
      case 'Safety Guide':
        return l10n.safetyGuideCardTitle;
      default:
        return name;
    }
  }

  String _getFeatureDescription(String name, RescueLinkLocalizations l10n) {
    switch (name) {
      case 'Request Help':
        return l10n.requestHelpCardDesc;
      case 'Disaster Updates':
        return l10n.disasterUpdatesCardDesc;
      case 'Find Shelters':
        return l10n.findSheltersCardDesc;
      case 'Safety Guide':
        return l10n.safetyGuideCardDesc;
      default:
        return '';
    }
  }

  // ======================================
  // FEATURE CARD
  // ======================================

  Widget _buildFeatureCard(
    BuildContext context,
    _FeatureInfo feature,
    RescueLinkLocalizations l10n,
  ) {
    return Material(
      color: RescueLinkColors.white,
      elevation: 1.5,
      shadowColor: RescueLinkColors.navy.withValues(alpha: 0.12),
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
                          _getFeatureTitle(feature.name, l10n),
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
                          _getFeatureDescription(feature.name, l10n),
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
  // SECTION E: RELIEF BANNER - FULL IMAGE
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

  Widget _buildBottomNavigation(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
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
                    label: l10n.navHome,
                    selected: _currentIndex == 0,
                    onTap: () {
                      RescueLinkHomeScreen.selectTab(0);
                    },
                  ),
                  _navItem(
                    icon: Icons.article_outlined,
                    label: l10n.navMyRequests,
                    selected: _currentIndex == 1,
                    onTap: () {
                      RescueLinkHomeScreen.selectTab(1);
                    },
                  ),
                  _navItem(
                    icon: Icons.person_outline_rounded,
                    label: l10n.navProfile,
                    selected: _currentIndex == 2,
                    onTap: () {
                      RescueLinkHomeScreen.selectTab(2);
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

  Widget _navItem({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected
                      ? RescueLinkColors.darkTeal
                      : const Color(0xFF66758D),
                ),
                const SizedBox(height: 1.5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected
                        ? RescueLinkColors.darkTeal
                        : const Color(0xFF66758D),
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: selected ? 32 : 0,
                  height: 3.0,
                  decoration: BoxDecoration(
                    color: selected
                        ? RescueLinkColors.darkTeal
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
