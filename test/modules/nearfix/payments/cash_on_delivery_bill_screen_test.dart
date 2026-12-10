import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/service_completion_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';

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
      serviceCharge: 4000,
      transportFee: 800,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      isSimulated: true,
    );
    BookingRepository.updateBooking(testBooking);
  });

  Widget buildTestBillApp({
    BookingModel? initialBooking,
    Future<String> Function(String, String)? saveBill,
  }) {
    final effective = initialBooking ?? testBooking;

    final router = GoRouter(
      initialLocation: '/nearfix/bookings/bill',
      routes: [
        GoRoute(
          path: '/nearfix/bookings/bill',
          builder: (context, state) {
            return CashOnDeliveryBillScreen(
              booking: effective,
              bookingId: effective.id,
              saveBill: saveBill ?? (_, _) async => throw StateError('Unexpected download'),
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/completion',
          builder: (context, state) {
            BookingModel? booking;
            if (state.extra is BookingModel) {
              booking = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'] ??
                state.uri.queryParameters['bookingId'];
            return ServiceCompletionScreen(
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

  group('NearFix Customer — Cash on Delivery Bill Screen Tests', () {
    testWidgets('Renders all bill and invoice elements matching NearFix design',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBillApp());
      await tester.pumpAndSettle();

      // 1. Top bar
      expect(find.byKey(const ValueKey('bill_back_button')), findsOneWidget);
      expect(find.text('Booking Bill'), findsOneWidget);

      // 2. Reference notice banner
      expect(find.byKey(const ValueKey('bill_reference_banner')), findsOneWidget);
      expect(find.text('Pay in cash after service completion'), findsOneWidget);
      expect(
          find.textContaining('This bill is for reference only'), findsOneWidget);

      // 3. Bill Card
      expect(find.byKey(const ValueKey('bill_card')), findsOneWidget);
      expect(find.text('NEARFIX INVOICE'), findsOneWidget);
      expect(find.text('#INV-88241'), findsOneWidget);
      expect(find.text('Unpaid'), findsWidgets);

      // Provider and location details
      expect(find.textContaining('Ravi AC Service (Verified)'), findsOneWidget);
      expect(find.textContaining('Home • No. 42, Galle Road, Colombo 03'),
          findsOneWidget);
      expect(find.textContaining('10:00 AM – 12:00 PM'), findsOneWidget);

      // Selected services
      expect(find.text('Selected Service(s)'), findsOneWidget);
      expect(find.text('AC Repair • AC Gas Refill'), findsOneWidget);

      // Amount Breakdown
      expect(find.text('Amount Breakdown'), findsOneWidget);
      expect(find.text('Service / Labour Charge'), findsOneWidget);
      expect(find.text('Transport Fee'), findsOneWidget);
      expect(find.text('LKR 4,000'), findsOneWidget); // 4800 - 800
      expect(find.text('LKR 800'), findsOneWidget);

      // Total Amount
      expect(find.text('Total Amount'), findsOneWidget);
      expect(find.byKey(const ValueKey('bill_total_amount_text')), findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);

      // Payment Method: Cash Payment (Pending)
      expect(find.text('Payment Method: Cash Payment'), findsOneWidget);

      // Action Buttons
      expect(find.byKey(const ValueKey('download_bill_button')), findsOneWidget);
      expect(find.text('Download Bill (Demo)'), findsOneWidget);

      expect(find.byKey(const ValueKey('proceed_to_completion_button')),
          findsOneWidget);
      expect(find.text('Service Completion'), findsOneWidget);

      // SAFETY: Booking is NOT marked as paid or completed
      final booking = BookingRepository.getBookingById('NF-88241');
      expect(booking!.paymentStatus, equals('Pending'));
      expect(booking.status, equals(BookingStatus.inProgress));
    });

    testWidgets('Download exports the paid demo bill for the displayed booking', (tester) async {
      final paid = testBooking.copyWith(
        status: BookingStatus.completed,
        selectedPaymentMethod: 'Online Payment',
        paymentStatus: 'Paid (Simulated)',
        billReference: '#DEMO-TEST-INVOICE',
      );
      BookingRepository.updateBooking(paid);
      String? filename;
      String? bill;
      await tester.pumpWidget(buildTestBillApp(
        initialBooking: paid,
        saveBill: (name, content) async {
          filename = name;
          bill = content;
          return name;
        },
      ));
      final download = find.byKey(const ValueKey('download_bill_button'));
      await tester.ensureVisible(download);
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(filename, 'NearFix-NF-88241-demo.txt');
      expect(bill, contains('#DEMO-TEST-INVOICE'));
      expect(bill, contains('Ravi AC Service'));
      expect(bill, contains('LKR 4,800'));
      expect(bill, contains('Paid (Demo)'));
      expect(bill, contains('No real money was charged.'));
    });

    testWidgets('Renders dynamic Online Payment Bill with Paid (Demo) and simulated amount',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final onlinePaidBooking = testBooking.copyWith(
        status: BookingStatus.completed,
        paymentStatus: 'Paid (Simulated)',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      );
      BookingRepository.updateBooking(onlinePaidBooking);

      await tester.pumpWidget(buildTestBillApp(initialBooking: onlinePaidBooking));
      await tester.pumpAndSettle();

      // Reference banner for online payment
      expect(find.text('Payment Successful (Demo)'), findsOneWidget);
      expect(find.textContaining('No real money was charged.'), findsOneWidget);

      // Header and Strip Badges
      expect(find.text('Paid (Demo)'), findsWidgets);
      expect(find.text('Pending'), findsNothing);

      // Amount label shows simulated payment amount
      expect(find.text('Simulated payment amount'), findsOneWidget);
      expect(find.text('To be settled in cash'), findsNothing);

      // Method strip
      expect(find.text('Payment Method: Online Payment'), findsOneWidget);

      expect(find.byKey(const ValueKey('proceed_to_completion_button')),
          findsNothing);
    });

    testWidgets('Proceed to Service Completion opens Screen 12 preserving booking data and pending status',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBillApp());
      await tester.pumpAndSettle();

      // Tap Proceed to Service Completion
      await tester.tap(find.byKey(const ValueKey('proceed_to_completion_button')));
      await tester.pumpAndSettle();

      // Screen 12 (Service Completion) is now open
      expect(find.text('Service Completion'), findsOneWidget);
      expect(find.byKey(const ValueKey('completion_booking_card')), findsOneWidget);
      expect(find.text('#NF-88241'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('AC Repair / AC Gas Refill'), findsOneWidget);
      expect(find.text('Cash Payment'), findsWidgets);
      expect(find.text('Unpaid'), findsWidgets);

      // Confirm payment is STILL pending and not automatically completed
      final booking = BookingRepository.getBookingById('NF-88241');
      expect(booking!.paymentStatus, equals('Pending'));
    });

    testWidgets('Back button returns to Booking Summary without resubmitting',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBillApp());
      await tester.pumpAndSettle();

      // Tap Back on Bill screen
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      // Navigates directly back to Booking Summary
      expect(find.text('Mock Booking Summary Screen'), findsOneWidget);
    });
  });
}
