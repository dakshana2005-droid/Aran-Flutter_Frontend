import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr/qr.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../../home/models/rescue_user_profile_model.dart';
import '../../home/repositories/rescue_profile_repository.dart';
import '../../home/screens/rescuelink_home_screen.dart'
    show RescueLinkColors, RescueLinkAssets, RescueLinkHomeScreen;
import '../../relief/models/relief_request_model.dart';
import '../../relief/widgets/relief_delivery_card.dart';
import '../models/rescue_request_model.dart';
import '../repositories/rescue_request_repository.dart';
import '../widgets/request_confirmation_sheet.dart';
import 'qr_save_helper.dart';

// ============================================================================
// RESCUELINK LK - REQUEST DETAILS SCREEN
// ============================================================================

/// Full-page secondary screen presenting prepared SOS request details,
/// dynamic QR verification code popup, 6-box backup verification code entry, and confirmation workflow.
///
/// Must NEVER display the bottom navigation bar.
class RequestDetailsScreen extends StatefulWidget {
  final RescueRequestModel? request;
  final ReliefRequestModel? reliefRequest;

  const RequestDetailsScreen({super.key, required RescueRequestModel request})
    : request = request,
      reliefRequest = null;

  const RequestDetailsScreen.relief({
    super.key,
    required ReliefRequestModel request,
  }) : request = null,
       reliefRequest = request;

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

Widget _buildReliefScaffold(
  BuildContext context,
  RescueLinkLocalizations l10n,
  ReliefRequestModel relief,
  Widget header,
) {
  return Scaffold(
    backgroundColor: RescueLinkColors.background,
    bottomNavigationBar: null,
    body: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              header,
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.requestDetailsTitle,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: RescueLinkColors.navy,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.reliefDetailsSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF334A64),
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildReliefSummary(relief, l10n),
                      ReliefDeliveryCard(reliefRequestId: relief.id),
                      const SizedBox(height: 12),
                      Text(
                        l10n.reliefWorkflowDisclaimer,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF526579),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: RescueLinkColors.darkTeal,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            l10n.continueButton,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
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
      ),
    ),
  );
}

Widget _buildReliefSummary(
  ReliefRequestModel relief,
  RescueLinkLocalizations l10n,
) {
  final firstItem = relief.items.isEmpty ? null : relief.items.first;
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E9F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReliefDetailRow(l10n.requestIdLabel, relief.id),
        const Divider(height: 20),
        _buildReliefDetailRow(
          l10n.currentStatusLabel,
          l10n.reliefStatus(relief.status),
        ),
        const Divider(height: 20),
        _buildReliefDetailRow(l10n.locationLabel, relief.locationDescription),
        const Divider(height: 20),
        _buildReliefDetailRow(
          l10n.affectedPeopleCountLabel,
          relief.affectedPersonCount.toString(),
        ),
        const Divider(height: 20),
        _buildReliefDetailRow(
          l10n.reliefUrgencyLabel,
          l10n.reliefUrgency(relief.urgency),
        ),
        if (firstItem != null) ...[
          const Divider(height: 20),
          _buildReliefDetailRow(
            l10n.reliefCategoryLabel,
            l10n.reliefCategory(firstItem.category),
          ),
          const Divider(height: 20),
          _buildReliefDetailRow(l10n.reliefItemNameLabel, firstItem.itemName),
          const Divider(height: 20),
          _buildReliefDetailRow(
            l10n.reliefQuantityLabel,
            '${firstItem.quantity} ${firstItem.unit}',
          ),
        ],
        const Divider(height: 20),
        _buildReliefDetailRow(
          l10n.submittedAtLabel,
          DateFormat('dd MMM yyyy, hh:mm a').format(relief.createdAt),
        ),
      ],
    ),
  );
}

