import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../l10n/nearfix_localizations.dart';
import 'nearfix_tap_spotlight.dart';

/// Red "Logout" card shown on the Provider Profile screen.
///
/// Tapping it asks for confirmation; on confirm it ends the app session and
/// goes to the login screen. In a standalone preview (no session) it shows
/// the preview notice instead.
class ProviderLogoutCard extends StatelessWidget {
  const ProviderLogoutCard({super.key});

  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _slateGrey = Color(0xFF64748B);
  static const Color _logoutRed = Color(0xFFEF4444);

  Future<void> _showLogoutDialog(BuildContext context) async {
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

    if (confirm != true || !context.mounted) return;

    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      // Standalone preview does not have an application session.
    }
    final session = container?.read(authSessionServiceProvider);
    if (session != null && session.state.isAuthenticated) {
      await session.logout();
      if (!context.mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return Container(
      key: const Key('provider_profile_logout'),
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
        onTap: () => _showLogoutDialog(context),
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
