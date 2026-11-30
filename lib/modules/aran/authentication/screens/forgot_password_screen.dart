import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../services/password_recovery_service.dart';
import '../widgets/password_recovery_shared.dart';

/// Screen 01 (Password Recovery): Forgot Password
///
/// Collects and validates the user's email address before requesting a
/// server-issued password recovery OTP. When backend endpoints are not yet
/// integrated, genuine progression is blocked and a debug-only preview option
/// is available in [kDebugMode].
class ForgotPasswordScreen extends StatefulWidget {
  final PasswordRecoveryService service;
  final String? initialEmail;
  final VoidCallback? onBackPressed;
  final void Function(PasswordRecoverySession session)? onOtpRequested;

  const ForgotPasswordScreen({
    super.key,
    this.service = const PendingPasswordRecoveryService(),
    this.initialEmail,
    this.onBackPressed,
    this.onOtpRequested,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  bool _isSubmitting = false;
  String? _statusMessage;
  bool _showDebugPreviewAction = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.initialEmail?.trim() ?? '',
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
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
        context.go(AppRoutes.login);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your email address';
    }
    if (RegExp(r'^[\d\s+\-()]+$').hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return AppValidators.email(trimmed);
  }

  Future<void> _handleSendOtp() async {
    if (_isSubmitting) return;

    final trimmedEmail = _emailController.text.trim();
    if (_emailController.text != trimmedEmail) {
      _emailController.text = trimmedEmail;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _statusMessage = null;
      _showDebugPreviewAction = false;
    });

    try {
      final result = await widget.service.requestOtp(trimmedEmail);
      if (!mounted) return;

      if (result.isAccepted) {
        final session = PasswordRecoverySession(email: trimmedEmail);
        if (widget.onOtpRequested != null) {
          widget.onOtpRequested!(session);
          return;
        }
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          await context.push(AppRoutes.forgotPasswordVerify, extra: session);
        }
        return;
      }

      setState(() {
        _statusMessage = result.message;
        _showDebugPreviewAction = kDebugMode && result.isUnavailable;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _handleDebugPreview() {
    if (!kDebugMode) return;
    final trimmedEmail = _emailController.text.trim();
    final previewEmail =
        trimmedEmail.isNotEmpty ? trimmedEmail : 'preview@example.com';
    final session = PasswordRecoverySession.debugPreview(email: previewEmail);

    if (widget.onOtpRequested != null) {
      widget.onOtpRequested!(session);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push(AppRoutes.forgotPasswordVerify, extra: session);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PasswordRecoveryScaffold(
      onBackPressed: _handleBack,
      children: [
        const SizedBox(height: AppSpacing.md),

        const PasswordRecoveryBadgeIcon(
          icon: Icons.lock_reset_rounded,
          semanticLabel: 'Password recovery lock illustration',
        ),

        const SizedBox(height: AppSpacing.md),

        const Text(
          'Forgot Password?',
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
          'Enter your registered email address to reset your password.',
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
                key: const Key('forgot_password_email_field'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enabled: !_isSubmitting,
                validator: _validateEmail,
                onFieldSubmitted: (_) => _handleSendOtp(),
                decoration: passwordRecoveryInputDecoration(
                  hintText: 'Enter Email Address',
                  prefixIcon: Icons.mail_outline_rounded,
                ),
              ),

              if (_statusMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                _StatusNoticeCard(
                  message: _statusMessage!,
                  showDebugPreviewAction: _showDebugPreviewAction,
                  onDebugPreview: _handleDebugPreview,
                ),
              ],

              const SizedBox(height: AppSpacing.lg),

              PasswordRecoveryPrimaryButton(
                key: const Key('forgot_password_send_otp_button'),
                label: 'Send OTP',
                showArrowIcon: true,
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _handleSendOtp,
              ),

              const SizedBox(height: AppSpacing.md),

              Center(
                child: Semantics(
                  button: true,
                  label: 'Back to Login',
                  child: InkWell(
                    key: const Key('forgot_password_back_to_login_link'),
                    onTap: _handleBack,
                    borderRadius: BorderRadius.circular(8.0),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 10.0,
                      ),
                      child: Text(
                        'Back to Login',
                        style: TextStyle(
                          color: AppColors.actionBlue,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusNoticeCard extends StatelessWidget {
  final String message;
  final bool showDebugPreviewAction;
  final VoidCallback onDebugPreview;

  const _StatusNoticeCard({
    required this.message,
    required this.showDebugPreviewAction,
    required this.onDebugPreview,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF3F2),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFFF1C6C3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 18.0,
                color: AppColors.error,
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.darkNavy,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (kDebugMode && showDebugPreviewAction) ...[
            const SizedBox(height: 8.0),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('forgot_password_debug_preview_button'),
                onPressed: onDebugPreview,
                child: const Text(
                  'Preview Flow (Debug)',
                  style: TextStyle(
                    color: AppColors.actionBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
