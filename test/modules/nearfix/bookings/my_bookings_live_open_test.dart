import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/repositories/nearfix_booking_api_repository.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/bookings/widgets/booking_response_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Backend with one declined and one completed live booking.
class _FakeBookings implements NearFixBookingApiRepository {
  int bookingReads = 0;

  Map<String, dynamic> _row(String id, String status) => {
        'bookingId': id,
        'providerId': 'p-1',
        'providerName': 'Ano',
        'status': status,
        'serviceName': 'Room painting',
        'agreedLabourChargeLkr': 3000,
        'agreedTransportChargeLkr': 0,
        'preferredAtUtc': '2026-12-15T03:30:00Z',
        'createdAtUtc': '2026-12-14T01:00:00Z',
        if (status == 'Rejected') 'rejectedAtUtc': '2026-12-14T01:05:00Z',
      };

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName;
    if (name == #getBookings) {
      bookingReads++;
      return Future.value([
        _row('1148a412-1748-45d6-8f02-177b97198fec', 'Rejected'),
        _row('2248a412-1748-45d6-8f02-177b97198fed', 'Pending'),
      ]);
    }
    if (name == #getJobs) return Future.value(<Map<String, dynamic>>[]);
    return Future<Never>.error(StateError('not available'));
  }
}

Future<_FakeBookings> _open(WidgetTester tester) async {
  final api = _FakeBookings();
  await tester.pumpWidget(ProviderScope(
    overrides: [nearFixBookingApiRepositoryProvider.overrideWithValue(api)],
    child: const MaterialApp(home: MyBookingsScreen()),
  ));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return api;
}

void main() {
  setUp(BookingRepository.clear);

  testWidgets('opening My Bookings does not replay the Request Declined popup',
      (tester) async {
    await _open(tester);
    expect(find.byType(RequestDeclinedDialog), findsNothing);
    expect(find.text('Request Declined'), findsNothing);
  });

  testWidgets('one sync per open: its own writes do not restart it',
      (tester) async {
    final api = await _open(tester);
    expect(api.bookingReads, 1);
  });

  testWidgets('tabs switch at once from loaded data', (tester) async {
    final api = await _open(tester);
    await tester.tap(find.textContaining('Cancelled').first);
    await tester.pump();
    expect(find.textContaining('Room painting'), findsWidgets);
    expect(api.bookingReads, 1);
  });
}
