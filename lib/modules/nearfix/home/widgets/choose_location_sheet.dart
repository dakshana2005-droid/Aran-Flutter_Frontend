import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/location/remembered_location.dart';
import '../../bookings/utils/customer_area_label.dart';
import '../../service_discovery/services/osm_address_lookup.dart';

typedef CurrentLocationResolver = Future<String> Function();
typedef LocationPicker = Future<String?> Function(String initialLocation);

class ChooseLocationSheet extends StatefulWidget {
  const ChooseLocationSheet({
    super.key,
    required this.initialLocation,
    required this.onOpenLocationPicker,
    this.currentLocationResolver,
  });

  final String initialLocation;
  final LocationPicker onOpenLocationPicker;
  final CurrentLocationResolver? currentLocationResolver;

  @override
  State<ChooseLocationSheet> createState() => _ChooseLocationSheetState();
}

class _ChooseLocationSheetState extends State<ChooseLocationSheet> {
  static const List<_LocationOption> _savedLocations = [
    _LocationOption(
      id: 'home',
      label: 'Home',
      address: 'Colombo 07, Sri Lanka',
      isSimulated: true,
    ),
    _LocationOption(
      id: 'work',
      label: 'Work',
      address: 'Colombo 03, Sri Lanka',
      isSimulated: true,
    ),
  ];

  static const List<_LocationOption> _demoLocations = [
    ..._savedLocations,
    _LocationOption(
      id: 'colombo-01',
      label: 'Colombo 01',
      address: 'Colombo 01, Sri Lanka',
      isSimulated: true,
    ),
    _LocationOption(
      id: 'colombo-05',
      label: 'Colombo 05',
      address: 'Colombo 05, Sri Lanka',
      isSimulated: true,
    ),
    _LocationOption(
      id: 'kandy',
      label: 'Kandy',
      address: 'Kandy, Sri Lanka',
      isSimulated: true,
    ),
    _LocationOption(
      id: 'jaffna',
      label: 'Jaffna',
      address: 'Jaffna, Sri Lanka',
      isSimulated: true,
    ),
  ];

  late _LocationOption _selected;
  late final TextEditingController _searchController;
  String _query = '';
  String? _errorMessage;
  /// Shown when the device could only estimate where it is (laptops).
  String? _noticeMessage;
  String? _pendingNotice;
  bool _isResolvingLocation = false;

  @override
  void initState() {
    super.initState();
    _selected = _findInitialLocation(widget.initialLocation);
    _searchController = TextEditingController()..addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  _LocationOption _findInitialLocation(String address) {
    for (final option in _demoLocations) {
      if (option.address.toLowerCase() == address.toLowerCase()) {
        return option;
      }
    }
    if (address.toLowerCase().startsWith('gps location') ||
        (_lastGpsAddress != null &&
            address.toLowerCase() == _lastGpsAddress!.toLowerCase())) {
      return _LocationOption(
        id: 'device-gps',
        label: 'Current location',
        address: address,
        isSimulated: false,
      );
    }
    return _LocationOption(
      id: 'confirmed-location',
      label: 'Current location',
      address: address,
      isSimulated: true,
    );
  }

  void _onSearchChanged() {
    setState(() => _query = _searchController.text.trim().toLowerCase());
  }

  List<_LocationOption> get _visibleLocations {
    final options = _query.isEmpty
        ? _savedLocations
        : _demoLocations
              .where(
                (option) =>
                    option.label.toLowerCase().contains(_query) ||
                    option.address.toLowerCase().contains(_query),
              )
              .toList();
    final isKnownLocation = _demoLocations.any(
      (option) =>
          option.address.toLowerCase() == _selected.address.toLowerCase(),
    );
    final matchesCurrentLocation =
        _query.isEmpty ||
        _selected.label.toLowerCase().contains(_query) ||
        _selected.address.toLowerCase().contains(_query);
    if (!isKnownLocation && matchesCurrentLocation) {
      return [...options, _selected];
    }
    return options;
  }

  Future<void> _useCurrentLocation() async {
    if (_isResolvingLocation) return;
    setState(() {
      _isResolvingLocation = true;
      _errorMessage = null;
      _noticeMessage = null;
    });
    _pendingNotice = null;

    try {
      final address =
          await (widget.currentLocationResolver ?? _resolveCurrentLocation)();
      if (!mounted) return;
      setState(() {
        _selected = _LocationOption(
          id: 'device-gps',
          label: 'Current location',
          address: address,
          isSimulated: false,
        );
        _noticeMessage = _pendingNotice;
      });
    } catch (error) {
      if (!mounted) return;
      final detail = error.toString().toLowerCase();
      setState(() {
        _errorMessage =
            detail.contains('permission') || detail.contains('denied')
            ? 'Location permission was denied. Choose an address or map location instead.'
            : 'Current location is unavailable. Choose an address or map location instead.';
      });
    } finally {
      if (mounted) setState(() => _isResolvingLocation = false);
    }
  }

  Future<String> _resolveCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Location service unavailable');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError('Location permission denied');
    }

