import 'package:flutter/material.dart';

import '../donations/donation_needs_screen.dart';

enum RescueLinkDonorTab {
  home,
  donations,
  activity,
  profile,
}

/// Shared, reusable floating pill-shaped bottom navigation bar for all RescueLink LK Donor screens.
class RescueLinkDonorBottomNav extends StatelessWidget {
  const RescueLinkDonorBottomNav({
    super.key,
    required this.activeTab,
    this.area,
    this.onHomeTap,
    this.onDonationsTap,
    this.onActivityTap,
    this.onProfileTap,
  });

  final RescueLinkDonorTab activeTab;
  final String? area;
  final VoidCallback? onHomeTap;
  final VoidCallback? onDonationsTap;
  final VoidCallback? onActivityTap;
  final VoidCallback? onProfileTap;

  static const Color _teal = Color(0xFF007C80);
  static const Color _navy = Color(0xFF081344);
  static const Color _activeMintBg = Color(0xFFCCFBF1);
  static const Color _aquaBorder = Color(0xFFD6F5F6);

  void _handleTabTap(BuildContext context, RescueLinkDonorTab tab) {
    switch (tab) {
      case RescueLinkDonorTab.home:
        if (onHomeTap != null) {
          onHomeTap!();
        } else if (activeTab != RescueLinkDonorTab.home) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
        break;

      case RescueLinkDonorTab.donations:
        if (onDonationsTap != null) {
          onDonationsTap!();
        } else if (activeTab != RescueLinkDonorTab.donations) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => MyDonationsScreen(
                area: area ?? 'Mannar',
              ),
            ),
          );
        }
        break;

      case RescueLinkDonorTab.activity:
        if (onActivityTap != null) {
          onActivityTap!();
        } else {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Donation Activity tracker will be available in connected mode.',
              ),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        break;

      case RescueLinkDonorTab.profile:
        if (onProfileTap != null) {
          onProfileTap!();
        } else if (activeTab != RescueLinkDonorTab.profile) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => DonorProfileScreen(
                area: area ?? 'Mannar',
              ),
            ),
          );
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: _aquaBorder, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18081344),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                _buildNavItem(
                  context,
                  tab: RescueLinkDonorTab.home,
                  label: 'Home',
                  icon: Icons.home_rounded,
                  active: activeTab == RescueLinkDonorTab.home,
                ),
                _buildNavItem(
                  context,
                  tab: RescueLinkDonorTab.donations,
                  label: 'Donations',
                  icon: Icons.favorite_rounded,
                  inactiveIcon: Icons.favorite_border_rounded,
                  secondaryAnchorIcon: Icons.fact_check_outlined,
                  active: activeTab == RescueLinkDonorTab.donations,
                ),
                _buildNavItem(
                  context,
                  tab: RescueLinkDonorTab.activity,
                  label: 'Activity',
                  icon: Icons.show_chart_rounded,
                  active: activeTab == RescueLinkDonorTab.activity,
                ),
                _buildNavItem(
                  context,
                  tab: RescueLinkDonorTab.profile,
                  label: 'Profile',
                  icon: Icons.person_rounded,
                  inactiveIcon: Icons.person_outline_rounded,
                  secondaryAnchorIcon: Icons.person_outline_rounded,
                  active: activeTab == RescueLinkDonorTab.profile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required RescueLinkDonorTab tab,
    required String label,
    required IconData icon,
    IconData? inactiveIcon,
    IconData? secondaryAnchorIcon,
    required bool active,
  }) {
    final effectiveIcon = active ? icon : (inactiveIcon ?? icon);

    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleTabTap(context, tab),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              decoration: active
                  ? BoxDecoration(
                      color: _activeMintBg,
                      borderRadius: BorderRadius.circular(20),
                    )
                  : null,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        effectiveIcon,
                        size: 23,
                        color: active ? _teal : _navy,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: active ? _teal : _navy,
                          fontSize: 12.5,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  if (secondaryAnchorIcon != null)
                    Positioned(
                      top: 0,
                      child: Icon(
                        secondaryAnchorIcon,
                        size: 0,
                        color: Colors.transparent,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
