import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';

/// Top App Bar matching NearFix target design (Image A):
/// - Left hamburger menu icon
/// - Centered NearFix logo: orange crossed tools + "Near" (navy) + "Fix" (orange)
/// - Right notification bell with small red dot
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    this.onMenuTap,
    this.onNotificationTap,
  });

  final VoidCallback? onMenuTap;
  final VoidCallback? onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left hamburger menu icon
          IconButton(
            onPressed: onMenuTap,
            icon: const Icon(
              Icons.menu_rounded,
              color: AppTheme.darkNavy,
              size: 26,
            ),
            splashRadius: 22,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: 'Menu',
          ),

          // Centered NearFix logo: crossed tools + "Near" (navy) + "Fix" (orange)
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icons/nearfix/nearfix_tools_logo.png',
                      width: 28,
                      height: 28,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.handyman_rounded,
                          color: AppTheme.primaryOrange,
                          size: 28,
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Near',
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const Text(
                      'Fix',
                      style: TextStyle(
                        color: AppTheme.primaryOrange,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Right notification bell with red badge dot
          IconButton(
            onPressed: onNotificationTap,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppTheme.darkNavy,
                  size: 26,
                ),
                Positioned(
                  top: 1,
                  right: 1,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            splashRadius: 22,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: 'Notifications',
          ),
        ],
      ),
    );
  }
}
