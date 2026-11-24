import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import 'nearfix_palette.dart';
import 'nearfix_tap_spotlight.dart';

/// Provider bottom navigation bar matching Image 2 target design.
///
/// Features a cream rounded rectangle enclosing the selected Home tab
/// (both icon and text), dark navy inactive tabs, and system gesture padding.
class ProviderBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const ProviderBottomNavBar({
    super.key,
    this.selectedIndex = 0,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x10161B35),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: _buildNavItem(
                  index: 0,
                  label: l10n.home,
                  selectedIcon: Icons.home_rounded,
                  unselectedIcon: Icons.home_outlined,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 1,
                  label: l10n.jobs,
                  selectedIcon: Icons.work_rounded,
                  unselectedIcon: Icons.work_outline_rounded,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 2,
                  label: l10n.statEarnings,
                  selectedIcon: Icons.account_balance_wallet_rounded,
                  unselectedIcon: Icons.account_balance_wallet_outlined,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 3,
                  label: l10n.profile,
                  selectedIcon: Icons.person_rounded,
                  unselectedIcon: Icons.person_outline_rounded,
                ),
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
    required IconData selectedIcon,
    required IconData unselectedIcon,
  }) {
    final bool isSelected = selectedIndex == index;
    final bool isTabSwitch = !isSelected && (index == 0 || index == 2 || index == 3);

    return NearFixTapSpotlightTarget(
      onTap: () => onTabSelected(index),
      borderRadius: 16,
      isNavigation: isTabSwitch,
      child: isSelected
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: NearFixPalette.peachCream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selectedIcon,
                    size: 24,
                    color: NearFixPalette.vividOrange,
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: NearFixPalette.vividOrange,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(unselectedIcon, size: 24, color: NearFixPalette.navy),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
