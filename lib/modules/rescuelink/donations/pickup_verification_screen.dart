import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'donor_l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr/qr.dart';

import '../../../../app/routes/app_router.dart';
import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import 'donation_needs_screen.dart';
import 'pdf_downloader.dart';
import 'pickup_request_status_screen.dart';

/// Screen 2: Pickup Verification (Volunteer Confirmed, QR & 6-digit OTP).
class PickupVerificationScreen extends StatefulWidget {
  const PickupVerificationScreen({
    super.key,
    required this.pledge,
    this.onPickPhoto,
  });

  final DonationPledge pledge;
  final Future<Uint8List?> Function({required bool fromCamera})? onPickPhoto;

  @override
  State<PickupVerificationScreen> createState() =>
      _PickupVerificationScreenState();
}

class _PickupVerificationScreenState extends State<PickupVerificationScreen> {
  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _secondary = Color(0xFF4A5568);
  static const _mintPill = Color(0xFFD5F5EE);

  late final PickupWorkflowState _workflow;
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  late final List<FocusNode> _otpFocusNodes;
  bool _photoConsent = false;
  Uint8List? _collectionPhotoBytes;
  bool _isPickingPhoto = false;
  String? _cameraErrorMessage;
  String? _otpErrorText;
  String? _otpSuccessText;
  bool _showDemoOtp = false;

