import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../authentication/widgets/aran_logo.dart';

/// Screen 01: Welcome Screen
///
/// Serves as the primary entry point for the ARAN application.
/// Displays official ARAN branding, value proposition typography, a full-width
/// integrated hero image with curved transitions, and a single primary "Get Started →" action.
class WelcomeScreen extends StatelessWidget {
  /// Optional callback override for the Get Started button.
  final VoidCallback? onGetStartedPressed;

  const WelcomeScreen({
    super.key,
    this.onGetStartedPressed,
  });

  void _handleGetStarted(BuildContext context) {
    if (onGetStartedPressed != null) {
      onGetStartedPressed!();
      return;
    }

    try {
      context.push(AppRoutes.login);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login screen is pending implementation.'),
          duration: Duration(seconds: 2),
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
            child: Container(
              color: Colors.white,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Top-left decorative orange/gold curved swoop
                  Positioned(
                    top: 0,
                    left: 0,
                    width: 140,
                    child: Image.asset(
                      AppAssets.welcomeTopLeft,
                      fit: BoxFit.contain,
                      alignment: Alignment.topLeft,
                      excludeFromSemantics: true,
                    ),
                  ),

                  // 2. Upper-right subtle decorative accent
                  Positioned(
                    top: 24,
                    right: 0,
                    width: 95,
                    child: Image.asset(
                      AppAssets.welcomeRightAccent,
                      fit: BoxFit.contain,
                      alignment: Alignment.topRight,
                      excludeFromSemantics: true,
                    ),
                  ),

                  // 3. Bottom-left decorative accent
                  Positioned(
                    bottom: 0,
                    left: 0,
                    width: 125,
                    child: Image.asset(
                      AppAssets.welcomeBottomLeft,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomLeft,
                      excludeFromSemantics: true,
                    ),
                  ),

                  // 4. Foreground scrollable content adhering to visual hierarchy
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final double contentWidth = constraints.maxWidth;

                        return SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                              maxWidth: constraints.maxWidth,
                            ),
                            child: IntrinsicHeight(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Text & Branding Section (with horizontal padding)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.lg,
                                    ),
                                    child: Column(
                                      children: [
                                        const SizedBox(height: AppSpacing.xs),

                                        // Centered ARAN Logo Symbol
                                        const AranLogo(
                                          height: 110.0,
                                          fit: BoxFit.contain,
                                          semanticLabel: 'ARAN Logo',
                                        ),

                                        const SizedBox(height: 6.0),

                                        // Centered Tamil Wordmark Image
                                        Image.asset(
                                          AppAssets.aranTamilWordmark,
                                          width: 160.0,
                                          fit: BoxFit.contain,
                                          semanticLabel: 'அரண்',
                                        ),

                                        // Generous spacing moving heading slightly lower below logo area
                                        const SizedBox(height: AppSpacing.xl),

                                        // Large, bold, dark navy headline
                                        const Text(
                                          'Nearby Services.\nDisaster Assistance.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: AppColors.darkNavy,
                                            fontFamily: 'Poppins',
                                            fontSize: 31.0,
                                            fontWeight: FontWeight.w800,
                                            height: 1.15,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: AppSpacing.sm),

                                  // Full-width Hero Section (NO horizontal padding)
                                  // Blends seamlessly into background, occupying the full available width
                                  // of the mobile content area without horizontal gaps
                                  Image.asset(
                                    AppAssets.welcomeHero,
                                    width: double.infinity,
                                    fit: BoxFit.fitWidth,
                                    alignment: Alignment.topCenter,
                                    semanticLabel: 'ARAN Support Team',
                                  ),

                                  // Increased vertical spacing moving Get Started button slightly lower
                                  const SizedBox(height: AppSpacing.xl),

                                  // Action Button Section (with horizontal padding)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.lg,
                                    ),
                                    child: _buildGetStartedButton(
                                      context,
                                      contentWidth,
                                    ),
                                  ),

                                  const SizedBox(height: AppSpacing.xl),
                                ],
                              ),
                            ),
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
      ),
    );
  }

  /// Builds the single primary "Get Started →" action button.
  ///
  /// Formatted as a pill button with a vertical blue gradient (#397DBD to #28669E),
  /// subtle blue shadow, bold white text, and a right arrow icon, occupying ~80%
  /// of the mobile container width and 62px in height.
  Widget _buildGetStartedButton(BuildContext context, double maxWidth) {
    final double buttonWidth = maxWidth * 0.80;

    return Container(
      width: buttonWidth,
      height: 62.0,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF397DBD),
            Color(0xFF28669E),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(999.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28669E).withValues(alpha: 0.35),
            blurRadius: 16.0,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _handleGetStarted(context),
          borderRadius: BorderRadius.circular(999.0),
          child: const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Get Started',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                ),
                SizedBox(width: 8.0),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 22.0,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
