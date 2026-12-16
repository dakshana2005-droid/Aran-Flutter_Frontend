import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_booking_lifecycle.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_chat_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/service_completion_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/online_payment_screen.dart';
import 'package:aran/modules/nearfix/providers/screens/service_details_screen.dart';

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
      status: BookingStatus.pendingConfirmation,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      isSimulated: true,
      customerId: CustomerChatSession.id,
    );
  });

  Widget buildTestBookingSummaryApp({
    BookingModel? initialBooking,
  }) {
    final effective = initialBooking ?? testBooking;

    final router = GoRouter(
      initialLocation: '/nearfix/bookings/summary',
      routes: [
        GoRoute(
          path: '/nearfix/bookings/summary',
          builder: (context, state) {
            return BookingSummaryScreen(
              booking: effective,
              bookingId: effective.id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/services/details',
          builder: (context, state) {
            final map = state.extra as Map<String, dynamic>? ?? {};
            return ServiceDetailsScreen(
              providerId: map['providerId'] as String? ?? 'ravi_ac_01',
              serviceNames: (map['services'] as List?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  const ['AC Repair'],
              location: map['location'] as String? ?? 'Colombo 03, Colombo',
              isReadOnly: map['isReadOnly'] as bool? ?? false,
              openedFromBookingSummary:
                  map['openedFromBookingSummary'] as bool? ?? false,
              bookingId: map['bookingId'] as String?,
              approvedTotal: map['approvedTotal'] as num?,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/confirmation',
          builder: (context, state) =>
              const Scaffold(body: Text('Mock Confirmation Screen')),
        ),
        GoRoute(
          path: '/nearfix/bookings/chat',
          builder: (context, state) {
            BookingModel? booking;
            if (state.extra is BookingModel) {
              booking = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'] ??
                state.uri.queryParameters['bookingId'];
            return CustomerBookingChatScreen(
              booking: booking ?? effective,
              bookingId: id ?? effective.id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/payments/online',
          builder: (context, state) {
            BookingModel? booking;
            if (state.extra is BookingModel) {
              booking = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'] ??
                state.uri.queryParameters['bookingId'];
            return OnlinePaymentScreen(
              booking: booking ?? effective,
              bookingId: id ?? effective.id,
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
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Customer Screen 8 — Booking Summary Tests', () {
    testWidgets('Managed summary aligns action rows on narrow and wide viewports',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final booking = testBooking.copyWith(
        id: 'REQ-LONG-BOOKING-REFERENCE-FOR-RESPONSIVE-SUMMARY',
        // Accepted but work not started: chat/call/cancel are available.
        status: BookingStatus.confirmed,
        requestStatus: BookingRequestStatus.accepted,
        customerId: CustomerChatSession.id,
        customerLifecycle: const CustomerBookingLifecycle(),
        isWorkFinished: false,
      );
      final actions = find.byKey(const ValueKey('booking_summary_bottom_actions'));
      final track = find.byKey(const ValueKey('track_booking_button'));
      final chat = find.byKey(const ValueKey('chat_with_provider_button'));
      final call = find.byKey(const ValueKey('call_provider_button'));
      final cancel = find.byKey(const ValueKey('cancel_booking_button'));

      for (final width in [320.0, 1280.0]) {
        tester.view.physicalSize = Size(width, 1300);
        await tester.pumpWidget(buildTestBookingSummaryApp(initialBooking: booking));
        await tester.pumpAndSettle();

        expect(tester.widget<Text>(find.text('Booking Information')).maxLines, isNull);
        expect(find.descendant(
          of: actions,
          matching: find.byKey(const ValueKey('service_details_button')),
        ), findsNothing);
        expect(tester.getSize(track).width, tester.getSize(cancel).width);
        expect(tester.getSize(track).height, inInclusiveRange(52, 56));
        expect(tester.getSize(cancel).height, inInclusiveRange(52, 56));
        expect(tester.getSize(chat), tester.getSize(call));
        expect(tester.getTopLeft(chat).dy, tester.getTopLeft(call).dy);
        expect(tester.getTopLeft(chat).dx, lessThan(tester.getTopLeft(call).dx));
        expect(tester.getBottomLeft(track).dy, lessThan(tester.getTopLeft(chat).dy));
        expect(tester.getBottomLeft(chat).dy, lessThan(tester.getTopLeft(cancel).dy));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('Renders all visual elements of Screen 8 matching target design',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingSummaryApp());
      await tester.pumpAndSettle();

      // 1. Top Navigation Bar
      expect(find.byKey(const ValueKey('booking_summary_back_button')),
          findsOneWidget);
      expect(find.text('Booking Summary'), findsOneWidget);

      // 2. Top Progress Tracker
      expect(find.byKey(const ValueKey('booking_progress_tracker')),
          findsOneWidget);
      expect(find.text('Request Sent'), findsOneWidget);
      expect(find.text('Provider Confirmed'), findsOneWidget);
      expect(find.text('On the Way'), findsOneWidget);
      expect(find.text('Work Finished'), findsOneWidget);

      // 3. Booking Information Card
      expect(find.byKey(const ValueKey('booking_information_card')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('booking_id_badge')), findsOneWidget);
      expect(find.text('#NF-88241'), findsOneWidget);

      // Provider details
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);

      // Service and Sub-services
      expect(find.text('Service & Items'), findsOneWidget);
      expect(find.text('AC Repair'), findsWidgets);
      expect(find.text('AC Gas Refill'), findsOneWidget);

      // Scheduled Date & Time
      expect(find.text('Scheduled Date & Time'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_summary_datetime')),
          findsOneWidget);
      expect(find.textContaining('10:00 AM – 12:00 PM'), findsOneWidget);

      // Service Location
      expect(find.text('Service Location'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_summary_location')),
          findsOneWidget);
      expect(find.textContaining('Home • No. 42, Galle Road, Colombo 03'),
          findsOneWidget);

      // Total Amount (Approved)
      expect(find.byKey(const ValueKey('booking_total_approved_section')),
          findsOneWidget);
      expect(find.text('Approved Quote'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_total_approved_text')),
          findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);

      // 4. Choose Payment Method Button
      expect(find.byKey(const ValueKey('choose_payment_method_button')),
          findsOneWidget);
      expect(find.textContaining('Choose Payment Method'), findsOneWidget);

      // 5. Bottom Buttons: chat is only offered after the provider accepts
      // and before work starts, so a pending request has no chat button.
      expect(find.byKey(const ValueKey('chat_with_provider_button')),
          findsNothing);

      expect(find.byKey(const ValueKey('service_details_button')),
          findsOneWidget);
      expect(find.text('Service Details'), findsOneWidget);

      // Demo Mode Tag
      expect(find.text('Demo Mode: Booking request simulated'), findsOneWidget);
    });

    testWidgets('Choose Payment Method opens sheet, changes selection, preserves on cancel',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final finished = testBooking.copyWith(
        status: BookingStatus.inProgress,
        requestStatus: BookingRequestStatus.accepted,
        isWorkFinished: true,
      );
      BookingRepository.updateBooking(finished);
      await tester.pumpWidget(buildTestBookingSummaryApp(initialBooking: finished));
      await tester.pumpAndSettle();

      // Unpaid active summaries omit the payment section.
      expect(find.byKey(const ValueKey('booking_summary_payment_method')),
          findsNothing);
      expect(find.text('Not Selected'), findsNothing);
      expect(find.text('Choose Payment Method'),
          findsOneWidget);

      // Tap Choose Payment Method button
      final choosePayment = find.byKey(const ValueKey('choose_payment_method_button'));
      await tester.ensureVisible(choosePayment);
      await tester.tap(choosePayment);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);
      expect(find.text('Choose Payment Method'), findsWidgets);
      expect(find.text('Cash Payment'), findsWidgets);
      expect(find.text('Pay in cash after service completion'), findsOneWidget);
      expect(find.text('Online Payment'), findsOneWidget);
      expect(find.text('Pay online (Demo only)'), findsOneWidget);

      // BNPL / Koko MUST NOT be present
      expect(find.text('Koko (Buy Now, Pay Later)'), findsNothing);

      // Select Online Payment
      await tester.tap(find.byKey(const ValueKey('payment_tile_Online Payment')));
      await tester.pumpAndSettle();

      // Tap Apply Payment Method -> Opens Screen 11 (Online Payment Demo)
      await tester.tap(find.byKey(const ValueKey('confirm_payment_method_button')));
      await tester.pumpAndSettle();

      // Screen 11 is now open
      expect(find.byKey(const ValueKey('payment_method_sheet')), findsNothing);
      expect(find.byKey(const ValueKey('demo_payment_banner')), findsOneWidget);
      expect(find.text('Demo payment — No real money will be charged'), findsOneWidget);
      expect(find.byKey(const ValueKey('pay_now_button')), findsOneWidget);

      // Tap Back on Screen 11 -> Returns to Screen 8 with exact same booking
      await tester.tap(find.byKey(const ValueKey('online_payment_back_button')));
      await tester.pumpAndSettle();

      // The saved method stays out of the unpaid summary.
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Choose Payment Method'),
          findsOneWidget);
      expect(find.text('Online Payment'), findsNothing);
      expect(BookingRepository.getBookingById(finished.id)!.selectedPaymentMethod,
          'Online Payment');

      // Reopen sheet: test Cash Payment (must skip Screen 11)
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('payment_tile_Cash Payment')));
      await tester.pumpAndSettle();

      // Apply Cash Payment -> Opens Cash on Delivery Bill screen first
      await tester.tap(find.byKey(const ValueKey('confirm_payment_method_button')));
      await tester.pumpAndSettle();

      // Screen 11 must NOT be open
      expect(find.byKey(const ValueKey('demo_payment_banner')), findsNothing);
      expect(find.byKey(const ValueKey('payment_option_card')), findsNothing);

      // Bill Screen IS open
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.byKey(const ValueKey('bill_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('bill_reference_banner')), findsOneWidget);
      expect(find.text('Pay in cash after service completion'), findsOneWidget);
      expect(find.text('Payment Method: Cash Payment'), findsOneWidget);
      expect(find.text('Unpaid'), findsWidgets);
      expect(find.byKey(const ValueKey('download_bill_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('proceed_to_completion_button')), findsOneWidget);

      // Screen 12 is NOT yet open
      expect(find.byType(ServiceCompletionScreen), findsNothing);

      // Tap Proceed to Service Completion -> Opens Screen 12
      await tester.tap(find.byKey(const ValueKey('proceed_to_completion_button')));
      await tester.pumpAndSettle();

      // Screen 12 is now open
      expect(find.text('Service Completion'), findsOneWidget);
      expect(find.byKey(const ValueKey('completion_booking_card')), findsOneWidget);
      expect(find.text('Cash Payment'), findsWidgets);
      expect(find.text('Unpaid'), findsWidgets);

      // Tap Back on Screen 12 -> Returns to Bill Screen
      await tester.tap(find.byKey(const ValueKey('service_completion_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('Booking Bill'), findsOneWidget);

      // Tap Back on Bill Screen -> Returns to Screen 8 with Cash Payment preserved
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Choose Payment Method'),
          findsOneWidget);
      expect(find.text('Cash Payment'), findsNothing);
      expect(BookingRepository.getBookingById(finished.id)!.selectedPaymentMethod,
          'Cash Payment');

      // Reopen sheet: test dismissing without applying preserves selection
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);

      // Select Online Payment inside sheet
      await tester.tap(find.byKey(const ValueKey('payment_tile_Online Payment')));
      await tester.pumpAndSettle();

      // Dismiss without applying
      await tester.tap(find.byKey(const ValueKey('close_payment_sheet_button')));
      await tester.pumpAndSettle();

      // Selection must remain Cash Payment
      expect(find.byKey(const ValueKey('payment_method_sheet')), findsNothing);
      expect(find.text('Choose Payment Method'),
          findsOneWidget);
      expect(find.text('Cash Payment'), findsNothing);
      expect(BookingRepository.getBookingById(finished.id)!.selectedPaymentMethod,
          'Cash Payment');
    });

    testWidgets(
        'Chat with Provider adds an unsent local message and Back returns to Screen 8',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      BookingRepository.addBooking(testBooking.copyWith(customerId: CustomerChatSession.id));
      await tester.pumpWidget(buildTestBookingSummaryApp());
      await tester.pumpAndSettle();

      // Tap Chat with Provider button on Screen 8
      await tester.ensureVisible(find.byKey(const ValueKey('chat_with_provider_button')));
      await tester.tap(find.byKey(const ValueKey('chat_with_provider_button')));
      await tester.pumpAndSettle();

      // Chat screen is open
      expect(find.byKey(const ValueKey('chat_back_button')), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      // No booking card above the messages; it is in the menu.
      expect(find.byKey(const ValueKey('chat_booking_card')), findsNothing);
      expect(find.text('Booking ID: NF-88241'), findsNothing);
      expect(find.byKey(const ValueKey('chat_call_button')), findsNothing);
      expect(find.text('No messages yet.'), findsOneWidget);
      final send = find.byKey(const ValueKey('chat_send_button'));
      expect(tester.widget<IconButton>(send).onPressed, isNull);

      // Text input send
      await tester.enterText(
          find.byKey(const ValueKey('chat_input_field')), 'Main gate is open');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chat_send_button')));
      await tester.pumpAndSettle();
      expect(find.text('Main gate is open'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const ValueKey('chat_input_field'))).controller?.text, isEmpty);

      expect(find.textContaining('Not Sent'), findsOneWidget);

      // Back navigation returns to Screen 8
      await tester.tap(find.byKey(const ValueKey('chat_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_information_card')),
          findsOneWidget);
      expect(find.text('#NF-88241'), findsOneWidget);
    });

    testWidgets(
        'Service Details button opens Screen 6 in read-only mode for the same booking, and Back returns to Screen 8',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingSummaryApp());
      await tester.pumpAndSettle();

      // Tap Service Details button on Screen 8
      await tester.ensureVisible(find.byKey(const ValueKey('service_details_button')));
      await tester.tap(find.byKey(const ValueKey('service_details_button')));
      await tester.pumpAndSettle();

      // Screen 6 is now displayed
      expect(find.text('Service Details'), findsOneWidget);
      expect(find.textContaining('Booking #NF-88241 • Details'), findsOneWidget);

      // READ-ONLY VERIFICATION: "Book this Service" button MUST NOT be present
      expect(find.byKey(const ValueKey('book_this_service_button')),
          findsNothing);
      expect(find.text('Book this Service'), findsNothing);
      expect(find.text('Book 2 Services'), findsNothing);

      // Service information is visible
      expect(find.text('Ravi AC Service'), findsWidgets);

      // BACK NAVIGATION VERIFICATION: Tap Back on Screen 6
      expect(find.byKey(const ValueKey('service_details_back_button')),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('service_details_back_button')));
      await tester.pumpAndSettle();

      // Must return to Screen 8 — Booking Summary (not Provider Profile or Screen 5 or Home)
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_information_card')),
          findsOneWidget);
      expect(find.text('#NF-88241'), findsOneWidget);

      // SAFETY VERIFICATION: No new bookings created in repository
      expect(BookingRepository.getAllBookings(), isEmpty);
    });
  });
}
