import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../nearfix/home/screens/nearfix_home_screen.dart';
import '../../../nearfix/home/screens/provider_dashboard_screen.dart';
import '../../../rescuelink/home/screens/rescuelink_home_screen.dart';
import '../../../rescuelink/sos/screens/request_help_screen.dart';
import '../../authentication/models/registration_draft.dart';
import '../widgets/aran_service_card.dart';
import '../widgets/sos_swipe_control.dart';

/// Screen 10: ARAN Home Screen
///
/// Serves as the central module-selection hub connecting users to:
/// 1. RescueLink LK (Disaster info, preparedness, safety, helplines).
/// 2. NearFix (Nearby professional commercial home & appliance services).
/// 3. Emergency SOS (Horizontal drag-to-activate emergency request).
///
/// Features:
/// - Exact vertical order: Back button, branding, welcome heading, description,
///   orange-to-gold divider, RescueLink LK card (1st), NearFix card (2nd), and SOS control.
/// - Circular back button that safely navigates without reopening completed registration.
/// - ARAN gear-and-hands emblem (72px) with custom Tamil அரண் wordmark (strictly no English ARAN underneath).
/// - Role-aware navigation for NearFix (Customer Home vs. Provider Dashboard).
/// - Reusable SosSwipeControl with white handle and bold red "SOS" text only.
/// - Full responsive containment supporting viewports from 320x568 up to 1280x800 desktop.
class AranHomeScreen extends StatefulWidget {
  final RegistrationDraft? draft;
  final bool isGuest;
  final VoidCallback? onBackPressed;
  final VoidCallback? onRescueLinkPressed;
  final VoidCallback? onNearFixPressed;
  final Future<void> Function()? onSosTriggered;

  const AranHomeScreen({
    super.key,
    this.draft,
    this.isGuest = false,
    this.onBackPressed,
    this.onRescueLinkPressed,
    this.onNearFixPressed,
    this.onSosTriggered,
  });

  @override
  State<AranHomeScreen> createState() => _AranHomeScreenState();
}

