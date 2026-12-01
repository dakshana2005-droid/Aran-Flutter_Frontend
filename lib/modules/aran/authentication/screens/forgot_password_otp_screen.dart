import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../services/password_recovery_service.dart';
import '../widgets/password_recovery_shared.dart';

/// Screen 02 (Password Recovery): Verify Your Email
///
/// Collects the 6-digit email OTP, enforces a 60-second resend cooldown,
/// supports auto-advance, backspace navigation, and 6-digit paste, and
/// requires server-side OTP validation before issuing a recovery token.
class ForgotPasswordOtpScreen extends StatefulWidget {
  final PasswordRecoverySession session;
  final PasswordRecoveryService service;
  final int cooldownSeconds;
  final VoidCallback? onBackPressed;
  final VoidCallback? onChangeEmailPressed;
  final void Function(PasswordRecoverySession updatedSession)? onVerified;

  const ForgotPasswordOtpScreen({
    super.key,
    required this.session,
    this.service = const PendingPasswordRecoveryService(),
    this.cooldownSeconds = 60,
    this.onBackPressed,
    this.onChangeEmailPressed,
    this.onVerified,
  });

  @override
  State<ForgotPasswordOtpScreen> createState() =>
      _ForgotPasswordOtpScreenState();
}

class _ForgotPasswordOtpScreenState extends State<ForgotPasswordOtpScreen> {
  static const int _otpLength = 6;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final List<FocusNode> _keyboardNodes;

