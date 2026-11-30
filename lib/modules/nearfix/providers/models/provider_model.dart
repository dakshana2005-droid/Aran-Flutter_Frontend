import 'package:flutter/material.dart';
import '../../feedback/models/customer_review.dart';

/// Service item displayed in the Provider Profile Services card.
class ProviderServiceItem {
  const ProviderServiceItem({
    required this.name,
    required this.dotColor,
  });

  final String name;
  final Color dotColor;
}

/// Comprehensive model for NearFix Professional Provider.
class NearFixProvider {
  const NearFixProvider({
    required this.id,
    required this.name,
    required this.category,
    required this.avatarAsset,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.isAvailable,
    this.isVerified = true,
    required this.completedJobs,
    required this.experienceYears,
    required this.positiveReviewsPercent,
    required this.about,
    required this.services,
    String? serviceArea,
    this.serviceAreas = const [],
    required this.phone,
    required this.sampleReviews,
    // ignore: prefer_initializing_formals
  }) : _serviceArea = serviceArea;

  final String id;
  final String name;
  final String category;
  final String avatarAsset;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final bool isAvailable;
  final bool isVerified;
  final String completedJobs;
  final String experienceYears;
  final String positiveReviewsPercent;
  final String about;
  final List<ProviderServiceItem> services;
  final String? _serviceArea;
  final List<String> serviceAreas;
  final String phone;
  final List<CustomerReview> sampleReviews;

  /// Returns the one-line service area preview string.
  String get serviceArea {
    final customArea = _serviceArea;
    if (customArea != null && customArea.isNotEmpty) {
      return customArea;
    }
    if (serviceAreas.isEmpty) {
      return 'Service areas not available';
    }
    return '${serviceAreas.join(', ')} and nearby areas';
  }
}
