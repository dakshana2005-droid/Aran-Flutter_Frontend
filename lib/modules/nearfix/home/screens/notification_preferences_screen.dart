import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// In-memory store for provider notification preferences preview state.
class DemoNotificationPreferencesStore {
  static bool jobUpdates = true;
  static bool messages = true;

  /// Update the notification preferences state.
  static void update({
    required bool newJobUpdates,
    required bool newMessages,
  }) {
    jobUpdates = newJobUpdates;
    messages = newMessages;
  }

  /// Reset to initial preview defaults.
  static void reset() {
    jobUpdates = true;
    messages = true;
  }
}

/// Screen: Notification Preferences (Provider Preview)
///
/// Displays exactly two notification preference options:
/// 1. Job Updates (Booking, quote and job status updates)
/// 2. Messages (Messages from customers)
///
/// Note: "Promotions & Tips" has been intentionally removed as requested.
class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);

  late bool _jobUpdates;
  late bool _messages;

  @override
  void initState() {
    super.initState();
    _jobUpdates = DemoNotificationPreferencesStore.jobUpdates;
    _messages = DemoNotificationPreferencesStore.messages;
  }

  void _handleSave() {
    final l10n = NearFixLocalizations.of(context);
    DemoNotificationPreferencesStore.update(
      newJobUpdates: _jobUpdates,
      newMessages: _messages,
    );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16A34A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.msgNotificationPreferencesSaved,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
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
                      painter: _NotificationPreferencesCornerWavePainter(),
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
                              _buildBellHero(l10n),
                              const SizedBox(height: 28),
                              _buildPreferencesCard(l10n),
                              const SizedBox(height: 32),
                              _buildSaveButton(context, l10n),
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
              l10n.notificationPreferences,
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

  Widget _buildBellHero(NearFixLocalizations l10n) {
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
              Icons.notifications_none_rounded,
              color: _primaryOrange,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.chooseUpdatesHero,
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

  Widget _buildPreferencesCard(NearFixLocalizations l10n) {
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
          // Row 1 — Job Updates
          _buildPreferenceRow(
            icon: Icons.calendar_today_outlined,
            title: l10n.jobUpdates,
            subtitle: l10n.jobUpdatesSubtitle,
            value: _jobUpdates,
            onChanged: (val) {
              setState(() => _jobUpdates = val);
            },
          ),
          const Divider(height: 1, indent: 72, color: Color(0xFFF1F5F9)),

          // Row 2 — Messages
          _buildPreferenceRow(
            icon: Icons.chat_bubble_outline_rounded,
            title: l10n.messages,
            subtitle: l10n.messagesSubtitle,
            value: _messages,
            onChanged: (val) {
              setState(() => _messages = val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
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

          // Title & Subtitle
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

          // Toggle Switch
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: _primaryOrange,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFCBD5E1),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context, NearFixLocalizations l10n) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: _handleSave,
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
            l10n.savePreferences,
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
class _NotificationPreferencesCornerWavePainter extends CustomPainter {
  const _NotificationPreferencesCornerWavePainter();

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
