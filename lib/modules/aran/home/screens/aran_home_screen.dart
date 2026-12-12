import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/security/role_permission_service.dart';
import '../../../nearfix/home/screens/nearfix_home_screen.dart';
import '../../../nearfix/home/screens/provider_dashboard_screen.dart';
import '../../../rescuelink/home/screens/rescuelink_home_screen.dart';
import '../../authentication/models/auth_models.dart';
import '../../authentication/models/registration_draft.dart';
import '../widgets/aran_service_card.dart';
import '../widgets/sos_swipe_control.dart';
import 'aran_sos_emergency_screen.dart';

/// Screen 10: ARAN Home Screen
///
/// Serves as the central module-selection hub connecting users to:
/// 1. RescueLink LK (Disaster info, preparedness, safety, helplines).
/// 2. NearFix (Nearby professional commercial home & appliance services).
/// 3. Emergency SOS (Horizontal drag-to-activate emergency request).
///
/// Features:
/// - Exact vertical order: branding, welcome heading, description,
///   orange-to-gold divider, RescueLink LK card (1st), NearFix card (2nd), and SOS control.
/// - No on-screen back button; system/browser back exits the app or asks to log out.
/// - ARAN gear-and-hands emblem (72px) with custom Tamil அரண் wordmark (strictly no English ARAN underneath).
/// - Role-aware navigation for NearFix (Customer Home vs. Provider Dashboard).
/// - Reusable SosSwipeControl with white handle and bold red "SOS" text only.
/// - Full responsive containment supporting viewports from 320x568 up to 1280x800 desktop.
class AranHomeScreen extends StatefulWidget {
  final RegistrationDraft? draft;
  final bool isGuest;
  final AuthSessionState? sessionState;
  final RolePermissionService rolePermissionService;
  final VoidCallback? onBackPressed;
  final VoidCallback? onRescueLinkPressed;
  final VoidCallback? onNearFixPressed;
  final Future<void> Function()? onSosTriggered;

  const AranHomeScreen({
    super.key,
    this.draft,
    this.isGuest = false,
    this.sessionState,
    this.rolePermissionService = const RolePermissionService(),
    this.onBackPressed,
    this.onRescueLinkPressed,
    this.onNearFixPressed,
    this.onSosTriggered,
  });

  /// Raised by the router when a signed-in web user presses the browser back
  /// button on ARAN Home; the screen then asks whether to log out.
  static final ValueNotifier<int> logoutPromptRequests = ValueNotifier<int>(0);

  static void requestLogoutPrompt() => logoutPromptRequests.value++;

  @override
  State<AranHomeScreen> createState() => _AranHomeScreenState();
}

class _AranHomeScreenState extends State<AranHomeScreen> {
  final GlobalKey<SosSwipeControlState> _sosKey =
      GlobalKey<SosSwipeControlState>();
  bool _logoutDialogOpen = false;

  @override
  void initState() {
    super.initState();
    AranHomeScreen.logoutPromptRequests.addListener(_onLogoutPromptRequested);
  }

  @override
  void dispose() {
    AranHomeScreen.logoutPromptRequests.removeListener(
      _onLogoutPromptRequested,
    );
    super.dispose();
  }

  bool get _isSignedInUser {
    final session = _resolveSessionState();
    return !widget.isGuest && !session.isGuest && session.isAuthenticated;
  }

