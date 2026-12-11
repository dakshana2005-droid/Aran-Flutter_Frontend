import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';

/// Filter options for Screen 4 (Top Professionals Near You).
enum ProviderFilterType { all, within5km, topRated, availableNow }

/// Data model representing a professional provider in Screen 4.
class ProfessionalProvider {
  const ProfessionalProvider({
    required this.id,
    required this.name,
    required this.category,
    required this.avatarAsset,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.isAvailable,
    required this.services,
  });

  final String id;
  final String name;
  final String category;
  final String avatarAsset;
  final double rating;
  final int reviewCount;
  /// Null when the provider has not saved a location yet.
  final double? distanceKm;
  final bool isAvailable;
  final List<String> services;
}

/// Screen 4: NearFix Top Professionals Near You
///
/// Visual source of truth: Screen 4 of NearFix Customer Workflow.
/// Displays:
/// - Rounded white back button on the left, centred title & dynamic subtitle
/// - Filter chips: All, Within 5 km, Top Rated, Available Now
/// - Map preview with confirmed area, customer blue dot, orange provider pins,
///   and white "[count] providers nearby" pill
/// - Category-appropriate provider cards with circular photos, bold navy names,
///   green/grey availability badge, orange star rating, reviews, distance, and tags
/// - Pinned or scrollable mobile layout without Home bottom navigation
class TopProfessionalsScreen extends StatefulWidget {
  const TopProfessionalsScreen({
    super.key,
    required this.selectedCategory,
    required this.confirmedLocation,
    this.isPicker = false,
    this.latitude,
    this.longitude,
  });

  final String selectedCategory;
  final String confirmedLocation;
  final bool isPicker;
  final double? latitude;
  final double? longitude;

  @override
  State<TopProfessionalsScreen> createState() => _TopProfessionalsScreenState();
}

class _TopProfessionalsScreenState extends State<TopProfessionalsScreen> {
  ProviderFilterType _activeFilter = ProviderFilterType.all;
  List<ProfessionalProvider>? _liveProviders;

  @override
  void initState() {
    super.initState();
    if (BookingRepository.isDemoMode) {
      _liveProviders = _getBaseProvidersForCategory(widget.selectedCategory);
    } else {
      _loadLiveProviders();
    }
  }