    Position? position;
    try {
      // High accuracy: in a browser anything lower turns off Wi-Fi/GPS
      // positioning and returns only a rough network estimate.
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {
      // Indoors the fix can take too long: the phone's last known position.
      position = await Geolocator.getLastKnownPosition();
      if (position == null) rethrow;
    }

    // A laptop without GPS gets only an estimate from its internet
    // connection, often several km off. It is still used, with a note so
    // the customer can correct it on the map.
    final accuracy = position.accuracy;
    if (!accuracy.isFinite || accuracy > _roughAccuracyMeters) {
      final km = accuracy.isFinite
          ? ' (accurate to about ${(accuracy / 1000).toStringAsFixed(accuracy >= 10000 ? 0 : 1)} km)'
          : '';
      _pendingNotice =
          'Approximate location$km: this device has no GPS. '
          'Use Select on Map to set your exact spot.';
    }

    // The address where the customer is, not raw coordinates.
    final address = await _addressFor(position.latitude, position.longitude);
    _lastGpsAddress = address;
    // Later screens receive the address text; keep the real point with it.
    RememberedLocation.remember(address, position.latitude, position.longitude);
    return address;
  }

  /// A fix less precise than this is only a network estimate.
  static const double _roughAccuracyMeters = 1000;

  /// Address found from the device position in this app session, so the
  /// sheet shows it as the current location (not a demo address) again.
  static String? _lastGpsAddress;

  static Future<String> _addressFor(double latitude, double longitude) async {
    String? label;
    try {
      label = await OsmAddressLookup()
          .lookup(latitude, longitude)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      label = null; // Offline: nearest known area below.
    }
    final text = (label?.trim().isNotEmpty ?? false)
        ? label!.trim()
        : CustomerAreaLabel.describe(latitude, longitude);
    return text.toLowerCase().contains('sri lanka') ? text : '$text, Sri Lanka';
  }

