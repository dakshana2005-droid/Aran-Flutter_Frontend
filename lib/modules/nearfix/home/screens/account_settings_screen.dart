import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import 'change_password_screen.dart';
import 'language_settings_screen.dart';
import 'notification_preferences_screen.dart';
import 'update_phone_number_screen.dart';

/// In-memory store for account settings preview state.
class DemoAccountSettingsStore {
  static String selectedLanguage = 'English';

  /// Reset the account settings state to initial preview defaults.
  static void reset() {
    selectedLanguage = 'English';
    NearFixLocaleNotifier.setLanguage('English');
  }
}

/// Screen: Account Settings (Provider Preview)
///
/// Closely matches the reference design:
/// - Circular back button returning to Provider Profile screen
/// - Centered/left header title "Account Settings" with decorative top-right corner wave
/// - Main card containing four vertically arranged clickable rows:
///   1. Change Password
///   2. Update Phone Number
///   3. Notification Preferences
///   4. Language (English / සිංහල / தமிழ்)
/// - Separate Logout card below with red icon and text
/// - Logout confirmation dialog ("Logout", "Are you sure you want to log out?", Cancel/Logout)
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);
  static const Color _logoutRed = Color(0xFFEF4444);

  bool _isNavigatingToChangePassword = false;
  bool _isNavigatingToUpdatePhone = false;
  bool _isNavigatingToNotificationPreferences = false;
  bool _isNavigatingToLanguage = false;

  Future<void> _openChangePassword() async {
    if (!mounted || _isNavigatingToChangePassword) return;
    _isNavigatingToChangePassword = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const ChangePasswordScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToChangePassword = false;
      }
    }
  }

  Future<void> _openUpdatePhoneNumber() async {
    if (!mounted || _isNavigatingToUpdatePhone) return;
    _isNavigatingToUpdatePhone = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const UpdatePhoneNumberScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToUpdatePhone = false;
      }
    }
  }

  Future<void> _openNotificationPreferences() async {
    if (!mounted || _isNavigatingToNotificationPreferences) return;
    _isNavigatingToNotificationPreferences = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const NotificationPreferencesScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToNotificationPreferences = false;
      }
    }
  }

  Future<void> _openLanguageSettings() async {
    if (!mounted || _isNavigatingToLanguage) return;
    _isNavigatingToLanguage = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const LanguageSettingsScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToLanguage = false;
      }
    }
  }

  Future<void> _showLogoutDialog() async {
    final l10n = NearFixLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            l10n.logoutConfirmationTitle,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _darkNavy,
              letterSpacing: -0.3,
            ),
          ),
          content: Text(
            l10n.logoutConfirmationMessage,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: _slateGrey,
              height: 1.35,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.cancel,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: _slateGrey,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                l10n.logout,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: _logoutRed,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true && mounted) {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        // Standalone preview does not have an application session.
      }
      final session = container?.read(authSessionServiceProvider);
      if (session != null && session.state.isAuthenticated) {
        await session.logout();
        if (!mounted) return;
        final router = GoRouter.maybeOf(context);
        if (router != null) context.go(AppRoutes.login);
        return;
      }
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkNavy,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            l10n.logoutPreviewNotice,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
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
                      painter: _AccountSettingsCornerWavePainter(),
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
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildMainSettingsCard(l10n),
                              const SizedBox(height: 18),
                              _buildLogoutCard(l10n),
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
              l10n.accountSettings,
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

  Widget _buildMainSettingsCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Row 1 — Change Password
          _buildSettingRow(
            icon: Icons.lock_outline_rounded,
            title: l10n.changePassword,
            subtitle: l10n.changePasswordSubtitle,
            isNavigation: true,
            onTap: _openChangePassword,
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 2 — Update Phone Number
          _buildSettingRow(
            icon: Icons.phone_outlined,
            title: l10n.updatePhoneNumber,
            subtitle: l10n.updatePhoneNumberSubtitle,
            isNavigation: true,
            onTap: _openUpdatePhoneNumber,
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 3 — Notification Preferences
          _buildSettingRow(
            icon: Icons.notifications_none_rounded,
            title: l10n.notificationPreferences,
            subtitle: l10n.notificationPreferencesSubtitle,
            isNavigation: true,
            onTap: _openNotificationPreferences,
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 4 — Language
          _buildSettingRow(
            icon: Icons.translate_rounded,
            title: l10n.language,
            subtitle: l10n.languageSubtitle,
            isNavigation: true,
            onTap: _openLanguageSettings,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isNavigation = false,
  }) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: isNavigation,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Soft cream icon container
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5EB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: _primaryOrange,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Title and Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: _darkNavy,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _slateGrey,
                    ),
                  ),
                ],
              ),
            ),

            // Right Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: _darkNavy,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: NearFixTapSpotlightTarget(
        borderRadius: 20,
        isNavigation: false,
        onTap: _showLogoutDialog,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Icon(
                    Icons.logout_rounded,
                    color: _logoutRed,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                l10n.logout,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _logoutRed,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _AccountSettingsCornerWavePainter extends CustomPainter {
  const _AccountSettingsCornerWavePainter();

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
