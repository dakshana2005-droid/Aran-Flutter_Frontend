/// Private feedback stored with its completed demo booking.
class BookingReview {
  BookingReview({
    required this.rating,
    required this.comment,
    required Iterable<String> qualityTags,
  }) : qualityTags = List.unmodifiable(qualityTags);

  static const qualities = [
    'Professional',
    'On Time',
    'Good Value',
    'Friendly',
    'High Quality',
    'Clean Work',
  ];

  final int rating;
  final String comment;
  final List<String> qualityTags;

  Map<String, Object> toJson() => {
    'rating': rating,
    'comment': comment,
    'qualityTags': qualityTags,
  };

  factory BookingReview.fromJson(Map<String, dynamic> json) => BookingReview(
    rating: json['rating'] as int,
    comment: json['comment'] as String,
    qualityTags: (json['qualityTags'] as List).cast<String>(),
  );
}