class _AranHomeScreenState extends State<AranHomeScreen> {
  final GlobalKey<SosSwipeControlState> _sosKey =
      GlobalKey<SosSwipeControlState>();

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        // Safe fallback: exit to Welcome rather than reopening completed registration
        context.go(AppRoutes.welcome);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleRescueLink() {
    if (widget.onRescueLinkPressed != null) {
      widget.onRescueLinkPressed!();
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.rescueLinkHome);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const RescueLinkHomeScreen(),
        ),
      );
    }
  }

  void _handleNearFix() {
    if (widget.isGuest) {
      _showGuestRestrictedDialog();
      return;
    }

    if (widget.onNearFixPressed != null) {
      widget.onNearFixPressed!();
      return;
    }

    final isProvider =
        widget.draft?.role == RegistrationRole.serviceProvider;

    final router = GoRouter.maybeOf(context);

    if (isProvider) {
      // NearFix Service Provider flow
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Provider verification is pending review by NearFix operations. Opening NearFix provider preview.',
          ),
          duration: Duration(seconds: 3),
        ),
      );

      if (router != null) {
        router.push(AppRoutes.nearfixProviderDashboard);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const ProviderDashboardScreen(),
          ),
        );
      }
    } else {
      // Customer flow (default)
      if (router != null) {
        router.push(AppRoutes.nearfixHome);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const NearfixHomeScreen(),
          ),
        );
      }
    }
  }

  void _showGuestRestrictedDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          title: const Text(
            'Account Required',
            style: TextStyle(
              color: AppColors.darkNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: const Text(
            'Please log in or register to access NearFix bookings, payments, private profiles, and service provider features.',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 14.0,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.go(AppRoutes.login);
                }
              },
              child: const Text(
                'Log In',
                style: TextStyle(
                  color: AppColors.actionBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleSos() async {
    if (widget.onSosTriggered != null) {
      await widget.onSosTriggered!();
      _sosKey.currentState?.reset();
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(AppRoutes.rescueLinkSos);
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const RequestHelpScreen(),
        ),
      );
    }

    // Reset the swipe control safely after returning from the SOS flow
    _sosKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Unified Background Asset with Curves & Gear Accent
                Positioned.fill(
                  child: Image.asset(
                    AppAssets.loginBackground,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    excludeFromSemantics: true,
                  ),
                ),

                // 2. Interactive Scroll-Free Hub Content with Viewport-Aware Responsive Spacing
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availableHeight = constraints.maxHeight;
                      final bottomSpace = (20.0 + (availableHeight - 700) * 0.13)
                          .clamp(20.0, 42.0).toDouble();
                      final sosGap = (12.0 + (availableHeight - 720) * 36 / 195)
                          .clamp(12.0, 48.0).toDouble();

                      // Reserve space for SOS first. Only the upper content may
                      // scroll on small screens or with larger accessibility text.
                      // At the normal target viewport it fits without scrolling.
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, upperConstraints) {
                                const topPadding = 12.0;
                                return SingleChildScrollView(
                                  key: const Key('aran_home_upper_scroll'),
                                  padding: const EdgeInsets.fromLTRB(
                                    20, topPadding, 20, 0,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: (upperConstraints.maxHeight - topPadding)
                                          .clamp(0.0, double.infinity).toDouble(),
                                    ),
                                    // Give surplus height to the two cards rather
                                    // than creating a large empty gap. IntrinsicHeight
                                    // permits the upper area to scroll when needed.
                                    child: IntrinsicHeight(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          _buildBrandingAndWelcome(),
                                          const SizedBox(height: 16),
                                          Expanded(flex: 10, child: _buildRescueLinkCard()),
                                          const SizedBox(height: 16),
                                          Expanded(flex: 11, child: _buildNearfixCard()),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(20, sosGap, 20, bottomSpace),
                            child: SosSwipeControl(
                              key: _sosKey,
                              onSosTriggered: _handleSos,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // 3. Top-left Circular Back Button
                Positioned(
                  top: 8,
                  left: 16,
                  child: SafeArea(
                    child: _buildCircularBackButton(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandingAndWelcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ARAN Gear-and-Hands Emblem
        Center(
          child: Image.asset(
            AppAssets.logo,
            height: 64,
            fit: BoxFit.contain,
            semanticLabel: 'ARAN Emblem',
          ),
        ),
        const SizedBox(height: 4),

        // Custom Tamil அரண் Wordmark (strictly no English ARAN underneath)
        Center(
          child: Image.asset(
            AppAssets.aranTamilWordmark,
            width: 128,
            height: 44,
            fit: BoxFit.contain,
            semanticLabel: 'அரண் Wordmark',
          ),
        ),
        const SizedBox(height: 8),

        // Welcome Heading
        const Text(
          'Welcome to ARAN!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppColors.darkNavy,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),

        // Supporting Description
        const Text(
          'Find nearby services and access disaster information and emergency assistance.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: AppColors.secondaryText,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 8),

        // Orange-to-Gold Centered Decorative Divider
        Center(
          child: Container(
            width: 46,
            height: 3.5,
            decoration: BoxDecoration(
              gradient: AppColors.orangeGoldGradient,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRescueLinkCard() {
    return AranServiceCard(
      key: const Key('rescuelink_service_card'),
      heading: 'RescueLink LK',
      description:
          'Access disaster information, preparedness guides, safety tips, alerts, shelters and helplines.',
      logoAsset: AppAssets.rescuelinkHomeLogo,
      buttonLabel: 'RescueLink LK',
      buttonKey: const Key('rescuelink_card_button'),
      onButtonPressed: _handleRescueLink,
      borderColor: const Color(0xFF8CBCE8),
      borderWidth: 3.0,
      buttonGradient: AppColors.primaryGradient,
      waveColors: const [
        Color(0xFFBAE6FD),
        Color(0xFFE0F4FD),
      ],
    );
  }

  Widget _buildNearfixCard() {
    return AranServiceCard(
      key: const Key('nearfix_service_card'),
      heading: 'NearFix',
      description:
          'Find nearby professionals for electrical work, plumbing, appliance repair, cleaning and other everyday services.',
      logoAsset: AppAssets.nearfixHomeLogo,
      buttonLabel: 'NearFix',
      buttonKey: const Key('nearfix_card_button'),
      onButtonPressed: _handleNearFix,
      borderColor: const Color(0xFFFFB36B),
      borderWidth: 3.0,
      buttonGradient: AppColors.orangeGoldGradient,
      buttonTextColor: Colors.white,
      waveColors: const [
        Color(0xFFFFE0B2),
        Color(0xFFFFF3DC),
      ],
    );
  }

  Widget _buildCircularBackButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('aran_home_back_button'),
        onTap: _handleBack,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x18173B60),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: const Center(
            child: Icon(
              Icons.arrow_back_rounded,
              color: AppColors.darkNavy,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
