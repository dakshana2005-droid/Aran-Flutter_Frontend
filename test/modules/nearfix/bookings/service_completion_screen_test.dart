import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/service_completion_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookingModel testBooking;

  setUp(() {
    BookingRepository.clear();
    testBooking = BookingModel(
      id: 'NF-88241',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair', 'AC Gas Refill'],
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
      isWorkFinished: true,
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      isSimulated: true,
    );
    BookingRepository.updateBooking(testBooking);
  });

  Widget buildTestServiceCompletionApp({
    BookingModel? initialBooking,
  }) {
    final effective = initialBooking ?? testBooking;

    final router = GoRouter(
      initialLocation: '/nearfix/bookings/completion',
      routes: [
        GoRoute(
          path: '/nearfix/bookings/completion',
          builder: (context, state) {
            return ServiceCompletionScreen(
              booking: effective,
              bookingId: effective.id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/summary',
          builder: (context, state) =>
              const Scaffold(body: Text('Mock Booking Summary Screen')),
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Customer Screen 12 — Service Completion Tests', () {
    testWidgets('Renders all Screen 12 visual elements matching NearFix design',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceCompletionApp());
      await tester.pumpAndSettle();

      // 1. Top Navigation Bar
      expect(find.byKey(const ValueKey('service_completion_back_button')),
          findsOneWidget);
      expect(find.text('Service Completion'), findsOneWidget);

      // 2. Booking Information Card
      expect(find.byKey(const ValueKey('completion_booking_card')),
          findsOneWidget);
      expect(find.text('#88241'), findsOneWidget);
      expect(find.text('Ready to Complete'), findsOneWidget);

      // Provider details
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.textContaining('Verified Provider'), findsOneWidget);

      // Booked services and location
      expect(find.text('AC Repair • AC Gas Refill'), findsOneWidget);
      expect(find.textContaining('Home • No. 42, Galle Road, Colombo 03'),
          findsOneWidget);

      // Scheduled Date and Time
      expect(find.textContaining('10:00 AM – 12:00 PM'), findsOneWidget);

      // Payment Method: Cash on Delivery (Pending)
      expect(find.text('Payment Method'), findsOneWidget);
      expect(find.text('Cash on Delivery'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.textContaining('Cash remains Pending until handed over directly'),
          findsOneWidget);

      // Total Approved Amount
      expect(find.text('Total Approved Amount'), findsOneWidget);
      expect(find.byKey(const ValueKey('completion_approved_amount_text')),
          findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);

      // 3. Optional Notes Field
      expect(find.text('Completion Notes (Optional)'), findsOneWidget);
      expect(find.byKey(const ValueKey('completion_notes_field')),
          findsOneWidget);

      // 4. Confirm Completion Button
      expect(find.byKey(const ValueKey('confirm_completion_button')),
          findsOneWidget);
      expect(find.text('Confirm Completion'), findsOneWidget);

      // Verify developer-only test toggle row is completely removed
      expect(find.byKey(const ValueKey('demo_toggle_completion_eligibility')),
          findsNothing);
      expect(find.text('Simulate Lock'), findsNothing);
      expect(find.textContaining('State: Quote Approved'), findsNothing);
    });

    testWidgets(
        'Confirming completion marks job completed but keeps Cash on Delivery strictly Pending',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceCompletionApp());
      await tester.pumpAndSettle();

      // Enter optional completion notes
      await tester.enterText(
          find.byKey(const ValueKey('completion_notes_field')),
          'Everything tested and cooling effectively.');
      await tester.pumpAndSettle();

      // Tap Confirm Completion
      await tester.tap(find.byKey(const ValueKey('confirm_completion_button')));
      await tester.pump(const Duration(milliseconds: 100));

      // Duplicate tap prevention active
      expect(find.text('Confirming Completion...'), findsOneWidget);

      // Complete simulation timer
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Simulated completion dialog shown
      expect(find.byKey(const ValueKey('service_completion_success_dialog')),
          findsOneWidget);
      expect(find.text('Service Completion Confirmed'), findsOneWidget);
      expect(find.text('SIMULATED COMPLETION • LOCAL DEMO'), findsOneWidget);

      // VERIFY PAYMENT AND COMPLETION ARE KEPT SEPARATE:
      // Status is Completed, but Cash on Delivery remains strictly Pending!
      expect(find.text('Completed (Confirmed)'), findsOneWidget);
      expect(find.text('Pending (Cash to be collected)'), findsOneWidget);
      expect(find.textContaining('Screen 13 (Rating & Feedback) is pending implementation'),
          findsOneWidget);

      // Check repository persistence
      final savedBooking = BookingRepository.getBookingById('NF-88241');
      expect(savedBooking, isNotNull);
      expect(savedBooking!.status, equals(BookingStatus.completed));
      expect(savedBooking.paymentStatus, equals('Pending')); // Must NOT be paid!

      // Tap Return to Booking Summary
      expect(find.byKey(const ValueKey('return_to_summary_from_completion')),
          findsOneWidget);
      await tester.tap(
          find.byKey(const ValueKey('return_to_summary_from_completion')));
      await tester.pumpAndSettle();

      expect(find.text('Mock Booking Summary Screen'), findsOneWidget);
    });

    testWidgets('Back button returns to Booking Summary without confirming completion',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceCompletionApp());
      await tester.pumpAndSettle();

      // Tap Back on Screen 12
      await tester.tap(find.byKey(const ValueKey('service_completion_back_button')));
      await tester.pumpAndSettle();

      // Navigates directly back to Booking Summary
      expect(find.text('Mock Booking Summary Screen'), findsOneWidget);

      // Status in repository remains inProgress (not completed)
      final savedBooking = BookingRepository.getBookingById('NF-88241');
      expect(savedBooking!.status, equals(BookingStatus.inProgress));
    });

    testWidgets('Blocks completion confirmation before eligibility',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ineligibleBooking = testBooking.copyWith(
        isQuoteApproved: false,
        isWorkFinished: false,
      );

      await tester.pumpWidget(
          buildTestServiceCompletionApp(initialBooking: ineligibleBooking));
      await tester.pumpAndSettle();

      // Locked banner shown
      expect(find.byKey(const ValueKey('completion_locked_banner')),
          findsOneWidget);
      expect(find.text('Completion Locked'), findsOneWidget);

      // Confirm button disabled
      expect(find.byKey(const ValueKey('confirm_completion_disabled_button')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_completion_button')),
          findsNothing);

      // Tap disabled button
      await tester.tap(
          find.byKey(const ValueKey('confirm_completion_disabled_button')));
      await tester.pump();
      expect(
          find.textContaining('Service completion is locked until the quote is approved'),
          findsOneWidget);

      // Verify developer-only test toggle row is completely removed
      expect(find.byKey(const ValueKey('demo_toggle_completion_eligibility')),
          findsNothing);
      expect(find.text('Simulate Lock'), findsNothing);
      expect(find.text('Unlock Completion'), findsNothing);
      expect(find.textContaining('State: Quote Approved'), findsNothing);
      expect(find.textContaining('State: Completion Locked'), findsNothing);
    });

    testWidgets(
        'Renders dynamic Online Payment method and status on Service Completion',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final onlinePaid = testBooking.copyWith(
        paymentStatus: 'Paid (Simulated)',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      );
      BookingRepository.updateBooking(onlinePaid);

      await tester.pumpWidget(
        buildTestServiceCompletionApp(initialBooking: onlinePaid),
      );
      await tester.pumpAndSettle();

      expect(find.text('Credit / Debit Card (Demo)'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsOneWidget);
      expect(find.textContaining('Demo payment completed. No cash collection required.'),
          findsOneWidget);

      // Confirm completion keeps payment status Paid (Simulated)
      await tester.tap(find.byKey(const ValueKey('confirm_completion_button')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('service_completion_success_dialog')),
          findsOneWidget);
      expect(find.text('Paid (Demo)'), findsWidgets);

      final booking = BookingRepository.getBookingById('NF-88241');
      expect(booking!.paymentStatus, equals('Paid (Simulated)'));
      expect(booking.selectedPaymentMethod, equals('Credit / Debit Card (Demo)'));
    });
  });
}