  void _onLogoutPromptRequested() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _confirmLogout();
    });
  }

  /// System / browser back on ARAN Home.
  void _handleSystemBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    if (!_isSignedInUser) {
      _handleBack();
    } else if (kIsWeb) {
      _confirmLogout();
    } else {
      // Leave the app without logging out.
      SystemNavigator.pop();
    }
  }

  Future<void> _confirmLogout() async {
    if (_logoutDialogOpen || !_isSignedInUser) return;
    _logoutDialogOpen = true;
    final logout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Log Out',
          style: TextStyle(
            color: AppColors.darkNavy,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text('Do you want to log out of ARAN?'),
        actions: [
          TextButton(
            key: const Key('aran_home_logout_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('aran_home_logout_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Log Out',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    _logoutDialogOpen = false;
    if (logout != true || !mounted) return;
    try {
      await ProviderScope.containerOf(
        context,
        listen: false,
      ).read(authSessionServiceProvider).logout();
      if (mounted) GoRouter.maybeOf(context)?.go(AppRoutes.login);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Logout could not be completed. Please try again.'),
          ),
        );
      }
    }
  }

  void _handleBack() {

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
      final sessionState = _resolveSessionState();
      final isGuest = widget.isGuest || sessionState.isGuest;
      router.push(
        isGuest
            ? '${AppRoutes.rescueLinkHome}?guest=true'
            : AppRoutes.rescueLinkHome,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const RescueLinkHomeScreen()),
      );
    }
  }

  AuthSessionState _resolveSessionState() {
    if (widget.sessionState != null) {
      return widget.sessionState!;
    }
    try {
      return ProviderScope.containerOf(
        context,
        listen: false,
      ).read(authSessionServiceProvider).state;
    } catch (_) {
      return const AuthSessionState.unauthenticated();
    }
  }

  void _handleNearFix() {
    final sessionState = _resolveSessionState();
    if (widget.isGuest || sessionState.isGuest) {
      // Guests may browse NearFix (view only); booking, chat and payment
      // screens still require a login through the route guard.
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.push('${AppRoutes.nearfixHome}?guest=true');
      } else {
        _showGuestRestrictedDialog();
      }
      return;
    }

    if (widget.onNearFixPressed != null) {
      widget.onNearFixPressed!();
      return;
    }

    final permissions = widget.rolePermissionService;
    final router = GoRouter.maybeOf(context);

    if (permissions.canAccessNearFixProvider(sessionState)) {
      if (router != null) {
        router.push(AppRoutes.nearfixProviderDashboard);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const ProviderDashboardScreen(),
          ),
        );
      }
      return;
    }

    if (permissions.canAccessNearFixCustomer(sessionState)) {
      if (router != null) {
        router.push(AppRoutes.nearfixHome);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const NearfixHomeScreen()),
        );
      }
      return;
    }

    _showGuestRestrictedDialog();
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
      await router.push(AppRoutes.aranSos);
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const AranSosEmergencyScreen()),
      );
    }

    // Reset the swipe control safely after returning from the SOS flow
    _sosKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleSystemBack();
      },
      child: Scaffold(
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

                // 2. Hub Content with Viewport-Aware Responsive Spacing & Pinned SOS
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availableHeight = constraints.maxHeight;
                      final bottomSpace =
                          (12.0 + (availableHeight - 700) * 0.04)
                              .clamp(12.0, 20.0)
                              .toDouble();
                      final sosGap = (8.0 + (availableHeight - 720) * 0.03)
                          .clamp(8.0, 14.0)
                          .toDouble();

                      // Reserve space for SOS at the bottom. Only the upper
                      // content scrolls on narrow/short screens or large text scale.
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              key: const Key('aran_home_upper_scroll'),
                              padding: const EdgeInsets.fromLTRB(18, 6, 18, 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildBrandingAndWelcome(),
                                  const SizedBox(height: 10),
                                  _buildRescueLinkCard(),
                                  const SizedBox(height: 16),
                                  _buildNearfixCard(),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              18,
                              sosGap,
                              18,
                              bottomSpace,
                            ),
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
              ],
            ),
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
            height: 58,
            fit: BoxFit.contain,
            semanticLabel: 'ARAN Emblem',
          ),
        ),
        const SizedBox(height: 3),

        // Custom Tamil அரண் Wordmark (strictly no English ARAN underneath)
        Center(
          child: Image.asset(
            AppAssets.aranTamilWordmark,
            width: 120,
            height: 38,
            fit: BoxFit.contain,
            semanticLabel: 'அரண் Wordmark',
          ),
        ),
        const SizedBox(height: 6),

        // Welcome Heading
        const Text(
          'Welcome to ARAN!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: AppColors.darkNavy,
            letterSpacing: -0.4,
            height: 1.18,
          ),
        ),
        const SizedBox(height: 6),

        // Supporting Description
        const Text(
          'Find nearby services and access disaster information and emergency assistance.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: AppColors.secondaryText,
            height: 1.38,
          ),
        ),
        const SizedBox(height: 10),

        // Orange-to-Gold Centered Decorative Accent Line (72 x 5)
        Center(
          child: Container(
            key: const Key('aran_home_accent_line'),
            width: 72,
            height: 5,
            decoration: BoxDecoration(
              gradient: AppColors.orangeGoldGradient,
              borderRadius: BorderRadius.circular(2.5),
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
      description: 'Access disaster information, preparedness guides, safety tips, alerts, shelters and helplines.',
      logoAsset: AppAssets.rescuelinkHomeLogo,
      buttonLabel: 'RescueLink LK',
      buttonKey: const Key('rescuelink_card_button'),
      onButtonPressed: _handleRescueLink,
      borderColor: const Color(0xFF7CB4E6),
      borderWidth: 2.5,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFF0F7FE)],
      ),
      shadowColor: const Color(0x1C28669E),
      logoBackgroundColor: const Color(0xFFEEF6FD),
      dividerColor: const Color(0xFFD6E6F5),
      buttonGradient: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF4289CB), Color(0xFF235D96)],
      ),
      waveColors: const [Color(0xFFC2E5FC), Color(0xFFE6F4FE)],
    );
  }

  Widget _buildNearfixCard() {
    return AranServiceCard(
      key: const Key('nearfix_service_card'),
      heading: 'NearFix',
      description: 'Find nearby professionals for electrical work, plumbing, appliance repair, cleaning and other everyday services.',
      logoAsset: AppAssets.nearfixHomeLogo,
      buttonLabel: 'NearFix',
      buttonKey: const Key('nearfix_card_button'),
      onButtonPressed: _handleNearFix,
      borderColor: const Color(0xFFFFB25E),
      borderWidth: 2.5,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFFFF7EB)],
      ),
      shadowColor: const Color(0x1CE07A00),
      logoBackgroundColor: const Color(0xFFFFFAF2),
      dividerColor: const Color(0xFFF7E2C6),
      buttonGradient: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFFFF9702), Color(0xFFFF7800)],
      ),
      waveColors: const [Color(0xFFFFDFB0), Color(0xFFFFF2DC)],
    );
  }
}
