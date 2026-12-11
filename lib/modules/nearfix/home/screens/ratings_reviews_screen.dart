import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../models/demo_review.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';

enum ReviewSortOption {
  mostRecent,
  oldestFirst,
  highestRating,
  lowestRating,
}

/// Screen: NearFix Provider Ratings & Reviews
///
/// Follows existing NearFix Provider UI conventions:
/// - Off-white background, dark navy typography, orange-gold accents.
/// - Rounded white cards with consistent shadows and spacing.
/// - Symmetrical top bar with circular back button returning to Provider Home Dashboard.
/// - Dynamic rating summary calculated from DemoReviewsStore (single source of truth).
/// - Comprehensive star filtering (All, 5, 4, 3, 2, 1 Stars) and sorting options.
/// - Pagination ("Load More Reviews") with live "Showing X of Y reviews" counter.
/// - Empty and filtered states with a "Clear Filter" action.
/// - Full English and Tamil localization support.
class RatingsReviewsScreen extends StatefulWidget {
  const RatingsReviewsScreen({super.key});

  @override
  State<RatingsReviewsScreen> createState() => _RatingsReviewsScreenState();
}

class _RatingsReviewsScreenState extends State<RatingsReviewsScreen> {
  int? _selectedStarFilter; // null means 'All'
  ReviewSortOption _sortOption = ReviewSortOption.mostRecent;
  int _displayedCount = 5;

  @override
  void initState() {
    super.initState();
    DemoReviewsStore.notifier.addListener(_onReviewsChanged);
    _loadLiveReviews();
  }

  @override
  void dispose() {
    DemoReviewsStore.notifier.removeListener(_onReviewsChanged);
    super.dispose();
  }

