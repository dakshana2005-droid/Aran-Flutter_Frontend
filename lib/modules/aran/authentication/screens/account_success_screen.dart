import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../home/screens/aran_home_screen.dart';
import '../models/registration_draft.dart';
import '../widgets/aran_logo.dart';

/// Screen 08: Account Created Successfully Screen
///
/// Implements the final registration confirmation screen for ARAN.
///
/// Features:
/// - Unified authentication background (curves, wave, and bottom-right gear).
/// - Top-left circular back button (navigates safely in preview mode; prevents resubmission in production).
/// - ARAN gear-and-hands emblem with custom Tamil-only wordmark (no English ARAN text).
/// - "Welcome to ARAN!" main heading.
/// - 3-step registration progress indicator with all steps completed (Details -> Verify -> Role).
/// - Central celebratory success illustration (green gradient circle with bold check mark,
///   surrounded by six festive blue and gold celebration shapes).
/// - "Account Created Successfully!" heading across two lines.
/// - Supporting description text.
/// - Full-width "Go to ARAN Home" primary gradient button with responsive containment.
/// - Explicitly excludes any profile information card.
/// - Truthful preview notice when backend account creation is pending.
class AccountSuccessScreen extends StatefulWidget {
  final RegistrationDraft? draft;
  final VoidCallback? onBackPressed;
  final VoidCallback? onGoHome;
  final bool isGenuineCreation;

  const AccountSuccessScreen({
    super.key,
    this.draft,
    this.onBackPressed,
    this.onGoHome,
    this.isGenuineCreation = false,
  });

  @override
  State<AccountSuccessScreen> createState() => _AccountSuccessScreenState();
}

