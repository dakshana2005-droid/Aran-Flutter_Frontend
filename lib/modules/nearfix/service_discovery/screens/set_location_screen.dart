import 'package:aran/l10n/nearfix_localizations.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../../app/theme/app_theme.dart';
import '../../../../core/location/remembered_location.dart';
import '../../../../core/location/device_location_service.dart';
import '../../bookings/utils/customer_area_label.dart';
import '../services/osm_address_lookup.dart' show OsmPlace;
import '../services/sri_lanka_place_resolver.dart';

/// Screen 3: NearFix Your Location (Set Location)
///
/// Visual source of truth: Screen 3 of NearFix Customer Workflow.
/// Allows customer to:
/// - View demo map card with Galle Road, Flower Rd, Beira Lake Park,
///   red crossed-tools pin, blue current location dot, and location controls.
/// - Tap "Use Current Location" or bottom-right location arrow.
/// - Enter location manually in the search field (default "Colombo 03").
/// - View CURRENT LOCATION card with sample address and orange "Edit" action.
/// - Navigate forward via the pinned "Next" gradient button.
class SetLocationScreen extends StatefulWidget {
  const SetLocationScreen({
    super.key,
    required this.selectedCategory,
    this.initialLocation,
    this.isPicker = false,
    this.locationService,
    this.addressLookup,
    this.placeSearch,
  });

  /// Finds a typed place ("Nallur, Jaffna") so the map can show it; null
  /// when it cannot. Without it only known towns and districts are found.
  final Future<OsmPlace?> Function(String query)? placeSearch;

  final String selectedCategory;
  final String? initialLocation;
  final bool isPicker;
  final DeviceLocationService? locationService;

  /// Turns a GPS point into a readable address (backend reverse geocoding).
  /// Returns null when it cannot; the screen then shows the nearest known area.
  final Future<String?> Function(double latitude, double longitude)?
  addressLookup;

  @override
  State<SetLocationScreen> createState() => _SetLocationScreenState();
}

class _SetLocationScreenState extends State<SetLocationScreen> {
  late final TextEditingController _locationController;
  late final FocusNode _locationFocusNode;
  late String _currentAddress;
  double? _currentLatitude;
  double? _currentLongitude;
  bool _isLocating = false;

  /// Where the device is, once the customer has asked for it.
  LatLng? _gpsPoint;
  final MapController _mapController = MapController();
  static const LatLng _defaultCentre = LatLng(6.9271, 79.8612); // Colombo
  static const double _roughAccuracyMeters = 1000;

  @override
  void initState() {
    super.initState();
    final init = widget.initialLocation?.trim();
    if (init != null && init.isNotEmpty) {
      _currentAddress = init;
      _locationController = TextEditingController(
        text: init.split(',').first.trim(),
      );
    } else {
      _currentAddress = 'Colombo 03, Colombo';
      _locationController = TextEditingController(text: 'Colombo 03');
    }
    // The shown address carries the point used for provider search and booking:
    // the real point when it came from the device, the map or a search, else
    // the centre of the town or district it names.
    final remembered = RememberedLocation.pointFor(_currentAddress);
    if (remembered != null) {
      _currentLatitude = remembered.latitude;
      _currentLongitude = remembered.longitude;
      _gpsPoint = LatLng(remembered.latitude, remembered.longitude);
    } else {
      final place = SriLankaPlaceResolver.resolve(_currentAddress);
      _currentLatitude = place?.latitude;
      _currentLongitude = place?.longitude;
    }
    _lastSearched = _locationController.text.trim();
    _locationFocusNode = FocusNode()..addListener(_onLocationFocusChanged);
  }

  void _onLocationFocusChanged() {
    if (!mounted) return;
    setState(() {});
    // Keyboard closed without pressing search: look the typed place up too.
    if (!_locationFocusNode.hasFocus && _gpsPoint == null) {
      _searchTypedPlace(_locationController.text);
    }
  }

  @override
  void dispose() {
    _typingSearch?.cancel();
    _locationController.dispose();
    _mapController.dispose();
    _locationFocusNode
      ..removeListener(_onLocationFocusChanged)
      ..dispose();
    super.dispose();
  }

