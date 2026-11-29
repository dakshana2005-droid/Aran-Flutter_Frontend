import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/request_details_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/nearfix/home/screens/upcoming_today_screen.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';

void main() {
  Widget buildDashboard({Locale locale = const Locale('en')}) {
    return MaterialApp(
      locale: locale,
      supportedLocales: NearFixLocalizations.supportedLocales,
      localizationsDelegates: NearFixLocalizations.localizationsDelegates,
      home: const ProviderDashboardScreen(),
    );
  }

  setUp(() {
    NewRequestsScreen.resetDemoState();
    BookingRepository.resetDemoState();
    DemoQuoteStore.clear();
  });

  group('Upcoming Today Functionality Tests', () {
    testWidgets(
      'Displays "No upcoming jobs today" when there are no eligible confirmed jobs scheduled for today',
      (WidgetTester tester) async {
        BookingRepository.clear();
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('No upcoming jobs today'), findsOneWidget);
        expect(find.text('Tap Repair'), findsNothing);
      },
    );

    testWidgets(
      'Preserves Tamil localization for Upcoming Today section header and empty state',
      (WidgetTester tester) async {
        BookingRepository.clear();
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard(locale: const Locale('ta')));
        await tester.pumpAndSettle();

        // Tamil section title and empty state text
        expect(find.text('இன்று வரவிருப்பவை'), findsOneWidget);
        expect(find.text('இன்று வரவிருக்கும் பணிகள் எதுவும் இல்லை'), findsOneWidget);
      },
    );

    testWidgets(
      'Accepting a request scheduled for Today adds it to Upcoming Today and updates counts',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Initial counts: New Requests = 5, Active Jobs = 3
        expect(find.text('5'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        // Initially AC Service is confirmed for today
        expect(find.text('AC Service'), findsOneWidget);

        // 1. Open New Requests
        await tester.tap(find.text('New Requests'));
        await tester.pumpAndSettle();

        expect(find.byType(NewRequestsScreen), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);

        // 2. Open Request Details for Tap Repair (scheduled for "Today; 10:00 AM")
        await tester.tap(find.text('Tap Repair'));
        await tester.pumpAndSettle();
        expect(find.byType(RequestDetailsScreen), findsOneWidget);

        // 3. Accept Request
        await tester.tap(find.text('Accept Request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Accept'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);

        // Advance snackbar
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // 4. Tap Done -> returns to Dashboard
        await tester.tap(find.text('Done'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // Dashboard counts updated: New Requests is 4, Active Jobs is 4
        expect(find.text('4'), findsNWidgets(2));

        // Upcoming Today now displays both the confirmed Tap Repair and AC Service jobs
        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('Colombo, Sri Lanka'), findsWidgets);
        expect(find.text('Confirmed'), findsWidgets);
        expect(find.text('No upcoming jobs today'), findsNothing);

        // 5. Tap "View All" on Upcoming Today section -> opens dedicated UpcomingTodayScreen
        await tester.tap(find.text('View All'));
        await tester.pumpAndSettle();

        expect(find.byType(UpcomingTodayScreen), findsOneWidget);
        expect(find.text('Total Upcoming Jobs: 2'), findsOneWidget);
        expect(find.text('2'), findsWidgets);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);

        // 6. Navigate Back to Dashboard
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(UpcomingTodayScreen), findsNothing);
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Accepting a request scheduled for a future date (Tomorrow) does NOT display in Upcoming Today',
      (WidgetTester tester) async {
        BookingRepository.clear();
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Open New Requests
        await tester.tap(find.text('New Requests'));
        await tester.pumpAndSettle();

        // AC Service is scheduled for "Tomorrow; 11:00 AM"
        await tester.ensureVisible(find.text('AC Service'));
        await tester.tap(find.text('AC Service'));
        await tester.pumpAndSettle();

        expect(find.byType(RequestDetailsScreen), findsOneWidget);

        // Accept AC Service
        await tester.tap(find.text('Accept Request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Accept'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);

        // Advance snackbar and tap Done
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Done'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // Active Jobs is 1, New Requests is 4
        expect(find.text('1'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);

        // Because AC Service is scheduled for tomorrow, Upcoming Today still shows empty state
        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('No upcoming jobs today'), findsOneWidget);
        expect(find.text('AC Service'), findsNothing);
      },
    );

    testWidgets(
      'Removing started, completed, or cancelled jobs removes them from Upcoming Today',
      (WidgetTester tester) async {
        BookingRepository.clear();
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Confirm Tap Repair for today
        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Initially displays Tap Repair in Upcoming Today
        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('No upcoming jobs today'), findsNothing);

        // 1. Transition booking to inProgress (started job)
        final tapBooking = BookingRepository.getBookingById('req_tap_repair');
        expect(tapBooking, isNotNull);

        BookingRepository.updateBooking(
          tapBooking!.copyWith(status: BookingStatus.inProgress),
        );
        await tester.pumpAndSettle();

        // Started job must NOT be in Upcoming Today -> displays empty state
        expect(find.text('Tap Repair'), findsNothing);
        expect(find.text('No upcoming jobs today'), findsOneWidget);

        // 2. Set to confirmed again -> appears in Upcoming Today
        BookingRepository.updateBooking(
          tapBooking.copyWith(status: BookingStatus.confirmed),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tap Repair'), findsOneWidget);

        // 3. Complete job -> removed from Upcoming Today
        BookingRepository.updateBooking(
          tapBooking.copyWith(status: BookingStatus.completed),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tap Repair'), findsNothing);
        expect(find.text('No upcoming jobs today'), findsOneWidget);

        // 4. Set to confirmed again -> appears in Upcoming Today
        BookingRepository.updateBooking(
          tapBooking.copyWith(status: BookingStatus.confirmed),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tap Repair'), findsOneWidget);

        // 5. Cancel booking -> removed from Upcoming Today
        BookingRepository.cancelBooking('req_tap_repair', reason: 'Customer cancelled');
        await tester.pumpAndSettle();
        expect(find.text('Tap Repair'), findsNothing);
        expect(find.text('No upcoming jobs today'), findsOneWidget);
      },
    );

    testWidgets(
      'Sri Lanka local date filtering accurately identifies today and ignores future/past dates',
      (WidgetTester tester) async {
        // Sri Lanka Standard Time is UTC+5:30
        final slNow = BookingRepository.getSriLankaNow();

        final todayBooking = BookingModel(
          id: 'NF-TEST-TODAY',
          providerId: 'ravi_ac_01',
          providerName: 'Test Provider',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: const ['Water Heater Service'],
          category: 'Plumbing',
          location: 'Colombo 03',
          locationLabel: 'Home',
          scheduledDate: DateTime(slNow.year, slNow.month, slNow.day),
          timeSlot: '11:00 AM – 01:00 PM',
          status: BookingStatus.confirmed,
          createdAt: DateTime.now(),
          estimatedTotal: 3000,
        );

        final futureBooking = BookingModel(
          id: 'NF-TEST-FUTURE',
          providerId: 'ravi_ac_01',
          providerName: 'Test Provider',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: const ['Roof Leak Inspection'],
          category: 'Roofing',
          location: 'Colombo 05',
          locationLabel: 'Home',
          scheduledDate: DateTime(slNow.year, slNow.month, slNow.day).add(const Duration(days: 3)),
          timeSlot: '10:00 AM – 12:00 PM',
          status: BookingStatus.confirmed,
          createdAt: DateTime.now(),
          estimatedTotal: 4000,
        );

        expect(BookingRepository.isScheduledToday(todayBooking), isTrue);
        expect(BookingRepository.isScheduledToday(futureBooking), isFalse);

        BookingRepository.updateBooking(todayBooking);
        BookingRepository.updateBooking(futureBooking);

        final upcoming = BookingRepository.getUpcomingTodayBookings();
        expect(upcoming.any((b) => b.id == 'NF-TEST-TODAY'), isTrue);
        expect(upcoming.any((b) => b.id == 'NF-TEST-FUTURE'), isFalse);
      },
    );

    testWidgets(
      'Prevent duplicate job cards in Upcoming Today when identical IDs or repeated entries exist',
      (WidgetTester tester) async {
        // Confirm same request twice
        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);
        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);

        final upcoming = BookingRepository.getUpcomingTodayBookings();
        final tapBookings = upcoming.where((b) => b.id == 'req_tap_repair').toList();
        expect(tapBookings.length, 1);
      },
    );

    testWidgets(
      'Accepting a request and navigating back via app bar back button updates Upcoming Today and Dashboard counts identically',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Initially 1 upcoming today job (AC Service)
        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);

        // Open New Requests
        await tester.tap(find.text('New Requests'));
        await tester.pumpAndSettle();

        // Tap Tap Repair
        await tester.tap(find.text('Tap Repair'));
        await tester.pumpAndSettle();

        // Accept request
        await tester.tap(find.text('Accept Request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Accept'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);

        // Advance snackbar
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Navigate back from Job Details via Back button (popping to New Requests)
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(NewRequestsScreen), findsOneWidget);

        // Navigate back from New Requests to Dashboard
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // Both jobs now appear in Upcoming Today on Dashboard
        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);

        // Open UpcomingTodayScreen
        await tester.tap(find.text('View All'));
        await tester.pumpAndSettle();

        expect(find.byType(UpcomingTodayScreen), findsOneWidget);
        expect(find.text('Total Upcoming Jobs: 2'), findsOneWidget);
        expect(find.text('2'), findsWidgets);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);
      },
    );

    testWidgets(
      'Dashboard and Upcoming Today maintain consistent booking data, provider isolation, and status exclusions',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Confirm Tap Repair for today
        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);

        // Verify Upcoming Today bookings directly from repository
        final upcoming = BookingRepository.getUpcomingTodayBookings();
        expect(upcoming.length, 2);
        expect(upcoming.map((b) => b.serviceNames.first).toSet(), containsAll(['AC Service', 'Tap Repair']));

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Active jobs count: 4 (NF-88242 confirmed, NF-88243 confirmed, NF-88241 inProgress, req_tap_repair confirmed)
        expect(find.text('4'), findsWidgets);

        // Upcoming Today section displays both
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);

        // Excluded: InProgress (Refrigerator Repair), Completed (Furniture Assembly), Cancelled (Garden Maintenance)
        expect(find.text('Refrigerator Repair'), findsNothing);
        expect(find.text('Furniture Assembly'), findsNothing);
        expect(find.text('Garden Maintenance'), findsNothing);
      },
    );
  });
}
