import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/widgets/rescuelink_background.dart';

void main() {
  const List<Size> mobileViewports = [
    Size(360, 800),
    Size(393, 852),
    Size(480, 800),
  ];

  for (final vp in mobileViewports) {
    testWidgets(
      'RescueLinkHomeScreen mobile-first layout at ${vp.width}x${vp.height} with zero overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = Size(vp.width * 2, vp.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Header: verify single logo, non-overlapping branding, notification bell, and profile alignment
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.byType(RescueLinkBackground), findsNothing);
        expect(find.textContaining('RescueLink'), findsWidgets);
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        final bellRect = tester.getRect(
          find.byIcon(Icons.notifications_outlined),
        );
        final profileRect = tester.getRect(find.byIcon(Icons.person_rounded));
        expect(bellRect.center.dy, closeTo(profileRect.center.dy, 1.0));
        expect(bellRect.right, lessThan(profileRect.left));
        final headerTitleFinder = find.textContaining('RescueLink LK').first;
        expect(
          tester.getRect(headerTitleFinder).right,
          lessThanOrEqualTo(bellRect.left),
        );
        expect(
          find.text('Notifications screen is not connected yet.'),
          findsNothing,
        );

        // 2. Hero Banner: verify headline text
        expect(find.text('Stay Informed,\nStay Safe'), findsOneWidget);

        // 3. Four Feature Cards: verify all 4 titles and descriptions
        expect(find.text('Request\nHelp'), findsOneWidget);
        expect(find.text('Disaster\nUpdates'), findsOneWidget);
        expect(find.text('Find\nShelters'), findsOneWidget);
        expect(find.text('Safety\nGuide'), findsOneWidget);

        expect(find.text('Report your need and get support.'), findsOneWidget);
        expect(
          find.text('Latest alerts and official information.'),
          findsOneWidget,
        );
        expect(find.text('Locate shelter details near you.'), findsOneWidget);
        expect(
          find.text('Learn what to do before, during and after disasters.'),
          findsOneWidget,
        );

        // 4. Bottom Navigation: verify Home, My Requests, Profile items
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Requests'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(find.byIcon(Icons.home_outlined), findsOneWidget);
        expect(find.byIcon(Icons.article_outlined), findsOneWidget);
        expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);

        // 5. Zero RenderFlex overflow or layout exceptions
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Feature card navigation and bottom nav interactions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: RescueLinkHomeScreen()));
    await tester.pumpAndSettle();

    // Tap Safety Guide -> Opens SafetyGuideScreen
    await tester.tap(find.text('Safety\nGuide'));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyGuideScreen), findsOneWidget);

    // Pop back to home screen
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

    // Tap Profile in bottom navigation -> My Profile screen
    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Your Profile'), findsOneWidget);
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);

    // Tap My Requests in bottom navigation -> My Requests screen
    await tester.tap(find.byIcon(Icons.article_outlined));
    await tester.pumpAndSettle();
    expect(find.text('My Requests'), findsNWidgets(2));
    expect(find.text('Track your submitted help request.'), findsOneWidget);

    // Tap Home in bottom navigation -> Home screen
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Stay Informed,\nStay Safe'), findsOneWidget);

    // Tap Profile button in top header -> My Profile screen
    await tester.tap(find.byIcon(Icons.person_rounded));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Your Profile'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
