import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:aran/modules/nearfix/bookings/widgets/booking_response_dialogs.dart';
import 'package:aran/modules/nearfix/providers/repositories/provider_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookingModel testAwaitingAcceptanceBooking;
  late BookingModel testScheduledBooking;

  setUp(() {
    BookingClock.reset();
    BookingRepository.clear();

    testAwaitingAcceptanceBooking = BookingModel(
      id: 'NF-AWAIT-01',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Gas Refill'],
      category: 'AC Repair',
      location: 'No. 22, Marine Drive, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime.now().add(const Duration(days: 2)),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.pendingConfirmation,
      requestStatus: BookingRequestStatus.pendingAcceptance,
      createdAt: DateTime.now(),
      requestExpiryTimestamp: DateTime.now().add(const Duration(hours: 24)),
      estimatedTotal: 3180,
      isQuoteApproved: false,
      isWorkFinished: false,
      paymentStatus: 'Not Paid',
      selectedPaymentMethod: null,
      hasSavedBill: false,
      hasShownResponsePopup: true,
      isSimulated: true,
    );

    testScheduledBooking = BookingModel(
      id: 'NF-SCHED-01',
      providerId: 'lanka_power_01',
      providerName: 'Lanka Power Electricals',
      providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
      serviceNames: const ['Fuse Replacement'],
      category: 'Electrical',
      location: 'No. 15, Colombo 05',
      locationLabel: 'Office',
      scheduledDate: DateTime.now().add(const Duration(days: 3)),
      timeSlot: '02:00 PM – 04:00 PM',
      status: BookingStatus.confirmed,
      requestStatus: BookingRequestStatus.accepted,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      estimatedTotal: 2500,
      isQuoteApproved: false,
      isWorkFinished: false,
      paymentStatus: 'Not Paid',
      selectedPaymentMethod: null,
      hasSavedBill: false,
      hasShownResponsePopup: true,
      isSimulated: true,
    );
  });

  tearDown(() {
    BookingClock.reset();
    BookingRepository.clear();
  });

  Widget buildTestApp({BookingFilterTab initialTab = BookingFilterTab.pending}) {
    final router = GoRouter(
      initialLocation: '/nearfix/bookings',
      routes: [
        GoRoute(
          path: '/nearfix/bookings',
          builder: (context, state) => MyBookingsScreen(initialTab: initialTab),
        ),
        GoRoute(
          path: '/nearfix/bookings/summary',
          builder: (context, state) {
            final id = state.uri.queryParameters['id'];
            final b = state.extra is BookingModel
                ? state.extra as BookingModel
                : (id != null ? BookingRepository.getBookingById(id) : null);
            return BookingSummaryScreen(booking: b, bookingId: b?.id ?? id);
          },
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  Future<void> settleWidget(WidgetTester tester) async {
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('Pending Booking Card — Awaiting Provider Acceptance UI', () {
    testWidgets(
        'Displays Estimated Amount, LKR amount, and Subject to final quotation; removes payment badges',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.addBooking(testAwaitingAcceptanceBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      // 1. Verify card appears in Pending tab with status badge "Pending"
      expect(find.byKey(const ValueKey('booking_card_NF-AWAIT-01')), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);
      expect(find.text('Awaiting Provider Acceptance'), findsWidgets);

      // 2. Req: Remove Payment Pending, Not Paid, Paid (Demo), Pay Now badges
      expect(find.text('Payment Pending'), findsNothing);
      expect(find.text('Not Paid'), findsNothing);
      expect(find.text('Paid (Demo)'), findsNothing);
      expect(find.text('Pay Now'), findsNothing);

      // 3. Req: Display Estimated Amount label, LKR amount, and supporting text
      expect(find.text('Estimated Amount'), findsOneWidget);
      expect(find.text('Subject to final quotation'), findsOneWidget);
      expect(find.text('LKR 3,180'), findsOneWidget);

      // 4. Req: Preserve the 24-hour countdown widget in the card
      expect(find.byType(BookingCountdownWidget), findsWidgets);

      // 5. Req: Preserve Details dropdown and toggle expansion
      expect(find.text('Details'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('booking_card_NF-AWAIT-01')));
      await settleWidget(tester);

      // Expanded detail block is shown
      expect(find.byKey(const ValueKey('pending_detail_block_NF-AWAIT-01')), findsOneWidget);

      // In expanded detail section, verify Estimated Amount is still displayed and NO payment badge
      expect(find.text('Estimated Amount'), findsOneWidget);
      expect(find.text('Subject to final quotation'), findsOneWidget);
      expect(find.text('LKR 3,180'), findsOneWidget);
      expect(find.text('Payment Pending'), findsNothing);
      expect(find.text('Not Paid'), findsNothing);

      // 6. Req: Preserve Cancel Request and View Details action buttons
      expect(find.text('Cancel Request'), findsOneWidget);
      expect(find.text('View Details'), findsOneWidget);
      expect(find.byKey(const ValueKey('cancel_button_NF-AWAIT-01')), findsOneWidget);
      expect(find.byKey(const ValueKey('view_summary_button_NF-AWAIT-01')), findsOneWidget);
    });

    testWidgets(
        'Displays Estimate Unavailable when estimated amount is 0 or unavailable',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final customBooking = testAwaitingAcceptanceBooking.copyWith(
        id: 'NF-CUSTOM-01',
        serviceNames: [],
        estimatedTotal: 0,
        otherServiceDescription: 'Custom wiring issue',
      );
      BookingRepository.addBooking(customBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      // Verify card displays "Estimate Unavailable" and NOT "LKR 0"
      expect(find.text('Estimated Amount'), findsOneWidget);
      expect(find.text('Subject to final quotation'), findsOneWidget);
      expect(find.text('Estimate Unavailable'), findsOneWidget);
      expect(find.text('LKR 0'), findsNothing);
    });

    testWidgets(
        'Displays combined estimated total for multiple services matching Service Details calculation',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Two services: e.g. 2800 + 3500 + 600 transport = 6900
      final multiServiceBooking = testAwaitingAcceptanceBooking.copyWith(
        id: 'NF-MULTI-01',
        serviceNames: ['AC General Service', 'AC Filter Cleaning'],
        estimatedTotal: 6900,
      );
      BookingRepository.addBooking(multiServiceBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      expect(find.text('Estimated Amount'), findsOneWidget);
      expect(find.text('Subject to final quotation'), findsOneWidget);
      expect(find.text('LKR 6,900'), findsOneWidget);
    });

    testWidgets(
        'View Details button opens Booking Summary with restricted payment before acceptance',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.addBooking(testAwaitingAcceptanceBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      // Tap View Details
      await tester.tap(find.byKey(const ValueKey('view_summary_button_NF-AWAIT-01')));
      await settleWidget(tester);

      // Opens Booking Summary screen
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Request Sent'), findsOneWidget);

      // Payment remains restricted / unavailable
      expect(find.text('Not Selected'), findsWidgets);
    });

    testWidgets(
        'Amount displayed in pending card matches Service Details calculation for the same provider and service',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Calculate estimate exactly as Service Details does
      final estimate = ProviderRepository.getEstimate('ravi_ac_01', 'AC Repair');
      final expectedTotal = estimate.total;

      final dynamicBooking = testAwaitingAcceptanceBooking.copyWith(
        id: 'NF-EST-MATCH',
        providerId: 'ravi_ac_01',
        serviceNames: ['AC Repair'],
        estimatedTotal: expectedTotal,
      );
      BookingRepository.addBooking(dynamicBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      final whole = expectedTotal.toInt().toString();
      final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
      final formatted = whole.replaceAllMapped(reg, (Match m) => '${m[1]},');

      expect(find.text('Estimated Amount'), findsOneWidget);
      expect(find.text('Subject to final quotation'), findsOneWidget);
      expect(find.text('LKR $formatted'), findsOneWidget);
    });
  });

  group('Pending Booking Card — Cancel Request Flow', () {
    testWidgets(
        'Tapping Cancel Request displays confirmation popup with "Cancel Booking Request?", Keep Request dismisses',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.addBooking(testAwaitingAcceptanceBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      // Tap Cancel Request
      await tester.tap(find.byKey(const ValueKey('cancel_button_NF-AWAIT-01')));
      await settleWidget(tester);

      // Confirmation popup verification
      expect(find.text('Cancel Booking Request?'), findsOneWidget);
      expect(find.text('Are you sure you want to cancel this booking request?'), findsOneWidget);
      expect(find.text('Keep Request'), findsOneWidget);
      expect(find.text('Yes, Cancel Request'), findsOneWidget);

      // Tapping Keep Request cancels dialog without altering booking
      await tester.tap(find.text('Keep Request'));
      await settleWidget(tester);

      expect(find.text('Cancel Booking Request?'), findsNothing);
      final booking = BookingRepository.getBookingById('NF-AWAIT-01')!;
      expect(booking.status, BookingStatus.pendingConfirmation);
      expect(booking.requestStatus, BookingRequestStatus.pendingAcceptance);
      expect(booking.isAwaitingAcceptance, isTrue);
    });

    testWidgets(
        'Confirming Cancel Request updates status, stops countdown, moves to Cancelled tab, and prevents acceptance',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.addBooking(testAwaitingAcceptanceBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      // Tap Cancel Request
      await tester.tap(find.byKey(const ValueKey('cancel_button_NF-AWAIT-01')));
      await settleWidget(tester);

      // Confirm cancellation
      await tester.tap(find.text('Yes, Cancel Request'));
      await settleWidget(tester);

      // 1. Status updated to Cancelled
      final cancelled = BookingRepository.getBookingById('NF-AWAIT-01')!;
      expect(cancelled.status, BookingStatus.cancelled);
      expect(cancelled.requestStatus, BookingRequestStatus.cancelled);
      expect(cancelled.isAwaitingAcceptance, isFalse);

      // 2. Countdown stopped (returns Duration.zero)
      expect(cancelled.remainingResponseTime(), Duration.zero);

      // 3. Moved to Cancelled tab
      final pendingList = BookingRepository.getBookingsForTab(BookingFilterTab.pending);
      expect(pendingList.any((b) => b.id == 'NF-AWAIT-01'), isFalse);

      final cancelledList = BookingRepository.getBookingsForTab(BookingFilterTab.cancelled);
      expect(cancelledList.any((b) => b.id == 'NF-AWAIT-01'), isTrue);

      // 4. Prevent subsequent provider acceptance
      final acceptResult = BookingRepository.simulateProviderAcceptance('NF-AWAIT-01');
      expect(acceptResult, isFalse);

      // 5. No payment or cancellation charge
      expect(cancelled.hasActualPayment, isFalse);
      expect(cancelled.paymentStatus, 'Not Paid');
    });

    testWidgets(
        'Cancellation policy for already accepted/scheduled bookings is preserved',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.addBooking(testScheduledBooking);

      await tester.pumpWidget(buildTestApp(initialTab: BookingFilterTab.pending));
      await settleWidget(tester);

      // For scheduled booking, cancel button says "Cancel" (not "Cancel Request")
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('View Summary'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('cancel_button_NF-SCHED-01')));
      await settleWidget(tester);

      // Popup displays standard booking cancellation text
      expect(find.text('Cancel this booking?'), findsOneWidget);
      expect(find.text('Are you sure you want to cancel this booking?'), findsOneWidget);
      expect(find.text('Keep Booking'), findsOneWidget);
      expect(find.text('Confirm Cancellation'), findsOneWidget);

      await tester.tap(find.text('Confirm Cancellation'));
      await settleWidget(tester);

      final cancelled = BookingRepository.getBookingById('NF-SCHED-01')!;
      expect(cancelled.status, BookingStatus.cancelled);
    });
  });
}
