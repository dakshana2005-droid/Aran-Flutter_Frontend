import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../home/repositories/rescue_profile_repository.dart';
import '../data/sri_lanka_ds_divisions.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../volunteer_screens.dart' show kSriLankaDistricts;
import '../widgets/volunteer_email_otp_dialog.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_skills_availability_screen.dart';
import 'volunteer_application_submitted_screen.dart';
import 'volunteer_identity_verification_screen.dart';

/// RescueLink LK Volunteer Registration — Screen 01 & 03 (Personal Details).
///
/// Reproduces `Volunteer_01.webp` (unverified/locked state) and transitions smoothly
/// upon OTP verification into `Volunteer_03.webp` (top-right mint `✓ Verified` badge,
/// unlocked Location & Emergency Contact cards, and direct transition to VOL-04).
class VolunteerRegistrationScreen extends StatefulWidget {
  /// Authenticated user account details provided by integration layer or preview.
  /// When null, reads available fields from [RescueProfileRepository] without
  /// injecting sample user data.
  final VolunteerAccountSummary? account;

  /// Optional district -> DS divisions mapping override (defaults to local
  /// official Sri Lankan dataset [kSriLankaDsDivisionsByDistrict]).
  final Map<String, List<String>>? dsDivisionsByDistrict;

  /// Optional callback invoked when the header back button is tapped.
  final VoidCallback? onBackPressed;

  /// Optional OTP verification handler returning true only upon valid verification.
  final Future<bool> Function(
    BuildContext context,
    VolunteerAccountSummary account,
  )?
  onSendOtp;

  /// Optional backend/preview OTP verification handler used inside the
  /// Volunteer_02 Email OTP modal popup.
  final Future<VolunteerOtpVerificationResult> Function(String otp)?
  onVerifyEmailOtp;

  /// Optional backend/preview OTP resend handler used inside the
  /// Volunteer_02 Email OTP modal popup.
  final Future<bool> Function()? onResendEmailOtp;

  /// Optional initial resend countdown seconds for Volunteer_02 OTP dialog.
  final int otpResendCooldownSeconds;

  /// Optional OTP validity duration (default 5 minutes).
  final Duration otpValidityDuration;

  /// Optional clock provider for deterministic expiry testing.
  final DateTime Function()? otpNowProvider;

  /// Optional callback invoked when tapping "Edit in profile".
  final VoidCallback? onEditProfile;

  /// Optional override when tapping `Continue` on Step 1. When null, pushes
  /// `VolunteerSkillsAvailabilityScreen` (VOL-04) preserving Step 1 & Step 2 data.
  final ValueChanged<VolunteerPersonalDetailsData>? onContinue;

  /// Optional callback invoked when Step 2 (`VolunteerSkillsAvailabilityScreen`)
  /// completes `Continue` during integrated navigation.
  final void Function(
    VolunteerPersonalDetailsData personalDetails,
    VolunteerSkillsAvailabilityData skillsDetails,
  )?
  onSkillsContinue;

  /// Optional hooks passed through to Step 3 (`VolunteerIdentityVerificationScreen`)
  /// and VOL-06 (`VolunteerApplicationSubmittedScreen`).
  final VolunteerDocumentPickerCallback? onPickDocumentImage;
  final VolunteerFaceCaptureCallback? onCaptureFacePhoto;
  final VolunteerApplicationSubmitCallback? onSubmitApplication;
  final VoidCallback? onApplicationCompletedGoHome;
  final VolunteerWithdrawCallback? onWithdrawApplication;

  const VolunteerRegistrationScreen({
    super.key,
    this.account,
    this.dsDivisionsByDistrict,
    this.onBackPressed,
    this.onSendOtp,
    this.onVerifyEmailOtp,
    this.onResendEmailOtp,
    this.otpResendCooldownSeconds = 60,
    this.otpValidityDuration = const Duration(minutes: 5),
    this.otpNowProvider,
    this.onEditProfile,
    this.onContinue,
    this.onSkillsContinue,
    this.onPickDocumentImage,
    this.onCaptureFacePhoto,
    this.onSubmitApplication,
    this.onApplicationCompletedGoHome,
    this.onWithdrawApplication,
  });

  @override
  State<VolunteerRegistrationScreen> createState() =>
      _VolunteerRegistrationScreenState();
}

