import 'package:aran/modules/nearfix/bookings/repositories/live_booking_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final row = <String, dynamic>{
    'bookingId': 'b-1',
    'providerId': 'p-1',
    'status': 'Accepted',
    'serviceName': 'Room painting',
    'agreedLabourChargeLkr': 3000,
    'agreedTransportChargeLkr': 0,
    'preferredAtUtc': '2026-12-15T03:30:00Z',
    'acceptedAtUtc': '2026-12-14T01:00:00Z',
  };
  final job = <String, dynamic>{
    'jobId': 'j-1',
    'status': 'Completed',
    'startedAtUtc': '2026-12-14T01:10:00Z',
    'workCompletedAtUtc': '2026-12-14T01:30:00Z',
    'confirmedAtUtc': '2026-12-14T01:40:00Z',
  };

  test('completed booking bill uses the final payment amount, not the starting price', () {
    final booking = LiveBookingSync.apply(null, row, job,
        payment: {'status': 'Pending', 'method': 'Cash', 'labourLkr': 8000,
          'transportLkr': 0, 'totalLkr': 8000},
        asCustomer: true);
    expect(booking.effectiveAmount, 8000);
    expect(booking.serviceCharge, 8000);
    expect(booking.transportFee, 0);
  });

  test('final amount includes transport', () {
    final booking = LiveBookingSync.apply(null, row, job,
        payment: {'labourLkr': 8000, 'transportLkr': 500, 'totalLkr': 8500},
        asCustomer: true);
    expect(booking.effectiveAmount, 8500);
    expect(booking.serviceCharge, 8000);
    expect(booking.transportFee, 500);
  });

  test('without a payment record the agreed price is kept', () {
    final booking = LiveBookingSync.apply(null, row, job, asCustomer: true);
    expect(booking.effectiveAmount, 3000);
    expect(booking.serviceCharge, 3000);
  });
}
