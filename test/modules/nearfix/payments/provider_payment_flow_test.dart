import 'dart:async';

import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/earnings/screens/earning_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/provider_payment_details_screen.dart';
import 'package:aran/modules/nearfix/payments/screens/provider_payment_receipt_screen.dart';
import 'package:aran/modules/nearfix/payments/services/provider_job_payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking() => BookingModel(
  id: 'BK-1001',
  providerId: 'provider-1',
  providerName: 'Jeeva',
  providerAvatar: 'assets/images/nearfix/provider_avatar.png',
  serviceNames: const ['Battery replacement'],
  category: 'Vehicle Service',
  location: 'Nallur, Jaffna',
  locationLabel: 'Home',
  scheduledDate: DateTime(2026, 12, 16),
  timeSlot: '09:00 AM – 11:00 AM',
  status: BookingStatus.completed,
  requestStatus: BookingRequestStatus.accepted,
  createdAt: DateTime(2026, 12, 15),
  estimatedTotal: 3000,
  customerName: 'Stefani',
);

const _jobId = 'job-1';

ProviderJobPayment _payment(
  List<Map<String, dynamic>> rows, {
  List<Map<String, dynamic>> commission = const [],
  Map<String, dynamic>? quotation,
}) => ProviderJobPayment.fromBackend(
  bookingId: 'BK-1001',
  jobId: _jobId,
  customerName: 'Stefani',
  serviceName: 'Battery replacement',
  paymentRows: rows,
  commissionRows: commission,
  quotation: quotation,
);

Map<String, dynamic> _row(
  String method,
  String status, {
  bool simulated = false,
  double? commission,
  String paymentId = 'pay-1',
}) => {
  'paymentId': paymentId,
  'jobId': _jobId,
  'method': method,
  'status': status,
  'isSimulated': simulated,
  'labourLkr': 2500,
  'transportLkr': 500,
  'totalLkr': 3000,
  'commissionLkr': commission ?? 0,
  'paidAtUtc': status == 'Paid' ? '2026-12-16T13:58:00Z' : null,
};

const _quotation = {
  'status': 'Approved',
  'labourTotalLkr': 2000,
  'materialsTotalLkr': 500,
  'inspectionTotalLkr': 0,
  'travelTotalLkr': 500,
  'customerTotalLkr': 3000,
};

Widget _app(Widget home) => MaterialApp(home: home);

/// A tall phone-sized window so whole receipts are laid out.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

