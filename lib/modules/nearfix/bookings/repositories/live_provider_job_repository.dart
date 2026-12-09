import '../models/booking_model.dart';
import 'nearfix_booking_api_repository.dart';

Future<List<BookingModel>> loadLiveProviderJobs(
  NearFixBookingApiRepository api,
) async {
  final jobs = await api.getJobs();
  final mapped = <BookingModel>[];

  for (final job in jobs) {
    final bookingId = job['bookingId']?.toString();
    if (bookingId == null || bookingId.isEmpty) continue;

    final booking = await api.getBookingById(bookingId);
    final status = job['status']?.toString() ?? '';
    final preferred =
        DateTime.tryParse(booking['preferredAtUtc']?.toString() ?? '') ??
        DateTime.now();
    final bookingStatus = booking['status']?.toString();

    final modelStatus = switch (status) {
      'InProgress' => BookingStatus.inProgress,
      'AwaitingConfirmation' ||
      'Pending' ||
      'Disputed' => BookingStatus.confirmed,
      'Completed' => BookingStatus.completed,
      'Cancelled' || 'Terminated' => BookingStatus.cancelled,
      _ =>
        bookingStatus == 'Accepted'
            ? BookingStatus.confirmed
            : bookingStatus == 'Pending'
            ? BookingStatus.pendingConfirmation
            : BookingStatus.cancelled,
    };

    final labour =
        (booking['agreedLabourChargeLkr'] as num?)?.toDouble() ?? 0.0;
    final providerId =
        booking['providerId']?.toString() ??
        job['providerId']?.toString() ??
        '';
    mapped.add(
      BookingModel(
        id: bookingId,
        providerId: providerId,
        providerName: 'NearFix Provider',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: [
          booking['workDescription']?.toString().trim().isNotEmpty == true
              ? booking['workDescription'].toString().trim()
              : 'NearFix Service',
        ],
        category: 'NearFix',
        location: 'Authorized customer location',
        locationLabel: 'Service location',
        scheduledDate: preferred,
        timeSlot: 'Scheduled',
        status: modelStatus,
        createdAt:
            DateTime.tryParse(booking['createdAtUtc']?.toString() ?? '') ??
            preferred,
        estimatedTotal: labour,
        isSimulated: false,
        latitude: (booking['customerLatitude'] as num?)?.toDouble(),
        longitude: (booking['customerLongitude'] as num?)?.toDouble(),
        customerId: booking['customerUserId']?.toString(),
        serviceCharge: labour,
      ),
    );
  }

  return List<BookingModel>.unmodifiable(mapped);
}