  Future<void> _loadLiveProviders() async {
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) {
      setState(() => _liveProviders = const []);
      return;
    }
    try {
      final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
      final rows = await discovery.searchServices(
        query: widget.selectedCategory,
        categoryId: null,
        latitude: widget.latitude,
        longitude: widget.longitude,
      );
      if (!mounted) return;
      final providers = <ProfessionalProvider>[];
      for (final row in rows) {
        final id = row['providerId']?.toString();
        final name = row['displayName']?.toString();
        if (id == null || name == null) continue;
        final categories = row['categories'];
        final services = categories is List
            ? categories
                  .whereType<Map>()
                  .map((item) => item['name']?.toString() ?? '')
                  .where((item) => item.isNotEmpty)
                  .toList()
            : const <String>[];
        providers.add(
          ProfessionalProvider(
            id: id,
            name: name,
            category: widget.selectedCategory,
            avatarAsset: 'assets/images/nearfix/provider_avatar.png',
            rating:
                ((row['rating'] as Map?)?['averageRating'] as num?)
                    ?.toDouble() ??
                0,
            reviewCount:
                ((row['rating'] as Map?)?['publishedCount'] as num?)?.toInt() ??
                0,
            distanceKm: (row['approximateDistanceMeters'] as num?) == null
                ? null
                : (row['approximateDistanceMeters'] as num).toDouble() / 1000,
            isAvailable: row['isAvailable'] == true,
            services: services,
          ),
        );
      }
      setState(() => _liveProviders = providers);
    } catch (_) {
      if (!mounted) return;
      setState(() => _liveProviders = const []);
    }
  }

  /// Category-appropriate sample providers, used only by the demo build
  /// (NEARFIX_DEMO_MODE); the live app shows real providers only.
  List<ProfessionalProvider> _getBaseProvidersForCategory(String category) {
    final catLower = category.toLowerCase().trim();

    if (catLower.contains('ac repair') || catLower.contains('ac')) {
      return [
        ProfessionalProvider(
          id: 'ravi_ac_01',
          name: 'Ravi AC Service',
          category: 'AC Repair',
          avatarAsset: ProviderRepository.getAvatarAsset('ravi_ac_01'),
          rating: 4.8,
          reviewCount: 124,
          distanceKm: 1.2,
          isAvailable: true,
          services: const ['AC Repair', 'AC Installation'],
        ),
        ProfessionalProvider(
          id: 'metro_cool_02',
          name: 'Metro Cool Services',
          category: 'AC Repair',
          avatarAsset: ProviderRepository.getAvatarAsset('metro_cool_02'),
          rating: 4.6,
          reviewCount: 98,
          distanceKm: 2.4,
          isAvailable: true,
          services: const ['AC Repair', 'Gas Refilling'],
        ),
        ProfessionalProvider(
          id: 'smart_ac_03',
          name: 'Smart AC Solutions',
          category: 'AC Repair',
          avatarAsset: ProviderRepository.getAvatarAsset('smart_ac_03'),
          rating: 4.9,
          reviewCount: 156,
          distanceKm: 5.8,
          isAvailable: false,
          services: const ['AC Repair', 'Full Service'],
        ),
      ];
    } else if (catLower.contains('plumb')) {
      return [
        ProfessionalProvider(
          id: 'kamal_plumb_01',
          name: 'Kamal Plumbing Works',
          category: 'Plumbing',
          avatarAsset: ProviderRepository.getAvatarAsset('kamal_plumb_01'),
          rating: 4.9,
          reviewCount: 142,
          distanceKm: 1.5,
          isAvailable: true,
          services: const ['Plumbing', 'Pipe Repair'],
        ),
        ProfessionalProvider(
          id: 'colombo_pipe_02',
          name: 'Colombo Pipe Care',
          category: 'Plumbing',
          avatarAsset: ProviderRepository.getAvatarAsset('colombo_pipe_02'),
          rating: 4.7,
          reviewCount: 86,
          distanceKm: 3.1,
          isAvailable: true,
          services: const ['Plumbing', 'Leak Detection'],
        ),
        ProfessionalProvider(
          id: 'city_drain_03',
          name: 'City Drainage Solutions',
          category: 'Plumbing',
          avatarAsset: ProviderRepository.getAvatarAsset('city_drain_03'),
          rating: 4.5,
          reviewCount: 64,
          distanceKm: 6.4,
          isAvailable: false,
          services: const ['Plumbing', 'Drain Cleaning'],
        ),
      ];
    } else if (catLower.contains('electr')) {
      return [
        ProfessionalProvider(
          id: 'lanka_power_01',
          name: 'Lanka Power Electricals',
          category: 'Electrical',
          avatarAsset: ProviderRepository.getAvatarAsset('lanka_power_01'),
          rating: 4.8,
          reviewCount: 110,
          distanceKm: 1.8,
          isAvailable: true,
          services: const ['Electrical', 'Wiring'],
        ),
        ProfessionalProvider(
          id: 'apex_electric_02',
          name: 'Apex Electric Works',
          category: 'Electrical',
          avatarAsset: ProviderRepository.getAvatarAsset('apex_electric_02'),
          rating: 4.6,
          reviewCount: 72,
          distanceKm: 2.9,
          isAvailable: true,
          services: const ['Electrical', 'Lighting'],
        ),
        ProfessionalProvider(
          id: 'voltguard_03',
          name: 'VoltGuard Solutions',
          category: 'Electrical',
          avatarAsset: ProviderRepository.getAvatarAsset('voltguard_03'),
          rating: 4.9,
          reviewCount: 130,
          distanceKm: 7.2,
          isAvailable: false,
          services: const ['Electrical', 'Appliance Setup'],
        ),
      ];
    } else {
      final slug = catLower.replaceAll(' ', '_');
      return [
        ProfessionalProvider(
          id: '${slug}_pro_01',
          name: 'Colombo Pro ${widget.selectedCategory}',
          category: widget.selectedCategory,
          avatarAsset: ProviderRepository.getAvatarAsset('${slug}_pro_01'),
          rating: 4.8,
          reviewCount: 104,
          distanceKm: 2.1,
          isAvailable: true,
          services: [widget.selectedCategory, 'Standard Service'],
        ),
        ProfessionalProvider(
          id: '${slug}_master_02',
          name: 'Master ${widget.selectedCategory} Care',
          category: widget.selectedCategory,
          avatarAsset: ProviderRepository.getAvatarAsset('${slug}_master_02'),
          rating: 4.7,
          reviewCount: 88,
          distanceKm: 3.5,
          isAvailable: true,
          services: [widget.selectedCategory, 'Emergency Fix'],
        ),
        ProfessionalProvider(
          id: '${slug}_elite_03',
          name: 'Elite ${widget.selectedCategory} Experts',
          category: widget.selectedCategory,
          avatarAsset: ProviderRepository.getAvatarAsset('${slug}_elite_03'),
          rating: 4.9,
          reviewCount: 120,
          distanceKm: 6.0,
          isAvailable: false,
          services: [widget.selectedCategory, 'Full Maintenance'],
        ),
      ];
    }
  }

  List<ProfessionalProvider> _getFilteredProviders() {
    final base = _liveProviders ?? const <ProfessionalProvider>[];

    switch (_activeFilter) {
      case ProviderFilterType.all:
        return base;
      case ProviderFilterType.within5km:
        return base.where((p) => p.distanceKm != null && p.distanceKm! <= 5.0).toList();
      case ProviderFilterType.topRated:
        final list = List<ProfessionalProvider>.from(base);
        list.sort((a, b) => b.rating.compareTo(a.rating));
        return list;
      case ProviderFilterType.availableNow:
        return base.where((p) => p.isAvailable).toList();
    }
  }

  void _onProviderTapped(ProfessionalProvider provider) {
    if (widget.isPicker) {
      context.pop(provider.id);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/providers/${provider.id}?location=${Uri.encodeComponent(widget.confirmedLocation)}&category=${Uri.encodeComponent(widget.selectedCategory)}',
        extra: {
          'providerId': provider.id,
          'location': widget.confirmedLocation,
          'category': widget.selectedCategory,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
      );
    } else {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Provider Profile for ${provider.name} is pending Screen 5 implementation.',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _getShortLocation() {
    final loc = widget.confirmedLocation.trim();
    if (loc.contains(',')) {
      return loc.split(',').first.trim();
    }
    return loc.isNotEmpty ? loc : 'Colombo';
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _getFilteredProviders();
    final count = filteredList.length;
    final shortLocation = _getShortLocation();

    return Scaffold(
      backgroundColor: const Color(
        0xFFF1F5F9,
      ), // Slate frame for desktop preview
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
              child: Column(
                children: [
                  // Scrollable Main Content
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 6),

                          // Top Navigation Header with small white back button
                          _buildTopHeader(count, shortLocation),

                          const SizedBox(height: 18),

                          // Filter Chips: All, Within 5 km, Top Rated, Available Now
                          _buildFilterChipsRow(),

                          const SizedBox(height: 18),

                          // Providers List (nothing is shown until the live
                          // search finishes, so no demo data flashes first).
                          if (_liveProviders == null)
                            const Padding(
                              padding: EdgeInsets.only(top: 80),
                              child: CircularProgressIndicator(
                                color: AppTheme.primaryOrange,
                              ),
                            )
                          else if (filteredList.isEmpty)
                            _buildEmptyState()
                          else ...[
                            _buildMapPreviewCard(count),
                            const SizedBox(height: 18),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredList.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return _buildProviderCard(filteredList[index]);
                              },
                            ),
                          ],

                          const SizedBox(height: 24),
                        ],
                      ),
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

  Widget _buildTopHeader(int count, String shortLocation) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Left-aligned circular white back button
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.darkNavy,
                  size: 20,
                ),
              ),
            ),
          ),
        ),

        // Centred Title and Subtitle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 46),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NearFixCustomerText(
                'Top Professionals Near You',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                NearFixLocalizations.customerOf(context)
                    .customerProviderResults(
                      count,
                      widget.selectedCategory,
                      shortLocation,
                    ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13,
                  height: 1.35,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChipsRow() {
    final filters = [
      (ProviderFilterType.all, 'All'),
      (ProviderFilterType.within5km, 'Within 5 km'),
      (ProviderFilterType.topRated, 'Top Rated'),
      (ProviderFilterType.availableNow, 'Available Now'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((f) {
          final isSelected = _activeFilter == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              key: ValueKey('filter_chip_${f.$2}'),
              onTap: () {
                setState(() {
                  _activeFilter = f.$1;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primaryOrange : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryOrange
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? const Color(0x30FE5800)
                          : const Color(0x06000000),
                      blurRadius: isSelected ? 8 : 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: NearFixCustomerText(
                  f.$2,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppTheme.darkNavy,
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMapPreviewCard(int count) {
    final cityType = _getMapCityType(widget.confirmedLocation);

    return Container(
      height: 148,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            return Stack(
              children: [
                // 1. Detailed city-specific street map & landmarks
                Positioned.fill(
                  child: _buildCityMapContent(cityType, width, height, count),
                ),

                // 2. Subtle top-right "Demo map" pill
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(235),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A0F172A),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const NearFixCustomerText(
                      'Demo map',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                ),

                // 3. Floating bottom-center "[count] providers nearby" pill
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x18000000),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.rotate(
                            angle: 45 * 3.1415926535 / 180,
                            child: const Icon(
                              Icons.navigation_rounded,
                              color: AppTheme.primaryOrange,
                              size: 14,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            NearFixLocalizations.customerOf(context)
                                .customerNearbyProviders(count),
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  MapCityType _getMapCityType(String location) {
    final loc = location.toLowerCase().trim();
    if (loc.isEmpty ||
        loc.contains('colombo') ||
        loc.contains('kollupitiya') ||
        loc.contains('bambalapitiya') ||
        loc.contains('cinnamon') ||
        loc.contains('wellawatte') ||
        loc.contains('borella') ||
        loc.contains('galle road')) {
      return MapCityType.colombo;
    } else if (loc.contains('kandy') ||
        loc.contains('peradeniya') ||
        loc.contains('katugastota')) {
      return MapCityType.kandy;
    } else if (loc.contains('jaffna') || loc.contains('nallur')) {
      return MapCityType.jaffna;
    }
    return MapCityType.fallback;
  }

  Widget _buildCityMapContent(
    MapCityType cityType,
    double width,
    double height,
    int count,
  ) {
    switch (cityType) {
      case MapCityType.colombo:
        return Stack(
          children: [
            // Vector Map Drawing
            Positioned.fill(child: CustomPaint(painter: _ColomboMapPainter())),

            // Readable Neighborhood and Street Labels
            Positioned(
              left: width * 0.16,
              top: height * 0.12,
              child: _buildStreetLabel('Galle Rd'),
            ),
            Positioned(
              left: width * 0.24,
              top: height * 0.62,
              child: _buildAreaLabel('Kollupitiya'),
            ),
            Positioned(
              left: width * 0.38,
              top: height * 0.32,
              child: _buildStreetLabel('Flower Rd'),
            ),
            Positioned(
              right: width * 0.08,
              top: height * 0.14,
              child: _buildWaterLabel('Beira Lake'),
            ),
            Positioned(
              left: width * 0.60,
              top: height * 0.54,
              child: _buildParkLabel('Viharamahadevi Park'),
            ),

            // Customer Blue Location Dot (Kollupitiya area)
            Positioned(
              left: width * 0.25,
              top: height * 0.46,
              child: const _MiniBlueDot(),
            ),

            // Nearby Provider Orange Pins
            Positioned(
              left: width * 0.21,
              top: height * 0.20,
              child: const _MiniOrangePin(label: 'Ravi'),
            ),
            Positioned(
              left: width * 0.50,
              top: height * 0.22,
              child: const _MiniOrangePin(label: 'Metro'),
            ),
            Positioned(
              right: width * 0.14,
              top: height * 0.48,
              child: const _MiniOrangePin(label: 'Smart'),
            ),
          ],
        );

      case MapCityType.kandy:
        return Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _KandyMapPainter())),

            Positioned(
              left: width * 0.06,
              top: height * 0.32,
              child: _buildStreetLabel('Dalada Veediya'),
            ),
            Positioned(
              left: width * 0.14,
              top: height * 0.74,
              child: _buildStreetLabel('Peradeniya Rd'),
            ),
            Positioned(
              left: width * 0.24,
              top: height * 0.16,
              child: _buildAreaLabel('Kandy City Centre'),
            ),
            Positioned(
              right: width * 0.16,
              top: height * 0.58,
              child: _buildWaterLabel('Kandy Lake'),
            ),

            // Customer Blue Location Dot
            Positioned(
              left: width * 0.32,
              top: height * 0.42,
              child: const _MiniBlueDot(),
            ),

            // Nearby Provider Orange Pins
            Positioned(
              left: width * 0.18,
              top: height * 0.58,
              child: const _MiniOrangePin(label: 'Provider 1'),
            ),
            Positioned(
              left: width * 0.52,
              top: height * 0.24,
              child: const _MiniOrangePin(label: 'Provider 2'),
            ),
            Positioned(
              right: width * 0.12,
              top: height * 0.38,
              child: const _MiniOrangePin(label: 'Provider 3'),
            ),
          ],
        );

      case MapCityType.jaffna:
        return Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _JaffnaMapPainter())),

            Positioned(
              left: width * 0.32,
              top: height * 0.12,
              child: _buildStreetLabel('KKS Road'),
            ),
            Positioned(
              left: width * 0.06,
              top: height * 0.42,
              child: _buildStreetLabel('Hospital Rd'),
            ),
            Positioned(
              left: width * 0.12,
              top: height * 0.62,
              child: _buildAreaLabel('Jaffna Fort'),
            ),
            Positioned(
              right: width * 0.14,
              top: height * 0.80,
              child: _buildWaterLabel('Jaffna Lagoon'),
            ),

            // Customer Blue Location Dot
            Positioned(
              left: width * 0.40,
              top: height * 0.44,
              child: const _MiniBlueDot(),
            ),

            // Nearby Provider Orange Pins
            Positioned(
              left: width * 0.22,
              top: height * 0.24,
              child: const _MiniOrangePin(label: 'Provider 1'),
            ),
            Positioned(
              left: width * 0.62,
              top: height * 0.38,
              child: const _MiniOrangePin(label: 'Provider 2'),
            ),
            Positioned(
              right: width * 0.14,
              top: height * 0.24,
              child: const _MiniOrangePin(label: 'Provider 3'),
            ),
          ],
        );

      case MapCityType.fallback:
        final locName = _getShortLocation();
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _GenericCityMapPainter()),
            ),

            Positioned(
              left: width * 0.08,
              top: height * 0.38,
              child: _buildStreetLabel('Main Street'),
            ),
            Positioned(
              left: width * 0.36,
              top: height * 0.14,
              child: _buildStreetLabel('Station Rd'),
            ),
            Positioned(
              left: width * 0.20,
              top: height * 0.58,
              child: _buildAreaLabel('$locName Area'),
            ),
            Positioned(
              left: width * 0.62,
              top: height * 0.30,
              child: _buildParkLabel('City Park'),
            ),

            // Customer Blue Location Dot
            Positioned(
              left: width * 0.38,
              top: height * 0.40,
              child: const _MiniBlueDot(),
            ),

            // Nearby Provider Orange Pins
            Positioned(
              left: width * 0.20,
              top: height * 0.22,
              child: const _MiniOrangePin(label: 'Provider 1'),
            ),
            Positioned(
              left: width * 0.55,
              top: height * 0.24,
              child: const _MiniOrangePin(label: 'Provider 2'),
            ),
            Positioned(
              right: width * 0.14,
              top: height * 0.55,
              child: const _MiniOrangePin(label: 'Provider 3'),
            ),
          ],
        );
    }
  }

  Widget _buildAreaLabel(String text) {
    return IgnorePointer(
      child: NearFixCustomerText(
        text,
        style: const TextStyle(
          color: Color(0xFF334155),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          shadows: [
            Shadow(color: Colors.white, blurRadius: 4),
            Shadow(color: Colors.white, blurRadius: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildStreetLabel(String text) {
    return IgnorePointer(
      child: NearFixCustomerText(
        text,
        style: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          shadows: [
            Shadow(color: Colors.white, blurRadius: 3),
            Shadow(color: Colors.white, blurRadius: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildWaterLabel(String text) {
    return IgnorePointer(
      child: NearFixCustomerText(
        text,
        style: const TextStyle(
          color: Color(0xFF0284C7),
          fontSize: 9,
          fontWeight: FontWeight.w600,
          fontStyle: FontStyle.italic,
          letterSpacing: -0.1,
          shadows: [Shadow(color: Colors.white, blurRadius: 3)],
        ),
      ),
    );
  }

  Widget _buildParkLabel(String text) {
    return IgnorePointer(
      child: NearFixCustomerText(
        text,
        style: const TextStyle(
          color: Color(0xFF16A34A),
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          shadows: [Shadow(color: Colors.white, blurRadius: 3)],
        ),
      ),
    );
  }

  Widget _buildProviderCard(ProfessionalProvider provider) {
    return GestureDetector(
      key: ValueKey('provider_card_${provider.id}'),
      onTap: () => _onProviderTapped(provider),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A0F172A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Circular Provider Photo with orange border ring
            NearFixProviderAvatar(
              providerId: provider.id,
              providerName: provider.name,
              avatarAsset: provider.avatarAsset,
              size: 52,
              borderWidth: 1.8,
            ),
            const SizedBox(width: 14),

            // Provider Info Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Provider Name
                  Text(
                    provider.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Availability Badge (Green or Grey)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: provider.isAvailable
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: provider.isAvailable
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF94A3B8),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        NearFixCustomerText(
                          provider.isAvailable ? 'Available Now' : 'Offline',
                          style: TextStyle(
                            color: provider.isAvailable
                                ? const Color(0xFF15803D)
                                : const Color(0xFF64748B),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Rating, Reviews & Distance (Responsive Wrap to prevent overflow)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFF59E0B),
                            size: 16,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            provider.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            NearFixLocalizations.customerOf(context)
                                .customerReviewsCount(provider.reviewCount),
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (provider.distanceKm != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: Color(0xFF64748B),
                            size: 14,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${provider.distanceKm!.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Service Tags Pills
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: provider.services.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: const [
          Icon(Icons.search_off_rounded, size: 48, color: Color(0xFF94A3B8)),
          SizedBox(height: 12),
          NearFixCustomerText(
            'No professionals match this filter',
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          NearFixCustomerText(
            'Try selecting "All" to view all available providers in your area.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/// Supported city map types for Screen 4 preview
enum MapCityType { colombo, kandy, jaffna, fallback }

/// Detailed light-coloured street map painter for Colombo area (Kollupitiya / Galle Rd)
class _ColomboMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background
    final bgPaint = Paint()..color = const Color(0xFFF8FAFC);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Indian Ocean on West Coast (Left)
    final oceanPaint = Paint()..color = const Color(0xFFE0F2FE);
    final oceanBorderPaint = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final oceanPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.10, 0)
      ..cubicTo(
        size.width * 0.08,
        size.height * 0.35,
        size.width * 0.12,
        size.height * 0.65,
        size.width * 0.09,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(oceanPath, oceanPaint);
    canvas.drawPath(oceanPath, oceanBorderPaint);

    // 3. Beira Lake (Top-East water body)
    final lakePaint = Paint()..color = const Color(0xFFE0F2FE);
    final lakeBorder = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final lakePath = Path()
      ..moveTo(size.width * 0.72, 0)
      ..cubicTo(
        size.width * 0.70,
        size.height * 0.18,
        size.width * 0.78,
        size.height * 0.36,
        size.width * 0.92,
        size.height * 0.30,
      )
      ..cubicTo(
        size.width * 0.98,
        size.height * 0.24,
        size.width,
        size.height * 0.14,
        size.width,
        0,
      )
      ..close();
    canvas.drawPath(lakePath, lakePaint);
    canvas.drawPath(lakePath, lakeBorder);

    // 4. Viharamahadevi Park (Green Park area)
    final parkPaint = Paint()..color = const Color(0xFFDCFCE7);
    final parkBorder = Paint()
      ..color = const Color(0xFFBBF7D0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final parkRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.58,
        size.height * 0.44,
        size.width * 0.24,
        size.height * 0.44,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(parkRect, parkPaint);
    canvas.drawRRect(parkRect, parkBorder);

    // 5. Network of secondary thin streets (Grid & Crossings)
    final thinStreetPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final crossStreets = [
      Path()
        ..moveTo(size.width * 0.10, size.height * 0.18)
        ..lineTo(size.width, size.height * 0.15),
      Path()
        ..moveTo(size.width * 0.09, size.height * 0.38)
        ..lineTo(size.width, size.height * 0.40),
      Path()
        ..moveTo(size.width * 0.11, size.height * 0.58)
        ..lineTo(size.width * 0.58, size.height * 0.58),
      Path()
        ..moveTo(size.width * 0.10, size.height * 0.78)
        ..lineTo(size.width, size.height * 0.82),
      Path()
        ..moveTo(size.width * 0.10, size.height * 0.92)
        ..lineTo(size.width, size.height * 0.95),
      Path()
        ..moveTo(size.width * 0.48, 0)
        ..lineTo(size.width * 0.46, size.height),
      Path()
        ..moveTo(size.width * 0.86, size.height * 0.35)
        ..lineTo(size.width * 0.88, size.height),
      Path()
        ..moveTo(size.width * 0.36, size.height * 0.18)
        ..lineTo(size.width * 0.58, size.height * 0.44),
    ];
    for (final street in crossStreets) {
      canvas.drawPath(street, thinStreetPaint);
    }

    // 6. Highlighted Main Roads (Galle Rd, Duplication Rd & Dharmapala Mawatha)
    final mainRoadOutline = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    final mainRoadSurface = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Galle Road (North-South along coast)
    final galleRoad = Path()
      ..moveTo(size.width * 0.19, -5)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.35,
        size.width * 0.20,
        size.height * 0.65,
        size.width * 0.18,
        size.height + 5,
      );
    canvas.drawPath(galleRoad, mainRoadOutline);
    canvas.drawPath(galleRoad, mainRoadSurface);

    // Duplication Road (R. A. De Mel Mawatha)
    final dupRoad = Path()
      ..moveTo(size.width * 0.35, -5)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.4,
        size.width * 0.36,
        size.height * 0.7,
        size.width * 0.35,
        size.height + 5,
      );
    canvas.drawPath(dupRoad, mainRoadOutline);
    canvas.drawPath(dupRoad, mainRoadSurface);

    // Dharmapala Mawatha / Green Path
    final greenPathArtery = Path()
      ..moveTo(size.width * 0.19, size.height * 0.38)
      ..lineTo(size.width + 5, size.height * 0.40);
    canvas.drawPath(greenPathArtery, mainRoadOutline);
    canvas.drawPath(greenPathArtery, mainRoadSurface);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Detailed light-coloured street map painter for Kandy area (Kandy Lake / Hills)
class _KandyMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background
    final bgPaint = Paint()..color = const Color(0xFFF8FAFC);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Surrounding Green Hill Slopes (Udawattakele north & Hantana hills south)
    final hillPaint = Paint()..color = const Color(0xFFDCFCE7);
    final hillBorder = Paint()
      ..color = const Color(0xFFBBF7D0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // North-East hill slope
    final northHill = Path()
      ..moveTo(size.width * 0.65, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.35)
      ..cubicTo(
        size.width * 0.85,
        size.height * 0.25,
        size.width * 0.75,
        size.height * 0.10,
        size.width * 0.65,
        0,
      )
      ..close();
    canvas.drawPath(northHill, hillPaint);
    canvas.drawPath(northHill, hillBorder);

    // South-West hill slope
    final southHill = Path()
      ..moveTo(0, size.height * 0.75)
      ..lineTo(size.width * 0.25, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(southHill, hillPaint);
    canvas.drawPath(southHill, hillBorder);

    // 3. Kandy Lake (Bogambara / Kandy Lake central water body)
    final lakePaint = Paint()..color = const Color(0xFFE0F2FE);
    final lakeBorder = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final kandyLakePath = Path()
      ..moveTo(size.width * 0.48, size.height * 0.48)
      ..cubicTo(
        size.width * 0.52,
        size.height * 0.38,
        size.width * 0.75,
        size.height * 0.40,
        size.width * 0.88,
        size.height * 0.50,
      )
      ..cubicTo(
        size.width * 0.94,
        size.height * 0.60,
        size.width * 0.86,
        size.height * 0.82,
        size.width * 0.70,
        size.height * 0.85,
      )
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.86,
        size.width * 0.45,
        size.height * 0.68,
        size.width * 0.48,
        size.height * 0.48,
      )
      ..close();
    canvas.drawPath(kandyLakePath, lakePaint);
    canvas.drawPath(kandyLakePath, lakeBorder);

    // Small Island in Kandy Lake
    final islandPaint = Paint()..color = const Color(0xFFDCFCE7);
    canvas.drawCircle(
      Offset(size.width * 0.65, size.height * 0.62),
      4,
      islandPaint,
    );

    // 4. Network of thin secondary streets
    final thinStreetPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final thinStreets = [
      Path()
        ..moveTo(0, size.height * 0.25)
        ..lineTo(size.width * 0.65, size.height * 0.22),
      Path()
        ..moveTo(size.width * 0.12, 0)
        ..lineTo(size.width * 0.20, size.height * 0.60),
      Path()
        ..moveTo(size.width * 0.36, 0)
        ..lineTo(size.width * 0.38, size.height),
      Path()
        ..moveTo(size.width * 0.48, size.height * 0.85)
        ..lineTo(size.width * 0.90, size.height * 0.92),
      Path()
        ..moveTo(size.width * 0.88, size.height * 0.50)
        ..lineTo(size.width, size.height * 0.45),
      Path()
        ..moveTo(0, size.height * 0.55)
        ..lineTo(size.width * 0.45, size.height * 0.55),
    ];
    for (final s in thinStreets) {
      canvas.drawPath(s, thinStreetPaint);
    }

    // 5. Highlighted Main Roads
    final mainRoadOutline = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    final mainRoadSurface = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Dalada Veediya
    final daladaVeediya = Path()
      ..moveTo(-5, size.height * 0.38)
      ..lineTo(size.width * 0.45, size.height * 0.38)
      ..cubicTo(
        size.width * 0.60,
        size.height * 0.35,
        size.width * 0.75,
        size.height * 0.32,
        size.width + 5,
        size.height * 0.30,
      );
    canvas.drawPath(daladaVeediya, mainRoadOutline);
    canvas.drawPath(daladaVeediya, mainRoadSurface);

    // Peradeniya Road
    final peradeniyaRd = Path()
      ..moveTo(-5, size.height * 0.70)
      ..cubicTo(
        size.width * 0.15,
        size.height * 0.62,
        size.width * 0.22,
        size.height * 0.45,
        size.width * 0.28,
        -5,
      );
    canvas.drawPath(peradeniyaRd, mainRoadOutline);
    canvas.drawPath(peradeniyaRd, mainRoadSurface);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Detailed light-coloured street map painter for Jaffna area (Jaffna Fort / Lagoon)
class _JaffnaMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background
    final bgPaint = Paint()..color = const Color(0xFFF8FAFC);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Jaffna Lagoon (Water on South)
    final lagoonPaint = Paint()..color = const Color(0xFFE0F2FE);
    final lagoonBorder = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final lagoonPath = Path()
      ..moveTo(0, size.height * 0.68)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.76,
        size.width * 0.60,
        size.height * 0.74,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(lagoonPath, lagoonPaint);
    canvas.drawPath(lagoonPath, lagoonBorder);

    // 3. Jaffna Fort (Star / geometric historic area near lagoon)
    final fortPaint = Paint()..color = const Color(0xFFFEF3C7);
    final fortBorder = Paint()
      ..color = const Color(0xFFFDE68A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final fortPath = Path()
      ..moveTo(size.width * 0.14, size.height * 0.62)
      ..lineTo(size.width * 0.19, size.height * 0.56)
      ..lineTo(size.width * 0.25, size.height * 0.58)
      ..lineTo(size.width * 0.27, size.height * 0.68)
      ..lineTo(size.width * 0.21, size.height * 0.73)
      ..lineTo(size.width * 0.13, size.height * 0.70)
      ..close();
    canvas.drawPath(fortPath, fortPaint);
    canvas.drawPath(fortPath, fortBorder);

    // 4. Secondary thin streets (Grid)
    final thinStreetPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final thinStreets = [
      Path()
        ..moveTo(0, size.height * 0.22)
        ..lineTo(size.width, size.height * 0.20),
      Path()
        ..moveTo(0, size.height * 0.38)
        ..lineTo(size.width, size.height * 0.38),
      Path()
        ..moveTo(size.width * 0.18, 0)
        ..lineTo(size.width * 0.18, size.height * 0.55),
      Path()
        ..moveTo(size.width * 0.60, 0)
        ..lineTo(size.width * 0.62, size.height * 0.72),
      Path()
        ..moveTo(size.width * 0.82, 0)
        ..lineTo(size.width * 0.84, size.height * 0.80),
    ];
    for (final s in thinStreets) {
      canvas.drawPath(s, thinStreetPaint);
    }

    // 5. Highlighted Main Roads
    final mainRoadOutline = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    final mainRoadSurface = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Kankesanthurai (KKS) Road
    final kksRoad = Path()
      ..moveTo(size.width * 0.38, -5)
      ..lineTo(size.width * 0.38, size.height * 0.70);
    canvas.drawPath(kksRoad, mainRoadOutline);
    canvas.drawPath(kksRoad, mainRoadSurface);

    // Hospital Road
    final hospitalRoad = Path()
      ..moveTo(-5, size.height * 0.48)
      ..lineTo(size.width + 5, size.height * 0.48);
    canvas.drawPath(hospitalRoad, mainRoadOutline);
    canvas.drawPath(hospitalRoad, mainRoadSurface);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Fallback street map painter for any other confirmed Sri Lankan location
class _GenericCityMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background
    final bgPaint = Paint()..color = const Color(0xFFF8FAFC);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Central Public Park
    final parkPaint = Paint()..color = const Color(0xFFDCFCE7);
    final parkBorder = Paint()
      ..color = const Color(0xFFBBF7D0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final parkRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.58,
        size.height * 0.18,
        size.width * 0.26,
        size.height * 0.42,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(parkRect, parkPaint);
    canvas.drawRRect(parkRect, parkBorder);

    // 3. Thin street network
    final thinStreetPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final thinStreets = [
      Path()
        ..moveTo(0, size.height * 0.20)
        ..lineTo(size.width * 0.58, size.height * 0.20),
      Path()
        ..moveTo(0, size.height * 0.72)
        ..lineTo(size.width, size.height * 0.72),
      Path()
        ..moveTo(size.width * 0.20, 0)
        ..lineTo(size.width * 0.20, size.height),
      Path()
        ..moveTo(size.width * 0.75, size.height * 0.60)
        ..lineTo(size.width * 0.75, size.height),
    ];
    for (final s in thinStreets) {
      canvas.drawPath(s, thinStreetPaint);
    }

    // 4. Highlighted Main Roads
    final mainRoadOutline = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    final mainRoadSurface = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Main Street (East-West)
    final mainStreet = Path()
      ..moveTo(-5, size.height * 0.44)
      ..lineTo(size.width + 5, size.height * 0.44);
    canvas.drawPath(mainStreet, mainRoadOutline);
    canvas.drawPath(mainStreet, mainRoadSurface);

    // Cross Boulevard (North-South)
    final crossBlvd = Path()
      ..moveTo(size.width * 0.42, -5)
      ..lineTo(size.width * 0.42, size.height + 5);
    canvas.drawPath(crossBlvd, mainRoadOutline);
    canvas.drawPath(crossBlvd, mainRoadSurface);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mini blue customer location dot with soft halo
class _MiniBlueDot extends StatelessWidget {
  const _MiniBlueDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        color: Color(0x2E2563EB),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: const BoxDecoration(
            color: Color(0x592563EB),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x30000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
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

/// Mini orange provider map pin with soft drop shadow and pin tip
class _MiniOrangePin extends StatelessWidget {
  const _MiniOrangePin({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: AppTheme.primaryOrange,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x35000000),
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x35FE5800),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.handyman_rounded, color: Colors.white, size: 11),
          ),
        ),
        // Subtle triangular pin pointer tip
        CustomPaint(
          size: const Size(6, 3.5),
          painter: _PinTipPainter(AppTheme.primaryOrange),
        ),
      ],
    );
  }
}

/// Painter for the small pin tip under the circular marker
class _PinTipPainter extends CustomPainter {
  const _PinTipPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
