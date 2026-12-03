import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../controllers/registration_otp_controller.dart';
import '../controllers/registration_otp_state.dart';
import '../models/registration_draft.dart';
import '../models/registration_models.dart';
import '../widgets/aran_logo.dart';
import 'account_success_screen.dart';

/// Screen 06: Registration Email OTP Verification Screen
///
/// Implements email OTP verification specifically for the user
/// registration flow. Features ARAN branding with custom Tamil wordmark,
/// 2-step progress indicator (Details completed with green check mark,
/// Verify active), dynamic masked email display, 6 discrete
/// single-border OTP cells, primary "Verify & Continue" action button,
/// 60-second resend cooldown timer, and Change Email navigation back to Screen 05.
class RegistrationOtpScreen extends StatefulWidget {
  final RegistrationDraft? draft;
  final RegistrationContext? registrationContext;
  final RegistrationOtpController? controller;
  final VoidCallback? onBackPressed;
  final VoidCallback? onChangeNumberPressed;
  final void Function(String otpCode)? onVerify;
  final VoidCallback? onResend;
  final int cooldownSeconds;

  const RegistrationOtpScreen({
    super.key,
    this.draft,
    this.registrationContext,
    this.controller,
    this.onBackPressed,
    this.onChangeNumberPressed,
    this.onVerify,
    this.onResend,
    this.cooldownSeconds = 60,
  });

  /// Formats a raw or normalized phone number into standard display format:
  /// `+94 XX XXX XXXX`.
  static String formatPhoneNumber(String phone) {
    if (phone.isEmpty) return '+94 77 123 4567';
    String cleaned = phone.replaceAll(RegExp(r'[\s\-]'), '').trim();
    if (cleaned.startsWith('+94') && cleaned.length >= 11) {
      final code = cleaned.substring(0, 3);
      final prefix = cleaned.substring(3, 5);
      final mid = cleaned.substring(5, 8);
      final rest = cleaned.substring(8);
      return '$code $prefix $mid $rest';
    }
    return phone;
  }

  @override
  State<RegistrationOtpScreen> createState() => _RegistrationOtpScreenState();
}

class _RegistrationOtpScreenState extends State<RegistrationOtpScreen> {
  static const int _otpLength = 6;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _countdownTimer;
  late int _secondsRemaining;
  String? _errorMessage;
  bool _isSubmitting = false;
  RegistrationOtpController? _controller;
  ProviderSubscription<RegistrationOtpController>? _controllerSub;

  String get _effectiveEmail =>
      (widget.registrationContext?.email ?? widget.draft?.email ?? '').trim();

