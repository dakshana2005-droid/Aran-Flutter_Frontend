import 'package:flutter/material.dart';
import '../widgets/nearfix_phone_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../widgets/dashboard_stat_card.dart';
import '../widgets/dashboard_wave_painter.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import '../widgets/provider_bottom_nav_bar.dart';
import '../widgets/provider_dashboard_route.dart';
import '../widgets/provider_header.dart';
import '../widgets/provider_profile_card.dart';
import 'notifications_screen.dart';
import 'provider_profile_screen.dart';
import '../models/demo_review.dart';
import 'ratings_reviews_screen.dart';
import 'provider_jobs_screen.dart';
import 'provider_schedule_jobs_screen.dart';
import '../../earnings/screens/earning_screen.dart';
import '../../earnings/services/demo_earnings_store.dart';
import '../../../olympus_assistant/nearfix/nearfix_assistant_button.dart';
import '../../bookings/services/live_poller.dart';

/// Screen 01: NearFix Provider Dashboard
///
/// Faithfully matches the Image 2 target design with layered background
/// waves, crisp typography, clean cards, and responsive navigation.
class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
  final GlobalKey<NearFixTapSpotlightState> _spotlightKey =
      GlobalKey<NearFixTapSpotlightState>();
  int _selectedNavIndex = 0;
  String? _liveProviderName;
  int? _livePendingCount;
  int? _liveActiveCount;
  double? _liveEarningsLkr;
  String? _liveTrades;
  Route<dynamic>? _ownRoute;

  @override
  void initState() {
    super.initState();
    DemoReviewsStore.notifier.addListener(_onReviewsChanged);
    _loadLiveDashboard();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Lets the bottom-nav Home tab on other provider screens return here.
    _ownRoute = ModalRoute.of(context);
    ProviderDashboardRoute.current = _ownRoute;
  }

  @override
  void dispose() {
    DemoReviewsStore.notifier.removeListener(_onReviewsChanged);
    _countsPoller?.dispose();
    if (identical(ProviderDashboardRoute.current, _ownRoute)) {
      ProviderDashboardRoute.current = null;
    }
    super.dispose();
  }

  void _onReviewsChanged() {
    if (mounted) setState(() {});
  }

  /// The categories the provider chose at registration (e.g. "Painting").
  Future<void> _loadLiveTrades(ProviderContainer container) async {
    try {
      final coverage = await container
          .read(nearFixProviderApiRepositoryProvider)
          .getMyServiceCoverage();
      final providerId = coverage['providerId']?.toString() ?? '';
      if (providerId.isEmpty) return;
      final provider = await container
          .read(nearFixDiscoveryApiRepositoryProvider)
          .getProviderById(providerId);
      final categories = provider['categories'] is List
          ? provider['categories'] as List
          : const [];
      final names = categories
          .whereType<Map>()
          .map((item) => item['name']?.toString().trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      if (!mounted) return;
      setState(() => _liveTrades = names.join(' • '));
    } catch (_) {}
  }

  Future<void> _loadLiveDashboard() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) return;
    final session = container.read(authSessionServiceProvider).state;
    if (!session.isAuthenticated) return;
    final displayName = session.profile?.displayName;
    if (displayName != null && displayName.trim().isNotEmpty && mounted) {
      setState(() => _liveProviderName = displayName.trim());
    }
    final api = container.read(nearFixProviderApiRepositoryProvider);
    _loadLiveTrades(container);
    DemoReviewsStore.syncFromBackend(api).catchError((_) {});
    // The design has no online toggle: an active provider on the dashboard is
    // available for bookings, so mark them Available (best effort; a busy or
    // unavailable job state is simply left to the backend).
    try {
      await api.setMyAvailability('Available');
    } catch (_) {}
    if (!mounted) return;
    // Counts refresh on their own so a new booking request shows up without
    // reopening the dashboard (adaptive polling; paused in the background).
    final live = container;
    _countsPoller ??= LivePoller(
      onTick: () => _loadLiveCounts(live),
      isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
    )..start();
  }

  LivePoller? _countsPoller;

  /// Pending requests, active jobs and earnings, read in parallel. Returns a
  /// signature of the counts so polling backs off while they stay the same.
  Future<String?> _loadLiveCounts(ProviderContainer container) async {
    final api = container.read(nearFixProviderApiRepositoryProvider);
    // An accepted booking stays "Accepted" after its job is finished, so
    // count active jobs from the job states instead.
    Future<int?> activeJobsRead() async {
      try {
        final jobs = await container
            .read(nearFixBookingApiRepositoryProvider)
            .getJobs();
        const open = {
          'Pending',
          'InProgress',
          'AwaitingConfirmation',
          'Disputed',
        };
        return jobs
            .where((job) => open.contains(job['status']?.toString()))
            .length;
      } catch (_) {
        return null;
      }
    }

    {
      final dashboardRead = api.getDashboard();
      final earningsRead = api.getEarnings();
      final activeRead = activeJobsRead();
      final reads = await Future.wait([dashboardRead, earningsRead]);
      final dashboard = reads[0];
      final earnings = reads[1];
      final activeJobs = await activeRead;
      if (!mounted) return null;
      final pending = (dashboard['pending'] as num?)?.toInt() ?? 0;
      final active =
          activeJobs ?? (dashboard['accepted'] as num?)?.toInt() ?? 0;
      final net =
          (earnings['netEarningsLkr'] as num?)?.toDouble() ??
          (earnings['totalLabourEarningsLkr'] as num?)?.toDouble() ??
          0.0;
      if (pending != _livePendingCount ||
          active != _liveActiveCount ||
          net != _liveEarningsLkr) {
        setState(() {
          _livePendingCount = pending;
          _liveActiveCount = active;
          _liveEarningsLkr = net;
        });
      }
      // A failed read throws to the poller, which keeps the counts shown.
      return '$pending|$active|$net';
    }
  }

  Future<void> _openNotifications() async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openNewRequests() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NewRequestsScreen(),
      ),
    );
    if (mounted) {
      setState(() {});
      _countsPoller?.poke();
    }
  }

  Future<void> _openRatingsReviews() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const RatingsReviewsScreen(),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  bool _isNavigatingToProfile = false;
  bool _isNavigatingToEarnings = false;
  bool _isNavigatingToJobs = false;
  bool _isNavigatingToScheduleJobs = false;

  Future<void> _openActiveJobs() async {
    if (!mounted || _isNavigatingToJobs) return;
    _isNavigatingToJobs = true;
    try {
      final isReduced =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!isReduced) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) =>
              const ProviderJobsScreen(initialShowActive: true),
        ),
      );
    } finally {
      if (mounted) {
        _isNavigatingToJobs = false;
        setState(() {});
      }
    }
  }

  Future<void> _openScheduleJobs({bool showBottomNav = true}) async {
    if (!mounted || _isNavigatingToScheduleJobs) return;
    _isNavigatingToScheduleJobs = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) =>
              ProviderScheduleJobsScreen(showBottomNav: showBottomNav),
        ),
      );
    } finally {
      if (mounted) {
        _isNavigatingToScheduleJobs = false;
        setState(() {
          _selectedNavIndex = 0;
        });
      }
    }
  }

  Future<void> _openEarnings({bool showBottomNav = false}) async {
    if (!mounted || _isNavigatingToEarnings) return;
    _isNavigatingToEarnings = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => EarningScreen(showBottomNav: showBottomNav),
        ),
      );
    } finally {
      if (mounted) {
        _isNavigatingToEarnings = false;
        setState(() {
          _selectedNavIndex = 0;
        });
      }
    }
  }

  Future<void> _openProfile({bool showBottomNav = true}) async {
    if (!mounted || _isNavigatingToProfile) return;
    _isNavigatingToProfile = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) =>
              ProviderProfileScreen(showBottomNav: showBottomNav),
        ),
      );
    } finally {
      if (mounted) {
        _isNavigatingToProfile = false;
        setState(() {
          _selectedNavIndex = 0;
        });
        // Name and services may have been edited from Edit Profile.
        if (!BookingRepository.isDemoMode) {
          try {
            final container = ProviderScope.containerOf(context, listen: false);
            final name = container
                .read(authSessionServiceProvider)
                .state
                .profile
                ?.displayName
                .trim();
            if (name != null && name.isNotEmpty) {
              setState(() => _liveProviderName = name);
            }
            _loadLiveTrades(container);
          } catch (_) {}
        }
      }
    }
  }

  void _showNotAvailable(BuildContext context, [String? featureName]) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NearFixPalette.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          featureName != null
              ? '$featureName: Not available in this preview'
              : 'Not available in this preview',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onBottomNavTapped(int index) {
    if (index == 0) {
      setState(() {
        _selectedNavIndex = 0;
      });
    } else if (index == 1) {
      _openScheduleJobs(showBottomNav: true);
    } else if (index == 2) {
      _openEarnings(showBottomNav: true);
    } else if (index == 3) {
      _openProfile(showBottomNav: true);
    } else {
      final tabNames = ['Home', 'Jobs', 'Earnings', 'Profile'];
      _showNotAvailable(context, tabNames[index]);
    }
  }

  @override
  Widget build(BuildContext context) =>
      NearFixPhoneFrame(child: Builder(builder: _buildScreen));

  Widget _buildScreen(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      key: _spotlightKey,
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
      body: Stack(
        children: [
          // Crisp layered orange-to-gold background waves (Image 2)
          const Positioned.fill(
            child: CustomPaint(
              painter: DashboardWavePainter(),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top Header (NearFix brand, Notifications with tooltip, Circular Avatar)
                ProviderHeader(
                  onNotificationTap: _openNotifications,
                  onAvatarTap: () => _openProfile(showBottomNav: false),
                ),

                // Main Scrollable Content
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stronger Dashboard Title & Slate-grey Subtitle
                        Text(
                          l10n.providerDashboard,
                          style: const TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.w900,
                            color: NearFixPalette.navy,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.dashboardSubtitle,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: NearFixPalette.slate,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Provider Profile Card (larger photo, thin divider, verified check)
                        ProviderProfileCard(
                          providerName: _liveProviderName ??
                              (BookingRepository.isDemoMode
                                  ? 'Rahul Kumar'
                                  : 'Service Provider'),
                          trades: BookingRepository.isDemoMode
                              ? 'Plumbing • Electrical • Home Repair'
                              : (_liveTrades ?? ''),
                          isVerified: true,
                        ),
                        const SizedBox(height: 16),

                        // 2x2 Metric Cards Grid (compact, smooth corner waves, chevron above wave)
                        AnimatedBuilder(
                          animation: BookingRepository.bookingsNotifier,
                          builder: (context, _) {
                            final pendingValue = !BookingRepository.isDemoMode
                                ? '${_livePendingCount ?? 0}'
                                : '${NewRequestsScreen.pendingRequestCount}';
                            final activeValue = !BookingRepository.isDemoMode
                                ? '${_liveActiveCount ?? 0}'
                                : '${BookingRepository.activeBookingCountForProvider('ravi_ac_01')}';
                            return Row(
                              children: [
                                Expanded(
                                  child: DashboardStatCard(
                                    icon: Icons.assignment_outlined,
                                    badgeText: l10n.badgeNew,
                                    valueText: pendingValue,
                                    label: l10n.statNewRequests,
                                    isNavigation: true,
                                    onTap: _openNewRequests,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: DashboardStatCard(
                                    icon: Icons.build_outlined,
                                    badgeText: l10n.badgeActive,
                                    valueText: activeValue,
                                    label: l10n.statActiveJobs,
                                    onTap: _openActiveJobs,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DashboardStatCard(
                                icon: Icons.star_rounded,
                                valueText: DemoReviewsStore.averageRating
                                    .toStringAsFixed(1),
                                subValueText:
                                    '(${DemoReviewsStore.totalReviews})',
                                label: l10n.statRating,
                                isNavigation: true,
                                onTap: _openRatingsReviews,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: AnimatedBuilder(
                                animation: DemoEarningsStore.notifier,
                                builder: (context, _) {
                                  final earningsText = !BookingRepository.isDemoMode
                                      ? 'LKR ${(_liveEarningsLkr ?? 0).toStringAsFixed(0)}'
                                      : DemoEarningsStore
                                          .formattedDashboardEarnings;
                                  return DashboardStatCard(
                                    icon: Icons.account_balance_wallet_outlined,
                                    badgeText: BookingRepository.isDemoMode
                                        ? 'DEMO'
                                        : 'LIVE',
                                    valueText: earningsText,
                                    label: l10n.statEarnings,
                                    isNavigation: true,
                                    onTap: () =>
                                        _openEarnings(showBottomNav: false),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Olympus NearFix assistant chatbot
      floatingActionButton: const NearFixAssistantButton(),
      bottomNavigationBar: ProviderBottomNavBar(
        selectedIndex: _selectedNavIndex,
        onTabSelected: _onBottomNavTapped,
      ),
    ),
  );
  }
}
