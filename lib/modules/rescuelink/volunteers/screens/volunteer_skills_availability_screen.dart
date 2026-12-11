import 'package:flutter/material.dart';

import '../../home/repositories/rescue_profile_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_application_submitted_screen.dart';
import 'volunteer_identity_verification_screen.dart';

/// RescueLink LK Volunteer Registration — Screen 04 (VOL-04: Skills & Availability).
///
/// Follows the approved `Volunteer_04.webp` design:
/// - Shared mint-teal header and rounded white content surface.
/// - Step 1 (`Personal`) marked completed with pale mint check badge and active
///   teal connector line; Step 2 (`Skills`) active; Step 3 (`Verify`) inactive.
/// - `SKILLS` card with 5 multi-select pill chips and conditional fields for
///   `Driving` ("Vehicle available (for driving)") and `Other` ("Please specify (for other)").
/// - `AVAILABILITY` card with 2×2 grids for `When are you usually free? *` and
///   `How far can you travel?`.
/// - Bottom full-width `Continue ->` button gated by required selections.
class VolunteerSkillsAvailabilityScreen extends StatefulWidget {
  final VolunteerPersonalDetailsData personalDetails;
  final VolunteerSkillsAvailabilityData? initialData;
  final ValueChanged<VolunteerSkillsAvailabilityData>? onContinue;
  final VolunteerIdentityVerificationData? initialIdentityData;
  final ValueChanged<VolunteerIdentityVerificationData>? onIdentityDraftChanged;
  final VolunteerDocumentPickerCallback? onPickDocumentImage;
  final VolunteerFaceCaptureCallback? onCaptureFacePhoto;
  final VolunteerApplicationSubmitCallback? onSubmitApplication;
  final VoidCallback? onApplicationCompletedGoHome;
  final VolunteerWithdrawCallback? onWithdrawApplication;

  const VolunteerSkillsAvailabilityScreen({
    super.key,
    required this.personalDetails,
    this.initialData,
    this.onContinue,
    this.initialIdentityData,
    this.onIdentityDraftChanged,
    this.onPickDocumentImage,
    this.onCaptureFacePhoto,
    this.onSubmitApplication,
    this.onApplicationCompletedGoHome,
    this.onWithdrawApplication,
  });

  @override
  State<VolunteerSkillsAvailabilityScreen> createState() =>
      _VolunteerSkillsAvailabilityScreenState();
}

