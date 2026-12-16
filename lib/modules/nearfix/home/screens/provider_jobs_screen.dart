import 'package:flutter/material.dart';
import '../widgets/nearfix_phone_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aran/l10n/nearfix_localizations.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/repositories/live_booking_poller.dart';
import '../../bookings/repositories/live_provider_job_repository.dart';
import '../../bookings/screens/job_details_screen.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_service_icons.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import '../widgets/provider_bottom_nav_bar.dart';

/// Enum defining the 5 interactive filter tabs on the My Jobs screen.
enum JobFilter { all, confirmed, inProgress, completed, cancelled }

/// Provider Jobs Screen displaying jobs with 5 dynamic filter tabs:
/// - All
/// - Confirmed
/// - In Progress
/// - Completed
/// - Cancelled
///
/// When accessed via Active Jobs card (`initialShowActive = true`), it inspects
/// the provider's current active booking and selects the matching status filter
/// (`Confirmed` or `In Progress`), or displays the active-jobs empty state if
/// none exists. Tapping any filter tab switches independently to that filter.
class ProviderJobsScreen extends StatefulWidget {
  final bool initialShowActive;
  final bool showBottomNav;
  final String providerId;

  const ProviderJobsScreen({
    super.key,
    this.initialShowActive = false,
    this.showBottomNav = false,
    this.providerId = 'ravi_ac_01',
  });

  @override
  State<ProviderJobsScreen> createState() => _ProviderJobsScreenState();
}

class _ProviderJobsScreenState extends State<ProviderJobsScreen> {
  late JobFilter? _selectedFilter;
  late bool _followActiveStatus;
  List<BookingModel> _liveBookings = const [];

  @override
  void initState() {
    super.initState();
    _followActiveStatus = widget.initialShowActive;
    _selectedFilter = widget.initialShowActive ? null : JobFilter.all;
    // New requests and customer steps show here without leaving the screen.
    _livePoller.start();
  }

  late final LiveBookingPoller _livePoller = LiveBookingPoller(_loadLiveJobs);

  @override
  void dispose() {
    _livePoller.stop();
    super.dispose();
  }

