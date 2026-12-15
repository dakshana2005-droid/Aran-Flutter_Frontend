import 'package:aran/modules/nearfix/bookings/repositories/customer_booking_workflow.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_workflow_screen.dart';
import 'package:aran/modules/nearfix/feedback/screens/booking_review_screens.dart';
import 'package:aran/modules/nearfix/feedback/screens/report_service_concern_screen.dart';
import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/cancellation_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_bottom_nav_bar.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/service_completion_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/online_payment_screen.dart';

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
          path: '/nearfix/bookings/completed',
          builder: (_, state) => ServiceCompletedScreen(
            bookingId: state.uri.queryParameters['id']!,
          ),
        ),
        GoRoute(
          path: '/nearfix/bookings/review',
          builder: (_, state) => RateBookingScreen(
            bookingId: state.uri.queryParameters['id']!,
          ),
        ),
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
          path: '/nearfix/payments/online',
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
            return OnlinePaymentScreen(
              booking: booking,
              bookingId: id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/workflow',
          builder: (context, state) => CustomerBookingWorkflowScreen(
            bookingId: state.uri.queryParameters['id']!,
            stage: state.uri.queryParameters['stage']!,
          ),
        ),
        GoRoute(
          path: '/nearfix/bookings/completion',
          builder: (context, state) => ServiceCompletionScreen(
            bookingId: state.uri.queryParameters['id'],
          ),
        ),
        GoRoute(
          path: '/nearfix/bookings/concern',
          builder: (context, state) {
            final bookingId = state.uri.queryParameters['id']!;
            final details = state.extra as ({String customerId, String providerId});
            return ReportServiceConcernScreen(
              bookingId: bookingId,
              customerId: details.customerId,
              providerId: details.providerId,
            );
          },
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

  testWidgets('Active workflow demos show localized status without method names',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final locale = NearFixCustomerLocale();
    addTearDown(locale.dispose);
    await BookingRepository.resetWorkflowDemoFixtures();
    final demos = BookingRepository.getBookingsForTab('active');
    await tester.pumpWidget(NearFixCustomerLocaleScope(
      locale: locale,
      child: buildTestApp(initialLocation: '/nearfix/bookings?tab=active'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Approved Quoted Amount'), findsNWidgets(3));
    expect(find.text('Unpaid'), findsNWidgets(3));
    expect(find.text('LKR 4,800'), findsNWidgets(3));
    expect(find.text('Work in Progress'), findsOneWidget);
    expect(find.text('Work Finished'), findsNWidgets(2));
    for (final booking in demos) {
      expect(find.byKey(ValueKey('view_summary_button_${booking.id}')), findsOneWidget);
    }
    expect(find.text('Paid Amount'), findsNothing);
    expect(demos.every((booking) => booking.selectedPaymentMethod == null), isTrue);

    final cash = demos.singleWhere((booking) => booking.id.contains('-CASH-'));
    final online = demos.singleWhere((booking) => booking.id.contains('-ONLINE-'));
    BookingRepository.updateBooking(cash.copyWith(selectedPaymentMethod: 'Cash Payment'));
    BookingRepository.updateBooking(online.copyWith(selectedPaymentMethod: 'Online Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Unpaid'), findsNWidgets(3));
    expect(find.textContaining('Cash Payment'), findsNothing);
    expect(find.textContaining('Online Payment'), findsNothing);

    expect(BookingRepository.confirmCustomerCompletion(online.id, ''), isNotNull);
    expect(
      BookingRepository.confirmDemoPayment(
        online.id,
        method: 'Mobile Wallet (Demo)',
        allowBeforeCustomerConfirmation: true,
      )?.hasActualPayment,
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('Paid (Demo)'), findsNothing);
    expect(BookingRepository.getBookingsForTab('completed').single.displayPaymentStatus, 'Paid (Demo)');
    expect(find.textContaining('Mobile Wallet'), findsNothing);

    await BookingRepository.resetWorkflowDemoFixtures();
    await tester.pumpAndSettle();
    expect(find.text('Approved Quoted Amount'), findsNWidgets(3));
    expect(find.text('Unpaid'), findsNWidgets(3));
    expect(find.text('Paid Amount'), findsNothing);
    expect(find.text('Paid (Demo)'), findsNothing);

    locale.value = const Locale('ta');
    tester.view.physicalSize = const Size(412, 2300);
    await tester.pumpAndSettle();
    expect(find.text('அங்கீகரிக்கப்பட்ட விலைமதிப்பீட்டுத் தொகை'), findsNWidgets(3));
    expect(find.text('செலுத்தப்படவில்லை'), findsNWidgets(3));
  });

  testWidgets('Active demo cards scroll above fixed navigation and open their own summaries',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await BookingRepository.resetWorkflowDemoFixtures();
    final demos = BookingRepository.getBookingsForTab('active');
    await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings'));
    await tester.pumpAndSettle();

    final navigation = find.byType(NearFixBottomNavBar);
    final navigationPosition = tester.getTopLeft(navigation);
    final list = find.byKey(const ValueKey('my_bookings_list'));
    final scrollable = find.descendant(of: list, matching: find.byType(Scrollable));
    for (final booking in demos) {
      final summary = find.byKey(ValueKey('view_summary_button_${booking.id}'));
      await tester.scrollUntilVisible(summary, 180, scrollable: scrollable);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(navigation), navigationPosition);
      expect(tester.getBottomRight(summary).dy, lessThanOrEqualTo(navigationPosition.dy));
      expect(tester.takeException(), isNull);

      await tester.tap(summary);
      await tester.pumpAndSettle();
      expect(tester.widget<BookingSummaryScreen>(find.byType(BookingSummaryScreen)).bookingId,
          booking.id);
      GoRouter.of(tester.element(find.byType(BookingSummaryScreen))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Cash workflow demo opens its summary, concern and completion',
      (tester) async {
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await BookingRepository.resetWorkflowDemoFixtures();
    final cash = BookingRepository.getBookingsForTab('active').singleWhere(
      (booking) => booking.id.contains('-CASH-'),
    );

    await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings'));
    await tester.pumpAndSettle();
    expect(find.text('Demo · AC Service'), findsWidgets);
    expect(find.text('Unpaid'), findsWidgets);
    expect(find.textContaining('Cash Payment'), findsNothing);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final cashSummary = find.byKey(ValueKey('view_summary_button_${cash.id}'));
    await tester.scrollUntilVisible(
      cashSummary,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(cashSummary);
    expect(tester.widget<BookingSummaryScreen>(
      find.byType(BookingSummaryScreen),
    ).bookingId, cash.id);
    expect(find.text('Confirm Completion'), findsNothing);
    await tap(find.byKey(const ValueKey('track_booking_button')));
    await tap(find.text('Confirm Completion'));
    await tap(find.text('Report a Concern'));
    expect(tester.widget<ReportServiceConcernScreen>(
      find.byType(ReportServiceConcernScreen),
    ).bookingId, cash.id);
    GoRouter.of(tester.element(find.byType(ReportServiceConcernScreen))).pop();
    await tester.pumpAndSettle();
    await tap(find.byKey(const ValueKey('confirm_completion_button')));
    final apply = find.byKey(const ValueKey('confirm_payment_method_button'));
    expect(tester.widget<ElevatedButton>(apply).onPressed, isNull);
    expect(BookingRepository.getBookingById(cash.id)!.selectedPaymentMethod, isNull);
    await tap(find.byKey(const ValueKey('payment_tile_Cash Payment')));
    await tap(apply);
    expect(find.byType(CashOnDeliveryBillScreen), findsOneWidget);
    final unpaid = BookingRepository.getBookingById(cash.id)!;
    expect(unpaid.isActive, isTrue);
    expect(unpaid.isNotPaid, isTrue);
    expect(find.text('Continue'), findsOneWidget);
    expect(CustomerBookingWorkflow.confirmDemoCashReceipt(cash.id, providerId: cash.providerId), isTrue);
    await tester.pumpAndSettle();
    await tap(find.byKey(const ValueKey('service_completed_button')));
    expect(find.byType(ServiceCompletedScreen), findsOneWidget);
    expect(BookingRepository.getBookingsForTab('active'), hasLength(2));
    final completed = BookingRepository.getBookingsForTab('completed').single;
    expect(completed.id, cash.id);
    expect(completed.hasActualPayment, isTrue);
  });

  testWidgets('Customer completion opens online payment and the paid bill leads to review',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await BookingRepository.resetWorkflowDemoFixtures();
    final online = BookingRepository.getBookingsForTab('active').singleWhere(
      (booking) => booking.id.contains('-ONLINE-'),
    );
    await tester.pumpWidget(buildTestApp(
      initialLocation: '/nearfix/bookings/summary?id=${online.id}',
    ));
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    expect(find.text('Choose Payment Method'), findsNothing);
    await tap(find.byKey(const ValueKey('track_booking_button')));
    await tap(find.text('Confirm Completion'));
    expect(find.text('Cash Payment'), findsNothing);
    await tap(find.byKey(const ValueKey('confirm_completion_button')));
    expect(find.text('Choose Payment Method'), findsOneWidget);
    expect(BookingRepository.getBookingById(online.id)!.isActive, isTrue);
    expect(BookingRepository.getBookingById(online.id)!.hasActualPayment, isFalse);
    await tap(find.byKey(const ValueKey('close_payment_sheet_button')));
    expect(find.text('Choose Payment Method'), findsNothing);
    expect(BookingRepository.getBookingById(online.id)!.selectedPaymentMethod, isNull);

    GoRouter.of(tester.element(find.byType(ServiceCompletionScreen))).pop();
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(CustomerBookingWorkflowScreen))).pop();
    await tester.pumpAndSettle();
    await tap(find.text('Choose Payment Method'));
    await tap(find.byKey(const ValueKey('payment_tile_Online Payment')));
    await tap(find.byKey(const ValueKey('confirm_payment_method_button')));
    expect(find.byType(OnlinePaymentScreen), findsOneWidget);
    await tap(find.text('Pay Now'));
    expect(find.byType(CashOnDeliveryBillScreen), findsOneWidget);
    expect(BookingRepository.getBookingById(online.id)!.displayPaymentStatus, 'Paid (Demo)');
    expect(BookingRepository.getBookingById(online.id)!.status, BookingStatus.completed);
    expect(BookingRepository.getBookingsForTab('active'), hasLength(2));
    await tap(find.byKey(const ValueKey('service_completed_button')));
    expect(find.byType(ServiceCompletedScreen), findsOneWidget);
    await tap(find.text('Rate & Review'));
    expect(find.byType(RateBookingScreen), findsOneWidget);
  });

  test('Demo provider shortcut requires an approved simulated booking', () {
    for (final blocked in [
      testUnfinishedBooking.copyWith(isSimulated: false),
      testUnfinishedBooking.copyWith(isQuoteApproved: false),
      testUnfinishedBooking.copyWith(status: BookingStatus.cancelled),
      testUnfinishedBooking.copyWith(customerId: 'different-customer'),
    ]) {
      BookingRepository.updateBooking(blocked);
      expect(BookingRepository.canSimulateProviderFinishingWork(blocked), isFalse);
      expect(BookingRepository.simulateProviderFinishingWork(blocked.id), isFalse);
      expect(BookingRepository.getBookingById(blocked.id)!.toJson(), blocked.toJson());
    }

    final scheduled = testUnfinishedBooking.copyWith(status: BookingStatus.confirmed);
    BookingRepository.updateBooking(scheduled);
    expect(BookingRepository.simulateProviderFinishingWork(scheduled.id), isTrue);
    final finished = BookingRepository.getBookingById(scheduled.id)!;
    expect(finished.status, BookingStatus.inProgress);
    expect(finished.isWorkFinished, isTrue);
    expect(finished.hasActualPayment, isFalse);
    expect(BookingRepository.simulateProviderFinishingWork(scheduled.id), isFalse);
  });

  group('Booking Bill Layout & Actions', () {
    testWidgets('Service Completion is above the full-width download with no Home action', (tester) async {
      BookingRepository.updateBooking(testCodBooking);
      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings/bill?id=${testCodBooking.id}'));
      await tester.pumpAndSettle();
      final completion = find.byKey(const ValueKey('proceed_to_completion_button'));
      final download = find.byKey(const ValueKey('download_bill_button'));
      expect(tester.getTopLeft(completion).dy, lessThan(tester.getTopLeft(download).dy));
      expect(tester.getSize(completion).width, tester.getSize(download).width);
      expect(find.text('Service Completion'), findsOneWidget);
      expect(find.byKey(const ValueKey('home_button')), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Home'), findsNothing);
    });

    testWidgets('Cash bill unlocks after the provider finishes work',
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
              'Service completion is locked until the quote is approved and work is marked finished.'),
          findsOneWidget);
      final simulate = find.byKey(const ValueKey('simulate_provider_work_finished'));
      expect(simulate, findsNothing);
      expect(BookingRepository.simulateWorkFinished(testUnfinishedBooking.id), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('completion_disabled_explanation')), findsNothing);
      expect(simulate, findsNothing);
      expect(tester.widget<ElevatedButton>(proceedFinder).onPressed, isNotNull);
      expect(tester.getSize(proceedFinder).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(find.descendant(of: proceedFinder, matching: find.byType(Ink))).height, 40);
      final finished = BookingRepository.getBookingById(testUnfinishedBooking.id)!;
      expect(finished.isWorkFinished, isTrue);
      expect(finished.status, BookingStatus.inProgress);
      expect(finished.displayPaymentStatus, 'Unpaid');
      expect(finished.paymentStatus, testUnfinishedBooking.paymentStatus);
      expect(finished.effectiveAmount, testUnfinishedBooking.effectiveAmount);
      await tester.ensureVisible(proceedFinder);
      await tester.tap(proceedFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<ServiceCompletionScreen>(find.byType(ServiceCompletionScreen)).bookingId, finished.id);
      expect(find.byKey(const ValueKey('completion_notes_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_completion_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('report_service_concern')), findsOneWidget);
      expect(BookingRepository.getBookingById(finished.id)!.toJson(), finished.toJson());
    });

    testWidgets('An unknown booking ID never falls back to another bill', (tester) async {
      BookingRepository.updateBooking(testUnfinishedBooking);
      await tester.pumpWidget(buildTestApp(
        initialLocation: '/nearfix/bookings/bill?id=unknown-booking',
      ));
      await tester.pumpAndSettle();
      expect(find.text('Booking unavailable.'), findsOneWidget);
      expect(find.byKey(const ValueKey('simulate_provider_work_finished')), findsNothing);
      expect(find.byKey(const ValueKey('proceed_to_completion_button')), findsNothing);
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
      expect(find.text('Service Completed'), findsOneWidget);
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

      // Tap View Summary (navigates directly to Booking Summary Screen per Request 8)
      await tester.tap(viewSummaryBtn);
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);

      // Back returns to My Bookings
      await tester.tap(find.byKey(const ValueKey('booking_summary_back_button')));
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

      // Shows View Details button
      final viewSummaryBtn = find.byKey(const ValueKey('view_summary_button_NF-10005'));
      expect(viewSummaryBtn, findsOneWidget);
      expect(find.text('View Details'), findsOneWidget);

      // Tap View Details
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

      // Cancel Request button is visible for pending booking
      final cancelBtn = find.byKey(const ValueKey('cancel_button_NF-10005'));
      expect(cancelBtn, findsOneWidget);
      expect(find.text('Cancel Request'), findsOneWidget);

      // Tap Cancel Request
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      // Dialog is displayed
      expect(find.text('Cancel Booking Request?'), findsOneWidget);
      expect(find.text('Are you sure you want to cancel this booking request?'), findsOneWidget);
      expect(find.byKey(const ValueKey('keep_booking_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm_cancellation_button')), findsOneWidget);

      // Tap Keep Request -> dialog dismisses without cancelling
      await tester.tap(find.byKey(const ValueKey('keep_booking_button')));
      await tester.pumpAndSettle();

      expect(find.text('Cancel Booking Request?'), findsNothing);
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
    testWidgets('Demo persistence clears an unconfirmed active paid label and invoice on reload',
        (WidgetTester tester) async {
      BookingRepository.clear();
      BookingRepository.updateBooking(testPaidBooking);

      expect(BookingRepository.getAllBookings().length, equals(1));

      // Simulate a browser refresh (reloading from local storage)
      BookingRepository.forceReload();

      final loaded = BookingRepository.getAllBookings();
      expect(loaded.length, equals(1));
      expect(loaded.first.id, equals('NF-10002'));
      expect(loaded.first.paymentStatus, equals('Unpaid'));
      expect(loaded.first.billReference, isNull);
      expect(loaded.first.hasSavedBill, isFalse);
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
      expect(find.text('LKR 4,800'), findsWidgets);
      expect(find.text('Unpaid'), findsWidgets);
      expect(find.text('Paid (Demo)'), findsNothing);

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

      // Actions: Cancel Request and View Details
      expect(find.byKey(const ValueKey('cancel_button_NF-10005')), findsOneWidget);
      expect(find.byKey(const ValueKey('view_summary_button_NF-10005')), findsOneWidget);
      expect(find.text('Cancel Request'), findsOneWidget);
      expect(find.text('View Details'), findsOneWidget);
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

      final card = find.byKey(const ValueKey('booking_card_NF-88241'));
      expect(find.text('Work in Progress'), findsOneWidget);
      expect(find.text('Approved Quoted Amount'), findsOneWidget);
      expect(find.text('LKR 4,800'), findsOneWidget);
      expect(find.text('Unpaid'), findsOneWidget);
      expect(find.text('Scheduled Date & Time'), findsOneWidget);
      expect(find.text('Service Location'), findsOneWidget);
      expect(find.byKey(const ValueKey('active_info_container_NF-88241')), findsNothing);
      expect(find.text('Track Booking'), findsNothing);
      expect(find.text('Chat with Provider'), findsNothing);
      expect(find.text('Call Provider'), findsNothing);
      expect(find.text('Cancel Booking'), findsNothing);
      expect(find.descendant(of: card, matching: find.byType(ElevatedButton)), findsOneWidget);
      expect(find.byKey(const ValueKey('view_summary_button_NF-88241')), findsOneWidget);
      expect(find.text('View Summary'), findsOneWidget);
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

      expect(find.text('Provider Accepted Your Booking'), findsNothing);
      expect(find.textContaining('On the Way'), findsOneWidget);
      expect(find.text('Your provider is on the way.'), findsNothing);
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
          findsNothing);
    });

    testWidgets(
        'View Summary opens Booking Summary for a paid active booking',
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
        isWorkFinished: true,
        serviceProgress: 'Work Finished',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
        paymentStatus: 'Paid (Demo)',
        demoPaymentConfirmedAt: DateTime(2026, 11, 24),
        hasSavedBill: true,
        billReference: '#INV-88241',
        isSimulated: true,
      );

      BookingRepository.updateBooking(activeBookingWithBill);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      // Tap View Summary (opens Booking Summary directly per Request 8)
      await tester.tap(find.byKey(const ValueKey('view_summary_button_NF-88241')));
      await tester.pumpAndSettle();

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
        'Active booking without payment displays Approved Quoted Amount and Unpaid; View Summary hides the payment section',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Active booking without payment transaction (like NF-88241)
      final unpaidActiveBooking = BookingModel(
        id: 'NF-88241',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair & Service'],
        category: 'AC Repair',
        location: 'No. 42, Galle Road, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime.now(),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.inProgress,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        estimatedTotal: 4800,
        approvedQuoteAmount: 4800,
        isQuoteApproved: true,
        isWorkFinished: false,
        serviceProgress: 'Work in Progress',
        selectedPaymentMethod: null,
        paymentStatus: 'Paid (Demo)',
        hasSavedBill: false,
        billReference: null,
        hasShownResponsePopup: true,
        isSimulated: true,
      );

      BookingRepository.updateBooking(unpaidActiveBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings?tab=active'));
      await tester.pumpAndSettle();

      // Card appears in Active tab
      expect(find.byKey(const ValueKey('booking_card_NF-88241')), findsOneWidget);

      // 1. Paid (Demo) badge MUST NOT be displayed
      expect(find.text('Paid (Demo)'), findsNothing);

      // 2. Approved Quoted Amount label, amount, and supporting text are displayed
      expect(find.text('Approved Quoted Amount'), findsOneWidget);
      expect(find.text('Unpaid'), findsOneWidget);
      expect(find.text('LKR 4,800'), findsWidgets);

      // 3. Tap View Summary
      await tester.ensureVisible(find.byKey(const ValueKey('view_summary_button_NF-88241')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('view_summary_button_NF-88241')));
      await tester.pumpAndSettle();

      // Opens Booking Summary screen
      expect(find.text('Booking Summary'), findsOneWidget);

      expect(find.text('Payment Method'), findsNothing);
      expect(find.byKey(const ValueKey('booking_summary_payment_status')),
          findsNothing);

      // 6. Payment method button is enabled (orange gradient button, not locked container)
      expect(find.text('Payment Locked (Work Not Finished)'), findsNothing);
      expect(find.byKey(const ValueKey('choose_payment_method_button')), findsOneWidget);

      // 7. Choose Online Payment and verify navigation to Online Payment Screen
      await tester.ensureVisible(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);
      expect(find.text('Apply Payment Method'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('payment_tile_Online Payment')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('confirm_payment_method_button')));
      await tester.pumpAndSettle();

      // Navigates directly to Online Payment screen
      expect(find.text('Online Payment'), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_payment_banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('payment_blocked_banner')), findsNothing);
      expect(find.byKey(const ValueKey('pay_now_button')), findsOneWidget);
      expect(find.text('Pay Now'), findsOneWidget);

      // Tap Back on Online Payment screen -> Returns to Booking Summary with Online Payment
      await tester.tap(find.byKey(const ValueKey('online_payment_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Online Payment'), findsNothing);
      expect(find.text('Unpaid'), findsNothing);

      // 8. Reopen sheet, choose Cash Payment and verify navigation to Cash Payment / Bill Screen
      await tester.ensureVisible(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('payment_tile_Cash Payment')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('confirm_payment_method_button')));
      await tester.pumpAndSettle();

      // Navigates directly to Booking Bill screen in preview state
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('Payment Method: Cash Payment'), findsOneWidget);
      expect(find.text('Unpaid'), findsWidgets);
      expect(find.text('Payment Preview — Work in progress'), findsOneWidget);

      // Tap Back on Bill screen -> Returns to Booking Summary with Cash Payment
      await tester.tap(find.byKey(const ValueKey('bill_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Cash Payment'), findsNothing);
      expect(find.text('Unpaid'), findsNothing);

      // 9. Back returns to Active tab preserving Approved Quoted Amount and Unpaid
      await tester.tap(find.byKey(const ValueKey('booking_summary_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('Approved Quoted Amount'), findsOneWidget);
      expect(find.text('Unpaid'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsNothing);
    });

    testWidgets(
        'Complete Online Payment Flow: Summary -> Choose Online -> Apply -> Pay Now -> Bill -> Service Completion -> Completed shows Paid (Demo)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Eligible booking where work is finished and quote approved
      final eligibleBooking = BookingModel(
        id: 'NF-88241',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair & Service'],
        category: 'AC Repair',
        location: 'No. 42, Galle Road, Colombo 03',
        locationLabel: 'Home',
        scheduledDate: DateTime.now(),
        timeSlot: '10:00 AM – 12:00 PM',
        status: BookingStatus.inProgress,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        estimatedTotal: 4800,
        approvedQuoteAmount: 4800,
        serviceCharge: 3000,
        transportFee: 800,
        approvedBillItems: const {'Labour': 3000, 'Replacement part': 1000, 'Transport Fee': 800},
        isQuoteApproved: true,
        isWorkFinished: true,
        selectedPaymentMethod: null,
        paymentStatus: 'Not Paid',
        hasSavedBill: false,
        billReference: null,
        hasShownResponsePopup: true,
        isSimulated: true,
      );

      DemoEarningsStore.reset();
      BookingRepository.updateBooking(eligibleBooking);

      await tester.pumpWidget(buildTestApp(initialLocation: '/nearfix/bookings/summary?id=NF-88241'));
      await tester.pumpAndSettle();

      // 1. Booking Summary
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Unpaid'), findsNothing);
      expect(find.text('Approved Quote'), findsOneWidget);
      expect(find.byKey(const ValueKey('choose_payment_method_button')), findsOneWidget);

      // 2. Open Choose Payment Method sheet
      await tester.ensureVisible(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('choose_payment_method_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('payment_method_sheet')), findsOneWidget);
      expect(find.text('Apply Payment Method'), findsOneWidget);

      // 3. Select Online Payment
      await tester.tap(find.byKey(const ValueKey('payment_tile_Online Payment')));
      await tester.pumpAndSettle();

      // 4. Click Apply Payment Method -> Immediately opens Online Payment screen
      await tester.tap(find.byKey(const ValueKey('confirm_payment_method_button')));
      await tester.pumpAndSettle();

      expect(find.text('Online Payment'), findsOneWidget);
      expect(BookingRepository.getBookingById(eligibleBooking.id)!.hasActualPayment, isFalse);
      expect(find.byKey(const ValueKey('demo_payment_banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('online_payment_amount_card')), findsOneWidget);
      expect(find.text('LKR 4,800'), findsWidgets);
      expect(find.byKey(const ValueKey('pay_now_button')), findsOneWidget);

      final simulate = find.byKey(const ValueKey('simulate_provider_work_finished'));
      expect(simulate, findsNothing);
      final ready = BookingRepository.getBookingById(eligibleBooking.id)!;
      expect(ready.isWorkFinished, isTrue);
      expect(ready.status, BookingStatus.inProgress);
      expect(ready.hasActualPayment, isFalse);
      expect(ready.canConfirmCustomerCompletion, isFalse);

      // 5. Click Pay Now
      await tester.tap(find.byKey(const ValueKey('pay_now_button')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // 6. Immediately navigates to Booking Bill screen
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsWidgets);
      expect(find.text('Payment Successful (Demo)'), findsOneWidget);
      expect(find.text('Payment Method: Online Payment'), findsOneWidget);
      expect(find.text('Replacement part'), findsOneWidget);
      expect(DemoEarningsStore.findById(eligibleBooking.id), isNull);
      expect(BookingRepository.getBookingById(eligibleBooking.id)!.status,
          BookingStatus.inProgress);
      expect(BookingRepository.getBookingById(eligibleBooking.id)!.hasActualPayment,
          isTrue);
      BookingRepository.forceReload();
      expect(BookingRepository.getBookingById(eligibleBooking.id)!.hasActualPayment,
          isTrue);
      expect(find.byKey(const ValueKey('download_bill_button')), findsOneWidget);

      final proceed = find.byKey(const ValueKey('proceed_to_completion_button'));
      await tester.ensureVisible(proceed);
      await tester.tap(proceed);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('completion_payment_success')), findsOneWidget);
      expect(find.text('LKR 4,800'), findsWidgets);
      await tester.enterText(find.byKey(const ValueKey('completion_notes_field')),
          'சேவை completed');
      await tester.tap(find.byKey(const ValueKey('confirm_completion_button')));
      await tester.pumpAndSettle();

      final completed = BookingRepository.getBookingById(eligibleBooking.id)!;
      expect(completed.status, BookingStatus.completed);
      expect(completed.customerCompletionNotes, 'சேவை completed');
      expect(completed.hasActualPayment, isTrue);
      final earnings = DemoEarningsStore.findById(completed.id)!;
      expect(earnings.totalCommissionAssessed, 300);
      expect(earnings.commissionCollected, 0);
      expect(BookingRepository.confirmCustomerCompletion(completed.id, ''), isNull);
      expect(BookingRepository.confirmDemoPayment(completed.id, method: 'Online Payment'), isNull);
      expect(find.text('Service Completed!'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('Paid (Demo)'), findsWidgets);
      expect(find.text('Paid Amount'), findsWidgets);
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