  // A typed location is resolved to the district it names (or the district of
  // the town it names), and provider search and the booking use that
  // district's centre. Text that names no known place gets no coordinates.
  void _applyTypedLocation(String value) {
    final trimmed = value.trim();
    final place = SriLankaPlaceResolver.resolve(trimmed);
    _currentLatitude = place?.latitude;
    _currentLongitude = place?.longitude;
    _currentAddress = place == null
        ? trimmed
        : SriLankaPlaceResolver.describe(trimmed, place);
  }

  void _onManualLocationChanged(String value) {
    final before = (_currentLatitude, _currentLongitude);
    setState(() {
      _gpsPoint = null;
      _applyTypedLocation(value);
    });
    // The map follows a known town or district as soon as it is typed; the
    // exact place is looked up when the customer presses search.
    final lat = _currentLatitude;
    final lng = _currentLongitude;
    if (lat != null && lng != null && before != (lat, lng)) {
      _moveMap(LatLng(lat, lng), 12);
    }
    // Any other place (a street, a village) is looked up once the customer
    // pauses typing, so the map follows without pressing search. One lookup
    // per pause keeps within the map service's rate limit.
    _typingSearch?.cancel();
    if (value.trim().length >= 3) {
      _typingSearch = Timer(
        const Duration(milliseconds: 900),
        () => _searchTypedPlace(value),
      );
    }
  }

  Timer? _typingSearch;

  void _onManualLocationSubmitted(String value) {
    _typingSearch?.cancel();
    setState(() {
      _gpsPoint = null;
      _applyTypedLocation(value);
    });
    final lat = _currentLatitude;
    final lng = _currentLongitude;
    if (lat != null && lng != null) _moveMap(LatLng(lat, lng), 12);
    FocusScope.of(context).unfocus();
    _searchTypedPlace(value);
  }

  /// The text last looked up, so closing the keyboard does not search again.
  String? _lastSearched;

  /// Looks the typed place up ("Nallur, Jaffna") and shows it on the map:
  /// the pin, the map and the address follow the place that was found.
  Future<void> _searchTypedPlace(String value) async {
    final search = widget.placeSearch;
    final query = value.trim();
    if (search == null || query.length < 2 || query == _lastSearched) return;
    _lastSearched = query;
    OsmPlace? place;
    try {
      place = await search(query).timeout(const Duration(seconds: 10));
    } catch (_) {
      place = null; // Offline: the known-district match above stays.
    }
    // Ignore an answer for text the customer has changed since.
    if (!mounted || place == null || _locationController.text.trim() != query) {
      return;
    }
    final found = place;
    setState(() {
      _gpsPoint = null;
      _currentLatitude = found.latitude;
      _currentLongitude = found.longitude;
      _currentAddress = found.label?.trim().isNotEmpty == true
          ? found.label!.trim()
          : query;
    });
    RememberedLocation.remember(_currentAddress, found.latitude, found.longitude);
    _moveMap(LatLng(found.latitude, found.longitude), 15);
  }

  void _moveMap(LatLng point, double zoom) {
    try {
      _mapController.move(point, zoom);
    } catch (_) {
      // Map not laid out yet; it opens on the new centre when built.
    }
  }

