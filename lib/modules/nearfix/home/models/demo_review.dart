import 'package:flutter/foundation.dart';

import '../../bookings/repositories/booking_repository.dart';
import '../repositories/nearfix_provider_api_repository.dart';

/// Model representing a customer review for a NearFix provider.
class ProviderCustomerReview {
  final String id;
  final String completedJobId;
  final String providerId;
  final String customerName;
  final String initials;
  final String? avatarAsset;
  final int rating; // 1 to 5
  final DateTime date;
  final String serviceName;
  final String status; // 'Completed'
  final String feedback;
  final bool isVerifiedCustomer;

  const ProviderCustomerReview({
    required this.id,
    required this.completedJobId,
    required this.providerId,
    required this.customerName,
    required this.initials,
    this.avatarAsset,
    required this.rating,
    required this.date,
    required this.serviceName,
    this.status = 'Completed',
    required this.feedback,
    this.isVerifiedCustomer = true,
  });

  /// Formatted date string, e.g. "18 November 2026".
  String get formattedDate {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

/// In-memory store for Provider Ratings & Reviews.
///
/// Follows NearFix Provider review workflow rules:
/// - Only previously completed jobs with customer reviews are eligible.
/// - Unreviewed jobs, new requests, accepted requests, and active jobs are excluded.
/// - Calculates overall rating, total reviews, and star breakdown from the single data source.
class DemoReviewsStore {
  static const String currentProviderId = 'provider_rahul';

  static List<ProviderCustomerReview> _reviews = _generateInitialDataset();

  /// Returns unmodifiable list of eligible completed customer reviews for the current provider.
  /// Live (backend) reviews and summary. When set, they replace the demo
  /// dataset so the dashboard and Ratings & Reviews screen show the same
  /// real numbers.
  static List<ProviderCustomerReview>? _liveReviews;
  static double? _liveAverage;
  static int? _liveTotal;
  static Map<int, int>? _liveStarCounts;

  /// Notifies listeners when live reviews are loaded.
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  /// Loads the signed-in provider's published reviews and rating summary
  /// from the backend.
  static Future<void> syncFromBackend(NearFixProviderApiRepository api) async {
    final coverage = await api.getMyServiceCoverage();
    final providerId = coverage['providerId']?.toString() ?? '';
    if (providerId.isEmpty) return;
    final data = await api.getProviderReviews(providerId);
    final summary = data['summary'] is Map
        ? Map<String, dynamic>.from(data['summary'] as Map)
        : const <String, dynamic>{};
    final page = data['reviews'] is Map
        ? Map<String, dynamic>.from(data['reviews'] as Map)
        : const <String, dynamic>{};
    final items = page['items'] is List ? page['items'] as List : const [];
    _liveReviews = items.whereType<Map>().map((raw) {
      final row = Map<String, dynamic>.from(raw);
      final date = DateTime.tryParse(
            (row['publishedAtUtc'] ?? row['submittedAtUtc'])?.toString() ?? '',
          )?.toLocal() ??
          DateTime.now();
      return ProviderCustomerReview(
        id: row['ratingId']?.toString() ?? '',
        completedJobId: row['jobId']?.toString() ?? '',
        providerId: providerId,
        customerName: 'Customer',
        initials: 'C',
        rating: (row['stars'] as num?)?.toInt() ?? 0,
        date: date,
        serviceName: 'NearFix Service',
        feedback: row['reviewText']?.toString() ?? '',
      );
    }).toList();
    _liveAverage = (summary['averageRating'] as num?)?.toDouble() ?? 0.0;
    _liveTotal = (summary['publishedCount'] as num?)?.toInt() ?? 0;
    _liveStarCounts = {
      1: (summary['oneStar'] as num?)?.toInt() ?? 0,
      2: (summary['twoStars'] as num?)?.toInt() ?? 0,
      3: (summary['threeStars'] as num?)?.toInt() ?? 0,
      4: (summary['fourStars'] as num?)?.toInt() ?? 0,
      5: (summary['fiveStars'] as num?)?.toInt() ?? 0,
    };
    notifier.value++;
  }

  static List<ProviderCustomerReview> get reviews => _liveReviews != null
      ? List.unmodifiable(_liveReviews!)
      : !BookingRepository.isDemoMode
      ? const <ProviderCustomerReview>[]
      : List.unmodifiable(
        _reviews.where(
          (r) =>
              r.providerId == currentProviderId &&
              r.status == 'Completed' &&
              r.completedJobId.isNotEmpty,
        ),
      );

  /// Total count of eligible reviews.
  static int get totalReviews => _liveTotal ?? reviews.length;

  /// Overall average rating calculated from the dataset, rounded to 1 decimal place.
  static double get averageRating {
    if (_liveAverage != null) return _liveAverage!;
    final list = reviews;
    if (list.isEmpty) return 0.0;
    final sum = list.fold<int>(0, (prev, r) => prev + r.rating);
    return sum / list.length;
  }

  /// Count of reviews for a given star tier (1 to 5).
  static int countForStar(int star) {
    final live = _liveStarCounts;
    if (live != null) return live[star] ?? 0;
    return reviews.where((r) => r.rating == star).length;
  }

  /// Fraction of total reviews for a given star tier (0.0 to 1.0).
  static double fractionForStar(int star) {
    if (totalReviews == 0) return 0.0;
    return countForStar(star) / totalReviews;
  }

  /// Adds a new verified customer review for a completed job.
  /// Follows the strict workflow rules: only completed jobs for this provider.
  static bool addCustomerReview(ProviderCustomerReview review) {
    if (review.providerId != currentProviderId) return false;
    if (review.status != 'Completed') return false;
    if (review.completedJobId.isEmpty) return false;
    _reviews.insert(0, review);
    return true;
  }

  /// Resets demo reviews back to initial 120 reviews.
  static void reset() {
    _liveReviews = null;
    _liveAverage = null;
    _liveTotal = null;
    _liveStarCounts = null;
    _reviews = _generateInitialDataset();
  }

  /// Builds the 120 simulated historical reviews matching:
  /// - 5 Stars: 102 reviews
  /// - 4 Stars: 12 reviews
  /// - 3 Stars: 6 reviews
  /// - 2 Stars: 0 reviews
  /// - 1 Star: 0 reviews
  /// Total: 120 reviews | Overall Average: 4.8 / 5.
  static List<ProviderCustomerReview> _generateInitialDataset() {
    final list = <ProviderCustomerReview>[
      // 1. Five primary historical sample reviews specified by requirements:
      ProviderCustomerReview(
        id: 'rev_hist_001',
        completedJobId: 'job_comp_101',
        providerId: currentProviderId,
        customerName: 'Arun Kumar',
        initials: 'AK',
        rating: 5,
        date: DateTime(2026, 11, 18, 14, 30),
        serviceName: 'Ceiling Fan Repair',
        status: 'Completed',
        feedback:
            'Excellent service. My ceiling fan is working perfectly now.',
      ),
      ProviderCustomerReview(
        id: 'rev_hist_002',
        completedJobId: 'job_comp_102',
        providerId: currentProviderId,
        customerName: 'Priya S.',
        initials: 'PS',
        rating: 5,
        date: DateTime(2026, 11, 15, 10, 15),
        serviceName: 'Water Pipe Replacement',
        status: 'Completed',
        feedback:
            'Very professional. Completed the work on time and cleaned the area.',
      ),
      ProviderCustomerReview(
        id: 'rev_hist_003',
        completedJobId: 'job_comp_103',
        providerId: currentProviderId,
        customerName: 'Mohamed Rizwan',
        initials: 'MR',
        rating: 4,
        date: DateTime(2026, 11, 12, 16, 45),
        serviceName: 'Electrical Socket Repair',
        status: 'Completed',
        feedback:
            'Good service and reasonable charges. Happy with the work.',
      ),
      ProviderCustomerReview(
        id: 'rev_hist_004',
        completedJobId: 'job_comp_104',
        providerId: currentProviderId,
        customerName: 'Nirosha Perera',
        initials: 'NP',
        rating: 5,
        date: DateTime(2026, 11, 8, 11, 20),
        serviceName: 'Bathroom Leakage Repair',
        status: 'Completed',
        feedback:
            'Fixed the leakage completely. Highly recommended.',
      ),
      ProviderCustomerReview(
        id: 'rev_hist_005',
        completedJobId: 'job_comp_105',
        providerId: currentProviderId,
        customerName: 'Karthik R.',
        initials: 'KR',
        rating: 5,
        date: DateTime(2026, 11, 4, 9, 30),
        serviceName: 'Refrigerator Repair',
        status: 'Completed',
        feedback:
            'Quick response and excellent repair service.',
      ),
    ];

    // Seed data pools for the remaining 115 simulated completed jobs
    final customerPool = [
      ('Sunil Shantha', 'SS'),
      ('Kasun Silva', 'KS'),
      ('Fathima Farook', 'FF'),
      ('Dinesh Fernando', 'DF'),
      ('Anura Jayasinghe', 'AJ'),
      ('Malini Wickramasinghe', 'MW'),
      ('Suresh Babu', 'SB'),
      ('Thilini De Silva', 'TD'),
      ('Roshan Bandara', 'RB'),
      ('Dilani Senaratne', 'DS'),
      ('Chathura Gunawardena', 'CG'),
      ('Ayesha Weerasinghe', 'AW'),
      ('Kavinda Ranasinghe', 'KR'),
      ('Nadeesha Alwis', 'NA'),
      ('Nuwan Kulatunga', 'NK'),
      ('Shalini Mendis', 'SM'),
      ('Rukshan Abeysekera', 'RA'),
      ('Pooja Nair', 'PN'),
      ('Vimalanathan K.', 'VK'),
      ('Sanduni Dissanayake', 'SD'),
      ('Harsha Karunaratne', 'HK'),
      ('Lakmali Fonseka', 'LF'),
      ('Pradeep Kumara', 'PK'),
      ('Nimanthi Rathnayake', 'NR'),
      ('Gayan Jayawardena', 'GJ'),
    ];

    final servicePool = [
      'Ceiling Fan Installation',
      'Tap Leak Repair',
      'Main Switchboard Fix',
      'AC Filter Cleaning',
      'Washing Machine Sensor Fix',
      'Kitchen Sink Unclogging',
      'Door Hinge Replacement',
      'LED Panel Setup',
      'Water Pump Servicing',
      'Geyser Thermostat Repair',
      'Circuit Breaker Replacement',
      'Bathroom Tile Grouting',
      'Microwave Oven Repair',
      'Outdoor Light Wiring',
      'Water Tank Valve Fix',
    ];

    final feedback5Pool = [
      'Very neat and prompt work. Highly satisfied with the result.',
      'Polite technician and clear pricing. Arrived exactly on time.',
      'Repaired without any hassle. Everything is functioning properly.',
      'Super quick fix and very professional approach.',
      'Great attention to detail and honest recommendations.',
      'Prompt response and quality workmanship throughout.',
      'Cleaned up after the repair and tested twice before leaving.',
      'Excellent service as always. Will call again if needed.',
    ];

    final feedback4Pool = [
      'Good work done. Arrived slightly late but finished quickly.',
      'Satisfactory repair, reasonable pricing for the materials.',
      'Did a solid job, resolved the issue well.',
      'Professional service, took a bit of time to diagnose but fixed.',
      'Good communication and neat work.',
    ];

    final feedback3Pool = [
      'Job completed, but took longer than originally quoted.',
      'Service was acceptable. Had to follow up once on parts.',
      'Fair service, works fine now though scheduling was slightly delayed.',
      'Average experience, the issue was fixed eventually.',
      'Work was done, but technician arrived late due to traffic.',
      'Reasonable work, communication could have been slightly clearer.',
    ];

    // We need:
    // 98 additional 5-star reviews (total 102)
    // 11 additional 4-star reviews (total 12)
    // 6 additional 3-star reviews (total 6)
    // Total remaining = 115 reviews

    // Assign ratings distribution deterministically across indices 0..114:
    // Place the 6 3-stars at indices [15, 35, 55, 75, 95, 110]
    final threeStarIndices = {15, 35, 55, 75, 95, 110};
    // Place the 11 4-stars at indices [5, 12, 22, 32, 45, 58, 68, 80, 88, 100, 108]
    final fourStarIndices = {5, 12, 22, 32, 45, 58, 68, 80, 88, 100, 108};

    var baseDate = DateTime(2026, 11, 2, 15, 0);

    for (var i = 0; i < 115; i++) {
      final cust = customerPool[i % customerPool.length];
      final serv = servicePool[i % servicePool.length];
      final date = baseDate.subtract(Duration(days: i * 2, hours: (i * 3) % 12));

      int rating;
      String feedback;
      if (threeStarIndices.contains(i)) {
        rating = 3;
        feedback = feedback3Pool[i % feedback3Pool.length];
      } else if (fourStarIndices.contains(i)) {
        rating = 4;
        feedback = feedback4Pool[i % feedback4Pool.length];
      } else {
        rating = 5;
        feedback = feedback5Pool[i % feedback5Pool.length];
      }

      list.add(
        ProviderCustomerReview(
          id: 'rev_hist_${(i + 6).toString().padLeft(3, '0')}',
          completedJobId: 'job_comp_${106 + i}',
          providerId: currentProviderId,
          customerName: cust.$1,
          initials: cust.$2,
          rating: rating,
          date: date,
          serviceName: serv,
          status: 'Completed',
          feedback: feedback,
        ),
      );
    }

    return list;
  }
}
