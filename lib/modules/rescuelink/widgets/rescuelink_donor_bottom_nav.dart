import 'package:flutter/material.dart';

import '../donations/donation_needs_screen.dart';

enum RescueLinkDonorTab {
  home,
  donations,
  profile,
}

/// Shared theme for the RescueLink LK donor module that disables unwanted
/// blue splash/highlight/hover/pressed overlays while preserving accessible
/// keyboard focus indicators.
ThemeData donorModuleThemeData(BuildContext context) {
  final base = Theme.of(context);
  const focusOverlay = Color(0x1F007C80);
  final transparentExceptFocus = WidgetStateProperty.resolveWith<Color?>(
    (states) => states.contains(WidgetState.focused)
        ? focusOverlay
        : Colors.transparent,
  );
  return base.copyWith(
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: focusOverlay,
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(overlayColor: transparentExceptFocus),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(overlayColor: transparentExceptFocus),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(overlayColor: transparentExceptFocus),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(overlayColor: transparentExceptFocus),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(overlayColor: transparentExceptFocus),
    ),
  );
}

class DonorModuleTheme extends StatelessWidget {
  const DonorModuleTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: donorModuleThemeData(context),
      child: child,
    );
  }
}

/// Zero-duration route for RescueLink LK donor screens so forward and back
/// navigation happen immediately without a transition overlay or color flash.
PageRoute<T> instantDonorRoute<T>(WidgetBuilder builder) {
  return PageRouteBuilder<T>(
    pageBuilder: (context, animation, secondaryAnimation) => DonorModuleTheme(
      child: builder(context),
    ),
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}

/// Shared, reusable floating pill-shaped bottom navigation bar for all RescueLink LK Donor screens.
class RescueLinkDonorBottomNav extends StatelessWidget {
  const RescueLinkDonorBottomNav({
    super.key,
    required this.activeTab,
    this.area,
    this.onHomeTap,
    this.onDonationsTap,
    this.onProfileTap,
  });

  final RescueLinkDonorTab activeTab;
  final String? area;
  final VoidCallback? onHomeTap;
  final VoidCallback? onDonationsTap;
  final VoidCallback? onProfileTap;

  static const Color _teal = Color(0xFF007C80);
  static const Color _unselectedGrey = Color(0xFF64748B);
  static const Color _topBorder = Color(0xFFE6F2F4);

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
            instantDonorRoute(
              (context) => MyDonationsScreen(
                area: area ?? 'Mannar',
              ),
            ),
          );
        }
        break;

      case RescueLinkDonorTab.profile:
        if (onProfileTap != null) {
          onProfileTap!();
        } else if (activeTab != RescueLinkDonorTab.profile) {
          Navigator.of(context).push(
            instantDonorRoute(
              (context) => DonorProfileScreen(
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
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: _topBorder, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14081344),
            blurRadius: 14,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                icon: Icons.fact_check_outlined,
                inactiveIcon: Icons.fact_check_outlined,
                secondaryAnchorIcon: Icons.fact_check_outlined,
                active: activeTab == RescueLinkDonorTab.donations,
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
    final itemColor = active ? _teal : _unselectedGrey;

    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleTabTap(context, tab),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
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
                        color: itemColor,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: itemColor,
                          fontSize: 12,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 22,
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: active ? _teal : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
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
