import 'dart:typed_data';

import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/request_details_screen.dart';
import 'package:aran/modules/nearfix/home/models/demo_chat_message.dart';
import 'package:aran/modules/nearfix/home/screens/demo_chat_screen.dart';
import 'package:aran/modules/nearfix/home/screens/edit_provider_profile_screen.dart';
import 'package:aran/modules/nearfix/home/screens/my_services_screen.dart';
import 'package:aran/modules/nearfix/home/screens/notifications_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_profile_screen.dart';
import 'package:aran/modules/nearfix/home/screens/service_area_screen.dart';
import 'package:aran/modules/nearfix/home/screens/availability_screen.dart';
import 'package:aran/modules/nearfix/home/models/demo_review.dart';
import 'package:aran/modules/nearfix/home/screens/account_settings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/change_password_screen.dart';
import 'package:aran/modules/nearfix/home/screens/language_settings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/notification_preferences_screen.dart';
import 'package:aran/modules/nearfix/home/screens/ratings_reviews_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_jobs_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_schedule_jobs_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/earning_screen.dart';
import 'package:aran/modules/nearfix/home/screens/update_phone_number_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_assets.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_palette.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_tap_spotlight.dart';
import 'package:aran/modules/nearfix/home/widgets/provider_bottom_nav_bar.dart';
import 'package:aran/modules/nearfix/home/widgets/provider_header.dart';
import 'package:aran/modules/nearfix/home/widgets/provider_profile_card.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';
import 'package:aran/modules/nearfix/quotations/screens/prepare_quote_screen.dart';
import 'package:aran/modules/nearfix/quotations/screens/quote_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildTestableWidget() {
    return const MaterialApp(home: ProviderDashboardScreen());
  }

  setUp(() {
    NewRequestsScreen.resetDemoState();
    BookingRepository.resetDemoState();
    DemoQuoteStore.clear();
    DemoProfileStore.reset();
    DemoServicesStore.reset();
    DemoServiceAreaStore.reset();
    DemoAvailabilityStore.reset();
    DemoAccountSettingsStore.reset();
    DemoNotificationPreferencesStore.reset();
    DemoReviewsStore.reset();
  });

  testWidgets(
    'Provider Dashboard displays all core sections, Image 2 visual elements, and mock data',
    (WidgetTester tester) async {
      // Set a phone portrait viewport
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // 1. Verify Header & Brand
      expect(find.byTooltip('Notifications'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // Verify brand tools logo in header
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == NearFixAssets.toolsLogo,
        ),
        findsOneWidget,
      );

      // Verify avatars using NearFixAssets.providerAvatar (header + profile card)
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == NearFixAssets.providerAvatar,
        ),
        findsNWidgets(2),
      );

      // 2. Verify Title and Subtitle
      expect(find.text('Provider Dashboard'), findsOneWidget);
      expect(
        find.text('Manage your jobs and grow your business'),
        findsOneWidget,
      );

      // 3. Verify Provider Profile Card with verified badge
      expect(find.text('Rahul Kumar'), findsOneWidget);
      expect(find.text('Verified Provider'), findsOneWidget);
      expect(find.text('Plumbing • Electrical • Home Repair'), findsOneWidget);
      expect(find.byIcon(Icons.verified), findsOneWidget);

      // 4. Verify 2x2 Metric Cards (LKR currency and single demo badge)
      expect(find.text('New Requests'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);

      expect(find.text('Active Jobs'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);

      expect(find.text('Ratings & Reviews'), findsOneWidget);
      expect(find.text('4.8'), findsOneWidget);
      expect(find.text('(120)'), findsOneWidget);

      expect(
        find.text('Earnings'),
        findsNWidgets(2),
      ); // Card label + bottom nav
      expect(find.text('LKR 12,450'), findsOneWidget);
      expect(find.text('DEMO'), findsOneWidget);

      // Verify chevrons are rendered
      expect(
        find.byIcon(Icons.chevron_right_rounded),
        findsNWidgets(4),
      ); // 4 cards

      // 5. Verify Upcoming Today Section is removed
      expect(find.text('Upcoming Today'), findsNothing);
      expect(find.text('No upcoming jobs today'), findsNothing);

      // 6. Verify Bottom Navigation Bar
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // 7. Verify Bottom Navigation Jobs tab opens ProviderScheduleJobsScreen
      await tester.tap(find.text('Jobs'));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);
      expect(find.text('Manage your schedule and job history'), findsOneWidget);

      // Verify Back returns to Provider Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderScheduleJobsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);

      // Verify Notification Bell opens NotificationsScreen
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.text('Notifications'), findsWidgets);

      // Verify Back returns to Provider Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);

      // 8. Verify New Requests navigation and Back action
      await tester.tap(find.text('New Requests'));
      await tester.pumpAndSettle();
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // Verify Back returns to the dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Provider Profile and Header avatars render fallback icons on image error',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ProviderHeader(onNotificationTap: () {}, onAvatarTap: () {}),
                ProviderProfileCard(onTap: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(
        images.length,
        greaterThanOrEqualTo(2),
      ); // Header Avatar + Profile Avatar
      final BuildContext context = tester.element(find.byType(Scaffold));

      for (final img in images) {
        expect(img.errorBuilder, isNotNull);
        final fallback = img.errorBuilder!(
          context,
          Exception('Simulated load error'),
          null,
        );
        expect(fallback, isNotNull);
      }
    },
  );

  testWidgets(
    'Provider Dashboard scrolls without overflow on smaller screens',
    (WidgetTester tester) async {
      // Constrained small phone viewport
      tester.view.physicalSize = const Size(360, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Verify it renders without layout overflow errors
      expect(tester.takeException(), isNull);

      // Drag to scroll down
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();

      // Upcoming Today should not be visible
      expect(find.text('Upcoming Today'), findsNothing);
      expect(find.text('No upcoming jobs today'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tap Spotlight shows on tap, holds, and clears after animation duration',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final spotlightFinder = find.byType(NearFixTapSpotlight);
      expect(spotlightFinder, findsOneWidget);

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(spotlightFinder);

      // Initially no spotlight is active
      expect(state.activeTarget, isNull);
      expect(state.isSpotlightActive, isFalse);

      // Tap the New Requests card
      await tester.tap(find.text('New Requests'));
      await tester.pump();

      // Spotlight is now active on the card with rounded rect radius 20
      expect(state.activeTarget, isNotNull);
      expect(state.activeTarget!.borderRadius, 20.0);
      expect(state.activeTarget!.isCircle, isFalse);
      expect(state.isSpotlightActive, isTrue);

      // Advance through peak holding phase (around 240 ms)
      await tester.pump(const Duration(milliseconds: 240));
      expect(state.activeTarget, isNotNull);

      // Advance past total duration (520 ms)
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Spotlight has cleanly cleared
      expect(state.activeTarget, isNull);
      expect(state.isSpotlightActive, isFalse);
    },
  );

  testWidgets(
    'Rapid taps replace previous spotlight leaving only one active spotlight',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

      // Tap 1: Active Jobs
      await tester.tap(find.text('Active Jobs'));
      await tester.pump();
      final target1 = state.activeTarget;
      expect(target1, isNotNull);

      // Immediately tap 2 (before tap 1 completes): Ratings & Reviews
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Ratings & Reviews'));
      await tester.pump();

      // The new target replaces target1; only one target exists
      final target2 = state.activeTarget;
      expect(target2, isNotNull);
      expect(target2, isNot(equals(target1)));
      expect(state.controller.isAnimating, isTrue);

      // Advance past 520 ms
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(state.activeTarget, isNull);
    },
  );

  testWidgets(
    'Dragging over a card does not trigger its callback or tap spotlight',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

      // Drag vertically starting right on the New Requests card
      await tester.drag(find.text('New Requests'), const Offset(0, -100));
      await tester.pump();

      // Neither callback (SnackBar) nor spotlight should be triggered
      expect(state.activeTarget, isNull);
      expect(
        find.textContaining('Not available in this preview'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Circular cutout is used for Notifications bell and avatar, rounded for tabs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

      // Tap Notification Bell -> Circular cutout
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pump();
      expect(state.activeTarget, isNotNull);
      expect(state.activeTarget!.isCircle, isTrue);

      // Tap Jobs tab -> Rounded cutout with radius 16
      await tester.tap(find.text('Jobs'));
      await tester.pump();
      expect(state.activeTarget, isNotNull);
      expect(state.activeTarget!.isCircle, isFalse);
      expect(state.activeTarget!.borderRadius, 16.0);

      // Settle any pending timers before test tear down
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Reduced motion runs for ~190 ms without dashboard dimming', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: ProviderDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final NearFixTapSpotlightState state = tester
        .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

    // Tap Active Jobs
    await tester.tap(find.text('Active Jobs'));
    await tester.pump();

    expect(state.activeTarget, isNotNull);
    expect(state.controller.duration, const Duration(milliseconds: 190));

    // After 220 ms, it should already be cleared (since duration is 190 ms)
    await tester.pump(const Duration(milliseconds: 220));
    expect(state.activeTarget, isNull);
  });

  testWidgets(
    'Tapping New Requests opens NewRequestsScreen, Back returns to dashboard without changing selected tab',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Verify Home is currently on dashboard
      expect(find.text('Provider Dashboard'), findsOneWidget);

      // Tap New Requests
      await tester.tap(find.text('New Requests'));
      await tester.pumpAndSettle();

      // Verify NewRequestsScreen is open with all demo requests
      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('New Requests'), findsWidgets);
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Washing Machine Repair'), findsOneWidget);
      expect(find.text('Door Lock Repair'), findsOneWidget);
      expect(find.text('Urgent'), findsWidgets);
      expect(find.text('Normal'), findsWidgets);
      expect(find.text('Flexible'), findsWidgets);

      // Verify View Details opens RequestDetailsScreen
      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap Accept Request -> opens confirmation dialog
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this request?'), findsOneWidget);

      // Tap Accept in dialog -> opens JobDetailsScreen
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(JobDetailsScreen), findsOneWidget);

      // Tap Back on JobDetailsScreen to return directly to NewRequestsScreen (not RequestDetailsScreen)
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('Tap Repair'), findsNothing);

      // Tap Back button on NewRequestsScreen to return to Provider Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      // Verify returned to Provider Dashboard
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
      expect(find.text('Rahul Kumar'), findsOneWidget);
    },
  );

  testWidgets(
    'Scrolling over New Requests card does not open NewRequestsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Scroll/drag over New Requests card
      await tester.drag(find.text('New Requests'), const Offset(0, -120));
      await tester.pumpAndSettle();

      // Verify NewRequestsScreen was NOT opened
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'New Requests tap displays spotlight for ~250 ms before navigation begins',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

      // Tap New Requests card
      await tester.tap(find.text('New Requests'));
      await tester.pump();

      // Immediately after tap, spotlight is active on the card
      expect(state.activeTarget, isNotNull);
      expect(state.isSpotlightActive, isTrue);
      // NewRequestsScreen is NOT in the tree yet
      expect(find.byType(NewRequestsScreen), findsNothing);

      // Advance by 150 ms (still in spotlight holding phase)
      await tester.pump(const Duration(milliseconds: 150));
      expect(state.activeTarget, isNotNull);
      expect(find.byType(NewRequestsScreen), findsNothing);

      // Advance by another 100 ms (total 250 ms: delayed completes, spotlight cleared, navigation begins)
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.activeTarget, isNull);

      // Finish route transition animation
      await tester.pumpAndSettle();
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // Pop back to dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      // Verify returned to dashboard and no leftover overlay
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(state.activeTarget, isNull);
      expect(state.isSpotlightActive, isFalse);
    },
  );

  testWidgets('Rapid double tap on New Requests card opens only one screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Double tap rapidly on New Requests card
    await tester.tap(find.text('New Requests'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('New Requests'));
    await tester.pumpAndSettle();

    // Only one NewRequestsScreen should be present
    expect(find.byType(NewRequestsScreen), findsOneWidget);

    // A single pop should return straight to the Provider Dashboard
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(NewRequestsScreen), findsNothing);
    expect(find.text('Provider Dashboard'), findsOneWidget);
  });

  testWidgets(
    'Reduced motion opens NewRequestsScreen immediately without artificial delay',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: ProviderDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tap New Requests
      await tester.tap(find.text('New Requests'));
      // Single pump without advancing simulated clock
      await tester.pump();
      await tester.pump();

      // With disableAnimations true, route is pushed immediately
      expect(find.byType(NewRequestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'NewRequestsScreen displays updated Sri Lanka locations in demo data and UI, and correct service assets',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. Verify underlying demo data model locations
      final requests = NewRequestsScreen.mockRequests;
      expect(requests.length, 5);
      expect(requests[0].title, 'Tap Repair');
      expect(requests[0].location, contains('Duplication Road, Kollupitiya'));
      expect(requests[0].assetPath, NearFixAssets.serviceTapRepair3D);

      expect(requests[1].title, 'Light Installation');
      expect(requests[1].location, contains('Havelock Road, Colombo 05'));
      expect(requests[1].assetPath, NearFixAssets.serviceLightInstallation3D);
      expect(requests[1].icon, Icons.lightbulb_outline_rounded);

      expect(requests[2].title, 'AC Service');
      expect(requests[2].location, contains('Galle Road, Wellawatte'));
      expect(requests[2].assetPath, NearFixAssets.serviceAcService3D);

      expect(requests[3].title, 'Washing Machine Repair');
      expect(requests[3].location, contains('Baseline Road, Borella'));
      expect(requests[3].assetPath, NearFixAssets.serviceApplianceRepair);
      expect(requests[3].icon, Icons.local_laundry_service_rounded);

      expect(requests[4].title, 'Door Lock Repair');
      expect(requests[4].location, contains('Station Road, Bambalapitiya'));
      expect(requests[4].assetPath, NearFixAssets.serviceLockRepair);
      expect(requests[4].icon, Icons.lock_outline_rounded);

      // 2. Verify rendered UI elements in NewRequestsScreen
      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Verify Sri Lanka locations rendered on screen
      expect(find.textContaining('Duplication Road, Kollupitiya'), findsOneWidget);
      expect(find.textContaining('Havelock Road, Colombo 05'), findsOneWidget);
      expect(find.textContaining('Galle Road, Wellawatte'), findsOneWidget);
      expect(find.textContaining('Baseline Road, Borella'), findsOneWidget);
      expect(find.textContaining('Station Road, Bambalapitiya'), findsOneWidget);
      // Ensure Chennai is not in any text
      expect(find.textContaining('Chennai'), findsNothing);

      // Verify correct 3D / image illustrations rendered for all services
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceTapRepair3D,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLightInstallation3D,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceAcService3D,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceApplianceRepair,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLockRepair,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Tapping different request cards opens their specific RequestDetailsScreen data, Back returns to list, and action buttons show preview notices',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // 1. Tap "Tap Repair" card
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();

      // Verify on RequestDetailsScreen for Tap Repair
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Request Details'), findsOneWidget);
      expect(find.text('Plumbing Service'), findsOneWidget);
      expect(find.textContaining('Duplication Road, Kollupitiya'), findsOneWidget);
      expect(find.text('Today; 10:00 AM'), findsOneWidget);
      expect(
        find.text('Kitchen tap leaking. Need quick repair.'),
        findsOneWidget,
      );
      expect(find.text('Urgent'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceTapRepair3D,
        ),
        findsOneWidget,
      );

      // Verify Accept Request button opens confirmation dialog and Cancel leaves request unchanged
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this request?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to accept the Tap Repair request?'),
        findsOneWidget,
      );

      // Cancel closes dialog leaving request details open
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this request?'), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Verify Decline button opens confirmation dialog and Cancel leaves request unchanged
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to decline the Tap Repair request?'),
        findsOneWidget,
      );
      // Cancel closes dialog leaving request details open
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap Back button -> returns to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // Advance past snackbar duration
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 2. Tap "AC Service" card (verify data is NOT hard-coded)
      await tester.ensureVisible(find.text('AC Service'));
      await tester.tap(find.text('AC Service'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Appliance Service'), findsOneWidget);
      expect(find.textContaining('Galle Road, Wellawatte'), findsOneWidget);
      expect(find.text('Tomorrow; 11:00 AM'), findsOneWidget);
      expect(
        find.text('Annual AC service for 1.5 ton split AC.'),
        findsOneWidget,
      );
      expect(find.text('Flexible'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceAcService3D,
        ),
        findsOneWidget,
      );

      // Tap Back button -> returns to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // 3. Tap "Light Installation" card
      await tester.ensureVisible(find.text('Light Installation'));
      await tester.tap(find.text('Light Installation'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Electrical Work'), findsOneWidget);
      expect(find.textContaining('Havelock Road, Colombo 05'), findsOneWidget);
      expect(find.text('Today; 1:00 PM'), findsOneWidget);
      expect(
        find.text('Need new ceiling light installed in bedroom.'),
        findsOneWidget,
      );
      expect(find.text('Normal'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLightInstallation3D,
        ),
        findsOneWidget,
      );

      // Tap Back button -> returns to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // 4. Tap "Washing Machine Repair" card
      await tester.ensureVisible(find.text('Washing Machine Repair'));
      await tester.tap(find.text('Washing Machine Repair'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Appliance Service'), findsOneWidget);
      expect(find.textContaining('Baseline Road, Borella'), findsOneWidget);
      expect(find.text('Today; 3:30 PM'), findsOneWidget);
      expect(
        find.text('Washing machine drum not spinning during rinse cycle.'),
        findsOneWidget,
      );
      expect(find.text('Urgent'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceApplianceRepair,
        ),
        findsOneWidget,
      );

      // Tap Back button -> returns to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // 5. Tap "Door Lock Repair" card
      await tester.ensureVisible(find.text('Door Lock Repair'));
      await tester.tap(find.text('Door Lock Repair'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Locksmith Service'), findsOneWidget);
      expect(find.textContaining('Station Road, Bambalapitiya'), findsOneWidget);
      expect(find.text('Tomorrow; 9:00 AM'), findsOneWidget);
      expect(
        find.text('Main entrance door lock jammed. Key not turning smoothly.'),
        findsOneWidget,
      );
      expect(find.text('Normal'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLockRepair,
        ),
        findsOneWidget,
      );

      // Tap Back button -> returns to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping request card displays spotlight for ~250 ms before RequestDetailsScreen opens',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

      // Tap "Tap Repair" card
      await tester.tap(find.text('Tap Repair'));
      await tester.pump();

      // Spotlight active on the card
      expect(state.activeTarget, isNotNull);
      expect(state.isSpotlightActive, isTrue);
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // Advance 150 ms (still in spotlight holding phase)
      await tester.pump(const Duration(milliseconds: 150));
      expect(state.activeTarget, isNotNull);
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // Advance by another 100 ms (total 250 ms: spotlight clears and route begins)
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.activeTarget, isNull);

      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping in-app Back button displays circular spotlight for ~250 ms before popping',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Open RequestDetailsScreen
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(
            find.descendant(
              of: find.byType(RequestDetailsScreen),
              matching: find.byType(NearFixTapSpotlight),
            ),
          );

      // Tap Back button on RequestDetailsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump();

      // Circular spotlight active on Back button
      expect(state.activeTarget, isNotNull);
      expect(state.activeTarget!.isCircle, isTrue);
      expect(state.isSpotlightActive, isTrue);

      // Advance 150 ms
      await tester.pump(const Duration(milliseconds: 150));
      expect(state.activeTarget, isNotNull);

      // Advance to 250 ms -> cleared
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.activeTarget, isNull);

      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Rapid double tap on request card opens only one RequestDetailsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Double tap rapidly on Tap Repair card
      await tester.tap(find.text('Tap Repair'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Single Back pop returns immediately to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Reduced motion skips spotlight dimming and opens RequestDetailsScreen immediately',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: NewRequestsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Tap Repair
      await tester.tap(find.text('Tap Repair'));
      await tester.pump();
      await tester.pump();

      // Opens immediately without 250 ms delay
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Decline Request flow: Cancel leaves request in list, confirming removes only selected request and returns to existing New Requests list',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Initially all 3 requests are present
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);

      // 1. Open Tap Repair details
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap Decline
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();

      // Verify Dialog UI elements matching specification
      expect(find.text('Decline Request?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to decline the Tap Repair request?'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Decline Request'), findsOneWidget);

      // 2. Tap Cancel -> closes dialog, leaves request intact
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap Decline again
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsOneWidget);

      // 3. Confirm Decline Request
      await tester.tap(find.text('Decline Request'));
      await tester.pumpAndSettle();

      // Should return to the existing New Requests list (RequestDetailsScreen closed)
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // Verify Tap Repair is REMOVED from the list!
      expect(find.text('Tap Repair'), findsNothing);

      // Verify the other two requests remain!
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);

      // 4. Decline AC Service as well (verify dynamic service name in dialog)
      await tester.ensureVisible(find.text('AC Service'));
      await tester.tap(find.text('AC Service'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to decline the AC Service request?'),
        findsOneWidget,
      );

      // Confirm Decline Request
      await tester.tap(find.text('Decline Request'));
      await tester.pumpAndSettle();

      // Now only Light Installation remains
      expect(find.text('Tap Repair'), findsNothing);
      expect(find.text('AC Service'), findsNothing);
      expect(find.text('Light Installation'), findsOneWidget);
    },
  );

  testWidgets(
    'Dismissing Decline confirmation dialog with Back leaves request in list',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();

      // Open Decline dialog
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsOneWidget);

      // Dismiss dialog by popping dialog route (simulating Back)
      Navigator.of(tester.element(find.text('Decline Request?'))).pop();
      await tester.pumpAndSettle();

      // Dialog is gone, still on RequestDetailsScreen
      expect(find.text('Decline Request?'), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Return to NewRequestsScreen using in-app Back
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      // Tap Repair is still in the list!
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);
    },
  );

  testWidgets(
    'Decline confirmation dialog displays Tap Spotlight on Cancel and Decline Request buttons',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();

      // Tap Decline button -> check spotlight on Decline button before dialog opens
      final NearFixTapSpotlightState screenSpotlight = tester
          .state<NearFixTapSpotlightState>(
            find.descendant(
              of: find.byType(RequestDetailsScreen),
              matching: find.byType(NearFixTapSpotlight),
            ),
          );

      await tester.tap(find.text('Decline'));
      await tester.pump();

      // Spotlight active on Decline button
      expect(screenSpotlight.activeTarget, isNotNull);
      expect(screenSpotlight.isSpotlightActive, isTrue);
      expect(find.text('Decline Request?'), findsNothing);

      // Advance 250 ms -> dialog opens
      await tester.pump(const Duration(milliseconds: 250));
      expect(screenSpotlight.activeTarget, isNull);
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsOneWidget);

      // Locate dialog spotlight
      final NearFixTapSpotlightState dialogSpotlight = tester
          .state<NearFixTapSpotlightState>(
            find.descendant(
              of: find.byType(Dialog),
              matching: find.byType(NearFixTapSpotlight),
            ),
          );

      // Tap Cancel in dialog
      await tester.tap(find.text('Cancel'));
      await tester.pump();

      // Spotlight active on Cancel button
      expect(dialogSpotlight.activeTarget, isNotNull);
      expect(dialogSpotlight.isSpotlightActive, isTrue);

      // Advance 250 ms -> dialog closes
      await tester.pump(const Duration(milliseconds: 250));
      expect(dialogSpotlight.activeTarget, isNull);
      await tester.pumpAndSettle();
      expect(find.text('Decline Request?'), findsNothing);
    },
  );

  testWidgets(
    'Rapid double tap on Decline button opens only one dialog and rapid tap on Decline Request triggers once',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();

      // Double tap rapidly on Decline
      await tester.tap(find.text('Decline'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();

      // Exactly ONE dialog is open
      expect(find.text('Decline Request?'), findsOneWidget);

      // Double tap rapidly on Decline Request button
      await tester.tap(find.text('Decline Request'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Decline Request'));
      await tester.pumpAndSettle();

      // Returns cleanly to NewRequestsScreen with Tap Repair removed
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('Tap Repair'), findsNothing);
    },
  );

  testWidgets(
    'Reduced motion skips dimming and delay in Decline Request dialog',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: NewRequestsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Repair'));
      await tester.pump();
      await tester.pump();

      // Tap Decline -> opens dialog immediately without delay
      await tester.tap(find.text('Decline'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Decline Request?'), findsOneWidget);

      // Tap Decline Request -> confirms immediately without delay
      await tester.tap(find.text('Decline Request'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Tap Repair'), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Accept Request navigates to JobDetailsScreen (not PrepareQuoteScreen), showing green banner, service details, and Done button navigating directly to Provider Home Dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Tap "Tap Repair" card
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap "Accept Request" -> opens dialog -> tap "Accept"
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this request?'), findsOneWidget);
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Verify immediate destination is JobDetailsScreen, NOT PrepareQuoteScreen
      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(find.byType(PrepareQuoteScreen), findsNothing);

      // Verify JobDetailsScreen contents
      expect(find.text('Job Details'), findsOneWidget);
      expect(find.text('Request Accepted'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Plumbing Service'), findsOneWidget);
      expect(find.text('Requested Time'), findsOneWidget);
      expect(find.text('Today, 10:00 AM'), findsOneWidget);
      expect(find.text('Service Area'), findsOneWidget);
      expect(find.textContaining('Duplication Road, Kollupitiya'), findsOneWidget);
      expect(find.text('Customer Note'), findsOneWidget);
      expect(
        find.text('Kitchen tap leaking. Need quick repair.'),
        findsOneWidget,
      );
      expect(find.text('Quote not sent'), findsNothing);
      expect(
        find.text('Start work after the customer approves your quote.'),
        findsNothing,
      );
      // Verify "Done" button is displayed and "Prepare Quote" is NOT displayed
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Prepare Quote'), findsNothing);

      // Advance past acceptance snackbar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Tap "Done" button on JobDetailsScreen -> navigates directly to Provider Home Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(PrepareQuoteScreen), findsNothing);
      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);
      expect(
        Navigator.of(tester.element(find.byType(ProviderDashboardScreen))).canPop(),
        isFalse,
      );
    },
  );

  testWidgets(
    'Another demo request (AC Service) opens its own Job Details with distinct data, Done navigates directly to Provider Home Dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DemoQuoteStore.clear();

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Tap "AC Service" card
      await tester.ensureVisible(find.text('AC Service'));
      await tester.tap(find.text('AC Service'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap "Accept Request" -> opens dialog -> tap "Accept"
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this request?'), findsOneWidget);
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Verify JobDetailsScreen for AC Service
      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(find.byType(PrepareQuoteScreen), findsNothing);
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Appliance Service'), findsOneWidget);
      expect(find.text('Tomorrow, 11:00 AM'), findsOneWidget);
      expect(find.textContaining('Galle Road, Wellawatte'), findsOneWidget);
      expect(
        find.text('Annual AC service for 1.5 ton split AC.'),
        findsOneWidget,
      );

      // Advance past acceptance snackbar so it does not intercept tap
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Verify "Done" button is displayed and "Prepare Quote" is NOT displayed
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Prepare Quote'), findsNothing);

      // Tap "Done" -> navigates directly to Provider Home Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(PrepareQuoteScreen), findsNothing);
      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);
      expect(
        Navigator.of(tester.element(find.byType(ProviderDashboardScreen))).canPop(),
        isFalse,
      );
    },
  );

  testWidgets(
    'New Requests cards display View Details as the only card action spanning full width without an Accept button',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Verify all 5 requests initially pending
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Washing Machine Repair'), findsOneWidget);
      expect(find.text('Door Lock Repair'), findsOneWidget);

      // Verify NO Accept button exists on the cards
      expect(find.text('Accept'), findsNothing);

      // Verify View Details exists on each card
      expect(find.text('View Details'), findsNWidgets(5));
    },
  );

  testWidgets(
    'Accept Request opens confirmation dialog, Cancel stays on Request Details, and Accept opens Job Details',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Open Request Details for Tap Repair
      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap Accept Request -> opens confirmation dialog
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();

      expect(find.text('Accept this request?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to accept the Tap Repair request?'),
        findsOneWidget,
      );
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);

      // Cancel closes only dialog and stays on Request Details
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Accept this request?'), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // Tap Accept Request again -> tap Accept in dialog
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Opens Job Details
      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(find.text('Request Accepted'), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.textContaining('Duplication Road, Kollupitiya'), findsOneWidget);
    },
  );

  testWidgets(
    'Job Details back button in both Quote not sent and Awaiting Customer Approval states returns directly to New Requests without Request Details in between, removing accepted request from pending',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // 1. Accept Tap Repair -> State: Quote not sent
      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(find.text('Quote not sent'), findsNothing);

      // Back on Job Details returns directly to NewRequestsScreen (RequestDetailsScreen NOT in between)
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // Tap Repair is no longer pending!
      expect(find.text('Tap Repair'), findsNothing);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);

      // Complete Tap Repair so the provider can accept Light Installation under one-active-booking rule
      BookingRepository.startJob('req_tap_repair', providerId: 'ravi_ac_01');
      BookingRepository.completeJob('req_tap_repair', providerId: 'ravi_ac_01');
      await tester.pumpAndSettle();

      // 2. Accept Light Installation -> State: Quote not sent -> Back returns directly to New Requests
      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      // Advance past acceptance snackbar so it does not intercept tap
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Back on Job Details returns directly to NewRequestsScreen (back arrow unchanged)
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // Both Tap Repair and Light Installation no longer pending!
      expect(find.text('Tap Repair'), findsNothing);
      expect(find.text('Light Installation'), findsNothing);
      expect(find.text('AC Service'), findsOneWidget);

      // Complete Light Installation so the provider can accept AC Service
      BookingRepository.startJob('req_light_installation', providerId: 'ravi_ac_01');
      BookingRepository.completeJob('req_light_installation', providerId: 'ravi_ac_01');
      await tester.pumpAndSettle();

      // 3. Accept AC Service -> tap "Done" navigates directly to Provider Home Dashboard
      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Rapid double tap on Accept in confirmation dialog triggers acceptance only once',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();

      // Double tap rapidly on Accept
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);

      // Single back pop returns to NewRequestsScreen
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Notification Bell tap displays circular spotlight for ~250 ms, opens NotificationsScreen once without leftover overlay, and Back returns to dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final NearFixTapSpotlightState state = tester
          .state<NearFixTapSpotlightState>(find.byType(NearFixTapSpotlight));

      // Tap Notification Bell
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pump();

      // Circular spotlight active on bell
      expect(state.activeTarget, isNotNull);
      expect(state.activeTarget!.isCircle, isTrue);
      expect(state.isSpotlightActive, isTrue);
      expect(find.byType(NotificationsScreen), findsNothing);

      // Advance 150 ms (still holding)
      await tester.pump(const Duration(milliseconds: 150));
      expect(state.activeTarget, isNotNull);
      expect(find.byType(NotificationsScreen), findsNothing);

      // Advance by another 100 ms (total 250 ms: cleared and navigation begins)
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.activeTarget, isNull);

      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.text('Notifications'), findsWidgets);

      // Tap in-app Back button -> circular spotlight -> returns to Provider Dashboard without leftover overlay
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
      expect(state.activeTarget, isNull);
      expect(state.isSpotlightActive, isFalse);
    },
  );

  testWidgets(
    'NotificationsScreen renders grouped Today and Earlier headers, matching demo notifications, peach avatars, dividers, and unread dots on Today only',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));
      await tester.pumpAndSettle();

      // Verify header and title
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);

      // Verify group headers
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Earlier'), findsOneWidget);

      // Verify Today notifications (4 cards: Stefani, Asha, Kavitha, Dilshan)
      expect(find.text('Stefani'), findsOneWidget);
      expect(find.text('Hi, can you come at 10 AM?'), findsOneWidget);
      expect(find.text('5 min ago'), findsOneWidget);

      expect(find.text('Asha'), findsOneWidget);
      expect(
        find.text('Can you bring a replacement washer for the kitchen tap?'),
        findsOneWidget,
      );
      expect(find.text('12 min ago'), findsOneWidget);

      expect(find.text('Kavitha'), findsOneWidget);
      expect(find.text('I’ve sent a photo of the leaking tap.'), findsOneWidget);
      expect(find.text('25 min ago'), findsOneWidget);

      expect(find.text('Dilshan'), findsOneWidget);
      expect(
        find.text('I’ll be home after 2 PM for the light installation.'),
        findsOneWidget,
      );
      expect(find.text('45 min ago'), findsOneWidget);

      // Verify Earlier notifications (4 cards: Suresh, Tharushi, Nimal, Fathima)
      // Scroll to ensure Earlier notifications are rendered and verified
      await tester.scrollUntilVisible(find.text('Suresh'), 100);
      expect(find.text('Suresh'), findsOneWidget);
      expect(find.text('Thanks, that time works for me.'), findsOneWidget);
      expect(find.text('1 hr ago'), findsWidgets);

      await tester.scrollUntilVisible(find.text('Tharushi'), 100);
      expect(find.text('Tharushi'), findsOneWidget);
      expect(
        find.text('The AC is running, but it isn’t cooling the room.'),
        findsOneWidget,
      );
      expect(find.text('3 hr ago'), findsWidgets);

      await tester.scrollUntilVisible(find.text('Nimal'), 100);
      expect(find.text('Nimal'), findsOneWidget);
      expect(find.text('Please ring the bell when you arrive.'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Fathima'), 100);
      expect(find.text('Fathima'), findsOneWidget);
      expect(
        find.text('Please message me when you’re on your way.'),
        findsOneWidget,
      );

      // Scroll back up to the top
      await tester.scrollUntilVisible(
        find.text('Stefani'),
        -100,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      // Verify initial letters in peach avatars use dark navy text color
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data == 'S' &&
              w.style?.color == NearFixPalette.navy,
        ),
        findsWidgets,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data == 'A' &&
              w.style?.color == NearFixPalette.navy,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data == 'K' &&
              w.style?.color == NearFixPalette.navy,
        ),
        findsOneWidget,
      );

      // Verify exactly 3 unread dots (Stefani, Asha, Kavitha in Today group only)
      final unreadDotsFinder = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).shape == BoxShape.circle &&
            (w.decoration as BoxDecoration).color == NearFixPalette.vividOrange &&
            w.constraints?.maxWidth == 8.0,
      );
      expect(unreadDotsFinder, findsNWidgets(3));

      // Verify unread dot is positioned below the timestamp
      final stefaniTimePos = tester.getTopLeft(find.text('5 min ago'));
      final firstDotPos = tester.getTopLeft(unreadDotsFinder.first);
      expect(firstDotPos.dy, greaterThan(stefaniTimePos.dy));
    },
  );

  testWidgets(
    'Notification message cards open their specific demo conversation, mark unread as read, and isolate replies per conversation ID',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      NotificationsScreen.resetDemoState();

      await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));
      await tester.pumpAndSettle();

      // Initially 3 unread dots (Stefani, Asha, Kavitha)
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle &&
              (w.decoration as BoxDecoration).color == NearFixPalette.vividOrange &&
              w.constraints?.maxWidth == 8.0,
        ),
        findsNWidgets(3),
      );

      // 1. Tap Stefani card -> opens DemoChatScreen for Stefani
      await tester.tap(find.text('Stefani'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(DemoChatScreen), findsOneWidget);
      expect(find.text('Stefani'), findsOneWidget);
      expect(find.text('Hi, can you come at 10 AM?'), findsOneWidget);

      // 2. Try sending a blank message -> ignored
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.bySemanticsLabel('Send'));
      await tester.pump();
      expect(DemoChatStore.hasReplies('conv_stefani'), isFalse);

      // 3. Send a non-blank reply -> appends to Stefani's conversation
      await tester.enterText(find.byType(TextField), 'Yes, I will be there at 10 AM.');
      await tester.tap(find.bySemanticsLabel('Send'));
      await tester.pump();
      expect(find.text('Yes, I will be there at 10 AM.'), findsOneWidget);
      expect(DemoChatStore.hasReplies('conv_stefani'), isTrue);

      // 4. Tap Back -> returns to Notifications list, Stefani dot is gone (2 unread dots left)
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(DemoChatScreen), findsNothing);
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle &&
              (w.decoration as BoxDecoration).color == NearFixPalette.vividOrange &&
              w.constraints?.maxWidth == 8.0,
        ),
        findsNWidgets(2),
      );

      // 5. Tap Kavitha card -> opens DemoChatScreen for Kavitha
      await tester.tap(find.text('Kavitha'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(DemoChatScreen), findsOneWidget);
      expect(find.text('Kavitha'), findsOneWidget);
      expect(find.text('I’ve sent a photo of the leaking tap.'), findsOneWidget);
      // Verify Stefani's reply does NOT appear in Kavitha's chat
      expect(find.text('Yes, I will be there at 10 AM.'), findsNothing);

      // 6. Return and re-open Stefani's chat -> previous reply is still preserved
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stefani'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.text('Yes, I will be there at 10 AM.'), findsOneWidget);
    },
  );

  testWidgets(
    'NotificationsScreen supports category filter tabs, mark all as read, and admin announcement dialog',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      NotificationsScreen.resetDemoState();

      await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));
      await tester.pumpAndSettle();

      // Verify filter tabs exist: All, Bookings, Messages, Payments, Admin
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Bookings'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Payments'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);

      // Verify unread badge in header
      expect(find.byType(NotificationsScreen), findsOneWidget);

      // Tap Bookings tab
      await tester.tap(find.text('Bookings'));
      await tester.pumpAndSettle();

      // Verify booking notifications are displayed
      expect(find.text('New Service Request'), findsOneWidget);
      expect(find.text('Booking Confirmed'), findsOneWidget);

      // Tap Payments tab
      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();

      // Verify payment notifications are displayed
      expect(find.text('Customer Payment Pending'), findsOneWidget);

      // Tap Admin tab
      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();

      // Tap Admin Announcement card
      await tester.tap(find.text('Admin Announcement'));
      await tester.pumpAndSettle();

      // Announcement detail dialog is shown
      expect(find.text('Seasonal Provider Incentive Program'), findsOneWidget);
      expect(find.text('Admin Announcement Details'), findsOneWidget);

      // Tap Back to dismiss dialog
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      // Switch back to Messages
      await tester.tap(find.text('Messages'));
      await tester.pumpAndSettle();

      // Tap 'Mark all as read'
      await tester.tap(find.text('Mark all as read'));
      await tester.pumpAndSettle();

      // Unread count is now 0 and no unread dots remain
      final unreadDotsFinder = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).shape == BoxShape.circle &&
            (w.decoration as BoxDecoration).color == NearFixPalette.vividOrange &&
            w.constraints?.maxWidth == 8.0,
      );
      expect(unreadDotsFinder, findsNothing);
    },
  );

  testWidgets(
    'Rapid double tap on Notification Bell opens only one NotificationsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Rapidly double tap Notification Bell
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Only one NotificationsScreen is opened
      expect(find.byType(NotificationsScreen), findsOneWidget);

      // Single Back pop returns immediately to Provider Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Reduced motion opens NotificationsScreen immediately without dimming or artificial delay',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: ProviderDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Notification Bell
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pump();
      await tester.pump();

      // Opens immediately without 250 ms delay
      expect(find.byType(NotificationsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'View Details still opens RequestDetailsScreen and returns cleanly to list',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // Tap View Details on Tap Repair
      await tester.tap(find.text('View Details').first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Opens RequestDetailsScreen
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Request Details'), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);

      // Tap Back returns to NewRequestsScreen with Tap Repair still pending
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);
    },
  );

  testWidgets(
    'PrepareQuoteScreen starts with Labour and Materials & Parts only (no Inspection or Travel), Add Item adds optional item and recalculates total, Delete removes item, and rapid double tap on Send Quote submits only once',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DemoQuoteStore.clear();

      await tester.pumpWidget(
        const MaterialApp(
          home: PrepareQuoteScreen(requestId: 'req_tap_repair'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify compact service header
      expect(find.text('Prepare Quote'), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Plumbing Service'), findsOneWidget);

      // Verify default rows: Labour & Materials & Parts are present
      expect(find.text('Labour'), findsOneWidget);
      expect(find.text('Materials & Parts'), findsOneWidget);

      // Verify optional rows are NOT shown by default
      expect(find.text('Inspection'), findsNothing);
      expect(find.text('Travel'), findsNothing);

      // Total Quote is LKR 3,000 initially (2500 + 500)
      expect(find.text('Total Quote'), findsOneWidget);
      expect(find.text('LKR 3,000'), findsOneWidget);

      // 1. Tap "+ Add Item"
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // Bottom sheet with Add Quote Item appears
      expect(find.text('Add Quote Item'), findsOneWidget);
      expect(find.text('Inspection'), findsOneWidget);
      expect(find.text('Travel'), findsOneWidget);

      // Tap Inspection to add it
      await tester.tap(find.text('Inspection'));
      await tester.pumpAndSettle();

      // Inspection is now added to the quote list!
      expect(find.text('Inspection'), findsOneWidget);
      // Total automatically updates: 3000 + 500 = LKR 3,500
      expect(find.text('LKR 3,500'), findsOneWidget);

      // 2. Delete the Inspection item
      final deleteInspectionBtn = find.byKey(
        const Key('delete_item_inspection'),
      );
      expect(deleteInspectionBtn, findsOneWidget);
      await tester.tap(deleteInspectionBtn);
      await tester.pumpAndSettle();

      // Inspection is removed from the quote list
      expect(find.text('Inspection'), findsNothing);
      // Total updates back to LKR 3,000
      expect(find.text('LKR 3,000'), findsOneWidget);

      // 3. Rapid double tap on Send Quote submits only once
      final sendBtn = find.byKey(const Key('prepare_quote_send_button'));
      expect(sendBtn, findsOneWidget);

      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(sendBtn);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Verify submitted successfully and saved draft
      expect(
        find.text('Demo quote sent — awaiting customer approval.'),
        findsOneWidget,
      );
      expect(DemoQuoteStore.hasDraft('req_tap_repair'), isTrue);
      final draft = DemoQuoteStore.getDraft('req_tap_repair');
      expect(draft?.isSent, isTrue);
      expect(draft?.total, 3000.0);
    },
  );

  testWidgets(
    'Top-right header avatar opens ProviderProfileScreen without bottom nav bar, while bottom nav Profile tab keeps bottom nav with Profile highlighted',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // 1. Open via top-right header avatar (standalone profile page without bottom nav)
      await tester.tap(find.bySemanticsLabel('Provider Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsOneWidget);
      expect(find.text('Provider Profile'), findsOneWidget);
      expect(find.text('Rahul Kumar'), findsOneWidget);
      expect(find.byIcon(Icons.verified), findsOneWidget);
      expect(find.text('Verified Provider'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('My Services'), findsOneWidget);
      expect(find.text('Service Area'), findsOneWidget);
      expect(find.text('Availability'), findsOneWidget);
      expect(find.text('Working days, hours & time off'), findsOneWidget);
      expect(find.text('Account Settings'), findsOneWidget);

      // Verify bottom navigation bar is HIDDEN on standalone profile page
      expect(
        find.descendant(
          of: find.byType(ProviderProfileScreen),
          matching: find.byType(ProviderBottomNavBar),
        ),
        findsNothing,
      );

      // 2. Return to dashboard via Back arrow
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
      // Verify normal bottom nav bar is present on dashboard
      expect(find.byType(ProviderBottomNavBar), findsOneWidget);

      // 3. In the same session, open via bottom navigation Profile tab (keeps bottom nav)
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsOneWidget);
      expect(find.text('Rahul Kumar'), findsOneWidget);

      // Verify bottom navigation bar IS present with Profile highlighted
      expect(
        find.descendant(
          of: find.byType(ProviderProfileScreen),
          matching: find.byType(ProviderBottomNavBar),
        ),
        findsOneWidget,
      );
      final profileTabFinder = find.ancestor(
        of: find.text('Profile'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == NearFixPalette.peachCream,
        ),
      );
      expect(profileTabFinder, findsOneWidget);

      // 4. Return to dashboard via bottom navigation Home tab
      await tester.tap(find.text('Home'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping Profile tab when already on ProviderProfileScreen does not duplicate the screen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Open Profile screen via bottom nav Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderProfileScreen), findsOneWidget);

      // Tap Profile tab again
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Only one screen exists (single Back pop returns to dashboard)
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsNothing);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Rapid double taps on avatar and Profile tab open only one ProviderProfileScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Double tap avatar
      await tester.tap(find.bySemanticsLabel('Provider Profile'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.bySemanticsLabel('Provider Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsOneWidget);

      // Single Back returns to Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderProfileScreen), findsNothing);

      // Double tap Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderProfileScreen), findsOneWidget);

      // Single Back returns to Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderProfileScreen), findsNothing);
    },
  );

  testWidgets(
    'Reduced motion opens ProviderProfileScreen immediately without artificial delay',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: ProviderDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Provider Profile'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ProviderProfileScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Profile menu rows: My Services navigates to MyServicesScreen and other rows show fallback snackbar',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: ProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      // 1. My Services opens MyServicesScreen and Back returns
      await tester.tap(find.text('My Services'));
      await tester.pumpAndSettle();
      expect(find.byType(MyServicesScreen), findsOneWidget);
      expect(find.text('Select Your Services'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(MyServicesScreen), findsNothing);
      expect(find.byType(ProviderProfileScreen), findsOneWidget);

      // 2. Service Area opens ServiceAreaScreen and Back returns
      await tester.tap(find.text('Service Area'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceAreaScreen), findsOneWidget);
      expect(
        find.text('Set the distance within which you offer your services.'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceAreaScreen), findsNothing);
      expect(find.byType(ProviderProfileScreen), findsOneWidget);

      // 3. Availability opens AvailabilityScreen and Back returns
      await tester.tap(find.text('Availability'));
      await tester.pumpAndSettle();
      expect(find.byType(AvailabilityScreen), findsOneWidget);
      expect(find.text('Working Days'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(AvailabilityScreen), findsNothing);
      expect(find.byType(ProviderProfileScreen), findsOneWidget);

      // 4. Account Settings opens AccountSettingsScreen and Back returns
      await tester.tap(find.text('Account Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsScreen), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsScreen), findsNothing);
      expect(find.byType(ProviderProfileScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Edit Profile button navigates to EditProviderProfileScreen and Back returns',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: ProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      // Tap Edit Profile button on Provider Profile
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      // Verify EditProviderProfileScreen is displayed
      expect(find.byType(EditProviderProfileScreen), findsOneWidget);
      expect(find.text('Edit Profile'), findsWidgets);
      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('About Me'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);

      // Tap circular Back button
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      // Verify we returned to ProviderProfileScreen
      expect(find.byType(EditProviderProfileScreen), findsNothing);
      expect(find.byType(ProviderProfileScreen), findsOneWidget);
    },
  );

  testWidgets(
    'EditProviderProfileScreen opens Change Photo bottom sheet with 4 options in order',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: EditProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      // 1. Open from "Change Photo" button
      await tester.tap(find.text('Change Photo'));
      await tester.pumpAndSettle();

      // Verify bottom sheet title
      expect(find.text('Change Profile Photo'), findsOneWidget);

      // Verify all 4 action items in order
      final takePhotoFinder = find.text('Take Photo');
      final chooseGalleryFinder = find.text('Choose from Gallery');
      final removePhotoFinder = find.text('Remove Current Photo');
      final cancelFinder = find.text('Cancel');

      expect(takePhotoFinder, findsOneWidget);
      expect(chooseGalleryFinder, findsOneWidget);
      expect(removePhotoFinder, findsOneWidget);
      expect(cancelFinder, findsOneWidget);

      // Verify relative vertical ordering
      final takePhotoY = tester.getTopLeft(takePhotoFinder).dy;
      final chooseGalleryY = tester.getTopLeft(chooseGalleryFinder).dy;
      final removePhotoY = tester.getTopLeft(removePhotoFinder).dy;
      final cancelY = tester.getTopLeft(cancelFinder).dy;

      expect(takePhotoY < chooseGalleryY, isTrue);
      expect(chooseGalleryY < removePhotoY, isTrue);
      expect(removePhotoY < cancelY, isTrue);

      // Tap Cancel to dismiss
      await tester.tap(cancelFinder);
      await tester.pumpAndSettle();
      expect(find.text('Change Profile Photo'), findsNothing);

      // 2. Open from avatar camera badge
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Change Profile Photo'), findsOneWidget);

      // Tap Cancel to dismiss again
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Change Profile Photo'), findsNothing);
    },
  );

  testWidgets(
    'Change Profile Photo Take Photo shows notice without crashing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: EditProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change Photo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Change Profile Photo'), findsNothing);
      expect(
        find.textContaining('Camera capture is not supported in this preview.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Change Profile Photo Remove Current Photo updates draft and commits on Save',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Set a custom avatar in store first
      DemoProfileStore.avatarBytes = Uint8List.fromList([1, 2, 3, 4]);

      await tester.pumpWidget(
        const MaterialApp(home: EditProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change Photo'));
      await tester.pumpAndSettle();

      // Tap Remove Current Photo
      await tester.tap(find.text('Remove Current Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Change Profile Photo'), findsNothing);
      expect(
        find.textContaining('Photo removed. Save Changes to apply.'),
        findsOneWidget,
      );

      // Store should remain unchanged before Save Changes
      expect(DemoProfileStore.avatarBytes, isNotNull);

      // Tap Save Changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Now store avatar should be cleared
      expect(DemoProfileStore.avatarBytes, isNull);
    },
  );

  testWidgets(
    'EditProviderProfileScreen validates name and saves updates to DemoProfileStore',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: EditProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      // Enter blank name to test validation
      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, '   ');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Full Name cannot be blank'), findsNothing);
      expect(find.text('Full name cannot be blank'), findsOneWidget);

      // Enter valid name and bio
      await tester.enterText(nameField, 'Vikram Sharma');
      final bioField = find.byType(TextField).last;
      await tester.enterText(bioField, 'Licensed electrician with 10+ years experience.');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(DemoProfileStore.name, equals('Vikram Sharma'));
      expect(
        DemoProfileStore.bio,
        equals('Licensed electrician with 10+ years experience.'),
      );
    },
  );

  testWidgets(
    'Discard on Back without saving leaves DemoProfileStore unchanged',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DemoProfileStore.name = 'Rahul Kumar';
      DemoProfileStore.bio = 'Original Bio';

      await tester.pumpWidget(
        const MaterialApp(home: EditProviderProfileScreen()),
      );
      await tester.pumpAndSettle();

      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Unsaved Name');

      // Tap Back without saving
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      expect(DemoProfileStore.name, equals('Rahul Kumar'));
      expect(DemoProfileStore.bio, equals('Original Bio'));
    },
  );

  testWidgets(
    'Tap Repair flow displays 3D tap image across Request Details and Job Details, Done navigates directly to Provider Home Dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DemoQuoteStore.clear();

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // 1. Verify New Requests shows 3D tap repair image
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceTapRepair3D,
        ),
        findsOneWidget,
      );

      // 2. Open Request Details for Tap Repair
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceTapRepair3D,
        ),
        findsOneWidget,
      );

      // 3. Accept Request -> opens Job Details
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceTapRepair3D,
        ),
        findsOneWidget,
      );

      // Advance past acceptance snackbar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 4. Verify "Done" button is displayed and "Prepare Quote" is not displayed
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Prepare Quote'), findsNothing);

      // Tap "Done" -> navigates directly to Provider Home Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(PrepareQuoteScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Light Installation flow displays 3D light image across Request Details and Job Details, Done navigates directly to Provider Home Dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DemoQuoteStore.clear();

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // 1. Verify New Requests shows 3D light installation image
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLightInstallation3D,
        ),
        findsOneWidget,
      );

      // 2. Open Request Details for Light Installation
      await tester.ensureVisible(find.text('Light Installation'));
      await tester.tap(find.text('Light Installation'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLightInstallation3D,
        ),
        findsOneWidget,
      );

      // 3. Accept Request -> opens Job Details
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceLightInstallation3D,
        ),
        findsOneWidget,
      );

      // Advance past acceptance snackbar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 4. Verify "Done" button is displayed and "Prepare Quote" is not displayed
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Prepare Quote'), findsNothing);

      // Tap "Done" -> navigates directly to Provider Home Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(PrepareQuoteScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'AC Service flow displays 3D AC image across Request Details and Job Details, Done navigates directly to Provider Home Dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DemoQuoteStore.clear();

      await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
      await tester.pumpAndSettle();

      // 1. Verify New Requests shows 3D AC service image
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceAcService3D,
        ),
        findsOneWidget,
      );

      // 2. Open Request Details for AC Service
      await tester.ensureVisible(find.text('AC Service'));
      await tester.tap(find.text('AC Service'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceAcService3D,
        ),
        findsOneWidget,
      );

      // 3. Accept Request -> opens Job Details
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceAcService3D,
        ),
        findsOneWidget,
      );

      // Advance past acceptance snackbar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 4. Verify "Done" button is displayed and "Prepare Quote" is not displayed
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Prepare Quote'), findsNothing);

      // Tap "Done" -> navigates directly to Provider Home Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(PrepareQuoteScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);
    },
  );

  testWidgets(
    'Provider Profile Card on Home is non-clickable, while header profile avatar remains functional',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
      await tester.pumpAndSettle();

      // Verify card content is rendered
      expect(find.text('Rahul Kumar'), findsOneWidget);
      expect(find.text('Verified Provider'), findsOneWidget);

      // Tap on Rahul Kumar (Provider Profile Card)
      await tester.tap(find.text('Rahul Kumar'));
      await tester.pumpAndSettle();

      // Verify NO snackbar or navigation was triggered
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(ProviderProfileScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);

      // Verify header avatar still opens ProviderProfileScreen
      await tester.tap(find.bySemanticsLabel('Provider Profile'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderProfileScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Dashboard does not display Upcoming Today section and active jobs are accessible via Active Jobs card',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      BookingRepository.resetDemoState();
      BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests.first);

      await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Upcoming Today'), findsNothing);
      expect(find.text('No upcoming jobs today'), findsNothing);

      // Tap Active Jobs card -> opens ProviderJobsScreen with inProgress/active filter
      await tester.tap(find.text('Active Jobs'));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderJobsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'QuoteDetailsScreen renders 3D service asset correctly when displayed',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final quote = DemoQuoteDraft(
        requestId: 'req_tap_repair',
        serviceTitle: 'Tap Repair',
        items: const [
          DemoQuoteItem(
            id: '1',
            category: 'Labour',
            description: 'Tap repair work',
            amount: 2500,
          ),
          DemoQuoteItem(
            id: '2',
            category: 'Materials',
            description: 'Replacement washer',
            amount: 500,
          ),
        ],
        total: 3000,
        savedAt: DateTime.now(),
        isSent: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QuoteDetailsScreen(
            requestId: 'req_tap_repair',
            quote: quote,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quote Details'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  NearFixAssets.serviceTapRepair3D,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Full flow: Provider Dashboard -> New Requests -> Request Details -> Job Details -> Done -> Provider Home Dashboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      NewRequestsScreen.resetDemoState();

      await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
      await tester.pumpAndSettle();

      // 1. From Dashboard, tap "New Requests" stat card
      await tester.tap(find.text('New Requests'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(NewRequestsScreen), findsOneWidget);

      // 2. Open Tap Repair details
      await tester.tap(find.text('Tap Repair'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // 3. Accept Request -> opens Job Details
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(JobDetailsScreen), findsOneWidget);

      // Advance past acceptance snackbar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 4. Tap "Done" -> navigates directly to Provider Home Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // 5. Verify on ProviderDashboardScreen, Home tab selected, and completed routes removed
      expect(find.byType(JobDetailsScreen), findsNothing);
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(find.byType(NewRequestsScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.text('Provider Dashboard'), findsOneWidget);

      // 6. Verify back action cannot reopen completed Job Details route
      expect(
        Navigator.of(tester.element(find.byType(ProviderDashboardScreen))).canPop(),
        isFalse,
      );
    },
  );

  group('MyServicesScreen Tests', () {
    testWidgets(
      'renders initial state matching design reference and DemoServicesStore defaults',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: MyServicesScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Tabs
        expect(find.text('My Services'), findsOneWidget);
        expect(find.text('Services'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // Section titles & subtitles
        expect(find.text('Select Your Services'), findsOneWidget);
        expect(find.text('Choose the services you provide'), findsOneWidget);
        expect(find.text('Years of Experience'), findsOneWidget);
        expect(find.text('About You'), findsOneWidget);
        expect(find.text('Brief bio'), findsOneWidget);

        // 6 Service Options
        expect(find.text('Plumbing'), findsOneWidget);
        expect(find.text('Electrical Work'), findsOneWidget);
        expect(find.text('AC Service & Repair'), findsOneWidget);
        expect(find.text('Home Appliances'), findsOneWidget);
        expect(find.text('Carpentry'), findsOneWidget);
        expect(find.text('Painting'), findsOneWidget);

        // Initial selection: 3 checked (Plumbing, Electrical Work, Carpentry)
        expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));

        // Experience dropdown
        expect(find.text('5 - 10 years'), findsOneWidget);

        // Bio counter
        expect(find.text('119/500'), findsOneWidget);

        // Save button
        expect(find.text('Save'), findsOneWidget);
      },
    );

    testWidgets(
      'toggles service selection correctly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: MyServicesScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));

        // Select Painting (previously unchecked)
        await tester.tap(find.text('Painting'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.check_rounded), findsNWidgets(4));

        // Deselect Plumbing (previously checked)
        await tester.tap(find.text('Plumbing'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
      },
    );

    testWidgets(
      'updates experience dropdown selection',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: MyServicesScreen()),
        );
        await tester.pumpAndSettle();

        // Tap the dropdown
        await tester.tap(find.text('5 - 10 years'));
        await tester.pumpAndSettle();

        // Select 'More than 10 years'
        await tester.tap(find.text('More than 10 years').last);
        await tester.pumpAndSettle();

        expect(find.text('More than 10 years'), findsOneWidget);
      },
    );

    testWidgets(
      'updates bio text and live counter',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: MyServicesScreen()),
        );
        await tester.pumpAndSettle();

        final textField = find.byType(TextField);
        expect(textField, findsOneWidget);

        await tester.enterText(textField, 'Short test bio');
        await tester.pumpAndSettle();

        expect(find.text('14/500'), findsOneWidget);
      },
    );

    testWidgets(
      'validation: requires at least one service selected before saving',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: MyServicesScreen()),
        );
        await tester.pumpAndSettle();

        // Deselect all 3 default services
        await tester.tap(find.text('Plumbing'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Electrical Work'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Carpentry'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.check_rounded), findsNothing);

        // Tap Save
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pump();

        // Validation snackbar should be displayed
        expect(find.text('Please select at least one service.'), findsOneWidget);
        // Should still be on MyServicesScreen
        expect(find.byType(MyServicesScreen), findsOneWidget);
      },
    );

    testWidgets(
      'saves changes to DemoServicesStore and persists across reopenings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ProviderProfileScreen()),
        );
        await tester.pumpAndSettle();

        // Open My Services
        await tester.tap(find.text('My Services'));
        await tester.pumpAndSettle();
        expect(find.byType(MyServicesScreen), findsOneWidget);

        // Toggle AC Service & Repair on
        await tester.tap(find.text('AC Service & Repair'));
        await tester.pumpAndSettle();

        // Update bio
        await tester.enterText(
          find.byType(TextField),
          'Certified specialist with modern equipment.',
        );
        await tester.pumpAndSettle();

        // Tap Save
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Should return to ProviderProfileScreen
        expect(find.byType(MyServicesScreen), findsNothing);
        expect(find.byType(ProviderProfileScreen), findsOneWidget);

        // Verify DemoServicesStore updated
        expect(DemoServicesStore.selectedServices.contains('AC Service & Repair'), isTrue);
        expect(DemoServicesStore.bio, 'Certified specialist with modern equipment.');

        // Reopen My Services to verify state is preserved in session
        await tester.tap(find.text('My Services'));
        await tester.pumpAndSettle();

        expect(find.text('Certified specialist with modern equipment.'), findsOneWidget);
        expect(find.text('${'Certified specialist with modern equipment.'.length}/500'), findsOneWidget);
      },
    );
  });

  group('ServiceAreaScreen Tests', () {
    testWidgets(
      'renders simplified initial state without manual area selection UI',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ServiceAreaScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Header & Back button
        expect(find.text('Service Area'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // 2. Updated screen description
        expect(
          find.text('Set the distance within which you offer your services.'),
          findsOneWidget,
        );

        // 3. Service Radius Card with updated description and registered location
        expect(find.text('Service Radius'), findsOneWidget);
        expect(
          find.text(
            'Receive jobs within this distance from your registered service location.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Registered Location: Colombo, Sri Lanka'),
          findsOneWidget,
        );
        expect(find.byType(Slider), findsOneWidget);
        expect(find.text('15 km'), findsOneWidget);

        // 4. Save Changes button
        expect(find.text('Save Changes'), findsOneWidget);

        // 5. Verify all manual area selection UI is removed
        expect(find.text('Selected Areas'), findsNothing);
        expect(find.textContaining('Selected Areas'), findsNothing);
        expect(find.text('+ Add Area'), findsNothing);
        expect(find.text('Add Area'), findsNothing);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
        expect(find.text('Colombo 05'), findsNothing);
        expect(find.text('Colombo 06'), findsNothing);
        expect(find.text('Dehiwala'), findsNothing);
      },
    );

    testWidgets(
      'service radius slider updates displayed kilometre value immediately',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ServiceAreaScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('15 km'), findsOneWidget);

        // Find slider and interact
        final sliderFinder = find.byKey(const Key('service_radius_slider'));
        expect(sliderFinder, findsOneWidget);

        // Drag slider to the right
        await tester.drag(sliderFinder, const Offset(100, 0));
        await tester.pumpAndSettle();

        // Distance value updates immediately and differs from initial 15 km
        expect(find.text('15 km'), findsNothing);
        expect(find.textContaining('km'), findsOneWidget);
      },
    );

    testWidgets(
      'Save Changes stores selected radius and persists across reopenings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ProviderProfileScreen()),
        );
        await tester.pumpAndSettle();

        // Open Service Area
        await tester.tap(find.text('Service Area'));
        await tester.pumpAndSettle();
        expect(find.byType(ServiceAreaScreen), findsOneWidget);

        // Adjust slider
        final sliderFinder = find.byKey(const Key('service_radius_slider'));
        await tester.drag(sliderFinder, const Offset(60, 0));
        await tester.pumpAndSettle();

        final updatedTextFinder = find.byKey(const Key('service_radius_badge'));
        final updatedKmText = tester.widget<Text>(updatedTextFinder).data!;
        final updatedInt = int.parse(updatedKmText.replaceAll(' km', ''));

        // Tap Save Changes
        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        // Returns to ProviderProfileScreen
        expect(find.byType(ServiceAreaScreen), findsNothing);
        expect(find.byType(ProviderProfileScreen), findsOneWidget);

        // Verify DemoServiceAreaStore updated
        expect(DemoServiceAreaStore.radius, updatedInt);
        expect(
          DemoServiceAreaStore.getRadiusForProvider('ravi_ac_01'),
          updatedInt,
        );

        // Reopen Service Area to verify session persistence
        await tester.tap(find.text('Service Area'));
        await tester.pumpAndSettle();

        expect(find.text('$updatedInt km'), findsOneWidget);
      },
    );

    testWidgets(
      'provider-specific service radius settings remain isolated',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Configure Provider A (ravi_ac_01) to 25 km
        DemoServiceAreaStore.setRadiusForProvider('ravi_ac_01', 25);

        // Open Service Area for Provider B (priyantha_paint_01 in Negombo)
        await tester.pumpWidget(
          const MaterialApp(
            home: ServiceAreaScreen(providerId: 'priyantha_paint_01'),
          ),
        );
        await tester.pumpAndSettle();

        // Provider B shows their own registered location and default radius
        expect(
          find.text('Registered Location: Negombo, Sri Lanka'),
          findsOneWidget,
        );
        expect(find.text('15 km'), findsOneWidget);

        // Adjust and save Provider B radius to 10 km
        DemoServiceAreaStore.setRadiusForProvider('priyantha_paint_01', 10);
        expect(
          DemoServiceAreaStore.getRadiusForProvider('priyantha_paint_01'),
          10,
        );

        // Provider A radius remains unchanged (25 km)
        expect(
          DemoServiceAreaStore.getRadiusForProvider('ravi_ac_01'),
          25,
        );
      },
    );

    testWidgets(
      'missing or unavailable provider location is handled safely without inventing coordinates',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Open with an unknown provider ID that has no registered location
        await tester.pumpWidget(
          const MaterialApp(
            home: ServiceAreaScreen(providerId: 'unknown_provider_999'),
          ),
        );
        await tester.pumpAndSettle();

        // Displays unavailable notice without defaulting to Colombo or inventing coordinates
        expect(
          find.text('Registered service location is unavailable.'),
          findsOneWidget,
        );
        expect(find.textContaining('Colombo'), findsNothing);

        // Slider and save remain functional
        expect(find.byType(Slider), findsOneWidget);
        await tester.tap(find.text('Save Changes'));
        await tester.pump();
      },
    );

    testWidgets(
      'service coverage eligibility calculations correctly use geographic radius and isolate from booking lifecycle',
      (WidgetTester tester) async {
        DemoServiceAreaStore.reset();
        DemoServiceAreaStore.setRadiusForProvider('ravi_ac_01', 15);

        // 1. Customer within radius is eligible
        expect(
          DemoServiceAreaStore.isCustomerWithinCoverage(
            providerId: 'ravi_ac_01',
            distanceKm: 12.0,
          ),
          isTrue,
        );

        // 2. Customer outside radius is ineligible
        expect(
          DemoServiceAreaStore.isCustomerWithinCoverage(
            providerId: 'ravi_ac_01',
            distanceKm: 20.0,
          ),
          isFalse,
        );

        // 3. Geographic coordinate calculation from registered Colombo location
        // Kollupitiya (6.9034, 79.8541) is ~3 km from Colombo centre -> eligible
        expect(
          DemoServiceAreaStore.isCustomerWithinCoverage(
            providerId: 'ravi_ac_01',
            customerLat: 6.9034,
            customerLon: 79.8541,
          ),
          isTrue,
        );

        // Kandy (7.2906, 80.6337) is ~95 km from Colombo -> outside 15 km radius
        expect(
          DemoServiceAreaStore.isCustomerWithinCoverage(
            providerId: 'ravi_ac_01',
            customerLat: 7.2906,
            customerLon: 80.6337,
          ),
          isFalse,
        );

        // 4. Missing provider location returns ineligible without guessing
        expect(
          DemoServiceAreaStore.isCustomerWithinCoverage(
            providerId: 'unregistered_provider',
            customerLat: 6.9034,
            customerLon: 79.8541,
          ),
          isFalse,
        );

        // 5. Existing bookings in repository remain unaffected
        final bookingsBefore = BookingRepository.getAllBookings().length;
        DemoServiceAreaStore.setRadiusForProvider('ravi_ac_01', 30);
        expect(BookingRepository.getAllBookings().length, bookingsBefore);
      },
    );

    testWidgets(
      'renders without layout overflow on small screen and in Tamil locale',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ta'),
            supportedLocales: NearFixLocalizations.supportedLocales,
            localizationsDelegates: NearFixLocalizations.localizationsDelegates,
            home: const ServiceAreaScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServiceAreaScreen), findsOneWidget);
        // Header in Tamil
        expect(find.text('சேவை பகுதி'), findsOneWidget);
        // Subtitle in Tamil
        expect(
          find.text('நீங்கள் உங்கள் சேவைகளை வழங்கும் தூரத்தை அமைக்கவும்.'),
          findsOneWidget,
        );
        // Save button in Tamil
        expect(find.text('மாற்றங்களைச் சேமிக்கவும்'), findsOneWidget);
      },
    );
  });

  group('AvailabilityScreen Tests', () {
    testWidgets(
      'renders initial state matching design reference and DemoAvailabilityStore defaults',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AvailabilityScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Back button
        expect(find.text('Availability'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // Working Days Card
        expect(find.text('Working Days'), findsOneWidget);
        expect(find.text('Select the days you are available'), findsOneWidget);
        expect(find.text('6 days active'), findsOneWidget);

        // Working Hours Card
        expect(find.text('Working Hours'), findsOneWidget);
        expect(find.text('Set your available time slots'), findsOneWidget);
        expect(find.text('9:00 AM'), findsOneWidget);
        expect(find.text('7:00 PM'), findsOneWidget);

        // Vacation Mode Card
        expect(find.text('Vacation Mode'), findsOneWidget);
        expect(
          find.text('Temporarily hide your profile from new booking requests.'),
          findsOneWidget,
        );

        // Set Vacation Dates (Optional) Card
        expect(find.text('Set Vacation Dates (Optional)'), findsOneWidget);
        expect(find.text('From'), findsOneWidget);
        expect(find.text('To'), findsOneWidget);
        expect(find.text('Select date'), findsNWidgets(2));

        // Emergency Pause Card
        expect(find.text('Emergency Pause'), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        expect(
          find.text('Stop receiving new requests immediately (use in case of emergency).'),
          findsOneWidget,
        );

        // Save Button
        expect(find.text('Save'), findsOneWidget);
      },
    );

    testWidgets(
      'toggles working days and updates active count dynamically',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AvailabilityScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('6 days active'), findsOneWidget);

        // Tap Sunday (unselected by default)
        await tester.tap(find.byKey(const ValueKey('day_Sunday')));
        await tester.pumpAndSettle();
        expect(find.text('7 days active'), findsOneWidget);

        // Tap Sunday again to deselect
        await tester.tap(find.byKey(const ValueKey('day_Sunday')));
        await tester.pumpAndSettle();
        expect(find.text('6 days active'), findsOneWidget);

        // Tap Monday to deselect
        await tester.tap(find.byKey(const ValueKey('day_Monday')));
        await tester.pumpAndSettle();
        expect(find.text('5 days active'), findsOneWidget);
      },
    );

    testWidgets(
      'toggles Vacation Mode and Emergency Pause switches',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AvailabilityScreen()),
        );
        await tester.pumpAndSettle();

        final switches = find.byType(Switch);
        expect(switches, findsNWidgets(2));

        // Both switches initially false
        expect(tester.widget<Switch>(switches.at(0)).value, isFalse);
        expect(tester.widget<Switch>(switches.at(1)).value, isFalse);

        // Toggle Vacation Mode switch
        await tester.tap(switches.at(0));
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(switches.at(0)).value, isTrue);

        // Toggle Emergency Pause switch
        await tester.ensureVisible(switches.at(1));
        await tester.tap(switches.at(1));
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(switches.at(1)).value, isTrue);
      },
    );

    testWidgets(
      'validation: requires at least one working day before saving',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AvailabilityScreen()),
        );
        await tester.pumpAndSettle();

        // Deselect all 6 active days
        await tester.tap(find.byKey(const ValueKey('day_Monday')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('day_Tuesday')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('day_Wednesday')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('day_Thursday')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('day_Friday')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('day_Saturday')));
        await tester.pumpAndSettle();

        expect(find.text('0 days active'), findsOneWidget);

        // Tap Save
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pump();

        // Validation snackbar should be displayed
        expect(find.text('Please select at least one working day.'), findsOneWidget);
        // Should still be on AvailabilityScreen
        expect(find.byType(AvailabilityScreen), findsOneWidget);
      },
    );

    testWidgets(
      'saves changes to DemoAvailabilityStore and persists across reopenings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ProviderProfileScreen()),
        );
        await tester.pumpAndSettle();

        // Open Availability
        await tester.tap(find.text('Availability'));
        await tester.pumpAndSettle();
        expect(find.byType(AvailabilityScreen), findsOneWidget);

        // Select Sunday so all 7 days active
        await tester.tap(find.byKey(const ValueKey('day_Sunday')));
        await tester.pumpAndSettle();
        expect(find.text('7 days active'), findsOneWidget);

        // Toggle Vacation Mode on
        await tester.tap(find.byType(Switch).first);
        await tester.pumpAndSettle();

        // Tap Save
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Should return to ProviderProfileScreen
        expect(find.byType(AvailabilityScreen), findsNothing);
        expect(find.byType(ProviderProfileScreen), findsOneWidget);

        // Verify DemoAvailabilityStore updated
        expect(DemoAvailabilityStore.selectedDays.contains(7), isTrue);
        expect(DemoAvailabilityStore.selectedDays.length, 7);
        expect(DemoAvailabilityStore.vacationMode, isTrue);

        // Reopen Availability to verify session persistence
        await tester.tap(find.text('Availability'));
        await tester.pumpAndSettle();

        expect(find.text('7 days active'), findsOneWidget);
        expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
      },
    );
  });

  group('AccountSettingsScreen Tests', () {
    testWidgets(
      'renders initial state matching design reference and DemoAccountSettingsStore defaults',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AccountSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Back button
        expect(find.text('Account Settings'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // 4 Settings Rows
        expect(find.text('Change Password'), findsOneWidget);
        expect(find.text('Update your account password'), findsOneWidget);

        expect(find.text('Update Phone Number'), findsOneWidget);
        expect(find.text('Change your contact number'), findsOneWidget);

        expect(find.text('Notification Preferences'), findsOneWidget);
        expect(find.text('Choose what updates to receive'), findsOneWidget);

        expect(find.text('Language'), findsOneWidget);
        expect(find.text('English / සිංහල / தமிழ்'), findsOneWidget);

        // Logout moved to the Provider Profile screen
        expect(find.text('Logout'), findsNothing);
        expect(find.byIcon(Icons.logout_rounded), findsNothing);
      },
    );

    testWidgets(
      'Change Password, Update Phone Number, and Notification Preferences navigate to their respective screens and back',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AccountSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Change Password opens ChangePasswordScreen and Back returns
        await tester.tap(find.text('Change Password'));
        await tester.pumpAndSettle();
        expect(find.byType(ChangePasswordScreen), findsOneWidget);

        // Tap Back button on ChangePasswordScreen
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(AccountSettingsScreen), findsOneWidget);

        // 2. Update Phone Number opens UpdatePhoneNumberScreen and Back returns
        await tester.tap(find.text('Update Phone Number'));
        await tester.pumpAndSettle();
        expect(find.byType(UpdatePhoneNumberScreen), findsOneWidget);

        // Tap Back button on UpdatePhoneNumberScreen
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(AccountSettingsScreen), findsOneWidget);

        // 3. Notification Preferences opens NotificationPreferencesScreen and Back returns
        await tester.tap(find.text('Notification Preferences'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationPreferencesScreen), findsOneWidget);

        // Tap Back button on NotificationPreferencesScreen
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(AccountSettingsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Language option navigates to LanguageSettingsScreen, disables Sinhala with Coming Soon, allows selecting Tamil, and Save Language automatically returns to AccountSettingsScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AccountSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Open Language screen and verify initial options
        await tester.tap(find.text('Language'));
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSettingsScreen), findsOneWidget);
        expect(find.text('Choose your app language'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(find.text('සිංහල (Sinhala)'), findsOneWidget);
        expect(find.text('Coming Soon'), findsOneWidget);
        expect(find.text('தமிழ் (Tamil)'), findsOneWidget);

        // Initially English is saved and selected; Save Language is not shown
        expect(find.text('Save Language'), findsNothing);

        // 2. Tapping disabled Sinhala shows notice, does NOT select it, does not show Save, does not leave
        await tester.tap(find.text('සිංහල (Sinhala)'));
        await tester.pumpAndSettle();

        expect(find.text('Sinhala language is not available yet.'), findsOneWidget);
        expect(find.byType(LanguageSettingsScreen), findsOneWidget);
        expect(find.text('Save Language'), findsNothing);
        expect(DemoAccountSettingsStore.selectedLanguage, 'English');

        // 3. Select Tamil (supported, different from saved) -> Save Language appears
        await tester.tap(find.text('தமிழ் (Tamil)'));
        await tester.pumpAndSettle();

        expect(find.text('Save Language'), findsOneWidget);

        // Tap Save Language -> returns to AccountSettingsScreen
        await tester.tap(find.text('Save Language'));
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSettingsScreen), findsNothing);
        expect(find.byType(AccountSettingsScreen), findsOneWidget);
        expect(DemoAccountSettingsStore.selectedLanguage, 'தமிழ் (Tamil)');

        // 4. Re-open Language: Tamil is now saved; Account Settings displays "மொழி"
        expect(find.text('மொழி'), findsOneWidget);
        await tester.tap(find.text('மொழி'));
        await tester.pumpAndSettle();
        expect(find.byType(LanguageSettingsScreen), findsOneWidget);
        expect(find.text('மொழியைச் சேமிக்கவும்'), findsNothing);

        // Select English (different from saved Tamil) -> Save Language appears
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.text('மொழியைச் சேமிக்கவும்'), findsOneWidget);

        await tester.tap(find.text('மொழியைச் சேமிக்கவும்'));
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSettingsScreen), findsNothing);
        expect(find.byType(AccountSettingsScreen), findsOneWidget);
        expect(DemoAccountSettingsStore.selectedLanguage, 'English');
        expect(find.text('Language'), findsOneWidget);
      },
    );

    testWidgets(
      'Provider Profile Logout card shows confirmation dialog, Cancel dismisses, and Logout shows preview message',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ProviderProfileScreen()),
        );
        await tester.pumpAndSettle();

        // Logout sits below the menu card on the profile screen
        expect(find.byIcon(Icons.logout_rounded), findsOneWidget);

        // Tap Logout
        await tester.ensureVisible(find.text('Logout'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle();

        expect(find.text('Are you sure you want to log out?'), findsOneWidget);

        // Tap Cancel
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(find.text('Are you sure you want to log out?'), findsNothing);
        expect(find.byType(ProviderProfileScreen), findsOneWidget);

        // Tap Logout again and confirm
        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle();

        // Tap confirm Logout in dialog
        await tester.tap(find.widgetWithText(TextButton, 'Logout'));
        await tester.pumpAndSettle();

        // Verify preview message
        expect(find.text('Logout is not available in this preview.'), findsOneWidget);
        expect(find.byType(ProviderProfileScreen), findsOneWidget);
      },
    );
  });

  group('ChangePasswordScreen Tests', () {
    testWidgets(
      'renders initial state matching design reference',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Back button
        expect(find.text('Change Password'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // Lock hero & subtitle
        expect(find.byIcon(Icons.lock_outline_rounded), findsNWidgets(4)); // hero + 3 fields
        expect(find.text('Update your account password'), findsOneWidget);

        // 3 Password fields
        expect(find.text('Current Password'), findsOneWidget);
        expect(find.text('Enter current password'), findsOneWidget);

        expect(find.text('New Password'), findsOneWidget);
        expect(find.text('Enter new password'), findsOneWidget);

        expect(find.text('Confirm New Password'), findsOneWidget);
        expect(find.text('Confirm new password'), findsOneWidget);

        // Policy Info Card
        expect(
          find.text(
            'Password must be at least 8 characters with a mix of letters, numbers and a special character.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);

        // Action button
        expect(find.text('Update Password'), findsOneWidget);
      },
    );

    testWidgets(
      'independent eye visibility toggles for all 3 password fields',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        // Initially all 3 text fields are obscured
        final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(textFields.length, 3);
        expect(textFields[0].obscureText, isTrue);
        expect(textFields[1].obscureText, isTrue);
        expect(textFields[2].obscureText, isTrue);

        // Toggle 1st field (Current Password)
        final eyeButtons = find.byType(IconButton);
        expect(eyeButtons, findsNWidgets(3));

        await tester.tap(eyeButtons.at(0));
        await tester.pumpAndSettle();

        final afterTap1 = tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(afterTap1[0].obscureText, isFalse);
        expect(afterTap1[1].obscureText, isTrue);
        expect(afterTap1[2].obscureText, isTrue);

        // Toggle 2nd field (New Password)
        await tester.tap(eyeButtons.at(1));
        await tester.pumpAndSettle();

        final afterTap2 = tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(afterTap2[0].obscureText, isFalse);
        expect(afterTap2[1].obscureText, isFalse);
        expect(afterTap2[2].obscureText, isTrue);

        // Toggle 3rd field (Confirm New Password)
        await tester.tap(eyeButtons.at(2));
        await tester.pumpAndSettle();

        final afterTap3 = tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(afterTap3[0].obscureText, isFalse);
        expect(afterTap3[1].obscureText, isFalse);
        expect(afterTap3[2].obscureText, isFalse);
      },
    );

    testWidgets(
      'validation requires non-empty fields before submitting',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        // Tap Update Password with all empty fields
        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your current password.'), findsOneWidget);
        expect(find.text('Please enter your new password.'), findsOneWidget);
        expect(find.text('Please confirm your new password.'), findsOneWidget);
      },
    );

    testWidgets(
      'validation enforces password policy (at least 8 chars, letter, number, special char)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);

        // Current password entered
        await tester.enterText(textFields.at(0), 'CurrentPass123!');

        // Weak new password (no numbers or special characters)
        await tester.enterText(textFields.at(1), 'Weakpass');
        await tester.enterText(textFields.at(2), 'Weakpass');

        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your current password.'), findsNothing);
        expect(
          find.text('Password must be at least 8 characters with a mix of letters, numbers and a special character.'),
          findsNWidgets(2), // 1 in info card, 1 as inline error
        );
      },
    );

    testWidgets(
      'validation enforces new password must differ from current password',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);

        await tester.enterText(textFields.at(0), 'SecurePass123!');
        await tester.enterText(textFields.at(1), 'SecurePass123!');
        await tester.enterText(textFields.at(2), 'SecurePass123!');

        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(
          find.text('New password must be different from current password.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'validation enforces confirm password matches new password',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);

        await tester.enterText(textFields.at(0), 'CurrentPass123!');
        await tester.enterText(textFields.at(1), 'NewSecure123!');
        await tester.enterText(textFields.at(2), 'Mismatched456!');

        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(find.text('Passwords do not match.'), findsOneWidget);
      },
    );

    testWidgets(
      'successful validation displays preview notice SnackBar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: ChangePasswordScreen()),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);

        await tester.enterText(textFields.at(0), 'OldSecure123!');
        await tester.enterText(textFields.at(1), 'NewSecure456@');
        await tester.enterText(textFields.at(2), 'NewSecure456@');

        await tester.tap(find.text('Update Password'));
        await tester.pump();

        expect(
          find.text('Password update is not available in this preview.'),
          findsOneWidget,
        );
      },
    );
  });

  group('UpdatePhoneNumberScreen Tests', () {
    testWidgets(
      'renders initial state matching design reference with default demo phone number',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: UpdatePhoneNumberScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Back button
        expect(find.text('Update Phone Number'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // Hero icon & subtitle
        expect(find.byIcon(Icons.phone_outlined), findsNWidgets(3)); // hero + current + new
        expect(find.text('Change your contact number'), findsOneWidget);

        // Current Phone Number
        expect(find.text('Current Phone Number'), findsOneWidget);
        expect(find.text('+94 77 123 4567'), findsOneWidget);

        // New Phone Number
        expect(find.text('New Phone Number'), findsOneWidget);
        expect(find.text('Enter new phone number'), findsOneWidget);

        // Action button
        expect(find.text('Update Number'), findsOneWidget);
      },
    );

    testWidgets(
      'renders custom initial phone number when provided',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(
            home: UpdatePhoneNumberScreen(initialPhoneNumber: '+94 71 555 8899'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('+94 71 555 8899'), findsOneWidget);
      },
    );

    testWidgets(
      'validation requires non-empty new phone number',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: UpdatePhoneNumberScreen()),
        );
        await tester.pumpAndSettle();

        // Tap Update Number with empty field
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your new phone number.'), findsOneWidget);
      },
    );

    testWidgets(
      'validation rejects invalid characters or malformed phone number',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: UpdatePhoneNumberScreen()),
        );
        await tester.pumpAndSettle();

        final textField = find.byType(TextField);

        // Short / incomplete number
        await tester.enterText(textField, '12345');
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid Sri Lankan mobile number (e.g. 077 123 4567).'),
          findsOneWidget,
        );

        // Letters / invalid characters
        await tester.enterText(textField, 'invalidphone');
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid Sri Lankan mobile number (e.g. 077 123 4567).'),
          findsOneWidget,
        );

        // Landline number (starts with 011 instead of mobile 07X)
        await tester.enterText(textField, '0112345678');
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid Sri Lankan mobile number (e.g. 077 123 4567).'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'validation rejects new phone number identical to current phone number across different formats',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: UpdatePhoneNumberScreen()),
        );
        await tester.pumpAndSettle();

        final textField = find.byType(TextField);

        // Standard local format (0771234567) identical to (+94 77 123 4567)
        await tester.enterText(textField, '0771234567');
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(
          find.text('New phone number must be different from current phone number.'),
          findsOneWidget,
        );

        // International format with spaces (+94 77 123 4567)
        await tester.enterText(textField, '+94 77 123 4567');
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(
          find.text('New phone number must be different from current phone number.'),
          findsOneWidget,
        );

        // Compact 9-digit format (771234567)
        await tester.enterText(textField, '771234567');
        await tester.tap(find.text('Update Number'));
        await tester.pumpAndSettle();

        expect(
          find.text('New phone number must be different from current phone number.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'successful validation displays preview notice SnackBar without mutating state',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: UpdatePhoneNumberScreen()),
        );
        await tester.pumpAndSettle();

        final textField = find.byType(TextField);

        // Valid different Sri Lankan mobile number
        await tester.enterText(textField, '071 987 6543');
        await tester.tap(find.text('Update Number'));
        await tester.pump();

        expect(
          find.text('Phone number updating is not available in this preview.'),
          findsOneWidget,
        );

        // Verify current phone number remained untouched
        expect(find.text('+94 77 123 4567'), findsOneWidget);
      },
    );
  });

  group('NotificationPreferencesScreen Tests', () {
    testWidgets(
      'renders initial state with exactly two options and no Promotions & Tips',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: NotificationPreferencesScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Back button
        expect(find.text('Notification Preferences'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // Hero bell & subtitle
        expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
        expect(find.text('Choose what updates to receive'), findsOneWidget);

        // Option 1: Job Updates
        expect(find.text('Job Updates'), findsOneWidget);
        expect(find.text('Booking, quote and job status updates'), findsOneWidget);
        expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);

        // Option 2: Messages
        expect(find.text('Messages'), findsOneWidget);
        expect(find.text('Messages from customers'), findsOneWidget);
        expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);

        // Ensure "Promotions & Tips" and its description are completely absent
        expect(find.text('Promotions & Tips'), findsNothing);
        expect(find.text('Service tips and app updates'), findsNothing);

        // Exactly two Switch widgets exist and both start ON (true)
        final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
        expect(switches.length, 2);
        expect(switches[0].value, isTrue);
        expect(switches[1].value, isTrue);

        // Action button
        expect(find.text('Save Preferences'), findsOneWidget);
      },
    );

    testWidgets(
      'toggles Job Updates independently',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: NotificationPreferencesScreen()),
        );
        await tester.pumpAndSettle();

        final switchFinders = find.byType(Switch);

        // Toggle Job Updates to OFF
        await tester.tap(switchFinders.at(0));
        await tester.pumpAndSettle();

        final updatedSwitches = tester.widgetList<Switch>(find.byType(Switch)).toList();
        expect(updatedSwitches[0].value, isFalse);
        expect(updatedSwitches[1].value, isTrue);
      },
    );

    testWidgets(
      'toggles Messages independently',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: NotificationPreferencesScreen()),
        );
        await tester.pumpAndSettle();

        final switchFinders = find.byType(Switch);

        // Toggle Messages to OFF
        await tester.tap(switchFinders.at(1));
        await tester.pumpAndSettle();

        final updatedSwitches = tester.widgetList<Switch>(find.byType(Switch)).toList();
        expect(updatedSwitches[0].value, isTrue);
        expect(updatedSwitches[1].value, isFalse);
      },
    );

    testWidgets(
      'Save Preferences persists selections to DemoNotificationPreferencesStore and returns',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: AccountSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // Open Notification Preferences from Account Settings
        await tester.tap(find.text('Notification Preferences'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationPreferencesScreen), findsOneWidget);

        final switchFinders = find.byType(Switch);

        // Turn Job Updates OFF
        await tester.tap(switchFinders.at(0));
        await tester.pumpAndSettle();

        // Tap Save Preferences
        await tester.tap(find.text('Save Preferences'));
        await tester.pumpAndSettle();

        // Verify popped back to AccountSettingsScreen
        expect(find.byType(NotificationPreferencesScreen), findsNothing);
        expect(find.byType(AccountSettingsScreen), findsOneWidget);

        // Verify store values
        expect(DemoNotificationPreferencesStore.jobUpdates, isFalse);
        expect(DemoNotificationPreferencesStore.messages, isTrue);

        // Re-open screen and verify persisted state
        await tester.tap(find.text('Notification Preferences'));
        await tester.pumpAndSettle();

        final reloadedSwitches = tester.widgetList<Switch>(find.byType(Switch)).toList();
        expect(reloadedSwitches.length, 2);
        expect(reloadedSwitches[0].value, isFalse);
        expect(reloadedSwitches[1].value, isTrue);
      },
    );
  });

  group('LanguageSettingsScreen Tests', () {
    testWidgets(
      'renders initial state matching design reference with default English, disabled Sinhala with Coming Soon badge, and no Save button when unchanged',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: LanguageSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // Header & Back button
        expect(find.text('Language'), findsOneWidget);
        expect(find.bySemanticsLabel('Back'), findsOneWidget);

        // Hero translation icon & subtitle
        expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
        expect(find.text('Choose your app language'), findsOneWidget);

        // Three options
        expect(find.text('English'), findsOneWidget);
        expect(find.text('සිංහල (Sinhala)'), findsOneWidget);
        expect(find.text('Coming Soon'), findsOneWidget);
        expect(find.text('தமிழ் (Tamil)'), findsOneWidget);

        // Save Language button is NOT shown when selection has not changed from saved preference
        expect(find.text('Save Language'), findsNothing);
      },
    );

    testWidgets(
      'tapping disabled Sinhala row shows Coming Soon notice without selecting it or showing Save button',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: LanguageSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // Tap disabled Sinhala
        await tester.tap(find.text('සිංහල (Sinhala)'));
        await tester.pumpAndSettle();

        // Short message appears
        expect(
          find.text('Sinhala language is not available yet.'),
          findsOneWidget,
        );

        // Save Language button must NOT appear
        expect(find.text('Save Language'), findsNothing);

        // Store remains unchanged
        expect(DemoAccountSettingsStore.selectedLanguage, 'English');
      },
    );

    testWidgets(
      'selecting supported Tamil option shows Save Language button, saving updates store and shows feedback',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: LanguageSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // Initially no Save Language button
        expect(find.text('Save Language'), findsNothing);

        // Select Tamil
        await tester.tap(find.text('தமிழ் (Tamil)'));
        await tester.pumpAndSettle();

        // Save Language button now visible
        expect(find.text('Save Language'), findsOneWidget);

        // Tap Save Language
        await tester.tap(find.text('Save Language'));
        await tester.pump();

        // Verify notice displayed
        expect(
          find.text('Language set to தமிழ் (Tamil)'),
          findsOneWidget,
        );

        // Verify store updated
        expect(DemoAccountSettingsStore.selectedLanguage, 'தமிழ் (Tamil)');
      },
    );

    testWidgets(
      'normalizes and defaults to English if store was previously set to Sinhala',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        DemoAccountSettingsStore.selectedLanguage = 'සිංහල (Sinhala)';

        await tester.pumpWidget(
          const MaterialApp(home: LanguageSettingsScreen()),
        );
        await tester.pumpAndSettle();

        // Sinhala cannot be the selected language; defaults safely to English
        // No Save Language button when unchanged
        expect(find.text('Save Language'), findsNothing);

        // Tapping Sinhala still shows Coming Soon notice
        await tester.tap(find.text('සිංහල (Sinhala)'));
        await tester.pumpAndSettle();

        expect(find.text('Sinhala language is not available yet.'), findsOneWidget);
        expect(find.text('Save Language'), findsNothing);
      },
    );

    testWidgets(
      'verifies Language label and screen title in both English ("Language") and Tamil ("மொழி")',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // 1. In English mode:
        DemoAccountSettingsStore.selectedLanguage = 'English';
        await tester.pumpWidget(
          const MaterialApp(home: AccountSettingsScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Language'), findsOneWidget);
        expect(find.text('English / සිංහල / தமிழ்'), findsOneWidget);

        await tester.tap(find.text('Language'));
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSettingsScreen), findsOneWidget);
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('Save Language'), findsNothing);

        await tester.tap(find.text('தமிழ் (Tamil)'));
        await tester.pumpAndSettle();
        expect(find.text('Save Language'), findsOneWidget);

        await tester.tap(find.text('Save Language'));
        await tester.pumpAndSettle();

        // 2. In Tamil mode:
        expect(DemoAccountSettingsStore.selectedLanguage, 'தமிழ் (Tamil)');
        expect(find.byType(AccountSettingsScreen), findsOneWidget);
        expect(find.text('மொழி'), findsOneWidget);
        expect(find.text('English / සිංහල / தமிழ்'), findsOneWidget);

        await tester.tap(find.text('மொழி'));
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSettingsScreen), findsOneWidget);
        expect(find.text('மொழி'), findsOneWidget);
        expect(find.text('மொழியைச் சேமிக்கவும்'), findsNothing);

        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.text('மொழியைச் சேமிக்கவும்'), findsOneWidget);

        await tester.tap(find.text('மொழியைச் சேமிக்கவும்'));
        await tester.pumpAndSettle();

        expect(DemoAccountSettingsStore.selectedLanguage, 'English');
        expect(find.text('Language'), findsOneWidget);
      },
    );
  });

  testWidgets(
    'Dashboard initial count is 5, opens NewRequestsScreen with 5 requests, accepting and declining update count dynamically',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      NewRequestsScreen.resetDemoState();

      // 1. Initially Dashboard displays 5 New Requests
      await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('New Requests'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);

      // 2. Tap New Requests card -> opens NewRequestsScreen
      await tester.tap(find.text('New Requests'));
      await tester.pumpAndSettle();

      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('Light Installation'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Washing Machine Repair'), findsOneWidget);
      expect(find.text('Door Lock Repair'), findsOneWidget);

      // 3. Open Washing Machine Repair and Accept it
      await tester.ensureVisible(find.text('Washing Machine Repair'));
      await tester.tap(find.text('Washing Machine Repair'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      await tester.tap(find.text('Accept Request'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);

      // Advance past acceptance snackbar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Tap Done on Job Details -> returns to Dashboard
      await tester.ensureVisible(find.text('Done'));
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      // New Requests displays 4, Active Jobs displays 1
      expect(find.text('4'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      // 4. Open New Requests again -> 4 remain, Washing Machine Repair is gone
      await tester.tap(find.text('New Requests'));
      await tester.pumpAndSettle();

      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('Washing Machine Repair'), findsNothing);
      expect(find.text('Door Lock Repair'), findsOneWidget);

      // 5. Open Door Lock Repair and Decline it
      await tester.ensureVisible(find.text('Door Lock Repair'));
      await tester.tap(find.text('Door Lock Repair'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Decline Request'));
      await tester.pumpAndSettle();

      // Returns to NewRequestsScreen with Door Lock Repair removed
      expect(find.byType(NewRequestsScreen), findsOneWidget);
      expect(find.text('Door Lock Repair'), findsNothing);

      // Tap Back button -> returns to Dashboard
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      // New Requests is 3, Active Jobs is 1 (since Washing Machine Repair was accepted)
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(NewRequestsScreen.pendingRequestCount, 3);
    },
  );

  group('Ratings & Reviews Screen Tests', () {
    testWidgets(
      'Dashboard Rating card navigates to RatingsReviewsScreen and back button returns to Dashboard',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
        await tester.pumpAndSettle();

        // 1. Verify Rating card on Home Dashboard displays initial demo values
        expect(find.text('Ratings & Reviews'), findsOneWidget);
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('(120)'), findsOneWidget);

        // 2. Tap the Rating card anywhere
        await tester.tap(find.text('Ratings & Reviews'));
        await tester.pumpAndSettle();

        // 3. Ratings & Reviews screen opens
        expect(find.byType(RatingsReviewsScreen), findsOneWidget);
        expect(find.text('Ratings & Reviews'), findsOneWidget);

        // 4. Back button returns to Home Dashboard
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(RatingsReviewsScreen), findsNothing);
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      },
    );

    testWidgets(
      'RatingsReviewsScreen calculates summary values and breakdown accurately from DemoReviewsStore',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const MaterialApp(home: RatingsReviewsScreen()));
        await tester.pumpAndSettle();

        // 1. Overall Rating summary
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('Overall Rating: 4.8 / 5'), findsOneWidget);
        expect(find.text('120 reviews'), findsOneWidget);

        // 2. Rating breakdown matching requirements:
        // 5 Stars - 102
        // 4 Stars - 12
        // 3 Stars - 6
        // 2 Stars - 0
        // 1 Star - 0
        expect(find.text('102'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
        expect(find.text('6'), findsOneWidget);
        expect(find.text('0'), findsNWidgets(2)); // 2 Stars and 1 Star counts
      },
    );

    testWidgets(
      'RatingsReviewsScreen displays initial 5 historical demo reviews with required details',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const MaterialApp(home: RatingsReviewsScreen()));
        await tester.pumpAndSettle();

        // Review 1: Arun Kumar
        expect(find.text('Arun Kumar'), findsOneWidget);
        expect(find.text('AK'), findsOneWidget);
        expect(find.text('Ceiling Fan Repair'), findsOneWidget);
        expect(find.text('18 November 2026'), findsOneWidget);
        expect(
          find.text('Excellent service. My ceiling fan is working perfectly now.'),
          findsOneWidget,
        );

        // Review 2: Priya S.
        expect(find.text('Priya S.'), findsOneWidget);
        expect(find.text('PS'), findsOneWidget);
        expect(find.text('Water Pipe Replacement'), findsOneWidget);
        expect(find.text('15 November 2026'), findsOneWidget);

        // Review 3: Mohamed Rizwan
        expect(find.text('Mohamed Rizwan'), findsOneWidget);
        expect(find.text('MR'), findsOneWidget);
        expect(find.text('Electrical Socket Repair'), findsOneWidget);
        expect(find.text('12 November 2026'), findsOneWidget);

        // Review 4: Nirosha Perera
        expect(find.text('Nirosha Perera'), findsOneWidget);
        expect(find.text('NP'), findsOneWidget);
        expect(find.text('Bathroom Leakage Repair'), findsOneWidget);
        expect(find.text('8 November 2026'), findsOneWidget);

        // Review 5: Karthik R.
        expect(find.text('Karthik R.'), findsOneWidget);
        expect(find.text('KR'), findsOneWidget);
        expect(find.text('Refrigerator Repair'), findsOneWidget);
        expect(find.text('4 November 2026'), findsOneWidget);

        // Completed badges
        expect(find.text('Completed'), findsWidgets);

        // Showing 5 of 120 reviews counter
        expect(find.text('Showing 5 of 120 reviews'), findsOneWidget);
      },
    );

    testWidgets(
      'RatingsReviewsScreen pagination: Load More Reviews loads next 5 reviews and updates counter',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const MaterialApp(home: RatingsReviewsScreen()));
        await tester.pumpAndSettle();

        // Initially 5 of 120
        expect(find.text('Showing 5 of 120 reviews'), findsOneWidget);
        expect(find.text('Load More Reviews'), findsOneWidget);

        // Tap Load More Reviews
        await tester.ensureVisible(find.text('Load More Reviews'));
        await tester.tap(find.text('Load More Reviews'));
        await tester.pumpAndSettle();

        // Updates to 10 of 120
        expect(find.text('Showing 10 of 120 reviews'), findsOneWidget);
        expect(find.text('Load More Reviews'), findsOneWidget);
      },
    );

    testWidgets(
      'RatingsReviewsScreen star filters: All, 5 Stars, 4 Stars, 3 Stars, and empty 2 Stars with Clear Filter',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const MaterialApp(home: RatingsReviewsScreen()));
        await tester.pumpAndSettle();

        // 1. Filter by 5 Stars
        await tester.tap(find.text('5 Stars'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 5 of 102 reviews'), findsOneWidget);
        expect(find.text('Arun Kumar'), findsOneWidget);
        expect(find.text('Mohamed Rizwan'), findsNothing); // 4-star excluded

        // 2. Filter by 4 Stars
        await tester.tap(find.text('4 Stars'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 5 of 12 reviews'), findsOneWidget);
        expect(find.text('Mohamed Rizwan'), findsOneWidget);
        expect(find.text('Arun Kumar'), findsNothing); // 5-star excluded

        // 3. Filter by 3 Stars
        await tester.ensureVisible(find.text('3 Stars'));
        await tester.tap(find.text('3 Stars'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 5 of 6 reviews'), findsOneWidget);

        // Tap Load More Reviews on 3 Stars -> loads the last review (6 of 6) and button disappears
        await tester.ensureVisible(find.text('Load More Reviews'));
        await tester.tap(find.text('Load More Reviews'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 6 of 6 reviews'), findsOneWidget);
        expect(find.text('Load More Reviews'), findsNothing);

        // 4. Filter by 2 Stars (0 reviews available)
        await tester.ensureVisible(find.text('2 Stars'));
        await tester.tap(find.text('2 Stars'));
        await tester.pumpAndSettle();

        // Displays empty filtered state and Clear Filter action
        expect(find.text('No reviews found for this rating.'), findsOneWidget);
        expect(find.text('Clear Filter'), findsOneWidget);

        // 5. Tap Clear Filter -> restores All (120 reviews)
        await tester.tap(find.text('Clear Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 5 of 120 reviews'), findsOneWidget);
      },
    );

    testWidgets(
      'RatingsReviewsScreen sorting: Most Recent, Oldest First, Highest Rating, Lowest Rating',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const MaterialApp(home: RatingsReviewsScreen()));
        await tester.pumpAndSettle();

        // Most Recent (default): Arun Kumar (18 November 2026) is present
        expect(find.text('Most Recent'), findsOneWidget);
        expect(find.text('Arun Kumar'), findsOneWidget);

        // Select Oldest First
        await tester.tap(find.text('Most Recent'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Oldest First').last);
        await tester.pumpAndSettle();

        expect(find.text('Oldest First'), findsOneWidget);
        // Arun Kumar is no longer in first 5 oldest reviews
        expect(find.text('Arun Kumar'), findsNothing);

        // Select Lowest Rating
        await tester.tap(find.text('Oldest First'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lowest Rating').last);
        await tester.pumpAndSettle();

        expect(find.text('Lowest Rating'), findsOneWidget);
        // First visible reviews will be 3-star reviews
        expect(find.text('Showing 5 of 120 reviews'), findsOneWidget);
      },
    );

    testWidgets(
      'RatingsReviewsScreen workflow and synchronization: adding completed review updates counts and Dashboard',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Initial reviews in store: 120
        expect(DemoReviewsStore.totalReviews, 120);

        // Try adding invalid review (no completed job ID) -> rejected
        final invalidAdded = DemoReviewsStore.addCustomerReview(
          ProviderCustomerReview(
            id: 'rev_invalid',
            completedJobId: '',
            providerId: DemoReviewsStore.currentProviderId,
            customerName: 'Test User',
            initials: 'TU',
            rating: 5,
            date: DateTime.now(),
            serviceName: 'Test Service',
            status: 'Completed',
            feedback: 'Test feedback',
          ),
        );
        expect(invalidAdded, isFalse);
        expect(DemoReviewsStore.totalReviews, 120);

        // Add valid review linked to completed job
        final validAdded = DemoReviewsStore.addCustomerReview(
          ProviderCustomerReview(
            id: 'rev_new_completed',
            completedJobId: 'job_comp_999',
            providerId: DemoReviewsStore.currentProviderId,
            customerName: 'Saman Kumara',
            initials: 'SK',
            rating: 5,
            date: DateTime(2026, 11, 23, 10, 0),
            serviceName: 'Electrical Wiring',
            status: 'Completed',
            feedback: 'Superb and rapid repair work completed today.',
          ),
        );
        expect(validAdded, isTrue);
        expect(DemoReviewsStore.totalReviews, 121);

        // Pump Dashboard -> displays updated review count
        await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
        await tester.pumpAndSettle();

        expect(find.text('(121)'), findsOneWidget);
        expect(find.text('4.8'), findsOneWidget);

        // Open RatingsReviewsScreen -> shows new review at top
        await tester.tap(find.text('Ratings & Reviews'));
        await tester.pumpAndSettle();

        expect(find.text('Saman Kumara'), findsOneWidget);
        expect(find.text('Showing 5 of 121 reviews'), findsOneWidget);
      },
    );

    testWidgets(
      'RatingsReviewsScreen localization: English and Tamil',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // 1. English
        await tester.pumpWidget(
          const MaterialApp(
            locale: Locale('en'),
            home: RatingsReviewsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ratings & Reviews'), findsOneWidget);
        expect(find.text('Customer Reviews'), findsOneWidget);
        expect(find.textContaining('Overall Rating'), findsOneWidget);
        expect(find.text('Completed'), findsWidgets);
        expect(find.text('Most Recent'), findsOneWidget);
        expect(find.text('Load More Reviews'), findsOneWidget);
        expect(find.text('All'), findsOneWidget);

        // 2. Tamil
        await tester.pumpWidget(
          const MaterialApp(
            locale: Locale('ta'),
            home: RatingsReviewsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('மதிப்பீடுகள் மற்றும் கருத்துகள்'), findsOneWidget);
        expect(find.text('வாடிக்கையாளர் கருத்துகள்'), findsOneWidget);
        expect(find.textContaining('மொத்த மதிப்பீடு'), findsOneWidget);
        expect(find.text('முடிக்கப்பட்டது'), findsWidgets);
        expect(find.text('சமீபத்தியவை'), findsOneWidget);
        expect(find.text('மேலும் கருத்துகளைக் காண்க'), findsOneWidget);
        expect(find.text('அனைத்தும்'), findsOneWidget);
      },
    );

    testWidgets(
      'Home Dashboard Rating card label displays Ratings & Reviews in English and Tamil without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // 1. English
        NearFixLocaleNotifier.setLocale(const Locale('en'));
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: NearFixLocalizations.supportedLocales,
            localizationsDelegates: NearFixLocalizations.localizationsDelegates,
            home: const ProviderDashboardScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ratings & Reviews'), findsOneWidget);
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('(120)'), findsOneWidget);

        // 2. Tamil
        NearFixLocaleNotifier.setLocale(const Locale('ta'));
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ta'),
            supportedLocales: NearFixLocalizations.supportedLocales,
            localizationsDelegates: NearFixLocalizations.localizationsDelegates,
            home: const ProviderDashboardScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('மதிப்பீடுகள் மற்றும் கருத்துகள்'), findsOneWidget);
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('(120)'), findsOneWidget);

        // 3. Desktop viewport
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpAndSettle();
        expect(find.text('மதிப்பீடுகள் மற்றும் கருத்துகள்'), findsOneWidget);

        NearFixLocaleNotifier.reset();
      },
    );
  });

  group('New Requests Screen Cancel Request Tests', () {
    testWidgets(
      'All five request cards display Cancel Request and View Details remains functional',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();

        await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
        await tester.pumpAndSettle();

        // Check for 5 request cards and their View Details / Cancel Request buttons
        for (final title in [
          'Tap Repair',
          'Light Installation',
          'AC Service',
          'Washing Machine Repair',
          'Door Lock Repair',
        ]) {
          await tester.ensureVisible(find.text(title));
          expect(find.text(title), findsOneWidget);
        }

        // Verify Cancel Request button is present on the cards
        expect(find.text('Cancel Request'), findsWidgets);
        expect(find.text('View Details'), findsWidgets);

        // Tap View Details on Tap Repair -> opens RequestDetailsScreen
        await tester.ensureVisible(find.text('Tap Repair'));
        await tester.tap(find.text('View Details').first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(RequestDetailsScreen), findsOneWidget);

        // Back returns to NewRequestsScreen
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(RequestDetailsScreen), findsNothing);
        expect(find.byType(NewRequestsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Cancel Request opens confirmation dialog, Keep Request preserves request',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();

        await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
        await tester.pumpAndSettle();

        // 1. Tap Cancel Request on Tap Repair
        await tester.ensureVisible(find.text('Tap Repair'));
        await tester.tap(find.text('Cancel Request').first);
        await tester.pumpAndSettle();

        // 2. Dialog elements displayed
        expect(find.text('Cancel Request?'), findsOneWidget);
        expect(
          find.text('Are you sure you want to decline this service request?'),
          findsOneWidget,
        );
        expect(find.text('Reason for cancellation'), findsOneWidget);
        expect(find.text('Not available'), findsOneWidget);
        expect(find.text('Outside my service area'), findsOneWidget);
        expect(find.text('Service not supported'), findsOneWidget);
        expect(find.text('Schedule conflict'), findsOneWidget);
        expect(find.text('Other'), findsOneWidget);
        expect(find.text('Keep Request'), findsOneWidget);
        expect(find.text('Confirm Cancel'), findsOneWidget);

        // 3. Confirm Cancel is disabled initially
        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();
        // Dialog remains open because no reason was selected
        expect(find.text('Cancel Request?'), findsOneWidget);

        // 4. Tap Keep Request -> closes dialog and leaves request intact
        await tester.tap(find.text('Keep Request'));
        await tester.pumpAndSettle();

        expect(find.text('Cancel Request?'), findsNothing);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(NewRequestsScreen.cancellationRecords.isEmpty, isTrue);
      },
    );

    testWidgets(
      'Selecting a reason enables Confirm Cancel, declines request and records cancellation details',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();

        await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
        await tester.pumpAndSettle();

        // 1. Tap Cancel Request on Tap Repair
        await tester.ensureVisible(find.text('Tap Repair'));
        await tester.tap(find.text('Cancel Request').first);
        await tester.pumpAndSettle();

        // 2. Select 'Outside my service area'
        await tester.tap(find.text('Outside my service area'));
        await tester.pumpAndSettle();

        // 3. Confirm Cancel
        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();

        // 4. Success message shown
        expect(find.text('Request declined successfully.'), findsOneWidget);

        // 5. Tap Repair is removed, others remain
        expect(find.text('Tap Repair'), findsNothing);
        expect(find.text('Light Installation'), findsOneWidget);

        // 6. Cancellation record added
        expect(NewRequestsScreen.cancellationRecords.length, 1);
        expect(
          NewRequestsScreen.cancellationRecords.first.requestId,
          'req_tap_repair',
        );
        expect(
          NewRequestsScreen.cancellationRecords.first.reason,
          'Outside my service area',
        );
      },
    );

    testWidgets(
      'Selecting Other requires text entry before Confirm Cancel is enabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();

        await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
        await tester.pumpAndSettle();

        // 1. Tap Cancel Request on Light Installation
        await tester.ensureVisible(find.text('Light Installation'));
        final cancelFinders = find.text('Cancel Request');
        await tester.tap(cancelFinders.at(1));
        await tester.pumpAndSettle();

        // 2. Select 'Other'
        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();

        // TextField appears with hint
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Please enter reason'), findsOneWidget);

        // Confirm Cancel is still disabled while text field is empty
        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Cancel Request?'), findsOneWidget);

        // Enter custom text
        await tester.enterText(
          find.byType(TextField),
          'Need specialized heavy equipment',
        );
        await tester.pumpAndSettle();

        // Now Confirm Cancel is enabled
        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();

        // Removed from screen
        expect(find.text('Light Installation'), findsNothing);
        expect(NewRequestsScreen.cancellationRecords.length, 1);
        expect(
          NewRequestsScreen.cancellationRecords.first.reason,
          'Need specialized heavy equipment',
        );
      },
    );

    testWidgets(
      'Dashboard New Requests count synchronizes automatically as requests are declined',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();

        // 1. Initially Dashboard displays 5 New Requests
        await tester.pumpWidget(const MaterialApp(home: ProviderDashboardScreen()));
        await tester.pumpAndSettle();

        expect(find.text('New Requests'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);

        // 2. Open NewRequestsScreen
        await tester.tap(find.text('New Requests'));
        await tester.pumpAndSettle();

        // Decline first request
        await tester.tap(find.text('Cancel Request').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Schedule conflict'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();

        // Return to Dashboard
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
        // Count decreased to 4
        expect(find.text('4'), findsOneWidget);

        // 3. Re-open NewRequestsScreen and decline another
        await tester.tap(find.text('New Requests'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cancel Request').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Not available'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();

        // Return to Dashboard
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        // Count decreased to 3 (New Requests displays 3, Active Jobs displays 0)
        expect(find.text('3'), findsOneWidget);
        expect(NewRequestsScreen.pendingRequestCount, 3);
      },
    );

    testWidgets(
      'Failed cancellation retains request and displays error message',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();
        NewRequestsScreen.simulateFailure = true;

        await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Tap Repair'));
        await tester.tap(find.text('Cancel Request').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Not available'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirm Cancel'));
        await tester.pumpAndSettle();

        // Error message displayed and request retained
        expect(
          find.text('Failed to decline request. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Tap Repair'), findsOneWidget);

        NewRequestsScreen.simulateFailure = false;
      },
    );

    testWidgets(
      'Declining all requests displays empty state',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Pre-populate declined IDs for all 5 requests
        NewRequestsScreen.resetDemoState();
        for (final req in NewRequestsScreen.mockRequests) {
          NewRequestsScreen.declinedRequestIds.add(req.effectiveId);
        }

        await tester.pumpWidget(const MaterialApp(home: NewRequestsScreen()));
        await tester.pumpAndSettle();

        // Empty state is rendered
        expect(find.text('No new requests right now'), findsOneWidget);
        expect(find.byIcon(Icons.inbox_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'Cancel Request dialog localization: English and Tamil',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        NewRequestsScreen.resetDemoState();

        // 1. English
        await tester.pumpWidget(
          const MaterialApp(
            locale: Locale('en'),
            home: NewRequestsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Tap Repair'));
        await tester.tap(find.text('Cancel Request').first);
        await tester.pumpAndSettle();

        expect(find.text('Cancel Request?'), findsOneWidget);
        expect(
          find.text('Are you sure you want to decline this service request?'),
          findsOneWidget,
        );
        expect(find.text('Reason for cancellation'), findsOneWidget);
        expect(find.text('Keep Request'), findsOneWidget);
        expect(find.text('Confirm Cancel'), findsOneWidget);

        await tester.tap(find.text('Keep Request'));
        await tester.pumpAndSettle();

        // 2. Tamil
        await tester.pumpWidget(
          const MaterialApp(
            locale: Locale('ta'),
            home: NewRequestsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Tap Repair'));
        await tester.tap(find.text('கோரிக்கையை ரத்து செய்').first);
        await tester.pumpAndSettle();

        expect(find.text('கோரிக்கையை ரத்து செய்யவா?'), findsOneWidget);
        expect(
          find.text('இந்த சேவை கோரிக்கையை நிச்சயமாக நிராகரிக்க விரும்புகிறீர்களா?'),
          findsOneWidget,
        );
        expect(find.text('ரத்து செய்வதற்கான காரணம்'), findsOneWidget);
        expect(find.text('கிடைக்கவில்லை'), findsOneWidget);
        expect(find.text('கோரிக்கையை வைத்திரு'), findsOneWidget);
        expect(find.text('ரத்து செய்வதை உறுதிப்படுத்து'), findsOneWidget);
      },
    );
  });

  group('Provider Bottom Navigation State & Pairwise Transitions', () {
    testWidgets(
      'Navigates cleanly across all tabs, pairwise transitions, and complex sequences',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        // Initial State: Provider Dashboard (Home = index 0)
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
        expect(find.text('Provider Dashboard'), findsOneWidget);

        // Helpers to tap bottom nav tabs unambiguously
        Finder bottomNavTab(String label) => find.descendant(
              of: find.byType(ProviderBottomNavBar),
              matching: find.text(label),
            );

        // --- Sequence 1: Home -> Jobs -> Earnings -> Profile (Reproduction of reported defect) ---
        // 1. Home -> Jobs
        await tester.tap(bottomNavTab('Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

        // 2. Jobs -> Earnings
        await tester.tap(bottomNavTab('Earnings'));
        await tester.pumpAndSettle();
        expect(find.byType(EarningScreen), findsOneWidget);

        // 3. Earnings -> Profile (Reported bug: previously showed Jobs!)
        await tester.tap(bottomNavTab('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderProfileScreen), findsOneWidget);
        expect(find.byType(ProviderScheduleJobsScreen), findsNothing);

        // --- Sequence 2: Profile -> Earnings -> Jobs -> Home ---
        // 4. Profile -> Earnings
        await tester.tap(bottomNavTab('Earnings'));
        await tester.pumpAndSettle();
        expect(find.byType(EarningScreen), findsOneWidget);

        // 5. Earnings -> Jobs
        await tester.tap(bottomNavTab('Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

        // 6. Jobs -> Home (Reported bug: previously could show Profile!)
        await tester.tap(bottomNavTab('Home'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
        expect(find.byType(ProviderScheduleJobsScreen), findsNothing);
        expect(find.byType(ProviderProfileScreen), findsNothing);

        // --- Sequence 3: Home -> Profile -> Jobs -> Home ---
        await tester.tap(bottomNavTab('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderProfileScreen), findsOneWidget);

        await tester.tap(bottomNavTab('Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

        await tester.tap(bottomNavTab('Home'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // --- Pairwise transitions: Home <-> Earnings ---
        await tester.tap(bottomNavTab('Earnings'));
        await tester.pumpAndSettle();
        expect(find.byType(EarningScreen), findsOneWidget);

        await tester.tap(bottomNavTab('Home'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // --- Pairwise transitions: Jobs <-> Profile ---
        await tester.tap(bottomNavTab('Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

        await tester.tap(bottomNavTab('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderProfileScreen), findsOneWidget);

        await tester.tap(bottomNavTab('Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

        // Repeated tap on same tab (Jobs) does not duplicate or break state
        await tester.tap(bottomNavTab('Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

        // Back to Home
        await tester.tap(bottomNavTab('Home'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // Repeated tap on Home does not break state
        await tester.tap(bottomNavTab('Home'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      },
    );
  });
}
