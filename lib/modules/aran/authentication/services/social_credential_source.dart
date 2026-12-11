import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Sign-in providers the app offers besides email/password.
enum SocialSignInProvider {
  google('google', 'Google'),
  facebook('facebook', 'Facebook');

  const SocialSignInProvider(this.apiName, this.label);

  /// Value sent to `POST /api/auth/external`.
  final String apiName;
  final String label;
}

/// The user closed the Google / Facebook window without finishing.
class SocialSignInCancelled implements Exception {
  const SocialSignInCancelled();
}

/// The provider is not set up in this build (no client id / app id).
class SocialSignInNotConfigured implements Exception {
  const SocialSignInNotConfigured(this.provider);
  final SocialSignInProvider provider;
}

/// The provider's SDK failed for a reason other than cancellation.
class SocialSignInFailed implements Exception {
  const SocialSignInFailed(this.provider, [this.detail]);
  final SocialSignInProvider provider;
  final String? detail;
}

/// Gets a token from Google or Facebook that the Aran server can verify.
abstract class SocialCredentialSource {
  Future<String> obtainToken(SocialSignInProvider provider);
}

final socialCredentialSourceProvider = Provider<SocialCredentialSource>(
  (ref) => PlatformSocialCredentialSource(),
);

/// Uses the Google and Facebook SDKs. Configure at build time:
///
/// ```
/// --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
/// --dart-define=GOOGLE_IOS_CLIENT_ID=yyyy.apps.googleusercontent.com   (iOS only)
/// --dart-define=FACEBOOK_APP_ID=1234567890
/// ```
class PlatformSocialCredentialSource implements SocialCredentialSource {
  // Public client IDs (not secrets) default to the team's ARAN project so a
  // plain `flutter run` shows working social buttons.
  static const _googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '1028324413381-fftbfjen4fs9q9ha437s5jl88jnh469g.apps.googleusercontent.com',
  );
  static const _googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const _facebookAppId = String.fromEnvironment(
    'FACEBOOK_APP_ID',
    defaultValue: '1167946508954962',
  );

  static Future<void>? _googleReady;
  static Future<void>? _facebookReady;

  /// Whether this build has a Google web client id.
  static bool get isGoogleConfigured => _googleWebClientId.isNotEmpty;

  /// Initializes Google sign-in once (the web button needs this first).
  static Future<void> ensureGoogleReady() =>
      PlatformSocialCredentialSource()._initGoogle();

  @override
  Future<String> obtainToken(SocialSignInProvider provider) => switch (provider) {
    SocialSignInProvider.google => _google(),
    SocialSignInProvider.facebook => _facebook(),
  };

  Future<void> _initGoogle() => _googleReady ??= () async {
    final isIos = defaultTargetPlatform == TargetPlatform.iOS && !kIsWeb;
    await GoogleSignIn.instance.initialize(
      // The web client id is the web `clientId`, and the audience of the ID
      // token that Android/iOS send to our server.
      clientId: kIsWeb
          ? _googleWebClientId
          : (isIos && _googleIosClientId.isNotEmpty ? _googleIosClientId : null),
      serverClientId: kIsWeb ? null : _googleWebClientId,
    );
  }();

  Future<String> _google() async {
    if (_googleWebClientId.isEmpty) {
      throw const SocialSignInNotConfigured(SocialSignInProvider.google);
    }
    try {
      await _initGoogle();
      final google = GoogleSignIn.instance;
      if (google.supportsAuthenticate()) {
        // Android / iOS: an ID token that the server checks against Google's keys.
        final account = await google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw const SocialSignInFailed(SocialSignInProvider.google, 'no id token');
        }
        return idToken;
      }
      // Web: sign-in happens only through Google's official button
      // (GoogleWebSignInButton), which delivers an ID token.
      throw const SocialSignInFailed(
        SocialSignInProvider.google,
        'use the Sign in with Google button',
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const SocialSignInCancelled();
      }
      throw SocialSignInFailed(SocialSignInProvider.google, error.description);
    }
  }

  Future<void> _initFacebook() => _facebookReady ??= () async {
    if (kIsWeb) {
      await FacebookAuth.instance.webAndDesktopInitialize(
        appId: _facebookAppId,
        cookie: true,
        xfbml: true,
        version: 'v21.0',
      );
    }
  }();

  Future<String> _facebook() async {
    if (_facebookAppId.isEmpty) {
      throw const SocialSignInNotConfigured(SocialSignInProvider.facebook);
    }
    try {
      await _initFacebook();
      final result = await FacebookAuth.instance.login(
        permissions: const ['email', 'public_profile'],
        // "enabled" returns a normal access token on iOS (not a limited one).
        loginTracking: LoginTracking.enabled,
      );
      switch (result.status) {
        case LoginStatus.success:
          final token = result.accessToken?.tokenString;
          if (token == null || token.isEmpty) {
            throw const SocialSignInFailed(SocialSignInProvider.facebook, 'no token');
          }
          return token;
        case LoginStatus.cancelled:
          throw const SocialSignInCancelled();
        case LoginStatus.operationInProgress:
          throw const SocialSignInCancelled();
        case LoginStatus.failed:
          throw SocialSignInFailed(SocialSignInProvider.facebook, result.message);
      }
    } on SocialSignInCancelled {
      rethrow;
    } on SocialSignInFailed {
      rethrow;
    } catch (error) {
      throw SocialSignInFailed(SocialSignInProvider.facebook, error.toString());
    }
  }
}
