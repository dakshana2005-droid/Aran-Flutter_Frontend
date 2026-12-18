import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'donor_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import 'donation_backend_api_repository.dart';
import 'donation_needs_screen.dart';
import 'pickup_verification_screen.dart';

enum PickupStage { pendingConfirmation, volunteerAccepted, collected }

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
    this.deliveryId,
  });

  final String referenceId;
  PickupVolunteerProfile volunteer;
  final String? deliveryId;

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

  void acceptServerCredential({
    required String qrPayload,
    required String otp,
    required DateTime expiresAt,
  }) {
    if (stage != PickupStage.pendingConfirmation) return;
    this.qrPayload = qrPayload;
    otpCode = otp;
    otpExpiresAt = expiresAt;
    otpUsed = false;
    stage = PickupStage.volunteerAccepted;
  }

  void markCollected() {
    otpUsed = true;
    stage = PickupStage.collected;
    collectedAt = DateTime.now();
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
        deliveryId: pledge.deliveryId,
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
  const PickupRequestStatusScreen({super.key, required this.pledge});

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
    if ((widget.pledge.donationId ?? '').isNotEmpty) {
      _poll = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _checkVolunteerAccepted(),
      );
      _checkVolunteerAccepted();
    }
  }

  Timer? _poll;
  bool _checking = false;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// A real volunteer accepting the task issues the donor's pickup code automatically.
  Future<void> _checkVolunteerAccepted() async {
    if (_checking || !mounted) return;
    if (_workflow.stage != PickupStage.pendingConfirmation) return;
    _checking = true;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final task = await container
          .read(donationBackendApiRepositoryProvider)
          .donationTask(widget.pledge.donationId!);
      if (!mounted || task == null || task.isOpen) return;
      _poll?.cancel();
      var pledge = widget.pledge;
      if ((pledge.deliveryId ?? '').trim().isEmpty && task.taskId.isNotEmpty) {
        pledge = pledge.copyWithDelivery(task.taskId, task.itemIdsByName);
        DemonstrationDonationStore.instance.upsertPledge(pledge);
      }
      _workflow.volunteer = PickupVolunteerProfile(
        id: 'live-volunteer',
        name: (task.volunteerFirstName ?? '').isEmpty
            ? 'Your volunteer'
            : task.volunteerFirstName!,
        district: widget.pledge.area,
        maskedPhone: 'Protected',
        isDemoAssignment: false,
        vehicleLabel: 'Volunteer pickup',
      );
      await _simulateVolunteerAcceptance(pledge);
    } catch (_) {
      // Keep waiting; the next tick retries.
    } finally {
      _checking = false;
    }
  }

  Future<void> _simulateVolunteerAcceptance([DonationPledge? accepted]) async {
    final pledge = accepted ?? widget.pledge;
    final deliveryId = pledge.deliveryId?.trim();
    if (deliveryId == null || deliveryId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: DText(
            'Server-issued pickup credentials are unavailable until an accepted backend delivery exists.',
          ),
        ),
      );
      return;
    }

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final credential = await container
          .read(pickupCredentialApiRepositoryProvider)
          .issue(deliveryId: deliveryId);
      if (!mounted) return;
      setState(() {
        _workflow.acceptServerCredential(
          qrPayload: credential.qrPayload,
          otp: credential.otp,
          expiresAt: credential.expiresAtUtc,
        );
      });
      Navigator.of(context).pushReplacement(
        instantDonorRoute(
          (context) => PickupVerificationScreen(pledge: pledge),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: DText(
            'Pickup credentials could not be issued. No credential was fabricated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pledge = widget.pledge;
    final volunteer = _workflow.volunteer;
    final volunteerAccepted = _workflow.stage != PickupStage.pendingConfirmation;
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
                      const DText(
                        'Waiting for volunteer confirmation.',
                        style: TextStyle(color: _secondary, fontSize: 13),
                      ),
                      const SizedBox(height: 14),

                      // Requested Items Card
                      _buildCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DText(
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
                                    child: DText(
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
                                    child: DText(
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
                            const DText(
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
                                    child: DText(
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
                            const DText(
                              'Volunteer Details',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 16),
                            // No volunteer is shown until one accepts the
                            // request; the store's default is only a demo.
                            if (!volunteerAccepted)
                              _buildAwaitingVolunteer()
                            else ...[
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
                            DText(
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
                          child: const DText(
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
                        child: const DText(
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

  Widget _buildAwaitingVolunteer() {
    return Column(
      key: const Key('pickup_status_awaiting_volunteer'),
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: _mintPill,
          ),
          child: const Icon(
            Icons.hourglass_top_rounded,
            color: _teal,
            size: 34,
          ),
        ),
        const SizedBox(height: 12),
        const DText(
          'Waiting for a volunteer to accept',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _navy,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const DText(
          'Your request has been sent to volunteers. Their details will appear here after one accepts it.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _secondary, fontSize: 12.5),
        ),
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
          child: DText(
            text,
            style: const TextStyle(color: _secondary, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}
