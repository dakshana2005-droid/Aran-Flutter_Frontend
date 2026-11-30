import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../repositories/rescue_profile_repository.dart';
import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../../sos/screens/request_help_screen.dart';

/// Screen displaying the affected user's submitted SOS requests.
/// Matches the reference UI:
/// - Centered logo and header at top (no back button, no notification bell).
/// - Request ID chips with teal highlight and checkmark.
/// - Request details card (Request ID, Help Type, Location, Submitted At, Current Status).
/// - Request QR Code card (quiet zone padding, centered QR code, no action buttons).
/// - Clean empty state when no requests exist.
class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({
    super.key,
    this.requestsRepository,
    this.profileRepository,
    this.initialSelectedRequestId,
  });

  final RescueRequestRepository? requestsRepository;
  final RescueProfileRepository? profileRepository;
  final String? initialSelectedRequestId;

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  static const Color _primaryTeal = Color(0xFF0F766E);
  static const Color _accentTeal = Color(0xFF14B8A6);
  static const Color _darkNavy = Color(0xFF0F172A);
  static const Color _cardBackground = Colors.white;
  static const Color _pageBackground = Color(0xFFEFFBF8);
  static const Color _lightMint = Color(0xFFD6F5EC);
  static const Color _borderGrey = Color(0xFFCBD5E1);
  static const Color _mutedGrey = Color(0xFF64748B);

  late final RescueRequestRepository _requestsRepo;
  late final RescueProfileRepository _profileRepo;

  String? _selectedRequestId;

  List<RescueRequestModel> get _requests =>
      _requestsRepo.requestsNotifier.value;

  @override
  void initState() {
    super.initState();
    _requestsRepo =
        widget.requestsRepository ?? RescueRequestRepository.instance;
    _profileRepo = widget.profileRepository ?? RescueProfileRepository.instance;
    _selectedRequestId = widget.initialSelectedRequestId;
  }

  RescueRequestModel? get _selectedRequest {
    for (final request in _requests) {
      if (request.localReferenceId == _selectedRequestId ||
          request.serverRequestId != null &&
              request.serverRequestId == _selectedRequestId) {
        return request;
      }
    }
    return _requests.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _profileRepo.profileNotifier,
        _requestsRepo.requestsNotifier,
      ]),
      builder: (context, _) {
        final languageCode = _profileRepo.currentProfile.preferredLanguage;
        final loc = RescueLinkLocalizations.fromLanguage(languageCode);

        return Scaffold(
          backgroundColor: _pageBackground,
          body: SafeArea(
            top: true,
            bottom: false,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(loc),
                  const SizedBox(height: 20),
                  if (_requests.isEmpty)
                    _buildEmptyState(loc)
                  else ...[
                    if (_requests.length > 1) _buildRequestSelector(_requests),
                    const SizedBox(height: 16),
                    if (_selectedRequest != null) ...[
                      _buildRequestInfoCard(_selectedRequest!, loc),
                      const SizedBox(height: 16),
                      _buildTrackingCard(_selectedRequest!, loc),
                      const SizedBox(height: 16),
                      _buildQrCodeCard(_selectedRequest!, loc),
                      const SizedBox(height: 24),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(RescueLinkLocalizations loc) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/rescuelink/rescuelink_logo.png',
              width: 38,
              height: 38,
              errorBuilder: (_, _, _) => Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: _primaryTeal,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.health_and_safety,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                  children: [
                    TextSpan(
                      text: 'RescueLink',
                      style: TextStyle(color: _darkNavy),
                    ),
                    TextSpan(
                      text: ' LK',
                      style: TextStyle(color: _accentTeal),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          loc.myRequestsTitle,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _darkNavy,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          loc.myRequestsSubtitle,
          style: const TextStyle(
            fontSize: 13,
            color: _mutedGrey,
            fontWeight: FontWeight.w400,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildRequestSelector(List<RescueRequestModel> requests) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: requests.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final req = requests[index];
          final isSelected =
              req.localReferenceId == _selectedRequest?.localReferenceId;

          return ChoiceChip(
            label: Text(
              req.displayRequestId,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : _darkNavy,
              ),
            ),
            selected: isSelected,
            selectedColor: _primaryTeal,
            backgroundColor: _cardBackground,
            showCheckmark: true,
            checkmarkColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: isSelected ? _primaryTeal : _borderGrey,
                width: 1.2,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            onSelected: (selected) {
              if (selected) {
                setState(() => _selectedRequestId = req.localReferenceId);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildRequestInfoCard(
    RescueRequestModel request,
    RescueLinkLocalizations loc,
  ) {
    final statusText = _resolveStatusText(request, loc);
    final isOnlineSynced = request.isReceived;

    return Container(
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            label: loc.requestIdLabel,
            value: request.displayRequestId,
            isBold: true,
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          _buildInfoRow(
            label: loc.helpTypeLabel,
            value: loc.emergencyCategory(request.emergencyCategory),
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          _buildInfoRow(
            label: loc.locationLabel,
            value: request.location.isNotEmpty
                ? request.location
                : loc.notProvided,
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          _buildInfoRow(
            label: loc.submittedAtLabel,
            value: _formatTimestamp(request.createdAt),
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  loc.currentStatusLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    color: _mutedGrey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isOnlineSynced
                        ? _lightMint
                        : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isOnlineSynced
                          ? _primaryTeal
                          : const Color(0xFFDC2626),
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

  Widget _buildInfoRow({
    required String label,
    required String value,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: _mutedGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: _darkNavy,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQrCodeCard(
    RescueRequestModel request,
    RescueLinkLocalizations loc,
  ) {
    final qrData =
        request.toQrPayload() ??
        'RESCUELINK:${request.displayRequestId}:${request.createdAt.millisecondsSinceEpoch}';

    return Container(
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      child: Column(
        children: [
          Text(
            loc.requestQrCodeHeading,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _darkNavy,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: _buildQrImage(qrData, 190),
          ),
        ],
      ),
    );
  }

  Widget _buildQrImage(String data, double size) {
    try {
      final qr = QrCode(
        payload: QrPayload.fromString(data),
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      );
      final qrImage = QrImage(qr);
      return CustomPaint(
        size: Size(size, size),
        painter: _RescueQrCodePainter(qrImage: qrImage, color: _darkNavy),
      );
    } catch (_) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: Colors.grey.shade100,
        child: const Icon(Icons.qr_code_2_rounded, size: 80, color: _mutedGrey),
      );
    }
  }

  Widget _buildEmptyState(RescueLinkLocalizations loc) {
    return Container(
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: _lightMint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_outlined,
              size: 36,
              color: _primaryTeal,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            loc.noActiveRequestsTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _darkNavy,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            loc.noActiveRequestsDesc,
            style: const TextStyle(
              fontSize: 13,
              color: _mutedGrey,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RequestHelpScreen()),
                );
              },
              icon: const Icon(
                Icons.sos_rounded,
                color: Colors.white,
                size: 20,
              ),
              label: Text(
                loc.requestHelpHeading,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryTeal,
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

  String _resolveStatusText(
    RescueRequestModel request,
    RescueLinkLocalizations loc,
  ) {
    return switch (request.transmissionStatus.trim().toLowerCase()) {
      'under review' || 'under_review' => loc.statusUnderReview,
      'in progress' || 'in_progress' => loc.statusInProgress,
      'completed' => loc.statusCompleted,
      _ when request.isReceived => loc.statusSubmitted,
      _ when request.isSending => loc.statusSending,
      _ => loc.statusNotSent,
    };
  }

  Widget _buildTrackingCard(
    RescueRequestModel request,
    RescueLinkLocalizations loc,
  ) {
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
            color: _darkNavy.withValues(alpha: 0.05),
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
            children: [
              const Icon(Icons.layers_outlined, size: 22, color: _primaryTeal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  loc.requestTrackingTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _darkNavy,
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
            title: loc.statusSubmitted,
            subtitle: isSubmittedComplete
                ? loc.timelineSubmittedDone
                : loc.timelineSubmittedPending,
            highlightContainer: isSubmittedComplete && !isUnderReviewComplete,
          ),

          // Stage 2: Under Review
          _buildTimelineStep(
            isCompleted: isUnderReviewComplete,
            isActive: isUnderReviewActive,
            showLine: true,
            lineCompleted: isUnderReviewComplete,
            icon: Icons.assignment_outlined,
            title: loc.statusUnderReview,
            subtitle: isUnderReviewComplete
                ? loc.timelineReviewDone
                : loc.timelineReviewPending,
            highlightContainer: isUnderReviewActive,
          ),

          // Stage 3: In Progress
          _buildTimelineStep(
            isCompleted: isInProgressComplete,
            isActive: isInProgressActive,
            showLine: true,
            lineCompleted: isInProgressComplete,
            icon: Icons.local_shipping_outlined,
            title: loc.statusInProgress,
            subtitle: isInProgressComplete
                ? loc.timelineProgressDone
                : (isInProgressActive
                      ? loc.timelineProgressActive
                      : loc.timelineProgressPending),
            highlightContainer: isInProgressActive,
          ),

          // Stage 4: Completed
          _buildTimelineStep(
            isCompleted: isCompletedComplete,
            isActive: false,
            showLine: false,
            lineCompleted: false,
            icon: Icons.description_outlined,
            title: loc.statusCompleted,
            subtitle: isCompletedComplete
                ? loc.timelineCompletedDone
                : loc.timelineCompletedPending,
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
          border: Border.all(color: _primaryTeal, width: 3),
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
                      child: Icon(icon, color: _primaryTeal, size: 21),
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
                              color: _darkNavy,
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

  String _formatTimestamp(DateTime dt) {
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }
}

class _RescueQrCodePainter extends CustomPainter {
  const _RescueQrCodePainter({required this.qrImage, required this.color});

  final QrImage qrImage;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final moduleCount = qrImage.moduleCount;
    final pixelSize = size.width / moduleCount;

    for (var x = 0; x < moduleCount; x++) {
      for (var y = 0; y < moduleCount; y++) {
        if (qrImage.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(x * pixelSize, y * pixelSize, pixelSize, pixelSize),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RescueQrCodePainter oldDelegate) {
    return oldDelegate.qrImage != qrImage || oldDelegate.color != color;
  }
}
