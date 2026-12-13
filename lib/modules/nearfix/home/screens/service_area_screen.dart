import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../service_discovery/services/sri_lanka_place_resolver.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// In-memory store for provider service area and radius preview state.
///
/// Keeps radius and service coverage settings isolated per provider,
/// persisting changes across screen transitions and reopenings.
class DemoServiceAreaStore {
  // Provider-scoped radius configurations
  static final Map<String, int> _providerRadii = {
    'ravi_ac_01': 15,
  };

  // Provider-scoped registered service locations (Sri Lanka)
  static final Map<String, String> _registeredLocations = {
    'ravi_ac_01': 'Colombo, Sri Lanka',
    'priyantha_paint_01': 'Negombo, Sri Lanka',
    'kandy_cool_01': 'Kandy, Sri Lanka',
    'jaffna_craft_01': 'Jaffna, Sri Lanka',
    'galle_green_01': 'Galle, Sri Lanka',
    'default_provider': 'Colombo, Sri Lanka',
  };

  // Provider-scoped geographic coordinates
  static final Map<String, ({double lat, double lon})> _registeredCoordinates = {
    'ravi_ac_01': (lat: 6.9271, lon: 79.8612),
    'priyantha_paint_01': (lat: 7.2088, lon: 79.8358),
    'kandy_cool_01': (lat: 7.2906, lon: 80.6337),
    'jaffna_craft_01': (lat: 9.6615, lon: 80.0255),
    'galle_green_01': (lat: 6.0270, lon: 80.2170),
    'default_provider': (lat: 6.9271, lon: 79.8612),
  };

  // Preserved historical / shared selected areas for backwards compatibility
  static List<String> selectedAreas = [
    'Colombo 05',
    'Colombo 06',
    'Dehiwala',
  ];

  /// Get the radius for a specific provider.
  static int getRadiusForProvider(String providerId) {
    return _providerRadii[providerId] ?? 15;
  }

  /// Set the radius for a specific provider.
  static void setRadiusForProvider(String providerId, int newRadius) {
    _providerRadii[providerId] = newRadius.clamp(1, 30);
  }

  /// Get registered location string for a provider.
  static String? getRegisteredLocation(String providerId) {
    return _registeredLocations[providerId];
  }

  /// Set or update registered location for a provider (e.g. for testing missing location).
  static void setRegisteredLocation(String providerId, String? location) {
    if (location == null) {
      _registeredLocations.remove(providerId);
    } else {
      _registeredLocations[providerId] = location;
    }
  }

  /// Get registered coordinates for a provider.
  static ({double lat, double lon})? getRegisteredCoordinates(String providerId) {
    return _registeredCoordinates[providerId];
  }

  /// Set registered coordinates for a provider.
  static void setRegisteredCoordinates(String providerId, double? lat, double? lon) {
    if (lat == null || lon == null) {
      _registeredCoordinates.remove(providerId);
    } else {
      _registeredCoordinates[providerId] = (lat: lat, lon: lon);
    }
  }

  /// Calculates geographic radius distance in km using the standard Haversine formula.
  static double calculateGeographicDistanceKm({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const double earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Evaluates whether a customer is within the provider's active service coverage radius.
  ///
  /// - Returns false if the provider's registered location/coordinates are unavailable.
  /// - Uses geographic distance from registered location as centre.
  /// - Separate from actual travel distance used for transport fee calculations.
  static bool isCustomerWithinCoverage({
    required String providerId,
    double? distanceKm,
    double? customerLat,
    double? customerLon,
  }) {
    final radius = getRadiusForProvider(providerId);
    if (distanceKm != null && distanceKm.isFinite) {
      return distanceKm <= radius;
    }
    if (customerLat != null && customerLon != null) {
      final coords = getRegisteredCoordinates(providerId);
      if (coords == null) {
        return false; // Do not invent coordinates or default to unrelated location
      }
      final geoDist = calculateGeographicDistanceKm(
        lat1: coords.lat,
        lon1: coords.lon,
        lat2: customerLat,
        lon2: customerLon,
      );
      return geoDist <= radius;
    }
    return false;
  }

  /// Backwards-compatible getter for default provider radius.
  static int get radius => getRadiusForProvider('ravi_ac_01');

  /// Backwards-compatible setter for default provider radius.
  static set radius(int val) => setRadiusForProvider('ravi_ac_01', val);

  /// Update the session state with new radius and service areas.
  static void update({
    required int newRadius,
    List<String>? newAreas,
    String providerId = 'ravi_ac_01',
  }) {
    setRadiusForProvider(providerId, newRadius);
    if (newAreas != null) {
      selectedAreas = List<String>.from(newAreas);
    }
  }

  /// Reset the service area state to initial preview defaults.
  static void reset() {
    _providerRadii.clear();
    _providerRadii['ravi_ac_01'] = 15;
    _registeredLocations.clear();
    _registeredLocations.addAll({
      'ravi_ac_01': 'Colombo, Sri Lanka',
      'priyantha_paint_01': 'Negombo, Sri Lanka',
      'kandy_cool_01': 'Kandy, Sri Lanka',
      'jaffna_craft_01': 'Jaffna, Sri Lanka',
      'galle_green_01': 'Galle, Sri Lanka',
      'default_provider': 'Colombo, Sri Lanka',
    });
    _registeredCoordinates.clear();
    _registeredCoordinates.addAll({
      'ravi_ac_01': (lat: 6.9271, lon: 79.8612),
      'priyantha_paint_01': (lat: 7.2088, lon: 79.8358),
      'kandy_cool_01': (lat: 7.2906, lon: 80.6337),
      'jaffna_craft_01': (lat: 9.6615, lon: 80.0255),
      'galle_green_01': (lat: 6.0270, lon: 80.2170),
      'default_provider': (lat: 6.9271, lon: 79.8612),
    });
    selectedAreas = [
      'Colombo 05',
      'Colombo 06',
      'Dehiwala',
    ];
  }
}

/// Custom donut slider thumb matching the NearFix design:
/// an orange circle with a white inner circle and soft shadow.
class _DonutSliderThumbShape extends SliderComponentShape {
  static const double _thumbRadius = 11.0;
  static const double _innerRadius = 5.0;
  static const Color _outerColor = Color(0xFFEA900B);
  static const Color _innerColor = Colors.white;

  const _DonutSliderThumbShape();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size.fromRadius(_thumbRadius);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    // Outer shadow
    final Path shadowPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: _thumbRadius));
    canvas.drawShadow(shadowPath, const Color(0x33161B35), 3.0, true);

