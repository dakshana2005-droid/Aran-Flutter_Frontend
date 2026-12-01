import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/rescuelink_localizations.dart';
import '../../../rescuelink/home/repositories/rescue_profile_repository.dart';
import '../../../rescuelink/sos/models/rescue_request_model.dart';
import '../../../rescuelink/sos/repositories/rescue_request_repository.dart';

/// Result of an actual server SOS transmission attempt.
enum SosTransmissionOutcome {
  notSent,
  sending,
  received,
  failed,
}

class SosTransmissionResult {
  final SosTransmissionOutcome outcome;
  final String? serverRequestId;
  final DateTime? acknowledgedAt;
  final String? qrPayload;
  final String? message;

  const SosTransmissionResult({
    required this.outcome,
    this.serverRequestId,
    this.acknowledgedAt,
    this.qrPayload,
    this.message,
  });
}

/// Simplified ARAN Emergency SOS Screen opened after Swipe for SOS on ARAN Home.
///
/// Reuses RescueLink LK's [RescueRequestModel], [RescueRequestRepository],
/// [RescueProfileRepository], and [RescueLinkLocalizations].
class AranSosEmergencyScreen extends StatefulWidget {
  final RescueRequestRepository? requestsRepository;
  final RescueProfileRepository? profileRepository;
  final Future<bool> Function()? isLocationServiceEnabled;
  final Future<LocationPermission> Function()? checkLocationPermission;
  final Future<LocationPermission> Function()? requestLocationPermission;
  final Future<Position> Function()? getCurrentPosition;
  final Future<SosTransmissionResult> Function(RescueRequestModel request)?
      onSubmitSos;
  final VoidCallback? onBackPressed;

  const AranSosEmergencyScreen({
    super.key,
    this.requestsRepository,
    this.profileRepository,
    this.isLocationServiceEnabled,
    this.checkLocationPermission,
    this.requestLocationPermission,
    this.getCurrentPosition,
    this.onSubmitSos,
    this.onBackPressed,
  });

  @override
  State<AranSosEmergencyScreen> createState() => _AranSosEmergencyScreenState();
}

class _AranSosEmergencyScreenState extends State<AranSosEmergencyScreen> {
  static const Color _bgColor = Color(0xFFF5F8FD);
  static const Color _navy = Color(0xFF173B60);
  static const Color _secondaryBlue = Color(0xFF28669E);
  static const Color _sosRed = Color(0xFFC60019);
  static const Color _sosBrightRed = Color(0xFFE52232);
  static const Color _lightBlueBorder = Color(0xFFCFE0F0);

  static const List<({String id, IconData icon})> _categories = [
    (id: 'Flood', icon: Icons.water_drop_rounded),
    (id: 'Landslide', icon: Icons.terrain_rounded),
    (id: 'Fire', icon: Icons.local_fire_department_rounded),
    (id: 'Medical', icon: Icons.medical_services_rounded),
    (id: 'Trapped', icon: Icons.warning_amber_rounded),
    (id: 'Other', icon: Icons.help_outline_rounded),
  ];

  static const List<String> _urgencyLevels = ['Critical', 'High', 'Moderate'];

  late final RescueRequestRepository _requestsRepo;
  late final RescueProfileRepository _profileRepo;

  final _manualLocationController = TextEditingController();
  final _peopleAffectedController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _additionalDetailsController = TextEditingController();

  String? _selectedCategory;
  String? _selectedUrgency;

  bool _isDetailsExpanded = false;
  bool _showManualLocationInput = false;
  bool _isCapturingGps = false;
  bool _isSubmitting = false;

  double? _latitude;
  double? _longitude;
  String _locationStatus = 'Location not captured yet';

  String? _validationError;
  RescueRequestModel? _latestSavedRequest;
  String? _transmissionMessage;
  SosTransmissionOutcome? _transmissionOutcome;

  @override
  void initState() {
    super.initState();
    _requestsRepo =
        widget.requestsRepository ?? RescueRequestRepository.instance;
    _profileRepo = widget.profileRepository ?? RescueProfileRepository.instance;
  }

