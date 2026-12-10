import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart' show AppRoutes;
import '../../../../l10n/rescuelink_localizations.dart';
import '../../../aran/home/screens/aran_home_screen.dart' show AranHomeScreen;
import '../../disaster_info/screens/disaster_updates_screen.dart';
import '../../disaster_info/screens/safety_guide_screen.dart';
import '../../shelters/screens/find_shelters_screen.dart';
import '../../sos/screens/request_help_screen.dart';
import '../models/rescue_user_profile_model.dart';
import '../repositories/rescue_notification_repository.dart';
import '../repositories/rescue_profile_repository.dart';
import 'my_profile_screen.dart';
import 'my_requests_screen.dart';
import 'notifications_screen.dart';
import '../../assistant/rescuelink_assistant_button.dart';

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

  /// Global notifier to allow child workflows to switch to Home (tab 0) upon completion.
  static final ValueNotifier<int> tabNotifier = ValueNotifier<int>(0);

  /// Helper to programmatically select a tab on the active RescueLinkHomeScreen.
  static void selectTab(int index) {
    tabNotifier.value = index;
  }

  /// Global reactive notifier for unread notification count.
  /// Defaults to 0 (no dummy counts or hardcoded badges).
  static ValueNotifier<int> get unreadNotificationsNotifier =>
      RescueNotificationRepository.instance.unreadCountNotifier;

  /// Helper to programmatically set the unread notification badge count.
  static void setUnreadNotificationCount(int count) {
    RescueNotificationRepository.instance.setUnreadCount(count);
  }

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
  // BACK TO ARAN HOME
  // ======================================

  void _handleBackToAranHome(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
        return;
      }

      final isGuest =
          GoRouterState.of(context).uri.queryParameters['guest'] == 'true';
      router.go(
        isGuest ? '${AppRoutes.aranHome}?guest=true' : AppRoutes.aranHome,
      );
      return;
    }

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    navigator.pushReplacement(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.aranHome),
        builder: (context) => const AranHomeScreen(),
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
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        return Scaffold(
          backgroundColor: RescueLinkColors.background,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Stack(
                  children: [
                    _buildCurrentTab(context, l10n),

                    // Olympus RescueLink LK assistant chatbot, inside the app frame
                    const Positioned(
                      right: 16,
                      bottom: 16,
                      child: RescueLinkAssistantButton(),
                    ),
                  ],
                ),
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
        final horizontalPadding = width < 360 ? 12.0 : 14.0;
        final contentWidth = width - horizontalPadding * 2;
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final singleColumn = width < 330 || textScale > 1.25;
        final heroHeight = (contentWidth * 0.29).clamp(96.0, 120.0);

        // Scroll enabled for all screen sizes.
        // Bottom navigation stays fixed.
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with back arrow, logo, notification bell, and profile
              _buildHeader(context, l10n),

              const SizedBox(height: 8),

              // Page title
              _buildHeading(width, l10n),

              const SizedBox(height: 8),

              // Flood banner
              _buildFloodBanner(heroHeight, width, l10n),

              const SizedBox(height: 10),

              // Four feature cards
              _buildFeatureGrid(
                context,
                singleColumn: singleColumn,
                contentWidth: contentWidth,
                textScale: textScale,
                l10n: l10n,
              ),

              const SizedBox(height: 10),

              // Full relief image
              _buildReliefBanner(),
            ],
          ),
        );
      },
    );
  }

  // ======================================
  // MY REQUESTS DESTINATION CONTENT
  // ======================================

  Widget _buildMyRequestsContent(BuildContext context) {
    return const MyRequestsScreen();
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
  // CENTER HEADER - BACK ARROW, BRANDING & ACTIONS
  // ======================================

  Widget _buildHeader(BuildContext context, RescueLinkLocalizations l10n) {
    return SizedBox(
      height: 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildBackButton(context, l10n),
          const SizedBox(width: 8),

          // RescueLink LK branding (logo + brand title)
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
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
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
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
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Notification and Profile buttons aligned to the right
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildNotificationButton(context),
              const SizedBox(width: 8),
              _buildProfileButton(context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton(BuildContext context, RescueLinkLocalizations l10n) {
    return Semantics(
      button: true,
      label: l10n.back,
      child: Tooltip(
        message: l10n.back,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            key: const Key('rescuelink_home_back_button'),
            customBorder: const CircleBorder(),
            onTap: () => _handleBackToAranHome(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E9F0), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: RescueLinkColors.navy.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: RescueLinkColors.navy,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationButton(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/notifications'),
              builder: (context) => const NotificationsScreen(),
            ),
          );
        },
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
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
                child: const Center(
                  child: Icon(
                    Icons.notifications_outlined,
                    size: 22,
                    color: RescueLinkColors.navy,
                  ),
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable:
                    RescueNotificationRepository.instance.unreadCountNotifier,
                builder: (context, unreadCount, _) {
                  if (unreadCount <= 0) {
                    return const SizedBox.shrink();
                  }

                  final displayCount = unreadCount > 99
                      ? '99+'
                      : '$unreadCount';
                  final isWide = unreadCount > 9;

                  return Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 4.0 : 2.0,
                        vertical: 1.0,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Center(
                        child: Text(
                          displayCount,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          child: const Center(
            child: Icon(
              Icons.person_rounded,
              size: 22,
              color: RescueLinkColors.navy,
            ),
          ),
        ),
      ),
    );
  }

  // ======================================
  // MAIN HEADING (Premium Gradient Heading)
  // ======================================

  Widget _buildHeading(double screenWidth, RescueLinkLocalizations l10n) {
    // 30 logical pixels on standard English screens, responsively adjusted for narrow viewports
    // and non-Latin scripts (normal letter spacing applied for Tamil/Sinhala).
    final headingSize = l10n.isEnglish
        ? (screenWidth < 360 ? 24.0 : (screenWidth < 400 ? 27.0 : 30.0))
        : (screenWidth < 360 ? 20.0 : (screenWidth < 400 ? 22.0 : 24.0));

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          return const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFF082E50), // Deep Navy Blue
              Color(0xFF00AAA7), // Premium Teal
            ],
          ).createShader(bounds);
        },
        child: Text(
          l10n.homeGreetingHeading,
          textAlign: TextAlign.left,
          style: l10n.applyLocalizedStyle(
            TextStyle(
              fontSize: headingSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.4,
              height: l10n.isEnglish ? 1.14 : 1.24,
              fontFamily: l10n.isEnglish ? 'Plus Jakarta Sans' : null,
              color: Colors.white, // required for ShaderMask srcIn blend mode
            ),
            englishLetterSpacing: -1.4,
          ),
        ),
      ),
    );
  }

  // ======================================
  // FLOOD BANNER (2-Line Banner Text)
  // ======================================

  Widget _buildFloodBanner(
    double height,
    double screenWidth,
    RescueLinkLocalizations l10n,
  ) {
    final bannerFontSize = l10n.isEnglish
        ? (screenWidth < 360 ? 18.0 : (screenWidth < 400 ? 20.0 : 22.0))
        : (screenWidth < 360 ? 15.5 : (screenWidth < 400 ? 17.5 : 19.5));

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
                    RescueLinkColors.navy.withValues(alpha: 0.65),
                    RescueLinkColors.navy.withValues(alpha: 0.25),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 0.85],
                ),
              ),
            ),

            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth < 360 ? 14 : 18,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: screenWidth * (l10n.isEnglish ? 0.70 : 0.78),
                  ),
                  child: Text(
                    l10n.stayAlertStayPrepared,
                    textAlign: TextAlign.left,
                    style: l10n.applyLocalizedStyle(
                      TextStyle(
                        fontSize: bannerFontSize,
                        fontWeight: FontWeight.w800,
                        height: l10n.isEnglish ? 1.22 : 1.28,
                        color: Colors.white,
                      ),
                    ),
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
    required double contentWidth,
    required double textScale,
    required RescueLinkLocalizations l10n,
  }) {
    const double cardSpacing = 8.0;
    final features = RescueLinkHomeScreen._features;

    if (singleColumn) {
      final minSingleHeight = (88.0 * textScale).clamp(88.0, 140.0);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < features.length; i++) ...[
            if (i > 0) const SizedBox(height: cardSpacing),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: minSingleHeight),
              child: _buildFeatureCard(
                context,
                features[i],
                l10n,
                cardWidth: contentWidth,
              ),
            ),
          ],
        ],
      );
    }

    final cardWidth = (contentWidth - cardSpacing) / 2;
    // Recommended 140-155 logical pixel starting height at 393px viewport;
    // IntrinsicHeight allows expansion only when text genuinely requires more space.
    final baseMinHeight = contentWidth < 340 ? 140.0 : 142.0;
    final minCardHeight = (baseMinHeight * textScale).clamp(140.0, 220.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: cardSpacing),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minCardHeight),
                    child: _buildFeatureCard(
                      context,
                      features[row * 2],
                      l10n,
                      cardWidth: cardWidth,
                    ),
                  ),
                ),
                const SizedBox(width: cardSpacing),
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minCardHeight),
                    child: _buildFeatureCard(
                      context,
                      features[row * 2 + 1],
                      l10n,
                      cardWidth: cardWidth,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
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
    RescueLinkLocalizations l10n, {
    required double cardWidth,
  }) {
    final isVeryCompact = cardWidth < 170;
    final iconSize = isVeryCompact ? 34.0 : 36.0;
    const titleFont = 16.0;
    const bodyFont = 13.0;
    final leftPadding = isVeryCompact ? 7.0 : 8.0;
    const rightPadding = 4.0;
    final iconGap = isVeryCompact ? 5.0 : 6.0;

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
        child: Padding(
          padding: EdgeInsets.fromLTRB(leftPadding, 8, rightPadding, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // HD feature image
              Container(
                width: iconSize,
                height: iconSize,
                decoration: BoxDecoration(
                  color: RescueLinkColors.aquaMint,
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(3),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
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
                        size: isVeryCompact ? 20 : 22,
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
                      textAlign: TextAlign.left,
                      style: l10n.applyLocalizedStyle(
                        TextStyle(
                          fontSize: titleFont,
                          fontWeight: FontWeight.w800,
                          height: l10n.isEnglish ? 1.15 : 1.24,
                          letterSpacing: -0.3,
                          color: RescueLinkColors.navy,
                        ),
                        englishLetterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _getFeatureDescription(feature.name, l10n),
                      textAlign: TextAlign.left,
                      softWrap: true,
                      style: l10n.applyLocalizedStyle(
                        TextStyle(
                          fontSize: bodyFont,
                          fontWeight: FontWeight.w500,
                          height: l10n.isEnglish ? 1.22 : 1.28,
                          color: const Color(0xFF334A64),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right_rounded,
                color: RescueLinkColors.darkTeal,
                size: isVeryCompact ? 15 : 17,
              ),
            ],
          ),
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
                    l10n: l10n,
                    onTap: () {
                      RescueLinkHomeScreen.selectTab(0);
                    },
                  ),
                  _navItem(
                    icon: Icons.article_outlined,
                    label: l10n.navMyRequests,
                    selected: _currentIndex == 1,
                    l10n: l10n,
                    onTap: () {
                      RescueLinkHomeScreen.selectTab(1);
                    },
                  ),
                  _navItem(
                    icon: Icons.person_outline_rounded,
                    label: l10n.navProfile,
                    selected: _currentIndex == 2,
                    l10n: l10n,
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

  // ======================================
  // BOTTOM NAVIGATION ITEM
  // ======================================

  Widget _navItem({
    required IconData icon,
    required String label,
    required bool selected,
    required RescueLinkLocalizations l10n,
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
                  ? RescueLinkColors.darkTeal
                  : const Color(0xFF66758D),
            ),
            const SizedBox(height: 1.5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: l10n.applyLocalizedStyle(
                    TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: selected
                          ? RescueLinkColors.darkTeal
                          : const Color(0xFF66758D),
                    ),
                  ),
                ),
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
    );
  }
}
