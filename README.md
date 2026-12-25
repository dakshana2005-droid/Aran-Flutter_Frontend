<img src="./aran-banner.svg" width="100%" alt="Aran mobile app: the Flutter app and the Angular admin panel call an ASP.NET Core API, which saves to PostgreSQL and sends SOS messages by SMS. This repository is the Flutter app.">

# Aran mobile app

Aran is an app with two sides. People use it to book home services such as repairs, and to ask for help in a disaster. This repository is the Flutter app for customers, service providers and volunteers.

| Repository | What it is |
| --- | --- |
| **Aran-Flutter_Frontend** (this one) | Mobile app |
| [Aran-Backend](https://github.com/anojanselvarathinam/Aran-Backend) | ASP.NET Core API |
| [Aran-Angular-Frontend](https://github.com/anojanselvarathinam/Aran-Angular-Frontend) | Admin panel |

## What you can do in the app

**NearFix, for home services**

- Find a provider, book, and follow the job
- Approve the quotation, pay and rate the work
- Providers apply for approval, answer bookings and see their earnings

**RescueLink, for disasters**

- Send an SOS with your location and a voice note
- Find shelters and read disaster updates
- Donate, or ask for relief supplies
- Volunteer: take a task, pick up supplies and confirm the delivery

**In both**

- English, Tamil and Sinhala
- A chatbot that uses Gemini online and set rules offline

On Android, the app can also send an SOS as a text message from your own SIM card.

## Built with

- Flutter and Dart
- Riverpod for state, GoRouter for navigation, Dio for API calls
- flutter_map for maps, and secure storage for the login session
- Camera, voice recording, location and QR scanning

## Run it on your computer

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.47 or newer.

```bash
git clone https://github.com/dakshana2005-droid/Aran-Flutter_Frontend.git
cd Aran-Flutter_Frontend
flutter pub get
flutter run
```

By default the app uses the team's hosted server. To use another server, give its address:

```bash
flutter run --dart-define=API_BASE_URL=https://your-server.example.com
```

Google and Facebook sign-in need their own setup. See [docs/social-login-setup.md](docs/social-login-setup.md).

## Tests

```bash
flutter test
```

## Project structure

```text
lib
  app                          settings, routes, theme
  core                         network, storage, location, permissions
  l10n                         English, Tamil and Sinhala text
  modules/aran                 login, onboarding, home
  modules/nearfix              bookings, quotations, payments, earnings
  modules/rescuelink           SOS, shelters, donations, volunteers
  modules/olympus_assistant    NearFix chatbot
test, integration_test         tests
```

## Team

Aran is a team project. Dakshana and Stefani wrote most of the app. The table shows the main areas each person worked on.

| Developer | Main areas |
| --- | --- |
| [Dakshana2005-droid](https://github.com/dakshana2005-droid) | RescueLink: SOS, volunteers, shelters, disaster updates, and the chatbots |
| [stefanimariya](https://github.com/stefanimariya) | Login, onboarding and app home. NearFix provider side: home, job handling, quotations, earnings |
| [Sinthujan08](https://github.com/Sinthujan08) | NearFix customer side: finding providers, bookings, payments, feedback |
| [nayomyreshalini1030-lgtm](https://github.com/nayomyreshalini1030-lgtm) | RescueLink donations |
| [S. Anojan](https://github.com/anojanselvarathinam) | Role management and shared app code |