  @override
  void dispose() {
    _manualLocationController.dispose();
    _peopleAffectedController.dispose();
    _landmarkController.dispose();
    _additionalDetailsController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && context.canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _captureGpsLocation() async {
    if (_isCapturingGps || _isSubmitting) return;

    setState(() {
      _isCapturingGps = true;
      _locationStatus = 'Checking location services...';
      _validationError = null;
    });

    try {
      final serviceEnabled = await (widget.isLocationServiceEnabled?.call() ??
          Geolocator.isLocationServiceEnabled());
      if (!mounted) return;
      if (!serviceEnabled) {
        setState(() {
          _locationStatus =
              'Location services disabled — enter location manually';
          _showManualLocationInput = true;
        });
        return;
      }

      var permission = await (widget.checkLocationPermission?.call() ??
          Geolocator.checkPermission());
      if (!mounted) return;

      if (permission == LocationPermission.denied) {
        permission = await (widget.requestLocationPermission?.call() ??
            Geolocator.requestPermission());
        if (!mounted) return;
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationStatus =
              'GPS permission denied — enter location manually';
          _showManualLocationInput = true;
        });
        return;
      }

      setState(() {
        _locationStatus = 'Capturing GPS coordinates...';
      });

      final position = await (widget.getCurrentPosition?.call() ??
          Geolocator.getCurrentPosition());
      if (!mounted) return;

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationStatus =
            'GPS captured (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locationStatus = 'Unable to capture GPS — enter location manually';
        _showManualLocationInput = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isCapturingGps = false);
      }
    }
  }

  bool get _hasValidLocation =>
      (_latitude != null && _longitude != null) ||
      _manualLocationController.text.trim().isNotEmpty;

  String _effectiveLocationText() {
    final manual = _manualLocationController.text.trim();
    final landmark = _landmarkController.text.trim();
    final base = manual.isNotEmpty
        ? manual
        : (_latitude != null && _longitude != null
            ? 'GPS: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}'
            : '');
    if (landmark.isEmpty) return base;
    if (base.isEmpty) return landmark;
    return '$base (Near $landmark)';
  }

  Future<void> _onSendSosTapped() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    if (_selectedCategory == null) {
      setState(() {
        _validationError = 'Please select an emergency category.';
      });
      return;
    }

    if (!_hasValidLocation) {
      setState(() {
        _showManualLocationInput = true;
        _validationError =
            'Please capture your GPS location or enter your location manually.';
      });
      return;
    }

    if (_selectedCategory == 'Other' &&
        _additionalDetailsController.text.trim().isEmpty) {
      setState(() {
        _isDetailsExpanded = true;
        _validationError =
            'Please provide additional details for "Other" emergency.';
      });
      return;
    }

    setState(() => _validationError = null);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Confirm Emergency SOS',
            style: TextStyle(
              color: _navy,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          content: Text(
            'Category: $_selectedCategory\n'
            'Location: ${_effectiveLocationText()}\n\n'
            'Proceed to submit this SOS request?',
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              key: const Key('aran_sos_confirm_cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('aran_sos_confirm_submit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _sosRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirm & Send'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await _submitSosRequest();
  }

  Future<void> _submitSosRequest() async {
    if (_isSubmitting) return;

    final now = DateTime.now();
    final localId = RescueRequestRepository.generateLocalReferenceId(now);
    final profile = _profileRepo.currentProfile;
    final parsedPeople = int.tryParse(_peopleAffectedController.text.trim());

    final initialRequest = RescueRequestModel(
      localReferenceId: localId,
      emergencyCategory: _selectedCategory!,
      location: _effectiveLocationText(),
      latitude: _latitude,
      longitude: _longitude,
      affectedPersonCount: parsedPeople,
      urgency: _selectedUrgency,
      description: _additionalDetailsController.text.trim(),
      contactNumber: profile.contactNumber,
      createdAt: now,
      transmissionStatus: 'Not sent',
    );

    _requestsRepo.addRequest(initialRequest);

    setState(() {
      _isSubmitting = true;
      _latestSavedRequest = initialRequest;
      _transmissionOutcome = SosTransmissionOutcome.sending;
      _transmissionMessage = null;
    });

    try {
      if (widget.onSubmitSos == null) {
        // Backend SOS API unavailable: keep status truthfully as "Not sent".
        if (!mounted) return;
        setState(() {
          _transmissionOutcome = SosTransmissionOutcome.notSent;
          _transmissionMessage =
              'Saved locally (Not sent). Backend SOS transmission is pending integration; no alert was sent.';
        });
        return;
      }

      final result = await widget.onSubmitSos!(initialRequest);
      if (!mounted) return;

      if (result.outcome == SosTransmissionOutcome.received &&
          result.serverRequestId != null) {
        final updated = initialRequest.copyWith(
          serverRequestId: result.serverRequestId,
          transmissionStatus: 'Received',
          acknowledgedAt: result.acknowledgedAt ?? DateTime.now(),
          qrPayload: result.qrPayload,
        );
        _requestsRepo.updateRequest(updated);
        setState(() {
          _latestSavedRequest = updated;
          _transmissionOutcome = SosTransmissionOutcome.received;
          _transmissionMessage = result.message ??
              'Server acknowledged receipt (${updated.serverRequestId}). Receipt does not confirm rescue dispatch.';
        });
      } else if (result.outcome == SosTransmissionOutcome.failed) {
        setState(() {
          _transmissionOutcome = SosTransmissionOutcome.failed;
          _transmissionMessage = result.message ??
              'Transmission failed. Request remains saved locally as Not sent.';
        });
      } else {
        setState(() {
          _transmissionOutcome = result.outcome;
          _transmissionMessage = result.message ??
              'Saved locally (Not sent). Server acknowledgment has not been received.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _transmissionOutcome = SosTransmissionOutcome.failed;
        _transmissionMessage =
            'Transmission failed. Request remains saved locally as Not sent.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = RescueLinkLocalizations.fromLanguage(
      _profileRepo.currentProfile.preferredLanguage,
    );

    return Scaffold(
      backgroundColor: _bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              key: const Key('aran_sos_scroll'),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Circular Back button
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: _lightBlueBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0C173B60),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        key: const Key('aran_sos_back_button'),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: _navy,
                        ),
                        tooltip: 'Back',
                        padding: EdgeInsets.zero,
                        onPressed: _handleBack,
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // 2. RescueLink LK branding
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        AppAssets.rescuelinkHomeLogo,
                        width: 28,
                        height: 28,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.health_and_safety_rounded,
                          color: Color(0xFF0F766E),
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                          children: [
                            TextSpan(
                              text: 'RescueLink ',
                              style: TextStyle(color: _navy),
                            ),
                            TextSpan(
                              text: 'LK',
                              style: TextStyle(color: Color(0xFF0F766E)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // 3. Red circular SOS icon
                  Center(
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFCA5A5),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.sos_rounded,
                        color: _sosRed,
                        size: 32,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 4. Heading: "Emergency SOS"
                  const Text(
                    'Emergency SOS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // 5. Subtitle
                  const Text(
                    'What kind of emergency are you facing?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 6. 2-column Emergency Category grid
                  _buildCategoryGrid(loc),

                  const SizedBox(height: 14),

                  // 7. Compact Location Card
                  _buildLocationCard(),

                  const SizedBox(height: 12),

                  // 8. Collapsible Emergency Details section
                  _buildCollapsibleDetails(),

                  if (_validationError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _validationError!,
                      key: const Key('aran_sos_validation_error'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _sosRed,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  if (_latestSavedRequest != null) ...[
                    const SizedBox(height: 12),
                    _buildStatusBanner(loc),
                  ],

                  const SizedBox(height: 16),

                  // 9. Full-width red Send SOS button
                  _buildSendSosButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryGrid(RescueLinkLocalizations loc) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, index) {
        final item = _categories[index];
        final isSelected = _selectedCategory == item.id;
        final label = loc.emergencyCategory(item.id);

        return Semantics(
          button: true,
          selected: isSelected,
          label: label,
          child: Material(
            color: isSelected ? const Color(0xFFEAF3FC) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: Key('aran_sos_category_${item.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: _isSubmitting
                  ? null
                  : () {
                      setState(() {
                        _selectedCategory = item.id;
                        _validationError = null;
                      });
                    },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? _secondaryBlue : _lightBlueBorder,
                    width: isSelected ? 2.0 : 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      item.icon,
                      size: 22,
                      color: isSelected ? _secondaryBlue : _navy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _navy,
                          fontSize: 13.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLocationCard() {
    return Container(
      key: const Key('aran_sos_location_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: _secondaryBlue,
                size: 20,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Your Location',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                key: const Key('aran_sos_manual_location_toggle'),
                onPressed: () {
                  setState(() {
                    _showManualLocationInput = !_showManualLocationInput;
                  });
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(
                  _showManualLocationInput ? 'Hide Manual' : 'Enter Manually',
                  style: const TextStyle(
                    color: _secondaryBlue,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _locationStatus,
            key: const Key('aran_sos_location_status'),
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('aran_sos_gps_button'),
              onPressed: _isCapturingGps ? null : _captureGpsLocation,
              icon: _isCapturingGps
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      size: 18,
                      color: _secondaryBlue,
                    ),
              label: const Text(
                'Use Current GPS Location',
                style: TextStyle(
                  color: _secondaryBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _lightBlueBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                minimumSize: const Size(0, 42),
              ),
            ),
          ),
          if (_showManualLocationInput) ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('aran_sos_location_field'),
              controller: _manualLocationController,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'Enter village, street, or address',
                filled: true,
                fillColor: _bgColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _lightBlueBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _lightBlueBorder),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCollapsibleDetails() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
      ),
      child: Column(
        children: [
          InkWell(
            key: const Key('aran_sos_details_toggle'),
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              setState(() => _isDetailsExpanded = !_isDetailsExpanded);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Emergency Details (Optional)',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    _isDetailsExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _secondaryBlue,
                  ),
                ],
              ),
            ),
          ),
          if (_isDetailsExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('aran_sos_people_affected_field'),
                    controller: _peopleAffectedController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'People Affected',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: const Key('aran_sos_urgency_selector'),
                    initialValue: _selectedUrgency,
                    decoration: const InputDecoration(
                      labelText: 'Urgency Level',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: _urgencyLevels
                        .map(
                          (u) => DropdownMenuItem(value: u, child: Text(u)),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _selectedUrgency = val),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('aran_sos_landmark_field'),
                    controller: _landmarkController,
                    decoration: const InputDecoration(
                      labelText: 'Nearby Landmark',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('aran_sos_additional_details_field'),
                    controller: _additionalDetailsController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Additional Details',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(RescueLinkLocalizations loc) {
    final outcome = _transmissionOutcome ?? SosTransmissionOutcome.notSent;
    final statusLabel = switch (outcome) {
      SosTransmissionOutcome.notSent => loc.statusNotSent,
      SosTransmissionOutcome.sending => loc.statusSending,
      SosTransmissionOutcome.received => loc.statusReceived,
      SosTransmissionOutcome.failed => loc.statusFailed,
    };

    final isReceived = outcome == SosTransmissionOutcome.received;
    final bg = isReceived ? const Color(0xFFE6F7EE) : const Color(0xFFFFF8EB);
    final border =
        isReceived ? const Color(0xFFBDE8D1) : const Color(0xFFE7C78C);
    final textColor =
        isReceived ? const Color(0xFF0F766E) : const Color(0xFF7A5100);

    return Container(
      key: const Key('aran_sos_status_banner'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status: $statusLabel (${_latestSavedRequest!.displayRequestId})',
            style: TextStyle(
              color: textColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_transmissionMessage != null) ...[
            const SizedBox(height: 4),
            Text(
              _transmissionMessage!,
              style: TextStyle(
                color: textColor,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSendSosButton() {
    return Semantics(
      button: true,
      label: 'Send SOS',
      enabled: !_isSubmitting,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          gradient: LinearGradient(
            colors: _isSubmitting
                ? const [Color(0xFFDC7A84), Color(0xFFC45C66)]
                : const [_sosBrightRed, _sosRed],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33C60019),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('aran_sos_send_button'),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: _isSubmitting ? null : _onSendSosTapped,
            child: Center(
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Send SOS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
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
