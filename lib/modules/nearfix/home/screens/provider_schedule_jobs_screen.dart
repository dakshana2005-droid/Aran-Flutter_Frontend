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
import '../../earnings/screens/earning_screen.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_service_icons.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import '../widgets/provider_bottom_nav_bar.dart';
import '../widgets/provider_dashboard_route.dart';
import 'provider_profile_screen.dart';

/// Interactive tabs for the schedule jobs screen.
enum ScheduleTab { schedule, history }

/// Dedicated Jobs screen accessed via the bottom navigation bar (Tab 1).
///
/// Focuses on:
/// - Job scheduling
/// - Calendar management (weekly Monday-Sunday, Sri Lanka dynamic dates)
/// - Search (service name, location, booking status)
/// - Job history (completed & cancelled)
///
/// Order of layout:
/// 1. My Jobs heading
/// 2. Subtitle: Manage your schedule and job history
/// 3. Search Jobs input field
/// 4. Job Calendar
/// 5. Schedule, Upcoming, and History tabs
/// 6. Dynamic job count
/// 7. Job cards
/// 8. Existing bottom navigation bar with Jobs selected (index 1)
class ProviderScheduleJobsScreen extends StatefulWidget {
  final bool showBottomNav;
  final String providerId;
  final ScheduleTab initialTab;

  const ProviderScheduleJobsScreen({
    super.key,
    this.showBottomNav = true,
    this.providerId = 'ravi_ac_01',
    this.initialTab = ScheduleTab.schedule,
  });

  @override
  State<ProviderScheduleJobsScreen> createState() =>
      _ProviderScheduleJobsScreenState();
}