  Future<void> _openLocationPicker() async {
    setState(() {
      _errorMessage = null;
      _noticeMessage = null;
    });
    try {
      final address = await widget.onOpenLocationPicker(_selected.address);
      if (!mounted || address == null || address.trim().isEmpty) return;
      setState(() {
        _selected = _LocationOption(
          id: 'confirmed-location',
          label: 'Selected location',
          address: address.trim(),
          isSimulated: true,
        );
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Location picker is unavailable. Your confirmed location is unchanged.';
        });
      }
    }
  }

  void _confirmLocation() {
    if (_selected.address.trim().isEmpty) return;
    Navigator.of(context).pop(_selected.address);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final visibleLocations = _visibleLocations;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: media.size.height * 0.92,
            maxWidth: 560,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFFAF7F2),
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: NearFixCustomerText(
                          'Choose Location',
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('close_location_sheet'),
                        tooltip: context.customerLabel('Close'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: AppTheme.darkNavy,
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: NearFixCustomerText(
                      'Select your location to find nearby service providers.',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    children: [
                      TextField(
                        key: const ValueKey('location_search_field'),
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: context.customerLabel('Search city, area or address'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppTheme.primaryOrange,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ActionTile(
                        icon: Icons.my_location_rounded,
                        title: 'Use Current Location',
                        subtitle: _isResolvingLocation
                            ? 'Checking device location...'
                            : 'Device GPS · stays on this device',
                        onTap: _isResolvingLocation
                            ? null
                            : _useCurrentLocation,
                        isSelected: _selected.id == 'device-gps',
                        key: const ValueKey('use_current_location'),
                      ),
                      const SizedBox(height: 8),
                      _ActionTile(
                        icon: Icons.map_outlined,
                        title: 'Select on Map',
                        subtitle:
                            'Choose a demo location on the existing map screen',
                        onTap: _openLocationPicker,
                        key: const ValueKey('select_location_on_map'),
                      ),
                      if (_noticeMessage != null && _errorMessage == null) ...[
                        const SizedBox(height: 8),
                        Container(
                          key: const ValueKey('location_sheet_notice'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7E6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: NearFixCustomerText(
                            _noticeMessage!,
                            style: const TextStyle(
                              color: Color(0xFF8A5A00),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          key: const ValueKey('location_sheet_error'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: NearFixCustomerText(
                            _errorMessage!,
                            style: const TextStyle(
                              color: Color(0xFF9F2D20),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        _query.isEmpty
                            ? 'Saved Addresses'
                            : 'Matching Locations',
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      if (visibleLocations.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: NearFixCustomerText(
                            'No demo locations match your search.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        )
                      else
                        ...visibleLocations.map(_buildLocationOption),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        key: const ValueKey('add_new_location'),
                        onPressed: _openLocationPicker,
                        icon: const Icon(Icons.add_location_alt_outlined),
                        label: const NearFixCustomerText('Add New Address'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primaryOrange,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    12 + media.padding.bottom,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _selected.address.trim().isEmpty
                            ? const LinearGradient(
                                colors: [Color(0xFFCBD5E1), Color(0xFFCBD5E1)],
                              )
                            : const LinearGradient(
                                colors: [Color(0xFFFE5800), Color(0xFFFF9500)],
                              ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _selected.address.trim().isEmpty
                            ? const []
                            : const [
                                BoxShadow(
                                  color: Color(0x26FE5800),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('confirm_location_button'),
                          onTap: _selected.address.trim().isEmpty
                              ? null
                              : _confirmLocation,
                          borderRadius: BorderRadius.circular(16),
                          child: const Center(
                            child: NearFixCustomerText(
                              'Confirm Location',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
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

  Widget _buildLocationOption(_LocationOption option) {
    final isSelected = option.id == _selected.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? const Color(0xFFFFF1E7) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('location_option_${option.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            _selected = option;
            _errorMessage = null;
            _noticeMessage = null;
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? AppTheme.primaryOrange.withValues(alpha: 0.55)
                    : const Color(0xFFE8E5E0),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  option.id == 'home'
                      ? Icons.home_outlined
                      : option.id == 'work'
                      ? Icons.work_outline_rounded
                      : Icons.location_on_outlined,
                  color: AppTheme.darkNavy,
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NearFixCustomerText(
                        option.label,
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        option.address,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12.5,
                        ),
                      ),
                      if (option.isSimulated)
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: NearFixCustomerText(
                            'Demo address',
                            style: TextStyle(
                              color: Color(0xFF8A6A32),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  key: isSelected
                      ? ValueKey('location_selected_${option.id}')
                      : ValueKey('location_unselected_${option.id}'),
                  color: isSelected
                      ? AppTheme.primaryOrange
                      : const Color(0xFF94A3B8),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isSelected = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFFFFF1E7) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryOrange.withValues(alpha: 0.55)
                  : const Color(0xFFE8E5E0),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.primaryOrange, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NearFixCustomerText(
                      title,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    NearFixCustomerText(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.radio_button_checked_rounded,
                  color: AppTheme.primaryOrange,
                  size: 21,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationOption {
  const _LocationOption({
    required this.id,
    required this.label,
    required this.address,
    required this.isSimulated,
  });

  final String id;
  final String label;
  final String address;
  final bool isSimulated;
}

