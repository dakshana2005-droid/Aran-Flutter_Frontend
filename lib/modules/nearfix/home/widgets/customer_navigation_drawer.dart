import 'package:aran/l10n/nearfix_localizations.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../models/customer_demo_profile.dart';
import '../../notifications/repositories/customer_notification_repository.dart';

enum CustomerDrawerAction {
  home,
  browseServices,
  myBookings,
  messages,
  notifications,
  savedAddresses,
  paymentHistory,
  language,
  settings,
  helpSupport,
  about,
  privacyPolicy,
  viewProfile,
  backToAranHome,
  logout,
}

class CustomerNavigationDrawer extends StatelessWidget {
  const CustomerNavigationDrawer({
    super.key,
    required this.isDebugPreview,
    required this.onActionSelected,
    this.selectedItem = 'home',
    this.customerName = 'Guest Customer · Demo',
    this.profileImageBytes,
    this.profilePhotoRemoved = false,
    this.previewEmail,
    this.previewPhone,
  });

  final bool isDebugPreview;
  final String selectedItem;
  final String customerName;
  final Uint8List? profileImageBytes;
  final bool profilePhotoRemoved;
  final String? previewEmail;
  final String? previewPhone;
  final ValueChanged<CustomerDrawerAction> onActionSelected;

  @override
  Widget build(BuildContext context) {
    final width = math.min(MediaQuery.sizeOf(context).width * 0.82, 390.0);

    return Drawer(
      key: const ValueKey('customer_navigation_drawer'),
      width: width,
      backgroundColor: Colors.white,
      elevation: 20,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                children: [
                  _sectionLabel('CUSTOMER'),
                  _item(
                    context,
                    action: CustomerDrawerAction.home,
                    label: 'Home',
                    icon: Icons.home_rounded,
                    selected: selectedItem == 'home',
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.browseServices,
                    label: 'Browse Services',
                    icon: Icons.grid_view_rounded,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.myBookings,
                    label: 'My Bookings',
                    icon: Icons.calendar_month_rounded,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.messages,
                    label: 'Messages',
                    icon: Icons.chat_bubble_outline_rounded,
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: CustomerNotificationRepository
                        .instance
                        .unreadCountNotifier,
                    builder: (context, unreadCount, _) => _item(
                      context,
                      action: CustomerDrawerAction.notifications,
                      label: 'Notifications',
                      icon: Icons.notifications_none_rounded,
                      trailing: unreadCount <= 0
                          ? null
                          : Container(
                              key: const ValueKey(
                                'customer_drawer_notification_badge',
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 22,
                                minHeight: 22,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryOrange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.savedAddresses,
                    label: 'Saved Addresses',
                    icon: Icons.location_on_outlined,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.paymentHistory,
                    label: 'Payment History',
                    icon: Icons.receipt_long_outlined,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1, color: Color(0xFFE9EDF2)),
                  ),
                  _sectionLabel('GENERAL'),
                  _item(
                    context,
                    action: CustomerDrawerAction.language,
                    label: 'Language',
                    icon: Icons.translate_rounded,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.settings,
                    label: 'Settings',
                    icon: Icons.settings_outlined,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.helpSupport,
                    label: 'Help & Support',
                    icon: Icons.help_outline_rounded,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.about,
                    label: 'About NearFix',
                    icon: Icons.info_outline_rounded,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.privacyPolicy,
                    label: 'Privacy Policy',
                    icon: Icons.verified_user_outlined,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1, color: Color(0xFFE9EDF2)),
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.backToAranHome,
                    label: 'Back to ARAN Home',
                    icon: Icons.arrow_back_rounded,
                  ),
                  _item(
                    context,
                    action: CustomerDrawerAction.logout,
                    label: 'Logout',
                    icon: Icons.logout_rounded,
                    foregroundColor: const Color(0xFFDC2626),
                  ),
                  if (isDebugPreview)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: NearFixCustomerText(
                        'Frontend preview only · No account session',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/icons/nearfix/nearfix_tools_logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.handyman_rounded,
                  color: AppTheme.primaryOrange,
                  size: 28,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'NearFix',
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              IconButton(
                key: const ValueKey('customer_drawer_close'),
                tooltip: context.customerLabel('Close navigation menu'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                color: AppTheme.darkNavy,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF1E7),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: _buildProfileImage(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const NearFixCustomerText(
                      'NearFix Customer Account',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    ),
                    for (final detail in [previewEmail, previewPhone])
                      if (detail != null)
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11,
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('customer_drawer_view_profile'),
              onPressed: () =>
                  _select(context, CustomerDrawerAction.viewProfile),
              icon: const Icon(Icons.account_circle_outlined, size: 18),
              label: const NearFixCustomerText('View Profile'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryOrange,
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE9EDF2)),
        ],
      ),
    );
  }

  Widget _buildProfileImage() {
    const fallback = Icon(
      Icons.person_rounded,
      key: ValueKey('customer_drawer_profile_fallback'),
      color: AppTheme.primaryOrange,
      size: 27,
    );
    if (profilePhotoRemoved) return fallback;
    final bytes = profileImageBytes;
    return Image(
      key: const ValueKey('customer_drawer_profile_image'),
      image: bytes == null
          ? const AssetImage(CustomerDemoProfile.photoAssetPath)
          : MemoryImage(bytes),
      width: 48,
      height: 48,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: NearFixCustomerText(
        label,
        style: const TextStyle(
          color: Color(0xFF8490A0),
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context, {
    required CustomerDrawerAction action,
    required String label,
    required IconData icon,
    bool selected = false,
    Color foregroundColor = AppTheme.darkNavy,
    Widget? trailing,
  }) {
    final key = 'customer_drawer_item_${action.name}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? const Color(0xFFFFF1E7) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: ValueKey(key),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _select(context, action),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(icon, size: 20, color: foregroundColor),
                const SizedBox(width: 12),
                Expanded(
                  child: NearFixCustomerText(
                    label,
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _select(BuildContext context, CustomerDrawerAction action) {
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onActionSelected(action);
    });
  }
}