Widget _buildReliefDetailRow(String label, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 2,
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF66758D),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 3,
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(
            color: RescueLinkColors.navy,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  static const int _codeLength = RescueRequestModel.verificationCodeLength;

  late final List<TextEditingController> _codeControllers;
  late final List<FocusNode> _codeFocusNodes;

  RescueRequestModel get request =>
      widget.request ?? (throw StateError('This is not an SOS request.'));

  /// Combined 6-digit code value for verification logic.
  String get combinedVerificationCode =>
      _codeControllers.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();

    // Boxes must be initially empty by default.
    // Do not prefill verification digits from the request model.
    _codeControllers = List.generate(
      _codeLength,
      (i) => TextEditingController(text: ''),
    );

    _codeFocusNodes = List.generate(_codeLength, (i) => FocusNode());

    for (int i = 0; i < _codeLength; i++) {
      final index = i;

      // Listen for focus changes to update active border highlight
      _codeFocusNodes[index].addListener(() {
        if (mounted) setState(() {});
      });

      // Handle keyboard backspace on empty box to retreat to previous box
      _codeFocusNodes[index].onKeyEvent = (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace) {
          if (_codeControllers[index].text.isEmpty && index > 0) {
            _codeControllers[index - 1].clear();
            _codeFocusNodes[index - 1].requestFocus();
            setState(() {});
            _syncVerificationCode();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      };
    }
  }

  @override
  void dispose() {
    for (final controller in _codeControllers) {
      controller.dispose();
    }
    for (final node in _codeFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  // ==========================================================================
  // NAVIGATION ACTIONS
  // ==========================================================================

  void _syncVerificationCode() {
    final code = combinedVerificationCode.trim();
    if (RescueRequestModel.isCompleteSixDigitCode(code)) {
      RescueRequestRepository.instance.updateRequest(
        request.copyWith(verificationCode: code),
      );
    } else {
      RescueRequestRepository.instance.updateRequest(
        request.copyWith(clearVerificationCode: true),
      );
    }
  }

  Future<void> _handleContinue(BuildContext context) async {
    _syncVerificationCode();
    // Open animated Thank You bottom sheet passing dynamic transmission status
    final result = await showRescueConfirmationSheet(
      context,
      transmissionStatus: request.transmissionStatus,
    );

    // If user tapped "OK", pop back to RescueLink Home screen
    if (result == true && context.mounted) {
      RescueLinkHomeScreen.selectTab(0);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/rescuelink-home'),
            builder: (context) => const RescueLinkHomeScreen(initialIndex: 0),
          ),
        );
      }
    }
  }

  // ==========================================================================
  // MAIN BUILD
  // ==========================================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        if (widget.reliefRequest != null) {
          return _buildReliefScaffold(
            context,
            l10n,
            widget.reliefRequest!,
            _buildHeader(context, l10n),
          );
        }

        return Scaffold(
          backgroundColor: RescueLinkColors.background,
          // Strictly NO bottom navigation bar on secondary screens
          bottomNavigationBar: null,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    // Section A: Header with back button, logo & branding
                    _buildHeader(context, l10n),

                    // Scrollable content body
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Page Heading
                            _buildPageTitle(l10n),

                            const SizedBox(height: 14),

                            // Section B: Reference Card (ID, Status badge, Timestamp)
                            _buildReferenceCard(l10n),

                            const SizedBox(height: 14),

                            // Section C: Summary Card (Category, Location, Contact, etc.)
                            _buildSummaryCard(l10n),

                            const SizedBox(height: 14),

                            // SOS requests go straight to admin. No QR/backup
                            // code here: the real delivery code appears on the
                            // relief request once a volunteer is on the way.
                            const SizedBox(height: 6),

                            // Section E: Full-width Continue Button
                            _buildContinueButton(context, l10n),
                          ],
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

  // ==========================================================================
  // SECTION A: HEADER (Secondary screen: HAS back button)
  // ==========================================================================

  Widget _buildHeader(BuildContext context, RescueLinkLocalizations l10n) {
    return Container(
      color: RescueLinkColors.background,
      width: double.infinity,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Rounded white back button
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E9F0)),
                  boxShadow: [
                    BoxShadow(
                      color: RescueLinkColors.navy.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: RescueLinkColors.darkTeal,
                  size: 22,
                ),
              ),
            ),
          ),

          // Center: RescueLink LK branding
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  RescueLinkAssets.logo,
                  width: 36,
                  height: 36,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.health_and_safety_rounded,
                      size: 32,
                      color: RescueLinkColors.darkTeal,
                    );
                  },
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'RescueLink ',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          TextSpan(
                            text: 'LK',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.brightTeal,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Right spacer to keep branding visually centered
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // ==========================================================================
  // PAGE TITLE
  // ==========================================================================

  Widget _buildPageTitle(RescueLinkLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.requestDetailsTitle,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: RescueLinkColors.navy,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.requestDetailsSubtitle,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF334A64),
            height: 1.3,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // SECTION B: REFERENCE CARD
  // ==========================================================================

  Widget _buildReferenceCard(RescueLinkLocalizations l10n) {
    final isServerId =
        request.serverRequestId != null && request.serverRequestId!.isNotEmpty;
    final idLabel = isServerId ? l10n.requestIdLabel : l10n.referenceIdLabel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E9F0)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Reference / Request Label and ID
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      idLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF66758D),
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        request.displayRequestId,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: RescueLinkColors.navy,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Status indicator chip showing dynamic transmission status
              _buildStatusBadge(l10n),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEF2F6)),
          const SizedBox(height: 10),

          // Prepared Date/Time
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: RescueLinkColors.darkTeal,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${l10n.preparedLabel}: ${request.formattedDate}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4C5E70),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(RescueLinkLocalizations l10n) {
    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final IconData icon;
    final String label;

    if (request.isReceived) {
      bgColor = const Color(0xFFE6F7F5);
      borderColor = const Color(0xFF80CBC4);
      textColor = RescueLinkColors.darkTeal;
      icon = Icons.check_circle_rounded;
      label = l10n.statusReceived;
    } else if (request.isSending) {
      bgColor = const Color(0xFFE8F0FE);
      borderColor = const Color(0xFF90CAF9);
      textColor = const Color(0xFF1976D2);
      icon = Icons.sync_rounded;
      label = l10n.statusSending;
    } else {
      bgColor = const Color(0xFFFFF4E5);
      borderColor = const Color(0xFFFFCC80);
      textColor = const Color(0xFFB76E00);
      icon = Icons.cloud_off_rounded;
      label = l10n.statusNotSent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SECTION C: SUMMARY CARD
  // ==========================================================================

  Widget _buildSummaryCard(RescueLinkLocalizations l10n) {
    IconData categoryIcon;
    switch (request.emergencyCategory.toLowerCase()) {
      case 'disaster':
        categoryIcon = Icons.warning_rounded;
        break;
      case 'flood':
        categoryIcon = Icons.waves_rounded;
        break;
      case 'landslide':
        categoryIcon = Icons.terrain_rounded;
        break;
      case 'fire':
        categoryIcon = Icons.local_fire_department_rounded;
        break;
      case 'medical':
        categoryIcon = Icons.medical_services_rounded;
        break;
      case 'food & water':
        categoryIcon = Icons.restaurant_rounded;
        break;
      case 'other':
        categoryIcon = Icons.more_horiz_rounded;
        break;
      default:
        categoryIcon = Icons.emergency_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E9F0)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.emergencyTypeLabel,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 12),

          // Emergency Category
          _buildSummaryRow(
            icon: categoryIcon,
            label: l10n.helpTypeLabel,
            value: l10n.emergencyCategory(request.emergencyCategory),
          ),
          const SizedBox(height: 10),

          // Location
          _buildSummaryRow(
            icon: Icons.location_on_rounded,
            label: l10n.locationLabel,
            value: request.location.isNotEmpty
                ? request.location
                : l10n.notProvided,
          ),
          const SizedBox(height: 10),

          // Contact Number - full unmasked contact number
          _buildSummaryRow(
            icon: Icons.phone_rounded,
            label: l10n.contactNumberLabel,
            value: request.contactNumber.trim().isNotEmpty
                ? request.contactNumber
                : l10n.notProvided,
          ),
          const SizedBox(height: 10),

          // Description
          if (request.description.isNotEmpty) ...[
            _buildSummaryRow(
              icon: Icons.description_rounded,
              label: l10n.descriptionLabel,
              value: request.description,
            ),
            const SizedBox(height: 10),
          ],

          // Photo status
          _buildPhotoRow(l10n),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: RescueLinkColors.aquaMint.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: RescueLinkColors.darkTeal),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF66758D),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? RescueLinkColors.navy,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoRow(RescueLinkLocalizations l10n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: RescueLinkColors.aquaMint.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.image_outlined,
            size: 16,
            color: RescueLinkColors.darkTeal,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 84,
          child: Text(
            l10n.photo,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF66758D),
            ),
          ),
        ),
        Expanded(
          child: request.hasPhoto
              ? Row(
                  children: [
                    if (request.photoBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          request.photoBytes!,
                          width: 38,
                          height: 38,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      const Icon(
                        Icons.check_circle_rounded,
                        color: RescueLinkColors.darkTeal,
                        size: 20,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.attached,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: RescueLinkColors.darkTeal,
                      ),
                    ),
                  ],
                )
              : Text(
                  l10n.noPhotoAttached,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF8896A6),
                  ),
                ),
        ),
      ],
    );
  }

  // ==========================================================================
  // SECTION D: QR CODE BUTTON & 4-BOX BACKUP VERIFICATION CODE
  // ==========================================================================

  // Not shown for SOS requests any more (kept for the team's design).
  // ignore: unused_element
  Widget _buildQrCodeSection(RescueLinkLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E9F0)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Header row with Link icon and "Request QR Code"
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: RescueLinkColors.aquaMint.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.link_rounded,
                  color: RescueLinkColors.darkTeal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.requestQrCodeHeading,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: RescueLinkColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.requestQrCodeInstruction,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF66758D),
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Centred Teal QR Code Button with White QR Icon
          Center(
            child: SizedBox(
              width: 170,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: RescueLinkColors.darkTeal,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 22,
                  color: Colors.white,
                ),
                label: Text(
                  l10n.qrCodeButtonLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                onPressed: () => _showQrModalBottomSheet(context, l10n),
              ),
            ),
          ),

          const SizedBox(height: 20),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEF2F6)),
          const SizedBox(height: 16),

          // Heading: "Backup Verification Code"
          Text(
            l10n.backupVerificationCodeHeading,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.backupCodeSubtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF66758D),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // 6 Separate Editable OTP-style boxes matching the reference design
          LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              final gap = maxWidth < 290 ? 4.0 : 6.0;
              final boxWidth =
                  ((maxWidth - gap * (_codeLength - 1)) / _codeLength)
                      .floorToDouble()
                      .clamp(34.0, 48.0);
              final boxHeight = boxWidth < 40 ? 46.0 : 54.0;
              final fontSize = boxWidth < 40 ? 19.0 : 21.0;

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_codeLength, (index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _codeLength - 1 ? gap : 0,
                    ),
                    child: _buildOtpBox(
                      index,
                      width: boxWidth,
                      height: boxHeight,
                      fontSize: fontSize,
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // OTP BOX (1 DIGIT PER BOX, LIGHT TEAL BACKGROUND, TEAL BORDER, NAVY DIGIT)
  // ==========================================================================

  Widget _buildOtpBox(
    int index, {
    required double width,
    required double height,
    required double fontSize,
  }) {
    final hasFocus = _codeFocusNodes[index].hasFocus;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFD5F3EE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasFocus ? RescueLinkColors.darkTeal : const Color(0xFF80CBC4),
          width: hasFocus ? 1.8 : 1.2,
        ),
      ),
      child: Center(
        child: TextField(
          controller: _codeControllers[index],
          focusNode: _codeFocusNodes[index],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF071B4D),
          ),
          cursorColor: RescueLinkColors.darkTeal,
          decoration: const InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (value) {
            final digits = value.replaceAll(RegExp(r'\D'), '');

            if (digits.length >= _codeLength) {
              // Pasted 6-digit code: distribute across all 6 boxes
              for (int i = 0; i < _codeLength; i++) {
                _codeControllers[i].text = digits[i];
                _codeControllers[i].selection = const TextSelection.collapsed(
                  offset: 1,
                );
              }
              _codeFocusNodes[_codeLength - 1].requestFocus();
              setState(() {});
              _syncVerificationCode();
              return;
            }

            if (digits.length > 1) {
              // Typed a replacement digit over existing
              final latest = digits[digits.length - 1];
              _codeControllers[index].text = latest;
              _codeControllers[index].selection = const TextSelection.collapsed(
                offset: 1,
              );
              if (index < _codeLength - 1) {
                _codeFocusNodes[index + 1].requestFocus();
              }
              setState(() {});
              _syncVerificationCode();
              return;
            }

            if (digits.isNotEmpty) {
              // Single digit typed: advance focus to next box
              if (index < _codeLength - 1) {
                _codeFocusNodes[index + 1].requestFocus();
              }
            } else {
              // Digit cleared: retreat focus to previous box
              if (index > 0) {
                _codeFocusNodes[index - 1].requestFocus();
              }
            }
            setState(() {});
            _syncVerificationCode();
          },
        ),
      ),
    );
  }

  // ==========================================================================
  // QR CODE MODAL BOTTOM SHEET
  // ==========================================================================

  void _showQrModalBottomSheet(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
    // Generate QR using non-sensitive request reference payload
    final String qrData =
        (request.toQrPayload() != null &&
            request.toQrPayload()!.trim().isNotEmpty)
        ? request.toQrPayload()!
        : 'RESCUELINK:${request.displayRequestId}:${request.emergencyCategory}';

    QrImage? qrImage;
    try {
      final qrCode = QrCode.fromData(
        data: qrData,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      qrImage = QrImage(qrCode);
    } catch (_) {
      // Fallback
    }

    final GlobalKey qrRepaintKey = GlobalKey();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return _QrBottomSheetContent(
          request: request,
          qrImage: qrImage,
          qrRepaintKey: qrRepaintKey,
          l10n: l10n,
        );
      },
    );
  }

  // ==========================================================================
  // SECTION E: CONTINUE BUTTON
  // ==========================================================================

  Widget _buildContinueButton(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [RescueLinkColors.darkTeal, Color(0xFF00A9A4)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: RescueLinkColors.darkTeal.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _handleContinue(context),
            child: Center(
              child: Text(
                l10n.continueButton,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// QR BOTTOM SHEET CONTENT WIDGET
// ============================================================================

class _QrBottomSheetContent extends StatefulWidget {
  final RescueRequestModel request;
  final QrImage? qrImage;
  final GlobalKey qrRepaintKey;
  final RescueLinkLocalizations l10n;

  const _QrBottomSheetContent({
    required this.request,
    required this.qrImage,
    required this.qrRepaintKey,
    required this.l10n,
  });

  @override
  State<_QrBottomSheetContent> createState() => _QrBottomSheetContentState();
}

class _QrBottomSheetContentState extends State<_QrBottomSheetContent> {
  bool _isDownloading = false;
  String? _downloadMessage;
  bool _downloadSuccess = false;

  Future<void> _handleDownload() async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
      _downloadMessage = null;
    });

    try {
      final boundary =
          widget.qrRepaintKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;

      if (boundary == null) {
        throw Exception('Unable to capture QR code image boundary.');
      }

      // Render high quality PNG image
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        throw Exception('Failed to encode QR image to PNG.');
      }

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final filename = '${widget.request.displayRequestId}_qr.png';

      final saved = await saveQrImageFile(bytes: pngBytes, filename: filename);

      if (mounted) {
        setState(() {
          _isDownloading = false;
          _downloadSuccess = saved;
          _downloadMessage = saved
              ? 'QR code saved as $filename'
              : 'Failed to save QR image.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _downloadSuccess = false;
          _downloadMessage = 'Error saving QR: ${e.toString()}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD2DCE6),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),

            // Top bar: Close X button at top right
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: RescueLinkColors.navy,
                  size: 24,
                ),
                onPressed: () => Navigator.of(context).pop(),
                splashRadius: 20,
              ),
            ),

            // Top Icon: Rounded container with QR icon
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFD8F5F1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                color: RescueLinkColors.darkTeal,
                size: 30,
              ),
            ),

            const SizedBox(height: 12),

            // "Your QR Code" heading
            Text(
              l10n.yourQrCodeHeading,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: RescueLinkColors.navy,
                letterSpacing: -0.2,
              ),
            ),

            const SizedBox(height: 6),

            // Subtitle description
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l10n.yourQrCodeDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF66758D),
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ),

            const SizedBox(height: 18),

            // QR Box with corner decorations and quiet-zone padding
            Stack(
              alignment: Alignment.center,
              children: [
                // Repaint boundary for clean PNG capture with white background
                RepaintBoundary(
                  key: widget.qrRepaintKey,
                  child: Container(
                    width: 220,
                    height: 220,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: widget.qrImage != null
                        ? CustomPaint(
                            size: const Size(188, 188),
                            painter: _RescueQrCodePainter(
                              qrImage: widget.qrImage!,
                              color: RescueLinkColors.navy,
                            ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.qr_code_2_rounded,
                              size: 64,
                              color: RescueLinkColors.darkTeal,
                            ),
                          ),
                  ),
                ),

                // Corner decorative brackets in teal
                IgnorePointer(
                  child: SizedBox(
                    width: 236,
                    height: 236,
                    child: CustomPaint(
                      painter: _CornerDecorationsPainter(
                        color: RescueLinkColors.darkTeal,
                        strokeWidth: 3.0,
                        cornerLength: 26.0,
                        borderRadius: 14.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // "QR Code is ready!" indicator pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE4F8F4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: RescueLinkColors.darkTeal,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.qrCodeReadyMessage,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: RescueLinkColors.darkTeal,
                    ),
                  ),
                ],
              ),
            ),

            if (_downloadMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _downloadMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _downloadSuccess
                      ? RescueLinkColors.darkTeal
                      : const Color(0xFFD32F2F),
                ),
              ),
            ],

            const SizedBox(height: 18),

            // Download Button (Full width outlined)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: RescueLinkColors.navy,
                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isDownloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: RescueLinkColors.navy,
                        ),
                      )
                    : const Icon(
                        Icons.download_rounded,
                        color: RescueLinkColors.navy,
                        size: 20,
                      ),
                label: Text(
                  l10n.downloadButtonLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                ),
                onPressed: _isDownloading ? null : _handleDownload,
              ),
            ),

            const SizedBox(height: 10),

            // Close Button (Full width teal filled)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: RescueLinkColors.darkTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  l10n.closeButtonLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CORNER DECORATIONS PAINTER
