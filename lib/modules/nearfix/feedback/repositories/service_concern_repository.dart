import 'dart:math';

import 'package:characters/characters.dart';

import '../../bookings/models/booking_model.dart';
import '../../bookings/models/customer_chat.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../models/service_concern.dart';

/// Session-only support records. Descriptions and images never go to preferences.
class ServiceConcernRepository {
  ServiceConcernRepository._();

  static final _records = <String, ServiceConcern>{};
  static String? _session;

  static void clear() {
    _records.clear();
    _session = null;
  }

  static void _checkSession() {
    if (_session == CustomerChatSession.id) return;
    clear();
    _session = CustomerChatSession.id;
  }

  static String newDraftId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static bool canReport(BookingModel booking) =>
      booking.providerId.trim().isNotEmpty &&
      (booking.customerId == CustomerChatSession.id ||
          (booking.isSimulated &&
              booking.customerId == null &&
              customerChatSampleProviders[booking.id] == booking.providerId));

  static List<ServiceConcern> forBooking(String id) {
    _checkSession();
    return List.unmodifiable(
      _records.values.where((record) => record.bookingId == id),
    );
  }

  static ServiceConcern? save({
    required String draftId,
    required String bookingId,
    required String customerId,
    required String providerId,
    required ServiceConcernType type,
    required String description,
    required List<ConcernPhoto> photos,
  }) {
    _checkSession();
    final booking = BookingRepository.getBookingById(bookingId);
    final clean = description.trim();
    if (booking == null ||
        !canReport(booking) ||
        customerId != CustomerChatSession.id ||
        booking.providerId != providerId ||
        clean.isEmpty ||
        description.characters.length > 500 ||
        photos.length > ConcernPhoto.maximumCount ||
        photos.any((photo) => photo.bytes.length > ConcernPhoto.maximumBytes)) {
      return null;
    }
    final existing = _records[draftId];
    if (existing != null) {
      return existing.bookingId == booking.id &&
              existing.providerId == providerId
          ? existing
          : null;
    }
    final concern = ServiceConcern(
      id: draftId,
      bookingId: booking.id,
      customerId: customerId,
      providerId: providerId,
      type: type,
      description: clean,
      photos: photos,
      createdAt: DateTime.now(),
    );
    _records[draftId] = concern;
    return concern;
  }
}
