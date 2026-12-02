import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import 'donation_needs_screen.dart';
import 'pickup_verification_screen.dart';

enum PickupStage {
  pendingConfirmation,
  volunteerAccepted,
  collected,
}

class PickupVolunteerProfile {
  const PickupVolunteerProfile({
    required this.id,
    required this.name,
    required this.district,
    required this.maskedPhone,
    required this.isDemoAssignment,
    required this.vehicleLabel,
    this.photoAsset = 'assets/images/rescuelink/rescuelink_icon_donors.png',
  });

  final String id;
  final String name;
  final String district;
  final String maskedPhone;
  final bool isDemoAssignment;
  final String vehicleLabel;
  final String photoAsset;
}

class PickupVerificationResult {
  const PickupVerificationResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}

class PickupWorkflowState {
  PickupWorkflowState({
    required this.referenceId,
    required this.volunteer,
  });

  final String referenceId;
  final PickupVolunteerProfile volunteer;

  PickupStage stage = PickupStage.pendingConfirmation;
  String? qrPayload;
  String? otpCode;
  DateTime? otpExpiresAt;
  bool otpUsed = false;
  bool collectionPhotoConsent = false;
  String? collectionPhotoEvidence;
  Uint8List? collectionPhotoBytes;
  DateTime? collectedAt;

  /// Delivery status is kept strictly separate from collection status.
  String get deliveryStatusLabel => stage == PickupStage.collected
      ? 'Not Delivered (In Transit / Pending Hub)'
      : 'Not Delivered';

  String get collectionStatusLabel => switch (stage) {
        PickupStage.pendingConfirmation => 'Pending Volunteer Confirmation',
        PickupStage.volunteerAccepted => 'Volunteer Accepted — Awaiting Pickup',
        PickupStage.collected => 'Collected (Handover Verified)',
      };

  String get activityStatusLabel => switch (stage) {
        PickupStage.pendingConfirmation => 'Pending Volunteer Confirmation',
        PickupStage.volunteerAccepted => 'Pickup Confirmed (Awaiting Handover)',
        PickupStage.collected => 'Collected (Not Delivered)',
      };

  /// Simulates volunteer acceptance in offline demo mode and generates a
  /// single-use expiring 6-digit OTP + QR payload only after acceptance.
  void acceptRequestDemo({Duration otpTtl = const Duration(hours: 4)}) {
    if (stage != PickupStage.pendingConfirmation) return;
    final rng = Random.secure();
    final code = (100000 + rng.nextInt(900000)).toString();
    otpCode = code;
    otpExpiresAt = DateTime.now().add(otpTtl);
    otpUsed = false;
    qrPayload = 'RESCUELINK:PICKUP:$referenceId:$code';
    stage = PickupStage.volunteerAccepted;
  }

  /// Validates single-use QR/OTP handover restricted to the assigned volunteer.
  PickupVerificationResult verifyHandover({
    required String actingVolunteerId,
    String? scannedQr,
    String? enteredOtp,
    bool photoConsent = false,
    String? photoEvidence,
    Uint8List? photoBytes,
  }) {
    if (stage == PickupStage.collected || otpUsed) {
      return const PickupVerificationResult(
        success: false,
        message: 'Pickup already confirmed. Duplicate verification is blocked.',
      );
    }
    if (stage != PickupStage.volunteerAccepted ||
        otpCode == null ||
        qrPayload == null) {
      return const PickupVerificationResult(
        success: false,
        message: 'Volunteer acceptance is required before verification.',
      );
    }
    if (actingVolunteerId != volunteer.id) {
      return const PickupVerificationResult(
        success: false,
        message: 'Only the assigned volunteer can verify this pickup.',
      );
    }
    if (otpExpiresAt == null || DateTime.now().isAfter(otpExpiresAt!)) {
      return const PickupVerificationResult(
        success: false,
        message: 'Verification OTP has expired. Request a new volunteer code.',
      );
    }

    final cleanQr = scannedQr?.trim() ?? '';
    final cleanOtp = (enteredOtp ?? '').replaceAll(RegExp(r'\s+'), '');
    final qrMatches = cleanQr.isNotEmpty && cleanQr == qrPayload;
    final otpMatches = cleanOtp.isNotEmpty && cleanOtp == otpCode;

    if (!qrMatches && !otpMatches) {
      return const PickupVerificationResult(
        success: false,
        message: 'Invalid QR code or 6-digit OTP. Please check and try again.',
      );
    }

    otpUsed = true;
    stage = PickupStage.collected;
    collectedAt = DateTime.now();
    collectionPhotoConsent = photoConsent;
    collectionPhotoEvidence =
        photoConsent ? (photoEvidence?.trim() ?? 'Consent recorded (demo)') : null;
    collectionPhotoBytes = photoConsent ? photoBytes : null;

    return const PickupVerificationResult(
      success: true,
      message: 'Items marked as Collected. Delivery status remains separate.',
    );
  }
}

