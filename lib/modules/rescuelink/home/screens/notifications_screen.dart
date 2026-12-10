import 'package:flutter/material.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../models/rescue_notification_model.dart';
import '../models/rescue_user_profile_model.dart';
import '../repositories/rescue_notification_repository.dart';
import '../repositories/rescue_profile_repository.dart';
import 'rescuelink_home_screen.dart'
    show RescueLinkAssets, RescueLinkColors, RescueLinkHomeScreen;

/// Notifications screen for RescueLink LK affected users.
///
/// Displays sorted notification cards (newest first), category filter pills
/// (All, Alerts, Updates, Requests), empty state when no notifications are
/// available, reactive unread indicators linked to [RescueNotificationRepository],
/// and fixed bottom navigation keeping Home highlighted.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color headingNavy = Color(0xFF082E50);
  static const Color unreadRedDot = Color(0xFFE53935);

  RescueNotificationFilter _selectedFilter = RescueNotificationFilter.all;

  void _navigateToTab(BuildContext context, int tabIndex) {
    RescueLinkHomeScreen.selectTab(tabIndex);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/rescuelink-home'),
          builder: (context) => RescueLinkHomeScreen(initialIndex: tabIndex),
        ),
      );
    }
  }

  void _openNotificationDetails(
    BuildContext context,
    RescueNotificationModel item,
    RescueLinkLocalizations l10n,
  ) {
    RescueNotificationRepository.instance.markAsRead(item.id);
    final style = _categoryStyle(item.category);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4E5E9),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: style.bgColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(style.icon, color: style.iconColor, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.notificationCategoryLabel(item.category.name),
                            style: l10n.applyLocalizedStyle(
                              TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: style.iconColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.title,
                            style: l10n.applyLocalizedStyle(
                              const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: headingNavy,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.formatNotificationRelativeTime(
                              item.receivedAt,
                            ),
                            style: l10n.applyLocalizedStyle(
                              const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    item.description,
                    style: l10n.applyLocalizedStyle(
                      const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: RescueLinkColors.darkTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      l10n.closeButton,
                      style: l10n.applyLocalizedStyle(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        return ValueListenableBuilder<List<RescueNotificationModel>>(
          valueListenable:
              RescueNotificationRepository.instance.notificationsNotifier,
          builder: (context, allNotifications, _) {
            final filtered = _selectedFilter == RescueNotificationFilter.all
                ? allNotifications
                : allNotifications
                      .where((n) => n.matchesFilter(_selectedFilter))
                      .toList();
            final unreadCount = allNotifications.where((n) => !n.isRead).length;

            return Scaffold(
              backgroundColor: RescueLinkColors.background,
              body: SafeArea(
                top: true,
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context, l10n),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildTitleRow(l10n, unreadCount),
                                const SizedBox(height: 14),
                                _buildFilterRow(l10n),
                                const SizedBox(height: 16),
                                if (filtered.isEmpty)
                                  _buildEmptyState(
                                    l10n,
                                    isFilteredEmpty:
                                        allNotifications.isNotEmpty,
                                  )
                                else
                                  ...List.generate(filtered.length, (index) {
                                    return Padding(
                                      padding: EdgeInsets.only(
                                        bottom: index < filtered.length - 1
                                            ? 12
                                            : 0,
                                      ),
                                      child: _buildNotificationCard(
                                        context,
                                        filtered[index],
                                        l10n,
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: _buildBottomNavigation(context, l10n),
            );
          },
        );
      },
    );
  }

  // ==========================================================================
  // TOP HEADER (Back arrow on left, centered RescueLink LK branding)
  // ==========================================================================

  Widget _buildHeader(BuildContext context, RescueLinkLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: l10n.back,
                child: Tooltip(
                  message: l10n.back,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _navigateToTab(context, 0),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E9F0)),
                          boxShadow: [
                            BoxShadow(
                              color: RescueLinkColors.navy.withValues(
                                alpha: 0.04,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: RescueLinkColors.darkTeal,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      RescueLinkAssets.logo,
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.health_and_safety_rounded,
                          size: 32,
                          color: RescueLinkColors.darkTeal,
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'RescueLink ',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.4,
                                  color: RescueLinkColors.navy,
                                ),
                              ),
                              TextSpan(
                                text: 'LK',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.4,
                                  color: RescueLinkColors.brightTeal,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // HEADING ROW
  // ==========================================================================

  Widget _buildTitleRow(RescueLinkLocalizations l10n, int unreadCount) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(
            l10n.notificationsTitle,
            style: l10n.applyLocalizedStyle(
              const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: headingNavy,
                letterSpacing: -0.4,
              ),
              englishLetterSpacing: -0.4,
            ),
          ),
          if (unreadCount > 0)
            TextButton(
              onPressed: () {
                RescueNotificationRepository.instance.markAllAsRead();
              },
              style: TextButton.styleFrom(
                foregroundColor: RescueLinkColors.darkTeal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.markAllReadLabel,
                style: l10n.applyLocalizedStyle(
                  const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================================================
  // FILTER BUTTONS (All, Alerts, Updates, Requests)
  // ==========================================================================

  String _filterLabel(
    RescueNotificationFilter filter,
    RescueLinkLocalizations l10n,
  ) {
    switch (filter) {
      case RescueNotificationFilter.all:
        return l10n.notificationFilterAll;
      case RescueNotificationFilter.alerts:
        return l10n.notificationFilterAlerts;
      case RescueNotificationFilter.updates:
        return l10n.notificationFilterUpdates;
      case RescueNotificationFilter.requests:
        return l10n.notificationFilterRequests;
    }
  }

  Widget _buildFilterRow(RescueLinkLocalizations l10n) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(RescueNotificationFilter.values.length, (
                index,
              ) {
                final filter = RescueNotificationFilter.values[index];
                final isSelected = _selectedFilter == filter;
                final label = _filterLabel(filter, l10n);

                return Padding(
                  padding: EdgeInsets.only(
                    right: index < RescueNotificationFilter.values.length - 1
                        ? 8
                        : 0,
                  ),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: label,
                    child: Material(
                      color: isSelected
                          ? RescueLinkColors.darkTeal
                          : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          setState(() {
                            _selectedFilter = filter;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? RescueLinkColors.darkTeal
                                  : const Color(0xFFDCE4EC),
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: RescueLinkColors.navy.withValues(
                                  alpha: 0.04,
                                ),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Text(
                            label,
                            style: l10n.applyLocalizedStyle(
                              TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected ? Colors.white : headingNavy,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  // ==========================================================================
  // CATEGORY-SPECIFIC CARD STYLING & NOTIFICATION CARD
  // ==========================================================================

  _CategoryVisualStyle _categoryStyle(RescueNotificationCategory category) {
    switch (category) {
      case RescueNotificationCategory.disasterWarning:
        return const _CategoryVisualStyle(
          icon: Icons.warning_amber_rounded,
          iconColor: Color(0xFFDC2626),
          bgColor: Color(0xFFFEE2E2),
        );
      case RescueNotificationCategory.reliefCentreUpdate:
        return const _CategoryVisualStyle(
          icon: Icons.campaign_rounded,
          iconColor: Color(0xFF2563EB),
          bgColor: Color(0xFFDBEAFE),
        );
      case RescueNotificationCategory.requestReceived:
        return const _CategoryVisualStyle(
          icon: Icons.assignment_turned_in_rounded,
          iconColor: Color(0xFF16A34A),
          bgColor: Color(0xFFD1FAE5),
        );
      case RescueNotificationCategory.safetyTip:
        return const _CategoryVisualStyle(
          icon: Icons.info_rounded,
          iconColor: Color(0xFF2563EB),
          bgColor: Color(0xFFDBEAFE),
        );
      case RescueNotificationCategory.requestStatusUpdate:
        return const _CategoryVisualStyle(
          icon: Icons.check_circle_rounded,
          iconColor: Color(0xFF16A34A),
          bgColor: Color(0xFFD1FAE5),
        );
    }
  }

  Widget _buildNotificationCard(
    BuildContext context,
    RescueNotificationModel item,
    RescueLinkLocalizations l10n,
  ) {
    final style = _categoryStyle(item.category);
    final timeLabel = l10n.formatNotificationRelativeTime(item.receivedAt);
    final categoryLabel = l10n.notificationCategoryLabel(item.category.name);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isRead
              ? const Color(0xFFE2E9F0)
              : const Color(0xFF99E0D8),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openNotificationDetails(context, item, l10n),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: style.bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Icon(style.icon, color: style.iconColor, size: 24),
                  ),
                ),
                const SizedBox(width: 12),

                // Notification Title, Description, Category & Right Time + Red Unread Dot
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: l10n.applyLocalizedStyle(
                                const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: headingNavy,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  timeLabel,
                                  style: l10n.applyLocalizedStyle(
                                    const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                if (!item.isRead) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    key: ValueKey('unread_dot_${item.id}'),
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: unreadRedDot,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.description,
                        softWrap: true,
                        style: l10n.applyLocalizedStyle(
                          const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF475569),
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        categoryLabel,
                        style: l10n.applyLocalizedStyle(
                          TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: style.iconColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // EMPTY STATE CARD
  // ==========================================================================

  Widget _buildEmptyState(
    RescueLinkLocalizations l10n, {
    required bool isFilteredEmpty,
  }) {
    final title = isFilteredEmpty
        ? l10n.noFilteredNotifications(_filterLabel(_selectedFilter, l10n))
        : l10n.noNotificationsYet;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E9F0)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: RescueLinkColors.aquaMint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: RescueLinkColors.darkTeal,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: l10n.applyLocalizedStyle(
              const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: headingNavy,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.noNotificationsSubtitle,
            textAlign: TextAlign.center,
            style: l10n.applyLocalizedStyle(
              const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // FIXED BOTTOM NAVIGATION (HOME KEPT HIGHLIGHTED)
  // ==========================================================================

  Widget _buildBottomNavigation(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final navHeight = (64.0 * textScale).clamp(64.0, 100.0).toDouble();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              height: navHeight,
              child: Row(
                children: [
                  _navItem(
                    icon: Icons.home_outlined,
                    label: l10n.navHome,
                    selected: true,
                    l10n: l10n,
                    onTap: () => _navigateToTab(context, 0),
                  ),
                  _navItem(
                    icon: Icons.article_outlined,
                    label: l10n.navMyRequests,
                    selected: false,
                    l10n: l10n,
                    onTap: () => _navigateToTab(context, 1),
                  ),
                  _navItem(
                    icon: Icons.person_outline_rounded,
                    label: l10n.navProfile,
                    selected: false,
                    l10n: l10n,
                    onTap: () => _navigateToTab(context, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required String label,
    required bool selected,
    required RescueLinkLocalizations l10n,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected
                  ? RescueLinkColors.darkTeal
                  : const Color(0xFF66758D),
            ),
            const SizedBox(height: 1.5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: l10n.applyLocalizedStyle(
                    TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: selected
                          ? RescueLinkColors.darkTeal
                          : const Color(0xFF66758D),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: selected ? 32 : 0,
              height: 3.0,
              decoration: BoxDecoration(
                color: selected
                    ? RescueLinkColors.darkTeal
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryVisualStyle {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;

  const _CategoryVisualStyle({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
  });
}
