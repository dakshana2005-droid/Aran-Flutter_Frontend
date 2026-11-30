import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../notifications/repositories/customer_notification_repository.dart';

/// Top App Bar matching NearFix target design (Image A):
/// - Left hamburger menu icon
/// - Centered NearFix logo: orange crossed tools + "Near" (navy) + "Fix" (orange)
/// - Right notification bell with unread badge count
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    this.onMenuTap,
    this.onNotificationTap,
    this.unreadCount,
  });

  final VoidCallback? onMenuTap;
  final VoidCallback? onNotificationTap;
  final int? unreadCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left hamburger menu icon
          IconButton(
            key: const ValueKey('home_menu_button'),
            onPressed: onMenuTap,
            icon: const Icon(
              Icons.menu_rounded,
              color: AppTheme.darkNavy,
              size: 26,
            ),
            splashRadius: 22,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: context.customerLabel('Menu'),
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

          // Right notification bell with unread badge count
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
                Builder(
                  builder: (context) {
                    final count =
                        unreadCount ??
                        CustomerNotificationRepository.instance.unreadCount;
                    if (count <= 0) return const SizedBox.shrink();

                    return Positioned(
                      top: -3,
                      right: -3,
                      child: Container(
                        key: const ValueKey('home_notification_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFE5800), // NearFix Orange
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Center(
                          child: Text(
                            count > 99 ? '99+' : '$count',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            splashRadius: 22,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: context.customerLabel('Notifications'),
          ),
        ],
      ),
    );
  }
}
