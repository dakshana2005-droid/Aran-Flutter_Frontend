import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:math';

import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/core/location/device_location_service.dart';
import 'package:aran/modules/nearfix/service_discovery/services/osm_address_lookup.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../l10n/rescuelink_localizations.dart';
import '../../home/models/rescue_user_profile_model.dart';
import '../../home/repositories/rescue_profile_repository.dart';
import '../../home/screens/rescuelink_home_screen.dart'
    show RescueLinkHomeScreen;

import '../models/rescue_request_model.dart';
import '../repositories/rescue_request_repository.dart';
import '../widgets/voice_record_card.dart';
import 'rescue_camera_screen.dart';
import 'request_details_screen.dart';
import '../../../aran/authentication/services/guest_usage_limit.dart';

// ========================================
// REQUEST HELP SCREEN
// ========================================

class RequestHelpScreen extends StatefulWidget {
  const RequestHelpScreen({
    super.key,
    this.locationService,
    this.addressLookup,
  });

  /// Device position for the GPS button; the real device by default.
  final DeviceLocationService? locationService;

  /// Readable address for a GPS point; backend first, then OpenStreetMap.
  final Future<String?> Function(double latitude, double longitude)?
  addressLookup;

  @override
  State<RequestHelpScreen> createState() => _RequestHelpScreenState();
}

class _RequestHelpScreenState extends State<RequestHelpScreen> {
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otherEmergencyController = TextEditingController();
  final _affectedPeopleController = TextEditingController();
  final _reliefUnitController = TextEditingController();
  final _reliefQuantityController = TextEditingController();

  String _selectedEmergency = 'Disaster';
  // Request Type toggle: 'emergency' (Emergency help now) or 'relief'
  // (Relief support). Emergency is selected by default.
  String? _selectedRequestType = 'relief';
  String? _selectedReliefCategory;
  String? _selectedReliefUrgency;
  String? _reliefIdempotencyKey;

  Uint8List? _photoBytes;
  bool _cameraOpening = false;
  bool _isSubmitting = false;
  bool _locating = false;

  @visibleForTesting
  set photoBytesForTesting(Uint8List? bytes) {
    setState(() {
      _photoBytes = bytes;
    });
  }

  String? _emergencyError;
  String? _requestTypeError;
  String? _reliefError;

  /// Per-field relief messages shown under each box (category, urgency, item,
  /// people, unit, qty).
  Map<String, String> _reliefFieldErrors = const {};

  /// Clears one field's message (and the summary once none are left).
  void _clearReliefField(String field) {
    if (!_reliefFieldErrors.containsKey(field) && _reliefError == null) return;
    setState(() {
      _reliefFieldErrors = Map.of(_reliefFieldErrors)..remove(field);
      if (_reliefFieldErrors.isEmpty) _reliefError = null;
    });
  }
  String? _locationError;
  String? _phoneError;

  // ========================================
  // CAMERA
  // ========================================

  Future<void> _takePhoto() async {
    if (_cameraOpening) return;

    setState(() {
      _cameraOpening = true;
    });

    try {
      final photo = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (context) => const RescueCameraScreen()),
      );

      if (!mounted || photo == null) return;

