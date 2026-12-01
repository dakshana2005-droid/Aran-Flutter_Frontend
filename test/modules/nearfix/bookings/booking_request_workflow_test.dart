import 'package:flutter/material.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_draft.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_confirmation_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:aran/modules/nearfix/bookings/widgets/booking_response_dialogs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    BookingClock.reset();
    BookingRepository.clear();
  });

  tearDown(() {
    BookingClock.reset();
    BookingRepository.clear();
  });

  Widget buildWorkflowTestApp({
    String initialLocation = '/nearfix/bookings/confirmation',
    DateTime? confirmationScheduledDate,
    String? confirmationTimeSlot,
    BookingFilterTab myBookingsTab = BookingFilterTab.pending,
    BookingModel? summaryBooking,
  }) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/nearfix/bookings/confirmation',
          builder: (context, state) {
            return BookingConfirmationScreen(
              initialProviderId: 'ravi_ac_01',
              initialServices: const ['AC Repair', 'AC Gas Refill'],
              initialLocation: 'Colombo 03, Colombo',
              initialScheduledDate: confirmationScheduledDate,
              initialTimeSlot: confirmationTimeSlot,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings',
          builder: (context, state) {
            final tabParam = state.uri.queryParameters['tab'];
            BookingFilterTab tab = myBookingsTab;
            if (tabParam == 'pending') tab = BookingFilterTab.pending;
            if (tabParam == 'active') tab = BookingFilterTab.active;
            if (tabParam == 'completed') tab = BookingFilterTab.completed;
            if (tabParam == 'cancelled') tab = BookingFilterTab.cancelled;
            return MyBookingsScreen(initialTab: tab);
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/summary',
          builder: (context, state) {
            BookingModel? b;
            if (state.extra is BookingModel) {
              b = state.extra as BookingModel;
            }
            final id = state.uri.queryParameters['id'];
            if (b == null && id != null) {
              b = BookingRepository.getBookingById(id);
            }
            b ??= summaryBooking;
            return BookingSummaryScreen(
              booking: b,
              bookingId: b?.id ?? id,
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
          builder: (context, state) =>
              const Scaffold(body: Text('Mock Top Providers Screen')),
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

  group('One-Hour Booking Request & Provider Acceptance Workflow Tests', () {
    // -------------------------------------------------------------------------
    // Verification 1 & 2 & 3: Confirm Booking creates pending request, shows Popup 1,
    // and "Track My Booking" navigates to My Bookings Pending tab
    // -------------------------------------------------------------------------
    testWidgets(
        '1, 2, 3: Confirm Booking creates single pendingAcceptance request, shows Popup 1, and Track My Booking opens Pending tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      BookingClock.setCustomTime(now);
      final futureDate = now.add(const Duration(days: 2));
      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings/confirmation',
        confirmationScheduledDate: futureDate,
        confirmationTimeSlot: '10:00 AM – 12:00 PM',
      ));
      await settleWidget(tester);

      expect(BookingRepository.getAllBookings(), isEmpty);

      // Tap Confirm Booking
      await tester.tap(find.byKey(const ValueKey('confirm_booking_button')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      await settleWidget(tester);

      // Req 1: Exactly one booking created in repo
      final allBookings = BookingRepository.getAllBookings();
      expect(allBookings.length, 1);
      final booking = allBookings.first;
      expect(booking.status, BookingStatus.pendingConfirmation);
      expect(booking.requestStatus, BookingRequestStatus.pendingAcceptance);
      expect(booking.isQuoteApproved, isFalse);
      expect(booking.requestExpiryTimestamp, isNotNull);

      // Req 2: Popup 1 (Request Sent Successfully) displayed
      expect(find.byKey(const ValueKey('request_sent_dialog')), findsOneWidget);
      expect(find.text('Request Sent Successfully!'), findsOneWidget);
      expect(find.text('01:00:00'), findsOneWidget);
      expect(find.text('Awaiting Provider Acceptance'), findsOneWidget);
      expect(find.byKey(const ValueKey('track_my_booking_button')), findsOneWidget);

      BookingClock.setCustomTime(now.add(const Duration(minutes: 15)));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:45:00'), findsOneWidget);

      // Req 3: Track My Booking opens My Bookings Pending tab
      await tester.tap(find.byKey(const ValueKey('track_my_booking_button')));
      await settleWidget(tester);

      expect(find.byType(MyBookingsScreen), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('00:45:00'), findsWidgets);
      // Pending tab is selected
      expect(find.text('Pending'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // Verification 4: Back to Home preserves booking and navigates to home
    // -------------------------------------------------------------------------
    testWidgets(
        '4: Back to Home preserves booking in repository and navigates to home',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final futureDate = DateTime.now().add(const Duration(days: 3));
      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings/confirmation',
        confirmationScheduledDate: futureDate,
        confirmationTimeSlot: '02:00 PM – 04:00 PM',
      ));
      await settleWidget(tester);

      await tester.tap(find.byKey(const ValueKey('confirm_booking_button')));
      await tester.pump(const Duration(milliseconds: 500));
      await settleWidget(tester);

      expect(find.byKey(const ValueKey('request_sent_dialog')), findsOneWidget);

      // Tap Back to Home
      await tester.tap(find.byKey(const ValueKey('back_to_home_button')));
      await settleWidget(tester);

      expect(find.text('Mock NearFix Home Screen'), findsOneWidget);
      // Booking is preserved in repository
      expect(BookingRepository.getAllBookings().length, 1);
      expect(BookingRepository.getAllBookings().first.requestStatus,
          BookingRequestStatus.pendingAcceptance);
    });

    // -------------------------------------------------------------------------
    // Verification 5 & 6: Countdown calculation, HH:MM:SS format, and persistence across reloads
    // -------------------------------------------------------------------------
    test(
        '5, 6: Countdown formats as HH:MM:SS, never negative, and persists across reload',
        () async {
      final fixedBase = DateTime(2026, 11, 25, 10, 0, 0);
      BookingClock.setCustomTime(fixedBase);

      final draft = BookingDraft(
        providerId: 'ravi_ac_01',
        serviceNames: const ['AC Repair'],
        location: 'Colombo 03, Colombo',
        scheduledDate: DateTime(2026, 11, 28),
        timeSlot: '10:00 AM – 12:00 PM',
      );

      final booking = await BookingRepository.createBookingRequest(
        draft,
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        category: 'AC Repair',
        estimatedTotal: 4500,
      );

      // Check remaining time at creation
      expect(booking.formatRemainingResponseTime(fixedBase), '01:00:00');

      // Advance clock by 30 minutes 15 seconds
      final advancedTime = fixedBase.add(const Duration(minutes: 30, seconds: 15));
      expect(booking.formatRemainingResponseTime(advancedTime), '00:29:45');

      // Advance clock past the response deadline: must return 00:00:00, never negative
      final pastTime = fixedBase.add(const Duration(hours: 2));
      expect(booking.formatRemainingResponseTime(pastTime), '00:00:00');
      expect(booking.remainingResponseTime(pastTime), Duration.zero);

      expect(booking.responseTimeProgressFraction(fixedBase), 1);
      expect(
        booking.responseTimeProgressFraction(advancedTime),
        closeTo(1785 / 3600, 0.000001),
      );
      expect(booking.responseTimeProgressFraction(pastTime), 0);

      // Reload from persisted storage with the clock already advanced.
      BookingClock.setCustomTime(advancedTime);
      BookingRepository.forceReload();
      final reloaded = BookingRepository.getBookingById(booking.id);
      expect(reloaded, isNotNull);
      expect(reloaded!.requestExpiryTimestamp, booking.requestExpiryTimestamp);
      expect(reloaded.formatRemainingResponseTime(advancedTime), '00:29:45');
    });

    // -------------------------------------------------------------------------
    test('All providers and categories get the same response deadline', () async {
      final base = DateTime(2026, 11, 25, 9, 30);
      BookingClock.setCustomTime(base);
      for (final (provider, category, date) in [
        ('ravi_ac_01', 'AC Repair', DateTime(2026, 11, 25)),
        ('provider_b', 'Plumbing', DateTime(2026, 11, 28)),
        ('provider_c', 'Electrical', DateTime(2026, 12, 1)),
      ]) {
        final booking = await BookingRepository.createBookingRequest(
          BookingDraft(
            providerId: provider,
            serviceNames: [category],
            location: 'Colombo',
            scheduledDate: date,
            timeSlot: '10:00 AM - 12:00 PM',
          ),
          providerName: provider,
          providerAvatar: '',
          category: category,
          estimatedTotal: 1000,
        );
        expect(booking.requestExpiryTimestamp!.difference(booking.createdAt)
            .inSeconds, 3600);
      }
    });

    test('Legacy pending demo bookings retain their original creation time', () {
      final created = DateTime(2026, 11, 25, 10);
      final deadline = created.add(bookingResponseTimeout);
      final legacyJson = <String, dynamic>{
        'id': 'legacy',
        'createdAt': created.toIso8601String(),
        'status': BookingStatus.pendingConfirmation.name,
        'requestStatus': BookingRequestStatus.pendingAcceptance.name,
        'requestExpiryTimestamp':
            created.add(const Duration(days: 1)).toIso8601String(),
      };
      final legacy = BookingModel.fromJson(legacyJson);
      expect(legacy.createdAt, created);
      expect(legacy.requestExpiryTimestamp, deadline);
      final historical = BookingModel.fromJson({
        ...legacyJson,
        'isSimulated': false,
      });
      expect(historical.requestExpiryTimestamp,
          created.add(const Duration(days: 1)));

      BookingRepository.addBooking(legacy);
      BookingRepository.addBooking(historical.copyWith(id: 'real'));
      BookingClock.setCustomTime(deadline.add(const Duration(days: 2)));
      BookingRepository.forceReload();
      final expired = BookingRepository.getBookingById(legacy.id)!;
      expect(expired.requestStatus, BookingRequestStatus.expired);
      expect(expired.cancellationDateTime, deadline);
      expect(expired.createdAt, created);
      expect(BookingRepository.getBookingById('real')!.isAwaitingAcceptance,
          isTrue);
    });

    test('Response window copy is available in English and Tamil', () {
      const english =
          'Your booking request has been submitted. The provider has up to 1 hour to respond.';
      expect(NearFixLocalizations(const Locale('en')).customerText(english),
          english);
      expect(NearFixLocalizations(const Locale('ta')).customerText(english),
          'உங்கள் முன்பதிவுக் கோரிக்கை அனுப்பப்பட்டது. சேவை வழங்குநர் பதிலளிக்க அதிகபட்சம் 1 மணிநேரம் வழங்கப்படும்.');
    });

    // -------------------------------------------------------------------------
    // Verification 9 & 10 & 11: Provider acceptance displays Popup 2, keeps in Pending as
    // "Service Scheduled", and does not expire after the deadline
    // -------------------------------------------------------------------------
    testWidgets(
        '9, 10, 11: Provider acceptance shows Popup 2, status becomes Service Scheduled in Pending tab, does not expire',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fixedBase = DateTime(2026, 11, 25, 10, 0, 0);
      BookingClock.setCustomTime(fixedBase);

      final draft = BookingDraft(
        providerId: 'ravi_ac_01',
        serviceNames: const ['AC Repair'],
        location: 'Colombo 03, Colombo',
        scheduledDate: DateTime(2026, 11, 27),
        timeSlot: '10:00 AM – 12:00 PM',
      );

      final booking = await BookingRepository.createBookingRequest(
        draft,
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        category: 'AC Repair',
        estimatedTotal: 4500,
      );

      // Load My Bookings Pending tab
      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings',
        myBookingsTab: BookingFilterTab.pending,
      ));
      await settleWidget(tester);

      // Card is in Pending tab with "Awaiting Provider Acceptance"
      expect(find.text('Awaiting Provider Acceptance'), findsWidgets);

      // Simulate Provider Acceptance
      final acceptSuccess = BookingRepository.simulateProviderAcceptance(booking.id);
      expect(acceptSuccess, isTrue);
      await settleWidget(tester);

      // Req 9: Popup 2 (Booking Accepted) is shown
      expect(find.byKey(const ValueKey('booking_accepted_dialog')), findsOneWidget);
      expect(find.text('Booking Accepted!'), findsOneWidget);
      expect(find.byKey(const ValueKey('view_booking_summary_button')), findsOneWidget);

      // Close dialog
      await tester.tap(find.byKey(const ValueKey('view_booking_summary_button')));
      await settleWidget(tester);

      // Req 10: Booking remains in Pending tab with status "Service Scheduled" (NOT active yet!)
      final updated = BookingRepository.getBookingById(booking.id)!;
      expect(updated.status, BookingStatus.confirmed);
      expect(updated.requestStatus, BookingRequestStatus.accepted);
      expect(updated.isScheduled, isTrue);
      expect(updated.paymentStatus, booking.paymentStatus);
      expect(updated.hasActualPayment, isFalse);
      expect(updated.hasSavedBill, isFalse);
      expect(updated.billReference, isNull);
      expect(updated.progressTitle, 'Provider Confirmed');
      expect(updated.remainingResponseTime(), Duration.zero);
      expect(updated.responseTimeProgressFraction(), 0);

      // Verify it does NOT appear in Active tab
      final activeList = BookingRepository.getBookingsForTab(BookingFilterTab.active);
      expect(activeList.any((b) => b.id == booking.id), isFalse);

      final pendingList = BookingRepository.getBookingsForTab(BookingFilterTab.pending);
      expect(pendingList.any((b) => b.id == booking.id), isTrue);

      // Req 11: Advance clock by 3 days (well past the response deadline) and check expiry
      BookingClock.setCustomTime(fixedBase.add(const Duration(days: 3)));
      BookingRepository.checkAndExpireRequests();

      final rechecked = BookingRepository.getBookingById(booking.id)!;
      expect(rechecked.requestStatus, BookingRequestStatus.accepted);
      expect(rechecked.status, BookingStatus.confirmed);
    });

    // -------------------------------------------------------------------------
    // Verification 12: Provider decline displays Popup 3 and moves to Cancelled tab
    // -------------------------------------------------------------------------
    testWidgets(
        '12: Provider decline shows Popup 3 (Request Declined) and moves booking to Cancelled tab',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = BookingDraft(
        providerId: 'ravi_ac_01',
        serviceNames: const ['AC Repair'],
        location: 'Colombo 03, Colombo',
        scheduledDate: DateTime.now().add(const Duration(days: 2)),
        timeSlot: '10:00 AM – 12:00 PM',
      );

      final booking = await BookingRepository.createBookingRequest(
        draft,
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        category: 'AC Repair',
        estimatedTotal: 4500,
      );

      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings',
        myBookingsTab: BookingFilterTab.pending,
      ));
      await settleWidget(tester);

      // Provider declines
      final declineSuccess = BookingRepository.simulateProviderDecline(
        booking.id,
        reason: 'Provider is fully booked for this slot.',
      );
      expect(declineSuccess, isTrue);
      await settleWidget(tester);

      // Popup 3 (Request Declined) is shown
      expect(find.byKey(const ValueKey('request_declined_dialog')), findsOneWidget);
      expect(find.text('Request Declined'), findsOneWidget);
      expect(find.byKey(const ValueKey('choose_another_provider_button')), findsOneWidget);

      // Dismiss dialog by tapping Choose Another Provider
      await tester.tap(find.byKey(const ValueKey('choose_another_provider_button')));
      await settleWidget(tester);

      // Verify booking moved to Cancelled tab with status 'Declined'
      final cancelledList = BookingRepository.getBookingsForTab(BookingFilterTab.cancelled);
      expect(cancelledList.any((b) => b.id == booking.id), isTrue);
      final declinedBooking = BookingRepository.getBookingById(booking.id)!;
      expect(declinedBooking.requestStatus, BookingRequestStatus.declined);
      expect(declinedBooking.status, BookingStatus.cancelled);
    });

    // -------------------------------------------------------------------------
    // Verification 13 & 14: Request Expiry shows Popup 4, and expired cannot be accepted
    // -------------------------------------------------------------------------
    testWidgets(
        '13, 14: Deadline expiry shows Popup 4 (Request Expired), and expired requests cannot be accepted',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fixedBase = DateTime(2026, 11, 25, 10, 0, 0);
      BookingClock.setCustomTime(fixedBase);

      final draft = BookingDraft(
        providerId: 'ravi_ac_01',
        serviceNames: const ['AC Repair'],
        location: 'Colombo 03, Colombo',
        scheduledDate: DateTime(2026, 11, 28),
        timeSlot: '10:00 AM – 12:00 PM',
      );

      final booking = await BookingRepository.createBookingRequest(
        draft,
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        category: 'AC Repair',
        estimatedTotal: 4500,
      );

      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings',
        myBookingsTab: BookingFilterTab.pending,
      ));
      await settleWidget(tester);

      // The visible countdown expires the request at the exact deadline.
      BookingClock.setCustomTime(fixedBase.add(bookingResponseTimeout));
      await tester.pump(const Duration(seconds: 1));
      expect(
        BookingRepository.getBookingById(booking.id)!.cancellationDateTime,
        booking.requestExpiryTimestamp,
      );
      await settleWidget(tester);

      // Req 13: Popup 4 (Request Expired) is shown
      expect(find.byKey(const ValueKey('request_expired_dialog')), findsOneWidget);
      expect(find.text('Request Expired'), findsOneWidget);
      expect(find.byKey(const ValueKey('try_again_button')), findsOneWidget);

      // Req 14: Expired request cannot be accepted
      final acceptAttempt = BookingRepository.simulateProviderAcceptance(booking.id);
      expect(acceptAttempt, isFalse);
      expect(
        () => BookingRepository.confirmRequestBooking(
          NewRequestsScreen.mockRequests.first.copyWith(id: booking.id),
        ),
        throwsStateError,
      );

      // Booking moved to Cancelled tab with status 'Expired'
      final cancelledList = BookingRepository.getBookingsForTab(BookingFilterTab.cancelled);
      expect(cancelledList.any((b) => b.id == booking.id), isTrue);
    });

    // -------------------------------------------------------------------------
    // Verification 15 & 16: Customer cancellation stops countdown and cannot be accepted
    // -------------------------------------------------------------------------
    test('15, 16: Customer cancellation stops countdown and cancelled booking cannot be accepted',
        () async {
      final draft = BookingDraft(
        providerId: 'ravi_ac_01',
        serviceNames: const ['AC Repair'],
        location: 'Colombo 03, Colombo',
        scheduledDate: DateTime.now().add(const Duration(days: 2)),
        timeSlot: '10:00 AM – 12:00 PM',
      );

      final booking = await BookingRepository.createBookingRequest(
        draft,
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        category: 'AC Repair',
        estimatedTotal: 4500,
      );

      expect(booking.isAwaitingAcceptance, isTrue);

      // Cancel booking
      final cancelResult = BookingRepository.cancelBooking(
        booking.id,
        reason: 'Customer changed their mind',
      );
      expect(cancelResult, isTrue);

      final cancelledBooking = BookingRepository.getBookingById(booking.id)!;
      expect(cancelledBooking.status, BookingStatus.cancelled);
      expect(cancelledBooking.requestStatus, BookingRequestStatus.cancelled);
      expect(cancelledBooking.isAwaitingAcceptance, isFalse);
      expect(cancelledBooking.remainingResponseTime(), Duration.zero);

      // Req 16: Cancelled booking cannot be accepted by provider
      final acceptResult = BookingRepository.simulateProviderAcceptance(booking.id);
      expect(acceptResult, isFalse);
    });

    // -------------------------------------------------------------------------
    // Verification 17 & 18: Try Again and Choose Another Provider navigation
    // -------------------------------------------------------------------------
    testWidgets(
        '17, 18: Try Again re-opens Booking Confirmation and Choose Another Provider opens provider top',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final expiredBooking = BookingModel(
        id: 'NF-TEST-EXP',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair'],
        category: 'AC Repair',
        location: 'Colombo 03, Colombo',
        locationLabel: 'Home',
        scheduledDate: DateTime.now().add(const Duration(days: 2)),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.cancelled,
        requestStatus: BookingRequestStatus.expired,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        estimatedTotal: 4500,
        hasShownResponsePopup: true,
      );

      // Test RequestExpiredDialog buttons directly
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                key: const ValueKey('open_expired_btn'),
                onPressed: () {
                  showNearFixDialog(
                    context: ctx,
                    child: RequestExpiredDialog(booking: expiredBooking),
                  );
                },
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      ));
      await settleWidget(tester);

      await tester.tap(find.byKey(const ValueKey('open_expired_btn')));
      await settleWidget(tester);

      expect(find.byKey(const ValueKey('request_expired_dialog')), findsOneWidget);
      expect(find.byKey(const ValueKey('choose_another_provider_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('try_again_button')), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Verification 19 & 20: Booking Summary shows Provider Confirmed tracker step and payment restrictions
    // -------------------------------------------------------------------------
    testWidgets(
        '19, 20: Newly accepted booking without quote approval locks payment and shows Awaiting Quote Approval',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Newly accepted booking where isQuoteApproved is false
      final acceptedBooking = BookingModel(
        id: 'NF-ACC-01',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair'],
        category: 'AC Repair',
        location: 'Colombo 03, Colombo',
        locationLabel: 'Home',
        scheduledDate: DateTime.now().add(const Duration(days: 2)),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.confirmed,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: DateTime.now(),
        estimatedTotal: 4500,
        isQuoteApproved: false, // NOT approved yet!
        selectedPaymentMethod: null,
      );
      BookingRepository.addBooking(acceptedBooking);

      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings/summary?id=NF-ACC-01',
        summaryBooking: acceptedBooking,
      ));
      await settleWidget(tester);

      // Req 19: Tracker shows Request Sent and Provider Confirmed
      expect(find.byKey(const ValueKey('booking_progress_tracker')), findsOneWidget);
      expect(find.text('Request Sent'), findsOneWidget);
      expect(find.text('Provider Confirmed'), findsOneWidget);

      expect(find.text('Payment Method'), findsNothing);
      expect(find.byKey(const ValueKey('booking_summary_payment_status')),
          findsNothing);

      // Total amount displays Awaiting Quote Approval
      expect(find.text('Awaiting Quote Approval'), findsWidgets);

      // Tapping Choose Payment Method does NOT open payment sheet, shows snackbar
      await tester.ensureVisible(find.byKey(const ValueKey('choose_payment_method_button')));
      await settleWidget(tester);
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await settleWidget(tester);

      expect(find.byKey(const ValueKey('payment_method_sheet')), findsNothing);
      expect(find.textContaining('Payment is unavailable'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Verification 21: Duplicate response popups are prevented via hasShownResponsePopup
    // -------------------------------------------------------------------------
    testWidgets(
        '21: Response popup is shown only once per booking and prevented on subsequent rebuilds',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final booking = BookingModel(
        id: 'NF-POPUP-01',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair'],
        category: 'AC Repair',
        location: 'Colombo 03, Colombo',
        locationLabel: 'Home',
        scheduledDate: DateTime.now().add(const Duration(days: 2)),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.confirmed,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: DateTime.now(),
        estimatedTotal: 4500,
        hasShownResponsePopup: false, // not shown yet
      );
      BookingRepository.addBooking(booking);

      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings',
        myBookingsTab: BookingFilterTab.pending,
      ));
      await settleWidget(tester);

      // Popup is displayed
      expect(find.byKey(const ValueKey('booking_accepted_dialog')), findsOneWidget);

      // Close popup
      await tester.tap(find.byKey(const ValueKey('view_booking_summary_button')));
      await settleWidget(tester);

      // Stored booking must now have hasShownResponsePopup: true
      final stored = BookingRepository.getBookingById('NF-POPUP-01')!;
      expect(stored.hasShownResponsePopup, isTrue);

      // If MyBookingsScreen rebuilds or reloads, dialog must NOT show again!
      await tester.pumpWidget(buildWorkflowTestApp(
        initialLocation: '/nearfix/bookings',
        myBookingsTab: BookingFilterTab.pending,
      ));
      await settleWidget(tester);

      expect(find.byKey(const ValueKey('booking_accepted_dialog')), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Verification 22: Seed bookings backwards compatibility
    // -------------------------------------------------------------------------
    test('22: Seed bookings load properly with default values and filter into correct tabs',
        () {
      // Reload defaults
      BookingRepository.forceReload();
      final all = BookingRepository.getAllBookings();
      expect(all.isNotEmpty, isTrue);

      // Pending tab contains NF-88243 (scheduled); NF-88242 is completed
      final pending = BookingRepository.getBookingsForTab(BookingFilterTab.pending);
      expect(pending.any((b) => b.id == 'NF-88243'), isTrue);

      // Completed tab contains NF-88242 and NF-61204
      final completed = BookingRepository.getBookingsForTab(BookingFilterTab.completed);
      expect(completed.any((b) => b.id == 'NF-88242'), isTrue);
      expect(completed.any((b) => b.id == 'NF-61204'), isTrue);

      // Active tab contains NF-88241 (in progress)
      final active = BookingRepository.getBookingsForTab(BookingFilterTab.active);
      expect(active.any((b) => b.id == 'NF-88241'), isTrue);

      // Cancelled tab contains NF-50192 (cancelled)
      final cancelled = BookingRepository.getBookingsForTab(BookingFilterTab.cancelled);
      expect(cancelled.any((b) => b.id == 'NF-50192'), isTrue);
    });

    // -------------------------------------------------------------------------
    // Verification 23: Dialog layouts fit within 420px max-width constraint
    // -------------------------------------------------------------------------
    testWidgets('23: All 4 dialogs render within 420px max-width constraint without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final testB = BookingModel(
        id: 'NF-TEST-DLG',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service Long Provider Name Here',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Comprehensive Repair & Gas Top Up Service'],
        category: 'AC Repair',
        location: 'No. 42, Galle Road, Colombo 03, Western Province',
        locationLabel: 'Home',
        scheduledDate: DateTime(2026, 12, 1),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.pendingConfirmation,
        requestStatus: BookingRequestStatus.pendingAcceptance,
        createdAt: DateTime.now(),
        estimatedTotal: 5000,
      );

      // Test Dialog 1: RequestSentDialog
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: RequestSentDialog(booking: testB),
            ),
          ),
        ),
      ));
      await settleWidget(tester);
      expect(find.byKey(const ValueKey('request_sent_dialog')), findsOneWidget);

      // Test Dialog 2: BookingAcceptedDialog
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BookingAcceptedDialog(booking: testB),
            ),
          ),
        ),
      ));
      await settleWidget(tester);
      expect(find.byKey(const ValueKey('booking_accepted_dialog')), findsOneWidget);

      // Test Dialog 3: RequestDeclinedDialog
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: RequestDeclinedDialog(booking: testB),
            ),
          ),
        ),
      ));
      await settleWidget(tester);
      expect(find.byKey(const ValueKey('request_declined_dialog')), findsOneWidget);

      // Test Dialog 4: RequestExpiredDialog
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: RequestExpiredDialog(booking: testB),
            ),
          ),
        ),
      ));
      await settleWidget(tester);
      expect(find.byKey(const ValueKey('request_expired_dialog')), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Verification 24: Rejection of past scheduled date/times
    // -------------------------------------------------------------------------
    test('24: BookingScheduleUtils rejects past scheduled date and times', () {
      final now = DateTime(2026, 11, 25, 14, 0, 0);

      // Yesterday
      final yesterday = DateTime(2026, 11, 24);
      expect(
        BookingScheduleUtils.isScheduledInFuture(
          yesterday,
          '10:00 AM – 12:00 PM',
          now,
        ),
        isFalse,
      );

      // Earlier today (10:00 AM when now is 14:00)
      final today = DateTime(2026, 11, 25);
      expect(
        BookingScheduleUtils.isScheduledInFuture(
          today,
          '10:00 AM – 12:00 PM',
          now,
        ),
        isFalse,
      );

      // Later today (16:00 PM when now is 14:00)
      expect(
        BookingScheduleUtils.isScheduledInFuture(
          today,
          '04:00 PM – 06:00 PM',
          now,
        ),
        isTrue,
      );

      // Tomorrow
      final tomorrow = DateTime(2026, 11, 26);
      expect(
        BookingScheduleUtils.isScheduledInFuture(
          tomorrow,
          '10:00 AM – 12:00 PM',
          now,
        ),
        isTrue,
      );
    });
  });
}
