import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/volunteer_registration_l10n.dart';

/// Verification outcome returned by an email OTP verification handler.
enum VolunteerOtpStatus { verified, invalid, expired }

class VolunteerOtpVerificationResult {
  final VolunteerOtpStatus status;
  final String? errorMessage;

  const VolunteerOtpVerificationResult._(this.status, [this.errorMessage]);

  const VolunteerOtpVerificationResult.verified()
    : this._(VolunteerOtpStatus.verified);

  const VolunteerOtpVerificationResult.invalid([String? message])
    : this._(VolunteerOtpStatus.invalid, message);

  const VolunteerOtpVerificationResult.expired([String? message])
    : this._(VolunteerOtpStatus.expired, message);

  bool get isVerified => status == VolunteerOtpStatus.verified;
}

/// Opens the approved Volunteer_02 Email OTP Verification modal dialog.
///
/// Returns `true` strictly when [onVerifyOtp] confirms valid verification;
/// returns `false` if dismissed via the close button, barrier, or back action.
Future<bool> showVolunteerEmailOtpDialog({
  required BuildContext context,
  required VolunteerRegistrationL10n l10n,
  required String maskedEmail,
  required Future<VolunteerOtpVerificationResult> Function(String otp)
  onVerifyOtp,
  required Future<bool> Function() onResendOtp,
  int resendCooldownSeconds = 60,
  Duration otpValidityDuration = const Duration(minutes: 5),
  DateTime Function()? nowProvider,
}) async {
  final verified = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0x6B06152B),
    builder: (dialogContext) => VolunteerEmailOtpDialog(
      l10n: l10n,
      maskedEmail: maskedEmail,
      onVerifyOtp: onVerifyOtp,
      onResendOtp: onResendOtp,
      resendCooldownSeconds: resendCooldownSeconds,
      otpValidityDuration: otpValidityDuration,
      nowProvider: nowProvider,
    ),
  );
  return verified == true;
}

/// Reusable Volunteer_02 Email OTP Verification popup widget.
///
/// Follows the approved Volunteer_02 reference layout:
/// - Centered `EMAIL VERIFICATION` eyebrow with top-right close (X) icon.
/// - `Check your inbox`, instruction subtext, and bold masked email.
/// - Six discrete numeric OTP boxes with teal focus border, auto-advance,
///   backspace navigation, and 6-digit paste support.
/// - Full-width pill `Verify` button disabled until 6 digits are entered.
/// - `Resend code in 0:59 · Expires in 5 min` footer with 60s countdown
///   and 5-minute OTP validity enforcement.
class VolunteerEmailOtpDialog extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final String maskedEmail;
  final Future<VolunteerOtpVerificationResult> Function(String otp) onVerifyOtp;
  final Future<bool> Function() onResendOtp;
  final int resendCooldownSeconds;
  final Duration otpValidityDuration;
  final DateTime Function()? nowProvider;

  const VolunteerEmailOtpDialog({
    super.key,
    required this.l10n,
    required this.maskedEmail,
    required this.onVerifyOtp,
    required this.onResendOtp,
    this.resendCooldownSeconds = 60,
    this.otpValidityDuration = const Duration(minutes: 5),
    this.nowProvider,
  });

  @override
  State<VolunteerEmailOtpDialog> createState() =>
      _VolunteerEmailOtpDialogState();
}

class _VolunteerEmailOtpDialogState extends State<VolunteerEmailOtpDialog> {
  static const int _otpLength = 6;
  static const Color _navy = Color(0xFF0A2248);
  static const Color _accentTeal = Color(0xFF007671);
  static const Color _focusTeal = Color(0xFF00ACA5);
  static const Color _mutedSlate = Color(0xFF5D6C7D);
  static const Color _boxBorder = Color(0xFFD6DFE8);
  static const Color _disabledButtonBg = Color(0xFFE5EAEE);
  static const Color _disabledButtonFg = Color(0xFF697888);
  static const Color _errorRed = Color(0xFFDC2626);
  static const Color _errorBg = Color(0xFFFEEEEE);
  static const Color _errorInk = Color(0xFF991B1B);

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _countdownTimer;
  late int _secondsRemaining;
  late DateTime _otpExpiresAt;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _errorMessage;

