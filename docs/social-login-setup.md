# Google and Facebook sign-in: setup

The code is finished. Sign-in works once you create the Google and Facebook
apps (both free) and give their ids to the app and the backend.

- Flutter reads three build-time values: `GOOGLE_WEB_CLIENT_ID`,
  `GOOGLE_IOS_CLIENT_ID` (iOS only) and `FACEBOOK_APP_ID`.
- The backend reads `ExternalLogin:GoogleClientIds`, `ExternalLogin:FacebookAppId`
  and `ExternalLogin:FacebookAppSecret`.

Until a value is set, the button shows "<Provider> sign-in is not set up yet."
The Facebook app **secret** goes only on the backend (never in the Flutter app).

## 1. Google

1. https://console.cloud.google.com → create a project.
2. **APIs & Services → OAuth consent screen**: External, app name, support email.
   Add your own Google account under *Test users* while testing.
3. **Credentials → Create credentials → OAuth client ID**:
   - **Web application**. Authorized JavaScript origins: `http://localhost:54321`
     (and your real web address later). Copy this **Web client ID**.
   - **Android**. Package name `com.example.aran`, plus the SHA-1 of your
     signing key (`cd android && ./gradlew signingReport`). Needed for Android only.
4. Run the app with the Web client ID:
   `flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com`
5. Backend: set `ExternalLogin__GoogleClientIds__0` (environment variable) to
   the same Web client ID. Do not edit appsettings.json with secrets.

## 2. Facebook

1. https://developers.facebook.com → My Apps → Create app → *Authenticate and
   request data from users with Facebook Login*.
2. Add the **Facebook Login** product. Valid OAuth redirect / web origins:
   `http://localhost:54321`.
3. **App settings → Basic**: copy the **App ID** and **App Secret**; add a
   Privacy Policy URL and a data-deletion URL; choose a category.
4. Run the app with `--dart-define=FACEBOOK_APP_ID=1234567890`.
5. Backend: `ExternalLogin__FacebookAppId` and `ExternalLogin__FacebookAppSecret`.
6. While the Facebook app is in *Development* mode only you and the people you
   add under *Roles* can sign in. Switch it to *Live* when ready.
7. Android only: add the Facebook SDK entries from the
   `flutter_facebook_auth` package README (`facebook_app_id` string and the
   manifest meta-data) using the same App ID and your *Client token*.

## 3. Backend

Apply the new migration (`20261210094158_AddUserExternalLogins`) to the
database and restart the API. Then `POST /api/auth/external` is available.

## How providers become providers

Signing in with Google or Facebook always creates / uses a normal user. To work
as a service provider the user opens *Account → Become a Service Provider*,
submits the application, and an admin approves it. After approval the same
Google/Facebook sign-in opens the provider dashboard.

## Rules enforced by the server

- Tokens are verified with Google / Facebook; the app never sends an email.
- A Google token links to an existing account with the same verified email.
  A Facebook sign-in never takes over an existing password account.
- Accounts without a verified email cannot be created.
- Admin accounts cannot sign in this way.
