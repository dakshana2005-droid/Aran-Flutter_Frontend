import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../home/screens/aran_home_screen.dart';
import 'social_credential_source.dart';

/// Signs in with Google or Facebook from any auth screen.
///
/// 1. Gets a token from the provider's SDK.
/// 2. The Aran server verifies it and returns session tokens.
/// 3. Goes where password login goes: the home screen, or "verification
///    pending" when a provider application is still being reviewed.
///
/// Errors appear in a snackbar (they are not tied to one input box).
/// Returns `true` when the user was signed in.
///
/// [token] is a token the caller already has (the ID token from Google's
/// official web button); otherwise the provider's SDK is asked for one.
Future<bool> signInWithSocialProvider(
  BuildContext context,
  SocialSignInProvider provider, {
  String? token,
}) async {
  ProviderContainer container;
  try {
    container = ProviderScope.containerOf(context, listen: false);
  } catch (_) {
    _showMessage(context, '${provider.label} sign-in is not available here.');
    return false;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  final backdrop = _showSignInBackdrop(context, provider);
  try {
    return await _signIn(context, container, messenger, provider, token);
  } finally {
    if (backdrop != null && backdrop.mounted) backdrop.remove();
  }
}

/// Blurs the app while the Facebook account chooser (drawn by the browser)
/// is open. Tapping the blur removes it, so a dismissed chooser that never
/// reports back cannot leave the screen blocked.
OverlayEntry? _showSignInBackdrop(
  BuildContext context,
  SocialSignInProvider provider,
) {
  if (provider != SocialSignInProvider.facebook) return null;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return null;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: GestureDetector(
        key: const ValueKey('social_sign_in_backdrop'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (entry.mounted) entry.remove();
        },
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  return entry;
}

Future<bool> _signIn(
  BuildContext context,
  ProviderContainer container,
  ScaffoldMessengerState? messenger,
  SocialSignInProvider provider,
  String? givenToken,
) async {
  try {
    final token = givenToken ??
        await container.read(socialCredentialSourceProvider).obtainToken(provider);
    // Attaches the repository to the session service.
    container.read(authRepositoryProvider);
    final session = await container
        .read(authSessionServiceProvider)
        .loginExternal(provider: provider.apiName, token: token);
    if (!session.isAuthenticated) {
      _show(
        messenger,
        session.errorMessage ?? '${provider.label} sign-in could not be completed.',
      );
      return false;
    }
  } on SocialSignInCancelled {
    return false;
  } on SocialSignInNotConfigured {
    _show(messenger, '${provider.label} sign-in is not set up yet.');
    return false;
  } on SocialSignInFailed {
    _show(messenger, '${provider.label} sign-in failed. Please try again.');
    return false;
  } on AppException catch (error) {
    _show(messenger, error.message);
    return false;
  } catch (_) {
    _show(messenger, '${provider.label} sign-in failed. Please try again.');
    return false;
  }

  if (!context.mounted) return true;
  await _goAfterSignIn(context, container);
  return true;
}

Future<void> _goAfterSignIn(
  BuildContext context,
  ProviderContainer container,
) async {
  try {
    final status = await container
        .read(roleApplicationApiRepositoryProvider)
        .getProviderStatus();
    if (!context.mounted) return;
    if (status.applicationId != null &&
        !status.providerAccessEnabled &&
        (status.applicationStatus == 'Pending' ||
            status.applicationStatus == 'Approved')) {
      context.go(AppRoutes.verificationPending, extra: true);
      return;
    }
  } catch (_) {
    // A status lookup failure does not grant provider access.
  }
  if (!context.mounted) return;
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    context.go(AppRoutes.aranHome);
  } else {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AranHomeScreen()),
    );
  }
}

void _showMessage(BuildContext context, String message) =>
    _show(ScaffoldMessenger.maybeOf(context), message);

void _show(ScaffoldMessengerState? messenger, String message) {
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
}
