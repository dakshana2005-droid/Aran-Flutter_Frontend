import '../../feedback/repositories/service_concern_repository.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/repositories/customer_chat_repository.dart';
import '../../bookings/services/live_poller.dart';
import '../../providers/models/provider_model.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../../notifications/repositories/customer_notification_repository.dart';
import '../../notifications/models/customer_notification.dart';
import '../../notifications/screens/customer_notifications_screen.dart';
import '../../service_discovery/screens/choose_service_screen.dart';
import 'customer_account_screen.dart';
import 'customer_about_privacy_screens.dart';
import 'customer_help_support_screen.dart';
import 'customer_language_settings_screen.dart';
import 'customer_personal_information_screen.dart';
import 'customer_saved_addresses_screen.dart';
import 'customer_settings_screen.dart';
import '../models/customer_demo_profile.dart';
import '../repositories/customer_saved_address_repository.dart';
import '../repositories/customer_notification_preferences.dart';
import '../widgets/choose_location_sheet.dart';
import '../widgets/customer_navigation_drawer.dart';
import '../widgets/customer_information_page.dart';
import '../widgets/hero_service_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/location_and_search_bar.dart';
import '../widgets/nearfix_bottom_nav_bar.dart';
import '../../../olympus_assistant/nearfix/nearfix_assistant_button.dart';
import '../widgets/service_grid_card.dart';

/// Screen 1: NearFix Customer Home Dashboard
/// Recreated as an interactive mobile-first layout matching Image A.
/// Uses a centered mobile container constraint (maxWidth: 430) on web preview.
class NearfixHomeScreen extends StatefulWidget {
  final bool isDebugPreview;

  const NearfixHomeScreen({super.key, this.isDebugPreview = false});

  @override
  State<NearfixHomeScreen> createState() => _NearfixHomeScreenState();
}