class _AccountSuccessScreenState extends State<AccountSuccessScreen> {
  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }

    if (!widget.isGenuineCreation) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (context.canPop()) {
          context.pop();
        } else {
          final isProvider =
              widget.draft?.role == RegistrationRole.serviceProvider;
          context.go(
            isProvider
                ? AppRoutes.providerProfileOnboarding
                : AppRoutes.roleSelection,
            extra: widget.draft,
          );
        }
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } else {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration completed. Please proceed to ARAN Home.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleGoHome() {
    if (widget.onGoHome != null) {
      widget.onGoHome!();
      return;
    }

    if (!widget.isGenuineCreation) {
      final isProvider = widget.draft?.role == RegistrationRole.serviceProvider;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isProvider
                ? 'Provider Dashboard is unavailable from registration preview.'
                : 'ARAN Home is unavailable from registration preview.',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    final draft = widget.draft?.sanitized();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.go(AppRoutes.aranHome, extra: draft);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => AranHomeScreen(draft: draft),
        ),
      );
    }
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

                // 2. Foreground Scrollable Content
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final screenHeight = constraints.maxHeight;
                      // Adaptive ratio t: 0.0 at screenHeight <= 640 to 1.0 at screenHeight >= 880 (target 412x915)
                      final t = ((screenHeight - 640.0) / 240.0).clamp(
                        0.0,
                        1.0,
                      );

                      final spacingHeadingToProgress = _lerp(18.0, 26.0, t);
                      final spacingProgressToIllustration = _lerp(
                        22.0,
                        44.0,
                        t,
                      );
                      final spacingIllustrationToSuccessHeading = _lerp(
                        20.0,
                        36.0,
                        t,
                      );
                      final spacingHeadingToDescription = _lerp(10.0, 16.0, t);
                      final spacingDescriptionToButton = _lerp(26.0, 52.0, t);
                      final spacingBottom = _lerp(20.0, 44.0, t);

                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: AppSpacing.xs),

                            // Top-left circular Back button
                            Align(
                              alignment: Alignment.topLeft,
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.border.withValues(
                                      alpha: 0.8,
                                    ),
                                    width: 1.2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0C173B60),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 18,
                                    color: AppColors.darkNavy,
                                  ),
                                  tooltip: 'Back',
                                  padding: EdgeInsets.zero,
                                  onPressed: _handleBack,
                                ),
                              ),
                            ),

                            const SizedBox(height: 2.0),

                            // Official ARAN Emblem (No English ARAN wordmark)
                            const AranLogo(
                              height: 72.0,
                              fit: BoxFit.contain,
                              semanticLabel: 'ARAN Logo',
                            ),

                            const SizedBox(height: 4.0),

                            // Official Tamil Calligraphy Wordmark
                            Image.asset(
                              AppAssets.aranTamilWordmark,
                              width: 130.0,
                              fit: BoxFit.contain,
                              semanticLabel: 'அரண்',
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Welcome Heading
                            const Text(
                              'Welcome to ARAN!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.darkNavy,
                                fontSize: 27.0,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                                letterSpacing: -0.4,
                              ),
                            ),

                            SizedBox(height: spacingHeadingToProgress),

                            // 3-Step Registration Progress Indicator: All Completed
                            _buildCompletedProgressIndicator(),

                            // Debug preview banner when account creation is pending
                            if (!widget.isGenuineCreation) ...[
                              const SizedBox(height: 10.0),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0,
                                  vertical: 4.0,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F6FD),
                                  borderRadius: BorderRadius.circular(999.0),
                                  border: Border.all(
                                    color: const Color(0xFFC4D5E5),
                                    width: 1.0,
                                  ),
                                ),
                                child: const Text(
                                  'UI Preview — Account not created',
                                  style: TextStyle(
                                    color: AppColors.actionBlue,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],

                            SizedBox(height: spacingProgressToIllustration),

                            // Celebratory Success Illustration with festive confetti shapes
                            _buildSuccessIllustration(),

                            SizedBox(
                              height: spacingIllustrationToSuccessHeading,
                            ),

                            // Success Heading
                            Text(
                              widget.isGenuineCreation
                                  ? 'Account Created\nSuccessfully!'
                                  : 'Registration Preview\nCompleted',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.darkNavy,
                                fontSize: 24.0,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                                letterSpacing: -0.3,
                              ),
                            ),

                            SizedBox(height: spacingHeadingToDescription),

                            // Supporting Description
                            Text(
                              widget.isGenuineCreation
                                  ? 'Your ARAN account has been created.\nYou can now explore the app.'
                                  : 'No ARAN account was created or signed in.\nThis is a frontend preview only.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                              ),
                            ),

                            SizedBox(height: spacingDescriptionToButton),

                            // Primary Action: "Go to ARAN Home" Button
                            _buildHomeButton(),

                            SizedBox(height: spacingBottom),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 3-Step Completed Progress Indicator (Details -> Verify -> Role)
  /// In Screen 08, all three steps are completed with check marks.
  Widget _buildCompletedProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Step 1: Details (Completed with Blue Check)
          _buildStepItem(label: 'Details', isFinal: false),

          // Connector line 1 (Completed Blue)
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFF28669E),
            ),
          ),

          // Step 2: Verify (Completed with Blue Check)
          _buildStepItem(label: 'Verify', isFinal: false),

          // Connector line 2 (Completed Blue)
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFF28669E),
            ),
          ),

          // Step 3: Role (Final Completed Step - Filled Blue Circle with White Check)
          _buildStepItem(label: 'Role', isFinal: true),
        ],
      ),
    );
  }

  Widget _buildStepItem({required String label, required bool isFinal}) {
    BoxDecoration decoration;
    Widget icon;

    if (isFinal) {
      // Final step: filled blue gradient circle with white check
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF397DBD), Color(0xFF28669E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28669E).withValues(alpha: 0.35),
            blurRadius: 6.0,
            offset: const Offset(0, 2),
          ),
        ],
      );
      icon = const Icon(Icons.check_rounded, size: 18.0, color: Colors.white);
    } else {
      // Earlier completed steps: pale blue background with blue check
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFE8F1FA),
        border: Border.all(color: const Color(0xFF28669E), width: 1.5),
      );
      icon = const Icon(
        Icons.check_rounded,
        size: 16.0,
        color: AppColors.actionBlue,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30.0,
          height: 30.0,
          decoration: decoration,
          alignment: Alignment.center,
          child: icon,
        ),
        const SizedBox(height: 4.0),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.darkNavy,
            fontSize: 12.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  /// Celebratory Success Illustration:
  /// Central vibrant green circle with white check mark,
  /// encircled by six blue and gold celebratory confetti shapes.
  Widget _buildSuccessIllustration() {
    return SizedBox(
      width: 160.0,
      height: 160.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Central Green Gradient Check Badge
          Container(
            width: 104.0,
            height: 104.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF22C55E), // Vibrant emerald green
                  Color(0xFF15803D), // Deep forest success green
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF15803D).withValues(alpha: 0.38),
                  blurRadius: 22.0,
                  spreadRadius: 2.0,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.check_rounded,
              size: 58.0,
              color: Colors.white,
            ),
          ),

          // Confetti 1: Top-Left gold pill (-45 deg)
          Positioned(
            top: 10.0,
            left: 26.0,
            child: Transform.rotate(
              angle: -0.65,
              child: Container(
                width: 7.0,
                height: 18.0,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ),
          ),

          // Confetti 2: Top-Right brand blue pill (+30 deg)
          Positioned(
            top: 12.0,
            right: 28.0,
            child: Transform.rotate(
              angle: 0.52,
              child: Container(
                width: 7.0,
                height: 16.0,
                decoration: BoxDecoration(
                  color: const Color(0xFF397DBD),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ),
          ),

          // Confetti 3: Far-Left action blue circle
          Positioned(
            left: 6.0,
            top: 74.0,
            child: Container(
              width: 8.0,
              height: 8.0,
              decoration: const BoxDecoration(
                color: Color(0xFF28669E),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // Confetti 4: Far-Right orange pill (-20 deg)
          Positioned(
            right: 8.0,
            top: 72.0,
            child: Transform.rotate(
              angle: -0.35,
              child: Container(
                width: 7.0,
                height: 16.0,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ),
          ),

          // Confetti 5: Bottom-Left blue capsule (+45 deg)
          Positioned(
            bottom: 14.0,
            left: 24.0,
            child: Transform.rotate(
              angle: 0.75,
              child: Container(
                width: 7.0,
                height: 17.0,
                decoration: BoxDecoration(
                  color: const Color(0xFF397DBD),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ),
          ),

          // Confetti 6: Bottom-Right gold capsule (-40 deg)
          Positioned(
            bottom: 14.0,
            right: 24.0,
            child: Transform.rotate(
              angle: -0.68,
              child: Container(
                width: 7.5,
                height: 18.0,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Primary Action Button: "Go to ARAN Home"
  Widget _buildHomeButton() {
    return Container(
      width: double.infinity,
      height: 52.0,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF397DBD), Color(0xFF28669E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(999.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28669E).withValues(alpha: 0.35),
            blurRadius: 14.0,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('account_success_home_button'),
          onTap: _handleGoHome,
          borderRadius: BorderRadius.circular(999.0),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    !widget.isGenuineCreation &&
                            widget.draft?.role == RegistrationRole.serviceProvider
                        ? 'Go to Provider Dashboard'
                        : 'Go to ARAN Home',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(width: 8.0),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20.0,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
