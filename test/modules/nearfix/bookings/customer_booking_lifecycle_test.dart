import 'package:aran/core/storage/local_booking_storage.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_draft.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/repositories/customer_booking_workflow.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_workflow_screen.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final base = DateTime(2026, 12, 1, 10);
  const providerId = 'ravi_ac_01';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalBookingStorage.initialize();
    await LocalBookingStorage.clear();
    BookingRepository.clear();
    BookingClock.setCustomTime(base);
    BookingRepository.initializeCustomerWorkflowEvents();
    DemoQuoteStore.clear();
  });

  tearDown(() {
    BookingRepository.clear();
    BookingClock.reset();
    DemoQuoteStore.clear();
  });

  Future<BookingModel> request() => BookingRepository.createBookingRequest(
    BookingDraft(
      providerId: providerId,
      serviceNames: const ['AC Service'],
      location: 'Colombo',
      scheduledDate: base.add(const Duration(days: 2)),
      timeSlot: '10:00 AM',
    ),
    providerName: 'Ravi AC Service',
    providerAvatar: '',
    category: 'AC Repair',
    estimatedTotal: 4800,
  );

  BookingModel current(String id) => BookingRepository.getBookingById(id)!;

  DemoQuoteDraft quote(String id, DateTime savedAt) => DemoQuoteDraft(
    requestId: id,
    providerId: providerId,
    serviceTitle: 'AC Service',
    items: const [
      DemoQuoteItem(
        id: 'labor',
        category: 'Labour',
        description: 'Service',
        amount: 4000,
      ),
      DemoQuoteItem(
        id: 'parts',
        category: 'Materials',
        description: 'Parts',
        amount: 800,
      ),
    ],
    total: 4800,
    savedAt: savedAt,
    isSent: true,
  );

  test('acceptance moves to Active and persists the exact free cancellation boundary', () async {
    final before = await request();
    expect(before.isPending, isTrue);
    expect(before.remainingResponseTime(), const Duration(hours: 1));
    expect(CustomerBookingWorkflow.cancelFree(before.id), isTrue);
    expect(BookingRepository.simulateProviderAcceptance(before.id), isFalse);

    final booking = await request();
    expect(BookingRepository.simulateProviderAcceptance(booking.id), isTrue);
    final accepted = current(booking.id);
    expect(accepted.isActive, isTrue);
    expect(accepted.isPending, isFalse);
    expect(accepted.displayPaymentStatus, 'Unpaid');
    expect(
      CustomerBookingWorkflow.cancellationOption(
        accepted,
        now: base.add(const Duration(hours: 1, minutes: 59, seconds: 59)),
      ),
      CustomerCancellationOption.free,
    );
    BookingRepository.forceReload();
    BookingClock.setCustomTime(base.add(const Duration(hours: 2)));
    expect(current(booking.id).providerResponseTimestamp, base);
    expect(
      CustomerBookingWorkflow.cancellationOption(current(booking.id)),
      CustomerCancellationOption.options,
    );
    expect(CustomerBookingWorkflow.cancelFree(booking.id), isFalse);
    expect(
      CustomerBookingWorkflow.requestCancellation(booking.id, '  '),
      isFalse,
    );
    expect(
      CustomerBookingWorkflow.requestCancellation(
        booking.id,
        'Family emergency',
      ),
      isTrue,
    );
    expect(
      CustomerBookingWorkflow.requestCancellation(booking.id, 'Duplicate'),
      isFalse,
    );
    expect(BookingRepository.startJob(booking.id), isFalse);
    final requestedAt = current(booking.id)
        .customerLifecycle!
        .cancellationRequestedAt!;
    expect(
      CustomerBookingWorkflow.decideDemoCancellation(
        booking.id,
        requestAt: requestedAt,
        approved: false,
        reason: 'Insufficient detail',
      ),
      isTrue,
    );
    expect(current(booking.id).isActive, isTrue);
    expect(
      current(booking.id).customerLifecycle!.cancellationDecisionReason,
      'Insufficient detail',
    );
  });

  test('arrival and the latest quotation both gate work, with stale actions blocked', () async {
    final id = (await request()).id;
    BookingRepository.simulateProviderAcceptance(id);
    final notifications = CustomerNotificationRepository.instance;
    expect(
      CustomerBookingWorkflow.receiveDemoEnRoute(id, providerId: providerId),
      isTrue,
    );
    expect(BookingRepository.startJob(id, providerId: providerId), isTrue);
    expect(current(id).status, BookingStatus.confirmed);
    final first = current(id).customerLifecycle!.startRequestedAt!;
    final startNotice = notifications.notifications.singleWhere(
      (item) =>
          item.bookingId == id &&
          item.title == 'Job Start Confirmation Required',
    );
    expect(
      notifications.currentLifecycleRoute(startNotice),
      contains('stage=arrival'),
    );
    expect(
      CustomerBookingWorkflow.respondToStart(id, first, arrived: false),
      isTrue,
    );
    expect(
      notifications.currentLifecycleRoute(startNotice),
      contains('/summary'),
    );
    expect(
      CustomerBookingWorkflow.cancellationOption(current(id)),
      CustomerCancellationOption.arrivalReview,
    );
    expect(BookingRepository.startJob(id, providerId: providerId), isTrue);
    final latest = current(id).customerLifecycle!.startRequestedAt!;
    expect(
      CustomerBookingWorkflow.respondToStart(id, first, arrived: true),
      isFalse,
    );
    expect(
      CustomerBookingWorkflow.respondToStart(id, latest, arrived: true),
      isTrue,
    );
    expect(current(id).status, BookingStatus.confirmed);
    expect(DemoQuoteStore.saveDraft(quote(id, base)), isTrue);
    expect(BookingRepository.simulateQuoteRejection(id), isTrue);
    expect(current(id).status, BookingStatus.confirmed);
    expect(
      DemoQuoteStore.saveDraft(quote(id, base.add(const Duration(minutes: 1)))),
      isTrue,
    );
    DemoQuoteStore.clear();
    BookingRepository.forceReload();
    expect(
      DemoQuoteStore.getDraft(id)?.quoteStatus,
      DemoQuoteStatus.awaitingApproval,
    );
    expect(BookingRepository.simulateQuoteApproval(id), isTrue);
    expect(current(id).status, BookingStatus.inProgress);
    expect(current(id).serviceCharge, 4000);
    expect(current(id).hasActualPayment, isFalse);
  });

  test(
    'after arrival admin charges are separate and can be paid only once',
    () async {
      final id = (await request()).id;
      BookingRepository.simulateProviderAcceptance(id);
      BookingRepository.startJob(id, providerId: providerId);
      final event = current(id).customerLifecycle!.startRequestedAt!;
      expect(
        CustomerBookingWorkflow.respondToStart(id, event, arrived: true),
        isTrue,
      );
      expect(
        CustomerBookingWorkflow.cancellationOption(current(id)),
        CustomerCancellationOption.arrivalReview,
      );
      expect(
        CustomerBookingWorkflow.requestCancellation(id, 'Detailed reason'),
        isFalse,
      );
      expect(
        CustomerBookingWorkflow.requestCancellation(
          id,
          'Detailed reason',
          category: 'Safety concern',
        ),
        isTrue,
      );
      final requestAt = current(id).customerLifecycle!.cancellationRequestedAt!;
      expect(
        CustomerBookingWorkflow.decideDemoCancellation(
          id,
          requestAt: requestAt,
          approved: true,
          transport: 500,
          fine: 300,
        ),
        isTrue,
      );
      expect(current(id).status, BookingStatus.cancelled);
      expect(current(id).customerLifecycle!.cancellationTotal, 800);
      expect(current(id).customerLifecycle!.cancellationPaidAt, isNull);
      expect(CustomerBookingWorkflow.payDemoCancellation(id), isTrue);
      expect(CustomerBookingWorkflow.payDemoCancellation(id), isFalse);
      BookingRepository.forceReload();
      final receipt = current(id);
      expect(receipt.customerLifecycle!.cancellationPaidAt, isNotNull);
      expect(receipt.customerLifecycle!.cancellationTransport, 500);
      expect(receipt.customerLifecycle!.cancellationFine, 300);
      expect(receipt.hasActualPayment, isFalse);
      expect(receipt.status, BookingStatus.cancelled);
    },
  );

  test(
    'completion rejection invalidates the request until a new provider event',
    () async {
      await BookingRepository.resetWorkflowDemoFixtures();
      final booking = BookingRepository.getBookingsForTab('active')
          .firstWhere((item) => item.isWorkflowDemo && item.isWorkFinished);
      final id = booking.id;
      final first = booking.customerLifecycle!.completionRequestedAt!;
      expect(
        CustomerBookingWorkflow.rejectCompletion(
          id,
          first,
          ' ',
          category: 'Incomplete work',
        ),
        isFalse,
      );
      expect(
        CustomerBookingWorkflow.rejectCompletion(
          id,
          first,
          'A leak remains.',
          category: 'Incomplete work',
        ),
        isTrue,
      );
      expect(BookingRepository.confirmCustomerCompletion(id, ''), isNull);
      expect(
        CustomerBookingWorkflow.flagDemoIssueForReview(
          id,
          current(id).customerLifecycle!.completionRejectedAt!,
        ),
        isTrue,
      );
      expect(BookingRepository.completeJob(id, providerId: providerId), isTrue);
      final latest = current(id).customerLifecycle!.completionRequestedAt!;
      expect(latest.isAfter(first), isTrue);
      expect(
        BookingRepository.confirmCustomerCompletion(
          id,
          '',
          expectedRequestAt: first,
        ),
        isNull,
      );
      expect(
        BookingRepository.confirmCustomerCompletion(
          id,
          '',
          expectedRequestAt: latest,
        ),
        isNotNull,
      );
      expect(current(id).isActive, isTrue);
      expect(current(id).selectedPaymentMethod, isNull);
      expect(current(id).displayPaymentStatus, 'Unpaid');
      BookingRepository.updateBooking(
        current(id).copyWith(selectedPaymentMethod: 'Online Payment'),
      );
      expect(
        BookingRepository.confirmDemoPayment(
          id,
          method: 'Mobile Wallet (Demo)',
          allowBeforeCustomerConfirmation: true,
        )?.hasActualPayment,
        isTrue,
      );
      expect(
        BookingRepository.confirmDemoPayment(
          id,
          method: 'Mobile Wallet (Demo)',
          allowBeforeCustomerConfirmation: true,
        ),
        isNull,
      );
      expect(current(id).status, BookingStatus.completed);
    },
  );
  testWidgets(
    'expired cancellation shows exactly two paths on narrow and wide layouts',
    (tester) async {
      final booking = await request();
      expect(BookingRepository.simulateProviderAcceptance(booking.id), isTrue);
      BookingClock.setCustomTime(base.add(const Duration(hours: 2)));
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1;

      for (final width in [360.0, 1280.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(
          MaterialApp(
            home: CustomerBookingWorkflowScreen(
              bookingId: booking.id,
              stage: 'cancel',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Free Cancellation Period Ended'), findsOneWidget);
        expect(find.text('Request Admin Permission'), findsOneWidget);
        expect(find.text('Provide a Valid Reason'), findsOneWidget);
        expect(find.text('Confirm Cancellation'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.text('Request Admin Permission'));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(ElevatedButton, 'Submit Request');
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
      await tester.enterText(
        find.byType(TextField),
        'A family emergency requires cancellation.',
      );
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Awaiting Approval'), findsOneWidget);
      expect(current(booking.id).isActive, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
