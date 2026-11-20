import 'package:flutter/material.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../widgets/dashboard_stat_card.dart';
import '../widgets/dashboard_wave_painter.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import '../widgets/provider_bottom_nav_bar.dart';
import '../widgets/provider_header.dart';
import '../widgets/provider_profile_card.dart';
import '../widgets/upcoming_schedule_card.dart';
import 'notifications_screen.dart';
import 'provider_profile_screen.dart';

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

  Future<void> _openNotifications() async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );
  }

  Future<void> _openNewRequests() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NewRequestsScreen(),
      ),
    );
  }

  bool _isNavigatingToProfile = false;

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
    } else if (index == 3) {
      _openProfile(showBottomNav: true);
    } else {
      final tabNames = ['Home', 'Jobs', 'Earnings', 'Profile'];
      _showNotAvailable(context, tabNames[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                        const Text(
                          'Provider Dashboard',
                          style: TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.w900,
                            color: NearFixPalette.navy,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Manage your jobs and grow your business',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: NearFixPalette.slate,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Provider Profile Card (larger photo, thin divider, verified check)
                        ProviderProfileCard(
                          providerName: 'Rahul Kumar',
                          trades: 'Plumbing • Electrical • Home Repair',
                          isVerified: true,
                          onTap: () =>
                              _showNotAvailable(context, 'Provider Profile'),
                        ),
                        const SizedBox(height: 16),

                        // 2x2 Metric Cards Grid (compact, smooth corner waves, chevron above wave)
                        Row(
                          children: [
                            Expanded(
                              child: DashboardStatCard(
                                icon: Icons.assignment_outlined,
                                badgeText: 'NEW',
                                valueText: '5',
                                label: 'New Requests',
                                isNavigation: true,
                                onTap: _openNewRequests,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: DashboardStatCard(
                                icon: Icons.build_outlined,
                                badgeText: 'ACTIVE',
                                valueText: '3',
                                label: 'Active Jobs',
                                onTap: () =>
                                    _showNotAvailable(context, 'Active Jobs'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DashboardStatCard(
                                icon: Icons.star_rounded,
                                valueText: '4.8',
                                subValueText: '(120)',
                                label: 'Rating',
                                onTap: () => _showNotAvailable(
                                    context, 'Ratings & Reviews'),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: DashboardStatCard(
                                icon: Icons.account_balance_wallet_outlined,
                                badgeText: 'DEMO',
                                valueText: 'LKR 12,450',
                                label: 'Earnings',
                                onTap: () => _showNotAvailable(
                                    context, 'Earnings Dashboard'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Upcoming Today Section (closer spacing, compact card)
                        UpcomingScheduleCard(
                          jobTitle: 'Tap Repair',
                          location: 'Colombo, Sri Lanka',
                          statusText: 'Confirmed',
                          onTap: () =>
                              _showNotAvailable(context, 'Job Details'),
                          onViewAllTap: () =>
                              _showNotAvailable(context, "Today's Schedule"),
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
      bottomNavigationBar: ProviderBottomNavBar(
        selectedIndex: _selectedNavIndex,
        onTabSelected: _onBottomNavTapped,
      ),
    ),
  );
  }
}
