import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../notifications/repositories/customer_notification_repository.dart';
import '../../notifications/screens/customer_notifications_screen.dart';
import '../widgets/hero_service_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/location_and_search_bar.dart';
import '../widgets/nearfix_bottom_nav_bar.dart';
import '../widgets/service_grid_card.dart';

/// Screen 1: NearFix Customer Home Dashboard
/// Recreated as an interactive mobile-first layout matching Image A.
/// Uses a centered mobile container constraint (maxWidth: 430) on web preview.
class NearfixHomeScreen extends StatefulWidget {
  const NearfixHomeScreen({super.key});

  @override
  State<NearfixHomeScreen> createState() => _NearfixHomeScreenState();
}

class _NearfixHomeScreenState extends State<NearfixHomeScreen> {
  int _currentNavIndex = 0;
  bool _isNavigating = false;

  void _navigateToNotifications() {
    try {
      context.push('/nearfix/notifications');
    } catch (_) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const CustomerNotificationsScreen(),
        ),
      );
    }
  }

  void _navigateToChooseService({String? category}) {
    context.push(
      '/nearfix/services/choose',
      extra: category,
    );
  }

  void _navigateToYourLocation(String categoryId) {
    if (_isNavigating) return;
    _isNavigating = true;

    context.push(
      '/nearfix/location/set?category=${Uri.encodeComponent(categoryId)}',
      extra: {'category': categoryId},
    ).then((_) {
      if (mounted) {
        _isNavigating = false;
      }
    });
  }

  void _onCategoryTapped(ServiceType type, String label) {
    final categoryId = _resolveCategoryId(type);
    _navigateToYourLocation(categoryId);
  }

  String _resolveCategoryId(ServiceType type) {
    switch (type) {
      case ServiceType.electrical:
        return 'Electrical';
      case ServiceType.plumbing:
        return 'Plumbing';
      case ServiceType.vehicleService:
        return 'Vehicle Service';
      case ServiceType.acRepair:
        return 'AC Repair';
      case ServiceType.painting:
        return 'Painting';
      case ServiceType.applianceRepair:
        return 'Appliance Repair';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate neutral background for web preview frame
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: const BoxDecoration(
              color: AppTheme.scaffoldBg,
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Scrollable Main Content
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header (Menu, Crossed Tools + "NearFix", Bell with Unread Badge)
                          ValueListenableBuilder<int>(
                            valueListenable: CustomerNotificationRepository
                                .instance.unreadCountNotifier,
                            builder: (context, unreadCount, _) {
                              return HomeHeader(
                                unreadCount: unreadCount,
                                onMenuTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Menu tapped'),
                                      duration: Duration(milliseconds: 800),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                onNotificationTap: _navigateToNotifications,
                              );
                            },
                          ),

                          const SizedBox(height: 12),

                          // Location & Search Bar ("Colombo 07, Sri Lanka" & rounded search input)
                          LocationAndSearchBar(
                            onLocationTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Location selector tapped'),
                                  duration: Duration(milliseconds: 800),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            onSearchTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Search tapped'),
                                  duration: Duration(milliseconds: 800),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            onFilterTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Filter tapped'),
                                  duration: Duration(milliseconds: 800),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 20),

                          // Hero Service Banner (Gold/orange gradient with diagonal wave, text + pill, and technician image)
                          HeroServiceBanner(
                            onBookService: () => _navigateToChooseService(),
                          ),

                          const SizedBox(height: 24),

                          // Browse Services Section
                          _buildSectionHeader(
                            title: 'Browse Services',
                            actionTitle: 'See All',
                            onActionTap: () => _navigateToChooseService(),
                          ),
                          const SizedBox(height: 14),

                          // Browse Services: 2 Rows x 3 Columns
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                // Row 1: Electrical, Plumbing, Vehicle Service
                                Row(
                                  children: [
                                    ServiceGridCard(
                                      key: const ValueKey('browse_service_electrical'),
                                      type: ServiceType.electrical,
                                      label: 'Electrical',
                                      onTap: () => _onCategoryTapped(
                                        ServiceType.electrical,
                                        'Electrical',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ServiceGridCard(
                                      key: const ValueKey('browse_service_plumbing'),
                                      type: ServiceType.plumbing,
                                      label: 'Plumbing',
                                      onTap: () => _onCategoryTapped(
                                        ServiceType.plumbing,
                                        'Plumbing',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ServiceGridCard(
                                      key: const ValueKey('browse_service_vehicle_service'),
                                      type: ServiceType.vehicleService,
                                      label: 'Vehicle\nService',
                                      onTap: () => _onCategoryTapped(
                                        ServiceType.vehicleService,
                                        'Vehicle Service',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Row 2: AC Repair, Painting, Appliance Repair
                                Row(
                                  children: [
                                    ServiceGridCard(
                                      key: const ValueKey('browse_service_ac_repair'),
                                      type: ServiceType.acRepair,
                                      label: 'AC Repair',
                                      onTap: () => _onCategoryTapped(
                                        ServiceType.acRepair,
                                        'AC Repair',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ServiceGridCard(
                                      key: const ValueKey('browse_service_painting'),
                                      type: ServiceType.painting,
                                      label: 'Painting',
                                      onTap: () => _onCategoryTapped(
                                        ServiceType.painting,
                                        'Painting',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ServiceGridCard(
                                      key: const ValueKey('browse_service_appliance_repair'),
                                      type: ServiceType.applianceRepair,
                                      label: 'Appliance\nRepair',
                                      onTap: () => _onCategoryTapped(
                                        ServiceType.applianceRepair,
                                        'Appliance Repair',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Popular Services Section
                          _buildSectionHeader(
                            title: 'Popular Services',
                          ),
                          const SizedBox(height: 14),

                          // Popular Services: 1 Row x 3 Columns (Vehicle Service, Plumbing, Electrical)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                ServiceGridCard(
                                  key: const ValueKey('popular_service_vehicle_service'),
                                  type: ServiceType.vehicleService,
                                  label: 'Vehicle\nService',
                                  onTap: () => _onCategoryTapped(
                                    ServiceType.vehicleService,
                                    'Vehicle Service',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ServiceGridCard(
                                  key: const ValueKey('popular_service_plumbing'),
                                  type: ServiceType.plumbing,
                                  label: 'Plumbing',
                                  onTap: () => _onCategoryTapped(
                                    ServiceType.plumbing,
                                    'Plumbing',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ServiceGridCard(
                                  key: const ValueKey('popular_service_electrical'),
                                  type: ServiceType.electrical,
                                  label: 'Electrical',
                                  onTap: () => _onCategoryTapped(
                                    ServiceType.electrical,
                                    'Electrical',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Pinned Bottom Navigation Bar (Home, Services, Bookings, Chat, Profile)
                  NearFixBottomNavBar(
                    currentIndex: _currentNavIndex,
                    onTap: (index) {
                      if (index == 2) {
                        setState(() {
                          _currentNavIndex = 2;
                        });
                        context.push('/nearfix/bookings').then((_) {
                          if (mounted) {
                            setState(() {
                              _currentNavIndex = 0;
                            });
                          }
                        });
                      } else if (index == 0) {
                        setState(() {
                          _currentNavIndex = 0;
                        });
                      } else {
                        final labels = ['Home', 'Services', 'Bookings', 'Chat', 'Profile'];
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${labels[index]} coming soon'),
                            duration: const Duration(milliseconds: 800),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    String? actionTitle,
    VoidCallback? onActionTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 18.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (actionTitle != null)
            GestureDetector(
              onTap: onActionTap,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Text(
                  actionTitle,
                  style: const TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