    // Outer orange circle
    final Paint outerPaint = Paint()
      ..color = _outerColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, _thumbRadius, outerPaint);

    // Inner white circle
    final Paint innerPaint = Paint()
      ..color = _innerColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, _innerRadius, innerPaint);
  }
}

/// Screen: Service Area (Provider Preview)
///
/// Simplified Service Area screen matching the updated NearFix requirements:
/// - Circular back button returning to previous screen
/// - Header title "Service Area" with decorative top-right corner wave
/// - Description text "Set the distance within which you offer your services."
/// - Service Radius card with registered location, description, interactive 1–30 km slider, and km badge
/// - Full-width "✓ Save Changes" gradient button saving radius for the assigned provider
class ServiceAreaScreen extends StatefulWidget {
  final String providerId;

  const ServiceAreaScreen({
    super.key,
    this.providerId = 'ravi_ac_01',
  });

  @override
  State<ServiceAreaScreen> createState() => _ServiceAreaScreenState();
}

class _ServiceAreaScreenState extends State<ServiceAreaScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);

  late int _radius;

  // Live app (backend reachable): the registered district comes from the
  // backend, never from the preview store. [_chosenDistrict] is a correction
  // not yet saved.
  bool _isLive = false;
  bool _liveCoverageLoaded = false;
  // Only a backend that reports `serviceArea` can store a district: older
  // backends ignore it, so the district can then not be changed here.
  bool _districtSupported = false;
  String? _registeredDistrict;
  String? _chosenDistrict;

  @override
  void initState() {
    super.initState();
    _radius = DemoServiceAreaStore.getRadiusForProvider(widget.providerId);
    _loadLiveCoverage();
  }

  Future<void> _loadLiveCoverage() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) return;
    // Set before the first frame: initState calls this synchronously.
    _isLive = true;
    try {
      final api = container.read(nearFixProviderApiRepositoryProvider);
      final res = await api.getMyServiceCoverage();
      final km = (res['serviceRadiusKm'] as num?)?.toInt();
      final district = res['serviceArea'] as String?;
      if (!mounted) return;
      setState(() {
        if (km != null) _radius = km.clamp(1, 30);
        _registeredDistrict =
            district == null || district.trim().isEmpty ? null : district;
        _districtSupported = res.containsKey('serviceArea');
        _liveCoverageLoaded = true;
      });
    } catch (_) {
      // Keep current radius if fetch fails.
      if (mounted) setState(() => _liveCoverageLoaded = true);
    }
  }

  Future<void> _chooseDistrict() async {
    final l10n = NearFixLocalizations.of(context);
    final current = _chosenDistrict ?? _registeredDistrict;
    final district = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.chooseServiceDistrict,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _darkNavy,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final name in SriLankaPlaceResolver.districtCentres.keys)
                    ListTile(
                      key: Key('service_district_$name'),
                      title: Text(name),
                      trailing: name == current
                          ? const Icon(Icons.check_rounded,
                              color: _primaryOrange)
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(name),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (district == null || !mounted) return;
    setState(() =>
        _chosenDistrict = district == _registeredDistrict ? null : district);
  }

  Future<void> _handleSave() async {
    final l10n = NearFixLocalizations.of(context);
    if (!BookingRepository.isDemoMode) {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container != null) {
        try {
          final api = container.read(nearFixProviderApiRepositoryProvider);
          final saved = await api.setMyServiceCoverage(
            _radius,
            serviceArea: _chosenDistrict,
          );
          final district = saved['serviceArea'] as String?;
          if (mounted) {
            setState(() {
              _registeredDistrict = district ?? _registeredDistrict;
              _chosenDistrict = null;
            });
          }
        } catch (_) {
          if (!mounted) return;
          final noDistrict =
              _registeredDistrict == null && _chosenDistrict == null;
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFFDC2626),
              content: Text(noDistrict
                  ? l10n.chooseDistrictBeforeSaving
                  : 'Unable to save service coverage. Please try again.'),
            ),
          );
          return;
        }
      }
    } else {
      DemoServiceAreaStore.setRadiusForProvider(widget.providerId, _radius);
      // Keep backwards-compatible property in sync
      DemoServiceAreaStore.radius = _radius;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16A34A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.msgServiceAreaSavedSuccess,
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

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: _offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Decorative orange-to-gold curved accent in the top-right header
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 170,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ServiceAreaCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(context, l10n),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDescription(l10n),
                              const SizedBox(height: 18),
                              _buildServiceRadiusCard(l10n),
                              const SizedBox(height: 28),
                              _buildSaveButton(context, l10n),
                            ],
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

  Widget _buildHeader(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              borderRadius: 21,
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF5EB),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: _darkNavy,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            l10n.serviceArea,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: _darkNavy,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription(NearFixLocalizations l10n) {
    return Text(
      l10n.setLocationsDescription,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: _darkNavy,
        height: 1.35,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildServiceRadiusCard(NearFixLocalizations l10n) {
    final liveDistrict = _chosenDistrict ?? _registeredDistrict;
    final registeredLocation = _isLive
        ? (liveDistrict == null ? null : '$liveDistrict, Sri Lanka')
        : DemoServiceAreaStore.getRegisteredLocation(widget.providerId);
    // Live: say nothing until the backend has answered, then show its district.
    final hasLocation = (_isLive && !_liveCoverageLoaded) ||
        (registeredLocation != null && registeredLocation.trim().isNotEmpty);
    final locationLabel = registeredLocation == null
        ? '${l10n.registeredServiceLocation}: …'
        : '${l10n.registeredServiceLocation}: $registeredLocation';
    final changeAction = _isLive && _liveCoverageLoaded && _districtSupported
        ? Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              l10n.changeServiceDistrict,
              key: const Key('service_district_change'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: _primaryOrange,
              ),
            ),
          )
        : null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5EB),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Center(
                  child: Icon(
                    Icons.location_on_outlined,
                    color: _primaryOrange,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.serviceRadius,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _darkNavy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.withinServiceRadius,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _slateGrey,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Registered Service Location or Unavailable Notice
          if (hasLocation)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: changeAction == null ? null : _chooseDistrict,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.pin_drop_rounded,
                      size: 16,
                      color: _primaryOrange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        locationLabel,
                        key: const Key('service_registered_location'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _darkNavy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ?changeAction,
                  ],
                ),
              ),
            )
          else
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: changeAction == null ? null : _chooseDistrict,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_off_outlined,
                      size: 16,
                      color: Color(0xFFEA580C),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.providerLocationUnavailable,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                    ),
                    ?changeAction,
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6.0,
                    activeTrackColor: _primaryOrange,
                    inactiveTrackColor: const Color(0xFFE2E8F0),
                    trackShape: const RoundedRectSliderTrackShape(),
                    thumbShape: const _DonutSliderThumbShape(),
                    overlayColor: _primaryOrange.withValues(alpha: 0.15),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 20.0),
                  ),
                  child: Slider(
                    key: const Key('service_radius_slider'),
                    value: _radius.toDouble(),
                    min: 1.0,
                    max: 30.0,
                    divisions: 29,
                    onChanged: (double val) {
                      setState(() {
                        _radius = val.round();
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_radius km',
                  key: const Key('service_radius_badge'),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _darkNavy,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context, NearFixLocalizations l10n) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: _handleSave,
      child: Container(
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.saveChanges,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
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

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _ServiceAreaCornerWavePainter extends CustomPainter {
  const _ServiceAreaCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Wave
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x52FEBA35),
          Color(0x24FDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.15, 0)
      ..cubicTo(
        size.width * 0.40,
        size.height * 0.35,
        size.width * 0.55,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x4AFE5800),
          Color(0x22FEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.32, 0)
      ..cubicTo(
        size.width * 0.50,
        size.height * 0.42,
        size.width * 0.65,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