class _EmergencyContactDraft {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController customRelationshipController =
      TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  String? relationship;
  bool nameTouched = false;
  bool customRelationshipTouched = false;
  bool phoneTouched = false;

  void addListener(VoidCallback listener) {
    nameController.addListener(listener);
    customRelationshipController.addListener(listener);
    phoneController.addListener(listener);
  }

  void dispose() {
    nameController.dispose();
    customRelationshipController.dispose();
    phoneController.dispose();
  }
}

class _VolunteerRegistrationScreenState
    extends State<VolunteerRegistrationScreen> {
  static const Color _cardDarkEnd = Color(0xFF073E44);
  static const Color _avatarMint = Color(0xFFD8ECE9);
  static const Color _avatarInk = Color(0xFF09474C);

  late VolunteerAccountSummary _account;
  late VolunteerLanguage _language;

  String? _selectedDistrict;
  String? _selectedDsDivision;
  final TextEditingController _addressController = TextEditingController();
  bool _addressTouched = false;

  final List<_EmergencyContactDraft> _emergencyContacts = [];
  VolunteerSkillsAvailabilityData? _savedSkillsData;
  VolunteerIdentityVerificationData? _savedIdentityData;

  @override
  void initState() {
    super.initState();
    _account = _resolveInitialAccount();
    _language = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    _addressController.addListener(_onFormFieldChanged);

    final primary = _EmergencyContactDraft();
    primary.addListener(_onFormFieldChanged);
    _emergencyContacts.add(primary);
  }

  @override
  void didUpdateWidget(covariant VolunteerRegistrationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.account != widget.account) {
      _account = _resolveInitialAccount();
    }
  }

  @override
  void dispose() {
    _addressController.removeListener(_onFormFieldChanged);
    _addressController.dispose();
    for (final contact in _emergencyContacts) {
      contact.dispose();
    }
    super.dispose();
  }

  VolunteerAccountSummary _resolveInitialAccount() {
    if (widget.account != null) {
      return widget.account!;
    }
    final profile = RescueProfileRepository.instance.currentProfile;
    return VolunteerAccountSummary(
      fullName: profile.hasName ? profile.name.trim() : 'Account Holder',
      phoneNumber: profile.hasContactNumber
          ? profile.contactNumber.trim()
          : 'Not added',
      email: '',
      isEmailVerified: false,
    );
  }

  void _onFormFieldChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _isFormUnlocked => _account.isEmailVerified;

  Map<String, List<String>> get _divisionDataset =>
      widget.dsDivisionsByDistrict ?? kSriLankaDsDivisionsByDistrict;

  List<String> get _availableDsDivisions {
    final district = _selectedDistrict;
    if (district == null) return const [];
    return _divisionDataset[district] ?? const [];
  }

  bool _isValidAddress(String raw) => raw.trim().length >= 3;

  bool _isValidContactName(String raw) => raw.trim().length >= 2;

  bool _isValidContact(_EmergencyContactDraft contact) {
    if (!_isValidContactName(contact.nameController.text)) return false;
    if (contact.relationship == null || contact.relationship!.isEmpty) {
      return false;
    }
    if (contact.relationship == 'Other' &&
        contact.customRelationshipController.text.trim().isEmpty) {
      return false;
    }
    if (!VolunteerPersonalDetailsData.isValidSriLankanNationalDigits(
      contact.phoneController.text,
    )) {
      return false;
    }
    return true;
  }

  bool get _canContinue {
    if (!_isFormUnlocked) return false;
    if (_selectedDistrict == null || _selectedDistrict!.isEmpty) return false;
    if (_selectedDsDivision == null || _selectedDsDivision!.isEmpty) {
      return false;
    }
    if (!_isValidAddress(_addressController.text)) return false;
    if (_emergencyContacts.isEmpty) return false;

    for (final contact in _emergencyContacts) {
      if (!_isValidContact(contact)) return false;
    }
    return true;
  }

  VolunteerPersonalDetailsData _buildPayload() {
    return VolunteerPersonalDetailsData(
      account: _account,
      district: _selectedDistrict!,
      dsDivision: _selectedDsDivision!,
      currentAddress: _addressController.text.trim(),
      emergencyContacts: _emergencyContacts
          .map(
            (contact) => VolunteerEmergencyContactData(
              name: contact.nameController.text.trim(),
              relationship: contact.relationship!,
              customRelationship: contact.relationship == 'Other'
                  ? contact.customRelationshipController.text.trim()
                  : null,
              phoneNumber: VolunteerPersonalDetailsData.normalizeSriLankanPhone(
                contact.phoneController.text,
              ),
            ),
          )
          .toList(growable: false),
      languageCode: _language.code,
    );
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
    }
  }

  Future<void> _handleSendOtp(VolunteerRegistrationL10n l10n) async {
    if (_account.isEmailVerified) return;

    if (widget.onSendOtp != null) {
      final verified = await widget.onSendOtp!(context, _account);
      if (mounted && verified) {
        setState(() {
          _account = _account.copyWith(isEmailVerified: true);
        });
      }
      return;
    }

    if (widget.onVerifyEmailOtp != null) {
      final verified = await showVolunteerEmailOtpDialog(
        context: context,
        l10n: l10n,
        maskedEmail: _account.maskedEmail,
        onVerifyOtp: widget.onVerifyEmailOtp!,
        onResendOtp: widget.onResendEmailOtp ?? () async => true,
        resendCooldownSeconds: widget.otpResendCooldownSeconds,
        otpValidityDuration: widget.otpValidityDuration,
        nowProvider: widget.otpNowProvider,
      );
      if (mounted && verified) {
        setState(() {
          _account = _account.copyWith(isEmailVerified: true);
        });
      }
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            l10n.otpPendingBackendMessage,
            style: l10n.applyStyle(const TextStyle()),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: VolunteerRegPalette.navy,
        ),
      );
  }

  void _handleEditProfile(VolunteerRegistrationL10n l10n) {
    if (widget.onEditProfile != null) {
      widget.onEditProfile!();
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            l10n.editProfileInfoMessage,
            style: l10n.applyStyle(const TextStyle()),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: VolunteerRegPalette.navy,
        ),
      );
  }

  Future<void> _pickOption({
    required VolunteerRegistrationL10n l10n,
    required String title,
    required List<String> options,
    required String? selectedValue,
    required ValueChanged<String> onSelected,
    String Function(String option)? displayMapper,
  }) async {
    if (options.isEmpty) return;

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                  child: Text(
                    title,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, color: VolunteerRegPalette.cardBorder),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final item = options[index];
                      final isSelected = item == selectedValue;
                      final displayLabel = displayMapper != null
                          ? displayMapper(item)
                          : item;
                      return ListTile(
                        title: Text(
                          displayLabel,
                          style: l10n.applyStyle(
                            TextStyle(
                              fontSize: 14.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? VolunteerRegPalette.accentTeal
                                  : VolunteerRegPalette.navy,
                            ),
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: VolunteerRegPalette.accentTeal,
                              )
                            : null,
                        onTap: () => Navigator.of(sheetContext).pop(item),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result != null && mounted) {
      onSelected(result);
    }
  }

  void _addEmergencyContact() {
    if (!_isFormUnlocked) return;
    final draft = _EmergencyContactDraft();
    draft.addListener(_onFormFieldChanged);
    setState(() {
      _emergencyContacts.add(draft);
    });
  }

  void _removeEmergencyContact(int index) {
    if (index <= 0 || index >= _emergencyContacts.length) return;
    final removed = _emergencyContacts.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _handleContinue() async {
    if (!_canContinue) return;
    final personalData = _buildPayload();

    if (widget.onContinue != null) {
      widget.onContinue!(personalData);
      return;
    }

    final returnedSkills = await Navigator.of(context)
        .push<VolunteerSkillsAvailabilityData>(
          MaterialPageRoute<VolunteerSkillsAvailabilityData>(
            settings: const RouteSettings(
              name: '/volunteer-registration-skills',
            ),
            builder: (context) => VolunteerSkillsAvailabilityScreen(
              personalDetails: personalData,
              initialData: _savedSkillsData,
              initialIdentityData: _savedIdentityData,
              onIdentityDraftChanged: (identity) {
                _savedIdentityData = identity;
              },
              onPickDocumentImage: widget.onPickDocumentImage,
              onCaptureFacePhoto: widget.onCaptureFacePhoto,
              onSubmitApplication: widget.onSubmitApplication,
              onApplicationCompletedGoHome: widget.onApplicationCompletedGoHome,
              onWithdrawApplication: widget.onWithdrawApplication,
              onContinue: widget.onSkillsContinue != null
                  ? (skills) => widget.onSkillsContinue!(personalData, skills)
                  : null,
            ),
          ),
        );

    if (mounted) {
      setState(() {
        if (returnedSkills != null) {
          _savedSkillsData = returnedSkills;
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

    return VolunteerRegistrationShell(
      l10n: l10n,
      activeLanguage: _language,
      onLanguageChanged: (langOption) {
        setState(() {
          _language = langOption;
        });
        final currentProfile = RescueProfileRepository.instance.currentProfile;
        RescueProfileRepository.instance.updateProfile(
          currentProfile.copyWith(
            preferredLanguage: langOption.profileLanguageName,
          ),
        );
      },
      onBackPressed: _handleBack,
      title: l10n.personalDetailsTitle,
      subtitle: l10n.stepSubtitle,
      currentStep: 1,
      showLanguageSelector: true,
      children: [
        const SizedBox(height: 16),
        _buildAccountCard(l10n),
        if (!_isFormUnlocked) ...[
          const SizedBox(height: 12),
          _buildVerificationNotice(l10n),
          const SizedBox(height: 14),
        ] else
          const SizedBox(height: 16),
        _buildLocationCard(l10n),
        const SizedBox(height: 14),
        _buildEmergencyContactCard(l10n),
        const SizedBox(height: 18),
        buildVolunteerContinueButton(
          l10n: l10n,
          enabled: _canContinue,
          onTap: _handleContinue,
        ),
      ],
    );
  }

  // ==========================================================================
  // DARK TEAL ACCOUNT INFORMATION CARD (VOL-01 & VOL-03 Verified Pill)
  // ==========================================================================

  Widget _buildAccountCard(VolunteerRegistrationL10n l10n) {
    final isVerified = _account.isEmailVerified;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF00566F),
            Color(0xFF007E8A),
            Color(0xFF009FA0),
          ],
          stops: [0.0, 0.5, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: _cardDarkEnd.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned(
              right: -26,
              top: -28,
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Positioned(
              right: 22,
              bottom: -44,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _avatarMint,
                        ),
                        child: Center(
                          child: Text(
                            _account.initials,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: _avatarInk,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _account.fullName == 'Account Holder'
                                  ? l10n.accountHolderFallback
                                  : _account.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _account.phoneNumber == 'Not added'
                                  ? l10n.notAddedFallback
                                  : _account.phoneNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: l10n.applyStyle(
                                TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: 0.86),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 132),
                          child: Container(
                            key: const Key('volunteer_email_verified_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: VolunteerRegPalette.verifiedPillBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: VolunteerRegPalette.verifiedPillInk,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    l10n.verifiedBadgeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            VolunteerRegPalette.verifiedPillInk,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.emailLabel,
                              style: l10n.applyStyle(
                                TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: 0.74),
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _account.email.trim().isEmpty
                                  ? l10n.notAddedFallback
                                  : _account.maskedEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isVerified) ...[
                        const SizedBox(width: 12),
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            key: const Key('volunteer_send_otp_button'),
                            onTap: () => _handleSendOtp(l10n),
                            borderRadius: BorderRadius.circular(999),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 9,
                              ),
                              child: Text(
                                l10n.sendOtpLabel,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _cardDarkEnd,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.fromYourAccountPrefix,
                        style: l10n.applyStyle(
                          TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.76),
                          ),
                        ),
                      ),
                      InkWell(
                        key: const Key('volunteer_edit_in_profile_link'),
                        onTap: () => _handleEditProfile(l10n),
                        borderRadius: BorderRadius.circular(4),
                        child: Text(
                          l10n.editInProfileLabel,
                          style: l10n.applyStyle(
                            TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.94),
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationNotice(VolunteerRegistrationL10n l10n) {
    return Row(
      children: [
        const Icon(
          Icons.lock_outline_rounded,
          size: 14,
          color: Color(0xFF6B7989),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            l10n.verifyEmailToUnlock,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // LOCATION SECTION CARD
  // ==========================================================================

  Widget _buildLocationCard(VolunteerRegistrationL10n l10n) {
    final dsPlaceholder = _selectedDistrict == null
        ? l10n.selectDistrictFirstPlaceholder
        : l10n.selectDsDivisionPlaceholder;
    final addressError =
        _isFormUnlocked &&
            _addressTouched &&
            !_isValidAddress(_addressController.text)
        ? l10n.addressRequiredError
        : null;

    return buildVolunteerSectionCard(
      l10n: l10n,
      title: l10n.locationSectionTitle,
      children: [
        _buildFieldLabel(l10n, l10n.districtLabel),
        const SizedBox(height: 6),
        _buildDropdownBox(
          l10n: l10n,
          fieldKey: const Key('volunteer_district_dropdown'),
          value: _selectedDistrict != null
              ? l10n.districtDisplayName(_selectedDistrict!)
              : null,
          placeholder: l10n.selectDistrictPlaceholder,
          enabled: _isFormUnlocked,
          useFilledBorderlessStyle: true,
          onTap: () => _pickOption(
            l10n: l10n,
            title: l10n.selectDistrictModalTitle,
            options: kSriLankaDistricts,
            selectedValue: _selectedDistrict,
            displayMapper: l10n.districtDisplayName,
            onSelected: (district) {
              setState(() {
                if (_selectedDistrict != district) {
                  _selectedDistrict = district;
                  _selectedDsDivision = null;
                }
              });
            },
          ),
        ),
        const SizedBox(height: 14),
        _buildFieldLabel(l10n, l10n.dsDivisionLabel),
        const SizedBox(height: 6),
        _buildDropdownBox(
          l10n: l10n,
          fieldKey: const Key('volunteer_ds_division_dropdown'),
          value: _selectedDsDivision != null
              ? l10n.dsDivisionDisplayName(
                  _selectedDsDivision!,
                  district: _selectedDistrict,
                )
              : null,
          placeholder: dsPlaceholder,
          enabled: _isFormUnlocked && _selectedDistrict != null,
          onTap: () => _pickOption(
            l10n: l10n,
            title: l10n.selectDsDivisionModalTitle,
            options: _availableDsDivisions,
            selectedValue: _selectedDsDivision,
            displayMapper: (division) => l10n.dsDivisionDisplayName(
              division,
              district: _selectedDistrict,
            ),
            onSelected: (division) {
              setState(() {
                _selectedDsDivision = division;
              });
            },
          ),
        ),
        const SizedBox(height: 14),
        _buildFieldLabel(l10n, l10n.currentAddressLabel),
        const SizedBox(height: 6),
        _buildTextInputBox(
          l10n: l10n,
          fieldKey: const Key('volunteer_current_address_field'),
          controller: _addressController,
          placeholder: l10n.currentAddressPlaceholder,
          enabled: _isFormUnlocked,
          keyboardType: TextInputType.streetAddress,
          errorText: addressError,
          onChanged: (_) {
            if (!_addressTouched) {
              _addressTouched = true;
            }
          },
        ),
      ],
    );
  }

  // ==========================================================================
  // EMERGENCY CONTACT SECTION CARD
  // ==========================================================================

  Widget _buildEmergencyContactCard(VolunteerRegistrationL10n l10n) {
    return buildVolunteerSectionCard(
      l10n: l10n,
      title: l10n.emergencyContactSectionTitle,
      children: [
        for (int index = 0; index < _emergencyContacts.length; index++) ...[
          if (index > 0) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: VolunteerRegPalette.cardBorder),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.additionalContactHeader(index + 1),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: VolunteerRegPalette.accentTeal,
                      ),
                    ),
                  ),
                ),
                Tooltip(
                  message: l10n.removeContactTooltip,
                  child: InkWell(
                    key: Key('volunteer_remove_contact_$index'),
                    onTap: _isFormUnlocked
                        ? () => _removeEmergencyContact(index)
                        : null,
                    borderRadius: BorderRadius.circular(14),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: VolunteerRegPalette.mutedSlate,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _buildEmergencyContactFields(
            l10n: l10n,
            index: index,
            contact: _emergencyContacts[index],
          ),
        ],
        const SizedBox(height: 14),
        Semantics(
          button: true,
          enabled: _isFormUnlocked,
          label: l10n.addAnotherContact,
          child: InkWell(
            key: const Key('volunteer_add_contact_button'),
            onTap: _isFormUnlocked ? _addEmergencyContact : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 17,
                    color: _isFormUnlocked
                        ? VolunteerRegPalette.accentTeal
                        : const Color(0xFF8C99AA),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.addAnotherContact,
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _isFormUnlocked
                              ? VolunteerRegPalette.accentTeal
                              : const Color(0xFF8C99AA),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyContactFields({
    required VolunteerRegistrationL10n l10n,
    required int index,
    required _EmergencyContactDraft contact,
  }) {
    final nameError =
        _isFormUnlocked &&
            contact.nameTouched &&
            !_isValidContactName(contact.nameController.text)
        ? l10n.contactNameRequiredError
        : null;
    final customRelError =
        _isFormUnlocked &&
            contact.relationship == 'Other' &&
            contact.customRelationshipTouched &&
            contact.customRelationshipController.text.trim().isEmpty
        ? l10n.customRelationshipRequiredError
        : null;
    final phoneError =
        _isFormUnlocked &&
            contact.phoneTouched &&
            !VolunteerPersonalDetailsData.isValidSriLankanNationalDigits(
              contact.phoneController.text,
            )
        ? l10n.contactPhoneRequiredError
        : null;

    final displayedRelation = contact.relationship != null
        ? l10n.relationshipDisplayLabel(contact.relationship!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(l10n, l10n.contactNameLabel),
        const SizedBox(height: 6),
        _buildTextInputBox(
          l10n: l10n,
          fieldKey: Key('volunteer_emergency_name_field_$index'),
          controller: contact.nameController,
          placeholder: l10n.contactNamePlaceholder,
          enabled: _isFormUnlocked,
          keyboardType: TextInputType.name,
          errorText: nameError,
          onChanged: (_) {
            if (!contact.nameTouched) {
              contact.nameTouched = true;
            }
          },
        ),
        const SizedBox(height: 14),
        _buildFieldLabel(l10n, l10n.relationshipLabel),
        const SizedBox(height: 6),
        _buildDropdownBox(
          l10n: l10n,
          fieldKey: Key('volunteer_emergency_relationship_dropdown_$index'),
          value: displayedRelation,
          placeholder: l10n.selectRelationshipPlaceholder,
          enabled: _isFormUnlocked,
          onTap: () => _pickOption(
            l10n: l10n,
            title: l10n.selectRelationshipModalTitle,
            options: kVolunteerRelationshipKeys,
            selectedValue: contact.relationship,
            displayMapper: l10n.relationshipDisplayLabel,
            onSelected: (relationKey) {
              setState(() {
                contact.relationship = relationKey;
                if (relationKey != 'Other') {
                  contact.customRelationshipController.clear();
                  contact.customRelationshipTouched = false;
                }
              });
            },
          ),
        ),
        if (contact.relationship == 'Other') ...[
          const SizedBox(height: 14),
          _buildFieldLabel(l10n, l10n.specifyRelationshipLabel),
          const SizedBox(height: 6),
          _buildTextInputBox(
            l10n: l10n,
            fieldKey: Key(
              'volunteer_emergency_other_relationship_field_$index',
            ),
            controller: contact.customRelationshipController,
            placeholder: l10n.specifyRelationshipPlaceholder,
            enabled: _isFormUnlocked,
            keyboardType: TextInputType.text,
            errorText: customRelError,
            onChanged: (_) {
              if (!contact.customRelationshipTouched) {
                contact.customRelationshipTouched = true;
              }
            },
          ),
        ],
        const SizedBox(height: 14),
        _buildFieldLabel(l10n, l10n.contactNumberLabel),
        const SizedBox(height: 6),
        _buildTextInputBox(
          l10n: l10n,
          fieldKey: Key('volunteer_emergency_phone_field_$index'),
          controller: contact.phoneController,
          placeholder: l10n.contactNumberPlaceholder,
          enabled: _isFormUnlocked,
          keyboardType: TextInputType.number,
          inputFormatters: [
            _SriLankanNationalPhoneInputFormatter(),
          ],
          fixedPrefix: '+94',
          prefixKey: Key('volunteer_emergency_phone_prefix_$index'),
          errorText: phoneError,
          onChanged: (_) {
            if (!contact.phoneTouched) {
              contact.phoneTouched = true;
            }
          },
        ),
      ],
    );
  }

  // ==========================================================================
  // REUSABLE FIELD WIDGETS
  // ==========================================================================

  Widget _buildFieldLabel(VolunteerRegistrationL10n l10n, String label) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VolunteerRegPalette.fieldLabel,
              ),
            ),
          ),
          const TextSpan(
            text: '*',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: VolunteerRegPalette.requiredRed,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownBox({
    required VolunteerRegistrationL10n l10n,
    required Key fieldKey,
    required String? value,
    required String placeholder,
    required bool enabled,
    required VoidCallback onTap,
    bool useFilledBorderlessStyle = false,
  }) {
    final hasValue = value != null && value.isNotEmpty;
    final fillColor = useFilledBorderlessStyle
        ? VolunteerRegPalette.disabledFill
        : (enabled ? Colors.white : VolunteerRegPalette.disabledFill);
    final showBorder = enabled && !useFilledBorderlessStyle;
    final textColor = enabled
        ? (useFilledBorderlessStyle
              ? VolunteerRegPalette.navy
              : (hasValue
                    ? VolunteerRegPalette.navy
                    : VolunteerRegPalette.fieldLabel))
        : VolunteerRegPalette.placeholder;
    final textWeight = useFilledBorderlessStyle
        ? (enabled ? FontWeight.w600 : FontWeight.w400)
        : (hasValue ? FontWeight.w500 : FontWeight.w400);

    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: fieldKey,
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: showBorder
                ? Border.all(color: const Color(0xFFDDE5EE), width: 1)
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  hasValue ? value : placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 13.5,
                      fontWeight: textWeight,
                      color: textColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: enabled
                    ? VolunteerRegPalette.mutedSlate
                    : VolunteerRegPalette.placeholder,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextInputBox({
    required VolunteerRegistrationL10n l10n,
    required Key fieldKey,
    required TextEditingController controller,
    required String placeholder,
    required bool enabled,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? fixedPrefix,
    Key? prefixKey,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: l10n.applyStyle(
        const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: VolunteerRegPalette.navy,
        ),
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: l10n.applyStyle(
          const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            color: VolunteerRegPalette.placeholder,
          ),
        ),
        prefixIcon: fixedPrefix != null
            ? Padding(
                key: prefixKey,
                padding: const EdgeInsets.only(left: 14, right: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fixedPrefix,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: enabled
                            ? VolunteerRegPalette.navy
                            : VolunteerRegPalette.placeholder,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 1,
                      height: 20,
                      color: const Color(0xFFD0D9E2),
                    ),
                  ],
                ),
              )
            : null,
        prefixIconConstraints:
            fixedPrefix != null ? const BoxConstraints(minWidth: 0, minHeight: 0) : null,
        errorText: errorText,
        errorStyle: l10n.applyStyle(
          const TextStyle(
            fontSize: 11.5,
            color: VolunteerRegPalette.requiredRed,
          ),
        ),
        filled: true,
        fillColor: VolunteerRegPalette.disabledFill,
        contentPadding: EdgeInsets.fromLTRB(
          fixedPrefix != null ? 0 : 14,
          13,
          14,
          13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        disabledBorder: OutlineInputBorder(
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: VolunteerRegPalette.requiredRed,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: VolunteerRegPalette.requiredRed,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

/// Enforces a 9-digit national Sri Lankan mobile number behind the fixed `+94`
/// prefix: allows digits only when typing normally, prevents duplicate `+94`/trunk
/// codes, and normalizes pasted local (`07XXXXXXXX`) or international
/// (`+947XXXXXXXX`, `00947XXXXXXXX`, `947XXXXXXXX`) formats.
class _SriLankanNationalPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldSelectedLen = oldValue.selection.isValid
        ? (oldValue.selection.end - oldValue.selection.start).abs()
        : 0;
    final insertedLen =
        newValue.text.length - (oldValue.text.length - oldSelectedLen);

    // Normal single-character typing vs deletion vs multi-character paste.
    if (insertedLen <= 0) {
      final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
      final clamped = digits.length > 9 ? digits.substring(0, 9) : digits;
      final offset = newValue.selection.extentOffset.clamp(0, clamped.length);
      return TextEditingValue(
        text: clamped,
        selection: TextSelection.collapsed(offset: offset),
      );
    }

    if (insertedLen == 1) {
      // Reject any non-digit character typed during normal typing.
      if (RegExp(r'[^0-9]').hasMatch(newValue.text)) {
        return oldValue;
      }
      var digits = newValue.text;
      while (digits.startsWith('0')) {
        digits = digits.substring(1);
      }
      if (digits.length > 9) {
        return oldValue;
      }
      final offset = newValue.selection.extentOffset.clamp(0, digits.length);
      return TextEditingValue(
        text: digits,
        selection: TextSelection.collapsed(offset: offset),
      );
    }

    // Paste or programmatic bulk entry: normalize country code & leading zero.
    final normalized = VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits(
      newValue.text,
    );
    return TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
  }
}
