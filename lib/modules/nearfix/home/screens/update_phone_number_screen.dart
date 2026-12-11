import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// Screen: Update Phone Number (Provider Preview)
///
/// Closely matches the reference design:
/// - Circular back button returning to Account Settings screen
/// - Centered/left header title "Update Phone Number" with decorative top-right corner wave
/// - Large orange phone icon inside a rounded cream container with subtitle "Change your contact number"
/// - Read-only "Current Phone Number" container showing "+94 77 123 4567" or verified provider number
/// - White rounded input container for "New Phone Number" with dark navy phone icon and mobile keyboard
/// - Sri Lankan mobile number normalization and validation
/// - Full-width "Update Number" orange-to-gold gradient button
/// - Safe preview notice without altering verified credentials or faking OTP verification
class UpdatePhoneNumberScreen extends StatefulWidget {
  final String? initialPhoneNumber;

  const UpdatePhoneNumberScreen({
    super.key,
    this.initialPhoneNumber,
  });

  @override
  State<UpdatePhoneNumberScreen> createState() => _UpdatePhoneNumberScreenState();
}

class _UpdatePhoneNumberScreenState extends State<UpdatePhoneNumberScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _errorRed = Color(0xFFEF4444);

  static const String _defaultPhone = '+94 77 123 4567';

  final TextEditingController _newPhoneController = TextEditingController();
  String? _phoneError;

  String? _livePhone;
  bool _isSaving = false;

  String get _currentPhone =>
      _livePhone ??
      widget.initialPhoneNumber ??
      (BookingRepository.isDemoMode ? _defaultPhone : '');

  @override
  void initState() {
    super.initState();
    _loadCurrentPhone();
  }

  /// The mobile number saved on the account (GET /api/profiles/me/contact).
  Future<void> _loadCurrentPhone() async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final response = await container
          .read(apiClientProvider)
          .get<Map<String, dynamic>>(
            '/profiles/me/contact',
            requiresAuth: true,
            decoder: (json) => json is Map
                ? Map<String, dynamic>.from(json)
                : const <String, dynamic>{},
          );
      final mobile = response.data?['mobileNumber']?.toString() ?? '';
      if (!mounted) return;
      setState(() => _livePhone = mobile.isEmpty ? '' : _formatPhone(mobile));
    } catch (_) {
      // Keep the screen usable if the number cannot be loaded.
    }
  }

  /// "+94771234567" -> "+94 77 123 4567".
  String _formatPhone(String raw) {
    final local = _normalizeSriLankanNumber(raw);
    if (local == null) return raw;
    return '+94 ${local.substring(0, 2)} ${local.substring(2, 5)} ${local.substring(5)}';
  }

  @override
  void dispose() {
    _newPhoneController.dispose();
    super.dispose();
  }

  /// Normalizes a Sri Lankan mobile number string to 9 digits starting with 7
  /// (e.g. "771234567"), or returns null if malformed.
  String? _normalizeSriLankanNumber(String raw) {
    final sanitized = raw.trim();
    if (sanitized.isEmpty) return null;

    // Check for disallowed characters (only digits, spaces, hyphens, plus, parens allowed)
    if (RegExp(r'[^\d\s\-\+\(\)]').hasMatch(sanitized)) {
      return null;
    }

    // Strip formatting characters
    String clean = sanitized.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Normalize country code and leading zero prefixes
    if (clean.startsWith('+94')) {
      clean = clean.substring(3);
    } else if (clean.startsWith('0094')) {
      clean = clean.substring(4);
    } else if (clean.startsWith('94') && clean.length == 11) {
      clean = clean.substring(2);
    } else if (clean.startsWith('0') && clean.length == 10) {
      clean = clean.substring(1);
    }

    // Valid Sri Lankan mobile numbers are 9 digits starting with 7 (e.g. 70-78)
    if (clean.length == 9 && RegExp(r'^7[0-9]\d{7}$').hasMatch(clean)) {
      return clean;
    }

    return null;
  }

  Future<void> _handleUpdatePhone() async {
    if (_isSaving) return;
    final l10n = NearFixLocalizations.of(context);
    setState(() {
      _phoneError = null;
    });

    // The +94 country code is fixed; the field holds the rest of the number.
    final typed = _newPhoneController.text.trim();
    final raw = typed.isEmpty ? '' : '+94$typed';

    // 1. Empty check
    if (raw.isEmpty) {
      setState(() {
        _phoneError = l10n.errEnterNewPhone;
      });
      return;
    }

    // 2. Validate format and structure
    final normalizedNew = _normalizeSriLankanNumber(raw);
    if (normalizedNew == null) {
      setState(() {
        _phoneError = l10n.errEnterValidSriLankanPhone;
      });
      return;
    }

    // 3. Reject identical new number
    final normalizedCurrent = _normalizeSriLankanNumber(_currentPhone);
    if (normalizedCurrent != null && normalizedNew == normalizedCurrent) {
      setState(() {
        _phoneError = l10n.errNewPhoneDifferent;
      });
      return;
    }

    // 4. Save on the account (PUT /api/profiles/me keeps the display name).
    setState(() => _isSaving = true);
    String message;
    var saved = false;
    try {
      final api = ProviderScope.containerOf(context, listen: false)
          .read(apiClientProvider);
      final profile = await api.get<Map<String, dynamic>>(
        '/profiles/me',
        requiresAuth: true,
        decoder: (json) => json is Map
            ? Map<String, dynamic>.from(json)
            : const <String, dynamic>{},
      );
      await api.put<Map<String, dynamic>>(
        '/profiles/me',
        requiresAuth: true,
        data: {
          'displayName': profile.data?['displayName']?.toString() ?? '',
          'mobileNumber': '+94$normalizedNew',
        },
        decoder: (json) => json is Map
            ? Map<String, dynamic>.from(json)
            : const <String, dynamic>{},
      );
      saved = true;
      message = 'Phone number updated successfully.';
    } catch (_) {
      message = 'Unable to update phone number. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (saved) {
        _livePhone = _formatPhone('+94$normalizedNew');
        _newPhoneController.clear();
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
                      painter: _UpdatePhoneCornerWavePainter(),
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
                              _buildPhoneHero(l10n),
                              const SizedBox(height: 28),
                              _buildCurrentPhoneSection(l10n),
                              const SizedBox(height: 20),
                              _buildNewPhoneSection(l10n),
                              const SizedBox(height: 32),
                              _buildUpdateNumberButton(context, l10n),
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
              l10n.updatePhoneNumber,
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

  Widget _buildPhoneHero(NearFixLocalizations l10n) {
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
              Icons.phone_outlined,
              color: _primaryOrange,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.updatePhoneNumberSubtitle,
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

  Widget _buildCurrentPhoneSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.currentPhoneNumber,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: _darkNavy,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              const Icon(
                Icons.phone_outlined,
                color: _darkNavy,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                _currentPhone,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _darkNavy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNewPhoneSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.newPhoneNumber,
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
              color: _phoneError != null ? _errorRed : const Color(0xFFE2E8F0),
              width: _phoneError != null ? 1.5 : 1,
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
                Icons.phone_outlined,
                color: _darkNavy,
                size: 20,
              ),
              const SizedBox(width: 10),
              const Text(
                '+94',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _darkNavy,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _newPhoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _darkNavy,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    hintText: '77 123 4567',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onChanged: (val) {
                    if (_phoneError != null) {
                      setState(() => _phoneError = null);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        if (_phoneError != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              _phoneError!,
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

  Widget _buildUpdateNumberButton(BuildContext context, NearFixLocalizations l10n) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: _handleUpdatePhone,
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
            l10n.updateNumber,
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
class _UpdatePhoneCornerWavePainter extends CustomPainter {
  const _UpdatePhoneCornerWavePainter();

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
