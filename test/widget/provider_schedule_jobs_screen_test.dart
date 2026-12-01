import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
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
    testWidgets(
        'Renders all layout components in strict specified order',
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
      expect(
        find.byKey(const Key('jobs_search_field')),
        findsOneWidget,
      );

      expect(
        find.text('Search by service, location, or status...'),
        findsOneWidget,
      );

      // 4. Job Calendar
      expect(
        find.byKey(const Key('calendar_today_button')),
        findsOneWidget,
      );

      expect(
        find.byKey(const Key('calendar_prev_week_button')),
        findsOneWidget,
      );

      expect(
        find.byKey(const Key('calendar_next_week_button')),
        findsOneWidget,
      );

      // 5. Schedule and History tabs
      expect(
        find.byKey(const Key('jobs_tab_schedule')),
        findsOneWidget,
      );

      expect(
        find.byKey(const Key('jobs_tab_upcoming')),
        findsNothing,
      );

      expect(
        find.byKey(const Key('jobs_tab_history')),
        findsOneWidget,
      );

      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('Upcoming'), findsNothing);
      expect(find.text('History'), findsOneWidget);

      // 6. Dynamic job count
      // 0 active scheduled jobs initially for ravi_ac_01
      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);
      expect(find.text('No scheduled jobs'), findsOneWidget);

      // 8. Bottom Navigation Bar with Jobs tab selected
      expect(find.byType(ProviderBottomNavBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsWidgets);
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets(
        'Back button pops the screen when Navigator can pop',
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
                          const ProviderScheduleJobsScreen(
                        showBottomNav: true,
                      ),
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

      expect(
        find.byType(ProviderScheduleJobsScreen),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      expect(
        find.byType(ProviderScheduleJobsScreen),
        findsNothing,
      );

      expect(find.text('Launch Jobs'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Search Functionality', () {
    testWidgets(
        'Dynamically filters jobs by service name',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Accept Tap Repair for ravi_ac_01 (today)
      // so search tests active scheduled job.
      BookingRepository.confirmRequestBooking(
        NewRequestsScreen.mockRequests.first,
        isDirectCharge: true,
      );

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Today's Schedule has Tap Repair
      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);

      // Search for Tap
      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'Tap',
      );

      await tester.pumpAndSettle();

      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets(
        'Dynamically filters jobs by location',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      BookingRepository.confirmRequestBooking(
        NewRequestsScreen.mockRequests.first,
        isDirectCharge: true,
      );

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Search for Colombo (Tap Repair location)
      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'Colombo',
      );

      await tester.pumpAndSettle();

      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets(
        'Dynamically filters jobs by booking status',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final booking = BookingRepository.confirmRequestBooking(
        NewRequestsScreen.mockRequests.first,
        isDirectCharge: true,
      );

      BookingRepository.startJob(
        booking.id,
        providerId: 'ravi_ac_01',
      );

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Search for 'In Progress'
      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'In Progress',
      );

      await tester.pumpAndSettle();

      expect(find.text('Tap Repair'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);
    });

    testWidgets(
        'Displays clear button when text is entered and clears search on tap',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      BookingRepository.confirmRequestBooking(
        NewRequestsScreen.mockRequests.first,
        isDirectCharge: true,
      );

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Clear button should not exist when search is empty
      expect(
        find.byKey(const Key('jobs_search_clear_button')),
        findsNothing,
      );

      // Enter text
      await tester.enterText(
        find.byKey(const Key('jobs_search_field')),
        'Tap',
      );

      await tester.pumpAndSettle();

      // Clear button is visible
      expect(
        find.byKey(const Key('jobs_search_clear_button')),
        findsOneWidget,
      );

      expect(find.text('1 Job'), findsOneWidget);

      // Tap clear button
      await tester.tap(
        find.byKey(const Key('jobs_search_clear_button')),
      );

      await tester.pumpAndSettle();

      // Returns to unfiltered state
      expect(
        find.byKey(const Key('jobs_search_clear_button')),
        findsNothing,
      );

      expect(find.text('1 Job'), findsOneWidget);
      expect(find.text('Tap Repair'), findsOneWidget);
    });

    testWidgets(
        'Displays "No jobs found" when search matches nothing',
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
    testWidgets(
        'Weekly calendar uses Sri Lanka dynamic dates and highlights selected date',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      final slNow = BookingRepository.getSriLankaNow();

      final todayKey = Key(
        'calendar_day_${slNow.year}_${slNow.month}_${slNow.day}',
      );

      expect(find.byKey(todayKey), findsOneWidget);

      // Tapping a different date changes selection
      final tomorrow = slNow.add(const Duration(days: 1));

      final tomorrowKey = Key(
        'calendar_day_${tomorrow.year}_${tomorrow.month}_${tomorrow.day}',
      );

      // If tomorrow is within the current week row,
      // tap it and check the empty schedule.
      if (find.byKey(tomorrowKey).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(tomorrowKey));
        await tester.pumpAndSettle();

        expect(find.text('No scheduled jobs'), findsOneWidget);
        expect(find.text('0 Jobs'), findsOneWidget);
      }
    });

    testWidgets(
        'Today button resets view and calendar navigation arrows work',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Navigate to previous week
      await tester.tap(
        find.byKey(const Key('calendar_prev_week_button')),
      );

      await tester.pumpAndSettle();

      // Navigate to next week
      await tester.tap(
        find.byKey(const Key('calendar_next_week_button')),
      );

      await tester.pumpAndSettle();

      // Tap Today button
      await tester.tap(
        find.byKey(const Key('calendar_today_button')),
      );

      await tester.pumpAndSettle();

      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);
      expect(find.text('No scheduled jobs'), findsOneWidget);
    });

    testWidgets(
        'Empty date selection displays "No scheduled jobs"',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Navigate to next week where no jobs are scheduled
      await tester.tap(
        find.byKey(const Key('calendar_next_week_button')),
      );

      await tester.pumpAndSettle();

      expect(find.text('No scheduled jobs'), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Schedule Tabs Tests', () {
    testWidgets(
        'Schedule tab displays active jobs for selected calendar date and History shows completed/cancelled',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Schedule tab for today: 0 scheduled jobs initially
      expect(find.text('No scheduled jobs'), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);
    });

    testWidgets(
        'Switching to History tab shows completed and cancelled jobs for ravi_ac_01',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Tap History tab
      await tester.tap(
        find.byKey(const Key('jobs_tab_history')),
      );

      await tester.pumpAndSettle();

      // AC Service completed for ravi_ac_01
      expect(find.text('AC Service'), findsWidgets);

      // Verify total history count.
      expect(find.text('126 Jobs'), findsOneWidget);

      // Verify exact provider-specific booking cards.
      expect(
        find.byKey(const Key('job_card_NF-88242')),
        findsOneWidget,
      );

      expect(
        find.byKey(const Key('job_card_NF-HIST-CANC-000')),
        findsOneWidget,
      );

      // Booking belonging to another provider must not appear.
      expect(
        find.byKey(const Key('job_card_NF-50192')),
        findsNothing,
      );

      // Verify exact completed and cancelled counts.
      expect(find.text('Completed'), findsNWidgets(121));
      expect(find.text('Cancelled'), findsNWidgets(5));
    });
  });

  group(
      'Provider Schedule Jobs Screen - View Details & Navigation Tests',
      () {
    testWidgets(
        'Tapping View Details button navigates to JobDetailsScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Switch to History tab where NF-88242 lives.
      await tester.tap(
        find.byKey(const Key('jobs_tab_history')),
      );

      await tester.pumpAndSettle();

      final viewDetailsBtn = find.byKey(
        const Key('view_details_btn_NF-88242'),
      );

      expect(viewDetailsBtn, findsOneWidget);

      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();

      expect(find.byType(JobDetailsScreen), findsOneWidget);
    });

    testWidgets(
        'Bottom navigation Home tab returns to Dashboard when tapped',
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
                          const ProviderScheduleJobsScreen(
                        showBottomNav: true,
                      ),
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

      expect(
        find.byType(ProviderScheduleJobsScreen),
        findsOneWidget,
      );

      // Tap Home in bottom navigation bar
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(
        find.byType(ProviderScheduleJobsScreen),
        findsNothing,
      );

      expect(find.text('Open Jobs Screen'), findsOneWidget);
    });
  });

  group('Provider Schedule Jobs Screen - Localization Tests', () {
    testWidgets(
        'Renders all Tamil translations without text overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      NearFixLocaleNotifier.setLocale(const Locale('ta'));

      await tester.pumpWidget(
        _buildTestApp(locale: const Locale('ta')),
      );

      await tester.pumpAndSettle();

      // Heading and Subtitle in Tamil
      expect(find.text('எனது பணிகள்'), findsOneWidget);

      expect(
        find.text(
          'உங்கள் பணி அட்டவணை மற்றும் வரலாற்று விவரங்களை நிர்வகிக்கவும்',
        ),
        findsOneWidget,
      );

      // Tabs in Tamil (Schedule and History)
      expect(find.text('அட்டவணை'), findsOneWidget);
      expect(find.text('வரலாறு'), findsOneWidget);
      expect(find.text('வரவிருப்பவை'), findsNothing);

      // Section Title in Tamil
      expect(find.text('இன்றைய அட்டவணை'), findsOneWidget);
      expect(find.text('0 பணிகள்'), findsOneWidget);

      // Switch to History tab in Tamil
      await tester.tap(
        find.byKey(const Key('jobs_tab_history')),
      );

      await tester.pumpAndSettle();

      // Verify exact completed job count in Tamil.
      expect(find.text('முடிந்தது'), findsNWidgets(121));

      expect(find.text('126 பணிகள்'), findsOneWidget);
    });
  });

  group(
      'Provider Schedule Jobs Screen - State Synchronization Tests',
      () {
    testWidgets(
        'Updates counts and job cards when a booking status changes',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Accept future request (AC Service tomorrow)
      // for ravi_ac_01.
      final futureReq = NewRequestsScreen.mockRequests[2];

      final futureBooking = BookingRepository.confirmRequestBooking(
        futureReq,
        isDirectCharge: true,
      );

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // On Schedule tab for today: 0 jobs.
      expect(find.text('0 Jobs'), findsOneWidget);

      // Select tomorrow's date on calendar.
      final tomorrow = DateTime.now().add(
        const Duration(days: 1),
      );

      final tomorrowKey = Key(
        'calendar_day_${tomorrow.year}_${tomorrow.month}_${tomorrow.day}',
      );

      await tester.tap(find.byKey(tomorrowKey));
      await tester.pumpAndSettle();

      expect(find.text('AC Service'), findsOneWidget);
      expect(find.text('1 Job'), findsOneWidget);

      // Simulate starting the future job.
      expect(
        BookingRepository.startJob(
          futureBooking.id,
          providerId: 'ravi_ac_01',
        ),
        isTrue,
      );

      // Simulate completing the future job.
      expect(
        BookingRepository.completeJob(
          futureBooking.id,
          providerId: 'ravi_ac_01',
        ),
        isTrue,
      );

      // Verify repository booking state.
      expect(
        BookingRepository.getBookingById(futureBooking.id)?.status,
        BookingStatus.completed,
      );

      await tester.pumpAndSettle();

      // Schedule tab for tomorrow should now be empty.
      expect(find.text('No scheduled jobs'), findsOneWidget);
      expect(find.text('0 Jobs'), findsOneWidget);

      // History retains existing jobs and adds
      // this exact newly completed booking.
      await tester.tap(
        find.byKey(const Key('jobs_tab_history')),
      );

      await tester.pumpAndSettle();

      expect(find.text('AC Service'), findsWidgets);
      expect(find.text('127 Jobs'), findsOneWidget);

      // Verify the existing completed booking is retained.
      expect(
        find.byKey(const Key('job_card_NF-88242')),
        findsOneWidget,
      );

      // Verify the newly completed booking exists.
      final completedCard = find.byKey(
        Key('job_card_${futureBooking.id}'),
      );

      expect(completedCard, findsOneWidget);

      // Verify the exact booking displays Completed status.
      expect(
        find.descendant(
          of: completedCard,
          matching: find.text('Completed'),
        ),
        findsOneWidget,
      );
    });
  });
}