// ============================================================================

class _CornerDecorationsPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double cornerLength;
  final double borderRadius;

  const _CornerDecorationsPainter({
    required this.color,
    required this.strokeWidth,
    required this.cornerLength,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    final r = borderRadius;
    final l = cornerLength;

    // Top-Left corner
    final tlPath = Path()
      ..moveTo(0, l)
      ..lineTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..lineTo(l, 0);
    canvas.drawPath(tlPath, paint);

    // Top-Right corner
    final trPath = Path()
      ..moveTo(w - l, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: Radius.circular(r))
      ..lineTo(w, l);
    canvas.drawPath(trPath, paint);

    // Bottom-Left corner
    final blPath = Path()
      ..moveTo(0, h - l)
      ..lineTo(0, h - r)
      ..arcToPoint(Offset(r, h), radius: Radius.circular(r), clockwise: false)
      ..lineTo(l, h);
    canvas.drawPath(blPath, paint);

    // Bottom-Right corner
    final brPath = Path()
      ..moveTo(w - l, h)
      ..lineTo(w - r, h)
      ..arcToPoint(
        Offset(w, h - r),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(w, h - l);
    canvas.drawPath(brPath, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerDecorationsPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.cornerLength != cornerLength ||
        oldDelegate.borderRadius != borderRadius;
  }
}

// ============================================================================
// RESCUE QR CODE PAINTER
// ============================================================================

/// Custom painter to cleanly render the QR matrix with RescueLink branding color.
class _RescueQrCodePainter extends CustomPainter {
  final QrImage qrImage;
  final Color color;

  const _RescueQrCodePainter({required this.qrImage, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final moduleCount = qrImage.moduleCount;
    if (moduleCount == 0) return;
    final moduleSize = size.width / moduleCount;

    for (int row = 0; row < moduleCount; row++) {
      for (int col = 0; col < moduleCount; col++) {
        if (qrImage.isDark(row, col)) {
          final rect = Rect.fromLTWH(
            col * moduleSize,
            row * moduleSize,
            moduleSize + 0.05,
            moduleSize + 0.05,
          );
          canvas.drawRect(rect, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RescueQrCodePainter oldDelegate) {
    return oldDelegate.qrImage != qrImage || oldDelegate.color != color;
  }
}