  DateTime _now() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, _createFocusNode);
    _otpExpiresAt = _now().add(widget.otpValidityDuration);
    _startCountdown();
  }

  FocusNode _createFocusNode(int index) {
    final node = FocusNode(
      onKeyEvent: (focusNode, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            _controllers[index].text.isEmpty &&
            index > 0) {
          _controllers[index - 1].clear();
          _focusNodes[index - 1].requestFocus();
          setState(() {
            _errorMessage = null;
          });
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
    );
    node.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    return node;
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
    _secondsRemaining = widget.resendCooldownSeconds;
    if (_secondsRemaining <= 0) return;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
        });
      } else {
        setState(() {
          _secondsRemaining -= 1;
        });
      }
    });
  }

  String get _enteredCode => _controllers.map((c) => c.text).join();

  bool get _isComplete => _enteredCode.length == _otpLength;

  String _formatCountdown(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _applyPastedDigits(String rawDigits, int startIndex) {
    final digits = rawDigits.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;

    final offset = digits.length >= _otpLength ? 0 : startIndex;
    for (int i = 0; i < digits.length && (offset + i) < _otpLength; i++) {
      _controllers[offset + i].text = digits[i];
    }

    final nextIndex = offset + digits.length;
    if (nextIndex >= _otpLength) {
      _focusNodes[_otpLength - 1].requestFocus();
    } else {
      _focusNodes[nextIndex].requestFocus();
    }
  }

  void _handleDigitChanged(String value, int index) {
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    setState(() {
      _errorMessage = null;
    });

    if (digitsOnly.isEmpty) {
      _controllers[index].clear();
      return;
    }

    if (digitsOnly.length > 1) {
      if (index == _otpLength - 1 && digitsOnly.length == 2) {
        final replacement = digitsOnly.substring(digitsOnly.length - 1);
        _controllers[index].text = replacement;
        _controllers[index].selection = const TextSelection.collapsed(
          offset: 1,
        );
      } else {
        _applyPastedDigits(digitsOnly, index);
      }
      return;
    }

    if (_controllers[index].text != digitsOnly) {
      _controllers[index].text = digitsOnly;
    }
    _controllers[index].selection = const TextSelection.collapsed(offset: 1);

    if (index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
  }

  Future<void> _handleVerify() async {
    if (!_isComplete || _isSubmitting) return;

    if (_now().isAfter(_otpExpiresAt)) {
      setState(() {
        _errorMessage = widget.l10n.expiredOtpError;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final result = await widget.onVerifyOtp(_enteredCode);
    if (!mounted) return;

    if (result.isVerified) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorMessage = result.status == VolunteerOtpStatus.expired
          ? (result.errorMessage ?? widget.l10n.expiredOtpError)
          : (result.errorMessage ?? widget.l10n.invalidOtpError);
    });
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0 || _isResending || _isSubmitting) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    final resent = await widget.onResendOtp();
    if (!mounted) return;

    if (resent) {
      for (final controller in _controllers) {
        controller.clear();
      }
      _otpExpiresAt = _now().add(widget.otpValidityDuration);
      setState(() {
        _isResending = false;
      });
      _startCountdown();
      _focusNodes.first.requestFocus();
    } else {
      setState(() {
        _isResending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final canVerify = _isComplete && !_isSubmitting;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF06152B).withValues(alpha: 0.2),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top row: centered EMAIL VERIFICATION + top-right close (X)
                SizedBox(
                  height: 28,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          l10n.emailVerificationEyebrow,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _accentTeal,
                            ),
                            englishLetterSpacing: 1.0,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Semantics(
                          button: true,
                          label: l10n.closeTooltip,
                          child: Tooltip(
                            message: l10n.closeTooltip,
                            child: InkWell(
                              key: const Key('volunteer_otp_close_button'),
                              onTap: () => Navigator.of(context).pop(false),
                              borderRadius: BorderRadius.circular(14),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Heading: Check your inbox
                Text(
                  l10n.checkYourInboxTitle,
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                      height: 1.2,
                    ),
                    englishLetterSpacing: -0.3,
                  ),
                ),

                const SizedBox(height: 6),

                // Subtitle & masked registered email
                Text(
                  l10n.enter6DigitCodeSubtitle,
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: _mutedSlate,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.maskedEmail,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),

                const SizedBox(height: 20),

                // Six individual numeric OTP boxes
                LayoutBuilder(
                  builder: (context, constraints) {
                    final gap = constraints.maxWidth < 280 ? 6.0 : 8.0;
                    final boxWidth =
                        ((constraints.maxWidth - (gap * (_otpLength - 1))) /
                                _otpLength)
                            .clamp(34.0, 52.0);
                    final boxHeight = (boxWidth * 1.18).clamp(46.0, 56.0);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _otpLength; i++) ...[
                          if (i > 0) SizedBox(width: gap),
                          _buildOtpBox(i, width: boxWidth, height: boxHeight),
                        ],
                      ],
                    );
                  },
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorMessage!,
                    key: const Key('volunteer_otp_error_text'),
                    textAlign: TextAlign.center,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _errorRed,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Full-width pill Verify button
                SizedBox(
                  height: 48,
                  child: Material(
                    color: canVerify ? _accentTeal : _disabledButtonBg,
                    borderRadius: BorderRadius.circular(999),
                    elevation: canVerify ? 3 : 0,
                    shadowColor: _accentTeal.withValues(alpha: 0.35),
                    child: InkWell(
                      key: const Key('volunteer_otp_verify_button'),
                      onTap: canVerify ? _handleVerify : null,
                      borderRadius: BorderRadius.circular(999),
                      child: Center(
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Text(
                                l10n.verifyButtonLabel,
                                style: l10n.applyStyle(
                                  TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: canVerify
                                        ? Colors.white
                                        : _disabledButtonFg,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Resend countdown & expiry footer
                _buildFooterRow(l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(
    int index, {
    required double width,
    required double height,
  }) {
    final isFocused = _focusNodes[index].hasFocus;
    final hasError = _errorMessage != null;
    final fillColor = hasError ? _errorBg : Colors.white;
    final borderColor = hasError
        ? _errorRed
        : (isFocused ? _focusTeal : _boxBorder);
    final borderWidth = (hasError || isFocused) ? 1.6 : 1.2;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _isSubmitting ? null : () => _focusNodes[index].requestFocus(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: borderWidth,
          ),
          boxShadow: isFocused && !hasError
              ? const [
                  BoxShadow(
                    color: Color(0x3300ACA5),
                    blurRadius: 0,
                    spreadRadius: 2.0,
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Center(
          child: TextField(
            key: Key('volunteer_otp_box_$index'),
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            enabled: !_isSubmitting,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            cursorColor: _accentTeal,
            textInputAction: index < _otpLength - 1
                ? TextInputAction.next
                : TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_otpLength),
            ],
            style: TextStyle(
              fontSize: width < 40 ? 18 : 20,
              fontWeight: FontWeight.w800,
              color: hasError ? _errorInk : _navy,
              height: 1.1,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              filled: false,
              fillColor: Colors.transparent,
              counterText: '',
              contentPadding: EdgeInsets.zero,
              isCollapsed: true,
            ),
            onChanged: (value) => _handleDigitChanged(value, index),
            onSubmitted: (_) {
              if (_isComplete) {
                _handleVerify();
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFooterRow(VolunteerRegistrationL10n l10n) {
    if (_secondsRemaining > 0) {
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.resendCodeInPrefix,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: _mutedSlate,
              ),
            ),
          ),
          Text(
            _formatCountdown(_secondsRemaining),
            key: const Key('volunteer_otp_countdown_text'),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          Text(
            l10n.expiresInFiveMinSuffix,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: _mutedSlate,
              ),
            ),
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        InkWell(
          key: const Key('volunteer_otp_resend_button'),
          onTap: _isResending ? null : _handleResend,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Text(
              l10n.resendCodeActionLabel,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _accentTeal,
                  decoration: TextDecoration.underline,
                  decorationColor: _accentTeal,
                ),
              ),
            ),
          ),
        ),
        Text(
          l10n.expiresInFiveMinSuffix,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: _mutedSlate,
            ),
          ),
        ),
      ],
    );
  }
}