  String get _maskedEmail {
    if (widget.registrationContext != null) {
      return widget.registrationContext!.maskedEmail;
    }
    final email = _effectiveEmail;
    if (email.isEmpty) return 'your email';
    return RegistrationContext(
      userId: '',
      email: email,
      displayName: '',
      mobileNumber: '',
    ).maskedEmail;
  }

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.cooldownSeconds;
    _controllers = List.generate(
      _otpLength,
      (index) => TextEditingController(),
    );
    _focusNodes = List.generate(
      _otpLength,
      (index) => FocusNode(),
    );
    _controller = widget.controller;
    if (_controller != null) {
      _controller!.addListener(_syncFromController);
      _syncFromController();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_controller == null) {
        try {
          final container = ProviderScope.containerOf(context, listen: false);
          _controllerSub = container.listen(
            registrationOtpControllerProvider(widget.cooldownSeconds),
            (_, _) {},
          );
          _controller = _controllerSub!.read();
          _controller!.addListener(_syncFromController);
          _syncFromController();
        } catch (_) {
          // Isolated widget test without ProviderScope: run local countdown only.
          _startCountdown();
        }
      }
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    });
  }

  void _syncFromController() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final otpState = controller.state;
    setState(() {
      _secondsRemaining = otpState.secondsRemaining;
      _isSubmitting = otpState.isBusy;
      if (otpState.status == RegistrationOtpStatus.failed) {
        _errorMessage = otpState.errorMessage;
      } else if (otpState.status == RegistrationOtpStatus.verified ||
          otpState.status == RegistrationOtpStatus.verifying) {
        _errorMessage = null;
      }
    });
  }

  @override
  void dispose() {
    _controller?.removeListener(_syncFromController);
    _controllerSub?.close();
    _countdownTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _secondsRemaining = widget.cooldownSeconds;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _countdownTimer?.cancel();
      }
    });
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
        context.go(AppRoutes.register, extra: widget.draft);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleChangeNumber() {
    if (widget.onChangeNumberPressed != null) {
      widget.onChangeNumberPressed!();
      return;
    }
    for (final c in _controllers) {
      c.clear();
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.register, extra: widget.draft);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0 || _isSubmitting) return;

    for (final c in _controllers) {
      c.clear();
    }

    if (widget.onResend != null) {
      _startCountdown();
      widget.onResend!();
      return;
    }

    final controller = _controller;
    if (controller == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification resend service is currently unavailable.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final accepted = await controller.resendOtp(email: _effectiveEmail);
    if (!mounted) return;

    final message = accepted
        ? (controller.state.infoMessage ??
            'If the address is eligible, a registration code will be sent.')
        : (controller.state.errorMessage ??
            'Could not request a new code. Please try again.');

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _handlePastedCode(String pasted, int startIndex) {
    final digits = pasted.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;

    for (int i = 0; i < digits.length && (startIndex + i) < _otpLength; i++) {
      _controllers[startIndex + i].text = digits[i];
    }

    final nextIndex = (startIndex + digits.length).clamp(0, _otpLength - 1);
    if (startIndex + digits.length >= _otpLength) {
      _focusNodes[_otpLength - 1].unfocus();
    } else {
      _focusNodes[nextIndex].requestFocus();
    }

    setState(() {
      _errorMessage = null;
    });
  }

  void _handleOtpChanged(String value, int index) {
    if (value.length > 1) {
      if (value.length >= _otpLength || index == 0) {
        _handlePastedCode(value, index);
        return;
      } else {
        final lastChar = value.substring(value.length - 1);
        _controllers[index].text = lastChar;
        if (index < _otpLength - 1) {
          _focusNodes[index + 1].requestFocus();
        } else {
          _focusNodes[index].unfocus();
        }
      }
    } else if (value.isNotEmpty) {
      if (index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    }

    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleVerify() async {
    if (_isSubmitting) return;

    final enteredCode = _controllers.map((c) => c.text.trim()).join();

    if (enteredCode.length < _otpLength) {
      setState(() {
        _errorMessage = 'Please enter the complete 6-digit verification code.';
      });
      return;
    }

    if (widget.onVerify != null) {
      setState(() {
        _errorMessage = null;
        _isSubmitting = true;
      });
      widget.onVerify!(enteredCode);
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
      return;
    }

    final controller = _controller;
    if (controller == null) {
      setState(() {
        _errorMessage = 'Verification service is currently unavailable.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    final verified = await controller.verifyOtp(
      email: _effectiveEmail,
      otp: enteredCode,
    );
    if (!mounted) return;

    setState(() => _isSubmitting = false);
    if (!verified) {
      setState(() {
        _errorMessage =
            controller.state.errorMessage ??
            'The registration code is invalid or expired.';
      });
      return;
    }

    for (final c in _controllers) {
      c.clear();
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.go(
        AppRoutes.accountSuccess,
        extra: widget.registrationContext ?? widget.draft?.sanitized(),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => AccountSuccessScreen(
            registrationContext: widget.registrationContext,
            draft: widget.draft?.sanitized(),
            isGenuineCreation: true,
          ),
        ),
      );
    }
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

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

                // 2. Foreground Scrollable Form Content
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final screenHeight = constraints.maxHeight;
                      // Adaptive ratio t: 0.0 at screenHeight <= 640 to 1.0 at screenHeight >= 880 (target 412x915)
                      final t = ((screenHeight - 640.0) / 240.0).clamp(0.0, 1.0);

                      // 1. Spacing: Heading -> Progress Indicator (moves progress indicator slightly downward)
                      final spacingHeadingToProgress = _lerp(22.0, 34.0, t);

                      // 2. Spacing: Progress Indicator -> "Enter Verification Code" heading
                      final spacingProgressToHeader = _lerp(28.0, 60.0, t);

                      // 3. Spacing: Verification description -> 6 OTP input boxes (moves OTP boxes downward)
                      final spacingHeaderToOtp = _lerp(22.0, 44.0, t);

                      // 4. Spacing: OTP boxes -> "Verify & Continue" button
                      final spacingOtpToVerify = _lerp(26.0, 56.0, t);

                      // 5. Spacing: "Verify & Continue" button -> "Resend OTP / Change Number" row
                      final spacingVerifyToResend = _lerp(22.0, 44.0, t);

                      // Bottom clearance above decorative gear and wave
                      final spacingBottom = _lerp(24.0, 40.0, t);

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
                                    color:
                                        AppColors.border.withValues(alpha: 0.8),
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

                            // Main Heading (Centered, bold dark navy, no subtitle)
                            const Text(
                              'Create Your Account',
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

                            // 3-Step Registration Progress Indicator
                            _buildProgressIndicator(),

                            SizedBox(height: spacingProgressToHeader),

                            // Verification Heading & Dynamic Phone Display
                            _buildVerificationHeader(),

                            SizedBox(height: spacingHeaderToOtp),

                            // 6 Discrete Styled OTP Input Cells
                            _buildOtpCells(),

                            // Inline validation error message (if any)
                            if (_errorMessage != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],

                            SizedBox(height: spacingOtpToVerify),

                            // Primary Action: Verify & Continue Button
                            _buildVerifyButton(),

                            SizedBox(height: spacingVerifyToResend),

                            // Resend OTP (30s) | Change Number Row
                            _buildResendAndChangeNumberRow(),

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

  /// 2-Step Registration Progress Indicator:
  /// Details: Completed (Green Check Mark)
  /// Verify: Active Verification Step ('2' with blue gradient)
  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Step 1: Details (Completed with Green Check)
          _buildStepItem(
            stepNumber: '1',
            label: 'Details',
            isCompleted: true,
            isActive: false,
          ),

          // Connector line
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFFD4DFEB),
            ),
          ),

          // Step 2: Verify (Active Verification activity)
          _buildStepItem(
            stepNumber: '2',
            label: 'Verify',
            isCompleted: false,
            isActive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required String stepNumber,
    required String label,
    required bool isCompleted,
    required bool isActive,
  }) {
    Widget circleContent;
    BoxDecoration decoration;

    if (isCompleted) {
      decoration = const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.success,
      );
      circleContent = const Icon(
        Icons.check_rounded,
        size: 18.0,
        color: Colors.white,
      );
    } else if (isActive) {
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [
            Color(0xFF397DBD),
            Color(0xFF28669E),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28669E).withValues(alpha: 0.25),
            blurRadius: 6.0,
            offset: const Offset(0, 2),
          ),
        ],
      );
      circleContent = Text(
        stepNumber,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      );
    } else {
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFC4D5E5),
          width: 1.5,
        ),
      );
      circleContent = Text(
        stepNumber,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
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
          child: circleContent,
        ),
        const SizedBox(height: 4.0),
        Text(
          label,
          style: TextStyle(
            color: isCompleted
                ? AppColors.success
                : (isActive ? AppColors.actionBlue : AppColors.secondaryText),
            fontSize: 12.0,
            fontWeight: (isCompleted || isActive)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// Enter Verification Code heading and dynamic masked email subtitle.
  Widget _buildVerificationHeader() {
    return Column(
      children: [
        const Text(
          'Enter Verification Code',
          style: TextStyle(
            color: AppColors.darkNavy,
            fontSize: 18.0,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6.0),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 14.0,
              fontWeight: FontWeight.w400,
            ),
            children: [
              const TextSpan(text: 'We sent a 6-digit code to '),
              TextSpan(
                text: _maskedEmail,
                style: const TextStyle(
                  color: AppColors.darkNavy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3.0),
        const Text(
          'Enter the 6-digit verification code sent to your email.',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12.0,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// 6 discrete styled OTP input cells.
  /// Fits comfortably even on narrow 320px screens.
  /// Has a single outer rounded border — NO nested internal TextField border.
  Widget _buildOtpCells() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_otpLength, (index) {
        return Flexible(
          child: Container(
            constraints: const BoxConstraints(
              maxWidth: 44.0,
              minWidth: 32.0,
            ),
            height: 52.0,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: _focusNodes[index].hasFocus
                    ? AppColors.actionBlue
                    : const Color(0xFFD4DFEB),
                width: _focusNodes[index].hasFocus ? 1.8 : 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A173B60),
                  blurRadius: 6.0,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Focus(
              onKeyEvent: (node, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.backspace) {
                  if (_controllers[index].text.isEmpty && index > 0) {
                    _controllers[index - 1].clear();
                    _focusNodes[index - 1].requestFocus();
                    return KeyEventResult.handled;
                  }
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                key: Key('registration_otp_cell_$index'),
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.darkNavy,
                  fontSize: 21.0,
                  fontWeight: FontWeight.w700,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  fillColor: Colors.transparent,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                onChanged: (val) => _handleOtpChanged(val, index),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// Full-width primary gradient button: "Verify & Continue".
  Widget _buildVerifyButton() {
    return Container(
      width: double.infinity,
      height: 52.0,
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
            blurRadius: 14.0,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('registration_otp_verify_button'),
          onTap: _isSubmitting ? null : _handleVerify,
          borderRadius: BorderRadius.circular(999.0),
          child: Center(
            child: _isSubmitting
                ? const SizedBox(
                    width: 22.0,
                    height: 22.0,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Verify & Continue',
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

  /// Row with "Resend OTP (30s)" and "Change Number" with a vertical divider.
  Widget _buildResendAndChangeNumberRow() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Left: Resend OTP (30s)
          GestureDetector(
            onTap: _secondsRemaining == 0 ? _handleResend : null,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.refresh_rounded,
                  size: 17.0,
                  color: _secondsRemaining == 0
                      ? AppColors.actionBlue
                      : AppColors.secondaryText,
                ),
                const SizedBox(width: 5.0),
                Text(
                  'Resend OTP',
                  style: TextStyle(
                    color: _secondsRemaining == 0
                        ? AppColors.actionBlue
                        : AppColors.darkNavy,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_secondsRemaining > 0) ...[
                  const SizedBox(width: 4.0),
                  Text(
                    '(${_secondsRemaining}s)',
                    style: const TextStyle(
                      color: AppColors.orange,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Subtle vertical divider
          Container(
            width: 1.2,
            height: 16.0,
            margin: const EdgeInsets.symmetric(horizontal: 14.0),
            color: AppColors.border,
          ),

          // Right: Change Email text link
          GestureDetector(
            onTap: _handleChangeNumber,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4.0),
              child: Text(
                'Change Email',
                style: TextStyle(
                  color: AppColors.actionBlue,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.actionBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
