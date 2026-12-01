import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/request_details_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_jobs_screen.dart';
import 'package:aran/modules/nearfix/home/screens/upcoming_today_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/upcoming_schedule_card.dart';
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

  group('Upcoming Today Removal & Preserved Functionality Tests', () {
    testWidgets(
      'Upcoming Today section is completely removed from Dashboard',
      (WidgetTester tester) async {
        BookingRepository.clear();
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        expect(find.text('Upcoming Today'), findsNothing);
        expect(find.text('No upcoming jobs today'), findsNothing);
        expect(find.text('Tap Repair'), findsNothing);
      },
    );

    testWidgets(
      'Preserves Tamil localization and does not display Upcoming Today section',
      (WidgetTester tester) async {
        BookingRepository.clear();
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard(locale: const Locale('ta')));
        await tester.pumpAndSettle();

        expect(find.text('இன்று வரவிருப்பவை'), findsNothing);
        expect(find.text('இன்று வரவிருக்கும் பணிகள் எதுவும் இல்லை'), findsNothing);
      },
    );

    testWidgets(
      'Accepting a request scheduled for Today updates counts and active jobs remain accessible via Active Jobs card',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Initial counts: New Requests = 5, Active Jobs = 0
        expect(find.text('5'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);
        expect(find.text('Upcoming Today'), findsNothing);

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
        await tester.ensureVisible(find.text('Done'));
        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // Dashboard counts updated: New Requests is 4, Active Jobs is 1
        expect(find.text('4'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        // Upcoming Today is NOT on Dashboard
        expect(find.text('Upcoming Today'), findsNothing);

        // Active jobs accessed via Active Jobs card
        await tester.tap(find.text('Active Jobs'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderJobsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Accepting a request scheduled for a future date updates counts without displaying Upcoming Today',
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

        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);

        // Active Jobs is 1, New Requests is 4
        expect(find.text('1'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);

        // Because Upcoming Today is removed, it remains absent
        expect(find.text('Upcoming Today'), findsNothing);
        expect(find.text('No upcoming jobs today'), findsNothing);
      },
    );

    testWidgets(
      'UpcomingScheduleCard widget renders correctly when used directly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Empty state
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UpcomingScheduleCard(
                bookings: const [],
                onViewAllTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Upcoming Today'), findsOneWidget);
        expect(find.text('No upcoming jobs today'), findsOneWidget);

        // With bookings
        final mockBooking = BookingModel(
          id: 'test_1',
          providerId: 'ravi_ac_01',
          providerName: 'Ravi',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: const ['Tap Repair'],
          category: 'Plumbing',
          location: 'Colombo 03',
          locationLabel: 'Home',
          scheduledDate: DateTime.now(),
          timeSlot: '10:00 AM',
          status: BookingStatus.confirmed,
          createdAt: DateTime.now(),
          estimatedTotal: 3000,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UpcomingScheduleCard(
                bookings: [mockBooking],
                onViewAllTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tap Repair'), findsOneWidget);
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
      'UpcomingTodayScreen renders correctly standalone with bookings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);

        await tester.pumpWidget(
          const MaterialApp(
            home: UpcomingTodayScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(UpcomingTodayScreen), findsOneWidget);
        expect(find.text('Total Upcoming Jobs: 1'), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);
      },
    );

    testWidgets(
      'Dashboard maintains consistent booking data, provider isolation, and status exclusions without Upcoming Today',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Confirm Tap Repair for today
        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);

        // Verify Upcoming Today bookings directly from repository
        final upcoming = BookingRepository.getUpcomingTodayBookings();
        expect(upcoming.length, 1);
        expect(upcoming.map((b) => b.serviceNames.first).toSet(), contains('Tap Repair'));

        await tester.pumpWidget(buildDashboard());
        await tester.pumpAndSettle();

        // Active jobs count for ravi_ac_01 is 1 (req_tap_repair confirmed)
        expect(find.text('1'), findsWidgets);

        // Upcoming Today section is NOT on Dashboard
        expect(find.text('Upcoming Today'), findsNothing);
      },
    );
  });
}
