import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../services/social_credential_source.dart';
import '../widgets/google_web_sign_in_button.dart';
import '../services/social_sign_in_flow.dart';
import '../widgets/aran_logo.dart';

/// Screen 04: Phone OTP Verification Screen
///
/// Implements the Phone OTP verification screen for ARAN.
/// Features ARAN branding with custom Tamil wordmark (no English ARAN text),
/// segmented control with Phone OTP active, dynamic phone number display,
/// 6 discrete styled OTP input cells with auto-advance, backspace handling,
/// and paste support, full-width Verify OTP button, resend cooldown timer
/// with sync icon, Change Number link, and Google/Apple social sign-in options.
class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  final VoidCallback? onBackPressed;
  final VoidCallback? onEmailPhonePressed;
  final VoidCallback? onChangeNumberPressed;
  final void Function(String otpCode)? onVerifyOtp;
  final VoidCallback? onResendOtp;
  final void Function(String provider)? onSocialLogin;

  const OtpVerificationScreen({
    super.key,
    this.phoneNumber = '+94 77 123 4567',
    this.onBackPressed,
    this.onEmailPhonePressed,
    this.onChangeNumberPressed,
    this.onVerifyOtp,
    this.onResendOtp,
    this.onSocialLogin,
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
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const int _otpLength = 6;
  static const int _initialCountdownSeconds = 60;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _countdownTimer;
  int _secondsRemaining = _initialCountdownSeconds;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      _otpLength,
      (index) => TextEditingController(),
    );
    _focusNodes = List.generate(
      _otpLength,
      (index) => FocusNode(),
    );
    _startCountdown();
  }

  @override
  void dispose() {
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
      _secondsRemaining = _initialCountdownSeconds;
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

  String get _formattedCountdown {
    final minutes = _secondsRemaining ~/ 60;
    final seconds = _secondsRemaining % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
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
        context.go(AppRoutes.phoneLogin, extra: widget.phoneNumber);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleEmailPhone() {
    if (widget.onEmailPhonePressed != null) {
      widget.onEmailPhonePressed!();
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
        context.go(AppRoutes.phoneLogin, extra: widget.phoneNumber);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleResend() {
    if (_secondsRemaining > 0) return;

    _startCountdown();

    if (widget.onResendOtp != null) {
      widget.onResendOtp!();
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'OTP resend service is pending backend integration. No SMS was sent.',
        ),
        duration: Duration(seconds: 3),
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

  void _handleVerifyOtp() {
    final enteredCode = _controllers.map((c) => c.text.trim()).join();

    if (enteredCode.length < _otpLength) {
      setState(() {
        _errorMessage = 'Please enter the complete 6-digit verification code.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    if (widget.onVerifyOtp != null) {
      widget.onVerifyOtp!(enteredCode);
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'OTP verification service is pending backend integration. No session created.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _handleSocialLogin(String provider) {
    if (widget.onSocialLogin != null) {
      widget.onSocialLogin!(provider);
      return;
    }
    final selected = SocialSignInProvider.values.firstWhere(
      (item) => item.label == provider,
    );
    signInWithSocialProvider(context, selected);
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
                  child: SingleChildScrollView(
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
                                color: AppColors.border.withValues(alpha: 0.8),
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

                        // Heading: Welcome Back!
                        const Text(
                          'Welcome Back!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.darkNavy,
                            fontSize: 27.0,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            letterSpacing: -0.4,
                          ),
                        ),

                        const SizedBox(height: 4.0),

                        // Subtitle: Log in with your phone number
                        const Text(
                          'Log in with your phone number',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // Mode Selector (Rounded Segmented Control)
                        _buildMethodSelector(),

                        const SizedBox(height: AppSpacing.lg),

                        // Verification Code Section Heading & Dynamic Phone Display
                        _buildVerificationHeader(),

                        const SizedBox(height: AppSpacing.md),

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

                        const SizedBox(height: AppSpacing.lg),

                        // Primary Action: Verify OTP Button
                        _buildVerifyOtpButton(),

                        const SizedBox(height: AppSpacing.md),

                        // Resend Countdown & Change Number Row
                        _buildResendAndChangeNumberRow(),

                        const SizedBox(height: AppSpacing.xl),

                        // Social Login Divider: or continue with
                        _buildSocialDivider(),

                        const SizedBox(height: AppSpacing.md),

                        // Social Providers: Google & Apple
                        _buildSocialButtons(),

                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Rounded segmented control switching between "Email / Phone" and "Phone OTP".
  /// On Screen 04, "Phone OTP" is selected and active.
  Widget _buildMethodSelector() {
    return Container(
      height: 48.0,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF1F8),
        borderRadius: BorderRadius.circular(999.0),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.6),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          // Inactive tab: Email / Phone
          Expanded(
            child: GestureDetector(
              onTap: _handleEmailPhone,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999.0),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Email / Phone',
                  style: TextStyle(
                    color: AppColors.darkNavy,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // Active tab: Phone OTP
          Expanded(
            child: Container(
              height: double.infinity,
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
                    color: const Color(0xFF28669E).withValues(alpha: 0.25),
                    blurRadius: 8.0,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                'Phone OTP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Verification Code heading and dynamic phone number subtitle.
  Widget _buildVerificationHeader() {
    final formattedPhone = OtpVerificationScreen.formatPhoneNumber(
      widget.phoneNumber,
    );

    return Column(
      children: [
        const Text(
          'Verification Code',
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
              const TextSpan(text: 'Sent to '),
              TextSpan(
                text: formattedPhone,
                style: const TextStyle(
                  color: AppColors.darkNavy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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
        final bool hasFocus = _focusNodes[index].hasFocus;
        final bool hasError = _errorMessage != null;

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
                color: hasError
                    ? AppColors.error
                    : (hasFocus
                        ? AppColors.actionBlue
                        : const Color(0xFFD4DFEB)),
                width: (hasFocus || hasError) ? 1.8 : 1.2,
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
                key: Key('otp_cell_$index'),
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

  /// Full-width primary gradient button to verify the entered OTP.
  Widget _buildVerifyOtpButton() {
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
          onTap: _handleVerifyOtp,
          borderRadius: BorderRadius.circular(999.0),
          child: const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Verify OTP',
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
    );
  }

  /// Row with Resend Countdown on the left and Change Number on the right.
  Widget _buildResendAndChangeNumberRow() {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppSpacing.xs,
        children: [
          // Left: Resend timer countdown or Resend OTP button
          _secondsRemaining > 0
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      AppAssets.otpResendIcon,
                      width: 16.0,
                      height: 16.0,
                      color: AppColors.secondaryText,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(
                        Icons.sync_rounded,
                        size: 16.0,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    const Text(
                      'Resend in ',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      _formattedCountdown,
                      style: const TextStyle(
                        color: AppColors.orange,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              : GestureDetector(
                  onTap: _handleResend,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        size: 16.0,
                        color: AppColors.actionBlue,
                      ),
                      SizedBox(width: 4.0),
                      Text(
                        'Resend OTP',
                        style: TextStyle(
                          color: AppColors.actionBlue,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

          // Right: Change Number text link
          GestureDetector(
            onTap: _handleChangeNumber,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
              child: Text(
                'Change Number',
                style: TextStyle(
                  color: AppColors.actionBlue,
                  fontSize: 13.5,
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

  /// Horizontal divider with centered "or continue with" text.
  Widget _buildSocialDivider() {
    return const Row(
      children: [
        Expanded(
          child: Divider(
            color: AppColors.border,
            thickness: 1.0,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            'or continue with',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: AppColors.border,
            thickness: 1.0,
          ),
        ),
      ],
    );
  }

  /// Social sign-in options for Google and Apple.
  Widget _buildSocialButtons() {
    return Row(
      children: [
        Expanded(
          // Web: Google's official "Sign in with Google" button (ID token).
          child: kIsWeb && PlatformSocialCredentialSource.isGoogleConfigured
              ? const GoogleWebSignInButton()
              : _buildSocialButton(
                  label: 'Google',
                  iconAsset: AppAssets.loginGoogleIcon,
                  onTap: () => _handleSocialLogin('Google'),
                ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _buildSocialButton(
            label: 'Facebook',
            iconAsset: AppAssets.loginFacebookIcon,
            onTap: () => _handleSocialLogin('Facebook'),
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton({
    required String label,
    required String iconAsset,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 50.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08173B60),
            blurRadius: 8.0,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                iconAsset,
                width: 20.0,
                height: 20.0,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8.0),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
