import 'package:aran/core/storage/local_booking_storage.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_draft.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
