import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../services/password_recovery_service.dart';
import '../widgets/password_recovery_shared.dart';

/// Screen 04 (Password Recovery): Password Reset Successful
///
/// Confirms that the server updated the account password (or clearly marks
/// the view as a simulated debug preview when backend integration is pending),
/// clears sensitive recovery state, and routes back to the email-only Login
/// Screen without authenticating the user.
class PasswordResetSuccessScreen extends StatelessWidget {
  final PasswordRecoverySession? session;
  final bool isGenuineReset;
  final VoidCallback? onBackToLoginPressed;

  const PasswordResetSuccessScreen({
    super.key,
    this.session,
    this.isGenuineReset = false,
    this.onBackToLoginPressed,
  });

  bool get _isSimulatedPreview => kDebugMode && !isGenuineReset;

  void _handleBackToLogin(BuildContext context) {
    session?.clear();
    if (onBackToLoginPressed != null) {
      onBackToLoginPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.go(AppRoutes.login);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isGenuineReset,
      child: PasswordRecoveryScaffold(
        showBackButton: false,
        isDebugPreview: _isSimulatedPreview,
        debugBannerText:
            'Simulated Preview — No real password was changed on the server.',
        children: [
          const SizedBox(height: AppSpacing.xl),

          const PasswordRecoveryBadgeIcon(
            icon: Icons.check_rounded,
            size: 88.0,
            iconSize: 44.0,
            backgroundColor: Color(0xFFE6F7EE),
            borderColor: Color(0xFFBDE8D1),
            iconColor: Color(0xFF1D9A5E),
            semanticLabel: 'Password reset success checkmark',
          ),

          const SizedBox(height: AppSpacing.lg),

          const Text(
            'Password Reset Successful!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.darkNavy,
              fontSize: 26.0,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.4,
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          const Text(
            'Your password has been updated successfully. You can now log in with your new password.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 14.5,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          PasswordRecoveryPrimaryButton(
            key: const Key('password_reset_success_back_to_login_button'),
            label: 'Back to Login',
            onPressed: () => _handleBackToLogin(context),
          ),
        ],
      ),
    );
  }
}