      setState(() {
        _photoBytes = photo;
      });
    } catch (error) {
      _message('Unable to open camera: $error');
    } finally {
      if (mounted) {
        setState(() {
          _cameraOpening = false;
        });
      }
    }
  }

  // ========================================
  // DISPOSE
  // ========================================

  @override
  void dispose() {
    _locationController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _otherEmergencyController.dispose();
    _affectedPeopleController.dispose();
    _reliefUnitController.dispose();
    _reliefQuantityController.dispose();
    super.dispose();
  }

  // ========================================
  // SHOW MESSAGE
  // ========================================

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: RescueLinkColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _invalidateReliefIdempotencyKey() {
    _reliefIdempotencyKey = null;
  }

  // ========================================
  // BACK TO HOME
  // ========================================

  void _navigateToHome() {
    if (!mounted) return;
    RescueLinkHomeScreen.selectTab(0);

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/rescuelink-home'),
          builder: (context) => const RescueLinkHomeScreen(initialIndex: 0),
        ),
      );
    }
  }

  // ========================================
  // SUBMIT REQUEST (NAVIGATES TO REQUEST DETAILS)
  // ========================================

  String _generateClientRequestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _submitRequest() async {
    // Debounce repeated taps while processing
    if (_isSubmitting) return;

    // Close the keyboard first
    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _requestTypeError = null;
      _reliefError = null;
      _reliefFieldErrors = const {};
      _emergencyError = null;
      _locationError = null;
      _phoneError = null;
    });

    final l10n = RescueLinkLocalizations.of(context);
    final locationText = _locationController.text.trim();
    final phoneText = _phoneController.text.trim();
    final otherText = _otherEmergencyController.text.trim();
    final reliefItemName = _descriptionController.text.trim();
    final affectedPeople = int.tryParse(_affectedPeopleController.text.trim());
    final reliefQuantity = double.tryParse(_reliefQuantityController.text.trim());

    bool hasError = false;

    if (_selectedRequestType == null) {
      _requestTypeError = l10n.chooseRequestTypeError;
      hasError = true;
    }

    final isEmergency = _selectedRequestType == 'emergency';
    final isRelief = _selectedRequestType == 'relief';

    if (isEmergency && _selectedEmergency == 'Other') {
      if (otherText.isEmpty) {
        _emergencyError = l10n.pleaseSpecifyEmergencyType;
        hasError = true;
      }
    }

    if (locationText.isEmpty) {
      _locationError = l10n.pleaseEnterLocation;
      hasError = true;
    }

    if (isEmergency) {
      final phoneValidationError = _validateContactNumber(phoneText, l10n);
      if (phoneValidationError != null) {
        _phoneError = phoneValidationError;
        hasError = true;
      } else if (phoneText.isEmpty) {
        _phoneError = l10n.pleaseEnterValidPhone;
        hasError = true;
      }
    }

    if (isRelief) {
      // One message under each box that needs fixing.
      final unit = _reliefUnitController.text.trim();
      final peopleText = _affectedPeopleController.text.trim();
      final qtyText = _reliefQuantityController.text.trim();
      _reliefFieldErrors = {
        if (_selectedReliefCategory == null) 'category': 'Choose a category.',
        if (_selectedReliefUrgency == null) 'urgency': 'Choose how urgent it is.',
        if (reliefItemName.isEmpty)
          'item': 'Enter what you need.'
        else if (reliefItemName.length < 2)
          'item': 'Item name is too short.',
        if (peopleText.isEmpty)
          'people': 'Enter how many people are affected.'
        else if (affectedPeople == null ||
            affectedPeople < 1 ||
            affectedPeople > 100000)
          'people': 'Enter a number from 1 to 100,000.',
        if (unit.isEmpty) 'unit': 'Enter a unit, e.g. packs.',
        if (qtyText.isEmpty)
          'qty': 'Enter a quantity.'
        else if (reliefQuantity == null ||
            !reliefQuantity.isFinite ||
            reliefQuantity < 1 ||
            reliefQuantity > 1000000)
          'qty': 'Enter a number from 1 to 1,000,000.',
      };
      if (_reliefFieldErrors.isNotEmpty) {
        _reliefError = l10n.reliefFieldRequired;
        hasError = true;
      }
    }

    if (hasError) {
      setState(() {
        _isSubmitting = false;
      });
      return;
    }

    // Guests share a limited number of SOS / help requests before registering.
    if (!await GuestUsageLimit.consumeOrPrompt(context)) {
      if (mounted) setState(() => _isSubmitting = false);
      return;
    }
    if (!mounted) return;

    if (isRelief) {
      await _submitReliefRequest(
        l10n: l10n,
        locationText: locationText,
        affectedPeople: affectedPeople!,
        itemName: reliefItemName,
        quantity: reliefQuantity!,
        category: _selectedReliefCategory!,
        unit: _reliefUnitController.text.trim(),
        urgency: _reliefUrgencyValue(_selectedReliefUrgency!),
      );
      return;
    }

    // 3. Construct strongly typed RescueRequestModel with standardized local reference ID (RL-YYYYMMDD-XXXX)
    final now = DateTime.now();
    final localId = RescueRequestRepository.generateLocalReferenceId(now);

    // Use custom emergency type if "Other" is selected, otherwise use standard category
    final effectiveEmergencyCategory = (_selectedEmergency == 'Other')
        ? otherText
        : _selectedEmergency;

    final request = RescueRequestModel(
      localReferenceId: localId,
      emergencyCategory: effectiveEmergencyCategory,
      location: locationText,
      description: _descriptionController.text.trim(),
      contactNumber: phoneText,
      photoBytes: _photoBytes,
      createdAt: now,
      transmissionStatus: 'Not sent',
    );
    try {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container == null) {
        if (kReleaseMode) {
          throw StateError('Live RescueLink SOS session is unavailable.');
        }
        RescueRequestRepository.instance.addRequest(request);
      } else {
        final liveContainer = container;
        final session = liveContainer.read(authSessionServiceProvider).state;
        final repository = liveContainer.read(rescueSosApiRepositoryProvider);
        String? guestToken;
        List<Map<String, dynamic>> guestContacts =
            const <Map<String, dynamic>>[];
        if (!session.isAuthenticated) {
          final guest = liveContainer.read(guestSessionCoordinatorProvider);
          final guestSession = await guest.ensureSession();
          guestToken = guestSession?.sessionToken;
          if (guestToken == null || guestToken.isEmpty) {
            throw StateError('Guest SOS session unavailable.');
          }
          guestContacts = <Map<String, dynamic>>[
            <String, dynamic>{'name': 'Reporter', 'phoneNumber': phoneText},
          ];
        }
        final response = await repository.submit(
          clientRequestId: _generateClientRequestId(),
          emergencyCategory: effectiveEmergencyCategory,
          locationDescription: locationText,
          reporterPhone: phoneText,
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          guestContacts: guestContacts,
          guestToken: guestToken,
        );
        final serverId = response['id']?.toString();
        if (serverId == null || serverId.isEmpty) {
          throw StateError(
            'SOS response did not contain an authoritative request ID.',
          );
        }
        final transmitted =
            response['personalSmsStatus']?.toString() == 'PreparedForDevice'
            ? 'Prepared for SMS'
            : response['serverReceiptStatus']?.toString() ?? 'Received';
        final savedRequest = request.copyWith(
          serverRequestId: serverId,
          transmissionStatus: transmitted,
          qrPayload: response['compactSmsPayload']?.toString(),
        );
        RescueRequestRepository.instance.addRequest(savedRequest);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'The help request could not be submitted. Please try again.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    if (!mounted) return;
    final savedRequest = RescueRequestRepository.instance.latestRequest;
    if (savedRequest == null) return;

    // 4. Navigate to Request Details Screen (full-page screen, NOT Thank You sheet)
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: '/request-details'),
        builder: (context) => RequestDetailsScreen(request: savedRequest),
      ),
    );

    if (!mounted) return;

    if (completed == true) {
      _locationController.clear();
      _descriptionController.clear();
      _phoneController.clear();
      _otherEmergencyController.clear();
      _affectedPeopleController.clear();
      _reliefUnitController.clear();
      _reliefQuantityController.clear();
      _selectedRequestType = 'relief';
      _selectedReliefCategory = null;
      _selectedReliefUrgency = null;
      _reliefIdempotencyKey = null;
      _photoBytes = null;
      _emergencyError = null;
      _requestTypeError = null;
      _reliefError = null;
      _reliefFieldErrors = const {};
      _locationError = null;
      _phoneError = null;

      _navigateToHome();
      return;
    }

    if (mounted) {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Future<void> _submitReliefRequest({
    required RescueLinkLocalizations l10n,
    required String locationText,
    required int affectedPeople,
    required String itemName,
    required double quantity,
    required String category,
    required String unit,
    required int urgency,
  }) async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final session = container.read(authSessionServiceProvider).state;
      String? guestToken;
      if (!session.isAuthenticated) {
        final guest = container.read(guestSessionCoordinatorProvider);
        guestToken = (await guest.ensureSession())?.sessionToken;
        if (guestToken == null || guestToken.isEmpty) {
          throw StateError('Guest session unavailable.');
        }
      }

      _reliefIdempotencyKey ??= _generateClientRequestId();
      final reliefRequest = await container
          .read(reliefRequestApiRepositoryProvider)
          .submit(
            idempotencyKey: _reliefIdempotencyKey!,
            affectedPersonCount: affectedPeople,
            urgency: urgency,
            locationDescription: locationText,
            itemCategory: category,
            itemName: itemName,
            itemUnit: unit,
            itemQuantity: quantity,
            guestToken: guestToken,
          );
      if (!mounted) return;

      final completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          settings: const RouteSettings(name: '/request-details'),
          builder: (context) =>
              RequestDetailsScreen.relief(request: reliefRequest),
        ),
      );
      if (!mounted) return;

      if (completed == true) {
        _locationController.clear();
        _descriptionController.clear();
        _affectedPeopleController.clear();
        _reliefUnitController.clear();
        _reliefQuantityController.clear();
        _selectedRequestType = 'relief';
        _selectedReliefCategory = null;
        _selectedReliefUrgency = null;
        _reliefIdempotencyKey = null;
        _photoBytes = null;
        _navigateToHome();
        return;
      }

      setState(() {
        _isSubmitting = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      final message = error is AppException
          ? error.message
          : l10n.requestSubmissionFailed;
      _message(message);
    }
  }

  int _reliefUrgencyValue(String urgency) => switch (urgency) {
    'Low' => 0,
    'High' => 2,
    'Critical' => 3,
    _ => 1,
  };

  // ========================================
  // MAIN SCREEN
  // ========================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        final isRootRoute =
            ModalRoute.of(context)?.isFirst ?? !Navigator.of(context).canPop();

        return PopScope<void>(
          canPop: !isRootRoute,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              RescueLinkHomeScreen.selectTab(0);
              return;
            }
            _navigateToHome();
          },
          child: Scaffold(
            backgroundColor: RescueLinkColors.background,
            resizeToAvoidBottomInset: true,
            // Strictly NO bottom navigation bar on Request Help screen
            bottomNavigationBar: null,
            body: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      _header(),

                      Expanded(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _heroBanner(l10n),

                              const SizedBox(height: 16),

                              _sectionTitle(
                                l10n.requestClassificationLabel,
                                Icons.rule_folder_rounded,
                              ),

                              const SizedBox(height: 8),

                              _requestTypeSelector(l10n),

                              if (_requestTypeError != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _requestTypeError!,
                                  style: const TextStyle(
                                    color: Color(0xFFD32F2F),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],

                              if (_selectedRequestType == 'emergency') ...[
                                const SizedBox(height: 16),
                                _sectionTitle(
                                  l10n.emergencyTypeLabel,
                                  Icons.emergency_rounded,
                                  subtitle: l10n.selectEmergencyTypeHelper,
                                ),
                                const SizedBox(height: 8),
                                _emergencyGrid(l10n),
                                if (_selectedEmergency == 'Other') ...[
                                  const SizedBox(height: 12),
                                  _otherEmergencyField(l10n),
                                ],
                              ],

                              if (_selectedRequestType == 'relief') ...[
                                const SizedBox(height: 16),
                                _reliefFields(l10n),
                              ],

                              if (_selectedRequestType != null) ...[
                                const SizedBox(height: 16),
                                _sectionTitle(
                                  l10n.yourLocationLabel,
                                  Icons.location_on_rounded,
                                ),
                                const SizedBox(height: 8),
                                _locationField(l10n),
                              ],

                              if (_selectedRequestType == 'emergency') ...[
                                const SizedBox(height: 16),
                                _sectionTitle(
                                  l10n.describeNeedLabel,
                                  Icons.description_outlined,
                                ),
                                const SizedBox(height: 8),
                                _descriptionWithVoice(l10n),
                                const SizedBox(height: 16),
                                _sectionTitle(
                                  l10n.contactNumberLabel,
                                  Icons.call_rounded,
                                ),
                                const SizedBox(height: 8),
                                _contactField(l10n),
                                const SizedBox(height: 16),
                                _sectionTitle(
                                  l10n.addPhotoOptional,
                                  Icons.image_outlined,
                                ),
                                const SizedBox(height: 8),
                                _photoButton(l10n),
                                const SizedBox(height: 10),
                                Text(
                                  l10n.emergencySubmissionDisclaimer,
                                  style: const TextStyle(
                                    color: Color(0xFF526579),
                                    fontSize: 11,
                                  ),
                                ),
                              ],

                              if (_reliefError != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _reliefError!,
                                  style: const TextStyle(
                                    color: Color(0xFFD32F2F),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),

                              _submitButton(l10n),

                              const SizedBox(height: 16),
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
      },
    );
  }

  // ========================================
  // HEADER
  // ========================================

  Widget _header() {
    return Container(
      color: RescueLinkColors.background,
      width: double.infinity,
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Back',
              onPressed: _navigateToHome,
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 26,
                color: RescueLinkColors.teal,
              ),
            ),
          ),

          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  RescueLinkAssets.logo,
                  width: 38,
                  height: 38,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.health_and_safety_rounded,
                      size: 34,
                      color: RescueLinkColors.teal,
                    );
                  },
                ),

                const SizedBox(width: 8),

                const Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'RescueLink '),
                        TextSpan(
                          text: 'LK',
                          style: TextStyle(color: Color(0xFF00C0B0)),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: RescueLinkColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 48),
        ],
      ),
    );
  }

  // ========================================
  // REQUEST HELP BANNER
  // ========================================

  Widget _heroBanner(RescueLinkLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            l10n.requestHelpHeading,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              height: 1.15,
              color: RescueLinkColors.navy,
            ),
          ),
        ),

        const SizedBox(height: 5),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            l10n.requestHelpSubheading,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: RescueLinkColors.navy,
            ),
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 130,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset(
              RescueLinkAssets.reliefBanner,
              width: double.infinity,
              height: 130,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
              errorBuilder: (context, error, stackTrace) {
                return const ColoredBox(
                  color: RescueLinkColors.mint,
                  child: Center(
                    child: Icon(
                      Icons.volunteer_activism_rounded,
                      color: RescueLinkColors.teal,
                      size: 45,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ========================================
  // SECTION TITLE
  // ========================================

  Widget _sectionTitle(String title, IconData icon, {String? subtitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: RescueLinkColors.teal),

        const SizedBox(width: 8),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: RescueLinkColors.navy,
                ),
              ),

              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: RescueLinkColors.navy,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _requestTypeSelector(RescueLinkLocalizations l10n) {
    return Row(
      children: [
        // "Emergency help now" was removed: Request Help is relief-only.
        Expanded(
          child: _requestTypeCard(
            key: const Key('request-kind-relief'),
            value: 'relief',
            label: l10n.reliefOption,
            icon: Icons.volunteer_activism_rounded,
          ),
        ),
      ],
    );
  }

  Widget _requestTypeCard({
    required Key key,
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedRequestType == value;
    return Material(
      color: selected ? RescueLinkColors.lightMint : RescueLinkColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _selectedRequestType = value;
            _requestTypeError = null;
            _reliefError = null;
            _reliefFieldErrors = const {};
            _invalidateReliefIdempotencyKey();
          });
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? RescueLinkColors.teal : RescueLinkColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: RescueLinkColors.teal),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: RescueLinkColors.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: RescueLinkColors.teal,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _reliefFields(RescueLinkLocalizations l10n) {
    const categories = <String>[
      'Food',
      'Drinking Water',
      'Water',
      'Medical Supplies',
      'Temporary Shelter Supplies',
      'Clothing',
      'Baby Supplies',
      'Hygiene Supplies',
      'Other',
    ];
    const urgencies = <String>['Low', 'Normal', 'High', 'Critical'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(l10n.reliefCategoryLabel, Icons.category_outlined),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: const Key('relief-category'),
          initialValue: _selectedReliefCategory,
          isExpanded: true,
          decoration: _fieldStyle(l10n.reliefCategoryLabel).copyWith(
            errorText: _reliefFieldErrors['category'],
          ),
          items: categories
              .map(
                (category) => DropdownMenuItem(
                  value: category,
                  child: Text(
                    l10n.reliefCategory(category),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedReliefCategory = value;
              _invalidateReliefIdempotencyKey();
            });
            _clearReliefField('category');
          },
        ),
        const SizedBox(height: 14),
        _sectionTitle(l10n.reliefItemNameLabel, Icons.inventory_2_outlined),
        const SizedBox(height: 8),
        TextField(
          key: const Key('relief-item-name'),
          controller: _descriptionController,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            _invalidateReliefIdempotencyKey();
            _clearReliefField('item');
          },
          decoration: _fieldStyle(l10n.reliefItemNameHint).copyWith(
            counterText: '',
            errorText: _reliefFieldErrors['item'],
            prefixIcon: const Icon(Icons.inventory_2_outlined),
          ),
        ),
        const SizedBox(height: 12),
        _sectionTitle(
          l10n.affectedPeopleCountLabel,
          Icons.people_alt_outlined,
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('relief-affected-people'),
          controller: _affectedPeopleController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) {
            _invalidateReliefIdempotencyKey();
            _clearReliefField('people');
          },
          decoration: _fieldStyle(l10n.affectedPeopleCountLabel).copyWith(
            errorText: _reliefFieldErrors['people'],
          ),
        ),
        const SizedBox(height: 12),
        _sectionTitle(l10n.reliefUrgencyLabel, Icons.priority_high_rounded),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: const Key('relief-urgency'),
          initialValue: _selectedReliefUrgency,
          isExpanded: true,
          decoration: _fieldStyle(l10n.reliefUrgencyLabel).copyWith(
            errorText: _reliefFieldErrors['urgency'],
          ),
          items: urgencies
              .map(
                (urgency) => DropdownMenuItem(
                  value: urgency,
                  child: Text(l10n.reliefUrgency(urgency)),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedReliefUrgency = value;
              _invalidateReliefIdempotencyKey();
            });
            _clearReliefField('urgency');
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('relief-item-unit'),
                controller: _reliefUnitController,
                maxLength: 30,
                onChanged: (_) {
                  _invalidateReliefIdempotencyKey();
                  _clearReliefField('unit');
                },
                decoration: _fieldStyle(l10n.reliefUnitLabel).copyWith(
                  counterText: '',
                  errorText: _reliefFieldErrors['unit'],
                  errorMaxLines: 2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const Key('relief-item-quantity'),
                controller: _reliefQuantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onChanged: (_) {
                  _invalidateReliefIdempotencyKey();
                  _clearReliefField('qty');
                },
                decoration: _fieldStyle(l10n.reliefQuantityLabel).copyWith(
                  errorText: _reliefFieldErrors['qty'],
                  errorMaxLines: 2,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ========================================
  // EMERGENCY CARD
  // ========================================

  Widget _emergencyCard(
    String categoryKey,
    String displayTitle,
    IconData icon, {
    required double height,
  }) {
    final selected = _selectedEmergency == categoryKey;

    return Material(
      color: selected ? RescueLinkColors.lightMint : RescueLinkColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            _selectedEmergency = categoryKey;
            _emergencyError = null;
            _invalidateReliefIdempotencyKey();
          });
        },
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? RescueLinkColors.teal : RescueLinkColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(icon, size: 28, color: RescueLinkColors.teal),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        displayTitle,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: RescueLinkColors.navy,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (selected)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: RescueLinkColors.teal,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ========================================
  // EMERGENCY GRID / ROW (RESPONSIVE)
  // ========================================

  Widget _emergencyGrid(RescueLinkLocalizations l10n) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final isNarrow = screenWidth < 300 || textScale > 1.35;
        final cardHeight = (88.0 * textScale).clamp(88.0, 120.0);

        final items = [
          _EmergencyTypeItem(
            key: 'Disaster',
            title: l10n.emergencyCategory('Disaster'),
            icon: Icons.warning_rounded,
          ),
          _EmergencyTypeItem(
            key: 'Medical',
            title: l10n.emergencyCategory('Medical'),
            icon: Icons.medical_services_rounded,
          ),
          _EmergencyTypeItem(
            key: 'Other',
            title: l10n.emergencyCategory('Other'),
            icon: Icons.more_horiz_rounded,
          ),
        ];

        if (isNarrow) {
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.2,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _emergencyCard(
                item.key,
                item.title,
                item.icon,
                height: cardHeight,
              );
            },
          );
        }

        return Row(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _emergencyCard(
                  items[i].key,
                  items[i].title,
                  items[i].icon,
                  height: cardHeight,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  // ========================================
  // SPECIFY EMERGENCY TYPE (FOR "OTHER")
  // ========================================

  Widget _otherEmergencyField(RescueLinkLocalizations l10n) {
    final hasError = _emergencyError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.edit_note_rounded,
              size: 20,
              color: RescueLinkColors.teal,
            ),
            const SizedBox(width: 6),
            Text(
              l10n.specifyEmergencyTypeLabel,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _otherEmergencyController,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_emergencyError != null) {
              setState(() {
                _emergencyError = null;
              });
            }
          },
          style: const TextStyle(fontSize: 13, color: RescueLinkColors.navy),
          decoration: _fieldStyle(l10n.specifyEmergencyTypeHint).copyWith(
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError
                    ? const Color(0xFFD32F2F)
                    : RescueLinkColors.border,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError
                    ? const Color(0xFFD32F2F)
                    : RescueLinkColors.teal,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              _emergencyError!,
              style: const TextStyle(
                color: Color(0xFFD32F2F),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ========================================
  // INPUT FIELD STYLE
  // ========================================

  InputDecoration _fieldStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF66758D), fontSize: 12.5),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RescueLinkColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RescueLinkColors.teal, width: 1.5),
      ),
    );
  }

  // ========================================
  // GPS LOCATION
  // ========================================

  /// Fills the location field from the device position: GPS, then the
  /// network position indoors, then the last known fix. The field stays
  /// editable so the person can correct or add a landmark.
  Future<void> _useGpsLocation(RescueLinkLocalizations l10n) async {
    if (_locating) return;
    FocusScope.of(context).unfocus();
    setState(() => _locating = true);
    try {
      final fix = await (widget.locationService ?? DeviceLocationService())
          .getBestEffort();
      String? address;
      try {
        address = await _lookupAddress(fix.latitude, fix.longitude);
      } catch (_) {
        address = null; // Offline: the coordinates still locate the person.
      }
      if (!mounted) return;
      final text = (address != null && address.trim().isNotEmpty)
          ? address.trim()
          : '${fix.latitude.toStringAsFixed(5)}, '
                '${fix.longitude.toStringAsFixed(5)}';
      _invalidateReliefIdempotencyKey();
      setState(() {
        _locationController.text = text;
        _locationController.selection = TextSelection.collapsed(
          offset: text.length,
        );
        _locationError = null;
      });
      _message(l10n.gpsAcquired);
    } on LocationCaptureException catch (error) {
      _message(switch (error.failure) {
        LocationCaptureFailure.servicesDisabled =>
          'Location services are turned off. Turn on GPS and try again, '
              'or type your location.',
        LocationCaptureFailure.permissionDenied =>
          'Location permission is needed to use GPS. '
              'Allow it and try again, or type your location.',
        LocationCaptureFailure.permissionDeniedForever =>
          'Location permission was permanently denied. Enable it in '
              'settings, or type your location.',
        LocationCaptureFailure.timeout =>
          'Your location could not be found. Move near a window or turn '
              'on Wi-Fi and try again, or type your location.',
        LocationCaptureFailure.unavailable =>
          'Your location is unavailable right now. '
              'Please type your location.',
      });
    } catch (_) {
      _message(
        'Your location is unavailable right now. Please type your location.',
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<String?> _lookupAddress(double latitude, double longitude) async {
    final custom = widget.addressLookup;
    if (custom != null) return custom(latitude, longitude);
    try {
      final address = await ProviderScope.containerOf(context, listen: false)
          .read(nearFixDiscoveryApiRepositoryProvider)
          .reverseGeocode(latitude: latitude, longitude: longitude);
      if (address != null) return address;
    } catch (_) {
      // Fall through to the direct lookup.
    }
    return OsmAddressLookup().lookup(latitude, longitude);
  }

  // ========================================
  // LOCATION FIELD (WITH VALIDATION)
  // ========================================

  Widget _locationField(RescueLinkLocalizations l10n) {
    final hasError = _locationError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _locationController,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            _invalidateReliefIdempotencyKey();
            if (_locationError != null) {
              setState(() {
                _locationError = null;
              });
            }
          },
          style: const TextStyle(fontSize: 13, color: RescueLinkColors.navy),
          decoration: _fieldStyle(l10n.yourLocationHint).copyWith(
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError
                    ? const Color(0xFFD32F2F)
                    : RescueLinkColors.border,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError
                    ? const Color(0xFFD32F2F)
                    : RescueLinkColors.teal,
                width: 1.5,
              ),
            ),
            prefixIcon: const Icon(
              Icons.my_location_outlined,
              size: 21,
              color: Color(0xFF66758D),
            ),
            suffixIcon: IconButton(
              key: const ValueKey('request-help-gps-button'),
              tooltip: _locating ? l10n.gpsAcquiring : l10n.useGpsLocation,
              onPressed: _locating ? null : () => _useGpsLocation(l10n),
              icon: _locating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: RescueLinkColors.teal,
                      ),
                    )
                  : const Icon(
                      Icons.gps_fixed_rounded,
                      size: 22,
                      color: RescueLinkColors.teal,
                    ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 14,
                  color: Color(0xFFD32F2F),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _locationError!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD32F2F),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ========================================
  // DESCRIPTION + VOICE RECORDING
  // ========================================

  Widget _descriptionWithVoice(RescueLinkLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RescueLinkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _descriptionController,
            minLines: 3,
            maxLines: 5,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              _invalidateReliefIdempotencyKey();
              setState(() {});
            },
            style: const TextStyle(fontSize: 13, color: RescueLinkColors.navy),
            decoration: InputDecoration(
              hintText: l10n.describeNeedHint,
              hintStyle: const TextStyle(
                color: Color(0xFF66758D),
                fontSize: 12.5,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              counterText: '',
            ),
          ),

          const SizedBox(height: 6),

          VoiceRecordCard(characterCount: _descriptionController.text.length),
        ],
      ),
    );
  }

  // ========================================
  // CONTACT NUMBER
  // ========================================

  String? _validateContactNumber(String text, RescueLinkLocalizations l10n) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      return null;
    }
    if (!cleaned.startsWith('7')) {
      return l10n.pleaseEnterValidPhone;
    }
    if (cleaned.length < 9) {
      return l10n.pleaseEnterValidPhone;
    }
    return null;
  }

  Widget _contactField(RescueLinkLocalizations l10n) {
    final errorText =
        _phoneError ?? _validateContactNumber(_phoneController.text, l10n);
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError
                  ? const Color(0xFFD32F2F)
                  : RescueLinkColors.border,
              width: hasError ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: RescueLinkColors.mint,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(11),
                  ),
                ),
                child: const Text(
                  '+94',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: RescueLinkColors.teal,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  onChanged: (_) {
                    if (_phoneError != null) {
                      setState(() {
                        _phoneError = null;
                      });
                    } else {
                      setState(() {});
                    }
                  },
                  style: const TextStyle(
                    fontSize: 13,
                    color: RescueLinkColors.navy,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.contactNumberHint,
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF66758D),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 14,
                  color: Color(0xFFD32F2F),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    errorText,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD32F2F),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ========================================
  // CAMERA + PHOTO PREVIEW
  // ========================================

  Widget _photoButton(RescueLinkLocalizations l10n) {
    if (_photoBytes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.memory(
              _photoBytes!,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              // Retake photo
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cameraOpening ? null : _takePhoto,
                  icon: const Icon(
                    Icons.camera_alt_outlined,
                    color: RescueLinkColors.teal,
                  ),
                  label: Text(
                    l10n.retakePhoto,
                    style: const TextStyle(color: RescueLinkColors.navy),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Remove photo
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cameraOpening
                      ? null
                      : () {
                          setState(() {
                            _photoBytes = null;
                          });
                        },
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: Text(
                    l10n.removePhoto,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Initial Take a Photo button
    return SizedBox(
      width: double.infinity,
      height: 70,
      child: OutlinedButton(
        onPressed: _cameraOpening ? null : _takePhoto,
        style: OutlinedButton.styleFrom(
          backgroundColor: RescueLinkColors.mint,
          side: const BorderSide(color: RescueLinkColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: _cameraOpening
            ? const CircularProgressIndicator(color: RescueLinkColors.teal)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    size: 29,
                    color: RescueLinkColors.teal,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.takePhoto,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: RescueLinkColors.navy,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ========================================
  // SUBMIT REQUEST BUTTON
  // ========================================

  Widget _submitButton(RescueLinkLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: _isSubmitting ? null : _submitRequest,
        style: FilledButton.styleFrom(
          backgroundColor: RescueLinkColors.teal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.send_rounded, size: 24),
        label: Text(
          _isSubmitting ? l10n.submittingButton : l10n.submitRequestButton,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}

class _EmergencyTypeItem {
  final String key;
  final String title;
  final IconData icon;

  const _EmergencyTypeItem({
    required this.key,
    required this.title,
    required this.icon,
  });
}
