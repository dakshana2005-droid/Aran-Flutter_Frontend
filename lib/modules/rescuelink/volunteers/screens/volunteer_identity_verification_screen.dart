import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../home/repositories/rescue_profile_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_face_camera_screen.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_application_submitted_screen.dart';

/// Optional hook for picking or scanning a front/back document image.
typedef VolunteerDocumentPickerCallback = Future<VolunteerPickedImage?> Function(
  VolunteerDocumentSide side,
  ImageSource source,
);

/// Optional hook for capturing a live front-camera face photo.
typedef VolunteerFaceCaptureCallback = Future<VolunteerPickedImage?> Function();

/// Optional hook for submitting the full volunteer application.
typedef VolunteerApplicationSubmitCallback = Future<VolunteerApplicationRecord?>
    Function(
  VolunteerPersonalDetailsData personalDetails,
  VolunteerSkillsAvailabilityData skillsDetails,
  VolunteerIdentityVerificationData identityDetails,
);

/// VOL-05: Volunteer Identity Verification (Step 3 of 3).
class VolunteerIdentityVerificationScreen extends StatefulWidget {
  final VolunteerPersonalDetailsData personalDetails;
  final VolunteerSkillsAvailabilityData skillsDetails;
  final VolunteerIdentityVerificationData? initialData;
  final VolunteerLanguage? initialLanguage;
  final VolunteerDocumentPickerCallback? onPickDocumentImage;
  final VolunteerFaceCaptureCallback? onCaptureFacePhoto;
  final VolunteerApplicationSubmitCallback? onSubmitApplication;
  final ValueChanged<VolunteerIdentityVerificationData>? onDraftChanged;
  final VoidCallback? onApplicationCompletedGoHome;
  final VolunteerWithdrawCallback? onWithdrawApplication;

  const VolunteerIdentityVerificationScreen({
    super.key,
    required this.personalDetails,
    required this.skillsDetails,
    this.initialData,
    this.initialLanguage,
    this.onPickDocumentImage,
    this.onCaptureFacePhoto,
    this.onSubmitApplication,
    this.onDraftChanged,
    this.onApplicationCompletedGoHome,
    this.onWithdrawApplication,
  });

  @override
  State<VolunteerIdentityVerificationScreen> createState() =>
      _VolunteerIdentityVerificationScreenState();
}

