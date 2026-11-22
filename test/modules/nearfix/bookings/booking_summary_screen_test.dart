import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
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
      expect(find.text('Total Amount'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_total_approved_text')),
          findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);

      // 4. Choose Payment Method Button
      expect(find.byKey(const ValueKey('choose_payment_method_button')),
          findsOneWidget);
      expect(find.textContaining('Choose Payment Method'), findsOneWidget);

      // 5. Two Bottom Buttons
      expect(find.byKey(const ValueKey('chat_with_provider_button')),
          findsOneWidget);
      expect(find.text('Chat with Provider'), findsOneWidget);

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

      await tester.pumpWidget(buildTestBookingSummaryApp());
      await tester.pumpAndSettle();

      // Initial state: Cash on Delivery is default
      expect(find.byKey(const ValueKey('booking_summary_payment_method')),
          findsOneWidget);
      expect(find.text('Cash on Delivery'), findsWidgets);
      expect(find.textContaining('Choose Payment Method (Cash on Delivery)'),
          findsOneWidget);

      // Tap Choose Payment Method button
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);
      expect(find.text('Choose Payment Method'), findsWidgets);
      expect(find.text('Cash on Delivery'), findsWidgets);
      expect(find.text('Pay directly after service completion'), findsOneWidget);
      expect(find.text('Online Payment'), findsOneWidget);
      expect(find.text('Pay securely online (Demo only)'), findsOneWidget);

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

      // Back on Screen 8: button and card row now reflect Online Payment
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.textContaining('Choose Payment Method (Online Payment)'),
          findsOneWidget);
      expect(find.text('Online Payment'), findsWidgets);

      // Reopen sheet: test Cash on Delivery (must skip Screen 11)
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('payment_tile_Cash on Delivery')));
      await tester.pumpAndSettle();

      // Apply Cash on Delivery -> Opens Cash on Delivery Bill screen first
      await tester.tap(find.byKey(const ValueKey('confirm_payment_method_button')));
      await tester.pumpAndSettle();

      // Screen 11 must NOT be open
      expect(find.byKey(const ValueKey('demo_payment_banner')), findsNothing);
      expect(find.byKey(const ValueKey('payment_option_card')), findsNothing);

      // Bill Screen IS open
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.byKey(const ValueKey('bill_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('bill_reference_banner')), findsOneWidget);
      expect(find.text('Pay directly after service completion'), findsOneWidget);
      expect(find.text('Payment Method: Cash on Delivery'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);
      expect(find.byKey(const ValueKey('download_bill_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('proceed_to_completion_button')), findsOneWidget);

      // Screen 12 is NOT yet open
      expect(find.text('Service Completion'), findsNothing);

      // Tap Proceed to Service Completion -> Opens Screen 12
      await tester.tap(find.byKey(const ValueKey('proceed_to_completion_button')));
      await tester.pumpAndSettle();

      // Screen 12 is now open
      expect(find.text('Service Completion'), findsOneWidget);
      expect(find.byKey(const ValueKey('completion_booking_card')), findsOneWidget);
      expect(find.text('Cash on Delivery'), findsWidgets);
      expect(find.text('Pending'), findsWidgets);

      // Tap Back on Screen 12 -> Returns to Bill Screen
      await tester.tap(find.byKey(const ValueKey('service_completion_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('Booking Bill'), findsOneWidget);

      // Tap Back on Bill Screen -> Returns to Screen 8 with Cash on Delivery preserved
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.textContaining('Choose Payment Method (Cash on Delivery)'),
          findsOneWidget);
      expect(find.text('Cash on Delivery'), findsWidgets);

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

      // Selection must remain Cash on Delivery
      expect(find.byKey(const ValueKey('payment_method_sheet')), findsNothing);
      expect(find.textContaining('Choose Payment Method (Cash on Delivery)'),
          findsOneWidget);
      expect(find.text('Cash on Delivery'), findsWidgets);
    });

    testWidgets(
        'Chat with Provider button opens customer chat screen, sends messages and quick replies, and Back returns to Screen 8',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingSummaryApp());
      await tester.pumpAndSettle();

      // Tap Chat with Provider button on Screen 8
      await tester.ensureVisible(find.byKey(const ValueKey('chat_with_provider_button')));
      await tester.tap(find.byKey(const ValueKey('chat_with_provider_button')));
      await tester.pumpAndSettle();

      // Chat screen is open
      expect(find.byKey(const ValueKey('chat_back_button')), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Online • Verified Pro'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat_call_button')), findsOneWidget);

      // ETA and context banner
      expect(find.byKey(const ValueKey('chat_eta_banner')), findsOneWidget);
      expect(find.text('AC Repair'), findsWidgets);
      expect(find.text('PROVIDER EN ROUTE'), findsOneWidget);
      expect(find.text('Estimated arrival in 12 mins'), findsOneWidget);
      expect(find.text('#NF-88241'), findsOneWidget);

      // Date divider & Initial messages
      expect(find.text('Today'), findsOneWidget);
      expect(find.textContaining('gathering the necessary equipment'),
          findsOneWidget);

      // Quick reply chip tap
      expect(find.byKey(const ValueKey('quick_reply_Ring the second bell')),
          findsOneWidget);
      await tester.tap(
          find.byKey(const ValueKey('quick_reply_Ring the second bell')));
      await tester.pumpAndSettle();
      expect(find.text('Ring the second bell'), findsWidgets);

      // Text input send
      await tester.enterText(
          find.byKey(const ValueKey('chat_input_field')), 'Main gate is open');
      await tester.tap(find.byKey(const ValueKey('chat_send_button')));
      await tester.pumpAndSettle();
      expect(find.text('Main gate is open'), findsOneWidget);

      // Call button tap
      await tester.tap(find.byKey(const ValueKey('chat_call_button')));
      await tester.pump();
      expect(find.textContaining('Calling Ravi AC Service'), findsOneWidget);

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
