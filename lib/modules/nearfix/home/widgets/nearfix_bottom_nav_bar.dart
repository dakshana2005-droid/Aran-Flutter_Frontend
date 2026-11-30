import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';

/// Pinned bottom navigation bar matching NearFix target design (Image A):
/// - Rounded white container above the safe area
/// - Items: Home, Services, Bookings, Chat, Profile
/// - Home is orange; inactive items are navy
/// - Semi-bold labels matching Image A typography
class NearFixBottomNavBar extends StatelessWidget {
  const NearFixBottomNavBar({
    super.key,
    this.currentIndex = 0,
    this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x100F172A),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                index: 0,
                label: 'Home',
                icon: Icons.home_rounded,
                isActive: currentIndex == 0,
              ),
              _buildNavItem(
                index: 1,
                label: 'Services',
                icon: Icons.grid_view_rounded,
                isActive: currentIndex == 1,
              ),
              _buildNavItem(
                index: 2,
                label: 'Bookings',
                icon: Icons.calendar_today_rounded,
                isActive: currentIndex == 2,
              ),
              _buildNavItem(
                index: 3,
                label: 'Chat',
                icon: Icons.chat_bubble_outline_rounded,
                isActive: currentIndex == 3,
              ),
              _buildNavItem(
                index: 4,
                label: 'Profile',
                icon: Icons.person_outline_rounded,
                isActive: currentIndex == 4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required bool isActive,
  }) {
    final color = isActive ? AppTheme.primaryOrange : AppTheme.darkNavy;

    return Expanded(
      child: InkWell(
        onTap: () => onTap?.call(index),
        borderRadius: BorderRadius.circular(16),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
                const SizedBox(height: 3),
                NearFixCustomerText(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