  @override
  void initState() {
    super.initState();
    _workflow = PickupWorkflowStore.instance.stateFor(widget.pledge);
    if (_workflow.collectionPhotoConsent &&
        _workflow.collectionPhotoBytes != null) {
      _photoConsent = true;
      _collectionPhotoBytes = _workflow.collectionPhotoBytes;
    }
    _otpFocusNodes = List.generate(
      6,
      (index) => FocusNode(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace &&
              _otpControllers[index].text.isEmpty &&
              index > 0) {
            _otpControllers[index - 1].clear();
            _otpFocusNodes[index - 1].requestFocus();
            setState(() {
              _otpErrorText = null;
            });
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _otpControllers) {
      controller.dispose();
    }
    for (final node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _enteredOtp => _otpControllers.map((c) => c.text).join();

  void _handleOtpChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      final start = digits.length >= 6 ? 0 : index;
      for (
        int offset = 0;
        offset < digits.length && start + offset < 6;
        offset++
      ) {
        final target = start + offset;
        _otpControllers[target].text = digits[offset];
        _otpControllers[target].selection = const TextSelection.collapsed(
          offset: 1,
        );
      }
      final nextEmpty = _otpControllers.indexWhere((c) => c.text.isEmpty);
      if (nextEmpty != -1) {
        _otpFocusNodes[nextEmpty].requestFocus();
      } else {
        _otpFocusNodes[5].unfocus();
      }
    } else if (digits.length == 1) {
      if (_otpControllers[index].text != digits) {
        _otpControllers[index].text = digits;
        _otpControllers[index].selection = const TextSelection.collapsed(
          offset: 1,
        );
      }
      if (index < 5) {
        _otpFocusNodes[index + 1].requestFocus();
      } else {
        _otpFocusNodes[index].unfocus();
      }
    } else {
      if (_otpControllers[index].text.isNotEmpty) {
        _otpControllers[index].clear();
      }
    }
    setState(() {
      _otpErrorText = null;
    });
  }

  Future<void> _verifyInlineOtp() async {
    final entered = _enteredOtp;
    if (entered.length != 6) return;

    final deliveryId = widget.pledge.deliveryId?.trim();
    if (deliveryId == null || deliveryId.isEmpty) {
      setState(() {
        _otpErrorText = 'No server delivery exists for this pledge. Verification is unavailable.';
        _otpSuccessText = null;
      });
      return;
    }

    final items = <Map<String, dynamic>>[];
    for (final item in widget.pledge.items) {
      final deliveryItemId = widget.pledge.deliveryItemIds[item.title]?.trim();
      if (deliveryItemId == null || deliveryItemId.isEmpty) {
        setState(() {
          _otpErrorText = 'Pickup item binding is unavailable. Verification cannot proceed.';
          _otpSuccessText = null;
        });
        return;
      }
      items.add({
        'deliveryItemId': deliveryItemId,
        'pickedUpQuantity': item.quantity,
      });
    }
    if (items.isEmpty) {
      setState(() {
        _otpErrorText = 'No pickup items are bound to this delivery.';
        _otpSuccessText = null;
      });
      return;
    }

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final result = await container
          .read(pickupCredentialApiRepositoryProvider)
          .verify(
            deliveryId: deliveryId,
            credentialType: 'otp',
            credential: entered,
            confirmationOperationReference:
                'PICKUP-${DateTime.now().toUtc().microsecondsSinceEpoch}',
            items: items,
          );
      if (!mounted) return;
      final status = result['status'];
      if (status == 3 || status?.toString() == 'PickedUp') {
        setState(() {
          _workflow.markCollected();
          _otpErrorText = null;
          _otpSuccessText = 'Verification Successful';
        });
      } else {
        setState(() {
          _otpErrorText = 'Pickup verification was not accepted.';
          _otpSuccessText = null;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _otpErrorText =
            'Pickup verification failed. No collection was confirmed.';
        _otpSuccessText = null;
      });
    }
  }

  String _expiryText() {
    final expiresAt = _workflow.otpExpiresAt;
    if (expiresAt == null) return 'Single-use code';
    final diff = expiresAt.difference(DateTime.now());
    if (diff.isNegative) return 'Expired';
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    if (hours > 0) return 'Expires in ${hours}h ${mins}m';
    return 'Expires in ${mins}m';
  }

  void _showCallVolunteerDialog() {
    final volunteer = _workflow.volunteer;
    showDialog<void>(
      context: context,
      builder: (ctx) => DonorModuleTheme(
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const DText(
            'Authorized Volunteer Contact',
            style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
          ),
          content: DText(
            'Assigned volunteer: ${volunteer.name}\n'
            'Masked contact: ${volunteer.maskedPhone}\n\n'
            'Pickup coordination is free. Direct dialing is disabled in offline demo mode to protect contact privacy.',
            style: const TextStyle(color: _secondary, fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const DText('Close', style: TextStyle(color: _teal)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pledge = widget.pledge;
    final volunteer = _workflow.volunteer;
    final isCollected = _workflow.stage == PickupStage.collected;
    final cleanAddress = (pledge.pickupAddress ?? '').trim().isNotEmpty
        ? pledge.pickupAddress!.trim()
        : 'Main Street, ${pledge.area}';
    final otp = _workflow.otpCode ?? '------';
    final qrData = _workflow.qrPayload ?? '';

    return DonorModuleTheme(
      child: Scaffold(
        backgroundColor: const Color(0xFFD6F0FC),
        body: RescueLinkSecondaryBackground(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    110 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RescueLinkSecondaryHeader(
                        title: 'Pickup Verification',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      DText(
                        isCollected
                            ? 'Items collected and handover verified. Delivery status is tracked separately.'
                            : 'Your volunteer has accepted the request. Use the QR code and OTP during collection.',
                        style: const TextStyle(color: _secondary, fontSize: 13),
                      ),
                      const SizedBox(height: 14),

                      // Assigned Volunteer Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DText(
                              'Assigned Volunteer',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    width: 82,
                                    height: 82,
                                    color: _mintPill,
                                    child: Image.asset(
                                      volunteer.photoAsset,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.person_rounded,
                                        color: _teal,
                                        size: 38,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DText(
                                        volunteer.name
                                            .replaceAll(
                                              RegExp(
                                                r'\s*\(Demo\)\s*',
                                                caseSensitive: false,
                                              ),
                                              '',
                                            )
                                            .trim(),
                                        style: const TextStyle(
                                          color: _navy,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _mintPill,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const DText(
                                              'Rescue Volunteer',
                                              style: TextStyle(
                                                color: _teal,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          if (volunteer.isDemoAssignment)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const DText(
                                                'Offline Demo',
                                                style: TextStyle(
                                                  color: Color(0xFFD97706),
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 7),
                                      _metaRow(
                                        Icons.location_on_outlined,
                                        'District: ${volunteer.district}',
                                      ),
                                      _metaRow(
                                        Icons.phone_outlined,
                                        'Phone: ${volunteer.maskedPhone}',
                                      ),
                                      _metaRow(
                                        Icons.local_shipping_outlined,
                                        'Vehicle: ${volunteer.vehicleLabel.replaceAll(RegExp(r'\s*\(Demo\)\s*', caseSensitive: false), '').trim()}',
                                      ),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 14,
                                            color: _teal,
                                          ),
                                          const SizedBox(width: 6),
                                          const DText(
                                            'Status: ',
                                            style: TextStyle(
                                              color: _secondary,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          Flexible(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: _mintPill,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: DText(
                                                isCollected
                                                    ? 'Collected'
                                                    : 'Accepted',
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: _teal,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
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
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _showCallVolunteerDialog,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: _teal,
                                  minimumSize: const Size.fromHeight(46),
                                  side: const BorderSide(
                                    color: _teal,
                                    width: 1.4,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.phone_outlined,
                                      size: 18,
                                      color: _teal,
                                    ),
                                    SizedBox(width: 8),
                                    DText(
                                      'Call Volunteer',
                                      style: TextStyle(
                                        color: _teal,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Pickup Summary Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DText(
                              'Pickup Summary',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (int i = 0; i < pledge.items.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 14,
                                  color: Color(0xFFE6F3F2),
                                ),
                              Row(
                                children: [
                                  Expanded(
                                    child: DText(
                                      pledge.items[i].title,
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _mintPill,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: DText(
                                      _formatQuantityUnit(
                                        pledge.items[i].quantity,
                                        pledge.items[i].unit,
                                      ),
                                      style: const TextStyle(
                                        color: _teal,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const Divider(height: 20, color: Color(0xFFE6F3F2)),
                            _summaryPair('Pickup method:', 'Request Pick-up'),
                            _summaryPair('Pickup address:', cleanAddress),
                            _summaryPair('Reference ID:', pledge.referenceId),
                            _summaryPair(
                              'Collection status:',
                              _workflow.collectionStatusLabel,
                            ),
                            _summaryPair(
                              'Delivery status:',
                              _workflow.deliveryStatusLabel,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Pickup QR Code & Backup Verification Code Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F7F6),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_2_rounded,
                                    color: _teal,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DText(
                                        'Pickup QR Code',
                                        style: TextStyle(
                                          color: _navy,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      DText(
                                        'Show this QR code to your assigned volunteer during collection.',
                                        style: TextStyle(
                                          color: _secondary,
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: ElevatedButton.icon(
                                onPressed: () =>
                                    _openDonorQrPopup(qrData: qrData),
                                icon: const Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 18,
                                ),
                                label: const DText(
                                  'QR Code',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _teal,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const Divider(height: 28, color: Color(0xFFE2E8F0)),
                            const DText(
                              'Backup Verification Code',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _navy,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DText(
                              volunteer.isDemoAssignment
                                  ? 'Enter the 6-digit pickup OTP to verify handover.'
                                  : 'The volunteer can verify this 6-digit code manually.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _secondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (volunteer.isDemoAssignment)
                              _buildEditableOtpBoxes()
                            else
                              _buildReadOnlyOtpBoxes(otp),
                            const SizedBox(height: 8),
                            DText(
                              _workflow.otpUsed
                                  ? 'Used (Handover complete)'
                                  : _expiryText(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _secondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (volunteer.isDemoAssignment) ...[
                              if (_otpErrorText != null) ...[
                                const SizedBox(height: 8),
                                DText(
                                  _otpErrorText!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFC53030),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              if (_otpSuccessText != null ||
                                  (_workflow.stage == PickupStage.collected &&
                                      _workflow.otpUsed)) ...[
                                const SizedBox(height: 8),
                                DText(
                                  _otpSuccessText ?? 'Verification Successful',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: _teal,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 46,
                                child: ElevatedButton(
                                  onPressed:
                                      _enteredOtp.length == 6 &&
                                          !_workflow.otpUsed
                                      ? _verifyInlineOtp
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _teal,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: const Color(
                                      0xFF94A3B8,
                                    ),
                                    disabledForegroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const DText(
                                    'Verify OTP',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Center(
                                child: TextButton(
                                  onPressed: () => setState(
                                    () => _showDemoOtp = !_showDemoOtp,
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: DText(
                                    _showDemoOtp
                                        ? 'Demo OTP (Testing): $otp'
                                        : 'Show Demo OTP (Testing)',
                                    style: const TextStyle(
                                      color: _teal,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Collection Photo Card
                      _buildCollectionPhotoCard(),
                      const SizedBox(height: 14),

                      // Confirm Handover Button (disabled until authorized QR/OTP verification)
                      _buildConfirmHandoverSection(),
                      const SizedBox(height: 10),

                      // Back to My Donations link
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            instantDonorRoute(
                              (context) => MyDonationsScreen(area: pledge.area),
                            ),
                          );
                        },
                        child: const DText(
                          'Back to My Donations',
                          style: TextStyle(
                            color: _teal,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: RescueLinkDonorBottomNav(
          activeTab: RescueLinkDonorTab.donations,
          area: pledge.area,
        ),
      ),
    );
  }

  Future<void> _handlePickPhoto({required bool fromCamera}) async {
    if (_isPickingPhoto) return;
    if (!_photoConsent) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: DText(
              'Please confirm donor consent to capture donation items first.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    setState(() {
      _isPickingPhoto = true;
      _cameraErrorMessage = null;
    });
    try {
      Uint8List? bytes;
      if (widget.onPickPhoto != null) {
        bytes = await widget.onPickPhoto!(fromCamera: true);
      } else {
        bytes = await _captureFromDeviceCamera();
      }

      if (!mounted) return;
      if (bytes != null) {
        setState(() {
          _collectionPhotoBytes = bytes;
          _cameraErrorMessage = null;
          _workflow.collectionPhotoConsent = true;
          _workflow.collectionPhotoEvidence = 'photo_${bytes!.length}_bytes';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cameraErrorMessage =
            'Camera access is unavailable or permission was denied.';
      });
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  Future<Uint8List?> _captureFromDeviceCamera() async {
    List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } catch (_) {
      cameras = const [];
    }
    if (!mounted) return null;
    if (cameras.isEmpty) {
      setState(() {
        _cameraErrorMessage =
            'No camera detected or camera permission was denied.';
      });
      return null;
    }

    final backIndex = cameras.indexWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
    );
    final initialIndex = backIndex >= 0 ? backIndex : 0;

    return showDialog<Uint8List?>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DonorModuleTheme(
        child: _CollectionCameraDialog(
          cameras: cameras,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  void _removeCollectionPhoto() {
    setState(() {
      _collectionPhotoBytes = null;
      _cameraErrorMessage = null;
      _workflow.collectionPhotoEvidence = null;
    });
  }

  Widget _buildCollectionPhotoCard() {
    final hasPhoto = _collectionPhotoBytes != null;
    final canPickPhoto = _photoConsent && !_isPickingPhoto;
    final buttonBorderColor = canPickPhoto ? _teal : const Color(0xFFCBD5E1);
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DText(
            'Collection Photo',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const DText(
            'Add a photo of the donation items during handover.',
            style: TextStyle(color: _secondary, fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              setState(() {
                _photoConsent = !_photoConsent;
                _workflow.collectionPhotoConsent = _photoConsent;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _photoConsent,
                      activeColor: _teal,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (val) {
                        setState(() {
                          _photoConsent = val ?? false;
                          _workflow.collectionPhotoConsent = _photoConsent;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: DText(
                      'Donor consents to capturing donation items (avoid personal faces).',
                      style: TextStyle(color: _secondary, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFFE8F7F6),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: canPickPhoto
                  ? () => _handlePickPhoto(fromCamera: true)
                  : null,
              child: Container(
                width: double.infinity,
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCDE7E6)),
                ),
                child: hasPhoto
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _collectionPhotoBytes!,
                          width: double.infinity,
                          height: 160,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_outlined,
                            color: _teal,
                            size: 32,
                          ),
                          SizedBox(height: 8),
                          DText(
                            'Add Collection Photo',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          DText(
                            'Capture a photo',
                            style: TextStyle(color: _secondary, fontSize: 12),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          if (_cameraErrorMessage != null) ...[
            const SizedBox(height: 8),
            DText(
              _cameraErrorMessage!,
              style: const TextStyle(
                color: Color(0xFFC53030),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!hasPhoto)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: canPickPhoto
                    ? () => _handlePickPhoto(fromCamera: true)
                    : null,
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const DText(
                  'Take Photo',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _teal,
                  disabledForegroundColor: const Color(0xFF94A3B8),
                  side: BorderSide(color: buttonBorderColor, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: canPickPhoto
                          ? () => _handlePickPhoto(fromCamera: true)
                          : null,
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: const DText(
                        'Retake',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFEDF9F8),
                        foregroundColor: _teal,
                        disabledForegroundColor: const Color(0xFF94A3B8),
                        side: BorderSide(color: buttonBorderColor, width: 1.2),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _isPickingPhoto
                          ? null
                          : _removeCollectionPhoto,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const DText(
                        'Remove',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFF5F5),
                        foregroundColor: const Color(0xFFC53030),
                        side: const BorderSide(
                          color: Color(0xFFFCA5A5),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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

  Widget _buildConfirmHandoverSection() {
    final isVerified =
        _workflow.stage == PickupStage.collected && _workflow.otpUsed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: isVerified
                ? () {
                    _workflow.collectionPhotoConsent = _photoConsent;
                    _workflow.collectionPhotoBytes = _photoConsent
                        ? _collectionPhotoBytes
                        : null;
                    if (_photoConsent && _collectionPhotoBytes != null) {
                      _workflow.collectionPhotoEvidence =
                          'Captured (${_collectionPhotoBytes!.length} bytes)';
                    } else if (!_photoConsent) {
                      _workflow.collectionPhotoEvidence = null;
                    }
                    _workflow.collectedAt ??= DateTime.now();
                    DemonstrationDonationStore.instance.upsertPledge(
                      widget.pledge,
                    );
                    Navigator.of(context).pushAndRemoveUntil(
                      instantDonorRoute(
                        (context) => MyDonationsScreen(
                          area: widget.pledge.area,
                          initialTabIndex: 1,
                        ),
                      ),
                      (route) => route.isFirst,
                    );
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF94A3B8),
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const DText(
              'Confirm Handover',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const DText(
          'Offline demo: Confirm Handover unlocks only after authorized QR or 6-digit OTP verification.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _secondary, fontSize: 11.5),
        ),
        if (!isVerified && !_workflow.volunteer.isDemoAssignment) ...[
          const SizedBox(height: 4),
          TextButton(
            onPressed: () async {
              final verified = await Navigator.of(context).push<bool>(
                instantDonorRoute(
                  (context) => VolunteerHandoverVerificationScreen(
                    pledge: widget.pledge,
                  ),
                ),
              );
              if (mounted && verified == true) {
                setState(() {});
              }
            },
            child: const DText(
              'Volunteer Verification (Offline Demo)',
              style: TextStyle(
                color: _teal,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _metaRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 14, color: _secondary),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: DText(
              text,
              style: const TextStyle(color: _secondary, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  String _formatQuantityUnit(int quantity, String rawUnit) {
    final unit = rawUnit.trim();
    if (unit.isEmpty) return '$quantity';
    if (quantity == 1) {
      final lower = unit.toLowerCase();
      if (lower == 'boxes') return '1 ${unit.substring(0, unit.length - 2)}';
      if (lower == 'supplies') {
        return '1 ${unit.substring(0, unit.length - 3)}y';
      }
      if (lower.endsWith('s') &&
          lower != 'pcs' &&
          lower != 'lbs' &&
          unit.length > 2) {
        return '1 ${unit.substring(0, unit.length - 1)}';
      }
    }
    return '$quantity $unit';
  }

  Widget _summaryPair(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: DText(
              label,
              style: const TextStyle(color: _secondary, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: DText(
              value,
              style: const TextStyle(
                color: _navy,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableOtpBoxes() {
    final isLocked = _workflow.otpUsed;
    return Row(
      children: [
        for (int i = 0; i < 6; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _mintPill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _otpErrorText != null
                      ? const Color(0xFFC53030)
                      : const Color(0xFF99E2D8),
                ),
              ),
              child: TextField(
                key: ValueKey('otp_box_$i'),
                controller: _otpControllers[i],
                focusNode: _otpFocusNodes[i],
                enabled: !isLocked,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                textInputAction: i < 5
                    ? TextInputAction.next
                    : TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                onChanged: (value) => _handleOtpChanged(i, value),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReadOnlyOtpBoxes(String otp) {
    final digits = otp.padRight(6, '-').substring(0, 6).split('');
    return Row(
      children: [
        for (int i = 0; i < 6; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _mintPill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF99E2D8)),
              ),
              child: DText(
                digits[i],
                style: const TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _openDonorQrPopup({required String qrData}) {
    final qrBoundaryKey = GlobalKey();
    final isExpired =
        _workflow.otpExpiresAt != null &&
        DateTime.now().isAfter(_workflow.otpExpiresAt!);
    final canDownload = !_workflow.otpUsed && !isExpired && qrData.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        var isSaving = false;
        return DonorModuleTheme(
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD0D7DE),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            tooltip: donorTr('Close'),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _secondary,
                              size: 22,
                            ),
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F7F6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            color: _teal,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const DText(
                          'Your Pickup QR Code',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _navy,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const DText(
                          'Show this QR code to your assigned volunteer for pickup verification.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _secondary,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 18),
                        RepaintBoundary(
                          key: qrBoundaryKey,
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(14),
                            child: CustomPaint(
                              foregroundPainter: const _QrCornerBracketsPainter(
                                color: _teal,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 176,
                                  height: 176,
                                  child: CustomPaint(
                                    painter: _QrPainter(data: qrData),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F7F6),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: _teal,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              DText(
                                _workflow.otpUsed
                                    ? 'QR Code verified & used'
                                    : (isExpired
                                          ? 'QR Code expired'
                                          : 'QR Code is ready!'),
                                style: const TextStyle(
                                  color: _teal,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: (!canDownload || isSaving)
                                ? null
                                : () async {
                                    setSheetState(() => isSaving = true);
                                    await _downloadQrPng(
                                      qrBoundaryKey,
                                      widget.pledge.referenceId,
                                    );
                                    if (ctx.mounted) {
                                      setSheetState(() => isSaving = false);
                                    }
                                  },
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: DText(
                              isSaving ? 'Downloading...' : 'Download',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _navy,
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _teal,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const DText(
                              'Close',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _downloadQrPng(GlobalKey boundaryKey, String referenceId) async {
    try {
      final boundary =
          boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();
      final safeRef = referenceId.trim().isEmpty
          ? 'PICKUP'
          : referenceId.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final fileName = 'RescueLink_Pickup_QR_$safeRef.png';
      await savePngBytes(pngBytes, fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DText('Saved $fileName'),
            backgroundColor: _teal,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DText('Could not download QR image: $e'),
            backgroundColor: const Color(0xFFC53030),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }
}

class _QrCornerBracketsPainter extends CustomPainter {
  const _QrCornerBracketsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 20.0;
    const r = 8.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width - r, 0)
        ..quadraticBezierTo(size.width, 0, size.width, r)
        ..lineTo(size.width, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height - r)
        ..quadraticBezierTo(0, size.height, r, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width - r, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - r,
        )
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _QrCornerBracketsPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _QrCodeBox extends StatelessWidget {
  const _QrCodeBox({required this.data, required this.size});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: CustomPaint(painter: _QrPainter(data: data)),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter({required this.data});

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;
    final cellSize = size.width / moduleCount;
    final paint = Paint()..color = const Color(0xFF081344);

    for (int r = 0; r < moduleCount; r++) {
      for (int c = 0; c < moduleCount; c++) {
        if (qrImage.isDark(r, c)) {
          canvas.drawRect(
            Rect.fromLTWH(c * cellSize, r * cellSize, cellSize, cellSize),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.data != data;
}

class _CollectionCameraDialog extends StatefulWidget {
  const _CollectionCameraDialog({
    required this.cameras,
    required this.initialIndex,
  });

  final List<CameraDescription> cameras;
  final int initialIndex;

  @override
  State<_CollectionCameraDialog> createState() =>
      _CollectionCameraDialogState();
}

class _CollectionCameraDialogState extends State<_CollectionCameraDialog> {
  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _secondary = Color(0xFF4A5568);

  CameraController? _controller;
  late int _currentIndex;
  bool _isInitializing = true;
  bool _isCapturing = false;
  String? _errorMessage;

  bool get _canSwitchCamera => widget.cameras.length > 1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.cameras.length - 1);
    _initCamera(_currentIndex);
  }

  Future<void> _initCamera(int index) async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    final oldController = _controller;
    _controller = null;
    if (oldController != null) {
      await oldController.dispose();
    }

    final controller = CameraController(
      widget.cameras[index],
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _currentIndex = index;
        _isInitializing = false;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage =
            e.description ??
            'Camera permission denied or camera is unavailable.';
      });
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Unable to start camera preview.';
      });
    }
  }

  Future<void> _flipCamera() async {
    if (!_canSwitchCamera || _isInitializing || _isCapturing) return;
    final currentDirection = widget.cameras[_currentIndex].lensDirection;
    final targetDirection = currentDirection == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    final oppositeIndex = widget.cameras.indexWhere(
      (c) => c.lensDirection == targetDirection,
    );
    final nextIndex = oppositeIndex >= 0
        ? oppositeIndex
        : (_currentIndex + 1) % widget.cameras.length;
    await _initCamera(nextIndex);
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isInitializing ||
        _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      await controller.dispose();
      _controller = null;
      if (mounted) {
        Navigator.of(context).pop(bytes);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isCapturing = false;
        _errorMessage = 'Failed to capture photo. Please try again.';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready =
        controller != null &&
        controller.value.isInitialized &&
        !_isInitializing;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: DText(
                      'Collection Camera',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: donorTr('Close'),
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(Icons.close_rounded, color: _navy),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  height: 300,
                  color: const Color(0xFFE8F7F6),
                  child: _errorMessage != null
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.videocam_off_outlined,
                                color: _teal,
                                size: 36,
                              ),
                              const SizedBox(height: 10),
                              DText(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _secondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ready
                      ? FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(
                            width: controller.value.previewSize?.height ?? 300,
                            height: controller.value.previewSize?.width ?? 400,
                            child: CameraPreview(controller),
                          ),
                        )
                      : const Center(
                          child: CircularProgressIndicator(color: _teal),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  const SizedBox(width: 48),
                  GestureDetector(
                    onTap: ready && !_isCapturing ? _capturePhoto : null,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: ready && !_isCapturing
                            ? _teal
                            : const Color(0xFF94A3B8),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFCCFBF1),
                          width: 4,
                        ),
                      ),
                      child: _isCapturing
                          ? const Padding(
                              padding: EdgeInsets.all(18),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                    ),
                  ),
                  IconButton(
                    tooltip: _canSwitchCamera
                        ? 'Flip Camera'
                        : 'Only one camera available',
                    onPressed: _canSwitchCamera && !_isInitializing
                        ? _flipCamera
                        : null,
                    icon: Icon(
                      Icons.flip_camera_ios_rounded,
                      color: _canSwitchCamera ? _navy : const Color(0xFFCBD5E1),
                      size: 26,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Separate authorized volunteer verification screen (Offline Demo).
/// Validates donation reference, assigned volunteer, OTP expiry, and
/// single-use restrictions before unlocking donor handover confirmation.
class VolunteerHandoverVerificationScreen extends StatefulWidget {
  const VolunteerHandoverVerificationScreen({super.key, required this.pledge});

  final DonationPledge pledge;

  @override
  State<VolunteerHandoverVerificationScreen> createState() =>
      _VolunteerHandoverVerificationScreenState();
}

class _VolunteerHandoverVerificationScreenState
    extends State<VolunteerHandoverVerificationScreen> {
  static const _teal = Color(0xFF007C80);
  static const _secondary = Color(0xFF4A5568);
  static const _mintPill = Color(0xFFD5F5EE);

  late final PickupWorkflowState _workflow;
  final TextEditingController _otpController = TextEditingController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _workflow = PickupWorkflowStore.instance.stateFor(widget.pledge);
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verify({String? scannedQr, String? enteredOtp}) async {
    final deliveryId = widget.pledge.deliveryId?.trim();
    if (deliveryId == null || deliveryId.isEmpty) {
      setState(() {
        _errorText =
            'No server delivery exists. Pickup verification is unavailable.';
      });
      return;
    }

    final credential = scannedQr?.trim();
    final otp = enteredOtp?.trim();
    if ((credential == null || credential.isEmpty) &&
        (otp == null || otp.isEmpty)) {
      setState(
        () => _errorText = 'Enter a pickup OTP or verified QR credential.',
      );
      return;
    }

    final items = <Map<String, dynamic>>[];
    for (final item in widget.pledge.items) {
      final deliveryItemId = widget.pledge.deliveryItemIds[item.title]?.trim();
      if (deliveryItemId == null || deliveryItemId.isEmpty) {
        setState(() {
          _errorText = 'Pickup item binding is unavailable. Verification cannot proceed.';
        });
        return;
      }
      items.add({
        'deliveryItemId': deliveryItemId,
        'pickedUpQuantity': item.quantity,
      });
    }

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await container
          .read(pickupCredentialApiRepositoryProvider)
          .verify(
            deliveryId: deliveryId,
            credentialType: credential != null ? 'qr' : 'otp',
            credential: credential ?? otp!,
            confirmationOperationReference:
                'PICKUP-${DateTime.now().toUtc().microsecondsSinceEpoch}',
            items: items,
          );
      if (!mounted) return;
      _workflow.markCollected();
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Pickup verification failed. No collection was confirmed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final volunteer = _workflow.volunteer;
    final qrData = _workflow.qrPayload ?? '';

    return DonorModuleTheme(
      child: Scaffold(
        backgroundColor: const Color(0xFFD6F0FC),
        body: RescueLinkSecondaryBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RescueLinkSecondaryHeader(
                        title: 'Volunteer Verification',
                        onBack: () => Navigator.of(context).pop(false),
                      ),
                      const DText(
                        'Authorized volunteer handover verification.',
                        style: TextStyle(color: _secondary, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0C0A6D78),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _mintPill,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: DText(
                                'Reference: ${widget.pledge.referenceId} • Volunteer: ${volunteer.name}',
                                style: const TextStyle(
                                  color: _teal,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: InputDecoration(
                                labelText: donorTr('Enter 6-digit Pickup OTP'),
                                filled: true,
                                fillColor: const Color(0xFFF7FDFC),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            if (_errorText != null) ...[
                              const SizedBox(height: 8),
                              DText(
                                _errorText!,
                                style: const TextStyle(
                                  color: Color(0xFFC53030),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: qrData.isEmpty
                                        ? null
                                        : () => _verify(scannedQr: qrData),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _teal,
                                      side: const BorderSide(color: _teal),
                                      minimumSize: const Size.fromHeight(46),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const DText(
                                      'Verify QR',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _verify(
                                      enteredOtp: _otpController.text.trim(),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _teal,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      minimumSize: const Size.fromHeight(46),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const DText(
                                      'Verify OTP',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
