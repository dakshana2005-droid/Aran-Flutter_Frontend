import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../providers/models/transport_fee_model.dart';
import '../../providers/repositories/transport_fee_repository.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// In-memory store for provider services preview state.
///
/// Keeps selected services, years of experience, and bio local to the current
/// session, persisting changes across screen transitions and reopenings.
class DemoServicesStore {
  static Set<String> selectedServices = {
    'Plumbing',
    'Electrical Work',
    'Carpentry',
  };

  static String experience = '5 - 10 years';

  static String bio =
      'Skilled and reliable home service professional with 8+ years of experience in plumbing, electrical and general repairs.';

  /// Update the session state with new services, experience, and bio.
  static void update({
    required Set<String> newServices,
    required String newExperience,
    required String newBio,
  }) {
    selectedServices = Set<String>.from(newServices);
    experience = newExperience;
    bio = newBio.trim();
  }

  /// Reset the services state to initial preview defaults.
  static void reset() {
    selectedServices = {
      'Plumbing',
      'Electrical Work',
      'Carpentry',
    };
    experience = '5 - 10 years';
    bio =
        'Skilled and reliable home service professional with 8+ years of experience in plumbing, electrical and general repairs.';
  }
}

/// Metadata model for a selectable service row.
class _ServiceOption {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;

  const _ServiceOption({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
  });
}

/// A catalog service of one of the provider's approved categories, which the
/// provider can choose to offer (live app).
class _LiveService {
  final String id;
  final String name;
  final _ServiceOption categoryOption;

  const _LiveService({
    required this.id,
    required this.name,
    required this.categoryOption,
  });
}

/// Navigation tabs on the My Services screen.
enum _MyServicesTab {
  services,
  transportFees,
}

/// Screen: My Services (Provider Preview & Configuration)
///
/// Contains two interactive tabs:
/// 1. Services Tab:
///    - Select Your Services section (6 selectable services)
///    - Years of Experience rounded dropdown selector
///    - About You multiline bio input with live character counter
///    - Save Services button with validation
/// 2. Transport Fees Tab:
///    - 3 Selectable transport fee options: Free Transport, Fixed Fee, Distance-Based Fee
///    - Input fields for fixed or base/per-km fee amounts
///    - Example distance slider & dynamic estimated transport fee calculation
///    - Local persistence & Save Transport Fees button
class MyServicesScreen extends StatefulWidget {
  final String providerId;

  const MyServicesScreen({
    super.key,
    this.providerId = 'ravi_ac_01',
  });

