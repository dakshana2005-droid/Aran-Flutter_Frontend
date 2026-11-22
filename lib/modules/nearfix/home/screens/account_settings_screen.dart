import 'package:flutter/material.dart';

import '../widgets/nearfix_tap_spotlight.dart';
import 'change_password_screen.dart';
import 'update_phone_number_screen.dart';

/// In-memory store for account settings preview state.
class DemoAccountSettingsStore {
  static String selectedLanguage = 'English';

  /// Reset the account settings state to initial preview defaults.
  static void reset() {
    selectedLanguage = 'English';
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
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);
  static const Color _logoutRed = Color(0xFFEF4444);

  late String _currentLanguage;
  bool _isNavigatingToChangePassword = false;
  bool _isNavigatingToUpdatePhone = false;

  @override
  void initState() {
    super.initState();
    _currentLanguage = DemoAccountSettingsStore.selectedLanguage;
  }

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

  void _showNotice(String featureName) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _darkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          '$featureName: Not available in this preview',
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

  Future<void> _showLanguageDialog() async {
    String tempLanguage = _currentLanguage;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF5EB),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.translate_rounded,
                            color: _primaryOrange,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Language',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: _darkNavy,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Choose your app language',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _slateGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _buildLanguageOption(
                      title: 'English',
                      subtitle: null,
                      value: 'English',
                      groupValue: tempLanguage,
                      onChanged: (val) {
                        setDialogState(() => tempLanguage = val!);
                      },
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    _buildLanguageOption(
                      title: 'සිංහල',
                      subtitle: 'Sinhala',
                      value: 'සිංහල',
                      groupValue: tempLanguage,
                      onChanged: (val) {
                        setDialogState(() => tempLanguage = val!);
                      },
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    _buildLanguageOption(
                      title: 'தமிழ்',
                      subtitle: 'Tamil',
                      value: 'தமிழ்',
                      groupValue: tempLanguage,
                      onChanged: (val) {
                        setDialogState(() => tempLanguage = val!);
                      },
                    ),
                    const SizedBox(height: 18),
                    NearFixTapSpotlightTarget(
                      borderRadius: 14,
                      isNavigation: false,
                      onTap: () {
                        Navigator.of(dialogContext).pop(tempLanguage);
                      },
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_primaryOrange, _goldenYellow],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: _primaryOrange.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            'Save Language',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _slateGrey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        _currentLanguage = result;
        DemoAccountSettingsStore.selectedLanguage = result;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF16A34A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            'Language set to $result (Preview only)',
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

  Widget _buildLanguageOption({
    required String title,
    String? subtitle,
    required String value,
    required String groupValue,
    required ValueChanged<String?> onChanged,
  }) {
    final isSelected = value == groupValue;

    return InkWell(
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? _primaryOrange : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _primaryOrange,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Row(
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: _darkNavy,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      '($subtitle)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _slateGrey,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogoutDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _darkNavy,
              letterSpacing: -0.3,
            ),
          ),
          content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: _slateGrey,
              height: 1.35,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: _slateGrey,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Logout',
                style: TextStyle(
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
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkNavy,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: const Text(
            'Logout is not available in this preview.',
            style: TextStyle(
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
                      _buildHeader(context),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildMainSettingsCard(),
                              const SizedBox(height: 18),
                              _buildLogoutCard(),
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

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          Semantics(
            label: 'Back',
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
          const Expanded(
            child: Text(
              'Account Settings',
              style: TextStyle(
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

  Widget _buildMainSettingsCard() {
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
            title: 'Change Password',
            subtitle: 'Update your account password',
            isNavigation: true,
            onTap: _openChangePassword,
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 2 — Update Phone Number
          _buildSettingRow(
            icon: Icons.phone_outlined,
            title: 'Update Phone Number',
            subtitle: 'Change your contact number',
            isNavigation: true,
            onTap: _openUpdatePhoneNumber,
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 3 — Notification Preferences
          _buildSettingRow(
            icon: Icons.notifications_none_rounded,
            title: 'Notification Preferences',
            subtitle: 'Choose what updates to receive',
            onTap: () => _showNotice('Notification Preferences'),
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 4 — Language
          _buildSettingRow(
            icon: Icons.translate_rounded,
            title: 'Language',
            subtitle: 'English / සිංහල / தமிழ்',
            onTap: _showLanguageDialog,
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

  Widget _buildLogoutCard() {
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
              const Text(
                'Logout',
                style: TextStyle(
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
