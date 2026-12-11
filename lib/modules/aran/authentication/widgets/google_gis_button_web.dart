import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as gsi;

/// Google's official "Sign in with Google" button (Google Identity Services).
/// Clicking it signs the user in with Google and delivers an ID token through
/// `GoogleSignIn.instance.authenticationEvents`.
Widget renderOfficialGoogleButton(double width) => gsi.renderButton(
  configuration: gsi.GSIButtonConfiguration(
    type: gsi.GSIButtonType.standard,
    theme: gsi.GSIButtonTheme.outline,
    size: gsi.GSIButtonSize.large,
    text: gsi.GSIButtonText.signinWith,
    shape: gsi.GSIButtonShape.pill,
    logoAlignment: gsi.GSIButtonLogoAlignment.center,
    minimumWidth: width,
  ),
);
