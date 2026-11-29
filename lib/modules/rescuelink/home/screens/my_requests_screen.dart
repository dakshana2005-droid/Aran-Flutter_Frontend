import 'package:flutter/material.dart';

import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../../sos/screens/request_help_screen.dart';
import 'rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;

/// Full implementation of My Requests (Request Details & Tracking) screen.
/// Matches the reference design with live repository binding and strict rules.
class MyRequestsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const MyRequestsScreen({
    super.key,
    this.onBack,
  });

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  int _selectedRequestIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<RescueRequestModel>>(
      valueListenable: RescueRequestRepository.instance.requestsNotifier,
      builder: (context, requests, _) {
        if (_selectedRequestIndex >= requests.length && requests.isNotEmpty) {
          _selectedRequestIndex = 0;
        }

        final selectedRequest = requests.isNotEmpty
            ? requests[_selectedRequestIndex]
            : null;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 12),
              _buildTitle(),
              const SizedBox(height: 16),

              if (requests.isEmpty)
                _buildEmptyState(context)
              else ...[
                if (requests.length > 1) ...[
                  _buildRequestSelector(requests),
                  const SizedBox(height: 14),
                ],
                _buildRequestInfoCard(selectedRequest!),
                const SizedBox(height: 16),
                _buildTrackingCard(selectedRequest),
              ],
            ],
          ),
        );
      },
    );
  }

  // ==========================================================================
  // HEADER
  // ==========================================================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          // Back button on the left
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (widget.onBack != null) {
                  widget.onBack!();
                } else if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E9F0)),
                  boxShadow: [
                    BoxShadow(
                      color: RescueLinkColors.navy.withValues(alpha: 0.04),
                      blurRadius: 6,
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

          // Centered RescueLink LK branding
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
                              letterSpacing: -0.4,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          TextSpan(
                            text: 'LK',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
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

          // Right spacer to balance back button
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // ==========================================================================
  // TITLE AND SUBTITLE
  // ==========================================================================

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: const [
        Text(
          'My Requests',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: RescueLinkColors.navy,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Track your submitted help request.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF334A64),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // MULTI-REQUEST SELECTOR (IF MULTIPLE REQUESTS EXIST)
  // ==========================================================================

  Widget _buildRequestSelector(List<RescueRequestModel> requests) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(requests.length, (index) {
          final req = requests[index];
          final isSelected = _selectedRequestIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(req.displayRequestId),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedRequestIndex = index;
                  });
                }
              },
              selectedColor: RescueLinkColors.darkTeal,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : RescueLinkColors.navy,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSelected
                      ? RescueLinkColors.darkTeal
                      : const Color(0xFFCBD5E1),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ==========================================================================
  // REQUEST INFORMATION CARD
  // ==========================================================================

  Widget _buildRequestInfoCard(RescueRequestModel request) {
    IconData categoryIcon;
    switch (request.emergencyCategory.toLowerCase()) {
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
        categoryIcon = Icons.medical_services_outlined;
        break;
      case 'food & water':
        categoryIcon = Icons.restaurant_rounded;
        break;
      default:
        categoryIcon = Icons.medical_services_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
        children: [
          // Row 1: Request ID
          _buildInfoRow(
            icon: Icons.assignment_outlined,
            label: 'Request ID',
            child: Text(
              request.displayRequestId,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 2: Help Type
          _buildInfoRow(
            icon: categoryIcon,
            label: 'Help Type',
            child: Text(
              request.emergencyCategory,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 3: Location
          _buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            child: Text(
              request.location.trim().isNotEmpty
                  ? request.location.trim()
                  : 'Not provided',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 4: Submitted At
          _buildInfoRow(
            icon: Icons.calendar_month_outlined,
            label: 'Submitted At',
            child: Text(
              request.formattedDate,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 5: Current Status
          _buildInfoRow(
            icon: Icons.layers_outlined,
            label: 'Current Status',
            isLast: true,
            child: _buildStatusBadge(request),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required Widget child,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: RescueLinkColors.darkTeal),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            fit: FlexFit.tight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF66758D),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 1.2,
            height: 22,
            color: const Color(0xFFE2E9F0),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(RescueRequestModel request) {
    final bool isReceived = request.isReceived;
    final String statusText;
    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final IconData icon;

    if (isReceived) {
      statusText = 'Request Submitted';
      bgColor = const Color(0xFFD5F3EE);
      borderColor = const Color(0xFF80CBC4);
      textColor = const Color(0xFF007B82);
      icon = Icons.access_time_rounded;
    } else {
      statusText = 'Not sent';
      bgColor = const Color(0xFFFFF4E5);
      borderColor = const Color(0xFFFFCC80);
      textColor = const Color(0xFFB76E00);
      icon = Icons.cloud_off_rounded;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: textColor),
              const SizedBox(width: 5),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // REQUEST TRACKING CARD (VERTICAL TIMELINE)
  // ==========================================================================

  Widget _buildTrackingCard(RescueRequestModel request) {
    // Stage mapping based on actual backend acknowledgment and status:
    // Stage 0: Request Submitted
    // Stage 1: Under Review
    // Stage 2: In Progress
    // Stage 3: Completed
    final bool isSubmittedComplete = request.isReceived;
    final statusLower = request.transmissionStatus.toLowerCase();

    final bool isUnderReviewComplete =
        statusLower == 'in progress' ||
        statusLower == 'in_progress' ||
        statusLower == 'completed';
    final bool isUnderReviewActive =
        isSubmittedComplete && !isUnderReviewComplete;

    final bool isInProgressComplete = statusLower == 'completed';
    final bool isInProgressActive =
        (statusLower == 'in progress' || statusLower == 'in_progress') &&
        !isInProgressComplete;

    final bool isCompletedComplete = statusLower == 'completed';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
          // Header: Request Tracking
          Row(
            children: const [
              Icon(
                Icons.layers_outlined,
                size: 22,
                color: RescueLinkColors.darkTeal,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Request Tracking',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stage 1: Request Submitted
          _buildTimelineStep(
            isCompleted: isSubmittedComplete,
            isActive: !isSubmittedComplete,
            showLine: true,
            lineCompleted: isSubmittedComplete,
            icon: Icons.home_rounded,
            title: 'Request Submitted',
            subtitle: isSubmittedComplete
                ? 'Your request was received by the server.'
                : 'Your request details are ready — not sent yet.',
            highlightContainer: isSubmittedComplete && !isUnderReviewComplete,
          ),

          // Stage 2: Under Review
          _buildTimelineStep(
            isCompleted: isUnderReviewComplete,
            isActive: isUnderReviewActive,
            showLine: true,
            lineCompleted: isUnderReviewComplete,
            icon: Icons.assignment_outlined,
            title: 'Under Review',
            subtitle: isUnderReviewComplete
                ? 'Review completed.'
                : 'Awaiting review.',
            highlightContainer: isUnderReviewActive,
          ),

          // Stage 3: In Progress
          _buildTimelineStep(
            isCompleted: isInProgressComplete,
            isActive: isInProgressActive,
            showLine: true,
            lineCompleted: isInProgressComplete,
            icon: Icons.local_shipping_outlined,
            title: 'In Progress',
            subtitle: isInProgressComplete
                ? 'Rescue operations completed.'
                : (isInProgressActive
                    ? 'Rescue team dispatched.'
                    : 'Awaiting assignment.'),
            highlightContainer: isInProgressActive,
          ),

          // Stage 4: Completed
          _buildTimelineStep(
            isCompleted: isCompletedComplete,
            isActive: false,
            showLine: false,
            lineCompleted: false,
            icon: Icons.description_outlined,
            title: 'Completed',
            subtitle: isCompletedComplete
                ? 'Rescue mission successfully completed.'
                : 'Not completed.',
            highlightContainer: isCompletedComplete,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({
    required bool isCompleted,
    required bool isActive,
    required bool showLine,
    required bool lineCompleted,
    required IconData icon,
    required String title,
    required String subtitle,
    bool highlightContainer = false,
  }) {
    // Circle indicator:
    // Green checkmark if completed.
    // Teal ring if active (current stage).
    // Grey ring if pending.
    Widget indicatorWidget;
    if (isCompleted) {
      indicatorWidget = Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          color: Color(0xFF16A34A),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 17),
      );
    } else if (isActive) {
      indicatorWidget = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: RescueLinkColors.darkTeal, width: 3),
        ),
      );
    } else {
      indicatorWidget = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFCBD5E1), width: 2.2),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline indicator & connecting vertical line
          Column(
            children: [
              indicatorWidget,
              if (showLine)
                Expanded(
                  child: Container(
                    width: 2.5,
                    color: lineCompleted
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),

          // Step details container
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: highlightContainer
                      ? const Color(0xFFE6F7F5)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: highlightContainer
                            ? const Color(0xFFC4ECE6)
                            : const Color(0xFFEBF8F7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: RescueLinkColors.darkTeal,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF526579),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // EMPTY STATE
  // ==========================================================================

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: RescueLinkColors.aquaMint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: RescueLinkColors.darkTeal,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Active SOS Requests',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'When you prepare or submit an emergency help request, track its live status and responder progress here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF66758D),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const RequestHelpScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Request Help',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: RescueLinkColors.darkTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
