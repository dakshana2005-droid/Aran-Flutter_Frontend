import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/online_payment_screen.dart';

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
      status: BookingStatus.completed,
      requestStatus: BookingRequestStatus.accepted,
      serviceProgress: 'Work in Progress',
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: true,
      isSimulated: true,
    );
    BookingRepository.updateBooking(testBooking);
  });

  Widget buildTestOnlinePaymentApp({
    BookingModel? initialBooking,
  }) {
    final effective = initialBooking ?? testBooking;

    final router = GoRouter(
      initialLocation: '/nearfix/payments/online',
      routes: [
        GoRoute(
          path: '/nearfix/payments/online',
          builder: (context, state) {
            return OnlinePaymentScreen(
              booking: effective,
              bookingId: effective.id,
            );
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
            return CashOnDeliveryBillScreen(
              booking: booking ?? effective,
              bookingId: id ?? effective.id,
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

  group('NearFix Customer Screen 11 — Online Payment (Demo) Tests', () {
    testWidgets('Renders all Image 2 elements with dynamic booking data',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestOnlinePaymentApp());
      await tester.pumpAndSettle();

      // 1. Top bar
      expect(find.byKey(const ValueKey('online_payment_back_button')),
          findsOneWidget);
      expect(find.text('Online Payment'), findsOneWidget);

      // 2. Green Demo Information Banner (Matching Image 2 placement)
      expect(find.byKey(const ValueKey('demo_payment_banner')), findsOneWidget);
      expect(find.text('Demo payment — No real money will be charged'),
          findsOneWidget);
      expect(
          find.textContaining('This is a simulated payment screen for testing'),
          findsOneWidget);

      // 3. Service Summary Card
      expect(find.byKey(const ValueKey('online_payment_service_card')),
          findsOneWidget);
      expect(find.text('#88241'), findsOneWidget);
      expect(find.text('AC Repair • AC Gas Refill'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.textContaining('Home • No. 42, Galle Road, Colombo 03'),
          findsOneWidget);

      // 4. Amount Due Card (Resolved from approved quote)
      expect(find.byKey(const ValueKey('online_payment_amount_card')),
          findsOneWidget);
      expect(find.text('Amount Due'), findsOneWidget);
      expect(find.text('Approved Quote'), findsOneWidget);
      expect(find.byKey(const ValueKey('online_payment_amount_text')),
          findsOneWidget);
      expect(find.text('LKR 4,800'), findsWidgets);

      // 5. Selectable Demo Options
      expect(find.text('Select Demo Payment Method'), findsOneWidget);

      // Option 1: Credit / Debit Card (default selected)
      expect(find.byKey(const ValueKey('payment_option_card')), findsOneWidget);
      expect(find.text('Credit / Debit Card'), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_card_details')), findsOneWidget);
      expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(find.text('CVV: •••'), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_cardholder_name_field')),
          findsOneWidget);
      expect(find.text('DEMO CARDHOLDER'), findsOneWidget);

      // Option 2: Mobile Wallet
      expect(
          find.byKey(const ValueKey('payment_option_wallet')), findsOneWidget);
      expect(find.text('Mobile Wallet'), findsOneWidget);

      // 6. Pay Now Button
      expect(find.byKey(const ValueKey('pay_now_button')), findsOneWidget);
      expect(find.text('Pay Now'), findsOneWidget);

      // Verify developer-only test toggle row is completely gone with Card selected
      expect(find.byKey(const ValueKey('demo_toggle_eligibility')), findsNothing);
      expect(find.text('Simulate Lock'), findsNothing);
      expect(find.textContaining('State: Quote Approved'), findsNothing);
    });

    testWidgets('Resolves dynamic approved quote and does not hardcode AC Repair or LKR 3,180',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final electricalBooking = BookingModel(
        id: 'NF-99120',
        providerId: 'lanka_power_01',
        providerName: 'Lanka Power Electricals',
        providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
        serviceNames: const ['Wiring Repair', 'Lighting Setup'],
        category: 'Electrical',
        location: 'No. 15, Kandy Road, Colombo 07',
        locationLabel: 'Office',
        scheduledDate: DateTime(2026, 11, 25),
        timeSlot: '02:00 PM – 04:00 PM',
        status: BookingStatus.completed,
        createdAt: DateTime.now(),
        estimatedTotal: 6500,
        approvedQuoteAmount: 6250, // Custom approved quote
        isQuoteApproved: true,
        isWorkFinished: true,
        isSimulated: true,
      );

      await tester.pumpWidget(
          buildTestOnlinePaymentApp(initialBooking: electricalBooking));
      await tester.pumpAndSettle();

      // Must show dynamic electrical services, NOT AC Repair
      expect(find.text('Wiring Repair • Lighting Setup'), findsOneWidget);
      expect(find.text('Lanka Power Electricals'), findsOneWidget);
      expect(find.text('#99120'), findsOneWidget);

      // Must resolve approved quote amount (LKR 6,250), NOT LKR 3,180
      expect(find.text('LKR 6,250'), findsOneWidget);
      expect(find.text('LKR 3,180'), findsNothing);
      expect(find.text('Pay Now'), findsOneWidget);
    });

    testWidgets('Toggling demo options switches between dummy card and demo wallet',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestOnlinePaymentApp());
      await tester.pumpAndSettle();

      // Initially card is selected
      expect(find.byKey(const ValueKey('demo_card_details')), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_wallet_details')), findsNothing);

      // Tap Mobile Wallet option
      await tester.ensureVisible(find.byKey(const ValueKey('payment_option_wallet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('payment_option_wallet')));
      await tester.pumpAndSettle();

      // Wallet details shown, card details hidden
      expect(find.byKey(const ValueKey('demo_wallet_details')), findsOneWidget);
      expect(find.textContaining('Simulated demo wallet'), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_card_details')), findsNothing);
      expect(find.byKey(const ValueKey('demo_cardholder_name_field')), findsNothing);

      // Tap Use Demo Card action after switching back
      await tester.ensureVisible(find.byKey(const ValueKey('payment_option_card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('payment_option_card')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('demo_card_details')), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_cardholder_name_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('use_demo_card_button')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('use_demo_card_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('use_demo_card_button')));
      await tester.pump();
      expect(find.textContaining('Demo test card filled'), findsOneWidget);
      expect(find.text('DEMO CARDHOLDER'), findsOneWidget);
    });

    testWidgets('Cancelled during processing does not produce a paid bill', (tester) async {
      final booking = testBooking.copyWith(status: BookingStatus.inProgress);
      BookingRepository.updateBooking(booking);
      await tester.pumpWidget(buildTestOnlinePaymentApp(initialBooking: booking));
      await tester.pumpAndSettle();
      final pay = find.byKey(const ValueKey('pay_now_button'));
      await tester.ensureVisible(pay);
      await tester.tap(pay);
      await tester.pump(const Duration(milliseconds: 100));
      expect(BookingRepository.cancelBooking(booking.id), isTrue);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(find.text('Payment Successful (Demo)'), findsNothing);
      expect(find.text('Booking Bill'), findsNothing);
      expect(BookingRepository.getBookingById(booking.id)!.hasActualPayment, isFalse);
    });

    testWidgets('Approved in-progress work cannot be paid', (tester) async {
      final inProgress = testBooking.copyWith(
        status: BookingStatus.inProgress,
        isWorkFinished: false,
      );
      BookingRepository.updateBooking(inProgress);
      await tester.pumpWidget(buildTestOnlinePaymentApp(initialBooking: inProgress));
      await tester.pumpAndSettle();

      final pay = find.byKey(const ValueKey('pay_now_button'));
      await tester.ensureVisible(pay);
      await tester.tap(pay);
      await tester.pump();
      expect(find.text(
        'Payment is unavailable until the provider marks the work finished.',
      ), findsOneWidget);
      expect(BookingRepository.getBookingById(inProgress.id)!.hasActualPayment,
          isFalse);
    });

    testWidgets('Blocks payment state if itemized quote is not approved',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final unapprovedQuoteBooking = testBooking.copyWith(
        isQuoteApproved: false,
        isWorkFinished: false,
      );
      BookingRepository.updateBooking(unapprovedQuoteBooking);

      await tester.pumpWidget(
          buildTestOnlinePaymentApp(initialBooking: unapprovedQuoteBooking));
      await tester.pumpAndSettle();

      // Blocked banner is removed per design update
      expect(
          find.byKey(const ValueKey('payment_blocked_banner')), findsNothing);
      expect(find.text('Payment Locked'), findsNothing);

      // Pay Now button is visible and active
      expect(find.byKey(const ValueKey('pay_now_button')), findsOneWidget);

      // Tapping Pay Now when quote unapproved shows blocked feedback SnackBar
      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.pump();
      expect(find.textContaining('Payment is locked until the itemized quote is approved'),
          findsOneWidget);

      // Verify developer-only test toggle row is completely removed
      expect(find.byKey(const ValueKey('demo_toggle_eligibility')), findsNothing);
      expect(find.text('Simulate Lock'), findsNothing);
      expect(find.text('Unlock Payment'), findsNothing);
    });

    testWidgets('Blocks payment if booking is not accepted by provider (awaiting acceptance)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final unacceptedBooking = testBooking.copyWith(
        status: BookingStatus.pendingConfirmation,
        requestStatus: BookingRequestStatus.pendingAcceptance,
        isQuoteApproved: true,
        isWorkFinished: false,
      );
      BookingRepository.updateBooking(unacceptedBooking);

      await tester.pumpWidget(
          buildTestOnlinePaymentApp(initialBooking: unacceptedBooking));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.pump();
      expect(
          find.textContaining('Payment is unavailable until the provider accepts'),
          findsOneWidget);
    });

    testWidgets('Blocks payment if booking is cancelled',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final cancelledBooking = testBooking.copyWith(
        status: BookingStatus.cancelled,
        requestStatus: BookingRequestStatus.cancelled,
        isQuoteApproved: true,
        isWorkFinished: false,
      );
      BookingRepository.updateBooking(cancelledBooking);

      await tester.pumpWidget(
          buildTestOnlinePaymentApp(initialBooking: cancelledBooking));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.pump();
      expect(
          find.textContaining('Payment is unavailable for cancelled'),
          findsOneWidget);
    });

    testWidgets(
        'Pay Now uses the saved finished booking over a stale route snapshot',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestOnlinePaymentApp(
        initialBooking: testBooking.copyWith(isWorkFinished: false),
      ));
      await tester.pumpAndSettle();

      // Tap Pay Now
      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.pump(const Duration(milliseconds: 100));

      // Processing state active
      expect(find.text('Processing Demo Payment...'), findsOneWidget);

      // Complete simulation timer
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Booking Bill screen is now open (Screen 11 opened Bill directly)
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.byKey(const ValueKey('bill_reference_banner')), findsOneWidget);
      expect(find.text('Payment Successful (Demo)'), findsOneWidget);
      expect(find.textContaining('No real money was charged.'), findsOneWidget);

      // Header and Strip Badges
      expect(find.text('Paid (Demo)'), findsWidgets);
      expect(find.text('Payment Method: Online Payment'), findsOneWidget);
      expect(find.text('Simulated payment amount'), findsOneWidget);
      expect(find.text('LKR 4,800'), findsWidgets);

      // Verify repository updated with simulated payment
      final booking = BookingRepository.getBookingById('NF-88241');
      expect(booking!.paymentStatus, equals('Paid (Simulated)'));
      expect(booking.selectedPaymentMethod, equals('Credit / Debit Card (Demo)'));
    });

    testWidgets(
        'Pay Now with Mobile Wallet records Mobile Wallet (Demo) and opens Booking Bill screen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestOnlinePaymentApp());
      await tester.pumpAndSettle();

      // Select Mobile Wallet option
      await tester.ensureVisible(find.byKey(const ValueKey('payment_option_wallet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('payment_option_wallet')));
      await tester.pumpAndSettle();

      // Verify developer-only test toggle row is completely gone with Wallet selected
      expect(find.byKey(const ValueKey('demo_toggle_eligibility')), findsNothing);
      expect(find.text('Simulate Lock'), findsNothing);
      expect(find.textContaining('State: Quote Approved'), findsNothing);

      // Tap Pay Now
      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Processing Demo Payment...'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Booking Bill screen opens showing Mobile Wallet (Demo)
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('Payment Method: Online Payment'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsWidgets);
      expect(find.text('Simulated payment amount'), findsOneWidget);

      final booking = BookingRepository.getBookingById('NF-88241');
      expect(booking!.paymentStatus, equals('Paid (Simulated)'));
      expect(booking.selectedPaymentMethod, equals('Mobile Wallet (Demo)'));
    });

    testWidgets(
        'Revisiting Screen 11 for an already paid booking reopens the existing bill screen without creating a new record',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final alreadyPaidBooking = testBooking.copyWith(
        paymentStatus: 'Paid (Simulated)',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      );
      BookingRepository.updateBooking(alreadyPaidBooking);

      await tester.pumpWidget(
        buildTestOnlinePaymentApp(initialBooking: alreadyPaidBooking),
      );
      // Process postFrameCallback redirect
      await tester.pumpAndSettle();

      // Directly on Booking Bill screen
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('Payment Successful (Demo)'), findsOneWidget);
      expect(find.text('Payment Method: Online Payment'), findsOneWidget);
    });

    testWidgets('Back button returns to Booking Summary without charging or creating duplicate booking',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestOnlinePaymentApp());
      await tester.pumpAndSettle();

      // Tap Back on Screen 11
      await tester.tap(find.byKey(const ValueKey('online_payment_back_button')));
      await tester.pumpAndSettle();

      // Navigates directly back to Booking Summary
      expect(find.text('Mock Booking Summary Screen'), findsOneWidget);
    });
  });
}