class _VolunteerIdentityVerificationScreenState
    extends State<VolunteerIdentityVerificationScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  late VolunteerLanguage _activeLanguage;
  late VolunteerIdType _idType;
  late TextEditingController _docNumberController;
  final FocusNode _docNumberFocusNode = FocusNode();

  VolunteerPickedImage? _frontDocument;
  VolunteerPickedImage? _backDocument;
  VolunteerPickedImage? _facePhoto;
  bool _isConfirmed = false;
  bool _docNumberTouched = false;
  bool _isSubmitting = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(_activeLanguage);

  @override
  void initState() {
    super.initState();
    _activeLanguage = widget.initialLanguage ??
        VolunteerLanguage.values.firstWhere(
          (l) =>
              l.code.toUpperCase() ==
              widget.personalDetails.languageCode.toUpperCase(),
          orElse: () => VolunteerLanguage.en,
        );
    final initial = widget.initialData ?? const VolunteerIdentityVerificationData();
    _idType = initial.idType;
    _docNumberController = TextEditingController(text: initial.documentNumber);
    _frontDocument = initial.frontDocument;
    _backDocument = initial.backDocument;
    _facePhoto = initial.facePhoto;
    _isConfirmed = initial.isConfirmed;
    if (initial.documentNumber.trim().isNotEmpty) {
      _docNumberTouched = true;
    }

    _docNumberFocusNode.addListener(() {
      if (!_docNumberFocusNode.hasFocus) {
        if (_idType == VolunteerIdType.nic) {
          final normalized = normalizeSriLankanNic(_docNumberController.text);
          if (normalized != _docNumberController.text) {
            _docNumberController.value = TextEditingValue(
              text: normalized,
              selection: TextSelection.collapsed(offset: normalized.length),
            );
          }
        }
        setState(() {
          _docNumberTouched = true;
        });
        _notifyDraftChanged();
      }
    });
  }

  @override
  void dispose() {
    _docNumberController.dispose();
    _docNumberFocusNode.dispose();
    super.dispose();
  }

  VolunteerIdentityVerificationData _buildSnapshot() {
    final docText = _idType == VolunteerIdType.nic
        ? normalizeSriLankanNic(_docNumberController.text)
        : _docNumberController.text.trim();
    return VolunteerIdentityVerificationData(
      idType: _idType,
      documentNumber: docText,
      frontDocument: _frontDocument,
      backDocument: _backDocument,
      facePhoto: _facePhoto,
      isConfirmed: _isConfirmed,
    );
  }

  void _notifyDraftChanged() {
    widget.onDraftChanged?.call(_buildSnapshot());
  }

  bool get _isDocumentNumberValid =>
      isValidVolunteerDocumentNumber(_idType, _docNumberController.text);

  bool get _canSubmit =>
      !_isSubmitting &&
      _isDocumentNumberValid &&
      _frontDocument != null &&
      _backDocument != null &&
      _facePhoto != null &&
      _isConfirmed;

  List<String> _missingItemLabels(VolunteerRegistrationL10n l10n) {
    final missing = <String>[];
    if (!_isDocumentNumberValid) {
      missing.add(l10n.missingIdNumberToken(_idType));
    }
    if (_frontDocument == null) {
      missing.add(l10n.missingFrontDocumentToken(_idType));
    }
    if (_backDocument == null) {
      missing.add(l10n.missingBackDocumentToken(_idType));
    }
    if (_facePhoto == null) {
      missing.add(l10n.missingFacePhotoToken);
    }
    if (!_isConfirmed) {
      missing.add(l10n.missingConfirmationToken);
    }
    return missing;
  }

  void _handleBack() {
    if (_isSubmitting) return;
    Navigator.of(context).pop(_buildSnapshot());
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? const Color(0xFFB91C1C) : null,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _showDocumentSourcePicker(VolunteerDocumentSide side) async {
    if (_isSubmitting) return;
    final currentImage =
        side == VolunteerDocumentSide.front ? _frontDocument : _backDocument;

    final selectedSource = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final l10n = _l10n;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.chooseDocumentSourceTitle,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  key: const Key('volunteer_doc_source_camera'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.photo_camera_outlined,
                    color: VolunteerRegPalette.accentTeal,
                  ),
                  title: Text(
                    l10n.takePhotoWithCameraOption,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop('camera'),
                ),
                ListTile(
                  key: const Key('volunteer_doc_source_gallery'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: VolunteerRegPalette.accentTeal,
                  ),
                  title: Text(
                    l10n.chooseFromGalleryOption,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop('gallery'),
                ),
                if (currentImage != null)
                  ListTile(
                    key: const Key('volunteer_doc_source_remove'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: VolunteerRegPalette.requiredRed,
                    ),
                    title: Text(
                      l10n.removeImageOption,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: VolunteerRegPalette.requiredRed,
                        ),
                      ),
                    ),
                    onTap: () => Navigator.of(sheetContext).pop('remove'),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selectedSource == null) return;

    if (selectedSource == 'remove') {
      setState(() {
        if (side == VolunteerDocumentSide.front) {
          _frontDocument = null;
        } else {
          _backDocument = null;
        }
      });
      _notifyDraftChanged();
      return;
    }

    final imageSource = selectedSource == 'camera'
        ? ImageSource.camera
        : ImageSource.gallery;

    try {
      final picked = widget.onPickDocumentImage != null
          ? await widget.onPickDocumentImage!(side, imageSource)
          : await _defaultPickDocumentImage(imageSource);

      if (!mounted || picked == null) return;

      final validationError = validateVolunteerPickedImage(picked);
      if (validationError != VolunteerDocumentValidationError.none) {
        final msg = switch (validationError) {
          VolunteerDocumentValidationError.unsupportedFormat =>
            _l10n.unsupportedImageFormatError,
          VolunteerDocumentValidationError.fileTooLarge =>
            _l10n.imageTooLargeError,
          VolunteerDocumentValidationError.emptyOrMissing =>
            _l10n.imagePickerUnavailableError,
          VolunteerDocumentValidationError.none => '',
        };
        _showSnackBar(msg, isError: true);
        return;
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      setState(() {
        if (side == VolunteerDocumentSide.front) {
          _frontDocument = picked;
        } else {
          _backDocument = picked;
        }
      });
      _notifyDraftChanged();
    } on PlatformException {
      _showSnackBar(_l10n.imagePickerUnavailableError, isError: true);
    } on MissingPluginException {
      _showSnackBar(_l10n.imagePickerUnavailableError, isError: true);
    } catch (_) {
      _showSnackBar(_l10n.imagePickerUnavailableError, isError: true);
    }
  }

  Future<VolunteerPickedImage?> _defaultPickDocumentImage(
    ImageSource source,
  ) async {
    final xFile = await _imagePicker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    if (xFile == null) return null;
    final bytes = await xFile.readAsBytes();
    final fileName =
        xFile.name.isNotEmpty ? xFile.name : 'document_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return VolunteerPickedImage(
      bytes: bytes,
      fileName: fileName,
      mimeType: xFile.mimeType ?? 'image/jpeg',
    );
  }

  Future<void> _handleCaptureFacePhoto() async {
    if (_isSubmitting) return;
    try {
      final captured = widget.onCaptureFacePhoto != null
          ? await widget.onCaptureFacePhoto!()
          : await Navigator.of(context).push<VolunteerPickedImage>(
              MaterialPageRoute<VolunteerPickedImage>(
                builder: (_) => VolunteerFaceCameraScreen(l10n: _l10n),
              ),
            );

      if (!mounted || captured == null) return;

      final validationError = validateVolunteerPickedImage(captured);
      if (validationError != VolunteerDocumentValidationError.none) {
        _showSnackBar(_l10n.cameraCaptureFailedError, isError: true);
        return;
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      setState(() {
        _facePhoto = captured;
      });
      _notifyDraftChanged();
    } on PlatformException {
      _showSnackBar(_l10n.cameraPermissionDeniedError, isError: true);
    } catch (_) {
      _showSnackBar(_l10n.cameraCaptureFailedError, isError: true);
    }
  }

  void _showPrivacyNoticeDialog() {
    final l10n = _l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          l10n.privacyNoticePendingTitle,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: VolunteerRegPalette.navy,
            ),
          ),
        ),
        content: Text(
          l10n.privacyNoticePendingBody,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 14,
              color: VolunteerRegPalette.mutedSlate,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              l10n.closeDialogButton,
              style: l10n.applyStyle(
                const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: VolunteerRegPalette.accentTeal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;

    final submitCallback = widget.onSubmitApplication;
    if (submitCallback == null) {
      _showSnackBar(_l10n.submitBackendPendingMessage);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final snapshot = _buildSnapshot();
      final record = await submitCallback(
        widget.personalDetails,
        widget.skillsDetails,
        snapshot,
      );
      if (!mounted) return;

      if (record == null) {
        setState(() {
          _isSubmitting = false;
        });
        _showSnackBar(_l10n.submitFailedMessage, isError: true);
        return;
      }

      setState(() {
        _isSubmitting = false;
      });

      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          settings:
              const RouteSettings(name: '/volunteer-application-submitted'),
          builder: (_) => VolunteerApplicationSubmittedScreen(
            applicationRecord: record,
            initialLanguage: _activeLanguage,
            onLanguageChanged: (lang) {
              final currentProfile =
                  RescueProfileRepository.instance.currentProfile;
              RescueProfileRepository.instance.updateProfile(
                currentProfile.copyWith(
                  preferredLanguage: lang.profileLanguageName,
                ),
              );
            },
            onGoToHome: widget.onApplicationCompletedGoHome,
            onWithdrawApplication: widget.onWithdrawApplication,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      _showSnackBar(_l10n.submitFailedMessage, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final missingItems = _missingItemLabels(l10n);
    final showDocValidationError =
        _docNumberTouched && _docNumberController.text.isNotEmpty && !_isDocumentNumberValid;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildWaveHeader(l10n),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSecurityBanner(l10n),
                    const SizedBox(height: 18),
                    _buildSectionHeading(
                      l10n: l10n,
                      icon: Icons.badge_outlined,
                      title: l10n.identityDocumentSectionTitle,
                    ),
                    const SizedBox(height: 14),
                    _buildFieldLabel(l10n, l10n.idTypeLabel, required: true),
                    const SizedBox(height: 6),
                    _buildIdTypeDropdown(l10n),
                    const SizedBox(height: 14),
                    _buildFieldLabel(
                      l10n,
                      l10n.documentNumberLabel(_idType),
                      required: true,
                    ),
                    const SizedBox(height: 6),
                    _buildDocumentNumberField(
                      l10n,
                      showError: showDocValidationError,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      showDocValidationError
                          ? l10n.documentNumberError(_idType)
                          : l10n.documentNumberHelper(_idType),
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 11.5,
                          color: showDocValidationError
                              ? VolunteerRegPalette.requiredRed
                              : VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _DocumentUploadCard(
                            key: const Key('volunteer_doc_front_card'),
                            l10n: l10n,
                            title: l10n.frontDocumentTitle(_idType),
                            image: _frontDocument,
                            onTap: () => _showDocumentSourcePicker(
                              VolunteerDocumentSide.front,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _DocumentUploadCard(
                            key: const Key('volunteer_doc_back_card'),
                            l10n: l10n,
                            title: l10n.backDocumentTitle(_idType),
                            image: _backDocument,
                            onTap: () => _showDocumentSourcePicker(
                              VolunteerDocumentSide.back,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(
                        height: 1,
                        color: VolunteerRegPalette.cardBorder,
                      ),
                    ),
                    _buildSectionHeading(
                      l10n: l10n,
                      icon: Icons.camera_alt_outlined,
                      title: l10n.liveFacePhotoTitle,
                      requiredMark: true,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.liveFacePhotoHelper,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildLiveFacePhotoControl(l10n),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(
                        height: 1,
                        color: VolunteerRegPalette.cardBorder,
                      ),
                    ),
                    _buildConfirmationRow(l10n),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomActionBar(l10n, missingItems),
      ),
    );
  }

  Widget _buildWaveHeader(VolunteerRegistrationL10n l10n) {
    return Container(
      color: Colors.white,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipPath(
              clipper: _VolunteerHeaderWaveClipper(),
              child: const ColoredBox(color: VolunteerRegPalette.headerTeal),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VolunteerTopHeaderBar(
                  l10n: l10n,
                  activeLanguage: _activeLanguage,
                  onLanguageChanged: (lang) {
                    setState(() {
                      _activeLanguage = lang;
                    });
                    final currentProfile =
                        RescueProfileRepository.instance.currentProfile;
                    RescueProfileRepository.instance.updateProfile(
                      currentProfile.copyWith(
                        preferredLanguage: lang.profileLanguageName,
                      ),
                    );
                  },
                  onLeadingPressed: _handleBack,
                  leadingTooltip: l10n.backTooltip,
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 10),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.volunteerRegistrationHeadline,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: VolunteerRegPalette.navy,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.step3Subtitle,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 13,
                            color: VolunteerRegPalette.mutedSlate,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _ProgressBarSegment(
                              label: l10n.stepPersonal,
                              l10n: l10n,
                              isCompleted: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ProgressBarSegment(
                              label: l10n.stepSkills,
                              l10n: l10n,
                              isCompleted: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ProgressBarSegment(
                              label: l10n.stepVerify,
                              l10n: l10n,
                              isCompleted: true,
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
        ],
      ),
    );
  }

  Widget _buildSecurityBanner(VolunteerRegistrationL10n l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: VolunteerRegPalette.securityBannerBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: VolunteerRegPalette.securityBannerInk,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.idSecurityNotice,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  color: VolunteerRegPalette.securityBannerInk,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading({
    required VolunteerRegistrationL10n l10n,
    required IconData icon,
    required String title,
    bool requiredMark = false,
  }) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: VolunteerRegPalette.sectionIconBadgeBg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            icon,
            size: 17,
            color: VolunteerRegPalette.accentTeal,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: title),
                if (requiredMark)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: VolunteerRegPalette.requiredRed),
                  ),
              ],
            ),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(
    VolunteerRegistrationL10n l10n,
    String text, {
    bool required = false,
  }) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: VolunteerRegPalette.requiredRed),
            ),
        ],
      ),
      style: l10n.applyStyle(
        const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: VolunteerRegPalette.fieldLabel,
        ),
      ),
    );
  }

  Widget _buildIdTypeDropdown(VolunteerRegistrationL10n l10n) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VolunteerRegPalette.stepInactiveBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<VolunteerIdType>(
          key: const Key('volunteer_id_type_dropdown'),
          value: _idType,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: VolunteerRegPalette.navy,
          ),
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: VolunteerRegPalette.navy,
            ),
          ),
          items: VolunteerIdType.values.map((type) {
            return DropdownMenuItem<VolunteerIdType>(
              value: type,
              child: Text(
                l10n.idTypeDisplayName(type),
                overflow: TextOverflow.ellipsis,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
            );
          }).toList(),
          onChanged: _isSubmitting
              ? null
              : (selected) {
                  if (selected == null || selected == _idType) return;
                  setState(() {
                    _idType = selected;
                  });
                  _notifyDraftChanged();
                },
        ),
      ),
    );
  }

  Widget _buildDocumentNumberField(
    VolunteerRegistrationL10n l10n, {
    required bool showError,
  }) {
    return TextField(
      key: const Key('volunteer_document_number_field'),
      controller: _docNumberController,
      focusNode: _docNumberFocusNode,
      enabled: !_isSubmitting,
      textInputAction: TextInputAction.done,
      keyboardType: TextInputType.text,
      style: l10n.applyStyle(
        const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: VolunteerRegPalette.navy,
        ),
      ),
      onChanged: (_) {
        setState(() {
          _docNumberTouched = true;
        });
        _notifyDraftChanged();
      },
      decoration: InputDecoration(
        hintText: l10n.documentNumberHint(_idType),
        hintStyle: l10n.applyStyle(
          const TextStyle(
            fontSize: 14.5,
            color: VolunteerRegPalette.placeholder,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: showError
                ? VolunteerRegPalette.requiredRed
                : VolunteerRegPalette.stepInactiveBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: showError
                ? VolunteerRegPalette.requiredRed
                : VolunteerRegPalette.stepInactiveBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: showError
                ? VolunteerRegPalette.requiredRed
                : VolunteerRegPalette.accentTeal,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildLiveFacePhotoControl(VolunteerRegistrationL10n l10n) {
    final face = _facePhoto;
    if (face == null) {
      return SizedBox(
        height: 46,
        child: Material(
          color: VolunteerRegPalette.accentTeal,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: const Key('volunteer_take_face_photo_button'),
            onTap: _isSubmitting ? null : _handleCaptureFacePhoto,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.takePhotoButton,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('volunteer_face_photo_preview_card'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: VolunteerRegPalette.uploadedCardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: VolunteerRegPalette.uploadedCardBorder,
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          ClipOval(
            child: Image.memory(
              face.bytes,
              width: 42,
              height: 42,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 42,
                height: 42,
                color: VolunteerRegPalette.sectionIconBadgeBg,
                child: const Icon(
                  Icons.face_retouching_natural_rounded,
                  color: VolunteerRegPalette.uploadedCardBorder,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  l10n.facePhotoCapturedBadge,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('volunteer_retake_face_photo_button'),
                  onTap: _isSubmitting ? null : _handleCaptureFacePhoto,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: VolunteerRegPalette.accentTeal,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            l10n.retakePhotoButton,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: VolunteerRegPalette.accentTeal,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationRow(VolunteerRegistrationL10n l10n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            key: const Key('volunteer_confirmation_checkbox'),
            value: _isConfirmed,
            activeColor: VolunteerRegPalette.accentTeal,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            side: const BorderSide(
              color: VolunteerRegPalette.stepMuted,
              width: 1.5,
            ),
            onChanged: _isSubmitting
                ? null
                : (checked) {
                    setState(() {
                      _isConfirmed = checked ?? false;
                    });
                    _notifyDraftChanged();
                  },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _isSubmitting
                    ? null
                    : () {
                        setState(() {
                          _isConfirmed = !_isConfirmed;
                        });
                        _notifyDraftChanged();
                      },
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: l10n.confirmationCheckboxLabel),
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: VolunteerRegPalette.requiredRed),
                      ),
                    ],
                  ),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: VolunteerRegPalette.navy,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.byContinuingPrefix,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12,
                        color: VolunteerRegPalette.mutedSlate,
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key('volunteer_privacy_notice_link'),
                    onTap: _showPrivacyNoticeDialog,
                    child: Text(
                      '${l10n.privacyNoticeLinkText}.',
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12,
                          color: VolunteerRegPalette.accentTeal,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: VolunteerRegPalette.accentTeal,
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
    );
  }

  Widget _buildBottomActionBar(
    VolunteerRegistrationL10n l10n,
    List<String> missingItems,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: VolunteerRegPalette.cardBorder),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (missingItems.isNotEmpty) ...[
            Text(
              l10n.stillNeededSummary(missingItems),
              key: const Key('volunteer_still_needed_text'),
              textAlign: TextAlign.center,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12,
                  color: VolunteerRegPalette.stillNeededWarningInk,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                flex: 1,
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    key: const Key('volunteer_step3_back_button'),
                    onPressed: _isSubmitting ? null : _handleBack,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VolunteerRegPalette.accentTeal,
                      side: const BorderSide(
                        color: VolunteerRegPalette.accentTeal,
                        width: 1.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      l10n.backTooltip,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: VolunteerRegPalette.accentTeal,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: Material(
                    color: _canSubmit
                        ? VolunteerRegPalette.accentTeal
                        : VolunteerRegPalette.disabledButtonBg,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      key: const Key('volunteer_submit_button'),
                      onTap: _canSubmit ? _handleSubmit : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isSubmitting) ...[
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l10n.submittingButton,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            Icon(
                              Icons.send_outlined,
                              size: 17,
                              color: _canSubmit
                                  ? Colors.white
                                  : VolunteerRegPalette.disabledButtonFg,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l10n.submitButton,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: l10n.applyStyle(
                                  TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: _canSubmit
                                        ? Colors.white
                                        : VolunteerRegPalette.disabledButtonFg,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressBarSegment extends StatelessWidget {
  final String label;
  final VolunteerRegistrationL10n l10n;
  final bool isCompleted;

  const _ProgressBarSegment({
    required this.label,
    required this.l10n,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 3.5,
          decoration: BoxDecoration(
            color: isCompleted
                ? VolunteerRegPalette.accentTeal
                : VolunteerRegPalette.stepInactiveBorder,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: l10n.applyStyle(
            TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isCompleted
                  ? VolunteerRegPalette.accentTeal
                  : VolunteerRegPalette.stepMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _DocumentUploadCard extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final String title;
  final VolunteerPickedImage? image;
  final VoidCallback onTap;

  const _DocumentUploadCard({
    super.key,
    required this.l10n,
    required this.title,
    required this.image,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUploaded = image != null;

    return Material(
      color: isUploaded
          ? VolunteerRegPalette.uploadedCardBg
          : VolunteerRegPalette.pendingUploadCardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(
          painter: isUploaded
              ? null
              : _DashedRoundedRectPainter(
                  color: VolunteerRegPalette.pendingUploadDashedBorder,
                  radius: 14,
                ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: isUploaded
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: VolunteerRegPalette.uploadedCardBorder,
                      width: 1.5,
                    ),
                  )
                : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isUploaded)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 24,
                        color: VolunteerRegPalette.uploadedCardBorder,
                      ),
                      const SizedBox(width: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.memory(
                          image!.bytes,
                          width: 24,
                          height: 20,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  )
                else
                  const Icon(
                    Icons.file_upload_outlined,
                    size: 24,
                    color: VolunteerRegPalette.accentTeal,
                  ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isUploaded
                      ? l10n.uploadedTapToRetake
                      : l10n.tapToUploadOrScan,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isUploaded ? FontWeight.w600 : FontWeight.w400,
                      color: isUploaded
                          ? VolunteerRegPalette.uploadedCardBorder
                          : VolunteerRegPalette.mutedSlate,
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

class _VolunteerHeaderWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 16)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height,
        size.width * 0.52,
        size.height - 10,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height - 20,
        size.width,
        size.height - 6,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rRect);
    const dashWidth = 5.0;
    const dashSpace = 4.0;

    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final nextDistance = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, nextDistance.clamp(0, metric.length)),
          paint,
        );
        distance = nextDistance + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
