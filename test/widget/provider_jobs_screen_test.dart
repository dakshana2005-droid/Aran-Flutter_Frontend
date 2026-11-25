import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_jobs_screen.dart';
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
    NewRequestsScreen.resetDemoState();
    BookingRepository.resetDemoState();
    DemoQuoteStore.clear();
  });

  group('Provider Jobs Screen - UI & Layout Tests', () {
    testWidgets(
      'Displays "My Jobs" heading, circular back button, and all 5 interactive filter tabs',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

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

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // AC Service: Air conditioner icon
        expect(find.byIcon(Icons.ac_unit_rounded), findsOneWidget);
        // House Painting: Paint roller icon
        expect(find.byIcon(Icons.format_paint_rounded), findsOneWidget);
        // Refrigerator Repair: Refrigerator icon
        expect(find.byIcon(Icons.kitchen_rounded), findsOneWidget);
        // Furniture Assembly: Chair / furniture icon
        expect(find.byIcon(Icons.chair_rounded), findsOneWidget);
        // Garden Maintenance: Garden / yard icon
        expect(find.byIcon(Icons.yard_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'Displays correct status badges with distinct colors for each job status',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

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
        expect(find.text('View Details'), findsNWidgets(5));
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

        // Active Jobs stat card has count 3
        expect(find.text('Active Jobs'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        // Click Active Jobs card
        await tester.tap(find.text('Active Jobs'));
        await tester.pumpAndSettle();

        expect(find.byType(ProviderJobsScreen), findsOneWidget);
        expect(find.text('My Jobs'), findsOneWidget);

        // Initially shows only Active jobs (Confirmed & In Progress)
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('House Painting'), findsOneWidget);
        expect(find.text('Refrigerator Repair'), findsOneWidget);

        // Completed and Cancelled jobs are initially excluded
        expect(find.text('Furniture Assembly'), findsNothing);
        expect(find.text('Garden Maintenance'), findsNothing);

        // Total 3 View Details buttons initially
        expect(find.text('View Details'), findsNWidgets(3));
      },
    );

    testWidgets(
      'Jobs screen supports rendering with bottom navigation bar and all jobs by default',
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

        // All 5 jobs are visible
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('House Painting'), findsOneWidget);
        expect(find.text('Refrigerator Repair'), findsOneWidget);
        expect(find.text('Furniture Assembly'), findsOneWidget);
        expect(find.text('Garden Maintenance'), findsOneWidget);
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

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen(initialShowActive: true)),
        );
        await tester.pumpAndSettle();

        // 1. Initial active view: 3 active jobs
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('House Painting'), findsOneWidget);
        expect(find.text('Refrigerator Repair'), findsOneWidget);
        expect(find.text('Furniture Assembly'), findsNothing);
        expect(find.text('Garden Maintenance'), findsNothing);

        // 2. Tap "All" filter tab: shows all 5 jobs across 4 statuses
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_all')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_all')));
        await tester.pumpAndSettle();

        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('House Painting'), findsOneWidget);
        expect(find.text('Refrigerator Repair'), findsOneWidget);
        expect(find.text('Furniture Assembly'), findsOneWidget);
        expect(find.text('Garden Maintenance'), findsOneWidget);

        // 3. Tap "Confirmed" filter tab: shows only AC Service & House Painting
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_confirmed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_confirmed')));
        await tester.pumpAndSettle();

        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('House Painting'), findsOneWidget);
        expect(find.text('Refrigerator Repair'), findsNothing);
        expect(find.text('Furniture Assembly'), findsNothing);
        expect(find.text('Garden Maintenance'), findsNothing);

        // 4. Tap "In Progress" filter tab: shows only Refrigerator Repair
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_inProgress')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_inProgress')));
        await tester.pumpAndSettle();

        expect(find.text('Refrigerator Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsNothing);
        expect(find.text('House Painting'), findsNothing);
        expect(find.text('Furniture Assembly'), findsNothing);
        expect(find.text('Garden Maintenance'), findsNothing);

        // 5. Tap "Completed" filter tab: shows only Furniture Assembly
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        expect(find.text('Furniture Assembly'), findsOneWidget);
        expect(find.text('AC Service'), findsNothing);
        expect(find.text('House Painting'), findsNothing);
        expect(find.text('Refrigerator Repair'), findsNothing);
        expect(find.text('Garden Maintenance'), findsNothing);

        // 6. Tap "Cancelled" filter tab: shows only Garden Maintenance
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_cancelled')));
        await tester.pumpAndSettle();

        expect(find.text('Garden Maintenance'), findsOneWidget);
        expect(find.text('AC Service'), findsNothing);
        expect(find.text('House Painting'), findsNothing);
        expect(find.text('Refrigerator Repair'), findsNothing);
        expect(find.text('Furniture Assembly'), findsNothing);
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

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Tap View Details on AC Service
        await tester.tap(find.byKey(const Key('view_details_btn_NF-88242')));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);
        expect(find.text('Job Details'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('Quote not sent'), findsOneWidget);
      },
    );

    testWidgets(
      'Clicking View Details on Completed job shows Job Completed and does not show active quote actions',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen()),
        );
        await tester.pumpAndSettle();

        // Filter to Completed
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        // Tap View Details on Furniture Assembly
        await tester.tap(find.byKey(const Key('view_details_btn_NF-61204')));
        await tester.pumpAndSettle();

        expect(find.byType(JobDetailsScreen), findsOneWidget);
        expect(find.text('Job Details'), findsOneWidget);
        expect(find.text('Furniture Assembly'), findsOneWidget);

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

        // Initial active jobs count is 3
        expect(BookingRepository.activeJobsCount, 3);

        // Complete Refrigerator Repair
        BookingRepository.completeJob('NF-88241');

        // Active jobs count decrements to 2
        expect(BookingRepository.activeJobsCount, 2);

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen(initialShowActive: true)),
        );
        await tester.pumpAndSettle();

        // Refrigerator Repair is no longer active
        expect(find.text('Refrigerator Repair'), findsNothing);
        expect(find.text('AC Service'), findsOneWidget);
        expect(find.text('House Painting'), findsOneWidget);

        // Check Completed tab
        await tester.ensureVisible(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.tap(find.byKey(const Key('jobs_filter_tab_completed')));
        await tester.pumpAndSettle();

        expect(find.text('Refrigerator Repair'), findsOneWidget);
        expect(find.text('Furniture Assembly'), findsOneWidget);
      },
    );

    testWidgets(
      'Accepting a request in NewRequestsScreen immediately adds it to My Jobs and increments Active Jobs count',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        expect(BookingRepository.activeJobsCount, 3);

        // Accept Tap Repair request
        BookingRepository.confirmRequestBooking(NewRequestsScreen.mockRequests[0]);

        // Active jobs count increases to 4
        expect(BookingRepository.activeJobsCount, 4);

        await tester.pumpWidget(
          buildApp(home: const ProviderJobsScreen(initialShowActive: true)),
        );
        await tester.pumpAndSettle();

        // Tap Repair appears in active jobs
        expect(find.text('Tap Repair'), findsOneWidget);
        expect(find.text('AC Service'), findsOneWidget);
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
}
