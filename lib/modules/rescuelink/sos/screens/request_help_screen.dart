import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aran/core/constants/app_constants.dart';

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

// ========================================
// REQUEST HELP SCREEN
// ========================================

class RequestHelpScreen extends StatefulWidget {
  const RequestHelpScreen({super.key});

  @override
  State<RequestHelpScreen> createState() => _RequestHelpScreenState();
}

class _RequestHelpScreenState extends State<RequestHelpScreen> {
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otherEmergencyController = TextEditingController();

  String _selectedEmergency = 'Disaster';

  Uint8List? _photoBytes;
  bool _cameraOpening = false;
  bool _isSubmitting = false;
  bool _isSubmitted = false;

  @visibleForTesting
  set photoBytesForTesting(Uint8List? bytes) {
    setState(() {
      _photoBytes = bytes;
    });
  }

  String? _emergencyError;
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

  bool get _hasUnsavedData {
    if (_isSubmitted) return false;
    return _locationController.text.trim().isNotEmpty ||
        _descriptionController.text.trim().isNotEmpty ||
        _phoneController.text.trim().isNotEmpty ||
        (_selectedEmergency == 'Other' &&
            _otherEmergencyController.text.trim().isNotEmpty) ||
        _photoBytes != null;
  }

  Future<bool> _confirmLeaveWithoutSending() async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: RescueLinkColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Unsent SOS Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
            content: const Text(
              'Your request details are ready locally ("Not sent") but have not been transmitted to the rescue server. Persistent drafts are not yet supported, so returning to Home now will clear your entered details.\n\nDo you want to return to Home or stay on the form?',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: RescueLinkColors.navy,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text(
                  'Stay on Form',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: RescueLinkColors.teal,
                  ),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: RescueLinkColors.darkTeal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Leave to Home'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // ========================================
  // BACK TO HOME
  // ========================================

  Future<void> _goHome() async {
    if (_hasUnsavedData) {
      final shouldLeave = await _confirmLeaveWithoutSending();
      if (!mounted || !shouldLeave) {
        return;
      }
    }

    if (!mounted) return;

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

  Future<void> _submitRequest() async {
    // Debounce repeated taps while processing
    if (_isSubmitting) return;

    // Close the keyboard first
    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _emergencyError = null;
      _locationError = null;
      _phoneError = null;
    });

    final l10n = RescueLinkLocalizations.of(context);
    final locationText = _locationController.text.trim();
    final phoneText = _phoneController.text.trim();
    final otherText = _otherEmergencyController.text.trim();

    bool hasError = false;

    // 0. Required field validation: Custom Emergency Type when Other is selected
    if (_selectedEmergency == 'Other') {
      if (otherText.isEmpty) {
        _emergencyError = l10n.pleaseSpecifyEmergencyType;
        hasError = true;
      }
    }

    // 1. Required field validation: Location
    if (locationText.isEmpty) {
      _locationError = l10n.pleaseEnterLocation;
      hasError = true;
    }

    // 2. Required field validation: Contact Number (+94 9 digits)
    final phoneValidationError = _validateContactNumber(phoneText, l10n);
    if (phoneValidationError != null) {
      _phoneError = phoneValidationError;
      hasError = true;
    } else if (phoneText.isEmpty) {
      _phoneError = l10n.pleaseEnterValidPhone;
      hasError = true;
    }

    if (hasError) {
      setState(() {
        _isSubmitting = false;
      });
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

    // Save into repository for tracking in My Requests
    RescueRequestRepository.instance.addRequest(request);

    // 4. Navigate to Request Details Screen (full-page screen, NOT Thank You sheet)
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(name: '/request-details'),
        builder: (context) => RequestDetailsScreen(request: request),
      ),
    );

    if (!mounted) return;

    if (completed == true) {
      _isSubmitted = true;
      _locationController.clear();
      _descriptionController.clear();
      _phoneController.clear();
      _otherEmergencyController.clear();
      _photoBytes = null;
      _emergencyError = null;
      _locationError = null;
      _phoneError = null;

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
      return;
    }

    if (mounted) {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  // ========================================
  // MAIN SCREEN
  // ========================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n =
            RescueLinkLocalizations.fromLanguage(profile.preferredLanguage);

        return PopScope(
          canPop: !_hasUnsavedData,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            final shouldLeave = await _confirmLeaveWithoutSending();
            if (shouldLeave && context.mounted) {
              _isSubmitted = true;
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: '/rescuelink-home'),
                    builder: (context) =>
                        const RescueLinkHomeScreen(initialIndex: 0),
                  ),
                );
              }
            }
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

                              const SizedBox(height: 16),

                              _sectionTitle(
                                l10n.yourLocationLabel,
                                Icons.location_on_rounded,
                              ),

                              const SizedBox(height: 8),

                              _locationField(l10n),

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
              onPressed: _goHome,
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
            key: 'Food & Water',
            title: l10n.emergencyCategory('Food & Water'),
            icon: Icons.restaurant_rounded,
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
                color: hasError ? const Color(0xFFD32F2F) : RescueLinkColors.border,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError ? const Color(0xFFD32F2F) : RescueLinkColors.teal,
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
                color: hasError ? const Color(0xFFD32F2F) : RescueLinkColors.border,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError ? const Color(0xFFD32F2F) : RescueLinkColors.teal,
                width: 1.5,
              ),
            ),
            prefixIcon: const Icon(
              Icons.my_location_outlined,
              size: 21,
              color: Color(0xFF66758D),
            ),
            suffixIcon: IconButton(
              tooltip: l10n.useGpsLocation,
              onPressed: () {
                _message(
                  'GPS is not connected yet. '
                  'Please enter your location manually.',
                );
              },
              icon: const Icon(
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
              setState(() {});
            },
            style: const TextStyle(fontSize: 13, color: RescueLinkColors.navy),
            decoration: InputDecoration(
              hintText: l10n.describeNeedHint,
              hintStyle: const TextStyle(color: Color(0xFF66758D), fontSize: 12.5),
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

  String? _validateContactNumber(
    String text,
    RescueLinkLocalizations l10n,
  ) {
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