class _VolunteerSkillsAvailabilityScreenState
    extends State<VolunteerSkillsAvailabilityScreen> {
  late VolunteerLanguage _language;
  late Set<String> _selectedSkills;
  late final TextEditingController _vehicleController;
  late final TextEditingController _otherSkillController;
  String? _selectedAvailability;
  String? _selectedTravelDistance;
  VolunteerIdentityVerificationData? _savedIdentityData;

  @override
  void initState() {
    super.initState();
    _language = VolunteerLanguage.values.firstWhere(
      (lang) =>
          lang.code.toUpperCase() ==
          widget.personalDetails.languageCode.toUpperCase(),
      orElse: () => VolunteerLanguage.fromProfileName(
        RescueProfileRepository.instance.currentProfile.preferredLanguage,
      ),
    );
    final initial = widget.initialData;
    _savedIdentityData = widget.initialIdentityData;
    _selectedSkills = initial != null
        ? Set<String>.from(initial.selectedSkills)
        : <String>{};
    _vehicleController = TextEditingController(
      text: initial?.vehicleAvailable ?? '',
    )..addListener(_handleConditionalFieldChanged);
    _otherSkillController = TextEditingController(
      text: initial?.otherSkillDetail ?? '',
    )..addListener(_handleConditionalFieldChanged);
    _selectedAvailability = initial?.availability;
    _selectedTravelDistance = initial?.travelDistance;
  }

  @override
  void dispose() {
    _vehicleController.removeListener(_handleConditionalFieldChanged);
    _otherSkillController.removeListener(_handleConditionalFieldChanged);
    _vehicleController.dispose();
    _otherSkillController.dispose();
    super.dispose();
  }

  void _handleConditionalFieldChanged() {
    if (!mounted) return;
    setState(() {});
  }

  bool get _isDrivingSelected => _selectedSkills.contains('Driving');
  bool get _isOtherSelected => _selectedSkills.contains('Other');

  bool get _hasValidSkills => _selectedSkills.isNotEmpty;

  bool get _hasValidAvailability =>
      _selectedAvailability != null && _selectedAvailability!.trim().isNotEmpty;

  bool get _hasValidTravelDistance =>
      _selectedTravelDistance != null &&
      _selectedTravelDistance!.trim().isNotEmpty;

  bool get _hasValidVehicleDetails =>
      !_isDrivingSelected || _vehicleController.text.trim().isNotEmpty;

  bool get _hasValidOtherSkillDetails =>
      !_isOtherSelected || _otherSkillController.text.trim().isNotEmpty;

  bool get _canContinue =>
      _hasValidSkills &&
      _hasValidAvailability &&
      _hasValidTravelDistance &&
      _hasValidVehicleDetails &&
      _hasValidOtherSkillDetails;

  String? _firstValidationError(VolunteerRegistrationL10n l10n) {
    if (!_hasValidSkills) {
      return l10n.skillsRequiredValidationError;
    }
    if (!_hasValidVehicleDetails) {
      return l10n.vehicleDetailsRequiredValidationError;
    }
    if (!_hasValidOtherSkillDetails) {
      return l10n.otherSkillDetailsRequiredValidationError;
    }
    if (!_hasValidAvailability) {
      return l10n.availabilityRequiredValidationError;
    }
    if (!_hasValidTravelDistance) {
      return l10n.travelDistanceRequiredValidationError;
    }
    return null;
  }

  VolunteerSkillsAvailabilityData _buildSnapshot() {
    final vehicleText =
        _selectedSkills.contains('Driving') &&
            _vehicleController.text.trim().isNotEmpty
        ? _vehicleController.text.trim()
        : null;
    final otherText =
        _selectedSkills.contains('Other') &&
            _otherSkillController.text.trim().isNotEmpty
        ? _otherSkillController.text.trim()
        : null;

    return VolunteerSkillsAvailabilityData(
      selectedSkills: Set<String>.unmodifiable(_selectedSkills),
      vehicleAvailable: vehicleText,
      otherSkillDetail: otherText,
      availability: _selectedAvailability,
      travelDistance: _selectedTravelDistance,
    );
  }

  void _handleBack() {
    Navigator.of(context).pop(_buildSnapshot());
  }

  /// Set after the first Continue, so empty required text boxes show their
  /// message under the box.
  bool _continueAttempted = false;

  Future<void> _handleContinue() async {
    final l10n = VolunteerRegistrationL10n(_language);
    final validationError = _firstValidationError(l10n);
    if (!_continueAttempted) setState(() => _continueAttempted = true);
    if (validationError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(validationError),
            behavior: SnackBarBehavior.floating,
            backgroundColor: VolunteerRegPalette.requiredRed,
            duration: const Duration(seconds: 3),
          ),
        );
      return;
    }
    final data = _buildSnapshot();
    if (widget.onContinue != null) {
      widget.onContinue!(data);
      return;
    }

    final returnedIdentity = await Navigator.of(context)
        .push<VolunteerIdentityVerificationData>(
          MaterialPageRoute<VolunteerIdentityVerificationData>(
            settings: const RouteSettings(
              name: '/volunteer-registration-identity',
            ),
            builder: (context) => VolunteerIdentityVerificationScreen(
              personalDetails: widget.personalDetails,
              skillsDetails: data,
              initialData: _savedIdentityData,
              initialLanguage: _language,
              onDraftChanged: (draft) {
                _savedIdentityData = draft;
                widget.onIdentityDraftChanged?.call(draft);
              },
              onPickDocumentImage: widget.onPickDocumentImage,
              onCaptureFacePhoto: widget.onCaptureFacePhoto,
              onSubmitApplication: widget.onSubmitApplication,
              onApplicationCompletedGoHome: widget.onApplicationCompletedGoHome,
              onWithdrawApplication: widget.onWithdrawApplication,
            ),
          ),
        );

    if (mounted) {
      setState(() {
        if (returnedIdentity != null) {
          _savedIdentityData = returnedIdentity;
          widget.onIdentityDraftChanged?.call(returnedIdentity);
        }
        _language = VolunteerLanguage.fromProfileName(
          RescueProfileRepository.instance.currentProfile.preferredLanguage,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = VolunteerRegistrationL10n(_language);

    return PopScope<VolunteerSkillsAvailabilityData>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: VolunteerRegistrationShell(
        l10n: l10n,
        activeLanguage: _language,
        onLanguageChanged: (langOption) {
          setState(() {
            _language = langOption;
          });
          final currentProfile =
              RescueProfileRepository.instance.currentProfile;
          RescueProfileRepository.instance.updateProfile(
            currentProfile.copyWith(
              preferredLanguage: langOption.profileLanguageName,
            ),
          );
        },
        onBackPressed: _handleBack,
        title: l10n.skillsAvailabilityTitle,
        subtitle: l10n.skillsStepSubtitle,
        currentStep: 2,
        showLanguageSelector: false,
        children: [
          const SizedBox(height: 16),
          _buildSkillsCard(l10n),
          const SizedBox(height: 14),
          _buildAvailabilityCard(l10n),
          const SizedBox(height: 18),
          buildVolunteerContinueButton(
            l10n: l10n,
            enabled: _canContinue,
            onTap: _handleContinue,
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SKILLS CARD
  // ==========================================================================

  Widget _buildSkillsCard(VolunteerRegistrationL10n l10n) {
    final showVehicle = _selectedSkills.contains('Driving');
    final showOther = _selectedSkills.contains('Other');

    return buildVolunteerSectionCard(
      l10n: l10n,
      title: l10n.skillsSectionTitle,
      children: [
        _buildQuestionLabel(
          l10n: l10n,
          label: l10n.whatCanYouHelpWithLabel,
          required: true,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: kVolunteerSkillKeys.map((skillKey) {
            final isSelected = _selectedSkills.contains(skillKey);
            return _buildSkillChip(
              l10n: l10n,
              skillKey: skillKey,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedSkills.remove(skillKey);
                  } else {
                    _selectedSkills.add(skillKey);
                  }
                });
              },
            );
          }).toList(),
        ),
        if (showVehicle) ...[
          const SizedBox(height: 16),
          _buildSubFieldLabel(
            l10n,
            l10n.vehicleAvailableLabel,
            required: true,
          ),
          const SizedBox(height: 6),
          _buildSoftTextField(
            l10n: l10n,
            fieldKey: const Key('volunteer_skills_vehicle_field'),
            controller: _vehicleController,
            placeholder: l10n.vehicleAvailablePlaceholder,
            error: _continueAttempted && !_hasValidVehicleDetails
                ? l10n.vehicleDetailsRequiredValidationError
                : null,
          ),
        ],
        if (showOther) ...[
          const SizedBox(height: 14),
          _buildSubFieldLabel(
            l10n,
            l10n.pleaseSpecifyOtherLabel,
            required: true,
          ),
          const SizedBox(height: 6),
          _buildSoftTextField(
            l10n: l10n,
            fieldKey: const Key('volunteer_skills_other_field'),
            controller: _otherSkillController,
            placeholder: l10n.pleaseSpecifyOtherPlaceholder,
            error: _continueAttempted && !_hasValidOtherSkillDetails
                ? l10n.otherSkillDetailsRequiredValidationError
                : null,
          ),
        ],
      ],
    );
  }

  Widget _buildSkillChip({
    required VolunteerRegistrationL10n l10n,
    required String skillKey,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final label = l10n.skillDisplayLabel(skillKey);

    return Material(
      color: isSelected ? VolunteerRegPalette.accentTeal : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: Key('volunteer_skill_chip_$skillKey'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: isSelected
                ? null
                : Border.all(color: const Color(0xFFDCE4EC), width: 1.1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : VolunteerRegPalette.navy,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // AVAILABILITY CARD
  // ==========================================================================

  Widget _buildAvailabilityCard(VolunteerRegistrationL10n l10n) {
    return buildVolunteerSectionCard(
      l10n: l10n,
      title: l10n.availabilitySectionTitle,
      children: [
        _buildQuestionLabel(
          l10n: l10n,
          label: l10n.whenFreeLabel,
          required: true,
        ),
        const SizedBox(height: 12),
        _buildTwoByTwoPillGrid(
          l10n: l10n,
          keys: kVolunteerAvailabilityKeys,
          selectedKey: _selectedAvailability,
          keyPrefix: 'volunteer_availability_pill',
          labelBuilder: l10n.availabilityDisplayLabel,
          onTap: (value) {
            setState(() {
              _selectedAvailability = value;
            });
          },
        ),
        const SizedBox(height: 18),
        _buildQuestionLabel(
          l10n: l10n,
          label: l10n.howFarTravelLabel,
          required: true,
        ),
        const SizedBox(height: 12),
        _buildTwoByTwoPillGrid(
          l10n: l10n,
          keys: kVolunteerTravelDistanceKeys,
          selectedKey: _selectedTravelDistance,
          keyPrefix: 'volunteer_travel_pill',
          labelBuilder: l10n.travelDistanceDisplayLabel,
          onTap: (value) {
            setState(() {
              _selectedTravelDistance = _selectedTravelDistance == value
                  ? null
                  : value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildTwoByTwoPillGrid({
    required VolunteerRegistrationL10n l10n,
    required List<String> keys,
    required String? selectedKey,
    required String keyPrefix,
    required String Function(String key) labelBuilder,
    required ValueChanged<String> onTap,
  }) {
    return Column(
      children: [
        for (int rowStart = 0; rowStart < keys.length; rowStart += 2) ...[
          if (rowStart > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildGridPill(
                  l10n: l10n,
                  optionKey: keys[rowStart],
                  keyPrefix: keyPrefix,
                  label: labelBuilder(keys[rowStart]),
                  isSelected: selectedKey == keys[rowStart],
                  onTap: () => onTap(keys[rowStart]),
                ),
              ),
              const SizedBox(width: 10),
              if (rowStart + 1 < keys.length)
                Expanded(
                  child: _buildGridPill(
                    l10n: l10n,
                    optionKey: keys[rowStart + 1],
                    keyPrefix: keyPrefix,
                    label: labelBuilder(keys[rowStart + 1]),
                    isSelected: selectedKey == keys[rowStart + 1],
                    onTap: () => onTap(keys[rowStart + 1]),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildGridPill({
    required VolunteerRegistrationL10n l10n,
    required String optionKey,
    required String keyPrefix,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? VolunteerRegPalette.accentTeal : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: Key('${keyPrefix}_$optionKey'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: isSelected
                ? null
                : Border.all(color: const Color(0xFFDCE4EC), width: 1.1),
          ),
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: l10n.applyStyle(
                TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : VolunteerRegPalette.navy,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // FORM HELPERS
  // ==========================================================================

  Widget _buildQuestionLabel({
    required VolunteerRegistrationL10n l10n,
    required String label,
    required bool required,
  }) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: required ? '$label ' : label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          if (required)
            const TextSpan(
              text: '*',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.requiredRed,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubFieldLabel(
    VolunteerRegistrationL10n l10n,
    String label, {
    bool required = false,
  }) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: required ? '$label ' : label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: VolunteerRegPalette.fieldLabel,
              ),
            ),
          ),
          if (required)
            const TextSpan(
              text: '*',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.requiredRed,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSoftTextField({
    required VolunteerRegistrationL10n l10n,
    required Key fieldKey,
    required TextEditingController controller,
    required String placeholder,
    String? error,
  }) {
    return TextField(
      key: fieldKey,
      controller: controller,
      maxLength: 120,
      // Rebuild so the message under the box clears once it is filled in.
      onChanged: (_) {
        if (_continueAttempted) setState(() {});
      },
      style: l10n.applyStyle(
        const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: VolunteerRegPalette.navy,
        ),
      ),
      decoration: InputDecoration(
        counterText: '',
        errorText: error,
        errorMaxLines: 2,
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VolunteerRegPalette.requiredRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: VolunteerRegPalette.requiredRed,
            width: 1.4,
          ),
        ),
        hintText: placeholder,
        hintStyle: l10n.applyStyle(
          const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            color: VolunteerRegPalette.placeholder,
          ),
        ),
        filled: true,
        fillColor: VolunteerRegPalette.disabledFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: VolunteerRegPalette.accentTeal,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}