  Timer? _countdownTimer;
  late int _secondsRemaining;
  String? _errorMessage;
  String? _infoMessage;
  bool _isSubmitting = false;
  bool _isResending = false;
  bool _showDebugPreviewAction = false;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.cooldownSeconds;
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, (_) => FocusNode());
    _keyboardNodes = List.generate(_otpLength, (_) => FocusNode());
    _startCountdown(widget.cooldownSeconds);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    for (final n in _keyboardNodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _countdownTimer?.cancel();
    setState(() {
      _secondsRemaining = seconds;
    });
    if (seconds <= 0) return;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining > 1) {
        setState(() => _secondsRemaining--);
      } else {
        setState(() => _secondsRemaining = 0);
        timer.cancel();
      }
    });
  }

  void _handleBackOrChangeEmail({required bool isChangeEmail}) {
    final callback =
        isChangeEmail ? widget.onChangeEmailPressed : widget.onBackPressed;
    if (callback != null) {
      callback();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop(widget.session.email);
      } else {
        context.go(AppRoutes.forgotPassword, extra: widget.session.email);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(widget.session.email);
    }
  }

  void _handlePastedCode(String pasted, int startIndex) {
    final digits = pasted.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;

    final effectiveStart = digits.length >= _otpLength ? 0 : startIndex;
    for (int i = 0; i < digits.length && (effectiveStart + i) < _otpLength; i++) {
      _controllers[effectiveStart + i].text = digits[i];
    }

    final nextIndex = (effectiveStart + digits.length).clamp(0, _otpLength - 1);
    if (effectiveStart + digits.length >= _otpLength) {
      _focusNodes[_otpLength - 1].unfocus();
    } else {
      _focusNodes[nextIndex].requestFocus();
    }

    setState(() {
      _errorMessage = null;
    });
  }

  void _handleOtpChanged(String value, int index) {
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly != value && value.isNotEmpty) {
      _controllers[index].text = digitsOnly;
    }

    if (digitsOnly.length > 1) {
      _handlePastedCode(digitsOnly, index);
      return;
    }

    if (digitsOnly.isNotEmpty) {
      if (index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    }

    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  void _handleKeyEvent(KeyEvent event, int index) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (_isSubmitting) return;

    final enteredCode = _controllers.map((c) => c.text.trim()).join();
    if (enteredCode.length != _otpLength ||
        !RegExp(r'^[0-9]{6}$').hasMatch(enteredCode)) {
      setState(() {
        _errorMessage = 'Please enter the complete 6-digit verification code.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _infoMessage = null;
      _showDebugPreviewAction = false;
    });

    try {
      final result = await widget.service.verifyOtp(
        email: widget.session.email,
        otp: enteredCode,
      );
      if (!mounted) return;

      if (result.isVerified) {
        widget.session.recoveryToken = result.recoveryToken;
        if (widget.onVerified != null) {
          widget.onVerified!(widget.session);
          return;
        }
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          await context.push(
            AppRoutes.forgotPasswordReset,
            extra: widget.session,
          );
        }
        return;
      }

      setState(() {
        _errorMessage = result.message;
        _showDebugPreviewAction =
            kDebugMode && result.isUnavailable && widget.session.isDebugPreview;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleResendOtp() async {
    if (_secondsRemaining > 0 || _isResending || _isSubmitting) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final result = await widget.service.resendOtp(widget.session.email);
      if (!mounted) return;

      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();

      if (result.isSent) {
        _startCountdown(result.cooldownSeconds ?? widget.cooldownSeconds);
        setState(() {
          _infoMessage = result.message;
        });
      } else {
        setState(() {
          _errorMessage = result.message;
          _showDebugPreviewAction = kDebugMode &&
              result.isUnavailable &&
              widget.session.isDebugPreview;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  void _handleDebugPreviewNext() {
    if (!kDebugMode || !widget.session.isDebugPreview) return;
    if (widget.onVerified != null) {
      widget.onVerified!(widget.session);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push(AppRoutes.forgotPasswordReset, extra: widget.session);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maskedEmail = PasswordRecoverySession.maskEmail(widget.session.email);

    return PasswordRecoveryScaffold(
      onBackPressed: () => _handleBackOrChangeEmail(isChangeEmail: false),
      isDebugPreview: widget.session.isDebugPreview,
      debugBannerText:
          'Debug Preview Mode — Email OTP verification is simulated and not verified by a server.',
      children: [
        const SizedBox(height: AppSpacing.md),

        const PasswordRecoveryBadgeIcon(
          icon: Icons.mark_email_read_outlined,
          semanticLabel: 'Email verification illustration',
        ),

        const SizedBox(height: AppSpacing.md),

        const Text(
          'Verify Your Email',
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
          'Enter the 6-digit verification code sent to your email.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
        ),

        const SizedBox(height: AppSpacing.xs),

        Text(
          maskedEmail,
          key: const Key('forgot_password_otp_masked_email'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.darkNavy,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        _buildOtpBoxes(),

        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _errorMessage!,
            key: const Key('forgot_password_otp_error_text'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.error,
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ],

        if (_infoMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _infoMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.actionBlue,
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.md),

        Text(
          _secondsRemaining > 0
              ? 'Resend code in ${_secondsRemaining}s'
              : 'You can request a new code now.',
          key: const Key('forgot_password_otp_countdown'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        PasswordRecoveryPrimaryButton(
          key: const Key('forgot_password_verify_otp_button'),
          label: 'Verify OTP',
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _handleVerifyOtp,
        ),

        if (kDebugMode &&
            (widget.session.isDebugPreview || _showDebugPreviewAction)) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('forgot_password_otp_debug_preview_button'),
            onPressed: _handleDebugPreviewNext,
            child: const Text(
              'Preview Reset Screen (Debug)',
              style: TextStyle(
                color: AppColors.actionBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.md),

        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              "Didn't receive the code? ",
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            Semantics(
              button: true,
              label: 'Resend OTP',
              enabled: _secondsRemaining == 0 && !_isResending && !_isSubmitting,
              child: InkWell(
                key: const Key('forgot_password_resend_otp_link'),
                onTap: (_secondsRemaining == 0 && !_isResending && !_isSubmitting)
                    ? _handleResendOtp
                    : null,
                borderRadius: BorderRadius.circular(6.0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.0,
                    vertical: 4.0,
                  ),
                  child: Text(
                    _isResending ? 'Sending...' : 'Resend OTP',
                    style: TextStyle(
                      color: (_secondsRemaining == 0 &&
                              !_isResending &&
                              !_isSubmitting)
                          ? AppColors.actionBlue
                          : const Color(0xFF9FB0C2),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.sm),

        Semantics(
          button: true,
          label: 'Change Email Address',
          child: InkWell(
            key: const Key('forgot_password_change_email_link'),
            onTap: () => _handleBackOrChangeEmail(isChangeEmail: true),
            borderRadius: BorderRadius.circular(8.0),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: Text(
                'Change Email Address',
                style: TextStyle(
                  color: AppColors.actionBlue,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpBoxes() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final available = constraints.maxWidth;
        final rawWidth = (available - gap * (_otpLength - 1)) / _otpLength;
        final boxWidth = rawWidth.clamp(38.0, 52.0);
        final boxHeight = (boxWidth * 1.15).clamp(48.0, 58.0);

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_otpLength, (index) {
            return Padding(
              padding: EdgeInsets.only(
                right: index < _otpLength - 1 ? gap : 0.0,
              ),
              child: SizedBox(
                width: boxWidth,
                height: boxHeight,
                child: KeyboardListener(
                  focusNode: _keyboardNodes[index],
                  onKeyEvent: (event) => _handleKeyEvent(event, index),
                  child: TextField(
                    key: Key('forgot_password_otp_box_$index'),
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    enabled: !_isSubmitting,
                    keyboardType: TextInputType.number,
                    textInputAction: index < _otpLength - 1
                        ? TextInputAction.next
                        : TextInputAction.done,
                    textAlign: TextAlign.center,
                    maxLength: _otpLength,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      color: AppColors.darkNavy,
                      fontSize: 20.0,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: const BorderSide(
                          color: Color(0xFFD5E2EE),
                          width: 1.2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: BorderSide(
                          color: _errorMessage != null
                              ? AppColors.error
                              : const Color(0xFFD5E2EE),
                          width: 1.2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: const BorderSide(
                          color: AppColors.actionBlue,
                          width: 1.8,
                        ),
                      ),
                    ),
                    onChanged: (value) => _handleOtpChanged(value, index),
                    onSubmitted: (_) {
                      if (index == _otpLength - 1) {
                        _handleVerifyOtp();
                      }
                    },
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
