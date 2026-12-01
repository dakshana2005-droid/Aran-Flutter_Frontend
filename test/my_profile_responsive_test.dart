import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/l10n/rescuelink_localizations.dart';
import 'package:aran/modules/rescuelink/home/models/rescue_user_profile_model.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/my_profile_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';

void main() {
  setUp(() {
    RescueProfileRepository.instance.reset();
  });

  group('MyProfileScreen Simplified Layout & Structure Tests', () {
    testWidgets('Header has centered branding and strictly NO back arrow, bell, or red badge', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MyProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // RescueLink LK branding present
      expect(find.textContaining('RescueLink'), findsWidgets);

      // Absolutely NO back buttons
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

      // Absolutely NO notification bell or badge
      expect(find.byIcon(Icons.notifications), findsNothing);
      expect(find.byIcon(Icons.notifications_none), findsNothing);
      expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);

      // Absolutely NO camera buttons or camera icons
      expect(find.byIcon(Icons.camera_alt), findsNothing);
      expect(find.byIcon(Icons.camera_alt_rounded), findsNothing);
    });

    testWidgets('Strict vertical order: Branding -> Title -> Subtitle -> Avatar -> Your Profile -> Details -> Edit -> Logout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MyProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final brandingFinder = find.textContaining('RescueLink');
      final titleFinder = find.text('My Profile');
      final subtitleFinder = find.text('Manage your details and preferences.');
      final avatarFinder = find.byIcon(Icons.person_rounded);
      final yourProfileFinder = find.text('Your Profile');
      final detailsCardFinder = find.text('Personal Details');
      final editBtnFinder = find.widgetWithText(ElevatedButton, 'Edit Profile');
      final logoutBtnFinder = find.widgetWithText(OutlinedButton, 'Log Out');

      expect(brandingFinder, findsOneWidget);
      expect(titleFinder, findsOneWidget);
      expect(subtitleFinder, findsOneWidget);
      expect(avatarFinder, findsWidgets); // Avatar icon inside circular frame
      expect(yourProfileFinder, findsOneWidget);
      expect(detailsCardFinder, findsOneWidget);
      expect(editBtnFinder, findsOneWidget);
      expect(logoutBtnFinder, findsOneWidget);

      final brandingTop = tester.getTopLeft(brandingFinder).dy;
      final titleTop = tester.getTopLeft(titleFinder).dy;
      final subtitleTop = tester.getTopLeft(subtitleFinder).dy;
      final avatarTop = tester.getTopLeft(avatarFinder.first).dy;
      final yourProfileTop = tester.getTopLeft(yourProfileFinder).dy;
      final detailsTop = tester.getTopLeft(detailsCardFinder).dy;
      final editTop = tester.getTopLeft(editBtnFinder).dy;
      final logoutTop = tester.getTopLeft(logoutBtnFinder).dy;

      // Assert strict vertical ordering downwards
      expect(brandingTop, lessThan(titleTop));
      expect(titleTop, lessThan(subtitleTop));
      expect(subtitleTop, lessThan(avatarTop));
      expect(avatarTop, lessThan(yourProfileTop));
      expect(yourProfileTop, lessThan(detailsTop));
      expect(detailsTop, lessThan(editTop));
      expect(editTop, lessThan(logoutTop));
    });

    testWidgets('Uses consistent mint background #D0F0F0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MyProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final scaffoldFinder = find.descendant(
        of: find.byType(MyProfileScreen),
        matching: find.byType(Scaffold),
      );
      final scaffold = tester.widget<Scaffold>(scaffoldFinder);
      expect(scaffold.backgroundColor, const Color(0xFFD0F0F0));
    });

    testWidgets(
      'MyProfileScreen is top-aligned matching MyRequestsScreen header position inside RescueLinkHomeScreen at 393x852',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Measure MyRequestsScreen header, heading, and subtitle top y inside RescueLinkHomeScreen
        await tester.pumpWidget(
          const MaterialApp(
            home: RescueLinkHomeScreen(
              key: ValueKey('requests_tab'),
              initialIndex: 1,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final requestsBrandingTop =
            tester.getTopLeft(find.textContaining('RescueLink').first).dy;
        final requestsHeadingTop =
            tester.getTopLeft(find.text('My Requests').first).dy;
        final requestsSubtitleTop = tester
            .getTopLeft(find.text('Track your submitted help request.'))
            .dy;

        // 2. Measure MyProfileScreen header, heading, and subtitle top y inside RescueLinkHomeScreen
        await tester.pumpWidget(
          const MaterialApp(
            home: RescueLinkHomeScreen(
              key: ValueKey('profile_tab'),
              initialIndex: 2,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final profileBrandingTop =
            tester.getTopLeft(find.textContaining('RescueLink').first).dy;
        final profileHeadingTop = tester.getTopLeft(find.text('My Profile')).dy;
        final profileSubtitleTop = tester
            .getTopLeft(find.text('Manage your details and preferences.'))
            .dy;

        // Branding, heading, and subtitle must sit at identical vertical positions
        expect(profileBrandingTop, closeTo(requestsBrandingTop, 0.5));
        expect(profileHeadingTop, closeTo(requestsHeadingTop, 0.5));
        expect(profileSubtitleTop, closeTo(requestsSubtitleTop, 0.5));
        expect(profileBrandingTop, lessThan(40.0));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('MyProfileScreen Responsive Viewports and Multilingual Tests', () {
    const testWidths = [320.0, 360.0, 393.0, 414.0, 480.0];
    const languages = ['English', 'Tamil', 'Sinhala'];

    for (final lang in languages) {
      for (final width in testWidths) {
        testWidgets('MyProfileScreen renders with zero overflow at ${width}px in $lang', (tester) async {
          RescueProfileRepository.instance.updateProfile(
            RescueUserProfileModel(
              name: 'John Doe',
              contactNumber: '0771234567',
              preferredLanguage: lang,
            ),
          );

          tester.view.physicalSize = Size(width * 2, 852 * 2);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(body: MyProfileScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);

          final l10n = RescueLinkLocalizations.fromLanguage(lang);
          expect(find.text(l10n.myProfileTitle), findsOneWidget);
          expect(find.text(l10n.yourProfile), findsOneWidget);
          expect(find.text(l10n.personalDetails), findsOneWidget);
          expect(find.text(l10n.editProfileButton), findsOneWidget);
          expect(find.text(l10n.logOutButton), findsOneWidget);
        });
      }
    }
  });
}
