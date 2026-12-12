import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// Screen: Change Password (Provider Preview)
///
/// Closely matches the reference design:
/// - Circular back button returning to Account Settings screen
/// - Centered/left header title "Change Password" with decorative top-right corner wave
/// - Large orange lock icon inside a rounded cream container with subtitle
/// - Current Password field with lock prefix and toggleable eye icon
/// - New Password field with policy validation (8+ chars, letter, number, special char)
/// - Confirm New Password field with matching validation
/// - All 3 eye visibility icons operate independently
/// - Light-blue password info card explaining policy
/// - Full-width "Update Password" orange-to-gold gradient button
/// - Safe preview notice without changing credentials or storing plaintext
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);
  static const Color _errorRed = Color(0xFFEF4444);

  final TextEditingController _currentPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  String? _currentError;
  String? _newError;
  String? _confirmError;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isPasswordPolicyMet(String password) {
    if (password.length < 8) return false;
    final hasLetter = RegExp(r'[a-zA-Z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecial = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password);
    return hasLetter && hasNumber && hasSpecial;
  }

  bool _isSaving = false;

  Future<void> _handleUpdatePassword() async {
    if (_isSaving) return;
    final l10n = NearFixLocalizations.of(context);
    setState(() {
      _currentError = null;
      _newError = null;
      _confirmError = null;
    });

    final currentPass = _currentPasswordController.text;
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    bool hasError = false;

    // 1. Current Password validation
    if (currentPass.isEmpty) {
      setState(() {
        _currentError = l10n.errEnterCurrentPassword;
      });
      hasError = true;
    }

    // 2. New Password validation
    if (newPass.isEmpty) {
      setState(() {
        _newError = l10n.errEnterNewPassword;
      });
      hasError = true;
    } else if (!_isPasswordPolicyMet(newPass)) {
      setState(() {
        _newError = l10n.passwordPolicyInfo;
      });
      hasError = true;
    } else if (currentPass.isNotEmpty && newPass == currentPass) {
      setState(() {
        _newError = l10n.errNewPasswordDifferent;
      });
      hasError = true;
    }

    // 3. Confirm Password validation
    if (confirmPass.isEmpty) {
      setState(() {
        _confirmError = l10n.errConfirmNewPassword;
      });
      hasError = true;
    } else if (newPass.isNotEmpty && confirmPass != newPass) {
      setState(() {
        _confirmError = l10n.errPasswordsDoNotMatch;
      });
      hasError = true;
    }

    if (hasError) return;

    // Save on the account (PUT /api/profiles/me/password).
    setState(() => _isSaving = true);
    String message;
    var saved = false;
    try {
      await ProviderScope.containerOf(context, listen: false)
          .read(apiClientProvider)
          .put<void>(
            '/profiles/me/password',
            requiresAuth: true,
            data: {'currentPassword': currentPass, 'newPassword': newPass},
          );
      saved = true;
      message = 'Password updated successfully.';
    } on AppException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Unable to update password. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (saved) {
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      } else if (message.toLowerCase().contains('current password')) {
        _currentError = message;
      }
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _darkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: _offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Decorative orange-to-gold wave in the top-right corner
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 170,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ChangePasswordCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(context, l10n),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildLockHero(l10n),
                              const SizedBox(height: 24),
                              _buildPasswordField(
                                label: l10n.currentPassword,
                                hintText: l10n.currentPasswordHint,
                                controller: _currentPasswordController,
                                obscureText: _obscureCurrent,
                                errorText: _currentError,
                                onToggleVisibility: () {
                                  setState(() {
                                    _obscureCurrent = !_obscureCurrent;
                                  });
                                },
                                onChanged: (val) {
                                  if (_currentError != null) {
                                    setState(() => _currentError = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 18),
                              _buildPasswordField(
                                label: l10n.newPassword,
                                hintText: l10n.newPasswordHint,
                                controller: _newPasswordController,
                                obscureText: _obscureNew,
                                errorText: _newError,
                                onToggleVisibility: () {
                                  setState(() {
                                    _obscureNew = !_obscureNew;
                                  });
                                },
                                onChanged: (val) {
                                  if (_newError != null) {
                                    setState(() => _newError = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 18),
                              _buildPasswordField(
                                label: l10n.confirmNewPassword,
                                hintText: l10n.confirmNewPasswordHint,
                                controller: _confirmPasswordController,
                                obscureText: _obscureConfirm,
                                errorText: _confirmError,
                                onToggleVisibility: () {
                                  setState(() {
                                    _obscureConfirm = !_obscureConfirm;
                                  });
                                },
                                onChanged: (val) {
                                  if (_confirmError != null) {
                                    setState(() => _confirmError = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 20),
                              _buildInfoCard(l10n),
                              const SizedBox(height: 28),
                              _buildUpdatePasswordButton(context, l10n),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              borderRadius: 21,
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF5EB),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: _darkNavy,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              l10n.changePassword,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: _darkNavy,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockHero(NearFixLocalizations l10n) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5EB),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(
            child: Icon(
              Icons.lock_outline_rounded,
              color: _primaryOrange,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.changePasswordSubtitle,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: _darkNavy,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hintText,
    required TextEditingController controller,
    required bool obscureText,
    required String? errorText,
    required VoidCallback onToggleVisibility,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: _darkNavy,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: errorText != null ? _errorRed : const Color(0xFFE2E8F0),
              width: errorText != null ? 1.5 : 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06161B35),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                color: _darkNavy,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscureText,
                  // No browser autofill of the saved password.
                  autofillHints: const [AutofillHints.newPassword],
                  enableSuggestions: false,
                  autocorrect: false,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _darkNavy,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    hintText: hintText,
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onChanged: onChanged,
                ),
              ),
              IconButton(
                icon: Icon(
                  obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _slateGrey,
                  size: 20,
                ),
                splashRadius: 20,
                onPressed: onToggleVisibility,
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorText,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _errorRed,
                height: 1.3,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEBF5FE),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF0284C7),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.passwordPolicyInfo,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _darkNavy,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdatePasswordButton(BuildContext context, NearFixLocalizations l10n) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: _handleUpdatePassword,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_primaryOrange, _goldenYellow],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _primaryOrange.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            l10n.updatePassword,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _ChangePasswordCornerWavePainter extends CustomPainter {
  const _ChangePasswordCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Wave
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x52FEBA35),
          Color(0x24FDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.15, 0)
      ..cubicTo(
        size.width * 0.40,
        size.height * 0.35,
        size.width * 0.55,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x4AFE5800),
          Color(0x22FEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.32, 0)
      ..cubicTo(
        size.width * 0.50,
        size.height * 0.42,
        size.width * 0.65,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
