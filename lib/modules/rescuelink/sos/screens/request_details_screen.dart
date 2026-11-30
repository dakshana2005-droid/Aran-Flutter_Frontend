import 'dart:convert';
import 'package:flutter/material.dart';

import '../../home/screens/rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;
import '../models/rescue_request_model.dart';
import '../widgets/request_confirmation_sheet.dart';

// ============================================================================
// RESCUELINK LK - REQUEST DETAILS SCREEN
// ============================================================================

/// Full-page secondary screen presenting prepared SOS request details,
/// demonstration QR verification code, and offline backup reference.
///
/// Must NEVER display the bottom navigation bar.
class RequestDetailsScreen extends StatelessWidget {
  final RescueRequestModel request;

  const RequestDetailsScreen({
    super.key,
    required this.request,
  });

  // ==========================================================================
  // NAVIGATION ACTIONS
  // ==========================================================================

  Future<void> _handleContinue(BuildContext context) async {
    // Open animated Thank You bottom sheet
    final result = await showRescueConfirmationSheet(context);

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

                        // Section D: QR Code Section (Custom painted QR + 4 digit boxes)
                        _buildQrCodeSection(),

                        const SizedBox(height: 14),

                        // Section E: Status Card ("Not sent" notice & explanation)
                        _buildStatusCard(),

                        const SizedBox(height: 20),

                        // Section F: Full-width Continue Button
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
          'Review your emergency request details and offline demonstration QR code.',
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
              // Reference Label and ID
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reference ID',
                      style: TextStyle(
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
                        request.localReferenceId,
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

              // Status indicator chip showing "Not sent"
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFCC80), width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 13,
                      color: Color(0xFFB76E00),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Not sent',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB76E00),
                      ),
                    ),
                  ],
                ),
              ),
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

          // Contact Number (masked for privacy)
          _buildSummaryRow(
            icon: Icons.phone_rounded,
            label: 'Contact',
            value: request.formattedContactNumber,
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
  // SECTION D: QR CODE SECTION
  // ==========================================================================

  Widget _buildQrCodeSection() {
    final codeDigits = request.demoBackupReferenceCode.padLeft(4, '0').split('');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E9F0)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Section Heading
          const Text(
            'Demonstration QR Code',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 4),

          // Caption
          const Text(
            'Show this code to first responders or shelter volunteers for quick offline verification.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF66758D),
              height: 1.35,
            ),
          ),

          const SizedBox(height: 18),

          // Centered QR Code Container with subtle quiet zone
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE6EE), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: RescueLinkColors.navy.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: CustomPaint(
              size: const Size(170, 170),
              painter: _RescueQrCodePainter(
                payload: request.toQrPayload(),
                color: RescueLinkColors.navy,
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Demo Backup Reference Code Label
          const Text(
            'Demo Backup Reference Code',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4C5E70),
              letterSpacing: 0.2,
            ),
          ),

          const SizedBox(height: 8),

          // 4 individual rounded digit boxes with large bold numbers
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: codeDigits.take(4).map((digit) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 44,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: RescueLinkColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: RescueLinkColors.darkTeal.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: RescueLinkColors.navy.withValues(alpha: 0.03),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Text(
                    digit,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: RescueLinkColors.navy,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SECTION E: STATUS CARD
  // ==========================================================================

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FBFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCCEBF0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: RescueLinkColors.aquaMint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: RescueLinkColors.darkTeal,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status: Not sent',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your request details are ready — not sent yet.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: RescueLinkColors.darkTeal,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'This emergency request has been prepared locally. It can be verified via the demonstration QR code above or transmitted once network connectivity is restored.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF4C5E70),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SECTION F: CONTINUE BUTTON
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
// DEMO QR CODE CUSTOM PAINTER
// ============================================================================

/// Clean, self-contained CustomPainter that draws a standard-looking,
/// high-fidelity 2D QR matrix with finder patterns, timing patterns,
/// alignment patterns and payload-derived data modules with zero external packages.
class _RescueQrCodePainter extends CustomPainter {
  final String payload;
  final Color color;

  const _RescueQrCodePainter({
    required this.payload,
    required this.color,
  });

  static const int _gridSize = 25;

  @override
  void paint(Canvas canvas, Size size) {
    final moduleSize = size.width / _gridSize;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Build boolean matrix: true = dark module, false = light module
    final matrix = List.generate(
      _gridSize,
      (_) => List<bool>.filled(_gridSize, false),
    );

    // 1. Draw 3 Finder Patterns (7x7) at (0,0), (0, 18), (18, 0)
    _stampFinderPattern(matrix, 0, 0);
    _stampFinderPattern(matrix, 0, _gridSize - 7);
    _stampFinderPattern(matrix, _gridSize - 7, 0);

    // 2. Timing Patterns at row 6 and col 6
    for (int i = 7; i < _gridSize - 7; i++) {
      matrix[6][i] = (i % 2 == 0);
      matrix[i][6] = (i % 2 == 0);
    }

    // 3. Alignment Pattern (5x5) at (_gridSize - 9, _gridSize - 9)
    _stampAlignmentPattern(matrix, _gridSize - 9, _gridSize - 9);

    // 4. Fill remaining data modules deterministically using payload hash/bytes
    final bytes = utf8.encode(payload);
    int byteIdx = 0;
    int bitIdx = 0;

    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        // Skip reserved finder pattern regions
        if (_isReserved(r, c)) continue;

        final currentByte = bytes[byteIdx % bytes.length];
        final bit = ((currentByte >> (bitIdx % 8)) & 1) == 1;

        // Alternate with coordinate hash for high entropy 2D pattern
        final coordHash = ((r * 17 + c * 31 + byteIdx * 7) % 3) == 0;
        matrix[r][c] = bit ^ coordHash;

        bitIdx++;
        if (bitIdx % 8 == 0) byteIdx++;
      }
    }

    // Paint all dark modules
    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        if (matrix[r][c]) {
          final rect = Rect.fromLTWH(
            c * moduleSize,
            r * moduleSize,
            moduleSize - 0.2,
            moduleSize - 0.2,
          );
          canvas.drawRect(rect, paint);
        }
      }
    }
  }

  void _stampFinderPattern(List<List<bool>> matrix, int top, int left) {
    for (int r = 0; r < 7; r++) {
      for (int c = 0; c < 7; c++) {
        final isBorder = (r == 0 || r == 6 || c == 0 || c == 6);
        final isInner = (r >= 2 && r <= 4 && c >= 2 && c <= 4);
        matrix[top + r][left + c] = isBorder || isInner;
      }
    }
  }

  void _stampAlignmentPattern(List<List<bool>> matrix, int top, int left) {
    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 5; c++) {
        final isBorder = (r == 0 || r == 4 || c == 0 || c == 4);
        final isCenter = (r == 2 && c == 2);
        matrix[top + r][left + c] = isBorder || isCenter;
      }
    }
  }

  bool _isReserved(int r, int c) {
    // Top-left finder + separator (8x8)
    if (r < 8 && c < 8) return true;
    // Top-right finder + separator (8x8)
    if (r < 8 && c >= _gridSize - 8) return true;
    // Bottom-left finder + separator (8x8)
    if (r >= _gridSize - 8 && c < 8) return true;
    // Timing lines
    if (r == 6 || c == 6) return true;
    // Alignment pattern (5x5) at (_gridSize - 9, _gridSize - 9)
    if (r >= _gridSize - 9 && r < _gridSize - 4 &&
        c >= _gridSize - 9 && c < _gridSize - 4) {
      return true;
    }
    return false;
  }

  @override
  bool shouldRepaint(covariant _RescueQrCodePainter oldDelegate) {
    return oldDelegate.payload != payload || oldDelegate.color != color;
  }
}
