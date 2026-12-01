import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../../home/models/rescue_user_profile_model.dart';
import '../repositories/rescue_profile_repository.dart';
import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../../sos/screens/request_help_screen.dart';
import 'rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;

/// Corrected My Requests screen for affected users in RescueLink LK.
///
/// Features:
/// - Top-centered RescueLink LK logo and branding.
/// - Top-positioned header whether requests exist or not (no vertical centering of screen).
/// - No back button and no notification icon.
/// - Horizontally scrollable Request ID chips with teal highlight and checkmark.
/// - White rounded Request Information Card (Request ID, Help Type, Location, Submitted At, Current Status).
/// - White rounded Request QR Code Card (centered QR code with quiet zone, reactive to selected request).
/// - No tracking timeline and no action buttons (Download, Share, OTP, Continue) on this screen.
/// - Clean empty state when no requests exist.
/// - Full trilingual localization support (English, Tamil, Sinhala).
class MyRequestsScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final RescueRequestRepository? requestsRepository;
  final RescueProfileRepository? profileRepository;
  final String? initialSelectedRequestId;

  const MyRequestsScreen({
    super.key,
    this.onBack,
    this.requestsRepository,
    this.profileRepository,
    this.initialSelectedRequestId,
  });

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  late final RescueRequestRepository _requestsRepo;
  late final RescueProfileRepository _profileRepo;
  String? _selectedRequestId;

  @override
  void initState() {
    super.initState();
    _requestsRepo = widget.requestsRepository ?? RescueRequestRepository.instance;
    _profileRepo = widget.profileRepository ?? RescueProfileRepository.instance;
    _selectedRequestId = widget.initialSelectedRequestId;
  }

  RescueRequestModel? _resolveSelectedRequest(List<RescueRequestModel> requests) {
    if (requests.isEmpty) return null;
    for (final request in requests) {
      if (request.displayRequestId == _selectedRequestId ||
          request.localReferenceId == _selectedRequestId) {
        return request;
      }
    }
    return requests.first;
  }

  Future<void> _loadRequests() async {
    if (!mounted) return;
    setState(() {
      _selectedRequestId = _resolveSelectedRequest(_requestsRepo.requests)?.displayRequestId;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: _profileRepo.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(profile.preferredLanguage);

        return ValueListenableBuilder<List<RescueRequestModel>>(
          valueListenable: _requestsRepo.requestsNotifier,
          builder: (context, requests, _) {
            final selectedRequest = _resolveSelectedRequest(requests);

            return Scaffold(
              backgroundColor: RescueLinkColors.background,
              body: SafeArea(
                top: true,
                bottom: false,
                child: RefreshIndicator(
                  color: RescueLinkColors.darkTeal,
                  onRefresh: _loadRequests,
                  child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 10),
                      _buildTitle(l10n),
                      const SizedBox(height: 16),
                      if (requests.isEmpty)
                        _buildEmptyState(context, l10n)
                      else ...[
                        _buildRequestSelector(requests, selectedRequest),
                        const SizedBox(height: 16),
                        if (selectedRequest != null) ...[
                          _buildRequestInfoCard(selectedRequest, l10n),
                          const SizedBox(height: 16),
                          _buildQrCodeCard(selectedRequest, l10n),
                          const SizedBox(height: 32),
                        ],
                      ],
                    ],
                  ),
                ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================================================
  // HEADER (Top-centered logo and branding; NO back button, NO notification)
  // ==========================================================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Center(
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
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: RescueLinkColors.navy,
                        ),
                      ),
                      TextSpan(
                        text: 'LK',
                        style: TextStyle(
                          fontSize: 21,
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
    );
  }

  // ==========================================================================
  // TITLE AND SUBTITLE
  // ==========================================================================

  Widget _buildTitle(RescueLinkLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          l10n.myRequestsTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: RescueLinkColors.navy,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.myRequestsSubtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF526579),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // REQUEST ID CHIPS SELECTOR
  // ==========================================================================

  Widget _buildRequestSelector(List<RescueRequestModel> requests, RescueRequestModel? selectedRequest) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(requests.length, (index) {
          final req = requests[index];
          final isSelected = req.displayRequestId == selectedRequest?.displayRequestId;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              showCheckmark: true,
              checkmarkColor: Colors.white,
              label: Text(req.displayRequestId),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedRequestId = req.displayRequestId;
                  });
                }
              },
              selectedColor: RescueLinkColors.darkTeal,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : RescueLinkColors.navy,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected
                      ? RescueLinkColors.darkTeal
                      : const Color(0xFFCBD5E1),
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          );
        }),
      ),
    );
  }

  // ==========================================================================
  // REQUEST INFORMATION CARD
  // ==========================================================================

  Widget _buildRequestInfoCard(
    RescueRequestModel request,
    RescueLinkLocalizations l10n,
  ) {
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
      case 'disaster':
        categoryIcon = Icons.warning_amber_rounded;
        break;
      default:
        categoryIcon = Icons.emergency_rounded;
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
            label: l10n.requestIdLabel,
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
            label: l10n.helpTypeLabel,
            child: Text(
              l10n.emergencyCategory(request.emergencyCategory),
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
            label: l10n.locationLabel,
            child: Text(
              request.location.trim().isNotEmpty
                  ? request.location.trim()
                  : l10n.notProvided,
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
            label: l10n.submittedAtLabel,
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
            label: l10n.currentStatusLabel,
            isLast: true,
            child: _buildStatusBadge(request, l10n),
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

  Widget _buildStatusBadge(
    RescueRequestModel request,
    RescueLinkLocalizations l10n,
  ) {
    final bool isReceived = request.isReceived;
    final String statusText;
    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final IconData icon;

    if (request.isSending) {
      statusText = l10n.statusSending;
      bgColor = const Color(0xFFFFF4E5);
      borderColor = const Color(0xFFFFCC80);
      textColor = const Color(0xFFB76E00);
      icon = Icons.access_time_rounded;
    } else if (isReceived) {
      statusText = l10n.statusReceived;
      bgColor = const Color(0xFFD5F3EE);
      borderColor = const Color(0xFF80CBC4);
      textColor = const Color(0xFF007B82);
      icon = Icons.access_time_rounded;
    } else {
      statusText = l10n.statusNotSent;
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: textColor),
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
  // REQUEST QR CODE CARD (Quiet-zone padding, centered QR code, no buttons)
  // ==========================================================================

  Widget _buildQrCodeCard(
    RescueRequestModel request,
    RescueLinkLocalizations l10n,
  ) {
    final String qrData = (request.toQrPayload() != null &&
            request.toQrPayload()!.trim().isNotEmpty)
        ? request.toQrPayload()!
        : 'RESCUELINK:${request.displayRequestId}:${request.emergencyCategory}';

    QrImage? qrImage;
    try {
      final payload = QrPayload.fromString(qrData);
      final qrCode = QrCode(
        payload: payload,
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      );
      qrImage = QrImage(qrCode);
    } catch (_) {
      qrImage = null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            l10n.requestQrCodeHeading,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.requestQrCodeInstruction,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF66758D),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E9F0), width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: qrImage != null
                  ? CustomPaint(
                      size: const Size(180, 180),
                      painter: _RescueQrCodePainter(
                        qrImage: qrImage,
                        color: RescueLinkColors.navy,
                      ),
                    )
                  : const SizedBox(
                      width: 180,
                      height: 180,
                      child: Center(
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 72,
                          color: RescueLinkColors.darkTeal,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEF2F6)),
          const SizedBox(height: 16),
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
          _buildVerificationCodeDisplay(request, l10n),
        ],
      ),
    );
  }

  Widget _buildVerificationCodeDisplay(
    RescueRequestModel request,
    RescueLinkLocalizations l10n,
  ) {
    final code = request.effectiveVerificationCode?.trim();
    if (code != null && code.isNotEmpty) {
      final isLegacyFourDigit =
          RegExp(r'^\d{4}$').hasMatch(code);
      final boxCount = isLegacyFourDigit
          ? RescueRequestModel.legacyVerificationCodeLength
          : RescueRequestModel.verificationCodeLength;

      return LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          final gap = maxWidth < 290 ? 4.0 : 6.0;
          final boxWidth =
              ((maxWidth - gap * (boxCount - 1)) / boxCount)
                  .floorToDouble()
                  .clamp(34.0, 48.0);
          final boxHeight = boxWidth < 40 ? 46.0 : 54.0;
          final fontSize = boxWidth < 40 ? 19.0 : 21.0;

          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(boxCount, (index) {
              final digit = index < code.length ? code[index] : '';
              return Padding(
                padding: EdgeInsets.only(right: index < boxCount - 1 ? gap : 0),
                child: Container(
                  width: boxWidth,
                  height: boxHeight,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5F3EE),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF80CBC4),
                      width: 1.2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      digit,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF071B4D),
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        l10n.noVerificationCodeProvided,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12.5,
          color: Color(0xFF64748B),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ==========================================================================
  // EMPTY STATE
  // ==========================================================================

  Widget _buildEmptyState(BuildContext context, RescueLinkLocalizations l10n) {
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
          Text(
            l10n.noActiveRequestsTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.noActiveRequestsDesc,
            textAlign: TextAlign.center,
            style: const TextStyle(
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
                    settings: const RouteSettings(name: '/request-help'),
                    builder: (context) => const RequestHelpScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                l10n.requestHelpHeading,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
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

// ============================================================================
// RESCUE QR CODE PAINTER
// ============================================================================

class _RescueQrCodePainter extends CustomPainter {
  final QrImage qrImage;
  final Color color;

  const _RescueQrCodePainter({
    required this.qrImage,
    this.color = RescueLinkColors.navy,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final moduleCount = qrImage.moduleCount;
    final pixelSize = size.width / moduleCount;

    for (int row = 0; row < moduleCount; row++) {
      for (int col = 0; col < moduleCount; col++) {
        if (qrImage.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(
              col * pixelSize,
              row * pixelSize,
              pixelSize,
              pixelSize,
            ),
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