  void _onReviewsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadLiveReviews() async {
    if (BookingRepository.isDemoMode) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await DemoReviewsStore.syncFromBackend(
        container.read(nearFixProviderApiRepositoryProvider),
      );
    } catch (_) {
      // Keep the screen usable if reviews cannot be loaded.
    }
  }

  List<ProviderCustomerReview> _getFilteredAndSortedReviews() {
    final all = DemoReviewsStore.reviews;
    // 1. Filter by selected star tier
    final filtered = _selectedStarFilter == null
        ? all.toList()
        : all.where((r) => r.rating == _selectedStarFilter).toList();

    // 2. Sort according to selected sort option
    switch (_sortOption) {
      case ReviewSortOption.mostRecent:
        filtered.sort((a, b) => b.date.compareTo(a.date));
        break;
      case ReviewSortOption.oldestFirst:
        filtered.sort((a, b) => a.date.compareTo(b.date));
        break;
      case ReviewSortOption.highestRating:
        filtered.sort((a, b) {
          final cmp = b.rating.compareTo(a.rating);
          if (cmp != 0) return cmp;
          return b.date.compareTo(a.date);
        });
        break;
      case ReviewSortOption.lowestRating:
        filtered.sort((a, b) {
          final cmp = a.rating.compareTo(b.rating);
          if (cmp != 0) return cmp;
          return b.date.compareTo(a.date);
        });
        break;
    }
    return filtered;
  }

  void _onFilterSelected(int? stars) {
    if (_selectedStarFilter == stars) return;
    setState(() {
      _selectedStarFilter = stars;
      _displayedCount = 5;
    });
  }

  void _onSortSelected(ReviewSortOption option) {
    if (_sortOption == option) return;
    setState(() {
      _sortOption = option;
      _displayedCount = 5;
    });
  }

  void _loadMore() {
    setState(() {
      _displayedCount += 5;
    });
  }

  void _clearFilter() {
    setState(() {
      _selectedStarFilter = null;
      _displayedCount = 5;
    });
  }

  String _getSortOptionLabel(
    ReviewSortOption option,
    NearFixLocalizations l10n,
  ) {
    switch (option) {
      case ReviewSortOption.mostRecent:
        return l10n.mostRecent;
      case ReviewSortOption.oldestFirst:
        return l10n.oldestFirst;
      case ReviewSortOption.highestRating:
        return l10n.highestRating;
      case ReviewSortOption.lowestRating:
        return l10n.lowestRating;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    final allReviews = DemoReviewsStore.reviews;
    final filteredReviews = _getFilteredAndSortedReviews();
    final visibleCount = math.min(_displayedCount, filteredReviews.length);
    final visibleReviews = filteredReviews.take(visibleCount).toList();

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: SafeArea(
          child: Column(
            children: [
              // 1. Top Bar: Symmetrical Circular Back Button & Title
              _buildTopBar(context, l10n),

              // 2. Scrollable Body
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Overall Rating Summary Card
                      _buildOverallSummaryCard(context, l10n),
                      const SizedBox(height: 20),

                      // Customer Reviews Section Header + Sort Menu
                      _buildReviewsHeaderAndSort(context, l10n),
                      const SizedBox(height: 14),

                      // Working Star Filters
                      _buildStarFilterChips(context, l10n),
                      const SizedBox(height: 18),

                      // Reviews List, Empty State, or Filtered Empty State
                      if (allReviews.isEmpty)
                        _buildEmptyAllReviewsState(context, l10n)
                      else if (filteredReviews.isEmpty)
                        _buildFilteredEmptyState(context, l10n)
                      else ...[
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: visibleReviews.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            return _buildReviewCard(
                              context,
                              visibleReviews[index],
                              l10n,
                            );
                          },
                        ),
                        const SizedBox(height: 18),

                        // Live "Showing X of Y reviews" counter
                        Center(
                          child: Text(
                            l10n.showingReviewsCount(
                              visibleCount,
                              filteredReviews.length,
                            ),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: NearFixPalette.slate,
                            ),
                          ),
                        ),

                        // Load More Reviews Button (hidden when all items displayed)
                        if (visibleCount < filteredReviews.length) ...[
                          const SizedBox(height: 12),
                          _buildLoadMoreButton(context, l10n),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Top Bar with symmetrical layout and circular back button
  Widget _buildTopBar(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: NearFixPalette.vividOrange.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: NearFixPalette.navy,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.ratingsAndReviews,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 40), // Balance back button
        ],
      ),
    );
  }

  /// Overall Rating Summary Card with 4.8 / 5, 5-star row, and horizontal breakdown bars
  Widget _buildOverallSummaryCard(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    final total = DemoReviewsStore.totalReviews;
    final avg = DemoReviewsStore.averageRating;
    final avgString = avg.toStringAsFixed(1);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Large Numeric Rating
              Flexible(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      avgString,
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: NearFixPalette.navy,
                        height: 1.0,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildStarsRow(avg.round(), size: 18),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${l10n.overallRating}: $avgString / 5',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: NearFixPalette.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.totalReviewsText(total),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: NearFixPalette.slate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Rating Breakdown Horizontal Bars (5 to 1 Star)
              Flexible(
                flex: 5,
                child: Column(
                  children: [
                    for (var star = 5; star >= 1; star--)
                      _buildBreakdownRow(star, l10n),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Single breakdown row: Star Label -> Horizontal Progress Bar -> Review Count
  Widget _buildBreakdownRow(int star, NearFixLocalizations l10n) {
    final count = DemoReviewsStore.countForStar(star);
    final fraction = DemoReviewsStore.fractionForStar(star);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$star',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.navy,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.star_rounded,
                  size: 13,
                  color: Color(0xFFF59E0B),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: fraction.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFEA580C),
                        Color(0xFFF59E0B),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 24,
            child: Text(
              '$count',
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: NearFixPalette.slate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Section Header and Sort dropdown
  Widget _buildReviewsHeaderAndSort(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            l10n.customerReviews,
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: NearFixPalette.navy,
              letterSpacing: -0.3,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<ReviewSortOption>(
          initialValue: _sortOption,
          onSelected: _onSortSelected,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: NearFixPalette.white,
          elevation: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: NearFixPalette.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.sort_rounded,
                  size: 16,
                  color: NearFixPalette.vividOrange,
                ),
                const SizedBox(width: 4),
                Text(
                  _getSortOptionLabel(_sortOption, l10n),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.navy,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: NearFixPalette.slate,
                ),
              ],
            ),
          ),
          itemBuilder: (context) => [
            for (final option in ReviewSortOption.values)
              PopupMenuItem(
                value: option,
                child: Text(
                  _getSortOptionLabel(option, l10n),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: _sortOption == option
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: _sortOption == option
                        ? NearFixPalette.vividOrange
                        : NearFixPalette.navy,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Star Filter Chips (All, 5 Stars, 4 Stars, 3 Stars, 2 Stars, 1 Star)
  Widget _buildStarFilterChips(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: l10n.all,
            isSelected: _selectedStarFilter == null,
            onTap: () => _onFilterSelected(null),
          ),
          const SizedBox(width: 6),
          for (var star = 5; star >= 1; star--) ...[
            _buildFilterChip(
              label: l10n.starsCount(star),
              isSelected: _selectedStarFilter == star,
              onTap: () => _onFilterSelected(star),
            ),
            if (star > 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return NearFixTapSpotlightTarget(
      borderRadius: 20,
      isNavigation: false,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? NearFixPalette.vividOrange
              : NearFixPalette.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? NearFixPalette.vividOrange
                : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: NearFixPalette.vividOrange.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : NearFixPalette.navy,
          ),
        ),
      ),
    );
  }

  /// Individual Customer Review Card
  Widget _buildReviewCard(
    BuildContext context,
    ProviderCustomerReview review,
    NearFixLocalizations l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer info, date & Green Completed Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Circular avatar with initials
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF7ED),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    review.initials,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.vividOrange,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Customer Name + Date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.customerName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: NearFixPalette.navy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      review.formattedDate,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ),
              ),

              // Green Completed Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 13,
                      color: Color(0xFF16A34A),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.completed,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF16A34A),
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Star Rating Row
          _buildStarsRow(review.rating, size: 16),
          const SizedBox(height: 8),

          // Previously completed service name pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: NearFixPalette.offWhite,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.build_rounded,
                  size: 12,
                  color: NearFixPalette.slate,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    review.serviceName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Customer Feedback
          Text(
            review.feedback,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: NearFixPalette.navy,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Row of star icons (gold/orange)
  Widget _buildStarsRow(int count, {double size = 18}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= count ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i <= count
                ? const Color(0xFFF59E0B)
                : const Color(0xFFCBD5E1),
          ),
      ],
    );
  }

  /// Empty state when no reviews exist in the system at all
  Widget _buildEmptyAllReviewsState(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF7ED),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.rate_review_outlined,
                size: 32,
                color: NearFixPalette.vividOrange,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.noReviewsYet,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: NearFixPalette.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.noReviewsYetSubtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: NearFixPalette.slate,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Empty state when a selected star filter yields 0 reviews
  Widget _buildFilteredEmptyState(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_outline_rounded,
            size: 40,
            color: NearFixPalette.slate,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.noReviewsFoundForRating,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: NearFixPalette.navy,
            ),
          ),
          const SizedBox(height: 16),
          NearFixTapSpotlightTarget(
            borderRadius: 20,
            isNavigation: false,
            onTap: _clearFilter,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: NearFixPalette.vividOrange,
                  width: 1.5,
                ),
              ),
              child: Text(
                l10n.clearFilter,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Load More Reviews Button
  Widget _buildLoadMoreButton(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return NearFixTapSpotlightTarget(
      borderRadius: 24,
      isNavigation: false,
      onTap: _loadMore,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: NearFixPalette.white,
          border: Border.all(
            color: NearFixPalette.vividOrange,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Text(
            l10n.loadMoreReviews,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: NearFixPalette.navy,
            ),
          ),
        ),
      ),
    );
  }
}
