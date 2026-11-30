import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/cancellation_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookingModel testCancelledUnpaidBooking;
  late BookingModel testDeclinedLightingBooking;
  late BookingModel testCancelledPaidPostAcceptanceBooking;
  late BookingModel testCancelledMinimalBooking;

  setUp(() {
    BookingRepository.clear();

    testCancelledUnpaidBooking = BookingModel(
      id: 'NF-50192',
      providerId: 'smart_ac_03',
      providerName: 'Smart AC Solutions',
      providerAvatar: 'assets/images/nearfix/smart_ac_03.jpg',
      serviceNames: const ['Filter Cleaning'],
      category: 'AC Repair',
      location: 'No. 12, Flower Road, Colombo 07',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 19),
      timeSlot: '01:00 PM – 03:00 PM',
      status: BookingStatus.cancelled,
      requestStatus: BookingRequestStatus.cancelled,
      createdAt: DateTime(2026, 11, 18, 11, 15),
      cancellationDateTime: DateTime(2026, 11, 18, 16, 45),
      cancelledBy: 'Customer',
      cancellationReason: 'Customer requested reschedule due to conflict',
      estimatedTotal: 2500,
      isQuoteApproved: false,
      isWorkFinished: false,
      paymentStatus: 'Not Paid',
      hasSavedBill: false,
      isSimulated: true,
    );

    testDeclinedLightingBooking = BookingModel(
      id: 'NF-40821',
      providerId: 'lanka_power_01',
      providerName: 'Lanka Power Electricals',
      providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
      serviceNames: const ['Lighting Setup'],
      category: 'Electrical',
      location: 'No. 24, Duplication Road, Colombo 04',
      locationLabel: 'Apartment',
      scheduledDate: DateTime(2026, 11, 19),
      timeSlot: '02:00 PM – 04:00 PM',
      status: BookingStatus.cancelled,
      requestStatus: BookingRequestStatus.declined,
      createdAt: DateTime(2026, 11, 17, 14, 30),
      cancellationDateTime: DateTime(2026, 11, 18, 10, 15),
      cancelledBy: 'Provider',
      cancellationReason: 'Specialist technician unavailable',
      refundStatus: null,
      estimatedTotal: 2670,
      approvedQuoteAmount: null,
      isQuoteApproved: false,
      isWorkFinished: false,
      selectedPaymentMethod: null,
      paymentStatus: 'Not Paid',
      hasSavedBill: false,
      billReference: null,
      isSimulated: true,
      hasShownResponsePopup: true,
    );

    testCancelledPaidPostAcceptanceBooking = BookingModel(
      id: 'NF-66001',
      providerId: 'quick_fix_01',
      providerName: 'QuickFix Electricals',
      providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
      serviceNames: const ['Switchboard Replacement'],
      category: 'Electrical',
      location: 'No. 10, Park Street, Colombo 02',
      locationLabel: 'Office',
      scheduledDate: DateTime(2026, 11, 20),
      timeSlot: '02:00 PM – 04:00 PM',
      status: BookingStatus.cancelled,
      requestStatus: BookingRequestStatus.accepted,
      createdAt: DateTime(2026, 11, 18, 10, 0),
      cancellationDateTime: DateTime(2026, 11, 19, 14, 0),
      cancelledBy: 'Customer',
      cancellationReason: 'Customer requested cancellation after payment',
      refundStatus: 'Refund Pending',
      estimatedTotal: 4500,
      approvedQuoteAmount: 4500,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      paymentStatus: 'Paid (Demo)',
      hasSavedBill: true,
      billReference: '#INV-66001',
      isSimulated: true,
      hasShownResponsePopup: true,
    );

    testCancelledMinimalBooking = BookingModel(
      id: 'NF-99001',
      providerId: 'quick_fix_01',
      providerName: 'QuickFix Electricals',
      providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
      serviceNames: const ['Switchboard Repair'],
      category: 'Electrical',
      location: 'No. 99, Galle Road, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 20),
      timeSlot: '09:00 AM – 11:00 AM',
      status: BookingStatus.cancelled,
      createdAt: DateTime(2026, 11, 19, 9, 0),
      estimatedTotal: 1800,
      paymentStatus: 'Pending',
      isSimulated: true,
      // cancellationDateTime, cancelledBy, cancellationReason, refundStatus are all null
    );
  });

  Widget buildTestApp({
    required String initialLocation,
  }) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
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
          path: '/nearfix/bookings/bill',
          builder: (context, state) => const Scaffold(
            body: Text('UNEXPECTED_BOOKING_BILL_SCREEN'),
          ),
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('Cancelled Tab Booking Cards', () {
    testWidgets(
        'Cancelled card displays View Cancellation Details button instead of View Bill',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledUnpaidBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // Card is present
      expect(find.byKey(const ValueKey('booking_card_NF-50192')), findsOneWidget);

      // Status badge is Cancelled
      expect(find.text('Cancelled'), findsWidgets);

      // "View Bill" is NOT present on the cancelled card
      expect(find.text('View Bill'), findsNothing);
      expect(find.byKey(const ValueKey('view_bill_button_NF-50192')),
          findsNothing);

      // "View Cancellation Details" button IS present
      expect(find.text('View Cancellation Details'), findsOneWidget);
      expect(
          find.byKey(
              const ValueKey('view_cancellation_details_button_NF-50192')),
          findsOneWidget);
    });

    testWidgets(
        'Declined Lighting Setup card (NF-40821) removes all payment badges, refund badges, and amount',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testDeclinedLightingBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      expect(find.text('Lighting Setup'), findsOneWidget);
      expect(find.text('Lanka Power Electricals'), findsWidgets);
      expect(find.text('No. 24, Duplication Road, Colombo 04'), findsOneWidget);
      expect(find.text('Declined'), findsWidgets);
      expect(find.text('Specialist technician unavailable'), findsOneWidget);
      expect(find.byKey(const ValueKey('cancellation_outcome_NF-40821')),
          findsOneWidget);

      // Payment and refund badges must NOT be displayed
      expect(find.text('Paid (Demo)'), findsNothing);
      expect(find.text('Refund Pending'), findsNothing);
      expect(find.text('Payment Pending'), findsNothing);
      expect(find.text('Not Paid'), findsNothing);
      expect(find.text('Refunded'), findsNothing);
      expect(find.text('LKR 2,670'), findsNothing);
      expect(find.byKey(const ValueKey('cancelled_card_amount_NF-40821')),
          findsNothing);
      expect(find.text('View Cancellation Details'), findsOneWidget);
    });

    testWidgets(
        'Preserves service name, provider name, date/time, location, and payment status for paid booking cancelled after acceptance',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledPaidPostAcceptanceBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      expect(find.text('Switchboard Replacement'), findsOneWidget);
      expect(find.text('QuickFix Electricals'), findsOneWidget);
      expect(find.text('No. 10, Park Street, Colombo 02'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsOneWidget);
      expect(find.text('Refund Pending'), findsOneWidget);
      expect(find.text('LKR 4,500'), findsOneWidget);
      expect(find.text('View Cancellation Details'), findsOneWidget);
    });

    testWidgets(
        'Unpaid cancelled card removes payment badges and amount, and displays request outcome',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledUnpaidBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // No payment badge and no amount displayed
      expect(find.text('Payment Pending'), findsNothing);
      expect(find.text('Not Paid'), findsNothing);
      expect(find.text('LKR 2,500'), findsNothing);

      // Outcome box displayed
      expect(find.byKey(const ValueKey('cancellation_outcome_NF-50192')),
          findsOneWidget);
      expect(find.text('Cancelled'), findsWidgets);
      expect(find.text('Customer requested reschedule due to conflict'),
          findsOneWidget);
      expect(find.text('View Cancellation Details'), findsOneWidget);
    });

    testWidgets(
        'Expired booking card displays Expired badge and deadline outcome without payment info',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final expiredBooking = BookingModel(
        id: 'NF-30519',
        providerId: 'colombo_pipe_02',
        providerName: 'Colombo Pipe Experts',
        providerAvatar: 'assets/images/nearfix/colombo_pipe_02.jpg',
        serviceNames: const ['Drain Cleaning'],
        category: 'Plumbing',
        location: 'No. 8, Station Road, Colombo 04',
        locationLabel: 'Home',
        scheduledDate: DateTime(2026, 11, 15),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.cancelled,
        requestStatus: BookingRequestStatus.expired,
        createdAt: DateTime(2026, 11, 14, 08, 00),
        cancellationDateTime: DateTime(2026, 11, 15, 08, 00),
        cancelledBy: 'System',
        cancellationReason:
            'The provider did not respond before the deadline.',
        estimatedTotal: 3000,
        isQuoteApproved: false,
        isWorkFinished: false,
        paymentStatus: 'Not Paid',
        hasSavedBill: false,
        isSimulated: true,
      );

      BookingRepository.updateBooking(expiredBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // Expired badge displayed
      expect(find.text('Expired – No Response'), findsWidgets);

      // No payment badge and no amount
      expect(find.text('Payment Pending'), findsNothing);
      expect(find.text('Not Paid'), findsNothing);
      expect(find.text('LKR 3,000'), findsNothing);

      // Outcome box displayed
      expect(find.byKey(const ValueKey('cancellation_outcome_NF-30519')),
          findsOneWidget);
      expect(find.text('The provider did not respond before the deadline.'),
          findsOneWidget);
    });

    testWidgets(
        'Declined booking card displays Declined badge and declined outcome without payment info',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final declinedBooking = BookingModel(
        id: 'NF-77881',
        providerId: 'smart_ac_03',
        providerName: 'Smart AC Solutions',
        providerAvatar: 'assets/images/nearfix/smart_ac_03.jpg',
        serviceNames: const ['Filter Cleaning'],
        category: 'AC Repair',
        location: 'No. 12, Flower Road, Colombo 07',
        locationLabel: 'Home',
        scheduledDate: DateTime(2026, 11, 20),
        timeSlot: '01:00 PM – 03:00 PM',
        status: BookingStatus.cancelled,
        requestStatus: BookingRequestStatus.declined,
        createdAt: DateTime(2026, 11, 19, 11, 15),
        cancellationDateTime: DateTime(2026, 11, 19, 14, 00),
        cancelledBy: 'Provider',
        cancellationReason: 'The provider declined your booking request.',
        estimatedTotal: 2500,
        isQuoteApproved: false,
        isWorkFinished: false,
        paymentStatus: 'Not Paid',
        hasSavedBill: false,
        isSimulated: true,
      );

      BookingRepository.updateBooking(declinedBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // Declined badge displayed
      expect(find.text('Declined'), findsWidgets);

      // No payment badge and no amount
      expect(find.text('Payment Pending'), findsNothing);
      expect(find.text('Not Paid'), findsNothing);
      expect(find.text('LKR 2,500'), findsNothing);

      // Outcome box displayed
      expect(find.byKey(const ValueKey('cancellation_outcome_NF-77881')),
          findsOneWidget);
      expect(find.text('The provider declined your booking request.'),
          findsOneWidget);
    });
  });

  group('Cancellation Details Screen UI & Flow', () {
    testWidgets(
        'Tapping View Cancellation Details navigates to Cancellation Details screen and NOT Booking Bill',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testDeclinedLightingBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // Tap View Cancellation Details
      final viewBtn = find.byKey(
          const ValueKey('view_cancellation_details_button_NF-40821'));
      await tester.ensureVisible(viewBtn);
      await tester.tap(viewBtn);
      await tester.pumpAndSettle();

      // Confirm Cancellation Details screen opens
      expect(find.text('Cancellation Details'), findsOneWidget);

      // Ensure normal Booking Bill did NOT open
      expect(find.text('UNEXPECTED_BOOKING_BILL_SCREEN'), findsNothing);
      expect(find.text('Booking Bill'), findsNothing);

      // Confirm screen is read-only: no Pay Now, Proceed, Confirm Completion, etc.
      expect(find.text('Pay Now'), findsNothing);
      expect(find.text('Proceed to Service Completion'), findsNothing);
      expect(find.text('Confirm Completion'), findsNothing);
      expect(find.text('Cancel Booking Again'), findsNothing);
      expect(find.text('View Bill'), findsNothing);
    });

    testWidgets(
        'Cancellation Status card and Booking Info display required fields, and Payment Info is hidden for declined booking',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testDeclinedLightingBooking);

      await tester.pumpWidget(buildTestApp(
          initialLocation:
              '/nearfix/bookings/cancellation-details?id=NF-40821'));
      await tester.pumpAndSettle();

      // Heading and subtitle for declined request
      expect(find.text('Request Declined'), findsOneWidget);
      expect(
          find.text(
              'The provider was unable to accept your booking request.'),
          findsOneWidget);

      // Cancellation details
      expect(find.text('Cancelled By'), findsOneWidget);
      expect(find.text('Provider'), findsOneWidget);
      expect(find.text('Cancellation Reason'), findsOneWidget);
      expect(find.text('Specialist technician unavailable'), findsOneWidget);
      expect(find.text('Cancellation Date & Time'), findsOneWidget);
      expect(find.textContaining('18 Nov 2026'), findsOneWidget);

      // Booking Information card
      expect(find.text('Booking Information'), findsOneWidget);
      expect(find.text('#40821'), findsOneWidget);
      expect(find.text('Lighting Setup'), findsWidgets);
      expect(find.text('Lanka Power Electricals'), findsWidgets);
      expect(find.textContaining('19 Nov 2026'), findsOneWidget);
      expect(find.text('No. 24, Duplication Road, Colombo 04'), findsOneWidget);

      // Payment Information card must be completely HIDDEN for declined booking
      expect(find.text('Payment Information'), findsNothing);
      expect(find.byKey(const ValueKey('cancellation_payment_info_card')),
          findsNothing);
      expect(find.text('Paid (Demo)'), findsNothing);
      expect(find.text('Refund Pending'), findsNothing);
      expect(find.text('LKR 2,670'), findsNothing);
    });

    testWidgets(
        'Payment Information displays original payment details for post-acceptance paid booking and does not change Paid (Demo) to Refunded',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledPaidPostAcceptanceBooking);

      await tester.pumpWidget(buildTestApp(
          initialLocation:
              '/nearfix/bookings/cancellation-details?id=NF-66001'));
      await tester.pumpAndSettle();

      expect(find.text('Booking Cancelled'), findsOneWidget);
      expect(find.text('Payment Information'), findsOneWidget);
      expect(find.text('Credit / Debit Card (Demo)'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsOneWidget);
      expect(find.text('LKR 4,500'), findsOneWidget);
      expect(find.text('Refund Status'), findsOneWidget);
      expect(find.text('Refund Pending'), findsOneWidget);

      // Confirm Paid (Demo) is NOT automatically changed to Refunded
      expect(find.text('Refunded'), findsNothing);
    });

    testWidgets(
        'Missing cancellation details display "Not available" and unpaid booking hides Payment Information',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledMinimalBooking);

      await tester.pumpWidget(buildTestApp(
          initialLocation:
              '/nearfix/bookings/cancellation-details?id=NF-99001'));
      await tester.pumpAndSettle();

      // With null cancellationDateTime, cancelledBy, cancellationReason -> displays "Not available"
      expect(find.text('Not available'), findsNWidgets(3));
      // Unpaid booking hides the Payment Information card completely
      expect(find.text('Payment Information'), findsNothing);
      expect(find.byKey(const ValueKey('cancellation_payment_info_card')),
          findsNothing);
    });

    testWidgets(
        'Paid booking with missing payment method and refund status displays "Not recorded"',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final paidMissingDetailsBooking = BookingModel(
        id: 'NF-99002',
        providerId: 'quick_fix_01',
        providerName: 'QuickFix Electricals',
        providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
        serviceNames: const ['Switchboard Repair'],
        category: 'Electrical',
        location: 'No. 99, Galle Road, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime(2026, 11, 20),
        timeSlot: '09:00 AM – 11:00 AM',
        status: BookingStatus.cancelled,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: DateTime(2026, 11, 19, 9, 0),
        estimatedTotal: 1800,
        paymentStatus: 'Paid (Demo)',
        isSimulated: true,
      );

      BookingRepository.updateBooking(paidMissingDetailsBooking);

      await tester.pumpWidget(buildTestApp(
          initialLocation:
              '/nearfix/bookings/cancellation-details?id=NF-99002'));
      await tester.pumpAndSettle();

      // Payment Information is displayed for paid booking
      expect(find.text('Payment Information'), findsOneWidget);
      // Payment Method and Refund status both -> "Not recorded"
      expect(find.text('Not recorded'), findsNWidgets(2));
    });

    testWidgets(
        'Back to My Bookings button navigates back to My Bookings with Cancelled tab selected',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledUnpaidBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // Open Cancellation Details
      await tester.tap(find.byKey(
          const ValueKey('view_cancellation_details_button_NF-50192')));
      await tester.pumpAndSettle();

      expect(find.text('Cancellation Details'), findsOneWidget);

      // Tap bottom full-width button
      await tester.tap(
          find.byKey(const ValueKey('cancellation_back_to_bookings_button')));
      await tester.pumpAndSettle();

      // Returns to My Bookings -> Cancelled tab
      expect(find.text('My Bookings'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_cancelled')),
              matching: find.text('Cancelled')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('booking_card_NF-50192')), findsOneWidget);
    });

    testWidgets(
        'Top back button navigates back to My Bookings with Cancelled tab selected',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.updateBooking(testCancelledUnpaidBooking);

      await tester.pumpWidget(
          buildTestApp(initialLocation: '/nearfix/bookings?tab=cancelled'));
      await tester.pumpAndSettle();

      // Open Cancellation Details
      await tester.tap(find.byKey(
          const ValueKey('view_cancellation_details_button_NF-50192')));
      await tester.pumpAndSettle();

      expect(find.text('Cancellation Details'), findsOneWidget);

      // Tap top back button
      await tester.tap(
          find.byKey(const ValueKey('cancellation_details_back_button')));
      await tester.pumpAndSettle();

      // Returns to My Bookings -> Cancelled tab
      expect(find.text('My Bookings'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('tab_cancelled')),
              matching: find.text('Cancelled')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('booking_card_NF-50192')), findsOneWidget);
    });
  });
}
