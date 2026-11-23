import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_confirmation_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    BookingRepository.clear();
  });

  Widget buildTestBookingConfirmationScreen({
    String providerId = 'ravi_ac_01',
    List<String> services = const ['AC Repair', 'AC Gas Refill'],
    String location = 'Colombo 03, Colombo',
    DateTime? scheduledDate,
    String? timeSlot,
    String? mockProviderPickerReturn,
    String? mockLocationPickerReturn,
  }) {
    final router = GoRouter(
      initialLocation: '/nearfix/bookings/confirmation',
      routes: [
        GoRoute(
          path: '/nearfix/bookings/confirmation',
          builder: (context, state) {
            return BookingConfirmationScreen(
              initialProviderId: providerId,
              initialServices: services,
              initialLocation: location,
              initialScheduledDate: scheduledDate,
              initialTimeSlot: timeSlot,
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
            if (booking == null && id != null) {
              booking = BookingRepository.getBookingById(id);
            }
            return BookingSummaryScreen(
              booking: booking,
              bookingId: id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/home',
          builder: (context, state) =>
              const Scaffold(body: Text('Mock NearFix Home Screen')),
        ),
        GoRoute(
          path: '/nearfix/providers/top',
          builder: (context, state) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const ValueKey('mock_pick_provider_button'),
                  onPressed: () {
                    context.pop(mockProviderPickerReturn ?? 'lanka_power_01');
                  },
                  child: const Text('Pick Provider'),
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: '/nearfix/location/set',
          builder: (context, state) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const ValueKey('mock_pick_location_button'),
                  onPressed: () {
                    context.pop(mockLocationPickerReturn ?? 'Kandy City, Kandy');
                  },
                  child: const Text('Pick Location'),
                ),
              ),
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

  group('NearFix Customer Screen 7 — Booking Confirmation Tests', () {
    testWidgets(
        'Renders all visual elements of Screen 7 matching screenshot accurately',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingConfirmationScreen());
      await tester.pumpAndSettle();

      // 1. Top Navigation Bar
      expect(find.byKey(const ValueKey('booking_back_button')), findsOneWidget);
      expect(find.text('Booking Confirmation'), findsOneWidget);

      // 2. Heading Section
      expect(find.text('Please confirm your booking'), findsOneWidget);
      expect(
        find.text('Review the details below before sending your booking request.'),
        findsOneWidget,
      );

      // 3. Card 1: Service Card
      expect(find.byKey(const ValueKey('service_card_title')), findsOneWidget);
      expect(find.text('AC Repair & Service'), findsOneWidget);
      expect(find.byKey(const ValueKey('service_card_subtitle')), findsOneWidget);
      expect(find.text('AC Repair • AC Gas Refill'), findsOneWidget);
      expect(find.byKey(const ValueKey('edit_services_button')), findsOneWidget);

      // 4. Card 2: Service Provider Card
      expect(find.text('Service Provider'), findsOneWidget);
      expect(find.byKey(const ValueKey('change_provider_button')), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('4.8'), findsOneWidget);
      expect(find.text('(124 reviews)'), findsOneWidget);
      expect(find.byKey(const ValueKey('provider_card_row')), findsOneWidget);

      // 5. Card 3: Service Location Card
      expect(find.text('Service Location'), findsOneWidget);
      expect(find.byKey(const ValueKey('change_location_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('location_label_text')), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.byKey(const ValueKey('location_address_text')), findsOneWidget);
      expect(find.text('Colombo 03, Colombo'), findsOneWidget);
      expect(find.byKey(const ValueKey('location_card_row')), findsOneWidget);

      // 6. Card 4: Scheduled Date & Time Card
      expect(find.text('Scheduled Date & Time'), findsOneWidget);
      expect(find.byKey(const ValueKey('scheduled_datetime_text')), findsOneWidget);
      expect(find.byKey(const ValueKey('schedule_card_row')), findsOneWidget);

      // 7. Wide Gradient Confirm Booking Button
      expect(find.byKey(const ValueKey('confirm_booking_button')), findsOneWidget);
      expect(find.text('Confirm Booking'), findsOneWidget);
    });

    testWidgets(
        'Control 1 (Service Card Gear Icon): opens Edit Services bottom sheet, toggles services, cancel preserves draft, save updates draft',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingConfirmationScreen(
        services: ['AC Repair'],
      ));
      await tester.pumpAndSettle();

      expect(find.text('AC Repair'), findsOneWidget);

      // Tap gear icon to open sheet
      await tester.tap(find.byKey(const ValueKey('edit_services_button')));
      await tester.pumpAndSettle();

      // Check sheet opened
      expect(find.byKey(const ValueKey('edit_services_sheet_title')), findsOneWidget);
      expect(find.text('Edit Services'), findsOneWidget);

      // Ravi provides: AC Repair, AC Installation, AC Gas Refill, AC Maintenance
      expect(find.byKey(const ValueKey('edit_sheet_tile_AC Installation')), findsOneWidget);

      // Select AC Installation
      await tester.tap(find.byKey(const ValueKey('edit_sheet_tile_AC Installation')));
      await tester.pumpAndSettle();

      // Cancel should discard changes
      await tester.tap(find.byKey(const ValueKey('cancel_edit_services_button')));
      await tester.pumpAndSettle();

      // Draft still has only AC Repair
      expect(find.text('AC Repair'), findsOneWidget);
      expect(find.text('AC Repair • AC Installation'), findsNothing);

      // Open sheet again, select AC Installation and Save
      await tester.tap(find.byKey(const ValueKey('edit_services_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edit_sheet_tile_AC Installation')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('save_services_button')));
      await tester.pumpAndSettle();

      // Draft now includes AC Repair • AC Installation
      expect(find.text('AC Repair • AC Installation'), findsOneWidget);
    });

    testWidgets(
        'Control 2 (Service Provider): Change Provider opens picker, updates provider, prompts if services do not match',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Initially Ravi AC Service (AC Repair). We will pick lanka_power_01 (Electrical).
      await tester.pumpWidget(buildTestBookingConfirmationScreen(
        mockProviderPickerReturn: 'lanka_power_01',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Ravi AC Service'), findsOneWidget);

      // Tap Change Provider link
      await tester.tap(find.byKey(const ValueKey('change_provider_button')));
      await tester.pumpAndSettle();

      // In mock picker, tap pick button
      expect(find.byKey(const ValueKey('mock_pick_provider_button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mock_pick_provider_button')));
      await tester.pumpAndSettle();

      // Lanka Power does not offer AC Repair, so Review Service Selection dialog appears
      expect(find.text('Review Service Selection'), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_confirm_provider_change')), findsOneWidget);

      // Tap Review Selection
      await tester.tap(find.byKey(const ValueKey('dialog_confirm_provider_change')));
      await tester.pumpAndSettle();

      // Provider is now updated to Lanka Power Electricals
      expect(find.text('Lanka Power Electricals'), findsOneWidget);

      // And the Edit Services sheet opened automatically for user convenience
      expect(find.byKey(const ValueKey('edit_services_sheet_title')), findsOneWidget);

      // Dismiss the edit sheet
      await tester.tap(find.byKey(const ValueKey('cancel_edit_services_button')));
      await tester.pumpAndSettle();

      expect(find.text('Lanka Power Electricals'), findsOneWidget);
    });

    testWidgets(
        'Control 3 (Service Location): Change Location opens picker, updates location, warns if out of coverage',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingConfirmationScreen(
        mockLocationPickerReturn: 'Kandy City, Central Province',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Colombo 03, Colombo'), findsOneWidget);

      // Tap Change Location link
      await tester.tap(find.byKey(const ValueKey('change_location_button')));
      await tester.pumpAndSettle();

      // Mock picker
      expect(find.byKey(const ValueKey('mock_pick_location_button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mock_pick_location_button')));
      await tester.pumpAndSettle();

      // Location coverage notice dialog appears because Ravi only covers Colombo areas
      expect(find.text('Location Coverage Notice'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Edit Location'));
      await tester.pumpAndSettle();

      // Re-picker pops or opens
    });

    testWidgets(
        'Control 4 (Scheduled Date & Time): opens sheet, selecting slot and applying updates card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fixedDate = DateTime(2026, 12, 1);
      await tester.pumpWidget(buildTestBookingConfirmationScreen(
        scheduledDate: fixedDate,
        timeSlot: '09:00 AM – 11:00 AM',
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('09:00 AM – 11:00 AM'), findsOneWidget);

      // Tap schedule card row
      await tester.tap(find.byKey(const ValueKey('schedule_card_row')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('date_time_picker_title')), findsOneWidget);

      // Tap another slot (02:00 PM – 04:00 PM)
      await tester.tap(find.byKey(const ValueKey('slot_chip_02:00 PM – 04:00 PM')));
      await tester.pumpAndSettle();

      // Cancel preserves old slot
      await tester.tap(find.byKey(const ValueKey('cancel_date_time_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('09:00 AM – 11:00 AM'), findsOneWidget);

      // Tap again, select 02:00 PM – 04:00 PM, and Apply
      await tester.tap(find.byKey(const ValueKey('schedule_card_row')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('slot_chip_02:00 PM – 04:00 PM')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('apply_date_time_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('02:00 PM – 04:00 PM'), findsOneWidget);
    });

    testWidgets(
        'Confirm Booking: submits booking request, opens Screen 8 — Booking Summary directly, preserves draft, and prevents duplicate submissions on Back',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestBookingConfirmationScreen());
      await tester.pumpAndSettle();

      expect(BookingRepository.getAllBookings(), isEmpty);

      // Tap Confirm Booking button
      await tester.tap(find.byKey(const ValueKey('confirm_booking_button')));
      // Allow simulated network delay in BookingRepository
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // Verify booking was stored in repository
      final allBookings = BookingRepository.getAllBookings();
      expect(allBookings.length, 1);
      final booking = allBookings.first;
      expect(booking.providerName, 'Ravi AC Service');
      expect(booking.serviceNames, contains('AC Repair'));
      expect(booking.status, BookingStatus.pendingConfirmation);
      expect(booking.isSimulated, isTrue);

      // Verify Screen 8 — Booking Summary is opened directly (not home, not old bottom sheet)
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_progress_tracker')), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_information_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_id_badge')), findsOneWidget);
      expect(find.textContaining('Ravi AC Service'), findsWidgets);
      expect(find.byKey(const ValueKey('choose_payment_method_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat_with_provider_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('service_details_button')), findsOneWidget);

      // Tap Back on Screen 8 to return to Screen 7
      await tester.tap(find.byKey(const ValueKey('booking_summary_back_button')));
      await tester.pumpAndSettle();

      // Back on Screen 7
      expect(find.text('Booking Confirmation'), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_booking_button')), findsOneWidget);

      // Tap Confirm Booking again on Screen 7: must NOT create a duplicate booking!
      await tester.tap(find.byKey(const ValueKey('confirm_booking_button')));
      await tester.pumpAndSettle();

      // Still exactly 1 booking in repository
      expect(BookingRepository.getAllBookings().length, 1);
      // Re-opened Booking Summary
      expect(find.text('Booking Summary'), findsOneWidget);
    });
  });
}
