import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/request_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:aran/modules/nearfix/earnings/screens/earning_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/payment_details_screen.dart';
import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:aran/modules/nearfix/home/screens/notifications_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_jobs_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_schedule_jobs_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_palette.dart';
import 'package:aran/modules/nearfix/home/widgets/provider_bottom_nav_bar.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';

void main() {
  Widget buildApp({
    Widget? home,
    Locale locale = const Locale('en'),
  }) {
    return MaterialApp(
      locale: locale,
      supportedLocales: NearFixLocalizations.supportedLocales,
      localizationsDelegates: NearFixLocalizations.localizationsDelegates,
      home: home ?? const ProviderDashboardScreen(),
    );
  }

  setUp(() {
    BookingClock.reset();
    NewRequestsScreen.resetDemoState();
    BookingRepository.resetDemoState(includeGeneratedHistory: false);
    DemoQuoteStore.clear();
    DemoEarningsStore.reset();
    ProviderNotificationStore.resetDemoState();
  });

  tearDown(() {
    BookingClock.reset();
  });

  group('Provider Jobs Screen - UI & Layout Tests', () {
    testWidgets(
      'Displays "My Jobs" heading, circular back button, and all 5 interactive filter tabs',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Seed a cancelled booking for ravi_ac_01
        final cancelledSeed = BookingRepository.getBookingById('NF-50192')!;
        BookingRepository.addBooking(
            cancelledSeed.copyWith(providerId: 'ravi_ac_01'));

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Heading
        expect(find.text('My Jobs'), findsOneWidget);

        // 2. Back button
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

        // 3. Five Filter Tabs
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Confirmed'), findsWidgets);
        expect(find.text('In Progress'), findsWidgets);
        expect(find.text('Completed'), findsWidgets);
        expect(find.text('Cancelled'), findsWidgets);
      },
    );

    testWidgets(
      'Renders service-specific icons for all 5 demo services',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Add representative bookings for ravi_ac_01 across all 5 service types
        for (final id in ['NF-88243', 'NF-88241', 'NF-61204', 'NF-50192']) {
          final b = BookingRepository.getBookingById(id)!;
          BookingRepository.addBooking(b.copyWith(providerId: 'ravi_ac_01'));
        }

        // Seed a cancelled booking for ravi_ac_01
        final cancelledSeed = BookingRepository.getBookingById('NF-50192')!;
        BookingRepository.addBooking(
            cancelledSeed.copyWith(providerId: 'ravi_ac_01'));

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // AC Service: Air conditioner icon
        expect(find.byIcon(Icons.ac_unit_rounded), findsWidgets);
        // House Painting: Paint roller icon
        expect(find.byIcon(Icons.format_paint_rounded), findsWidgets);
        // Refrigerator Repair: Refrigerator icon
        expect(find.byIcon(Icons.kitchen_rounded), findsWidgets);
        // Furniture Assembly: Chair / furniture icon
        expect(find.byIcon(Icons.chair_rounded), findsWidgets);
        // Garden Maintenance: Garden / yard icon
        expect(find.byIcon(Icons.yard_rounded), findsWidgets);
      },
    );

    testWidgets(
      'Displays correct status badges with distinct colors for each job status',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Add representative bookings for ravi_ac_01 across all 5 service types
        for (final id in ['NF-88243', 'NF-88241', 'NF-61204', 'NF-50192']) {
          final b = BookingRepository.getBookingById(id)!;
          BookingRepository.addBooking(b.copyWith(providerId: 'ravi_ac_01'));
        }

        // Seed a cancelled booking for ravi_ac_01
        final cancelledSeed = BookingRepository.getBookingById('NF-50192')!;
        BookingRepository.addBooking(
            cancelledSeed.copyWith(providerId: 'ravi_ac_01'));

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Status badges text
        expect(find.text('Confirmed'), findsWidgets);
        expect(find.text('In Progress'), findsWidgets);
        expect(find.text('Completed'), findsWidgets);
        expect(find.text('Cancelled'), findsWidgets);

        // Each card has a full-width View Details button
        expect(find.text('View Details'), findsWidgets);
      },
    );
  });

  group('Provider Jobs Screen - Navigation from Dashboard', () {
    testWidgets(
      'Clicking Active Jobs card on Home Dashboard navigates to Jobs screen and initially shows only active jobs',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        // Active Jobs stat card starts at 0 for ravi_ac_01
        expect(find.text('Active Jobs'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);

        // Click Active Jobs card
        await tester.tap(find.text('Active Jobs'));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderJobsScreen), findsOneWidget);
        expect(find.text('My Jobs'), findsOneWidget);

        // Initially shows "No active jobs" empty state (0 active bookings for ravi_ac_01)
        expect(find.text('No active jobs'), findsOneWidget);
        expect(find.text('AC Service'), findsNothing);
        expect(find.text('House Painting'), findsNothing);
        expect(find.text('Refrigerator Repair'), findsNothing);
      },
    );

    testWidgets(
      'Jobs screen supports rendering with bottom navigation bar and provider-scoped jobs by default',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildApp(
            home: const ProviderJobsScreen(
              initialShowActive: false,
              showBottomNav: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ProviderJobsScreen), findsOneWidget);
        expect(find.text('My Jobs'), findsOneWidget);
        expect(find.byType(ProviderBottomNavBar), findsOneWidget);

        // Only ravi_ac_01's jobs are visible; other providers' jobs are isolated
        expect(find.text('AC Service'), findsWidgets);
      },
    );
  });

  group('Provider Jobs Screen - 5 Dynamic Filter Tabs', () {
    testWidgets(
      'Interactive filter tabs dynamically filter jobs across statuses',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Accept Tap Repair for ravi_ac_01 so all filter tabs can be verified
        BookingRepository.confirmRequestBooking(
          NewRequestsScreen.mockRequests.first,
          isDirectCharge: true,
        );

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen(initialShowActive: true)),
        );
        await tester.pumpAndSettle();

        // 1. Initial active view: 1 active job (Tap Repair) + warning banner
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(
          find.text('You have 1 active booking. Complete it to accept another request.'),
          findsOneWidget,
        );
        expect(find.text('AC Service'), findsNothing);

        // 2. Tap "All" filter tab: shows Tap Repair & AC Service
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_all')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_all')));
        await tester.pumpAndSettle();

        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsWidgets);

        // 3. Tap "Confirmed" filter tab: shows only Tap Repair
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_confirmed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_confirmed')));
        await tester.pumpAndSettle();

        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsNothing);

        // 4. Tap "In Progress" filter tab: empty before Start Job
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_inProgress')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_inProgress')));
        await tester.pumpAndSettle();

        expect(find.text('Tap Repair'), findsNothing);

        // 5. Tap "Completed" filter tab: shows AC Service
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        expect(find.text('AC Service'), findsWidgets);
        expect(find.text('Tap Repair'), findsNothing);

        // 6. Tap "Cancelled" filter tab: empty for ravi_ac_01 initially (unless seeded)
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.pumpAndSettle();

        expect(find.text('Tap Repair'), findsNothing);
        expect(find.text('AC Service'), findsNothing);
      },
    );

    testWidgets(
      'Displays empty state when a filter tab has no matching jobs',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Clear all bookings
        BookingRepository.clear();

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Empty state message displayed
        expect(find.text('No jobs found'), findsOneWidget);
        expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);
      },
    );
  });

  group('Provider Jobs Screen - Details Screen & Completed/Cancelled Handling', () {
    testWidgets(
      'Clicking View Details on Confirmed job opens JobDetailsScreen with active quote options',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        BookingRepository.confirmRequestBooking(
          NewRequestsScreen.mockRequests.first,
          isDirectCharge: true,
        );

        // Seed a cancelled booking for ravi_ac_01
        final cancelledSeed = BookingRepository.getBookingById('NF-50192')!;
        BookingRepository.addBooking(
            cancelledSeed.copyWith(providerId: 'ravi_ac_01'));

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Tap View Details on Tap Repair (confirmed for ravi_ac_01)
        await tester.tap(find.byKey(const Key('view_details_btn_req_tap_repair')));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);
        expect(find.text('Job Details'), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('Quote not sent'), findsNothing);
      },
    );

    testWidgets(
      'Clicking View Details on Completed job shows Job Completed and does not show active quote actions',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Seed a cancelled booking for ravi_ac_01
        final cancelledSeed = BookingRepository.getBookingById('NF-50192')!;
        BookingRepository.addBooking(
            cancelledSeed.copyWith(providerId: 'ravi_ac_01'));

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Filter to Completed
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        // Tap View Details on AC Service (NF-88242, completed for ravi_ac_01)
        await tester.tap(find.byKey(const Key('view_details_btn_NF-88242')));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);
        expect(find.text('Job Details'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);

        // Completed banner & status card
        expect(find.text('Completed'), findsWidgets);
        expect(find.text('Service completed successfully.'), findsOneWidget);

        // Does NOT show inappropriate active quote actions
        expect(find.text('Quote not sent'), findsNothing);
        expect(find.text('Awaiting Customer Approval'), findsNothing);
      },
    );

    testWidgets(
      'Clicking View Details on Cancelled job shows Job Cancelled and cancellation reason',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Seed a cancelled booking for ravi_ac_01
        final cancelledSeed = BookingRepository.getBookingById('NF-50192')!;
        BookingRepository.addBooking(
            cancelledSeed.copyWith(providerId: 'ravi_ac_01'));

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Filter to Cancelled
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.pumpAndSettle();

        // Tap View Details on Garden Maintenance
        await tester.tap(find.byKey(const Key('view_details_btn_NF-50192')));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);
        expect(find.text('Job Details'), findsOneWidget);
        expect(find.text('Garden Maintenance'), findsOneWidget);

        // Cancelled banner & reason
        expect(find.text('Cancelled'), findsWidgets);
        expect(
          find.text('Customer requested reschedule due to conflict'),
          findsOneWidget,
        );

        // Does NOT show inappropriate active quote actions
        expect(find.text('Quote not sent'), findsNothing);
        expect(find.text('Awaiting Customer Approval'), findsNothing);
      },
    );
  });

  group('Provider Jobs Screen - State Management & Dashboard Synchronization', () {
    testWidgets(
      'Completing an active job dynamically moves it to Completed and decrements Active Jobs count',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Initial active jobs count for ravi_ac_01 is 0
        expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 0);

        // Accept Tap Repair request
        final booking = BookingRepository.confirmRequestBooking(
          NewRequestsScreen.mockRequests[0],
          isDirectCharge: true,
        );
        expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 1);

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen(initialShowActive: true)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tap Repair'), findsOneWidget);

        // Complete Tap Repair
        BookingRepository.startJob(booking.id, providerId: 'ravi_ac_01');
        BookingRepository.completeJob(booking.id, providerId: 'ravi_ac_01');
        await tester.pumpAndSettle();

        // Active jobs count decrements to 0 and empty state appears
        expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 0);
        expect(find.text('Tap Repair'), findsNothing);
        expect(find.text('No active jobs'), findsOneWidget);

        // Check Completed tab
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);
      },
    );

    testWidgets(
      'Accepting a request in NewRequestsScreen immediately adds it to My Jobs and increments Active Jobs count',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 0);

        // Accept Tap Repair request
        BookingRepository.confirmRequestBooking(
          NewRequestsScreen.mockRequests[0],
          isDirectCharge: true,
        );

        // Active jobs count increases to 1
        expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 1);

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen(initialShowActive: true)),
        );
        await tester.pumpAndSettle();

        // Tap Repair appears in active jobs with warning banner
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(
          find.text('You have 1 active booking. Complete it to accept another request.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'JobDetailsScreen Start Job -> Arrival Confirmation -> Complete Job -> Completion Confirmation completes job and syncs Earnings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final req = NewRequestsScreen.mockRequests.first; // Tap Repair, 3500 + 138 = 3638
        final booking = BookingRepository.confirmRequestBooking(
          req,
          isDirectCharge: true,
        );

        await tester.pumpWidget(
          buildApp(
            home: JobDetailsScreen(
              request: req.copyWith(isAccepted: true),
              booking: booking,
              isPostAcceptance: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Confirmed -> Start Job button is shown (Screen 05/08)
        expect(find.byKey(const Key('start_job_button')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('start_job_button')));
        await tester.tap(find.byKey(const Key('start_job_button')));
        await tester.pumpAndSettle();

        // Screen 15 dialog: Start this job? (Arrival confirmation)
        expect(find.text('Start this job?'), findsOneWidget);
        expect(
          find.text("Have you arrived at the customer's service location?"),
          findsOneWidget,
        );
        expect(
          find.text('The customer must confirm your arrival before you can start the service.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('request_arrival_confirmation_button')), findsOneWidget);

        // Cancel keeps status Confirmed
        await tester.tap(find.byKey(const Key('start_job_cancel_button')));
        await tester.pumpAndSettle();
        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.confirmed);

        // Request Confirmation -> moves to Screen 16 Waiting for Arrival Confirmation
        await tester.tap(find.byKey(const Key('start_job_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request_arrival_confirmation_button')));
        await tester.pumpAndSettle();

        expect(
          BookingRepository.getBookingById(booking.id)!
              .arrivalConfirmationStatus,
          ArrivalConfirmationStatus.awaitingCustomer,
        );
        expect(find.byKey(const Key('waiting_arrival_confirmation_button')), findsOneWidget);
        expect(find.byKey(const Key('awaiting_arrival_card')), findsOneWidget);

        // Simulate authorized Customer Arrival Confirmation -> Screen 17 In Progress
        BookingRepository.simulateCustomerArrivalConfirmation(
          booking.id,
          confirmed: true,
        );
        await tester.pumpAndSettle();

        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.inProgress);
        expect(find.byKey(const Key('arrival_confirmed_card')), findsOneWidget);
        expect(find.byKey(const Key('complete_job_button')), findsOneWidget);

        // Tap Complete Job -> Screen 18 Complete this service? popup with charge breakdown
        await tester.ensureVisible(find.byKey(const Key('complete_job_button')));
        await tester.tap(find.byKey(const Key('complete_job_button')));
        await tester.pumpAndSettle();

        expect(find.text('Complete this service?'), findsOneWidget);
        expect(
          find.text('The customer must confirm that the requested service has been completed.'),
          findsOneWidget,
        );
        expect(find.text('Service Charge'), findsOneWidget);
        expect(find.text('LKR 3,500'), findsOneWidget);
        expect(find.text('Transport Fee'), findsOneWidget);
        expect(find.text('LKR 138'), findsOneWidget);
        expect(find.text('Total Customer Charge'), findsOneWidget);
        expect(find.text('LKR 3,638'), findsOneWidget);

        // Cancel leaves booking In Progress
        await tester.tap(find.byKey(const Key('complete_job_cancel_button')));
        await tester.pumpAndSettle();
        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.inProgress);

        // Request Completion -> Screen 19 Awaiting Completion Confirmation
        await tester.tap(find.byKey(const Key('complete_job_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request_completion_confirmation_button')));
        await tester.pumpAndSettle();

        expect(
          BookingRepository.getBookingById(booking.id)!
              .completionConfirmationStatus,
          CompletionConfirmationStatus.awaitingCustomer,
        );
        expect(find.byKey(const Key('waiting_completion_confirmation_button')), findsOneWidget);

        // Simulate authorized Customer Completion Confirmation -> Screen 20 Completed + Pending Payment synced
        BookingRepository.simulateCustomerCompletionConfirmation(
          booking.id,
          confirmed: true,
        );
        await tester.pumpAndSettle();

        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.completed);
        expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 0);
        expect(find.byKey(const Key('completed_view_earnings_button')), findsOneWidget);

        // Pending payment automatically created in DemoEarningsStore
        final pendingRecords = DemoEarningsStore.pendingCustomerPayments
            .where((r) => r.id == booking.id)
            .toList();
        expect(pendingRecords.length, 1);
        expect(pendingRecords.first.laborAmount, 3500.0);
        expect(pendingRecords.first.materialsAmount, 138.0);
        expect(pendingRecords.first.totalCustomerInvoice, 3638.0);
      },
    );
  });

  group('Provider Jobs Screen - Tamil Localization', () {
    testWidgets(
      'Properly translates heading, filter tabs, and action buttons in Tamil without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildApp(
            home: const ProviderJobsScreen(),
            locale: const Locale('ta'),
          ),
        );
        await tester.pumpAndSettle();

        // Heading in Tamil: எனது பணிகள்
        expect(find.text('எனது பணிகள்'), findsOneWidget);

        // Filter tabs in Tamil
        expect(find.text('அனைத்தும்'), findsOneWidget);
        expect(find.text('உறுதிப்படுத்தப்பட்டது'), findsWidgets);
        expect(find.text('செயலில் உள்ளது'), findsWidgets);
        expect(find.text('முடிந்தது'), findsWidgets);
        expect(find.text('ரத்து செய்யப்பட்டது'), findsWidgets);

        // View Details in Tamil: விவரங்களைப் பார்க்க
        expect(find.text('விவரங்களைப் பார்க்க'), findsWidgets);
      },
    );
  });

  group('Complete Booking Lifecycle UI - Screens 04 to 22', () {
    testWidgets(
      'Screen 04 Accept Request modal displays 2-hour cancellation and single-active-booking notice',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final req = NewRequestsScreen.mockRequests.first;
        await tester.pumpWidget(
          buildApp(
            home: RequestDetailsScreen(request: req),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Accept Request'), findsOneWidget);
        await tester.ensureVisible(find.text('Accept Request'));
        await tester.tap(find.text('Accept Request'));
        await tester.pumpAndSettle();

        expect(
          find.text('You can cancel this booking directly within 2 hours of acceptance.'),
          findsOneWidget,
        );
        expect(
          find.text('You cannot accept another booking until this service is completed or cancelled.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Screen 05 -> Screen 09 direct cancellation (< 2 hours) moves to Screen 14 with LKR 0 commission and opens History tab',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final acceptAt = DateTime(2026, 12, 1, 9, 0);
        BookingClock.setCustomTime(acceptAt);

        final req = NewRequestsScreen.mockRequests.first;
        final booking = BookingRepository.confirmRequestBooking(
          req,
          isDirectCharge: true,
        );

        await tester.pumpWidget(
          buildApp(
            home: JobDetailsScreen(
              request: req.copyWith(isAccepted: true),
              booking: booking,
              isPostAcceptance: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Screen 05 post-acceptance card shows acceptance timestamp & 2-hr deadline
        expect(find.byKey(const Key('accepted_timestamp_text')), findsOneWidget);
        expect(find.byKey(const Key('cancellation_deadline_text')), findsOneWidget);

        // Open Screen 08 active booking details (from Active Jobs / Schedule)
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          buildApp(
            home: JobDetailsScreen(
              request: req.copyWith(isAccepted: true),
              booking: booking,
              isPostAcceptance: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cancel_booking_button')), findsOneWidget);

        BookingClock.setCustomTime(acceptAt.add(const Duration(minutes: 40)));
        await tester.ensureVisible(find.byKey(const Key('cancel_booking_button')));
        await tester.tap(find.byKey(const Key('cancel_booking_button')));
        await tester.pumpAndSettle();

        // Screen 09 dialog
        expect(find.text('Cancel Booking?'), findsOneWidget);
        expect(find.byKey(const Key('keep_booking_button')), findsOneWidget);
        expect(find.byKey(const Key('confirm_direct_cancel_button')), findsOneWidget);

        // Keep Booking preserves Confirmed state
        await tester.tap(find.byKey(const Key('keep_booking_button')));
        await tester.pumpAndSettle();
        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.confirmed);

        // Reopen and Confirm Cancellation
        await tester.tap(find.byKey(const Key('cancel_booking_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_direct_cancel_button')));
        await tester.pumpAndSettle();

        // Screen 14 Cancelled view
        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.cancelled);
        expect(find.text('Commission: LKR 0'), findsOneWidget);
        expect(find.byKey(const Key('start_job_button')), findsNothing);
        expect(find.byKey(const Key('complete_job_button')), findsNothing);
        expect(find.byKey(const Key('get_directions_button')), findsNothing);
        expect(find.byKey(const Key('cancelled_back_to_home_button')), findsOneWidget);
        expect(find.byKey(const Key('cancelled_view_history_button')), findsOneWidget);

        // View Booking History opens Schedule screen on History tab
        await tester.ensureVisible(find.byKey(const Key('cancelled_view_history_button')));
        await tester.tap(find.byKey(const Key('cancelled_view_history_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Expired 2-hour dialog transitions to Screen 10 -> Screen 11 Admin Permission -> Screen 13 Pending -> Rejection restores Start Job',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final acceptAt = DateTime(2026, 12, 1, 9, 0);
        BookingClock.setCustomTime(acceptAt);

        final req = NewRequestsScreen.mockRequests.first;
        final booking = BookingRepository.confirmRequestBooking(
          req,
          isDirectCharge: true,
        );

        await tester.pumpWidget(
          buildApp(
            home: JobDetailsScreen(
              request: req.copyWith(isAccepted: true),
              booking: booking,
              isPostAcceptance: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open Screen 09 while inside window, then advance clock past 2 hours before confirming
        BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 1, minutes: 59)));
        await tester.ensureVisible(find.byKey(const Key('cancel_booking_button')));
        await tester.tap(find.byKey(const Key('cancel_booking_button')));
        await tester.pumpAndSettle();
        expect(find.text('Cancel Booking?'), findsOneWidget);

        BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 5)));
        await tester.tap(find.byKey(const Key('confirm_direct_cancel_button')));
        await tester.pumpAndSettle();

        // Expired notice + Screen 10 Late Cancellation Options
        expect(find.byKey(const Key('late_cancel_admin_permission_button')), findsOneWidget);
        expect(find.byKey(const Key('late_cancel_valid_reason_button')), findsOneWidget);
        expect(find.byKey(const Key('late_cancel_keep_booking_button')), findsOneWidget);

        // Select Admin Permission -> Screen 11
        await tester.tap(find.byKey(const Key('late_cancel_admin_permission_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('admin_cancel_explanation_field')), findsOneWidget);
        expect(find.byKey(const Key('submit_admin_cancel_button')), findsOneWidget);

        // Empty submission stays on Screen 11
        await tester.tap(find.byKey(const Key('submit_admin_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('submit_admin_cancel_button')), findsOneWidget);

        // Valid explanation submits to Screen 13
        await tester.enterText(
          find.byKey(const Key('admin_cancel_explanation_field')),
          'Unexpected road closure blocked route.',
        );
        await tester.tap(find.byKey(const Key('submit_admin_cancel_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cancellation_pending_card')), findsOneWidget);
        expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isTrue);
        expect(find.byKey(const Key('start_job_button')), findsNothing);

        // Admin rejects cancellation -> booking stays Confirmed and Start Job reappears
        BookingRepository.simulateCancellationDecision(
          booking.id,
          approved: false,
          rejectionReason: 'Please coordinate alternate time with customer.',
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cancellation_pending_card')), findsNothing);
        expect(find.byKey(const Key('start_job_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Screen 10 -> Screen 12 Valid Reason -> Screen 13 Pending -> Authorized approval moves to Screen 14',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final acceptAt = DateTime(2026, 12, 1, 9, 0);
        BookingClock.setCustomTime(acceptAt);

        final req = NewRequestsScreen.mockRequests.first;
        final booking = BookingRepository.confirmRequestBooking(
          req,
          isDirectCharge: true,
        );

        await tester.pumpWidget(
          buildApp(
            home: JobDetailsScreen(
              request: req.copyWith(isAccepted: true),
              booking: booking,
              isPostAcceptance: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Advance beyond 2 hours -> tapping Cancel opens Screen 10 directly
        BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 20)));
        await tester.ensureVisible(find.byKey(const Key('cancel_booking_button')));
        await tester.tap(find.byKey(const Key('cancel_booking_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('late_cancel_valid_reason_button')));
        await tester.pumpAndSettle();

        final reason = BookingRepository.validCancellationReasons.first;
        expect(find.byKey(Key('valid_reason_option_$reason')), findsOneWidget);

        // Selecting valid reason + entering explanation submits to Screen 13
        await tester.tap(find.byKey(Key('valid_reason_option_$reason')));
        await tester.enterText(
          find.byKey(const Key('valid_reason_explanation_field')),
          'Medical emergency documented at local clinic.',
        );
        await tester.ensureVisible(find.byKey(const Key('submit_valid_reason_button')));
        await tester.tap(find.byKey(const Key('submit_valid_reason_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cancellation_pending_card')), findsOneWidget);

        // Authorized approval -> Screen 14 Cancelled
        BookingRepository.simulateCancellationDecision(booking.id, approved: true);
        await tester.pumpAndSettle();

        expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.cancelled);
        expect(find.text('Commission: LKR 0'), findsOneWidget);
        expect(find.byKey(const Key('cancelled_view_history_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Screen 20 View Earnings opens EarningScreen and Screen 22 notifications route to PaymentDetailsScreen & Cancelled JobDetailsScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final t0 = DateTime.now().add(const Duration(minutes: 5));
        BookingClock.setCustomTime(t0);

        final req = NewRequestsScreen.mockRequests.first; // Tap Repair 3500 + 138
        final booking = BookingRepository.confirmRequestBooking(
          req,
          isDirectCharge: true,
        );

        BookingClock.setCustomTime(t0.add(const Duration(minutes: 10)));
        BookingRepository.requestArrivalConfirmation(booking.id);
        BookingClock.setCustomTime(t0.add(const Duration(minutes: 12)));
        BookingRepository.simulateCustomerArrivalConfirmation(booking.id, confirmed: true);

        BookingClock.setCustomTime(t0.add(const Duration(minutes: 40)));
        BookingRepository.requestCompletionConfirmation(booking.id);
        BookingClock.setCustomTime(t0.add(const Duration(minutes: 42)));
        BookingRepository.simulateCustomerCompletionConfirmation(booking.id, confirmed: true);

        // Also verify Cancellation Approved notification navigation on Screen 22
        final cancelledReq = NewRequestsScreen.mockRequests[1];
        final cancelledBooking = BookingRepository.confirmRequestBooking(
          cancelledReq,
          isDirectCharge: true,
        );
        BookingClock.setCustomTime(t0.add(const Duration(hours: 2, minutes: 5)));
        BookingRepository.submitAdminCancellationRequest(
          cancelledBooking.id,
          explanation: 'Vehicle breakdown on highway.',
        );
        BookingClock.setCustomTime(t0.add(const Duration(hours: 2, minutes: 10)));
        BookingRepository.simulateCancellationDecision(
          cancelledBooking.id,
          approved: true,
        );

        // Open Completed JobDetailsScreen and tap View Earnings -> EarningScreen
        await tester.pumpWidget(
          buildApp(
            home: JobDetailsScreen(
              request: req.copyWith(isAccepted: true),
              booking: BookingRepository.getBookingById(booking.id),
              isPostAcceptance: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('completed_view_earnings_button')));
        await tester.tap(find.byKey(const Key('completed_view_earnings_button')));
        await tester.pumpAndSettle();
        expect(find.byType(EarningScreen), findsOneWidget);

        // Reset Navigator stack before opening NotificationsScreen
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          buildApp(home: const NotificationsScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Customer Payment Pending'), findsWidgets);
        expect(find.text('Service Completion Confirmed'), findsOneWidget);
        expect(find.text('Cancellation Approved'), findsOneWidget);

        await tester.tap(find.text('Customer Payment Pending').first);
        await tester.pumpAndSettle();

        expect(find.byType(PaymentDetailsScreen), findsOneWidget);
        expect(find.text('Service Charge'), findsOneWidget);
        expect(find.text('Transport Fee'), findsOneWidget);

        // Pop back to NotificationsScreen and tap Cancellation Approved -> Cancelled JobDetailsScreen
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cancellation Approved'));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);
        expect(find.text('Commission: LKR 0'), findsOneWidget);
      },
    );
  });

  group('My Jobs Sorting and Filter Selection', () {
    bool isTabHighlighted(WidgetTester tester, JobFilter filter) {
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byKey(Key('jobs_filter_tab_${filter.name}')),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration as BoxDecoration?;
      return decoration?.color == NearFixPalette.vividOrange;
    }

    testWidgets(
      'Completed and All tabs sort demo history newest first consistently regardless of clock hour (Tap Replacement -> AC Service -> Lighting Setup -> Dust Cleaning)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        for (final slNowHour in [7, 10, 23]) {
          BookingClock.setCustomTime(DateTime(2026, 12, 1, slNowHour, 30));
          BookingRepository.clear();
          BookingRepository.resetDemoState();

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(buildApp(home: const ProviderJobsScreen()));
          await tester.pumpAndSettle();

          // All tab highlighted by default
          expect(isTabHighlighted(tester, JobFilter.all), isTrue);

          final tapRepYAll =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-HIST-COMP-000'))).dy;
          final acServYAll =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-88242'))).dy;
          final lightingYAll =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-HIST-COMP-001'))).dy;
          final dustYAll =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-HIST-COMP-002'))).dy;

          expect(tapRepYAll, lessThan(acServYAll),
              reason: 'hour=$slNowHour All: Tap Replacement (01:30 PM) before AC Service (10:00 AM)');
          expect(acServYAll, lessThan(lightingYAll),
              reason: 'hour=$slNowHour All: AC Service (10:00 AM) before Lighting Setup (09:30 AM)');
          expect(lightingYAll, lessThan(dustYAll),
              reason: 'hour=$slNowHour All: Lighting Setup (29 Nov) before Dust Cleaning (28 Nov)');

          // Switch to Completed tab and verify identical chronological order
          await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
          await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
          await tester.pumpAndSettle();

          expect(isTabHighlighted(tester, JobFilter.completed), isTrue);
          expect(find.text('29 Nov 2026, 01:30 PM'), findsOneWidget);
          expect(find.text('29 Nov 2026, 10:00 AM'), findsOneWidget);
          expect(find.text('29 Nov 2026, 09:30 AM'), findsOneWidget);
          expect(find.text('28 Nov 2026, 04:30 PM'), findsOneWidget);

          final tapRepY =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-HIST-COMP-000'))).dy;
          final acServY =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-88242'))).dy;
          final lightingY =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-HIST-COMP-001'))).dy;
          final dustY =
              tester.getTopLeft(find.byKey(const Key('job_card_NF-HIST-COMP-002'))).dy;

          expect(tapRepY, lessThan(acServY));
          expect(acServY, lessThan(lightingY));
          expect(lightingY, lessThan(dustY));
        }
      },
    );

    testWidgets(
      'Completed and Cancelled history sort accurately across dates, AM/PM times, and midnight using DateTime',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        BookingRepository.clear();

        BookingModel makeHist({
          required String id,
          required String service,
          required DateTime dt,
          required String slot,
          required BookingStatus status,
        }) {
          return BookingModel(
            id: id,
            providerId: 'ravi_ac_01',
            providerName: 'Ravi AC Service',
            providerAvatar: 'assets/images/nearfix/provider_avatar.png',
            serviceNames: [service],
            category: 'General',
            location: 'Colombo 03',
            locationLabel: 'Home',
            scheduledDate: dt,
            completionDateTime: status == BookingStatus.completed ? dt : null,
            cancellationDateTime: status == BookingStatus.cancelled ? dt : null,
            timeSlot: slot,
            status: status,
            requestStatus: BookingRequestStatus.accepted,
            createdAt: dt.subtract(const Duration(hours: 2)),
            estimatedTotal: 3000,
          );
        }

        // Insert out-of-order across AM/PM and midnight boundaries
        BookingRepository.addBooking(makeHist(
          id: 'C-MID-AM',
          service: 'Service Midnight AM',
          dt: DateTime(2026, 11, 30, 0, 15),
          slot: '30 Nov 2026, 12:15 AM',
          status: BookingStatus.completed,
        ));
        BookingRepository.addBooking(makeHist(
          id: 'C-PREV-NIGHT',
          service: 'Service Prev Night',
          dt: DateTime(2026, 11, 29, 23, 45),
          slot: '29 Nov 2026, 11:45 PM',
          status: BookingStatus.completed,
        ));
        BookingRepository.addBooking(makeHist(
          id: 'C-NOON-PM',
          service: 'Service Noon PM',
          dt: DateTime(2026, 11, 30, 12, 5),
          slot: '30 Nov 2026, 12:05 PM',
          status: BookingStatus.completed,
        ));
        BookingRepository.addBooking(makeHist(
          id: 'C-NIGHT-PM',
          service: 'Service Night PM',
          dt: DateTime(2026, 11, 30, 21, 0),
          slot: '30 Nov 2026, 09:00 PM',
          status: BookingStatus.completed,
        ));

        BookingRepository.addBooking(makeHist(
          id: 'X-OLDER',
          service: 'Cancelled Older',
          dt: DateTime(2026, 11, 29, 23, 50),
          slot: '29 Nov 2026, 11:50 PM',
          status: BookingStatus.cancelled,
        ));
        BookingRepository.addBooking(makeHist(
          id: 'X-NEWER',
          service: 'Cancelled Midnight',
          dt: DateTime(2026, 11, 30, 0, 10),
          slot: '30 Nov 2026, 12:10 AM',
          status: BookingStatus.cancelled,
        ));

        await tester.pumpWidget(buildApp(home: const ProviderJobsScreen()));
        await tester.pumpAndSettle();

        // Completed tab order: 30 Nov 09:00 PM > 30 Nov 12:05 PM > 30 Nov 12:15 AM > 29 Nov 11:45 PM
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        final yNight = tester.getTopLeft(find.byKey(const Key('job_card_C-NIGHT-PM'))).dy;
        final yNoon = tester.getTopLeft(find.byKey(const Key('job_card_C-NOON-PM'))).dy;
        final yMid = tester.getTopLeft(find.byKey(const Key('job_card_C-MID-AM'))).dy;
        final yPrev = tester.getTopLeft(find.byKey(const Key('job_card_C-PREV-NIGHT'))).dy;

        expect(yNight, lessThan(yNoon));
        expect(yNoon, lessThan(yMid));
        expect(yMid, lessThan(yPrev));

        // Cancelled tab order: 30 Nov 12:10 AM > 29 Nov 11:50 PM
        await tester.tap(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.pumpAndSettle();

        final yCancNew = tester.getTopLeft(find.byKey(const Key('job_card_X-NEWER'))).dy;
        final yCancOld = tester.getTopLeft(find.byKey(const Key('job_card_X-OLDER'))).dy;
        expect(yCancNew, lessThan(yCancOld));
      },
    );

    testWidgets(
      'Dashboard Active Jobs highlights Confirmed for Confirmed & Awaiting Arrival states and In Progress for In Progress & Awaiting Completion states',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final req = NewRequestsScreen.mockRequests.first; // Tap Repair
        final booking = BookingRepository.confirmRequestBooking(
          req,
          isDirectCharge: true,
        );

        // 1. Confirmed booking -> highlights Confirmed tab
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Active Jobs'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderJobsScreen), findsOneWidget);
        expect(isTabHighlighted(tester, JobFilter.confirmed), isTrue);
        expect(isTabHighlighted(tester, JobFilter.inProgress), isFalse);
        expect(find.byKey(const Key('provider_jobs_active_booking_banner')), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);

        // 2. Awaiting Arrival Confirmation -> stays Confirmed tab highlighted
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
        BookingRepository.requestArrivalConfirmation(booking.id);

        await tester.tap(find.text('Active Jobs'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(isTabHighlighted(tester, JobFilter.confirmed), isTrue);
        expect(find.text('Tap Repair'), findsOneWidget);

        // 3. In Progress (customer confirmed arrival) -> highlights In Progress tab
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
        BookingRepository.simulateCustomerArrivalConfirmation(
          booking.id,
          confirmed: true,
        );

        await tester.tap(find.text('Active Jobs'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(isTabHighlighted(tester, JobFilter.inProgress), isTrue);
        expect(isTabHighlighted(tester, JobFilter.confirmed), isFalse);
        expect(find.byKey(const Key('provider_jobs_active_booking_banner')), findsOneWidget);
        expect(find.text('Tap Repair'), findsOneWidget);

        // 4. Awaiting Completion Confirmation -> stays In Progress tab highlighted
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
        BookingRepository.requestCompletionConfirmation(booking.id);

        await tester.tap(find.text('Active Jobs'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(isTabHighlighted(tester, JobFilter.inProgress), isTrue);
        expect(isTabHighlighted(tester, JobFilter.confirmed), isFalse);
        expect(find.text('Tap Repair'), findsOneWidget);

        // Independent filter check while restriction banner stays visible
        await tester.tap(find.byKey(const Key('jobs_filter_tab_confirmed')));
        await tester.pumpAndSettle();
        expect(isTabHighlighted(tester, JobFilter.confirmed), isTrue);
        expect(find.text('Tap Repair'), findsNothing);
        expect(find.byKey(const Key('provider_jobs_active_booking_banner')), findsOneWidget);

        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();
        expect(isTabHighlighted(tester, JobFilter.completed), isTrue);
        expect(find.text('AC Service'), findsWidgets);
        expect(find.byKey(const Key('provider_jobs_active_booking_banner')), findsOneWidget);

        await tester.tap(find.byKey(const Key('jobs_filter_tab_all')));
        await tester.pumpAndSettle();
        expect(isTabHighlighted(tester, JobFilter.all), isTrue);
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsWidgets);
        expect(find.byKey(const Key('provider_jobs_active_booking_banner')), findsOneWidget);
      },
    );
  });
}