  @override
  State<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);
  static const Color _unselectedGrey = Color(0xFFE2E8F0);

  static const List<_ServiceOption> _serviceOptions = [
    _ServiceOption(
      title: 'Plumbing',
      icon: Icons.build_rounded,
      iconColor: Color(0xFFEA900B),
      iconBgColor: Color(0xFFFFF4EA),
    ),
    _ServiceOption(
      title: 'Electrical Work',
      icon: Icons.bolt_rounded,
      iconColor: Color(0xFFF59E0B),
      iconBgColor: Color(0xFFFEF9E7),
    ),
    _ServiceOption(
      title: 'AC Service & Repair',
      icon: Icons.ac_unit_rounded,
      iconColor: Color(0xFF0284C7),
      iconBgColor: Color(0xFFE0F2FE),
    ),
    _ServiceOption(
      title: 'Home Appliances',
      icon: Icons.local_laundry_service_outlined,
      iconColor: Color(0xFF475569),
      iconBgColor: Color(0xFFF1F5F9),
    ),
    _ServiceOption(
      title: 'Carpentry',
      icon: Icons.edit_outlined,
      iconColor: Color(0xFFEA580C),
      iconBgColor: Color(0xFFFFF4EA),
    ),
    _ServiceOption(
      title: 'Painting',
      icon: Icons.format_paint_rounded,
      iconColor: Color(0xFFEA580C),
      iconBgColor: Color(0xFFFFF1EE),
    ),
  ];

  static const List<String> _experienceChoices = [
    'Less than 1 year',
    '1 - 2 years',
    '3 - 5 years',
    '5 - 10 years',
    'More than 10 years',
  ];

  _MyServicesTab _selectedTab = _MyServicesTab.services;

  // Services tab state
  late Set<String> _selectedServices;
  late String _selectedExperience;
  late final TextEditingController _bioController;

  // Transport Fees tab state
  late TransportFeeType _selectedFeeType;
  double _adminRatePerKm = 60.0;
  // Live app: the catalog services of the provider's approved categories, the
  // ones the provider chose (by service ID) and the ones saved on the backend.
  final List<_LiveService> _liveServices = [];
  final Set<String> _selectedLiveServiceIds = {};
  final Set<String> _registeredLiveServiceIds = {};
  bool _liveCatalogLoaded = false;
  // Live mode: show a loader until registration details arrive so the
  // placeholder state is never shown first.
  bool _liveLoading = !BookingRepository.isDemoMode;

  @override
  void initState() {
    super.initState();
    // Initialize services state
    // Live mode: no demo selections; the provider's registration details
    // are loaded from the backend in _loadLiveServices.
    final isDemo = BookingRepository.isDemoMode;
    _selectedServices = isDemo
        ? Set<String>.from(DemoServicesStore.selectedServices)
        : <String>{};
    _selectedExperience =
        _experienceChoices.contains(DemoServicesStore.experience)
            ? DemoServicesStore.experience
            : '5 - 10 years';
    _bioController =
        TextEditingController(text: isDemo ? DemoServicesStore.bio : '');

    // Initialize transport fees state from repository for the provider
    final transportSettings =
        TransportFeeRepository.instance.getSettings(widget.providerId);
    _selectedFeeType = transportSettings.feeType;
    _adminRatePerKm = transportSettings.chargePerKm > 0
        ? transportSettings.chargePerKm
        : 60.0;
    _loadLiveServices();
  }

  Future<void> _loadLiveServices() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) {
      if (mounted) setState(() => _liveLoading = false);
      return;
    }
    try {
      final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
      final providerApi = container.read(nearFixProviderApiRepositoryProvider);
      final coverage = await providerApi.getMyServiceCoverage();
      final providerId = coverage['providerId']?.toString() ?? '';
      if (providerId.isEmpty) {
        if (mounted) setState(() => _liveLoading = false);
        return;
      }
      // Registration details: approved categories, experience and description.
      final provider = await discovery.getProviderById(providerId);
      // What customers currently see: the provider's own choice or, before
      // they choose, every bookable service of their approved categories.
      final offered = await discovery.getProviderServices(providerId);
      final offeredIds = <String>{
        for (final item in offered) ?_serviceIdOf(item),
      };
      // The services the provider has actually chosen. A backend without
      // this endpoint only lists chosen services publicly.
      Set<String> registeredIds;
      try {
        registeredIds = <String>{
          for (final item in await providerApi.getMyServices())
            ?_serviceIdOf(item),
        };
      } catch (_) {
        registeredIds = offeredIds;
      }
      // Preselect what customers see, so saving keeps it unless changed.
      final preselected = registeredIds.isNotEmpty ? registeredIds : offeredIds;

      // Only the catalog services of the provider's approved categories are
      // listed here.
      final categories = provider['categories'] is List
          ? provider['categories'] as List
          : const [];
      final services = <_LiveService>[];
      final seen = <String>{};
      for (final category in categories.whereType<Map>()) {
        final categoryId = category['categoryId']?.toString() ??
            category['id']?.toString() ??
            '';
        if (categoryId.isEmpty) continue;
        final option =
            _optionForCategory(category['name']?.toString().trim() ?? '');
        final catalog = await discovery.getServicesInCategory(categoryId);
        for (final item in catalog) {
          final id = _serviceIdOf(item);
          final name = item['name']?.toString().trim() ?? '';
          if (id == null || name.isEmpty || item['isActive'] == false) {
            continue;
          }
          if (seen.add(id)) {
            services.add(
              _LiveService(id: id, name: name, categoryOption: option),
            );
          }
        }
      }

      final years = (provider['experienceYears'] as num?)?.toInt();
      final description = provider['description']?.toString().trim() ?? '';
      if (!mounted) return;
      setState(() {
        _liveLoading = false;
        _liveCatalogLoaded = true;
        _liveServices
          ..clear()
          ..addAll(services);
        _registeredLiveServiceIds
          ..clear()
          ..addAll(registeredIds);
        _selectedLiveServiceIds
          ..clear()
          ..addAll(preselected.where(seen.contains));
        if (years != null) _selectedExperience = _experienceForYears(years);
        if (description.isNotEmpty) _bioController.text = description;
      });
    } catch (_) {
      // Keep the screen usable when the catalog cannot be loaded.
      if (mounted) setState(() => _liveLoading = false);
    }
  }

  static String? _serviceIdOf(Map<String, dynamic> item) {
    final id = item['serviceId']?.toString() ?? item['id']?.toString() ?? '';
    return id.isEmpty ? null : id;
  }

  static const _ServiceOption _defaultCategoryOption = _ServiceOption(
    title: '',
    icon: Icons.home_repair_service_rounded,
    iconColor: Color(0xFFEA900B),
    iconBgColor: Color(0xFFFFF4EA),
  );

  /// The icon style of a backend category: its matching service row on this
  /// screen, or a general one for any other category (e.g. Vehicle Service).
  static _ServiceOption _optionForCategory(String category) {
    final title = _optionTitleForCategory(category);
    for (final option in _serviceOptions) {
      if (option.title == title) return option;
    }
    return _defaultCategoryOption;
  }

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  /// Maps a backend category name (e.g. "Painting", "AC Repair") to the
  /// matching service row title on this screen.
  static String? _optionTitleForCategory(String category) {
    String key(String v) =>
        v.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    const aliases = {
      'electrical': 'Electrical Work',
      'acrepair': 'AC Service & Repair',
      'appliancerepair': 'Home Appliances',
    };
    final k = key(category);
    if (k.isEmpty) return null;
    if (aliases.containsKey(k)) return aliases[k];
    for (final option in _serviceOptions) {
      if (key(option.title) == k) return option.title;
    }
    return null;
  }

  static String _experienceForYears(int years) {
    if (years < 1) return 'Less than 1 year';
    if (years <= 2) return '1 - 2 years';
    if (years <= 4) return '3 - 5 years';
    if (years <= 10) return '5 - 10 years';
    return 'More than 10 years';
  }

  void _toggleService(String title) {
    setState(() {
      if (_selectedServices.contains(title)) {
        _selectedServices.remove(title);
      } else {
        _selectedServices.add(title);
      }
    });
  }

  void _toggleLiveService(String serviceId) {
    setState(() {
      if (!_selectedLiveServiceIds.remove(serviceId)) {
        _selectedLiveServiceIds.add(serviceId);
      }
    });
  }

  bool _savingLiveServices = false;

  Future<void> _handleSaveServices() async {
    final l10n = NearFixLocalizations.of(context);
    final isDemo = BookingRepository.isDemoMode;
    if (isDemo ? _selectedServices.isEmpty : _selectedLiveServiceIds.isEmpty) {
      _showErrorSnackBar(l10n.errSelectAtLeastOneService);
      return;
    }

    if (!isDemo) {
      if (_savingLiveServices) return;
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container == null || !_liveCatalogLoaded) {
        _showErrorSnackBar(l10n.errSaveServicesFailed);
        return;
      }
      setState(() => _savingLiveServices = true);
      try {
        final providerApi =
            container.read(nearFixProviderApiRepositoryProvider);
        final shownIds = {for (final service in _liveServices) service.id};
        final desiredIds = Set<String>.from(_selectedLiveServiceIds);
        // Register the newly chosen services first, so the provider never
        // ends up without any service if a later call fails.
        for (final id in desiredIds.difference(_registeredLiveServiceIds)) {
          await providerApi.registerMyService(id);
          _registeredLiveServiceIds.add(id);
        }
        // Only services of the approved categories shown here are removed.
        final removed = _registeredLiveServiceIds
            .intersection(shownIds)
            .difference(desiredIds);
        for (final id in removed) {
          await providerApi.deleteMyService(id);
          _registeredLiveServiceIds.remove(id);
        }
      } catch (_) {
        if (!mounted) return;
        setState(() => _savingLiveServices = false);
        _showErrorSnackBar(l10n.errSaveServicesFailed);
        return;
      }
      if (mounted) setState(() => _savingLiveServices = false);
    } else {
      // Save entered selections, experience, and bio to session state
      DemoServicesStore.update(
        newServices: _selectedServices,
        newExperience: _selectedExperience,
        newBio: _bioController.text,
      );
    }

    if (!mounted) return;
    _showSuccessSnackBar(l10n.msgServicesSavedSuccess);
    Navigator.of(context).pop(true);
  }

  void _handleSaveTransportFees() {
    final l10n = NearFixLocalizations.of(context);

    if (_selectedFeeType == TransportFeeType.fixed) {
      _showErrorSnackBar(l10n.unsupportedFixedFeeNotice);
      return;
    }

    final currentSettings =
        TransportFeeRepository.instance.getSettings(widget.providerId);
    final updatedSettings = currentSettings.copyWith(
      feeType: _selectedFeeType,
      chargePerKm: _adminRatePerKm,
    );

    TransportFeeRepository.instance.saveSettings(updatedSettings);

    _showSuccessSnackBar(l10n.msgTransportFeesSavedSuccess);
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _darkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16A34A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: _offWhite,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(context, l10n),
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: _selectedTab == _MyServicesTab.services
                      ? _buildServicesTabBody(l10n)
                      : _buildTransportFeesTabBody(l10n),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, NearFixLocalizations l10n) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: l10n.back,
                  button: true,
                  child: NearFixTapSpotlightTarget(
                    borderRadius: 22,
                    isCircle: true,
                    isNavigation: true,
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF5EB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: _darkNavy,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                l10n.myServices,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _darkNavy,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Interactive Two-Tab Header: Services & Transport Fees
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                key: const Key('tab_services'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_selectedTab != _MyServicesTab.services) {
                    setState(() => _selectedTab = _MyServicesTab.services);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.services,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _selectedTab == _MyServicesTab.services
                            ? _primaryOrange
                            : _slateGrey,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 3.5,
                      width: 140,
                      decoration: BoxDecoration(
                        color: _selectedTab == _MyServicesTab.services
                            ? _primaryOrange
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                key: const Key('tab_transport_fees'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_selectedTab != _MyServicesTab.transportFees) {
                    setState(() => _selectedTab = _MyServicesTab.transportFees);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.transportFees,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _selectedTab == _MyServicesTab.transportFees
                            ? _primaryOrange
                            : _slateGrey,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 3.5,
                      width: 140,
                      decoration: BoxDecoration(
                        color: _selectedTab == _MyServicesTab.transportFees
                            ? _primaryOrange
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Divider(
          height: 1,
          thickness: 1,
          color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 1: SERVICES (PRESERVED IMPLEMENTATION)
  // -------------------------------------------------------------
  Widget _buildServicesTabBody(NearFixLocalizations l10n) {
    if (_liveLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(
          child: CircularProgressIndicator(color: _primaryOrange),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSelectServicesSection(l10n),
        const SizedBox(height: 22),
        _buildExperienceSection(l10n),
        const SizedBox(height: 22),
        _buildAboutYouSection(l10n),
        const SizedBox(height: 28),
        // Live mode: experience and bio are registration details edited from
        // Edit Profile; Save stores only the chosen services.
        if (BookingRepository.isDemoMode || _liveServices.isNotEmpty)
          _buildSaveButton(
            label: l10n.save,
            onTap: _handleSaveServices,
            key: const Key('btn_save_services'),
          ),
      ],
    );
  }

  Widget _buildSelectServicesSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.selectServicesHero,
          style: const TextStyle(
            fontSize: 18.5,
            fontWeight: FontWeight.w900,
            color: _darkNavy,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          BookingRepository.isDemoMode
              ? l10n.chooseServicesProvided
              : l10n.chooseServicesFromApprovedCategory,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: _slateGrey,
          ),
        ),
        const SizedBox(height: 14),
        if (BookingRepository.isDemoMode)
          ..._serviceOptions.map((service) {
            final isSelected = _selectedServices.contains(service.title);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildServiceRow(
                service,
                isSelected,
                l10n,
                onTap: () => _toggleService(service.title),
              ),
            );
          })
        else if (_liveServices.isEmpty)
          Padding(
            key: const Key('my_services_none_in_category'),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _liveCatalogLoaded
                  ? l10n.noServicesInApprovedCategory
                  : l10n.errSaveServicesFailed,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _slateGrey,
              ),
            ),
          )
        else
          ..._liveServices.map((service) {
            final isSelected = _selectedLiveServiceIds.contains(service.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildServiceRow(
                service.categoryOption,
                isSelected,
                l10n,
                title: service.name,
                key: ValueKey('my_service_${service.id}'),
                onTap: _savingLiveServices
                    ? null
                    : () => _toggleLiveService(service.id),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildServiceRow(
    _ServiceOption service,
    bool isSelected,
    NearFixLocalizations l10n, {
    String? title,
    Key? key,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isSelected ? const Color(0xFFFED7AA) : const Color(0xFFF1F5F9),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08161B35),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: service.iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  service.icon,
                  color: service.iconColor,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title ?? l10n.serviceTitle(service.title),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _darkNavy,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? _primaryOrange : _unselectedGrey,
                borderRadius: BorderRadius.circular(6),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExperienceSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.yearsOfExperience,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: _darkNavy,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06161B35),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedExperience,
              isExpanded: true,
              icon: BookingRepository.isDemoMode
                  ? const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _darkNavy,
                      size: 26,
                    )
                  : const SizedBox.shrink(),
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _darkNavy,
              ),
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(14),
              items: _experienceChoices.map((choice) {
                return DropdownMenuItem<String>(
                  value: choice,
                  child: Text(
                    l10n.experienceChoice(choice),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _darkNavy,
                    ),
                  ),
                );
              }).toList(),
              onChanged: !BookingRepository.isDemoMode
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _selectedExperience = value;
                        });
                      }
                    },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAboutYouSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                l10n.aboutYou,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: _darkNavy,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.briefBio,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: _slateGrey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06161B35),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _bioController,
                readOnly: !BookingRepository.isDemoMode,
                maxLines: 4,
                minLines: 3,
                maxLength: 500,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                buildCounter: (
                  context, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) =>
                    null,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: l10n.aboutYouHint,
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: _darkNavy,
                  height: 1.4,
                ),
                onChanged: (text) => setState(() {}),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  '${_bioController.text.length}/500',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _slateGrey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 2: TRANSPORT FEES CONFIGURATION
  // -------------------------------------------------------------
  Widget _buildTransportFeesTabBody(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.transportFeeSettings,
          style: const TextStyle(
            fontSize: 18.5,
            fontWeight: FontWeight.w900,
            color: _darkNavy,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          l10n.transportFeeSettingsSubtitle,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: _slateGrey,
          ),
        ),
        const SizedBox(height: 16),

        // Legacy unsupported Fixed Fee notice if provider had fixed fee saved
        if (_selectedFeeType == TransportFeeType.fixed) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.unsupportedFixedFeeNotice,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Two selectable transport fee options (Single Selection)
        _buildFeeTypeCard(
          key: const Key('option_free_transport'),
          type: TransportFeeType.free,
          title: l10n.freeTransport,
          subtitle: l10n.freeTransportSubtitle,
          icon: Icons.local_shipping_outlined,
          l10n: l10n,
        ),
        const SizedBox(height: 10),
        _buildFeeTypeCard(
          key: const Key('option_distance_fee'),
          type: TransportFeeType.distanceBased,
          title: l10n.distanceBasedFee,
          subtitle: l10n.distanceBasedFeeSubtitle,
          icon: Icons.alt_route_rounded,
          l10n: l10n,
        ),
        const SizedBox(height: 20),

        // Dynamic fee display depending on fee type
        if (_selectedFeeType == TransportFeeType.free)
          _buildFreeTransportInfoCard(l10n)
        else if (_selectedFeeType == TransportFeeType.distanceBased)
          _buildAdminControlledRateSection(l10n),

        const SizedBox(height: 18),

        // Humanitarian assistance & billing disclaimer
        _buildDisclaimerSection(l10n),

        const SizedBox(height: 26),

        // Save Transport Fees button
        _buildSaveButton(
          label: l10n.saveTransportFees,
          onTap: _handleSaveTransportFees,
          key: const Key('btn_save_transport_fees'),
        ),
      ],
    );
  }

  Widget _buildFeeTypeCard({
    required Key key,
    required TransportFeeType type,
    required String title,
    required String subtitle,
    required IconData icon,
    required NearFixLocalizations l10n,
  }) {
    final isSelected = _selectedFeeType == type;

    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _selectedFeeType = type;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isSelected ? _primaryOrange : const Color(0xFFF1F5F9),
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _primaryOrange.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x08161B35),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFFFF4EA)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: isSelected ? _primaryOrange : _slateGrey,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? _darkNavy : const Color(0xFF334155),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _slateGrey,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Custom Radio Indicator
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? _primaryOrange : _unselectedGrey,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _primaryOrange,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFreeTransportInfoCard(NearFixLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF16A34A),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Transport fee is set to LKR 0. Customers will not be charged any travel or transport fees.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF166534),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminControlledRateSection(NearFixLocalizations l10n) {
    final rateStr = _adminRatePerKm % 1 == 0
        ? _adminRatePerKm.toInt().toString()
        : _adminRatePerKm.toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06161B35),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l10n.chargePerKmLabel,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _darkNavy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: _slateGrey,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Text(
                  'LKR $rateStr / km',
                  key: const Key('display_admin_rate_per_km'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _primaryOrange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: _slateGrey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.transportRateManagedByAdmin,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: _slateGrey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDisclaimerSection(NearFixLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: _primaryOrange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.transportFeeHelpPaidOnly,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.cloud_sync_outlined,
                size: 14,
                color: _slateGrey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.localSimulationNotice,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: _slateGrey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // REUSABLE SAVE BUTTON
  // -------------------------------------------------------------
  Widget _buildSaveButton({
    required String label,
    required VoidCallback onTap,
    required Key key,
  }) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: onTap,
      child: Container(
        key: key,
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_primaryOrange, _goldenYellow],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _primaryOrange.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}