class _ProviderScheduleJobsScreenState
    extends State<ProviderScheduleJobsScreen> {
  final TextEditingController _searchController = TextEditingController();
  late DateTime _currentWeekAnchor;
  late DateTime _selectedDate;
  late ScheduleTab _selectedTab;
  String _searchQuery = '';
  List<BookingModel> _liveBookings = const [];

  @override
  void initState() {
    super.initState();
    final slNow = BookingRepository.getSriLankaNow();
    _currentWeekAnchor = slNow;
    _selectedDate = DateTime(slNow.year, slNow.month, slNow.day);
    _selectedTab = widget.initialTab;
    // New requests and customer steps show here without leaving the screen.
    _livePoller.start();
  }

  late final LiveBookingPoller _livePoller = LiveBookingPoller(_loadLiveJobs);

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

  @override
  void dispose() {
    _livePoller.stop();
    _searchController.dispose();
    super.dispose();
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  DateTime _getMondayOfWeek(DateTime anchor) {
    return DateTime(
      anchor.year,
      anchor.month,
      anchor.day,
    ).subtract(Duration(days: anchor.weekday - 1));
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }

  void _selectToday() {
    final slNow = BookingRepository.getSriLankaNow();
    setState(() {
      _currentWeekAnchor = slNow;
      _selectedDate = DateTime(slNow.year, slNow.month, slNow.day);
      _selectedTab = ScheduleTab.schedule;
    });
  }

  void _goToPreviousWeek() {
    setState(() {
      _currentWeekAnchor = _currentWeekAnchor.subtract(const Duration(days: 7));
      _selectedDate = _selectedDate.subtract(const Duration(days: 7));
    });
  }

  void _goToNextWeek() {
    setState(() {
      _currentWeekAnchor = _currentWeekAnchor.add(const Duration(days: 7));
      _selectedDate = _selectedDate.add(const Duration(days: 7));
    });
  }

  void _onBottomNavTapped(int index) {
    if (index == 1) return; // Already on Jobs screen
    if (index == 0) {
      ProviderDashboardRoute.popTo(context);
      return;
    }
    Widget targetScreen;
    if (index == 2) {
      targetScreen = const EarningScreen(showBottomNav: true);
    } else if (index == 3) {
      targetScreen = const ProviderProfileScreen(showBottomNav: true);
    } else {
      return;
    }
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => targetScreen));
  }

  List<BookingModel> _getDistinctBookings() {
    final all = BookingRepository.isDemoMode
        ? BookingRepository.getAllBookings()
        : _liveBookings;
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

  List<BookingModel> _getJobsForTab(ScheduleTab tab, DateTime slNow) {
    final distinct = _getDistinctBookings();

    switch (tab) {
      case ScheduleTab.schedule:
        return distinct
            .where(
              (b) =>
                  (b.status == BookingStatus.confirmed ||
                      b.status == BookingStatus.inProgress) &&
                  _isSameDate(b.scheduledDate, _selectedDate),
            )
            .toList();

      case ScheduleTab.history:
        // Completed and cancelled jobs ordered by completion/cancellation timestamp (newest first)
        final history = distinct
            .where(
              (b) =>
                  b.status == BookingStatus.completed ||
                  b.status == BookingStatus.cancelled,
            )
            .toList();
        history.sort((a, b) {
          final timeA = a.status == BookingStatus.completed
              ? (a.completionDateTime ?? a.scheduledDate)
              : (a.cancellationDateTime ?? a.scheduledDate);
          final timeB = b.status == BookingStatus.completed
              ? (b.completionDateTime ?? b.scheduledDate)
              : (b.cancellationDateTime ?? b.scheduledDate);
          final primaryCmp = timeB.compareTo(timeA);
          if (primaryCmp != 0) return primaryCmp;
          final schedCmp = b.scheduledDate.compareTo(a.scheduledDate);
          if (schedCmp != 0) return schedCmp;
          final createdCmp = b.createdAt.compareTo(a.createdAt);
          if (createdCmp != 0) return createdCmp;
          return b.id.compareTo(a.id);
        });
        return history;
    }
  }

  List<BookingModel> _filterByQuery(
    List<BookingModel> jobs,
    String query,
    NearFixLocalizations l10n,
  ) {
    if (query.trim().isEmpty) return jobs;
    final clean = query.trim().toLowerCase();

    return jobs.where((b) {
      final title = b.serviceNames.isNotEmpty
          ? b.serviceNames.join(' ').toLowerCase()
          : b.category.toLowerCase();
      final category = b.category.toLowerCase();
      final location = '${b.location} ${b.locationLabel}'.toLowerCase();

      String statusStr;
      switch (b.status) {
        case BookingStatus.confirmed:
        case BookingStatus.pendingConfirmation:
          statusStr = 'confirmed ${l10n.statusConfirmed}'.toLowerCase();
          break;
        case BookingStatus.inProgress:
          statusStr = 'in progress inprogress ${l10n.statusInProgress}'
              .toLowerCase();
          break;
        case BookingStatus.completed:
          statusStr = 'completed ${l10n.statusCompleted}'.toLowerCase();
          break;
        case BookingStatus.cancelled:
          statusStr = 'cancelled ${l10n.statusCancelled}'.toLowerCase();
          break;
      }

      return title.contains(clean) ||
          category.contains(clean) ||
          location.contains(clean) ||
          statusStr.contains(clean);
    }).toList();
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
        badgeColor: const Color(0xFFEA580C),
        location: booking.location,
        time: booking.timeSlot,
        description:
            booking.otherServiceDescription ?? 'Service booking #${booking.id}',
        isAccepted: true,
      );
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => JobDetailsScreen(request: request, booking: booking),
      ),
    );
  }

  String _getMonthYearHeader(DateTime date, NearFixLocalizations l10n) {
    const monthsEn = [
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
      'December',
    ];
    const monthsTa = [
      'ஜனவரி',
      'பிப்ரவரி',
      'மார்ச்',
      'ஏப்ரல்',
      'மே',
      'ஜூன்',
      'ஜூலை',
      'ஆகஸ்ட்',
      'செப்டம்பர்',
      'அக்டோபர்',
      'நவம்பர்',
      'டிசம்பர்',
    ];
    const monthsSi = [
      'ජනවාරි',
      'පෙබරවාරි',
      'මාර්තු',
      'අප්‍රේල්',
      'මැයි',
      'ජූනි',
      'ජූලි',
      'අගෝස්තු',
      'සැප්තැම්බර්',
      'ඔක්තෝබර්',
      'නොවැම්බර්',
      'දෙසැම්බර්',
    ];

    final monthName = l10n.isTamil
        ? monthsTa[date.month - 1]
        : (l10n.isSinhala
              ? monthsSi[date.month - 1]
              : monthsEn[date.month - 1]);
    return '$monthName ${date.year}';
  }

  String _getWeekdayShort(int weekday, NearFixLocalizations l10n) {
    if (l10n.isTamil) {
      const weekdaysTa = ['தி', 'செ', 'பு', 'வி', 'வெ', 'ச', 'ஞ'];
      return weekdaysTa[weekday - 1];
    }
    if (l10n.isSinhala) {
      const weekdaysSi = ['ස', 'අ', 'බ', 'බ්‍ර', 'සි', 'සෙ', 'ඉ'];
      return weekdaysSi[weekday - 1];
    }
    const weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return weekdaysEn[weekday - 1];
  }

  @override
  Widget build(BuildContext context) =>
      NearFixPhoneFrame(child: Builder(builder: _buildScreen));

  Widget _buildScreen(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    final slNow = BookingRepository.getSriLankaNow();

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: BookingRepository.bookingsNotifier,
            builder: (context, _) {
              final activeBookings = _getDistinctBookings()
                  .where(
                    (b) =>
                        b.status == BookingStatus.confirmed ||
                        b.status == BookingStatus.inProgress,
                  )
                  .toList();

              // Counts for tabs
              final scheduleList = _getJobsForTab(ScheduleTab.schedule, slNow);
              final historyList = _getJobsForTab(ScheduleTab.history, slNow);

              final currentTabList = _getJobsForTab(_selectedTab, slNow);
              final displayedJobs = _filterByQuery(
                currentTabList,
                _searchQuery,
                l10n,
              );

              return Column(
                children: [
                  // 1. Top Bar: Back Button & Screen Title "My Jobs"
                  _buildTopBar(context, l10n),

                  // Scrollable Body containing Layout Items 2 through 7
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 2. Subtitle: Manage your schedule and job history
                          _buildSubtitle(l10n),
                          const SizedBox(height: 16),

                          // 3. Search Jobs Input Field
                          _buildSearchField(l10n),
                          const SizedBox(height: 18),

                          // 4. Job Calendar
                          _buildWeeklyCalendar(activeBookings, slNow, l10n),
                          const SizedBox(height: 20),

                          // 5. Schedule and History Tabs
                          _buildScheduleTabs(
                            scheduleCount: scheduleList.length,
                            historyCount: historyList.length,
                            l10n: l10n,
                          ),
                          const SizedBox(height: 16),

                          // 6. Dynamic Job Count & Section Title
                          _buildJobCountHeader(
                            displayedJobs.length,
                            slNow,
                            l10n,
                          ),
                          const SizedBox(height: 12),

                          // 7. Job Cards List or Empty State
                          _buildJobsContent(displayedJobs, l10n),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        // 8. Existing Bottom Navigation Bar with Jobs selected (index 1)
        bottomNavigationBar: widget.showBottomNav
            ? ProviderBottomNavBar(
                selectedIndex: 1,
                onTabSelected: _onBottomNavTapped,
              )
            : null,
      ),
    );
  }

  // 1. Top Bar
  Widget _buildTopBar(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              isCircle: true,
              isNavigation: true,
              onTap: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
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
              child: Text(
                l10n.myJobs,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: NearFixPalette.navy,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ),
          const SizedBox(width: 40), // Balance back button
        ],
      ),
    );
  }

  // 2. Subtitle
  Widget _buildSubtitle(NearFixLocalizations l10n) {
    return Text(
      l10n.jobsScheduleSubtitle,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: NearFixPalette.slate,
        height: 1.3,
      ),
    );
  }

  // 3. Search Field
  Widget _buildSearchField(NearFixLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: TextField(
        key: const Key('jobs_search_field'),
        controller: _searchController,
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
          });
        },
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: NearFixPalette.navy,
        ),
        decoration: InputDecoration(
          hintText: l10n.searchJobsHint,
          hintStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: NearFixPalette.slate,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: NearFixPalette.vividOrange,
            size: 22,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  key: const Key('jobs_search_clear_button'),
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: NearFixPalette.slate,
                    size: 19,
                  ),
                  onPressed: _clearSearch,
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: NearFixPalette.slate.withValues(alpha: 0.15),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: NearFixPalette.slate.withValues(alpha: 0.15),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: NearFixPalette.vividOrange,
              width: 1.5,
            ),
          ),
          filled: true,
          fillColor: NearFixPalette.white,
        ),
      ),
    );
  }

  // 4. Job Calendar
  Widget _buildWeeklyCalendar(
    List<BookingModel> allBookings,
    DateTime slNow,
    NearFixLocalizations l10n,
  ) {
    final monday = _getMondayOfWeek(_currentWeekAnchor);
    final weekDays = List.generate(
      7,
      (index) => monday.add(Duration(days: index)),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        children: [
          // Header: Month & Year, Previous/Next navigation, Today Button
          Row(
            children: [
              Expanded(
                child: Text(
                  _getMonthYearHeader(_currentWeekAnchor, l10n),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: NearFixPalette.navy,
                  ),
                ),
              ),
              // Today Button
              Semantics(
                button: true,
                label: l10n.calendarToday,
                child: InkWell(
                  key: const Key('calendar_today_button'),
                  onTap: _selectToday,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: NearFixPalette.peachCream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.calendarToday,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.vividOrange,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // Previous Week Button
              IconButton(
                key: const Key('calendar_prev_week_button'),
                icon: const Icon(Icons.chevron_left_rounded),
                color: NearFixPalette.navy,
                iconSize: 24,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: _goToPreviousWeek,
              ),
              // Next Week Button
              IconButton(
                key: const Key('calendar_next_week_button'),
                icon: const Icon(Icons.chevron_right_rounded),
                color: NearFixPalette.navy,
                iconSize: 24,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: _goToNextWeek,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Monday - Sunday 7-column Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: weekDays.map((date) {
              final isSelected = _isSameDate(date, _selectedDate);
              final isToday = _isSameDate(date, slNow);
              final hasBookings = allBookings.any(
                (b) => _isSameDate(b.scheduledDate, date),
              );

              return Expanded(
                child: GestureDetector(
                  key: Key(
                    'calendar_day_${date.year}_${date.month}_${date.day}',
                  ),
                  onTap: () {
                    setState(() {
                      _selectedDate = DateTime(date.year, date.month, date.day);
                      _selectedTab = ScheduleTab.schedule;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? NearFixPalette.vividOrange
                          : (isToday
                                ? NearFixPalette.peachCream.withValues(
                                    alpha: 0.6,
                                  )
                                : Colors.transparent),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Weekday Name (e.g. Mon, Tue)
                        Text(
                          _getWeekdayShort(date.weekday, l10n),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.9)
                                : NearFixPalette.slate,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Day Number (e.g. 25)
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isSelected
                                ? FontWeight.w900
                                : FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : (isToday
                                      ? NearFixPalette.vividOrange
                                      : NearFixPalette.navy),
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Orange Dot Indicator if day has scheduled jobs
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasBookings
                                ? (isSelected
                                      ? Colors.white
                                      : NearFixPalette.vividOrange)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 5. Schedule Tabs (Schedule, History)
  Widget _buildScheduleTabs({
    required int scheduleCount,
    required int historyCount,
    required NearFixLocalizations l10n,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _buildTabItem(
              tab: ScheduleTab.schedule,
              title: l10n.tabSchedule,
              count: scheduleCount,
              isSelected: _selectedTab == ScheduleTab.schedule,
            ),
          ),
          Expanded(
            child: _buildTabItem(
              tab: ScheduleTab.history,
              title: l10n.tabHistory,
              count: historyCount,
              isSelected: _selectedTab == ScheduleTab.history,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required ScheduleTab tab,
    required String title,
    required int count,
    required bool isSelected,
  }) {
    return GestureDetector(
      key: Key('jobs_tab_${tab.name}'),
      onTap: () {
        setState(() {
          _selectedTab = tab;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? NearFixPalette.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? NearFixPalette.navy
                      : NearFixPalette.slate,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? NearFixPalette.peachCream
                    : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isSelected
                      ? NearFixPalette.vividOrange
                      : NearFixPalette.slate,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 6. Dynamic Job Count Header
  Widget _buildJobCountHeader(
    int count,
    DateTime slNow,
    NearFixLocalizations l10n,
  ) {
    String sectionTitle;
    if (_selectedTab == ScheduleTab.schedule) {
      if (_isSameDate(_selectedDate, slNow)) {
        sectionTitle = l10n.todaysSchedule;
      } else {
        sectionTitle =
            '${_selectedDate.day} ${_getMonthYearHeader(_selectedDate, l10n)}';
      }
    } else {
      sectionTitle = l10n.tabHistory;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            sectionTitle,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: NearFixPalette.navy,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: NearFixPalette.peachCream,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            l10n.jobsCountBadge(count),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: NearFixPalette.vividOrange,
            ),
          ),
        ),
      ],
    );
  }

  // 7. Job Cards List or Empty State
  Widget _buildJobsContent(List<BookingModel> jobs, NearFixLocalizations l10n) {
    if (jobs.isEmpty) {
      return _buildEmptyState(l10n);
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: jobs.length,
      itemBuilder: (context, index) {
        return _buildJobCard(context, jobs[index], l10n);
      },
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
              // Circular cream service-specific icon tile
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: NearFixPalette.peachCream,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: NearFixPalette.vividOrange),
              ),
              const SizedBox(width: 12),

              // Title and category
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.category,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Status Badge with overflow protection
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

          // Scheduled Date & Time
          if (hasTime) ...[
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 15,
                  color: NearFixPalette.vividOrange,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    displaySchedule,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: NearFixPalette.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                size: 15,
                color: NearFixPalette.slate,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.location,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: NearFixPalette.slate,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: text),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(NearFixLocalizations l10n) {
    String message;
    if (_searchQuery.trim().isNotEmpty) {
      message = l10n.noJobsAll;
    } else {
      switch (_selectedTab) {
        case ScheduleTab.schedule:
          message = 'No scheduled jobs';
          break;
        case ScheduleTab.history:
          message = l10n.noJobHistory;
          break;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: NearFixPalette.peachCream,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              size: 28,
              color: NearFixPalette.vividOrange,
            ),
          ),
          const SizedBox(height: 14),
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
}
