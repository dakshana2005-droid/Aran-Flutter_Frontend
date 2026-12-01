import 'package:aran/modules/nearfix/bookings/repositories/customer_booking_workflow.dart';
import 'package:aran/core/storage/local_booking_storage.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_draft.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<BookingModel> activeWorkflowDemos() =>
      BookingRepository.getBookingsForTab('active')
          .where((booking) => booking.isWorkflowDemo)
          .toList();

  test(
    'Fresh startup supplies three workflow demos alongside existing samples',
    () async {
      SharedPreferences.setMockInitialValues({});
      await LocalBookingStorage.initialize();
      addTearDown(BookingRepository.clear);
      BookingRepository.forceReload();
      expect(BookingRepository.getBookingsForTab('active'), isNotEmpty);

      await BookingRepository.resetWorkflowDemoFixtures();

      expect(activeWorkflowDemos(), hasLength(3));
      for (final booking in activeWorkflowDemos()) {
        expect(booking.paymentStatus, 'Unpaid');
        expect(booking.selectedPaymentMethod, isNull);
        expect(booking.demoPaymentConfirmedAt, isNull);
        expect(booking.hasActualPayment, isFalse);
      }
      expect(
        LocalBookingStorage.loadBookings().where((b) => b.isWorkflowDemo),
        hasLength(3),
      );
    },
  );

  test('Startup replaces workflow fixtures and archives only confirmed payments',
      () async {
    SharedPreferences.setMockInitialValues({});
    await LocalBookingStorage.initialize();
    await LocalBookingStorage.clear();
    BookingRepository.clear();
    addTearDown(BookingRepository.clear);
    await BookingRepository.resetWorkflowDemoFixtures();

    final initial = activeWorkflowDemos();
    final progress = initial[0];
    final cash = initial[1];
    final online = initial[2];
    final archivedPayment = online.copyWith(
      paymentStatus: 'Paid (Simulated)',
      selectedPaymentMethod: 'Mobile Wallet (Demo)',
      demoPaymentConfirmedAt: DateTime(2026, 11, 24),
      hasSavedBill: true,
      billReference: '#PAID-ONLINE',
    );
    final completed = cash.copyWith(
      id: '${BookingModel.workflowDemoIdPrefix}CASH',
      status: BookingStatus.completed,
      paymentStatus: 'Paid (Demo)',
      billReference: '#PAID-CASH',
      hasSavedBill: true,
    );
    final unrelated = archivedPayment.copyWith(id: 'unrelated-active');
    final realPaid = completed.copyWith(id: 'real-completed', isSimulated: false);
    await LocalBookingStorage.saveBookings([
      progress.copyWith(
        paymentStatus: 'Paid (Demo)',
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
        hasSavedBill: true,
        billReference: '#INVALID',
      ),
      cash.copyWith(
        selectedPaymentMethod: 'Cash Payment',
        hasSavedBill: true,
        billReference: '#PENDING-CASH',
      ),
      online.copyWith(id: '${online.id}0'),
      archivedPayment,
      completed,
      unrelated,
      realPaid,
    ]);

    Future<List<BookingModel>> refresh() async {
      BookingRepository.forceReload();
      await BookingRepository.resetWorkflowDemoFixtures();
      final active = activeWorkflowDemos();
      expect(active, hasLength(3));
      expect(active.map((b) => b.isWorkFinished), [false, true, true]);
      expect(active.map((b) => b.serviceProgress),
          ['Work in Progress', 'Work Finished', 'Work Finished']);
      for (final booking in active) {
        expect(booking.isQuoteApproved, isTrue);
        expect(booking.paymentStatus, 'Unpaid');
        expect(booking.effectiveAmount, 4800);
        expect(booking.selectedPaymentMethod, isNull);
        expect(booking.demoPaymentConfirmedAt, isNull);
        expect(booking.hasActualPayment, isFalse);
        expect(booking.hasSavedBill, isFalse);
        expect(booking.billReference, isNull);
      }
      for (final preserved in [completed, unrelated, realPaid]) {
        expect(BookingRepository.getBookingById(preserved.id)!.toJson(),
            preserved.toJson());
      }
      return active;
    }

    final fresh = await refresh();
    expect(fresh.last.id, isNot(online.id));
    expect(BookingRepository.getBookingById(online.id), isNull);
    expect(LocalBookingStorage.loadWorkflowPaymentArchive().single.toJson(),
        archivedPayment.toJson());
    expect(fresh.first.isOnlinePaymentEligible, isFalse);
    expect(fresh.last.isOnlinePaymentEligible, isFalse);
    expect(BookingRepository.confirmDemoPayment(
      fresh.last.id, method: 'Credit / Debit Card (Demo)',
      allowBeforeCustomerConfirmation: true,
    ), isNull);

    final confirmed = BookingRepository.confirmCustomerCompletion(fresh.last.id, '')!;
    expect(confirmed.isActive, isTrue);
    expect(confirmed.isOnlinePaymentEligible, isTrue);
    BookingRepository.updateBooking(confirmed.copyWith(selectedPaymentMethod: 'Online Payment'));
    final paid = BookingRepository.confirmDemoPayment(
      confirmed.id,
      method: 'Credit / Debit Card (Demo)',
      allowBeforeCustomerConfirmation: true,
    )!;
    expect(paid.displayPaymentStatus, 'Paid (Demo)');
    expect(paid.status, BookingStatus.completed);

    final confirmedCash = BookingRepository.confirmCustomerCompletion(fresh[1].id, '')!;
    expect(confirmedCash.isNotPaid, isTrue);
    expect(confirmedCash.isActive, isTrue);
    BookingRepository.updateBooking(confirmedCash.copyWith(selectedPaymentMethod: 'Cash Payment'));
    expect(CustomerBookingWorkflow.confirmDemoCashReceipt(confirmedCash.id, providerId: confirmedCash.providerId), isTrue);
    final cashCompleted = BookingRepository.getBookingById(confirmedCash.id)!;
    expect(activeWorkflowDemos(), hasLength(1));

    final next = await refresh();
    expect(next.last.id, isNot(paid.id));
    expect(next[1].id, isNot(cashCompleted.id));
    expect(BookingRepository.getBookingById(paid.id)!.toJson(), paid.toJson());
    expect(BookingRepository.getBookingById(cashCompleted.id)!.toJson(),
        cashCompleted.toJson());
    final archived = [archivedPayment.toJson()];
    expect(LocalBookingStorage.loadWorkflowPaymentArchive().map((b) => b.toJson()),
        archived);
    var lastFixtures = next;
    for (var i = 0; i < 2; i++) {
      final current = await refresh();
      expect(current.map((b) => b.id).toSet()
          .intersection(lastFixtures.map((b) => b.id).toSet()), isEmpty);
      lastFixtures = current;
      expect(LocalBookingStorage.loadWorkflowPaymentArchive().map((b) => b.toJson()),
          archived);
    }
  });

  test(
    'Native booking storage preserves the response deadline after reload',
    () async {
      SharedPreferences.setMockInitialValues({});
      await LocalBookingStorage.initialize();
      await LocalBookingStorage.clear();
      BookingRepository.clear();
      addTearDown(BookingClock.reset);

      final created = DateTime(2026, 11, 25, 10);
      BookingClock.setCustomTime(created);
      final booking = await BookingRepository.createBookingRequest(
        BookingDraft(
          providerId: 'provider',
          serviceNames: const ['Plumbing'],
          location: 'Colombo',
          scheduledDate: DateTime(2026, 11, 26),
          timeSlot: '10:00 AM - 12:00 PM',
        ),
        providerName: 'Provider',
        providerAvatar: '',
        category: 'Plumbing',
        estimatedTotal: 1000,
      );

      final preferences = await SharedPreferences.getInstance();
      await preferences.reload();
      final savedValues = {
        for (final key in preferences.getKeys()) key: preferences.get(key)!,
      };
      expect(savedValues, isNotEmpty);
      SharedPreferences.setMockInitialValues(savedValues);
      await LocalBookingStorage.initialize();
      BookingClock.setCustomTime(created.add(const Duration(minutes: 20)));
      BookingRepository.forceReload();

      final reloaded = BookingRepository.getBookingById(booking.id)!;
      expect(reloaded.createdAt, created);
      expect(
        reloaded.requestExpiryTimestamp,
        created.add(bookingResponseTimeout),
      );
      expect(reloaded.formatRemainingResponseTime(), '00:40:00');
    },
  );

  test('App monitoring expires a request with no countdown mounted', () async {
    BookingRepository.clear();
    addTearDown(() {
      BookingRepository.clear();
      BookingClock.reset();
    });
    final created = DateTime(2026, 11, 25, 10);
    final deadline = created.add(bookingResponseTimeout);
    BookingClock.setCustomTime(
      deadline.subtract(const Duration(milliseconds: 20)),
    );
    final request = BookingModel.fromJson({
      'id': 'pending-demo',
      'createdAt': created.toIso8601String(),
      'status': BookingStatus.pendingConfirmation.name,
    });
    BookingRepository.addBooking(request);

    final expiry = BookingRepository.responseStream.firstWhere(
      (event) => event.booking.id == request.id,
    );
    BookingRepository.startExpiryMonitoring();
    BookingClock.setCustomTime(deadline);

    final event = await expiry.timeout(const Duration(seconds: 2));
    expect(event.type, BookingResponseType.expired);
    expect(event.booking.requestStatus, BookingRequestStatus.expired);
    expect(event.booking.cancellationDateTime, deadline);
  });
}
