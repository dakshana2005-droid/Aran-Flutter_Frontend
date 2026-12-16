import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_booking_lifecycle.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/repositories/nearfix_booking_api_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_workflow_screen.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';
import 'package:aran/modules/nearfix/quotations/repositories/nearfix_quotation_api_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _bookingId = 'ae6fd6dc-81eb-4893-8989-27567db53a45';

/// Serves one quotation, as the backend would.
class _FakeQuotations implements NearFixQuotationApiRepository {
  _FakeQuotations(this.status);

  String status;

  @override
  Future<Map<String, dynamic>> getQuotation({
    required String bookingId,
    CancelToken? cancelToken,
  }) async => {
    'providerId': 'p1',
    'status': status,
    'customerTotalLkr': 3000,
    'submittedAtUtc': '2026-12-14T00:00:00Z',
    'items': [
      {
        'itemId': 'i1',
        'itemType': 'Labour',
        'description': 'Room painting labour',
        'amountLkr': 2500,
      },
      {
        'itemId': 'i2',
        'itemType': 'Materials',
        'description': 'Parts & consumables',
        'amountLkr': 500,
      },
    ],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Booking sync is not under test: every call fails and the screen ignores it.
class _OfflineBookings implements NearFixBookingApiRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<Never>.error(StateError('offline'));
}

BookingModel _liveBooking() => BookingModel(
  id: _bookingId,
  providerId: 'p1',
  providerName: 'Ano',
  providerAvatar: '',
  serviceNames: const ['Room painting'],
  category: 'Painting',
  location: 'Colombo',
  locationLabel: 'Customer location',
  scheduledDate: DateTime(2026, 12, 15, 9),
  timeSlot: '09:00',
  status: BookingStatus.confirmed,
  createdAt: DateTime(2026, 12, 13),
  estimatedTotal: 2500,
  isQuoteApproved: false,
  isSimulated: false,
  customerId: CustomerChatSession.id,
  paymentStatus: 'Unpaid',
  customerLifecycle: const CustomerBookingLifecycle(),
);

DemoQuoteDraft _localCopy(DemoQuoteStatus status) => DemoQuoteDraft(
  requestId: _bookingId,
  providerId: 'p1',
  serviceTitle: 'NearFix service',
  items: const [
    DemoQuoteItem(
      id: 'old',
      category: 'Labour',
      description: 'Old quote',
      amount: 2000,
    ),
  ],
  total: 2000,
  savedAt: DateTime(2026, 12, 13),
  isSent: true,
  quoteStatus: status,
);

Future<void> _pumpQuote(WidgetTester tester, _FakeQuotations quotations) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        nearFixQuotationApiRepositoryProvider.overrideWithValue(quotations),
        nearFixBookingApiRepositoryProvider.overrideWithValue(
          _OfflineBookings(),
        ),
      ],
      child: const MaterialApp(
        home: CustomerBookingWorkflowScreen(
          bookingId: _bookingId,
          stage: 'quote',
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

VoidCallback? _onPressed(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .onPressed;

Future<void> _dispose(WidgetTester tester) async {
  // Stops the screen's periodic live sync.
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  setUp(() {
    BookingRepository.clear();
    DemoQuoteStore.clear();
    BookingRepository.updateBooking(_liveBooking());
  });

  tearDown(() {
    BookingRepository.clear();
    DemoQuoteStore.clear();
  });

  test('the server copy replaces an older local quotation', () {
    DemoQuoteStore.restoreCustomerQuote(_localCopy(DemoQuoteStatus.rejected));
    DemoQuoteStore.applyServerQuote(_localCopy(DemoQuoteStatus.awaitingApproval));
    expect(
      DemoQuoteStore.getDraft(_bookingId)?.quoteStatus,
      DemoQuoteStatus.awaitingApproval,
    );
  });

  testWidgets(
    'a revised quotation awaiting approval enables Approve despite an old rejected copy',
    (tester) async {
      DemoQuoteStore.restoreCustomerQuote(_localCopy(DemoQuoteStatus.rejected));
      await _pumpQuote(tester, _FakeQuotations('AwaitingApproval'));

      expect(find.text('Room painting labour'), findsOneWidget);
      expect(find.text('Old quote'), findsNothing);
      expect(_onPressed(tester, 'Approve Quotation'), isNotNull);
      expect(_onPressed(tester, 'Reject Quotation'), isNotNull);
      expect(find.textContaining('You rejected this quotation'), findsNothing);
      expect(find.textContaining('You have approved'), findsNothing);
      await _dispose(tester);
    },
  );

  testWidgets('an approved quotation says the next step is with the provider', (
    tester,
  ) async {
    await _pumpQuote(tester, _FakeQuotations('Approved'));

    expect(_onPressed(tester, 'Approve Quotation'), isNull);
    expect(_onPressed(tester, 'Reject Quotation'), isNull);
    expect(
      find.textContaining('You have approved this quotation.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets('a rejected quotation says a revised one is awaited', (
    tester,
  ) async {
    await _pumpQuote(tester, _FakeQuotations('Rejected'));

    expect(_onPressed(tester, 'Approve Quotation'), isNull);
    expect(
      find.textContaining('Waiting for your provider to send a revised'),
      findsOneWidget,
    );
    await _dispose(tester);
  });
}
