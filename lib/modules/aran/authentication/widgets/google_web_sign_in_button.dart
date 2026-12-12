import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/social_credential_source.dart';
import '../services/social_sign_in_flow.dart';
import 'google_gis_button_stub.dart'
    if (dart.library.js_interop) 'google_gis_button_web.dart';

/// Flutter Web only: Google's official "Sign in with Google" button.
///
/// Google Identity Services shows its own account chooser and returns an ID
/// token, which goes to `POST /api/auth/external`. The server checks its
/// signature, issuer, audience and expiry, and maps the account by Google's
/// stable subject id.
class GoogleWebSignInButton extends StatefulWidget {
  const GoogleWebSignInButton({super.key, this.height = 50.0});

  /// The slot height of the button it replaces (the GIS button is centered).
  final double height;

  @override
  State<GoogleWebSignInButton> createState() => _GoogleWebSignInButtonState();
}

class _GoogleWebSignInButtonState extends State<GoogleWebSignInButton> {
  /// Every mounted button hears each Google event; only the newest
  /// (the visible screen) acts on it, so one click signs in once.
  static final List<_GoogleWebSignInButtonState> _mounted = [];

  late final Future<void> _ready =
      PlatformSocialCredentialSource.ensureGoogleReady();
  StreamSubscription<GoogleSignInAuthenticationEvent>? _events;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _mounted.add(this);
    _ready.then((_) {
      if (!mounted) return;
      _events = GoogleSignIn.instance.authenticationEvents.listen(
        _onEvent,
        onError: _onError,
      );
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _mounted.remove(this);
    _events?.cancel();
    super.dispose();
  }

  bool get _isActive => _mounted.isNotEmpty && identical(_mounted.last, this);

  Future<void> _onEvent(GoogleSignInAuthenticationEvent event) async {
    if (!_isActive || !mounted || _busy) return;
    if (event is! GoogleSignInAuthenticationEventSignIn) return;
    final idToken = event.user.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      _show('Google sign-in failed. Please try again.');
      return;
    }
    _busy = true;
    try {
      final signedIn = await signInWithSocialProvider(
        context,
        SocialSignInProvider.google,
        token: idToken,
      );
      // Not signed in to ARAN (e.g. the email belongs to another account):
      // end the Google session too, so the next click starts fresh.
      if (!signedIn) unawaited(_signOutOfGoogle());
    } finally {
      _busy = false;
    }
  }

  void _onError(Object error) {
    if (!_isActive || !mounted) return;
    if (error is GoogleSignInException &&
        error.code == GoogleSignInExceptionCode.canceled) {
      return; // The user closed Google's window.
    }
    _show('Google sign-in failed. Please try again.');
  }

  Future<void> _signOutOfGoogle() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }

  void _show(String message) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
      );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done ||
              snapshot.hasError) {
            return const SizedBox.shrink();
          }
          return LayoutBuilder(
            builder: (context, constraints) => Center(
              key: const ValueKey('google_official_sign_in_button'),
              // GIS allows a button width of at most 400 px.
              child: renderOfficialGoogleButton(
                math.min(constraints.maxWidth, 400),
              ),
            ),
          );
        },
      ),
    );
  }
}