class _NearfixHomeScreenState extends State<NearfixHomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentNavIndex = 0;
  bool _isNavigating = false;
  String _selectedLocation = 'Colombo 07, Sri Lanka';
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final List<String> _recentSearches = [];
  CustomerDemoProfile? _demoCustomerProfile;
  String _searchQuery = '';
  List<NearFixProvider> _liveSearchProviders = const [];

  bool get _isSearchActive =>
      _searchFocusNode.hasFocus || _searchQuery.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    final liveSession = _signedInContainer();
    _demoCustomerProfile = _fallbackProfile;
    if (liveSession != null) {
      _loadLiveCustomerProfile(liveSession);
      // Backend notifications (booking cancelled by the provider, accepted,
      // quotation, ...) reach the bell without opening Notifications.
      _notificationPoller = LivePoller(
        onTick: () async {
          final repository = CustomerNotificationRepository.instance;
          await repository.syncFromBackend(keepVisible: true);
          return '${repository.notifications.length}|${repository.unreadCount}';
        },
        isVisible: () =>
            mounted && (ModalRoute.of(context)?.isCurrent ?? true),
        fast: const Duration(seconds: 15),
        medium: const Duration(seconds: 30),
        slow: const Duration(seconds: 60),
        ticksPerStep: 4,
      )..start();
    }
    _searchFocusNode.addListener(_onSearchFocusChanged);
  }

  LivePoller? _notificationPoller;

  /// Empty details until the signed-in account's profile loads.
  static const CustomerDemoProfile _emptyProfile = CustomerDemoProfile(
    name: '',
    email: '',
    phoneNumber: '',
    photoRemoved: true,
  );

  /// The live app only ever shows the signed-in user's own registered
  /// details; the sample profile exists only in the demo build.
  CustomerDemoProfile get _fallbackProfile =>
      BookingRepository.isDemoMode && _signedInContainer() == null
          ? CustomerDemoProfile.localPreview
          : _emptyProfile;

  /// The provider container when a real user is signed in (live mode only);
  /// otherwise null and the local preview profile is used.
  ProviderContainer? _signedInContainer() {
    if (BookingRepository.isDemoMode) return null;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      return container.read(authSessionServiceProvider).state.isAuthenticated
          ? container
          : null;
    } catch (_) {
      return null;
    }
  }

  /// Signed-in user: the name and email they registered with
  /// (GET /api/profiles/me and /api/profiles/me/contact: email and the
  /// mobile number given at registration).
  Future<void> _loadLiveCustomerProfile(ProviderContainer container) async {
    final service = container.read(authSessionServiceProvider);
    final profile = service.state.profile ?? await service.refreshProfile();
    var email = '';
    var mobile = '';
    try {
      final response = await container
          .read(apiClientProvider)
          .get<Map<String, dynamic>>(
            '/profiles/me/contact',
            requiresAuth: true,
            decoder: (json) =>
                json is Map ? Map<String, dynamic>.from(json) : const {},
          );
      email = '${response.data?['email'] ?? ''}';
      mobile = '${response.data?['mobileNumber'] ?? ''}';
    } catch (_) {}
    if (!mounted) return;
    final current = _demoCustomerProfile;
    setState(() {
      _demoCustomerProfile = CustomerDemoProfile(
        name: profile?.displayName.trim() ?? '',
        email: email,
        phoneNumber: mobile,
        photoBytes: current?.photoBytes,
        photoRemoved: current?.photoBytes == null,
      );
    });
  }

  @override
  void dispose() {
    _notificationPoller?.dispose();
    _searchFocusNode
      ..removeListener(_onSearchFocusChanged)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    setState(() => _searchQuery = trimmed);
    if (!BookingRepository.isDemoMode && trimmed.isNotEmpty) {
      _searchLiveProviders(trimmed);
    }
  }

  Future<void> _searchLiveProviders(String query) async {
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) return;
    try {
      final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
      final rows = await discovery.searchServices(query: query);
      if (!mounted) return;
      final providers = rows
          .map((row) {
            final id = row['providerId']?.toString() ?? '';
            final name = row['displayName']?.toString() ?? '';
            if (id.isEmpty || name.isEmpty) return null;
            return NearFixProvider(
              id: id,
              name: name,
              category: query,
              avatarAsset: 'assets/images/nearfix/provider_avatar.png',
              rating: 0,
              reviewCount: 0,
              distanceKm:
                  ((row['approximateDistanceMeters'] as num?)?.toDouble() ?? 0) /
                  1000,
              isAvailable: row['isAvailable'] == true,
              isVerified: true,
              completedJobs: '0',
              experienceYears: '',
              positiveReviewsPercent: '100%',
              about: '',
              services: const [],
              serviceArea: '',
              serviceAreas: const [],
              phone: '',
              sampleReviews: const [],
            );
          })
          .whereType<NearFixProvider>()
          .toList();
      setState(() => _liveSearchProviders = providers);
    } catch (_) {
      if (mounted) setState(() => _liveSearchProviders = const []);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
    _searchFocusNode.requestFocus();
  }

  bool _matchesSearch(Iterable<String> fields, String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return false;
    final searchableText = fields.join(' ').toLowerCase();
    final terms = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty);
    return terms.every(searchableText.contains);
  }

  List<ServiceCategoryItem> _matchingServices(String query) {
    return ChooseServiceScreen.serviceCategories
        .where(
          (service) => _matchesSearch([
            service.id,
            context.customerLabel(service.id),
            service.displayLabel.replaceAll('\n', ' '),
          ], query),
        )
        .toList();
  }

  bool _providerMatchesLocation(NearFixProvider provider) {
    if (provider.serviceAreas.isEmpty ||
        _selectedLocation.toLowerCase().startsWith('gps location')) {
      return true;
    }
    final selectedArea = _selectedLocation
        .split(',')
        .first
        .trim()
        .toLowerCase();
    return provider.serviceAreas.any(
      (area) => area.trim().toLowerCase() == selectedArea,
    );
  }

  List<NearFixProvider> _matchingProviders(String query) {
    if (!BookingRepository.isDemoMode) {
      return _liveSearchProviders;
    }
    return ProviderRepository.allProviders.where((provider) {
      if (!_providerMatchesLocation(provider)) return false;
      return _matchesSearch([
        provider.name,
        provider.category,
        context.customerLabel(provider.category),
        ...provider.services.map((service) => service.name),
      ], query);
    }).toList();
  }

  void _rememberSearch() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    _recentSearches.removeWhere(
      (recent) => recent.toLowerCase() == query.toLowerCase(),
    );
    _recentSearches.insert(0, query);
    if (_recentSearches.length > 5) _recentSearches.removeLast();
  }

  void _selectSearchService(ServiceCategoryItem service) {
    _rememberSearch();
    _searchController.clear();
    setState(() => _searchQuery = '');
    _searchFocusNode.unfocus();
    _navigateToChooseService(category: service.id);
  }

  void _selectSearchProvider(NearFixProvider provider) {
    _rememberSearch();
    _searchController.clear();
    setState(() => _searchQuery = '');
    _searchFocusNode.unfocus();
    context.push(
      '/nearfix/providers/${provider.id}',
      extra: {
        'providerId': provider.id,
        'location': _selectedLocation,
        'category': provider.category,
      },
    );
  }

  void _useRecentSearch(String query) {
    _searchController
      ..text = query
      ..selection = TextSelection.collapsed(offset: query.length);
    setState(() => _searchQuery = query);
    _searchFocusNode.requestFocus();
  }

  void _navigateToNotifications({
    NotificationFilter initialFilter = NotificationFilter.all,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push<void>(AppRoutes.notifications, extra: initialFilter);
    } else {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => CustomerNotificationsScreen(initialFilter: initialFilter),
        ),
      );
    }
  }

  void _navigateToChooseService({String? category}) {
    context.push(
      '/nearfix/services/choose',
      extra: {'category': category, 'location': _selectedLocation},
    );
  }

  void _navigateToYourLocation(String categoryId) {
    if (_isNavigating) return;
    _isNavigating = true;

    context
        .push(
          '/nearfix/location/set?category=${Uri.encodeComponent(categoryId)}',
          extra: {'category': categoryId, 'location': _selectedLocation},
        )
        .then((_) {
          if (mounted) {
            _isNavigating = false;
          }
        });
  }

  Future<void> _openChooseLocationSheet() async {
    await _chooseLocation(initialLocation: _selectedLocation);
  }

  Future<String?> _chooseLocation({required String initialLocation}) async {
    final selectedLocation = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheetContext) => ChooseLocationSheet(
        initialLocation: initialLocation,
        onOpenLocationPicker: (pickerInitialLocation) => context.push<String>(
          '/nearfix/location/set?isPicker=true',
          extra: {
            'category': 'Electrical',
            'location': pickerInitialLocation,
            'isPicker': true,
          },
        ),
      ),
    );
    if (!mounted || selectedLocation == null) return null;
    setState(() => _selectedLocation = selectedLocation);
    return selectedLocation;
  }

  void _openCustomerAccount() {
    final profile = _demoCustomerProfile ?? _fallbackProfile;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CustomerAccountScreen(
          initialProfile: profile,
          isDebugPreview: kDebugMode,
          onProfileChanged: (updatedProfile) {
            if (mounted) {
              setState(() => _demoCustomerProfile = updatedProfile);
            }
          },
          onLogoutRequested: _confirmPreviewLogout,
        ),
      ),
    );
  }

  Future<void> _editProfileFromSettings(BuildContext settingsContext) async {
    final updated = await openCustomerPage<CustomerDemoProfile>(
      settingsContext,
      CustomerPersonalInformationScreen(
        profile: _demoCustomerProfile ?? _fallbackProfile,
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _demoCustomerProfile = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: NearFixCustomerText('Profile updated.')),
    );
  }

  Future<bool> _selectManualServiceLocation() async {
    final address = await context.push<String>(
      '/nearfix/location/set?isPicker=true',
      extra: {'location': _selectedLocation},
    );
    if (!mounted || address == null) return false;
    setState(() => _selectedLocation = address);
    return true;
  }

  void _openBottomNavRoute(int index, String route) {
    setState(() => _currentNavIndex = index);
    context.push<Object?>(route).then((result) {
      if (!mounted) return;
      setState(() => _currentNavIndex = 0);
      // Another tab's bottom bar asked for the Profile tab.
      if (result == 'profile') _openCustomerAccount();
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

  void _openCustomerDrawer() {
    _searchFocusNode.unfocus();
    _scaffoldKey.currentState?.openDrawer();
  }

  void _handleCustomerDrawerAction(CustomerDrawerAction action) {
    if (!mounted) return;
    switch (action) {
      case CustomerDrawerAction.home:
        context.go(
          widget.isDebugPreview
              ? '/debug/nearfix/home-preview'
              : '/nearfix/home',
        );
      case CustomerDrawerAction.browseServices:
        context.push(
          '/nearfix/services/choose',
          extra: {'location': _selectedLocation},
        );
      case CustomerDrawerAction.myBookings:
        _openBottomNavRoute(2, '/nearfix/bookings');
      case CustomerDrawerAction.messages:
        _navigateToNotifications(initialFilter: NotificationFilter.messages);
      case CustomerDrawerAction.notifications:
        _navigateToNotifications();
      case CustomerDrawerAction.savedAddresses:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const CustomerSavedAddressesScreen(),
          ),
        );
      case CustomerDrawerAction.language:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const CustomerLanguageSettingsScreen(),
          ),
        );
      case CustomerDrawerAction.settings:
        openCustomerPage<void>(
          context,
          CustomerSettingsScreen(
            onEditProfile: _editProfileFromSettings,
            onSelectLocation: _selectManualServiceLocation,
          ),
        );
      case CustomerDrawerAction.helpSupport:
        openCustomerPage<void>(
          context,
          CustomerHelpSupportScreen(profile: _supportPreviewProfile),
        );
      case CustomerDrawerAction.about:
        openCustomerPage<void>(context, const CustomerAboutNearFixScreen());
      case CustomerDrawerAction.privacyPolicy:
        openCustomerPage<void>(
          context,
          CustomerPrivacyPolicyScreen(profile: _supportPreviewProfile),
        );
      case CustomerDrawerAction.viewProfile:
        _openCustomerAccount();
      case CustomerDrawerAction.backToAranHome:
        // ARAN Home holds the SOS control. Without a signed-in session (local
        // preview) it opens in guest mode instead of the login page.
        context.go(
          _signedInContainer() == null
              ? '${AppRoutes.aranHome}?guest=true'
              : AppRoutes.aranHome,
        );
      case CustomerDrawerAction.logout:
        _confirmPreviewLogout();
    }
  }

  CustomerDemoProfile? get _supportPreviewProfile =>
      _demoCustomerProfile ?? _fallbackProfile;

  Future<void> _confirmPreviewLogout() async {
    final isLocalPreview = widget.isDebugPreview;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('customer_drawer_logout_dialog'),
        title: NearFixCustomerText(isLocalPreview ? 'Exit Customer Preview?' : 'Log out?'),
        content: NearFixCustomerText(
          isLocalPreview
              ? 'This will leave the local frontend preview. No account session will be changed.'
              : 'You will be logged out of your account.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('customer_drawer_logout_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const NearFixCustomerText('Cancel'),
          ),
          TextButton(
            key: const ValueKey('customer_drawer_logout_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: NearFixCustomerText(isLocalPreview ? 'Exit Preview' : 'Log out'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) return;
    if (isLocalPreview) {
      try {
        await const CustomerSavedAddressRepository().clearPreview();
        await const CustomerNotificationPreferences().clearPreview();
        CustomerChatRepository.instance.endSession();
        ServiceConcernRepository.clear();
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: NearFixCustomerText(
              'Could not clear local preview data. Try exiting again.',
            ),
          ),
        );
        return;
      }
      if (mounted) context.go('/');
    } else {
      try {
        final session = ProviderScope.containerOf(context, listen: false)
            .read(authSessionServiceProvider);
        if (session.state.isGuest) {
          session.exitGuestMode();
        } else {
          await session.logout();
        }
        if (mounted) context.go(AppRoutes.login);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Logout could not be completed. Please try again.'),
          ));
        }
      }
    }
  }

  Widget _buildSearchContent() {
    final query = _searchQuery.trim();
    if (query.isEmpty) {
      final popularServices = ChooseServiceScreen.serviceCategories
          .where(
            (service) => const {
              'Electrical',
              'Plumbing',
              'AC Repair',
              'Painting',
            }.contains(service.id),
          )
          .toList();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_recentSearches.isNotEmpty) ...[
              Row(
                children: [
                  const Expanded(
                    child: NearFixCustomerText(
                      'Recent Searches',
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('clear_recent_searches'),
                    onPressed: () => setState(_recentSearches.clear),
                    child: const NearFixCustomerText('Clear'),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _recentSearches
                    .map(
                      (recent) => ActionChip(
                        key: ValueKey('recent_search_${recent.toLowerCase()}'),
                        avatar: const Icon(Icons.history_rounded, size: 16),
                        label: Text(recent),
                        onPressed: () => _useRecentSearch(recent),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 18),
            ],
            const NearFixCustomerText(
              'Popular Services',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < popularServices.length; index += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    ServiceGridCard(
                      type: _serviceTypeFor(popularServices[index].id),
                      label: popularServices[index].displayLabel,
                      onTap: () => _selectSearchService(popularServices[index]),
                    ),
                    const SizedBox(width: 10),
                    if (index + 1 < popularServices.length)
                      ServiceGridCard(
                        type: _serviceTypeFor(popularServices[index + 1].id),
                        label: popularServices[index + 1].displayLabel,
                        onTap: () =>
                            _selectSearchService(popularServices[index + 1]),
                      )
                    else
                      const Expanded(child: SizedBox()),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    final services = _matchingServices(query);
    final providers = _matchingProviders(query);
    if (services.isEmpty && providers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 28, 16, 32),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,
                color: Color(0xFF94A3B8),
                size: 36,
              ),
              SizedBox(height: 8),
              NearFixCustomerText(
                'No matching services found',
                key: ValueKey('home_search_empty_state'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (services.isNotEmpty) ...[
            const NearFixCustomerText(
              'Services',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ...services.map(_buildServiceSearchResult),
          ],
          if (providers.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(top: 14, bottom: 8),
              child: NearFixCustomerText(
                'Providers',
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ...providers.map(_buildProviderSearchResult),
          ],
        ],
      ),
    );
  }

  ServiceType _serviceTypeFor(String category) {
    switch (category.toLowerCase()) {
      case 'plumbing':
        return ServiceType.plumbing;
      case 'ac repair':
        return ServiceType.acRepair;
      case 'painting':
        return ServiceType.painting;
      default:
        return ServiceType.electrical;
    }
  }

  Widget _buildServiceSearchResult(ServiceCategoryItem service) {
    final key = service.id.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('home_search_service_$key'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _selectSearchService(service),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8E5E0)),
            ),
            child: Row(
              children: [
                Image.asset(
                  service.assetPath,
                  width: 38,
                  height: 38,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.home_repair_service_rounded,
                    color: AppTheme.primaryOrange,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NearFixCustomerText(
                        service.id,
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const NearFixCustomerText(
                        'Service category',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.darkNavy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProviderSearchResult(NearFixProvider provider) {
    final hasAreaData = provider.serviceAreas.isNotEmpty;
    final areaLabel = _selectedLocation.toLowerCase().startsWith('gps location')
        ? 'GPS area matching unavailable in demo'
        : hasAreaData
        ? 'Serves ${_selectedLocation.split(',').first.trim()}'
        : 'Service area not listed';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('home_search_provider_${provider.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _selectSearchProvider(provider),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8E5E0)),
            ),
            child: Row(
              children: [
                NearFixProviderAvatar(
                  providerId: provider.id,
                  providerName: provider.name,
                  avatarAsset: provider.avatarAsset,
                  size: 46,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      NearFixCustomerText(
                        provider.category,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        areaLabel,
                        style: const TextStyle(
                          color: Color(0xFF8A6A32),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.darkNavy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String? customerName;
    try {
      customerName = ProviderScope.containerOf(context, listen: false)
          .read(authSessionServiceProvider)
          .state
          .profile
          ?.displayName;
    } catch (_) {
      // Preview screens can run without the application provider scope.
    }
    final showPreviewProfile = widget.isDebugPreview && kDebugMode;
    return Scaffold(
      key: _scaffoldKey,
      drawer: CustomerNavigationDrawer(
        isDebugPreview: showPreviewProfile,
        selectedItem: 'home',
        customerName: (customerName?.trim().isNotEmpty ?? false)
            ? customerName!.trim()
            : (_demoCustomerProfile?.name ?? ''),
        // A signed-in user never sees the demo photo: only their own photo,
        // otherwise the person icon.
        profileImageBytes: _demoCustomerProfile?.photoBytes,
        profilePhotoRemoved: showPreviewProfile
            ? (_demoCustomerProfile?.photoRemoved ?? false)
            : _demoCustomerProfile?.photoBytes == null,
        previewEmail: showPreviewProfile ? _demoCustomerProfile?.email : null,
        previewPhone: showPreviewProfile ? _demoCustomerProfile?.phoneNumber : null,
        onActionSelected: _handleCustomerDrawerAction,
      ),
      backgroundColor: const Color(
        0xFFF1F5F9,
      ), // Slate neutral background for web preview frame
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Stack(
            children: [
          Container(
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
                  if (widget.isDebugPreview)
                    Container(
                      key: const Key('nearfix_debug_preview_banner'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      color: const Color(0xFFFFF1D6),
                      child: const NearFixCustomerText(
                        'DEBUG PREVIEW · LOCAL DEMO DATA · NO REAL PAYMENTS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF704B00),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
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
                                .instance
                                .unreadCountNotifier,
                            builder: (context, unreadCount, _) {
                              return HomeHeader(
                                unreadCount: unreadCount,
                                onMenuTap: _openCustomerDrawer,
                                onNotificationTap: _navigateToNotifications,
                              );
                            },
                          ),

                          const SizedBox(height: 12),

                          // Location & Search Bar ("Colombo 07, Sri Lanka" & rounded search input)
                          LocationAndSearchBar(
                            locationLabel: _selectedLocation,
                            onLocationTap: _openChooseLocationSheet,
                            searchController: _searchController,
                            searchFocusNode: _searchFocusNode,
                            searchQuery: _searchQuery,
                            onSearchChanged: _onSearchChanged,
                            onClearSearch: _clearSearch,
                            onSearchTap: _searchFocusNode.requestFocus,
                            onFilterTap: _searchFocusNode.requestFocus,
                          ),

                          if (_isSearchActive)
                            _buildSearchContent()
                          else ...[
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Column(
                                children: [
                                  // Row 1: Electrical, Plumbing, Vehicle Service
                                  Row(
                                    children: [
                                      ServiceGridCard(
                                        key: const ValueKey(
                                          'browse_service_electrical',
                                        ),
                                        type: ServiceType.electrical,
                                        label: 'Electrical',
                                        onTap: () => _onCategoryTapped(
                                          ServiceType.electrical,
                                          'Electrical',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ServiceGridCard(
                                        key: const ValueKey(
                                          'browse_service_plumbing',
                                        ),
                                        type: ServiceType.plumbing,
                                        label: 'Plumbing',
                                        onTap: () => _onCategoryTapped(
                                          ServiceType.plumbing,
                                          'Plumbing',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ServiceGridCard(
                                        key: const ValueKey(
                                          'browse_service_vehicle_service',
                                        ),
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
                                        key: const ValueKey(
                                          'browse_service_ac_repair',
                                        ),
                                        type: ServiceType.acRepair,
                                        label: 'AC Repair',
                                        onTap: () => _onCategoryTapped(
                                          ServiceType.acRepair,
                                          'AC Repair',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ServiceGridCard(
                                        key: const ValueKey(
                                          'browse_service_painting',
                                        ),
                                        type: ServiceType.painting,
                                        label: 'Painting',
                                        onTap: () => _onCategoryTapped(
                                          ServiceType.painting,
                                          'Painting',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ServiceGridCard(
                                        key: const ValueKey(
                                          'browse_service_appliance_repair',
                                        ),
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
                            _buildSectionHeader(title: 'Popular Services'),
                            const SizedBox(height: 14),

                            // Popular Services: 1 Row x 3 Columns (Vehicle Service, Plumbing, Electrical)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Row(
                                children: [
                                  ServiceGridCard(
                                    key: const ValueKey(
                                      'popular_service_vehicle_service',
                                    ),
                                    type: ServiceType.vehicleService,
                                    label: 'Vehicle\nService',
                                    onTap: () => _onCategoryTapped(
                                      ServiceType.vehicleService,
                                      'Vehicle Service',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  ServiceGridCard(
                                    key: const ValueKey(
                                      'popular_service_plumbing',
                                    ),
                                    type: ServiceType.plumbing,
                                    label: 'Plumbing',
                                    onTap: () => _onCategoryTapped(
                                      ServiceType.plumbing,
                                      'Plumbing',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  ServiceGridCard(
                                    key: const ValueKey(
                                      'popular_service_electrical',
                                    ),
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
                        ],
                      ),
                    ),
                  ),

                  // Pinned Bottom Navigation Bar (Home, Services, Bookings, Chat, Profile)
                  NearFixBottomNavBar(
                    currentIndex: _currentNavIndex,
                    onTap: (index) {
                      if (index == 0) {
                        setState(() => _currentNavIndex = 0);
                      } else if (index == 1) {
                        _openBottomNavRoute(index, '/nearfix/services/choose');
                      } else if (index == 2) {
                        _openBottomNavRoute(index, '/nearfix/bookings');
                      } else if (index == 3) {
                        _openBottomNavRoute(index, AppRoutes.chats);
                      } else if (index == 4) {
                        _openCustomerAccount();
                      } else {
                        final labels = [
                          'Home',
                          'Services',
                          'Bookings',
                          'Chat',
                          'Profile',
                        ];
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

              // Olympus NearFix assistant chatbot, floating above the nav bar
              Positioned(
                right: 16,
                bottom: 66 + MediaQuery.paddingOf(context).bottom + 16,
                child: const NearFixAssistantButton(),
              ),
            ],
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
            child: NearFixCustomerText(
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
                child: NearFixCustomerText(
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
