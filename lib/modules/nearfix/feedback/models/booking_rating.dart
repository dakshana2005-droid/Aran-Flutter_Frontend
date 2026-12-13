/// Models for the customer "Rate Your Experience" feature.
///
/// A rating is stored by the backend against a completed NearFix job
/// (`POST /api/nearfix/jobs/{jobId}/reviews`). The server derives the
/// customer (reviewer), the service provider (reviewed user) and the booking
/// from the job, so the client never sends those identities itself.
library;

/// The five-point scale shown on the rating card.
class BookingRatingScale {
  BookingRatingScale._();

  static const int minStars = 1;
  static const int maxStars = 5;

  /// Longest optional written review accepted by the card. The backend allows
  /// up to 2000 characters; 500 matches the other NearFix review fields.
  static const int maxReviewLength = 500;

  static const List<String> descriptions = [
    'Very Poor',
    'Poor',
    'Average',
    'Good',
    'Excellent',
  ];

  static bool isValid(int stars) => stars >= minStars && stars <= maxStars;

  /// Description for [stars], or null when no valid rating is selected.
  static String? describe(int stars) =>
      isValid(stars) ? descriptions[stars - 1] : null;
}

/// Backend rating directions (see `RatingDirections` on the server).
class BookingRatingDirection {
  BookingRatingDirection._();

  static const String customerToProvider = 'CustomerToProvider';
}

/// A rating saved by the server, parsed from its `RatingView` response.
class SubmittedBookingRating {
  const SubmittedBookingRating({
    required this.ratingId,
    required this.jobId,
    required this.direction,
    required this.stars,
    required this.isOwnRating,
    this.reviewText,
    this.submittedAt,
    this.publishedAt,
  });

  final String ratingId;
  final String jobId;
  final String direction;
  final int stars;
  final String? reviewText;
  final DateTime? submittedAt;

  /// Null until the backend publishes the rating on the provider's profile.
  final DateTime? publishedAt;
  final bool isOwnRating;

  bool get isCustomerToProvider =>
      direction == BookingRatingDirection.customerToProvider;

  bool get isPublished => publishedAt != null;

  /// Parses a server `RatingView`. Returns null when the payload is missing
  /// the fields that prove the rating was saved.
  static SubmittedBookingRating? tryParse(Object? json) {
    if (json is! Map) return null;
    final ratingId = json['ratingId']?.toString().trim() ?? '';
    final jobId = json['jobId']?.toString().trim() ?? '';
    final direction = json['direction']?.toString() ?? '';
    final stars = json['stars'];
    if (ratingId.isEmpty ||
        jobId.isEmpty ||
        direction.isEmpty ||
        stars is! num ||
        !BookingRatingScale.isValid(stars.toInt())) {
      return null;
    }
    DateTime? time(Object? value) =>
        value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
    final text = json['reviewText']?.toString().trim();
    return SubmittedBookingRating(
      ratingId: ratingId,
      jobId: jobId,
      direction: direction,
      stars: stars.toInt(),
      reviewText: text == null || text.isEmpty ? null : text,
      submittedAt: time(json['submittedAtUtc']),
      publishedAt: time(json['publishedAtUtc']),
      isOwnRating: json['isOwnRating'] == true,
    );
  }
}