  Future<void> _loadLiveJobs() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return;
    }
    try {
      final api = container.read(nearFixBookingApiRepositoryProvider);
      final live = await loadLiveProviderJobs(
        api,
        container.read(nearFixProviderApiRepositoryProvider),
        quotations: container.read(nearFixQuotationApiRepositoryProvider),
      );
      if (!mounted) return;
      setState(() => _liveBookings = live);
    } catch (_) {
      // Unreachable backend: keep the last known jobs until the next refresh.
    }
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _onBottomNavTapped(int index) {
    if (index == 1) return; // Already on Jobs screen
    Navigator.of(context).pop();
  }

  DateTime _effectiveSortTimestamp(BookingModel booking) {
    switch (booking.status) {
      case BookingStatus.completed:
        return booking.completionDateTime ?? booking.scheduledDate;
      case BookingStatus.cancelled:
        return booking.cancellationDateTime ?? booking.scheduledDate;
      case BookingStatus.confirmed:
      case BookingStatus.pendingConfirmation:
      case BookingStatus.inProgress:
        return booking.scheduledDate;
    }
  }

  int _compareNewestFirst(BookingModel a, BookingModel b) {
    final primaryCmp = _effectiveSortTimestamp(b)
        .compareTo(_effectiveSortTimestamp(a));
    if (primaryCmp != 0) return primaryCmp;
    final schedCmp = b.scheduledDate.compareTo(a.scheduledDate);
    if (schedCmp != 0) return schedCmp;
    final createdCmp = b.createdAt.compareTo(a.createdAt);
    if (createdCmp != 0) return createdCmp;
    return b.id.compareTo(a.id);
  }

  List<BookingModel> _distinctProviderBookings() {
    final all = BookingRepository.isDemoMode
        ? BookingRepository.getAllBookings()
        : _liveBookings;

    // Deduplicate bookings by ID and scope to the assigned provider
    final seen = <String>{};
    final distinct = <BookingModel>[];
    for (final b in all) {
      // Live rows already belong to the signed-in provider; the id filter
      // only scopes the shared demo store.
      if (BookingRepository.isDemoMode && b.providerId != widget.providerId) {
        continue;
      }
      final key = b.id.trim().toLowerCase();
      if (!seen.contains(key)) {
        seen.add(key);
        distinct.add(b);
      }
    }
    return distinct;
  }

  BookingModel? _currentActiveBooking(List<BookingModel> distinct) {
    final active =
        distinct
            .where(
              (b) =>
                  b.status == BookingStatus.confirmed ||
                  b.status == BookingStatus.pendingConfirmation ||
                  b.status == BookingStatus.inProgress,
            )
            .toList()
          ..sort(_compareNewestFirst);
    if (active.isEmpty) return null;
    for (final b in active) {
      if (b.status == BookingStatus.inProgress) return b;
    }
    return active.first;
  }

  JobFilter? _resolveSelectedFilter(List<BookingModel> distinct) {
    if (!_followActiveStatus) {
      return _selectedFilter ?? JobFilter.all;
    }
    final activeBooking = _currentActiveBooking(distinct);
    if (activeBooking == null) {
      return null;
    }
    if (activeBooking.status == BookingStatus.inProgress) {
      return JobFilter.inProgress;
    }
    return JobFilter.confirmed;
  }

  List<BookingModel> _getFilteredBookings(
    List<BookingModel> distinct,
    JobFilter? resolvedFilter,
  ) {
    if (resolvedFilter == null) {
      return const [];
    }

    switch (resolvedFilter) {
      case JobFilter.all:
        final allSorted = List<BookingModel>.from(distinct)
          ..sort(_compareNewestFirst);
        return allSorted;
      case JobFilter.confirmed:
        final confirmed =
            distinct
                .where(
                  (b) =>
                      b.status == BookingStatus.confirmed ||
                      b.status == BookingStatus.pendingConfirmation,
                )
                .toList()
              ..sort(_compareNewestFirst);
        return confirmed;
      case JobFilter.inProgress:
        final inProgress =
            distinct.where((b) => b.status == BookingStatus.inProgress).toList()
              ..sort(_compareNewestFirst);
        return inProgress;
      case JobFilter.completed:
        final completed =
            distinct.where((b) => b.status == BookingStatus.completed).toList()
              ..sort(_compareNewestFirst);
        return completed;
      case JobFilter.cancelled:
        final cancelled =
            distinct.where((b) => b.status == BookingStatus.cancelled).toList()
              ..sort(_compareNewestFirst);
        return cancelled;
    }
  }

  void _openJobDetails(BuildContext context, BookingModel booking) {
    DemoRequest request;
    final existing = DemoRequest.findById(booking.id);
    if (existing != null) {
      request = existing.copyWith(
        isAccepted: true,
        location: booking.location,
        time: booking.timeSlot,
      );
    } else {
      final title = booking.serviceNames.isNotEmpty
          ? booking.serviceNames.first
          : booking.category;
      request = DemoRequest(
        id: booking.id,
        title: title,
        service: booking.category,
        badge: booking.status == BookingStatus.confirmed
            ? 'Confirmed'
            : (booking.status == BookingStatus.inProgress
                  ? 'In Progress'
                  : (booking.status == BookingStatus.completed
                        ? 'Completed'
                        : 'Cancelled')),
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: NearFixPalette.vividOrange,
        location: booking.location,
        time: booking.timeSlot,
        description:
            booking.otherServiceDescription ??
            '${booking.category} service appointment.',
        isAccepted: true,
      );
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => JobDetailsScreen(request: request, booking: booking),
      ),
    );
  }

  Widget _buildFilterTab({
    required JobFilter filter,
    required String label,
    required JobFilter? resolvedFilter,
  }) {
    final bool isSelected = resolvedFilter == filter;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        key: Key('jobs_filter_tab_${filter.name}'),
        onTap: () {
          setState(() {
            _followActiveStatus = false;
            _selectedFilter = filter;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? NearFixPalette.vividOrange : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? NearFixPalette.vividOrange
                  : const Color(0xFFE2E8F0),
              width: 1,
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
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BookingStatus status, NearFixLocalizations l10n) {
    Color bg;
    Color border;
    Color text;
    String label;
    IconData icon;

    switch (status) {
      case BookingStatus.confirmed:
      case BookingStatus.pendingConfirmation:
        bg = const Color(0xFFFFF3E6);
        border = const Color(0xFFFED7AA);
        text = const Color(0xFFEA580C);
        label = l10n.statusConfirmed;
        icon = Icons.check_circle_rounded;
        break;
      case BookingStatus.inProgress:
        bg = const Color(0xFFEFF6FF);
        border = const Color(0xFFBFDBFE);
        text = const Color(0xFF2563EB);
        label = l10n.statusInProgress;
        icon = Icons.hourglass_top_rounded;
        break;
      case BookingStatus.completed:
        bg = const Color(0xFFF0FDF4);
        border = const Color(0xFFBBF7D0);
        text = const Color(0xFF16A34A);
        label = l10n.statusCompleted;
        icon = Icons.task_alt_rounded;
        break;
      case BookingStatus.cancelled:
        bg = const Color(0xFFFEF2F2);
        border = const Color(0xFFFECACA);
        text = const Color(0xFFDC2626);
        label = l10n.statusCancelled;
        icon = Icons.cancel_outlined;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: text),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(
    BuildContext context,
    BookingModel booking,
    NearFixLocalizations l10n,
  ) {
    final title = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;
    final icon = NearFixServiceIcons.getServiceIcon(title);
    final hasTime = booking.timeSlot.trim().isNotEmpty;
    final displaySchedule = booking.timeSlot.replaceAll(';', ',');

    return Container(
      key: Key('job_card_${booking.id}'),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Service Icon, Title, Category, Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Circular light-orange container with service-specific icon
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: NearFixPalette.peachCream,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: NearFixPalette.vividOrange),
              ),
              const SizedBox(width: 12),

              // Title and Category
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      booking.category,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Status Badge with overflow protection for long translations
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: _buildStatusBadge(booking.status, l10n),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Scheduled Date / Time
          if (hasTime) ...[
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 15,
                  color: NearFixPalette.slate,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    displaySchedule,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Location
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: NearFixPalette.slate,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  booking.location,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: NearFixPalette.slate,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Full-width orange "View Details" button
          Semantics(
            button: true,
            label: '${l10n.viewDetails} $title',
            child: GestureDetector(
              key: Key('view_details_btn_${booking.id}'),
              onTap: () => _openJobDetails(context, booking),
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [NearFixPalette.vividOrange, NearFixPalette.gold],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: NearFixPalette.vividOrange.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    l10n.viewDetails,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    NearFixLocalizations l10n,
    JobFilter? resolvedFilter,
  ) {
    String message;
    if (_followActiveStatus && resolvedFilter == null) {
      message = 'No active jobs';
    } else {
      switch (resolvedFilter ?? JobFilter.all) {
        case JobFilter.all:
          message = l10n.noJobsAll;
          break;
        case JobFilter.confirmed:
          message = l10n.noJobsConfirmed;
          break;
        case JobFilter.inProgress:
          message = l10n.noJobsInProgress;
          break;
        case JobFilter.completed:
          message = l10n.noJobsCompleted;
          break;
        case JobFilter.cancelled:
          message = l10n.noJobsCancelled;
          break;
      }
    }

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
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: NearFixPalette.peachCream,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_outlined,
              size: 30,
              color: NearFixPalette.vividOrange,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: NearFixPalette.navy,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      NearFixPhoneFrame(child: Builder(builder: _buildScreen));

  Widget _buildScreen(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return Scaffold(
      backgroundColor: NearFixPalette.offWhite,
      bottomNavigationBar: widget.showBottomNav
          ? ProviderBottomNavBar(
              selectedIndex: 1,
              onTabSelected: _onBottomNavTapped,
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar: Circular Back Button & Centered "My Jobs" Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Semantics(
                    label: l10n.back,
                    button: true,
                    child: NearFixTapSpotlightTarget(
                      isCircle: true,
                      isNavigation: true,
                      onTap: () => _handleBack(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: NearFixPalette.vividOrange.withValues(
                              alpha: 0.6,
                            ),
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
                      child: Text(
                        l10n.myJobs,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: NearFixPalette.navy,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),

            // Reactive Filter Tabs + Bookings List bound to BookingRepository
            Expanded(
              child: AnimatedBuilder(
                animation: BookingRepository.bookingsNotifier,
                builder: (context, _) {
                  final distinct = _distinctProviderBookings();
                  final resolvedFilter = _resolveSelectedFilter(distinct);
                  final activeCount = BookingRepository.isDemoMode
                      ? BookingRepository.activeBookingCountForProvider(
                          widget.providerId,
                        )
                      : distinct
                            .where(
                              (booking) =>
                                  booking.status == BookingStatus.confirmed ||
                                  booking.status == BookingStatus.inProgress,
                            )
                            .length;
                  final bookings = _getFilteredBookings(
                    distinct,
                    resolvedFilter,
                  );

                  return Column(
                    children: [
                      // Horizontally Scrollable 5 Filter Tabs
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              _buildFilterTab(
                                filter: JobFilter.all,
                                label: l10n.filterAll,
                                resolvedFilter: resolvedFilter,
                              ),
                              const SizedBox(width: 8),
                              _buildFilterTab(
                                filter: JobFilter.confirmed,
                                label: l10n.filterConfirmed,
                                resolvedFilter: resolvedFilter,
                              ),
                              const SizedBox(width: 8),
                              _buildFilterTab(
                                filter: JobFilter.inProgress,
                                label: l10n.filterInProgress,
                                resolvedFilter: resolvedFilter,
                              ),
                              const SizedBox(width: 8),
                              _buildFilterTab(
                                filter: JobFilter.completed,
                                label: l10n.filterCompleted,
                                resolvedFilter: resolvedFilter,
                              ),
                              const SizedBox(width: 8),
                              _buildFilterTab(
                                filter: JobFilter.cancelled,
                                label: l10n.filterCancelled,
                                resolvedFilter: resolvedFilter,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (activeCount > 0)
                        Container(
                          key: const Key('provider_jobs_active_booking_banner'),
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E6),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFFED7AA),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: NearFixPalette.peachCream,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.lock_rounded,
                                    color: NearFixPalette.vividOrange,
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  activeCount == 1
                                      ? 'You have 1 active booking. Complete it to accept another request.'
                                      : 'You have $activeCount active bookings. Complete them to accept another request.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF9A3412),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: bookings.isEmpty
                            ? SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  10,
                                  20,
                                  20,
                                ),
                                child: _buildEmptyState(l10n, resolvedFilter),
                              )
                            : SingleChildScrollView(
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  20,
                                ),
                                child: Column(
                                  children: bookings
                                      .map(
                                        (b) => _buildJobCard(context, b, l10n),
                                      )
                                      .toList(),
                                ),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
