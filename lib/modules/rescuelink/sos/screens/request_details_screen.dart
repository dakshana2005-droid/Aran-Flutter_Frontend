import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../home/screens/rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;
import '../models/rescue_request_model.dart';
import '../widgets/request_confirmation_sheet.dart';

// ============================================================================
// RESCUELINK LK - REQUEST DETAILS SCREEN
// ============================================================================

/// Full-page secondary screen presenting prepared SOS request details,
/// dynamic QR verification code, manual code entry, and confirmation workflow.
///
/// Must NEVER display the bottom navigation bar.
class RequestDetailsScreen extends StatefulWidget {
  final RescueRequestModel request;

  const RequestDetailsScreen({
    super.key,
    required this.request,
  });

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  late final TextEditingController _codeController;

  RescueRequestModel get request => widget.request;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(
      text: widget.request.effectiveVerificationCode ?? '',
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  // ==========================================================================
  // NAVIGATION ACTIONS
  // ==========================================================================

  Future<void> _handleContinue(BuildContext context) async {
    // Open animated Thank You bottom sheet passing dynamic transmission status
    final result = await showRescueConfirmationSheet(
      context,
      transmissionStatus: widget.request.transmissionStatus,
    );

    // If user tapped "OK", pop back to RescueLink Home screen
    if (result == true && context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  // ==========================================================================
  // MAIN BUILD
  // ==========================================================================

  @override
  Widget build(BuildContext context) {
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
                // Section A: Header with back button, logo & branding, title
                _buildHeader(context),

                // Scrollable content body
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Page Heading
                        _buildPageTitle(),

                        const SizedBox(height: 14),

                        // Section B: Reference Card (ID, Status badge, Timestamp)
                        _buildReferenceCard(),

                        const SizedBox(height: 14),

                        // Section C: Summary Card (Category, Location, Contact, etc.)
                        _buildSummaryCard(),

                        const SizedBox(height: 14),

                        // Section D: QR Code & Manual Verification Code
                        _buildQrCodeSection(),

                        const SizedBox(height: 20),

                        // Section E: Full-width Continue Button
                        _buildContinueButton(context),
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

  // ==========================================================================
  // SECTION A: HEADER
  // ==========================================================================

  Widget _buildHeader(BuildContext context) {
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
                    overflow: TextOverflow.ellipsis,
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

  Widget _buildPageTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Request Details',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: RescueLinkColors.navy,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Review your emergency request details and QR verification code.',
          style: TextStyle(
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

  Widget _buildReferenceCard() {
    final isServerId = request.serverRequestId != null && request.serverRequestId!.isNotEmpty;
    final idLabel = isServerId ? 'Request ID' : 'Reference ID';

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
              _buildStatusBadge(),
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
                  'Prepared: ${request.formattedDate}',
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

  Widget _buildStatusBadge() {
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
      label = 'Received';
    } else if (request.isSending) {
      bgColor = const Color(0xFFE8F0FE);
      borderColor = const Color(0xFF90CAF9);
      textColor = const Color(0xFF1976D2);
      icon = Icons.sync_rounded;
      label = 'Sending';
    } else {
      bgColor = const Color(0xFFFFF4E5);
      borderColor = const Color(0xFFFFCC80);
      textColor = const Color(0xFFB76E00);
      icon = Icons.cloud_off_rounded;
      label = 'Not sent';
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
          Icon(
            icon,
            size: 13,
            color: textColor,
          ),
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

  Widget _buildSummaryCard() {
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
        categoryIcon = Icons.medical_services_rounded;
        break;
      case 'food & water':
        categoryIcon = Icons.restaurant_rounded;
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
          const Text(
            'Emergency Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 12),

          // Emergency Category
          _buildSummaryRow(
            icon: categoryIcon,
            label: 'Category',
            value: request.emergencyCategory,
          ),
          const SizedBox(height: 10),

          // Location
          _buildSummaryRow(
            icon: Icons.location_on_rounded,
            label: 'Location',
            value: request.location.isNotEmpty ? request.location : 'Not provided',
          ),
          const SizedBox(height: 10),

          // Contact Number (full number entered by user)
          _buildSummaryRow(
            icon: Icons.phone_rounded,
            label: 'Contact',
            value: request.contactNumber.trim().isNotEmpty
                ? request.contactNumber
                : 'Not provided',
          ),
          const SizedBox(height: 10),

          // Description
          if (request.description.isNotEmpty) ...[
            _buildSummaryRow(
              icon: Icons.description_rounded,
              label: 'Description',
              value: request.description,
            ),
            const SizedBox(height: 10),
          ],

          // Photo status
          _buildPhotoRow(),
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

  Widget _buildPhotoRow() {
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
        const SizedBox(
          width: 84,
          child: Text(
            'Photo',
            style: TextStyle(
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
                    const Text(
                      'Attached',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: RescueLinkColors.darkTeal,
                      ),
                    ),
                  ],
                )
              : const Text(
                  'No photo attached',
                  style: TextStyle(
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
  // SECTION D: QR CODE & MANUAL VERIFICATION CODE
  // ==========================================================================

  Widget _buildQrCodeSection() {
    final String qrData = (request.toQrPayload() != null && request.toQrPayload()!.trim().isNotEmpty)
        ? request.toQrPayload()!
        : 'https://rescuelink.lk/verify?id=${request.displayRequestId}&cat=${Uri.encodeComponent(request.emergencyCategory)}';

    QrImage? qrImage;
    try {
      final payload = QrPayload.fromString(qrData);
      final qrCode = QrCode(payload: payload, errorCorrectLevel: QrErrorCorrectLevel.medium);
      qrImage = QrImage(qrCode);
    } catch (_) {
      // Fallback if encoding issues occur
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Heading: "Request QR Code"
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Request QR Code',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Show this QR code to emergency responders to verify your request.',
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF66758D),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // QR Code Container - centered, clean white rounded with subtle border & shadow
          Container(
            width: 190,
            height: 190,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E9F0), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: RescueLinkColors.navy.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: qrImage != null
                  ? CustomPaint(
                      size: const Size(166, 166),
                      painter: _RescueQrCodePainter(
                        qrImage: qrImage,
                        color: RescueLinkColors.navy,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),

          const SizedBox(height: 18),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEF2F6)),
          const SizedBox(height: 14),

          // Manual Code Entry Field Below QR
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Enter Verification Code',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Responder can enter or verify this 4-digit code manually.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF66758D),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Styled editable TextField
          TextField(
            controller: _codeController,
            keyboardType: TextInputType.text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
              color: RescueLinkColors.navy,
            ),
            decoration: InputDecoration(
              hintText: 'e.g. 4829',
              hintStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                letterSpacing: 2,
                color: Color(0xFF94A3B8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E9F0), width: 1.2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: RescueLinkColors.darkTeal, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SECTION E: CONTINUE BUTTON
  // ==========================================================================

  Widget _buildContinueButton(BuildContext context) {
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
            child: const Center(
              child: Text(
                'Continue',
                style: TextStyle(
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
// RESCUE QR CODE PAINTER
// ============================================================================

/// Custom painter to cleanly render the QR matrix with RescueLink branding color.
class _RescueQrCodePainter extends CustomPainter {
  final QrImage qrImage;
  final Color color;

  const _RescueQrCodePainter({
    required this.qrImage,
    required this.color,
  });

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
