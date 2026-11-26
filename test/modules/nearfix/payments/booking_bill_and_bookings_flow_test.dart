import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/cancellation_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookingModel testCodBooking;
  late BookingModel testPaidBooking;
  late BookingModel testUnfinishedBooking;
  late BookingModel testCompletedBooking;
  late BookingModel testPendingBooking;
  late BookingModel testScheduledBooking;

  setUp(() {
    BookingRepository.clear();

    testCodBooking = BookingModel(
      id: 'NF-10001',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair'],
      category: 'AC Repair',
      location: 'No. 10, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 24),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.inProgress,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      hasSavedBill: true,
      billReference: '#INV-10001',
      isSimulated: true,
    );

    testPaidBooking = BookingModel(
      id: 'NF-10002',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Gas Refill'],
      category: 'AC Repair',
      location: 'No. 20, Colombo 07',
      locationLabel: 'Office',
      scheduledDate: DateTime(2026, 11, 25),
      timeSlot: '02:00 PM – 04:00 PM',
      status: BookingStatus.inProgress,
      createdAt: DateTime.now(),
      estimatedTotal: 3500,
      approvedQuoteAmount: 3500,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      paymentStatus: 'Paid (Demo)',
      hasSavedBill: true,
      billReference: '#INV-10002',
      isSimulated: true,
    );

    testUnfinishedBooking = BookingModel(
      id: 'NF-10003',
      providerId: 'lanka_power_01',
      providerName: 'Lanka Power Electricals',
      providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
      serviceNames: const ['Wiring Check'],
      category: 'Electrical',
      location: 'No. 30, Colombo 04',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 26),
      timeSlot: '11:00 AM – 01:00 PM',
      status: BookingStatus.inProgress,
      createdAt: DateTime.now(),
      estimatedTotal: 2500,
      approvedQuoteAmount: 2500,
      isQuoteApproved: true,
      isWorkFinished: false, // Work NOT finished yet!
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      hasSavedBill: true,
      billReference: '#INV-10003',
      isSimulated: true,
    );

    testCompletedBooking = BookingModel(
      id: 'NF-10004',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair'],
      category: 'AC Repair',
      location: 'No. 40, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 20),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.completed,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      paymentStatus: 'Paid (Demo)',
      hasSavedBill: true,
      billReference: '#INV-10004',
      isSimulated: true,
    );

    testPendingBooking = BookingModel(
      id: 'NF-10005',
      providerId: 'lanka_power_01',
      providerName: 'Lanka Power Electricals',
      providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
      serviceNames: const ['Fuse Replacement'],
      category: 'Electrical',
      location: 'No. 15, Colombo 05',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 27),
      timeSlot: '09:00 AM – 11:00 AM',
      status: BookingStatus.pendingConfirmation,
      createdAt: DateTime.now(),
      estimatedTotal: 1800,
      isQuoteApproved: false,
      isWorkFinished: false,
      paymentStatus: 'Pending',
      hasSavedBill: false,
      isSimulated: true,
    );

    testScheduledBooking = BookingModel(
      id: 'NF-88242',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair & Service'],
      category: 'AC Repair',
      location: 'No. 42, Galle Road, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 28),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.confirmed,
      createdAt: DateTime(2026, 11, 21, 8, 30),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: false,
      selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      paymentStatus: 'Paid (Demo)',
      hasSavedBill: true,
      billReference: '#INV-88242',
      isSimulated: true,
    );
  });

  Widget buildTestApp({
    required String initialLocation,
    BookingModel? initialBooking,
  }) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/nearfix/home',
          builder: (context, state) => const NearfixHomeScreen(),
        ),
        GoRoute(
          path: '/nearfix/bookings',
          builder: (context, state) {
            final tabStr = state.uri.queryParameters['tab'];
            BookingFilterTab tab = BookingFilterTab.active;
            if (tabStr == 'pending') tab = BookingFilterTab.pending;
            if (tabStr == 'completed') tab = BookingFilterTab.completed;
            if (tabStr == 'cancelled') tab = BookingFilterTab.cancelled;
            return MyBookingsScreen(initialTab: tab);
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/bill',
          builder: (context, state) {
            BookingModel? booking;
            if (state.extra is BookingModel) {
              booking = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'] ??
                state.uri.queryParameters['bookingId'];
            if (booking == null && id != null) {
              booking = BookingRepository.getBookingById(id);
            }
            return CashOnDeliveryBillScreen(
              booking: booking ?? initialBooking,
              bookingId: id ?? initialBooking?.id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/summary',
          builder: (context, state) {
            BookingModel? booking;
            if (state.extra is BookingModel) {
              booking = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'];
            return BookingSummaryScreen(
              booking: booking,
              bookingId: id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/cancellation-details',
          builder: (context, state) {
            BookingModel? booking;
            if (state.extra is BookingModel) {
              booking = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'] ??
                state.uri.queryParameters['bookingId'];
            if (booking == null && id != null) {
              booking = BookingRepository.getBookingById(id);
            }
            return CancellationDetailsScreen(
              booking: booking,
              bookingId: id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/completion',
          builder: (context, state) => const Scaffold(
            body: Text('Mock Completion Screen'),
          ),
        ),
        GoRoute(
          path: '/nearfix/services/choose',
          builder: (context, state) => const Scaffold(
            body: Text('Mock Choose Service Screen'),
          ),
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('Booking Bill Layout & Actions', () {
    testWidgets(
        'Proceed to Service Completion is above Download Bill and Home, side-by-side below',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2.5, 900 * 2.5); // Phone width 360
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCodBooking);

      await tester.pumpWidget(buildTestApp(
        initialLocation: '/nearfix/bookings/bill?id=NF-10001',
        initialBooking: testCodBooking,
      ));
      await tester.pumpAndSettle();

      // Top action: Proceed to Service Completion
      final proceedFinder = find.byKey(const ValueKey('proceed_to_completion_button'));
      final downloadFinder = find.byKey(const ValueKey('download_bill_button'));
      final homeFinder = find.byKey(const ValueKey('bill_home_button'));

      expect(proceedFinder, findsOneWidget);
      expect(downloadFinder, findsOneWidget);
      expect(homeFinder, findsOneWidget);

      // Verify Proceed is ABOVE Download and Home
      final proceedTop = tester.getTopLeft(proceedFinder).dy;
      final downloadTop = tester.getTopLeft(downloadFinder).dy;
      final homeTop = tester.getTopLeft(homeFinder).dy;

      expect(proceedTop, lessThan(downloadTop));
      expect(proceedTop, lessThan(homeTop));

      // Verify Download Bill and Home are SIDE-BY-SIDE (same top position)
      expect((downloadTop - homeTop).abs(), lessThan(2.0));

      // Verify text labels are readable and present
      expect(find.text('Proceed to Service Completion'), findsOneWidget);
      expect(find.text('Download Bill (Demo)'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('Tapping Home on Bill returns to NearFix Home without altering booking',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCodBooking);

      await tester.pumpWidget(buildTestApp(
        initialLocation: '/nearfix/bookings/bill?id=NF-10001',
        initialBooking: testCodBooking,
      ));
      await tester.pumpAndSettle();

      // Tap Home
      await tester.ensureVisible(find.byKey(const ValueKey('bill_home_button')));
      await tester.tap(find.byKey(const ValueKey('bill_home_button')));
      await tester.pumpAndSettle();

      // Confirms Home screen is active
      expect(find.text('Browse Services'), findsOneWidget);
      expect(find.text('Popular Services'), findsOneWidget);

      // Booking status and payment status remain unchanged
      final b = BookingRepository.getBookingById('NF-10001')!;
      expect(b.paymentStatus, equals('Pending'));
      expect(b.status, equals(BookingStatus.inProgress));
      expect(b.hasSavedBill, isTrue);
    });

    testWidgets('Unfinished job disables completion and explains why',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testUnfinishedBooking);

      await tester.pumpWidget(buildTestApp(
        initialLocation: '/nearfix/bookings/bill?id=NF-10003',
        initialBooking: testUnfinishedBooking,
      ));
      await tester.pumpAndSettle();

      // Proceed button is visible
      final proceedFinder = find.byKey(const ValueKey('proceed_to_completion_button'));
      expect(proceedFinder, findsOneWidget);

      // Button is disabled (ElevatedButton with onPressed == null)
      final elevatedButton = tester.widget<ElevatedButton>(proceedFinder);
      expect(elevatedButton.onPressed, isNull);

      // Explanatory text is displayed
      expect(
          find.byKey(const ValueKey('completion_disabled_explanation')), findsOneWidget);
      expect(
          find.text(
              'Waiting for provider to mark work finished before completion can be confirmed.'),
          findsOneWidget);
    });

    testWidgets('Already completed booking displays Service completed',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCompletedBooking);

      await tester.pumpWidget(buildTestApp(
        initialLocation: '/nearfix/bookings/bill?id=NF-10004',
        initialBooking: testCompletedBooking,
      ));
      await tester.pumpAndSettle();

      // Shows Service completed instead of letting customer confirm again
      expect(find.byKey(const ValueKey('service_completed_button')), findsOneWidget);
      expect(find.text('Service completed'), findsOneWidget);
      expect(find.byKey(const ValueKey('proceed_to_completion_button')), findsNothing);
    });
  });

  group('Home Screen — Booking Shortcut Removal (Test A)', () {
    testWidgets('View My Bookings shortcut is completely removed from Home',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Even with a paid booking present in the repository
      BookingRepository.updateBooking(testPaidBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/home'));
      await tester.pumpAndSettle();

      // Shortcut must NOT appear anywhere on Home
      expect(find.text('View My Bookings'), findsNothing);
      expect(find.text('Continue Your Booking'), findsNothing);
      expect(find.byKey(const ValueKey('home_view_my_bookings_shortcut')), findsNothing);

      // Browse Services appears directly
      expect(find.text('Browse Services'), findsOneWidget);
      expect(find.text('Popular Services'), findsOneWidget);
    });
  });

  group('Bottom Navigation — Bookings Tab (Test B)', () {
    testWidgets(
        'Tapping Bookings tab opens My Bookings with 4 status filter tabs and NO notification bell',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testPaidBooking);
      BookingRepository.updateBooking(testPendingBooking);
      BookingRepository.updateBooking(testCompletedBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/home'));
      await tester.pumpAndSettle();

      // Tap Bookings tab in bottom nav
      await tester.tap(find.text('Bookings'));
      await tester.pumpAndSettle();

      // My Bookings screen opened
      expect(find.text('My Bookings'), findsOneWidget);

      // Notification bell is REMOVED
      expect(find.byIcon(Icons.notifications_outlined), findsNothing);
      expect(find.byIcon(Icons.notifications_rounded), findsNothing);
      expect(find.byIcon(Icons.notifications), findsNothing);

      // Four status filter tabs: Pending, Active, Completed, Cancelled
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_pending')),
              matching: find.text('Pending')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_active')),
              matching: find.text('Active')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_completed')),
              matching: find.text('Completed')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_cancelled')),
              matching: find.text('Cancelled')),
          findsOneWidget);

      // Counts reflect actual records
      expect(find.byKey(const ValueKey('tab_pending')), findsOneWidget);
      expect(find.byKey(const ValueKey('tab_active')), findsOneWidget);
      expect(find.byKey(const ValueKey('tab_completed')), findsOneWidget);
      expect(find.byKey(const ValueKey('tab_cancelled')), findsOneWidget);
    });
  });

  group('My Bookings — View Bill & Summary Flow (Test C)', () {
    testWidgets(
        'View Bill opens original Booking Bill with exact reference, back returns with tab preserved',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testPaidBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings'));
      await tester.pumpAndSettle();

      // Active tab shows full-width View Summary button (Chat with Provider removed)
      final viewSummaryBtn = find.byKey(const ValueKey('view_summary_button_NF-10002'));
      expect(viewSummaryBtn, findsOneWidget);
      expect(find.text('View Summary'), findsOneWidget);
      expect(find.text('Chat with Provider'), findsNothing);

      // Tap View Summary (opens existing Booking Bill when saved bill is present)
      await tester.tap(viewSummaryBtn);
      await tester.pumpAndSettle();

      // Same Booking Bill opened with original reference
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('#INV-10002'), findsOneWidget);
      expect(find.text('LKR 3,500'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsWidgets);

      // Back returns to My Bookings
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('My Bookings'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_active')),
              matching: find.text('Active')),
          findsOneWidget);
    });

    testWidgets('Booking without saved bill shows View Summary',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testPendingBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Shows View Summary button
      final viewSummaryBtn = find.byKey(const ValueKey('view_summary_button_NF-10005'));
      expect(viewSummaryBtn, findsOneWidget);
      expect(find.text('View Summary'), findsOneWidget);

      // Tap View Summary
      await tester.tap(viewSummaryBtn);
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);
    });
  });

  group('My Bookings — Cancellation Flow (Test D)', () {
    testWidgets(
        'Eligible booking shows Cancel button, confirmation dialog cancels booking and moves to Cancelled tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testPendingBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Cancel button is visible for pending booking
      final cancelBtn = find.byKey(const ValueKey('cancel_button_NF-10005'));
      expect(cancelBtn, findsOneWidget);

      // Tap Cancel
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      // Dialog is displayed
      expect(find.text('Cancel this booking?'), findsOneWidget);
      expect(find.text('Are you sure you want to cancel this booking?'), findsOneWidget);
      expect(find.byKey(const ValueKey('keep_booking_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_cancellation_button')), findsOneWidget);

      // Tap Keep Booking -> dialog dismisses without cancelling
      await tester.tap(find.byKey(const ValueKey('keep_booking_button')));
      await tester.pumpAndSettle();

      expect(find.text('Cancel this booking?'), findsNothing);
      expect(BookingRepository.getBookingById('NF-10005')!.status,
          equals(BookingStatus.pendingConfirmation));

      // Tap Cancel again
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      // Tap Confirm Cancellation
      await tester.tap(find.byKey(const ValueKey('confirm_cancellation_button')));
      await tester.pumpAndSettle();

      // Booking is now Cancelled
      expect(BookingRepository.getBookingById('NF-10005')!.status,
          equals(BookingStatus.cancelled));

      // Shows Cancelled tab with the booking
      expect(find.text('Cancelled'), findsWidgets);
      expect(find.byKey(const ValueKey('booking_card_NF-10005')), findsOneWidget);
    });

    testWidgets('Completed booking does NOT have a Cancel button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCompletedBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=completed'));
      await tester.pumpAndSettle();

      // Cancel button must NOT exist for completed booking
      expect(find.byKey(const ValueKey('cancel_button_NF-10004')), findsNothing);
      expect(find.text('Cancel'), findsNothing);

      // Only View Bill is present
      expect(find.byKey(const ValueKey('view_bill_button_NF-10004')), findsOneWidget);
    });
  });

  group('Data Integrity & Persistence (Test E)', () {
    testWidgets('Demo persistence preserves bookings across reload',
        (WidgetTester tester) async {
      BookingRepository.clear();
      BookingRepository.updateBooking(testPaidBooking);

      expect(BookingRepository.getAllBookings().length, equals(1));

      // Simulate a browser refresh (reloading from local storage)
      BookingRepository.forceReload();

      final loaded = BookingRepository.getAllBookings();
      expect(loaded.length, equals(1));
      expect(loaded.first.id, equals('NF-10002'));
      expect(loaded.first.paymentStatus, equals('Paid (Demo)'));
      expect(loaded.first.billReference, equals('#INV-10002'));
      expect(loaded.first.hasSavedBill, isTrue);
    });
  });

  group('Pending Tab — Sub-States, Expanded Detail & Action Flows (Test F)', () {
    testWidgets(
        'Pending tab shows both sub-states: Awaiting Provider Acceptance and Service Scheduled',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testPendingBooking);
      BookingRepository.updateBooking(testScheduledBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Both pending bookings appear under Pending tab
      expect(find.byKey(const ValueKey('booking_card_NF-10005')), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_card_NF-88242')), findsOneWidget);

      // Verify sub-state indicators in collapsed cards
      expect(find.text('Awaiting Provider Acceptance'), findsWidgets);
      expect(find.text('Service Scheduled • Awaiting Service Date'), findsOneWidget);
    });

    testWidgets(
        'Tapping Service Scheduled pending booking expands detail block with scheduled date, status and action buttons',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testScheduledBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Before expansion, detail block is not shown
      expect(find.byKey(const ValueKey('pending_detail_block_NF-88242')), findsNothing);

      // Tap card to expand
      await tester.tap(find.byKey(const ValueKey('booking_card_NF-88242')));
      await tester.pumpAndSettle();

      // Expanded detail block is now shown
      expect(find.byKey(const ValueKey('pending_detail_block_NF-88242')), findsOneWidget);
      expect(find.text('Service Scheduled'), findsOneWidget);
      expect(
          find.text(
              'Your provider has confirmed the booking. Service is scheduled for Sat, 28 Nov 2026.'),
          findsOneWidget);
      expect(find.text('Service has not started yet.'), findsOneWidget);
      expect(find.text('Current Status'), findsOneWidget);
      expect(find.text('Awaiting Service Date'), findsOneWidget);

      // Action buttons: Cancel and View Bill
      expect(find.byKey(const ValueKey('cancel_button_NF-88242')), findsOneWidget);
      expect(find.byKey(const ValueKey('view_bill_button_NF-88242')), findsOneWidget);
      expect(find.text('View Bill'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets(
        'Tapping View Bill on Service Scheduled booking opens original Booking Bill with exact reference, back returns to Pending tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testScheduledBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Tap card to expand
      await tester.tap(find.byKey(const ValueKey('booking_card_NF-88242')));
      await tester.pumpAndSettle();

      // Tap View Bill
      await tester.tap(find.byKey(const ValueKey('view_bill_button_NF-88242')));
      await tester.pumpAndSettle();

      // Original Booking Bill opened with reference and amount
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('#INV-88242'), findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsWidgets);

      // Tap Back on Bill
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      // Returned to My Bookings with Pending tab preserved
      expect(find.text('My Bookings'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_pending')),
              matching: find.text('Pending')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('booking_card_NF-88242')), findsOneWidget);
    });

    testWidgets(
        'Tapping Cancel on pending booking displays confirmation dialog, confirming moves booking to Cancelled tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testScheduledBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Tap Cancel on pending booking
      await tester.tap(find.byKey(const ValueKey('cancel_button_NF-88242')));
      await tester.pumpAndSettle();

      // Confirmation dialog opens
      expect(find.text('Cancel this booking?'), findsOneWidget);
      expect(find.text('Are you sure you want to cancel this booking?'), findsOneWidget);
      expect(find.byKey(const ValueKey('keep_booking_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_cancellation_button')), findsOneWidget);

      // Confirm cancellation
      await tester.tap(find.byKey(const ValueKey('confirm_cancellation_button')));
      await tester.pumpAndSettle();

      // Booking status updated to cancelled in repository
      final updated = BookingRepository.getBookingById('NF-88242');
      expect(updated!.status, equals(BookingStatus.cancelled));

      // Moved to Cancelled tab
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_cancelled')),
              matching: find.text('Cancelled')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('booking_card_NF-88242')), findsOneWidget);
    });

    testWidgets(
        'Tapping an Awaiting Provider Acceptance booking expands detail block with View Summary action',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testPendingBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=pending'));
      await tester.pumpAndSettle();

      // Tap card to expand
      await tester.tap(find.byKey(const ValueKey('booking_card_NF-10005')));
      await tester.pumpAndSettle();

      // Detail block for Awaiting Provider Acceptance
      expect(find.byKey(const ValueKey('pending_detail_block_NF-10005')), findsOneWidget);
      expect(find.text('Awaiting Provider Acceptance'), findsWidgets);
      expect(
          find.text('Your booking request has been submitted. Waiting for provider confirmation.'),
          findsOneWidget);
      expect(find.text('Provider has not accepted yet.'), findsOneWidget);
      expect(find.text('Current Status'), findsOneWidget);

      // Actions: Cancel and View Summary
      expect(find.byKey(const ValueKey('cancel_button_NF-10005')), findsOneWidget);
      expect(find.byKey(const ValueKey('view_summary_button_NF-10005')), findsOneWidget);
      expect(find.text('View Summary'), findsOneWidget);
    });
  });

  group('Active Tab — Styling, Progress Stages & Single Full-Width Action (Test G)', () {
    testWidgets(
        'Active booking card renders all required elements matching reference design',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final activeBooking = BookingModel(
        id: 'NF-88241',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair & Service'],
        category: 'AC Repair',
        location: 'No. 42, Galle Road, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime(2026, 11, 24),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.inProgress,
        createdAt: DateTime.now(),
        estimatedTotal: 4800,
        approvedQuoteAmount: 4800,
        isQuoteApproved: true,
        isWorkFinished: false,
        serviceProgress: 'Work in Progress',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
        paymentStatus: 'Paid (Demo)',
        hasSavedBill: true,
        billReference: '#INV-88241',
        isSimulated: true,
      );

      BookingRepository.updateBooking(activeBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      // Card is displayed on Active tab
      expect(find.byKey(const ValueKey('booking_card_NF-88241')), findsOneWidget);

      // 1. Service name & provider name
      expect(find.text('AC Repair & Service'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);

      // 2. Small green Active status badge
      final activeBadge = find.descendant(
        of: find.byKey(const ValueKey('booking_card_NF-88241')),
        matching: find.text('Active'),
      );
      expect(activeBadge, findsOneWidget);

      // 3. Soft light-green information container
      expect(find.byKey(const ValueKey('active_info_container_NF-88241')), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
      expect(find.text('Provider Accepted Your Booking'), findsOneWidget);
      expect(find.byIcon(Icons.build_rounded), findsOneWidget);
      expect(find.textContaining('Current status: '), findsOneWidget);
      expect(find.textContaining('Work in Progress'), findsOneWidget);
      expect(
          find.text('The technician has started the service. Work is not finished yet.'),
          findsOneWidget);

      // 4. Chat with Provider button is COMPLETELY REMOVED
      expect(find.text('Chat with Provider'), findsNothing);
      expect(find.byKey(const ValueKey('chat_with_provider_button')), findsNothing);

      // 5. Only the single full-width View Summary button appears at the bottom
      expect(find.byKey(const ValueKey('view_summary_button_NF-88241')), findsOneWidget);
      expect(find.text('View Summary'), findsOneWidget);
      expect(find.byKey(const ValueKey('cancel_button_NF-88241')), findsNothing);
    });

    testWidgets(
        'Dynamic wording reflects On the Way and Provider Confirmed without displaying Work in Progress',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // On the Way booking
      final onTheWayBooking = BookingModel(
        id: 'NF-20001',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Filter Cleaning'],
        category: 'AC Repair',
        location: 'No. 10, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime.now(),
        timeSlot: '02:00 PM – 04:00 PM',
        status: BookingStatus.inProgress,
        createdAt: DateTime.now(),
        estimatedTotal: 2500,
        isQuoteApproved: true,
        isWorkFinished: false,
        serviceProgress: 'On the Way',
        hasSavedBill: false,
      );

      BookingRepository.updateBooking(onTheWayBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      expect(find.text('Provider Accepted Your Booking'), findsOneWidget);
      expect(find.textContaining('On the Way'), findsOneWidget);
      expect(find.text('Your provider is on the way.'), findsOneWidget);
      expect(find.text('The technician has started the service. Work is not finished yet.'),
          findsNothing);

      // Provider Confirmed unstarted booking
      final confirmedBooking = onTheWayBooking.copyWith(
        id: 'NF-20002',
        serviceProgress: 'Provider Confirmed',
      );

      BookingRepository.updateBooking(confirmedBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Provider Confirmed'), findsOneWidget);
      expect(find.text('Your provider has accepted the booking. Work has not started yet.'),
          findsOneWidget);
    });

    testWidgets(
        'View Summary opens saved Booking Bill when available, back returns to Active tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final activeBookingWithBill = BookingModel(
        id: 'NF-88241',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair & Service'],
        category: 'AC Repair',
        location: 'No. 42, Galle Road, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime(2026, 11, 24),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.inProgress,
        createdAt: DateTime.now(),
        estimatedTotal: 4800,
        approvedQuoteAmount: 4800,
        isQuoteApproved: true,
        isWorkFinished: false,
        serviceProgress: 'Work in Progress',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
        paymentStatus: 'Paid (Demo)',
        hasSavedBill: true,
        billReference: '#INV-88241',
        isSimulated: true,
      );

      BookingRepository.updateBooking(activeBookingWithBill);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      // Tap View Summary
      await tester.tap(find.byKey(const ValueKey('view_summary_button_NF-88241')));
      await tester.pumpAndSettle();

      // Opens original Booking Bill
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('#INV-88241'), findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);

      // Back returns to Active tab
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('My Bookings'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_active')),
              matching: find.text('Active')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('booking_card_NF-88241')), findsOneWidget);
    });

    testWidgets(
        'View Summary opens Booking Summary when no saved invoice exists, back returns to Active tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final activeBookingNoBill = BookingModel(
        id: 'NF-30001',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Checkup'],
        category: 'AC Repair',
        location: 'No. 15, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime.now(),
        timeSlot: '11:00 AM – 01:00 PM',
        status: BookingStatus.inProgress,
        createdAt: DateTime.now(),
        estimatedTotal: 3000,
        isQuoteApproved: false,
        isWorkFinished: false,
        hasSavedBill: false,
      );

      BookingRepository.updateBooking(activeBookingNoBill);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      // Tap View Summary
      await tester.tap(find.byKey(const ValueKey('view_summary_button_NF-30001')));
      await tester.pumpAndSettle();

      // Opens Booking Summary screen
      expect(find.text('Booking Summary'), findsOneWidget);

      // Back returns to Active tab
      await tester.tap(find.byKey(const ValueKey('booking_summary_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('My Bookings'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_active')),
              matching: find.text('Active')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('booking_card_NF-30001')), findsOneWidget);
    });

    testWidgets(
        'Future scheduled booking that has not started stays under Pending, not Active',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testScheduledBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      // Future scheduled booking NF-88242 must NOT appear under Active tab
      expect(find.byKey(const ValueKey('booking_card_NF-88242')), findsNothing);

      // Switch to Pending tab
      await tester.tap(find.byKey(const ValueKey('tab_pending')));
      await tester.pumpAndSettle();

      // NF-88242 appears under Pending tab
      expect(find.byKey(const ValueKey('booking_card_NF-88242')), findsOneWidget);
    });
  });
}