void main() {
  group('ProviderJobPayment.fromBackend', () {
    test('no payment row means the customer has not chosen yet', () {
      final p = _payment(const []);
      expect(p.state, ProviderPaymentState.awaitingCustomer);
      expect(p.method, isNull);
      expect(p.commissionDue, isNull);
    });

    test('cash awaiting confirmation is not paid and has no commission', () {
      final p = _payment([_row('Cash', 'AwaitingCashConfirmation')]);
      expect(p.state, ProviderPaymentState.awaitingCash);
      expect(p.isCash, isTrue);
      expect(p.isPaid, isFalse);
      expect(p.commissionDue, isNull);
      expect(p.netEarnings, isNull);
    });

    test('online card payment keeps its own status', () {
      final p = _payment([_row('Card', 'Pending', simulated: true)]);
      expect(p.state, ProviderPaymentState.onlinePending);
      expect(p.isSimulated, isTrue);
    });

    test('a failed card attempt then cash uses the open cash payment', () {
      final p = _payment([
        _row('Cash', 'AwaitingCashConfirmation', paymentId: 'pay-2'),
        _row('Card', 'Failed', simulated: true),
      ]);
      expect(p.state, ProviderPaymentState.awaitingCash);
      expect(p.paymentId, 'pay-2');
    });

    test('paid cash: labour/materials split, commission due, not collected', () {
      final p = _payment(
        [_row('Cash', 'Paid', commission: 200)],
        commission: [
          {
            'jobId': _jobId,
            'paymentId': 'pay-1',
            'commissionDueLkr': 200,
            'deductedLkr': 0,
            'outstandingLkr': 200,
          },
        ],
        quotation: _quotation,
      );
      expect(p.state, ProviderPaymentState.paid);
      expect(p.serviceCharge, 2000);
      expect(p.materialsCharge, 500);
      expect(p.transportFee, 500);
      expect(p.total, 3000);
      expect(p.commissionDue, 200);
      // Cash in hand does not collect commission.
      expect(p.commissionCollected, 0);
      expect(p.commissionOutstanding, 200);
      expect(p.netEarnings, 2800);
      expect(p.paidAt, isNotNull);
    });

    test('rows of other jobs are ignored', () {
      final other = Map<String, dynamic>.from(_row('Cash', 'Paid'))
        ..['jobId'] = 'job-other';
      expect(
        _payment([other]).state,
        ProviderPaymentState.awaitingCustomer,
      );
    });
  });

  group('ProviderPaymentDetailsScreen', () {
    testWidgets('cash: confirm once, then the receipt with real values', (
      tester,
    ) async {
      _phone(tester);
      var paid = false;
      var calls = 0;
      final gate = Completer<void>();
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(hours: 1),
            loader: () async => paid
                ? _payment(
                    [_row('Cash', 'Paid', commission: 250)],
                    commission: [
                      {'jobId': _jobId, 'deductedLkr': 0, 'outstandingLkr': 250},
                    ],
                  )
                : _payment([_row('Cash', 'AwaitingCashConfirmation')]),
            confirmCash: (jobId) async {
              calls++;
              expect(jobId, _jobId);
              await gate.future;
              paid = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stefani'), findsOneWidget);
      expect(find.text('BK-1001'), findsOneWidget);
      expect(find.text('Cash on Delivery'), findsOneWidget);
      expect(find.text('LKR 3,000.00'), findsOneWidget);
      final cashButton = find.byKey(
        const ValueKey('provider_cash_received_button'),
      );
      expect(cashButton, findsOneWidget);

      await tester.tap(cashButton);
      await tester.pumpAndSettle();
      expect(find.text('Confirm cash received?'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('cash_received_confirm_button')),
      );
      await tester.pump();

      // Busy: a second tap does not submit again.
      expect(find.text('Confirming…'), findsOneWidget);
      await tester.tap(cashButton, warnIfMissed: false);
      await tester.pump();
      expect(calls, 1);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.byType(ProviderPaymentReceiptScreen), findsOneWidget);
      expect(find.text('Payment Received Successfully'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('receipt_success_icon')),
        findsOneWidget,
      );
      expect(find.text('LKR 250.00'), findsWidgets); // commission due
      expect(find.text('LKR 2,750.00'), findsOneWidget); // net earnings
      expect(
        find.byKey(const ValueKey('receipt_view_earnings_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('receipt_back_to_home_button')),
        findsOneWidget,
      );
      expect(calls, 1);
    });

    testWidgets('a failed confirmation keeps the payment unpaid and retries', (
      tester,
    ) async {
      _phone(tester);
      var attempts = 0;
      var paid = false;
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(hours: 1),
            loader: () async => paid
                ? _payment([_row('Cash', 'Paid', commission: 250)])
                : _payment([_row('Cash', 'AwaitingCashConfirmation')]),
            confirmCash: (_) async {
              attempts++;
              if (attempts == 1) {
                throw const NetworkException(message: 'offline');
              }
              paid = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final cashButton = find.byKey(
        const ValueKey('provider_cash_received_button'),
      );

      await tester.tap(cashButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('cash_received_confirm_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to confirm the cash payment. Please try again.'),
        findsOneWidget,
      );
      expect(find.byType(ProviderPaymentReceiptScreen), findsNothing);
      expect(find.text('Awaiting Cash Confirmation'), findsWidgets);
      ScaffoldMessenger.of(
        tester.element(cashButton),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.tap(cashButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('cash_received_confirm_button')),
      );
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.byType(ProviderPaymentReceiptScreen), findsOneWidget);
    });

    testWidgets('cancelling the dialog submits nothing', (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(hours: 1),
            loader: () async =>
                _payment([_row('Cash', 'AwaitingCashConfirmation')]),
            confirmCash: (_) async => calls++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('provider_cash_received_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cash_received_cancel_button')));
      await tester.pumpAndSettle();
      expect(calls, 0);
    });

    testWidgets('online payment shows its status and no Cash Received', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(hours: 1),
            loader: () async =>
                _payment([_row('Card', 'Pending', simulated: true)]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Online payment (card)'), findsOneWidget);
      expect(find.text('Payment Processing'), findsWidgets);
      expect(
        find.byKey(const ValueKey('provider_payment_simulated_note')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('provider_cash_received_button')),
        findsNothing,
      );
    });

    testWidgets('awaiting the customer refreshes until cash is chosen', (
      tester,
    ) async {
      var reads = 0;
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(seconds: 1),
            loader: () async {
              reads++;
              return reads < 3
                  ? _payment(const [])
                  : _payment([_row('Cash', 'AwaitingCashConfirmation')]);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Awaiting Customer Payment'), findsWidgets);
      expect(
        find.byKey(const ValueKey('provider_cash_received_button')),
        findsNothing,
      );

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(reads, greaterThanOrEqualTo(3));
      expect(
        find.byKey(const ValueKey('provider_cash_received_button')),
        findsOneWidget,
      );
      // Dispose the screen so the poller stops.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a paid job offers its receipt', (tester) async {
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(hours: 1),
            loader: () async =>
                _payment([_row('Cash', 'Paid', commission: 250)]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('provider_cash_received_button')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey('provider_view_receipt_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Payment Received Successfully'), findsOneWidget);
    });

    testWidgets('a failed first read offers a retry', (tester) async {
      var reads = 0;
      await tester.pumpWidget(
        _app(
          ProviderPaymentDetailsScreen(
            booking: _booking(),
            pollInterval: const Duration(hours: 1),
            loader: () async {
              reads++;
              if (reads == 1) throw StateError('offline');
              return _payment([_row('Cash', 'AwaitingCashConfirmation')]);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Payment details could not be loaded.'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('provider_payment_retry_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('provider_cash_received_button')),
        findsOneWidget,
      );
    });
  });

  group('ProviderPaymentReceiptScreen buttons', () {
    Widget receipt() => _app(
      ProviderPaymentReceiptScreen(
        booking: _booking(),
        payment: _payment(
          [_row('Cash', 'Paid', commission: 250)],
          commission: [
            {'jobId': _jobId, 'deductedLkr': 0, 'outstandingLkr': 250},
          ],
        ),
      ),
    );

    testWidgets('View Earnings opens the Earnings screen', (tester) async {
      _phone(tester);
      await tester.pumpWidget(receipt());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('receipt_view_earnings_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EarningScreen), findsOneWidget);
    });

    testWidgets('Back to Home opens the Provider Dashboard', (tester) async {
      _phone(tester);
      await tester.pumpWidget(receipt());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('receipt_back_to_home_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      expect(find.byType(ProviderPaymentReceiptScreen), findsNothing);
    });
  });
}