class PickupWorkflowStore {
  PickupWorkflowStore._();
  static final PickupWorkflowStore instance = PickupWorkflowStore._();

  final Map<String, PickupWorkflowState> _states = {};

  PickupWorkflowState stateFor(DonationPledge pledge) {
    return _states.putIfAbsent(
      pledge.referenceId,
      () => PickupWorkflowState(
        referenceId: pledge.referenceId,
        volunteer: PickupVolunteerProfile(
          id: 'demo-vol-${pledge.area.toLowerCase()}',
          name: 'Charles',
          district: pledge.area,
          maskedPhone: '+94 77 ••• ••90',
          photoAsset: 'assets/images/rescuelink/charles_profile.png',
          isDemoAssignment: true,
          vehicleLabel: 'Relief pick-up van (Demo)',
        ),
      ),
    );
  }

  PickupWorkflowState? findState(String referenceId) => _states[referenceId];

  void clear() => _states.clear();
}

/// Screen 1: Pickup Request Status (Pending Volunteer Confirmation).
class PickupRequestStatusScreen extends StatefulWidget {
  const PickupRequestStatusScreen({
    super.key,
    required this.pledge,
  });

  final DonationPledge pledge;

  @override
  State<PickupRequestStatusScreen> createState() =>
      _PickupRequestStatusScreenState();
}

class _PickupRequestStatusScreenState extends State<PickupRequestStatusScreen> {
  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _secondary = Color(0xFF4A5568);
  static const _mintPill = Color(0xFFD5F5EE);

  late final PickupWorkflowState _workflow;

  @override
  void initState() {
    super.initState();
    _workflow = PickupWorkflowStore.instance.stateFor(widget.pledge);
  }

  void _simulateVolunteerAcceptance() {
    setState(() {
      _workflow.acceptRequestDemo();
    });
    Navigator.of(context).pushReplacement(
      instantDonorRoute(
        (context) => PickupVerificationScreen(pledge: widget.pledge),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pledge = widget.pledge;
    final volunteer = _workflow.volunteer;
    final cleanAddress = (pledge.pickupAddress ?? '').trim().isNotEmpty
        ? pledge.pickupAddress!.trim()
        : 'Main Street, ${pledge.area}';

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
                        title: 'Pickup Request Status',
                        onBack: () =>
                            Navigator.of(context).popUntil((r) => r.isFirst),
                      ),
                      const Text(
                        'Waiting for volunteer confirmation.',
                        style: TextStyle(color: _secondary, fontSize: 13),
                      ),
                      const SizedBox(height: 14),

                      // Requested Items Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Requested Items',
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
                                  height: 16,
                                  color: Color(0xFFE6F3F2),
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      width: 50,
                                      height: 50,
                                      color: _mintPill,
                                      child: Image.asset(
                                        pledge.items[i].asset,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Icon(
                                          pledge.items[i].fallback,
                                          color: _teal,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      pledge.items[i].title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _mintPill,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${pledge.items[i].quantity} ${pledge.items[i].unit}',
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
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Request Pick-up Address Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Request Pick-up',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FAF9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFD5F0EE),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(
                                      Icons.home_rounded,
                                      color: _teal,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      cleanAddress,
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Volunteer Details Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Volunteer Details',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: Container(
                                width: 110,
                                height: 110,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 4,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x280A6D78),
                                      blurRadius: 14,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    volunteer.photoAsset,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: _mintPill,
                                      child: Icon(
                                        Icons.person_rounded,
                                        color: _teal,
                                        size: 56,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              volunteer.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _volunteerMeta(
                                    Icons.location_on_outlined,
                                    'District: ${volunteer.district}',
                                  ),
                                  const SizedBox(height: 8),
                                  _volunteerMeta(
                                    Icons.phone_outlined,
                                    'Phone: ${volunteer.maskedPhone}',
                                  ),
                                  const SizedBox(height: 8),
                                  _volunteerMeta(
                                    Icons.calendar_today_outlined,
                                    'Availability: ${pledge.supplyReadiness.trim().isNotEmpty ? pledge.supplyReadiness.trim() : pledge.scheduledSlot}',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Disabled Waiting for Confirmation button
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: null,
                          style: ElevatedButton.styleFrom(
                            disabledBackgroundColor: const Color(0xFF94A3B8),
                            disabledForegroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Waiting for Confirmation',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Clearly labelled offline demo acceptance trigger
                      TextButton(
                        onPressed: _simulateVolunteerAcceptance,
                        child: const Text(
                          'Simulate Volunteer Acceptance',
                          style: TextStyle(
                            color: _teal,
                            fontSize: 13.5,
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

  Widget _volunteerMeta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.5),
          child: Icon(icon, size: 15, color: _secondary),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(color: _secondary, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}
