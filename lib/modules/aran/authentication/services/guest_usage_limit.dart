import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/routes/app_router.dart';

/// Guests may send SOS / help requests (combined) a limited number of times on
/// this device. After that they must register (or log in) to keep using them.
class GuestUsageLimit {
  GuestUsageLimit._();

  static const int maxUses = 3;
  static const String _prefKey = 'aran_guest_help_uses';

  static Future<int> usedCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_prefKey) ?? 0;
  }

  static Future<void> _recordUse() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefKey, (prefs.getInt(_prefKey) ?? 0) + 1);
  }

  /// True when the current session is a guest (not a registered sign-in).
  static bool isGuest(BuildContext context) {
    try {
      final state =
          ProviderScope.containerOf(context, listen: false)
              .read(authSessionServiceProvider)
              .state;
      return state.isGuest || !state.isAuthenticated;
    } catch (_) {
      return false;
    }
  }

  /// Call right before sending an SOS or help request. Registered users always
  /// pass. A guest passes (and uses one of [maxUses]) until the limit is
  /// reached; then a dialog asks them to register and this returns false.
  static Future<bool> consumeOrPrompt(BuildContext context) async {
    if (!isGuest(context)) return true;
    try {
      if (await usedCount() < maxUses) {
        await _recordUse();
        return true;
      }
    } catch (_) {
      // Storage unavailable: never block an emergency request because of it.
      return true;
    }
    if (!context.mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('guest_limit_dialog'),
        title: const Text('Please register to continue'),
        content: const Text(
          'As a guest you can send SOS and help requests $maxUses times. '
          'You have used them all. Register (or log in) to keep using ARAN.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              GoRouter.maybeOf(context)?.go(AppRoutes.login);
            },
            child: const Text('Log In'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              GoRouter.maybeOf(context)?.go(AppRoutes.register);
            },
            child: const Text('Register'),
          ),
        ],
      ),
    );
    return false;
  }
}
