import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_booking_lifecycle.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/repositories/live_booking_sync.dart';
import 'package:aran/modules/nearfix/bookings/repositories/nearfix_booking_api_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_workflow_screen.dart';
import 'package:aran/modules/nearfix/quotations/repositories/nearfix_quotation_api_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Backend as the customer's device sees it; the provider's step is made by
/// flipping a flag, as if the other device had called the API.
class _Backend implements NearFixBookingApiRepository {
  bool providerArrived = false;
  int bookingReads = 0;

  @override
  Future<Map<String, dynamic>> getBookingById(
    String bookingId, {
    cancelToken,
  }) async {
    // A real network read takes time; an instant fake hid the bug where a
    // read never finished and the screen stopped updating.
    bookingReads++;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return {
      'bookingId': bookingId,
    'status': 'Accepted',
    'providerId': 'provider-1',
    'acceptedAtUtc': '2026-12-16T10:00:00Z',
      'updatedAtUtc': '2026-12-16T10:00:00Z',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getJobs({cancelToken}) async => [
    {
      'jobId': 'job-1',
      'bookingId': 'live-track-1',
      'status': 'Pending',
      'updatedAtUtc': '2026-12-16T10:00:00Z',
    },
  ];

  @override
  Future<Map<String, dynamic>> getArrival(String jobId, {cancelToken}) async =>
      providerArrived
      ? {
          'status': 'Reported',
          'reportedAtUtc': '2026-12-16T10:05:00Z',
          'updatedAtUtc': '2026-12-16T10:05:00Z',
        }
      : const {};

  @override
  Future<List<Map<String, dynamic>>> getCancellationRequests(
    String bookingId, {
    cancelToken,
  }) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _NoQuotation implements NearFixQuotationApiRepository {
  @override
  Future<Map<String, dynamic>> getQuotation({
    required String bookingId,
    cancelToken,
  }) async => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  testWidgets(
    'Track Booking shows the provider arrival without leaving the screen',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      BookingRepository.clear();
      BookingRepository.updateBooking(
        BookingModel(
          id: 'live-track-1',
          providerId: 'provider-1',
          providerName: 'Jeeva',
          providerAvatar: '',
          serviceNames: const ['Car wash'],
          category: 'Vehicle Service',
          location: 'Colombo',
          locationLabel: 'Home',
          scheduledDate: DateTime(2026, 12, 17),
          timeSlot: '09:00 AM',
          status: BookingStatus.confirmed,
          createdAt: DateTime(2026, 12, 16),
          estimatedTotal: 3000,
          isSimulated: false,
          customerLifecycle: const CustomerBookingLifecycle(),
        ),
      );
      final backend = _Backend();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearFixBookingApiRepositoryProvider.overrideWithValue(backend),
            nearFixQuotationApiRepositoryProvider.overrideWithValue(
              _NoQuotation(),
            ),
          ],
          child: const MaterialApp(
            home: CustomerBookingWorkflowScreen(
              bookingId: 'live-track-1',
              stage: 'track',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Confirm Provider Arrival'), findsNothing);

      backend.providerArrived = true; // provider taps "I've Arrived"
      // Next poll (2 s) plus the read itself.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Confirm Provider Arrival'), findsOneWidget);

      // The poller keeps running for the steps after this one.
      final readsSoFar = backend.bookingReads;
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 200));
      expect(backend.bookingReads, greaterThan(readsSoFar));

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a shared booking read finishes when the network is slow', (
    tester,
  ) async {
    BookingRepository.clear();
    final backend = _Backend();
    var finished = 0;
    LiveBookingSync.syncBooking(backend, 'live-track-1').then((_) => finished++);
    LiveBookingSync.syncBooking(backend, 'live-track-1').then((_) => finished++);
    await tester.pump(const Duration(milliseconds: 500));
    expect(finished, 2);
  });
}
