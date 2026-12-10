/// Booking draft holding customer selections before sending request.
class BookingDraft {
  const BookingDraft({
    required this.providerId,
    required this.serviceNames,
    required this.location,
    this.locationLabel = 'Home',
    required this.scheduledDate,
    required this.timeSlot,
    this.otherServiceDescription,
    this.latitude,
    this.longitude,
  });

  final String providerId;
  final List<String> serviceNames;
  final String location;
  final String locationLabel;
  final DateTime scheduledDate;
  final String timeSlot;
  final String? otherServiceDescription;
  final double? latitude;
  final double? longitude;

  BookingDraft copyWith({
    String? providerId,
    List<String>? serviceNames,
    String? location,
    String? locationLabel,
    DateTime? scheduledDate,
    String? timeSlot,
    String? otherServiceDescription,
    double? latitude,
    double? longitude,
  }) {
    return BookingDraft(
      providerId: providerId ?? this.providerId,
      serviceNames: serviceNames != null
          ? List<String>.from(serviceNames)
          : List<String>.from(this.serviceNames),
      location: location ?? this.location,
      locationLabel: locationLabel ?? this.locationLabel,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      timeSlot: timeSlot ?? this.timeSlot,
      otherServiceDescription:
          otherServiceDescription ?? this.otherServiceDescription,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}