  /// The customer taps where they are on the map: that point and its address
  /// become the location, like a GPS fix.
  Future<void> _onMapTapped(LatLng point) async {
    if (_isLocating) return;
    setState(() {
      _isLocating = true;
      _gpsPoint = point;
      _currentLatitude = point.latitude;
      _currentLongitude = point.longitude;
    });
    try {
      final address = await _describeLocation(point.latitude, point.longitude);
      if (!mounted || _gpsPoint != point) return;
      setState(() {
        _currentAddress = address;
        _locationController.text = address;
      });
      RememberedLocation.remember(address, point.latitude, point.longitude);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _onEditTapped() {
    _locationFocusNode.requestFocus();
    _locationController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _locationController.text.length,
    );
  }

  Future<void> _handleUseCurrentLocation() async {
    if (_isLocating) return;

    setState(() {
      _isLocating = true;
    });

    try {
      final location = await _findDeviceLocation(
        widget.locationService ?? DeviceLocationService(),
      );
      if (!mounted) return;
      final fix = LatLng(location.latitude, location.longitude);
      setState(() => _gpsPoint = fix);
      _moveMap(fix, 16);
      final address = await _describeLocation(
        location.latitude,
        location.longitude,
      );
      if (!mounted) return;
      final point = LatLng(location.latitude, location.longitude);
      setState(() {
        _isLocating = false;
        _currentLatitude = location.latitude;
        _currentLongitude = location.longitude;
        _gpsPoint = point;
        _currentAddress = address;
        _locationController.text = address;
      });
      RememberedLocation.remember(address, location.latitude, location.longitude);
      _moveMap(point, 16);

      // Laptops/desktops have no GPS: the browser guesses from the network
      // (often a city away). Tell the customer and let them tap their spot.
      final accuracy = location.accuracyMeters;
      if (accuracy == null || accuracy > _roughAccuracyMeters) {
        final rough = accuracy == null
            ? ''
            : ' (accurate to about ${(accuracy / 1000).toStringAsFixed(1)} km)';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 6),
              content: Text(
                'Approximate location$rough: this device has no GPS. '
                'Tap your exact spot on the map to correct it.',
              ),
            ),
          );
      }
    } on LocationCaptureException catch (error) {
      if (!mounted) return;
      final message = switch (error.failure) {
        LocationCaptureFailure.servicesDisabled =>
          'Location services are unavailable.',
        LocationCaptureFailure.permissionDenied =>
          'Location permission is required.',
        LocationCaptureFailure.permissionDeniedForever => 'Location permission was permanently denied. Enable it in device settings.',
        LocationCaptureFailure.timeout =>
          'Your location could not be found. Turn on Wi-Fi or move near a window and try again, or type your area below.',
        LocationCaptureFailure.unavailable =>
          'Could not obtain an authorized location.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not obtain an authorized location.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  /// GPS first; indoors GPS often cannot get a fix in time, so a timeout
  /// falls back to the network-based position and then the phone's last
  /// known one. Permission and disabled-service errors are reported as is.
  Future<DeviceLocationSnapshot> _findDeviceLocation(
    DeviceLocationService service,
  ) => service.getBestEffort();

  /// The address where the customer is standing; the nearest known area
  /// (offline) when the address lookup is unavailable or fails.
  Future<String> _describeLocation(double latitude, double longitude) async {
    final lookup = widget.addressLookup;
    if (lookup != null) {
      try {
        final address = await lookup(
          latitude,
          longitude,
        ).timeout(const Duration(seconds: 10));
        if (address != null && address.trim().isNotEmpty) {
          return address.trim();
        }
      } catch (_) {
        // Fall through to the offline label.
      }
    }
    return CustomerAreaLabel.describe(latitude, longitude);
  }

  void _onNextTapped() {
    if (widget.isPicker) {
      context.pop(_currentAddress);
      return;
    }
    final latitude = _currentLatitude;
    final longitude = _currentLongitude;
    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Enter your town or district, for example Badulla or Kandy, or use your current location.',
            ),
          ),
        );
      return;
    }
    context.push(
      '/nearfix/providers/top?category=${Uri.encodeComponent(widget.selectedCategory)}',
      extra: {
        'category': widget.selectedCategory,
        'location': _currentAddress,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFF1F5F9,
      ), // Slate background for web frame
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
                          _buildTopHeader(),

                          const SizedBox(height: 20),

                          // Map Card with Galle Road, Flower Rd, Beira Lake Park, pins & controls
                          _buildMapCard(),

                          const SizedBox(height: 18),

                          // OR Divider
                          _buildOrDivider(),

                          const SizedBox(height: 16),

                          // Enter Location Manually Title
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: NearFixCustomerText(
                              'Enter Location Manually',
                              style: TextStyle(
                                color: AppTheme.darkNavy,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Manual Location Search Field
                          _buildManualInputField(),

                          const SizedBox(height: 14),

                          // CURRENT LOCATION Card with Orange Pin, Sample Address & Edit Action
                          _buildCurrentLocationCard(),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Pinned Bottom "Next" Button
                  _buildBottomNextButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Left-aligned circular white back button
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            key: const ValueKey('location_back_button'),
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/nearfix/home');
              }
            },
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
            children: const [
              NearFixCustomerText(
                'Your Location',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 6),
              NearFixCustomerText(
                'Find nearby professionals in your area. Use your current location or set a different one.',
                textAlign: TextAlign.center,
                style: TextStyle(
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

  Widget _buildMapCard() {
    return Container(
      height: 230,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            // Real OpenStreetMap map around the customer's location
            Positioned.fill(child: _buildLiveMap()),

            // Top Floating Pill: "Use Current Location"
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: InkWell(
                  onTap: _handleUseCurrentLocation,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _isLocating
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF2563EB),
                                ),
                              )
                            : const Icon(
                                Icons.my_location_rounded,
                                size: 16,
                                color: Color(0xFF2563EB),
                              ),
                        const SizedBox(width: 8),
                        const NearFixCustomerText(
                          'Use Current Location',
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom-Right Floating Blue Location Arrow Button
            Positioned(
              bottom: 12,
              right: 12,
              child: InkWell(
                onTap: _handleUseCurrentLocation,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2563EB),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x352563EB),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMap() {
    final gps = _gpsPoint;
    final lat = _currentLatitude;
    final lng = _currentLongitude;
    final searchPoint = lat != null && lng != null ? LatLng(lat, lng) : null;
    return FlutterMap(
      key: const ValueKey('set_location_live_map'),
      mapController: _mapController,
      options: MapOptions(
        initialCenter: gps ?? searchPoint ?? _defaultCentre,
        initialZoom: gps != null ? 16 : 12,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, point) => _onMapTapped(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'lk.aran.nearfix',
        ),
        MarkerLayer(
          markers: [
            if (gps != null)
              Marker(
                point: gps,
                width: 26,
                height: 26,
                child: const _BlueLocationDot(),
              )
            else if (searchPoint != null)
              Marker(
                point: searchPoint,
                width: 32,
                height: 37,
                alignment: Alignment.topCenter,
                child: const _RedToolsPinMarker(),
              ),
          ],
        ),
        // OSM tile licence attribution.
        const Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.only(left: 10, bottom: 6, right: 60),
            child: Text(
              '© OpenStreetMap',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9, color: Color(0xFF475569)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrDivider() {
    return Row(
      children: const [
        Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: NearFixCustomerText(
            'OR',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1)),
      ],
    );
  }

  Widget _buildManualInputField() {
    final isFocused = _locationFocusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFocused
              ? AppTheme.primaryOrange.withValues(alpha: 0.65)
              : const Color(0xFFE2E8F0),
          width: isFocused ? 1.4 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        key: const ValueKey('set_location_search_field'),
        controller: _locationController,
        focusNode: _locationFocusNode,
        style: const TextStyle(
          color: AppTheme.darkNavy,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        textInputAction: TextInputAction.search,
        onChanged: _onManualLocationChanged,
        onSubmitted: _onManualLocationSubmitted,
        decoration: const InputDecoration(
          isDense: true,
          filled: false,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
          prefixIconConstraints: BoxConstraints(minWidth: 48, minHeight: 48),
          suffixIconConstraints: BoxConstraints(minWidth: 48, minHeight: 48),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: Color(0xFF94A3B8),
            size: 20,
          ),
          suffixIcon: Icon(
            Icons.tune_rounded,
            color: Color(0xFF64748B),
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentLocationCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Orange circular pin container
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF7ED),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.location_on_rounded,
                color: AppTheme.primaryOrange,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Current Location label and Address
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NearFixCustomerText(
                  'CURRENT LOCATION',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _currentAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
          // Orange Edit Text Button
          TextButton(
            onPressed: _onEditTapped,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const NearFixCustomerText(
              'Edit',
              style: TextStyle(
                color: AppTheme.primaryOrange,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNextButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFE5800), Color(0xFFFF9500)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x35FE5800),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('set_location_next_button'),
              onTap: _onNextTapped,
              borderRadius: BorderRadius.circular(28),
              child: const Center(
                child: NearFixCustomerText(
                  'Next',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Red circular map pin with white crossed tools icon
class _RedToolsPinMarker extends StatelessWidget {
  const _RedToolsPinMarker();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFEF4444),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x40EF4444),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.handyman_rounded, color: Colors.white, size: 16),
          ),
        ),
        CustomPaint(
          size: const Size(8, 5),
          painter: _TrianglePointerPainter(color: const Color(0xFFEF4444)),
        ),
      ],
    );
  }
}

/// Downward triangle pointer for map pin
class _TrianglePointerPainter extends CustomPainter {
  const _TrianglePointerPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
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

/// Pulsing blue current location dot
class _BlueLocationDot extends StatelessWidget {
  const _BlueLocationDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        color: Color(0x352563EB),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x302563EB),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

