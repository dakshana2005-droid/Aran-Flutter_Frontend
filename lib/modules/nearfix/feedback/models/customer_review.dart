/// Model representing a customer review for a NearFix provider.
class CustomerReview {
  const CustomerReview({
    required this.id,
    required this.providerId,
    required this.reviewerName,
    required this.initials,
    this.avatarAsset,
    required this.rating,
    required this.date,
    required this.isVerifiedCustomer,
    required this.comment,
  });

  final String id;
  final String providerId;
  final String reviewerName;
  final String initials;
  final String? avatarAsset;
  final double rating;
  final String date;
  final bool isVerifiedCustomer;
  final String comment;
}
