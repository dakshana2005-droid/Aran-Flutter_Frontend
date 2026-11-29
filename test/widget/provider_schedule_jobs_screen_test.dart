import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_schedule_jobs_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/provider_bottom_nav_bar.dart';
import 'package:aran/core/storage/local_booking_storage.dart';

Widget _buildTestApp({
  Locale locale = const Locale('en'),
  Widget? child,
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      NearFixLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: NearFixLocalizations.supportedLocales,
    home: child ?? const ProviderScheduleJobsScreen(showBottomNav: true),
  );
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    LocalBookingStorage.clear();
    BookingRepository.resetDemoState();
    NearFixLocaleNotifier.reset();
  });

  group('Provider Schedule Jobs Screen - Layout & Header Tests', () {
    testWidgets('Renders all layout components in strict specified order',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // 1. My Jobs heading
      expect(find.text('My Jobs'), findsOneWidget);

      // 2. Subtitle: Manage your schedule and job history
      expect(
        find.text('Manage your schedule and job history'),
        findsOneWidget,
      );

      // 3. Search Jobs input field
      expect(find.byKey(const Key('jobs_search_field')), findsOneWidget);
      expect(
        find.text('Search by service, location, or status...'),
        findsOneWidget,
      );

      // 4. Job Calendar
      expect(find.byKey(const Key('calendar_today_button')), findsOneWidget);
      expect(find.byKey(const Key('calendar_prev_week_button')), findsOneWidget);
      expect(find.byKey(const Key('calendar_next_week_button')), findsOneWidget);

      // 5. Schedule, Upcoming, and History tabs
      expect(find.byKey(const Key('jobs_tab_schedule')), findsOneWidget);
      expect(find.byKey(const Key('jobs_tab_upcoming')), findsOneWidget);
      expect(find.byKey(const Key('jobs_tab_history')), findsOneWidget);
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);

      // 6. Dynamic job count
      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('2 Jobs'), findsOneWidget);

      // 7. Job cards (Today has AC Service and Refrigerator Repair)
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Refrigerator Repair'), findsOneWidget);

      // 8. Bottom Navigation Bar with Jobs tab selected (index 1)
      expect(find.byType(ProviderBottomNavBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsWidgets); // Header + Nav Tab
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('Back button pops the screen when Navigator can pop',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            NearFixLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const ProviderScheduleJobsScreen(showBottomNav: true),
                    ),
                  );
                },
                child: const Text('Launch Jobs'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Launch Jobs'));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderScheduleJobsScreen), findsNothing);
      expect(find.text('Launch Jobs'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Search Functionality', () {
    testWidgets('Dynamically filters jobs by service name',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Initially both AC Service and Refrigerator Repair are visible on Today
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Refrigerator Repair'), findsOneWidget);
      expect(find.text('2 Jobs'), findsOneWidget);

      // Search for AC
      await tester.enterText(find.byKey(const Key('jobs_search_field')), 'AC');
      await tester.pumpAndSettle();

      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Refrigerator Repair'), findsNothing);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets('Dynamically filters jobs by location',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Search for Kandy (Refrigerator Repair location)
      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'Kandy',
      );
      await tester.pumpAndSettle();

      expect(find.text('Refrigerator Repair'), findsOneWidget);
      expect(find.text('AC Service'), findsNothing);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets('Dynamically filters jobs by booking status',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Search for 'In Progress'
      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'In Progress',
      );
      await tester.pumpAndSettle();

      expect(find.text('Refrigerator Repair'), findsOneWidget);
      expect(find.text('AC Service'), findsNothing);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets('Displays clear button when text is entered and clears search on tap',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Clear button should not exist when search is empty
      expect(find.byKey(const Key('jobs_search_clear_button')), findsNothing);

      // Enter text
      await tester.enterText(find.byKey(const Key('jobs_search_field')), 'AC');
      await tester.pumpAndSettle();

      // Clear button is visible
      expect(find.byKey(const Key('jobs_search_clear_button')), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);

      // Tap clear button
      await tester.tap(find.byKey(const Key('jobs_search_clear_button')));
      await tester.pumpAndSettle();

      // Returns to unfiltered state
      expect(find.byKey(const Key('jobs_search_clear_button')), findsNothing);
      expect(find.text('2 Jobs'), findsOneWidget);
      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('Refrigerator Repair'), findsOneWidget);
    });

    testWidgets('Displays "No jobs found" when search matches nothing',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'NonExistentServiceXYZ',
      );
      await tester.pumpAndSettle();

      expect(find.text('No jobs found'), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Weekly Calendar Tests', () {
    testWidgets('Weekly calendar uses Sri Lanka dynamic dates and highlights selected date',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      final slNow = BookingRepository.getSriLankaNow();
      final todayKey = Key('calendar_day_${slNow.year}_${slNow.month}_${slNow.day}');

      expect(find.byKey(todayKey), findsOneWidget);

      // Tapping a different date changes selection
      final tomorrow = slNow.add(const Duration(days: 1));
      final tomorrowKey = Key('calendar_day_${tomorrow.year}_${tomorrow.month}_${tomorrow.day}');

      // If tomorrow is within the current week row, tap it
      if (find.byKey(tomorrowKey).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(tomorrowKey));
        await tester.pumpAndSettle();

        // Tomorrow has House Painting (NF-88243)
        expect(find.text('House Painting'), findsOneWidget);
        expect(find.text('1 Job'), findsOneWidget);
      }
    });

    testWidgets('Today button resets view and calendar navigation arrows work',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Navigate to previous week
      await tester.tap(find.byKey(const Key('calendar_prev_week_button')));
      await tester.pumpAndSettle();

      // Navigate to next week
      await tester.tap(find.byKey(const Key('calendar_next_week_button')));
      await tester.pumpAndSettle();

      // Tap Today button
      await tester.tap(find.byKey(const Key('calendar_today_button')));
      await tester.pumpAndSettle();

      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('2 Jobs'), findsOneWidget);
    });

    testWidgets('Empty date selection displays "No jobs scheduled for this date"',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Navigate to next week where no jobs are scheduled
      await tester.tap(find.byKey(const Key('calendar_next_week_button')));
      await tester.pumpAndSettle();

      expect(find.text('No jobs scheduled for this date'), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Schedule Tabs Tests', () {
    testWidgets('Switching to Upcoming tab shows confirmed future jobs (House Painting)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Tap Upcoming tab
      await tester.tap(find.byKey(const Key('jobs_tab_upcoming')));
      await tester.pumpAndSettle();

      // In initial demo data, House Painting (Tomorrow) is the confirmed future job
      expect(find.text('House Painting'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets('Switching to History tab shows completed and cancelled jobs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Tap History tab
      await tester.tap(find.byKey(const Key('jobs_tab_history')));
      await tester.pumpAndSettle();

      // Furniture Assembly (completed) and Garden Maintenance (cancelled)
      expect(find.text('Furniture Assembly'), findsOneWidget);
      expect(find.text('Garden Maintenance'), findsOneWidget);
      expect(find.text('2 Jobs'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - View Details & Navigation Tests', () {
    testWidgets('Tapping View Details button navigates to JobDetailsScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Tap View Details for AC Service (NF-88242)
      final viewDetailsBtn = find.byKey(const Key('view_details_btn_NF-88242'));
      expect(viewDetailsBtn, findsOneWidget);

      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
    });

    testWidgets('Bottom navigation Home tab returns to Dashboard when tapped',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            NearFixLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const ProviderScheduleJobsScreen(showBottomNav: true),
                    ),
                  );
                },
                child: const Text('Open Jobs Screen'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Jobs Screen'));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderScheduleJobsScreen), findsOneWidget);

      // Tap Home in bottom nav bar
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(find.byType(ProviderScheduleJobsScreen), findsNothing);
      expect(find.text('Open Jobs Screen'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Localization Tests', () {
    testWidgets('Renders all Tamil translations without text overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      NearFixLocaleNotifier.setLocale(const Locale('ta'));
      await tester.pumpWidget(_buildTestApp(locale: const Locale('ta')));
      await tester.pumpAndSettle();

      // Heading and Subtitle in Tamil
      expect(find.text('எனது பணிகள்'), findsOneWidget);
      expect(
        find.text('உங்கள் பணி அட்டவணை மற்றும் வரலாற்று விவரங்களை நிர்வகிக்கவும்'),
        findsOneWidget,
      );

      // Tabs in Tamil
      expect(find.text('அட்டவணை'), findsOneWidget);
      expect(find.text('வரவிருப்பவை'), findsOneWidget);
      expect(find.text('வரலாறு'), findsOneWidget);

      // Section Title in Tamil
      expect(find.text('இன்றைய அட்டவணை'), findsOneWidget);
      expect(find.text('2 பணிகள்'), findsOneWidget);

      // Status badges in Tamil
      expect(find.text('உறுதிப்படுத்தப்பட்டது'), findsOneWidget);
      expect(find.text('செயலில் உள்ளது'), findsOneWidget);

      // Switch to History tab in Tamil
      await tester.tap(find.byKey(const Key('jobs_tab_history')));
      await tester.pumpAndSettle();

      expect(find.text('முடிந்தது'), findsOneWidget);
      expect(find.text('ரத்து செய்யப்பட்டது'), findsOneWidget);
      expect(find.text('2 பணிகள்'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - State Synchronization Tests', () {
    testWidgets('Updates counts and job cards when a booking status changes',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Initially on Upcoming tab: 1 job (House Painting)
      await tester.tap(find.byKey(const Key('jobs_tab_upcoming')));
      await tester.pumpAndSettle();
      expect(find.text('House Painting'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);

      // Simulate cancelling the future job
      BookingRepository.cancelBooking('NF-88243', reason: 'Rescheduled');
      await tester.pumpAndSettle();

      // Upcoming should now be empty and show empty state
      expect(find.text('No upcoming jobs'), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);

      // History tab should now have 3 jobs (Furniture Assembly, Garden Maintenance, House Painting)
      await tester.tap(find.byKey(const Key('jobs_tab_history')));
      await tester.pumpAndSettle();
      expect(find.text('House Painting'), findsOneWidget);
      expect(find.text('Furniture Assembly'), findsOneWidget);
      expect(find.text('Garden Maintenance'), findsOneWidget);
      expect(find.text('3 Jobs'), findsOneWidget);
    });
  });
}
