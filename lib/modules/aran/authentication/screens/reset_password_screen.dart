import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../services/password_recovery_service.dart';
import '../widgets/password_recovery_shared.dart';

/// Screen 03 (Password Recovery): Reset Password
///
/// Allows the user to set and confirm a new password after server-side email
/// OTP verification has issued a single-use recovery authorization token.
class ResetPasswordScreen extends StatefulWidget {
  final PasswordRecoverySession session;
  final PasswordRecoveryService service;
  final VoidCallback? onBackPressed;
  final void Function(PasswordRecoverySession completedSession)? onResetSuccess;

  const ResetPasswordScreen({
    super.key,
    required this.session,
    this.service = const PendingPasswordRecoveryService(),
    this.onBackPressed,
    this.onResetSuccess,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  String? _statusMessage;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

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
        context.go(AppRoutes.forgotPassword);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleResetPassword() async {
    if (_isSubmitting) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (!widget.session.hasServerAuthorization) {
      setState(() {
        _statusMessage =
            'Password reset requires server-verified email authorization. '
            'Your password was not changed.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _statusMessage = null;
    });

    try {
      final result = await widget.service.resetPassword(
        email: widget.session.email,
        recoveryToken: widget.session.recoveryToken!,
        newPassword: _newPasswordController.text,
      );
      if (!mounted) return;

      if (result.isSuccess) {
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        widget.session.clear();

        if (widget.onResetSuccess != null) {
          widget.onResetSuccess!(widget.session);
          return;
        }
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          context.go(AppRoutes.forgotPasswordSuccess, extra: widget.session);
        }
        return;
      }

      setState(() {
        _statusMessage = result.message;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _handleDebugPreviewSuccess() {
    if (!kDebugMode || !widget.session.isDebugPreview) return;
    _newPasswordController.clear();
    _confirmPasswordController.clear();

    if (widget.onResetSuccess != null) {
      widget.onResetSuccess!(widget.session);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.go(AppRoutes.forgotPasswordSuccess, extra: widget.session);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PasswordRecoveryScaffold(
      onBackPressed: _handleBack,
      isDebugPreview: widget.session.isDebugPreview,
      debugBannerText:
          'Debug Preview Mode — Password reset is simulated; no real password will be updated.',
      children: [
        const SizedBox(height: AppSpacing.md),

        const PasswordRecoveryBadgeIcon(
          icon: Icons.vpn_key_rounded,
          semanticLabel: 'Reset password key illustration',
        ),

        const SizedBox(height: AppSpacing.md),

        const Text(
          'Reset Password',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.darkNavy,
            fontSize: 26.0,
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.4,
          ),
        ),

        const SizedBox(height: AppSpacing.xs),

        const Text(
          'Create a new password for your account.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('reset_password_new_field'),
                controller: _newPasswordController,
                obscureText: _obscureNewPassword,
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.next,
                validator: (val) => AppValidators.password(val),
                decoration: passwordRecoveryInputDecoration(
                  hintText: 'New Password',
                  prefixIcon: Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
                    key: const Key('reset_password_new_visibility_toggle'),
                    icon: Icon(
                      _obscureNewPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.secondaryText,
                      size: 20.0,
                    ),
                    tooltip: _obscureNewPassword
                        ? 'Show new password'
                        : 'Hide new password',
                    onPressed: () {
                      setState(() {
                        _obscureNewPassword = !_obscureNewPassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              TextFormField(
                key: const Key('reset_password_confirm_field'),
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.done,
                validator: (val) => AppValidators.confirmPassword(
                  val,
                  _newPasswordController.text,
                ),
                onFieldSubmitted: (_) => _handleResetPassword(),
                decoration: passwordRecoveryInputDecoration(
                  hintText: 'Confirm Password',
                  prefixIcon: Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
                    key: const Key('reset_password_confirm_visibility_toggle'),
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.secondaryText,
                      size: 20.0,
                    ),
                    tooltip: _obscureConfirmPassword
                        ? 'Show confirm password'
                        : 'Hide confirm password',
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              const Text(
                'Password must be at least 8 characters and include both letters and numbers.',
                key: Key('reset_password_helper_text'),
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  height: 1.35,
                ),
              ),

              if (_statusMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF3F2),
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: const Color(0xFFF1C6C3)),
                  ),
                  child: Text(
                    _statusMessage!,
                    key: const Key('reset_password_status_message'),
                    style: const TextStyle(
                      color: AppColors.darkNavy,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),

              PasswordRecoveryPrimaryButton(
                key: const Key('reset_password_submit_button'),
                label: 'Reset Password',
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _handleResetPassword,
              ),

              if (kDebugMode && widget.session.isDebugPreview) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  key: const Key('reset_password_debug_preview_button'),
                  onPressed: _handleDebugPreviewSuccess,
                  child: const Text(
                    'Preview Success Screen (Debug)',
                    style: TextStyle(
                      color: AppColors.actionBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
