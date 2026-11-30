import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../repositories/rescue_profile_repository.dart';
import '../../sos/models/rescue_request.dart';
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

  List<RescueRequest> _requests = const [];
  String? _selectedRequestId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _requestsRepo = widget.requestsRepository ?? RescueRequestRepository.instance;
    _profileRepo = widget.profileRepository ?? RescueProfileRepository.instance;
    _selectedRequestId = widget.initialSelectedRequestId;
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final list = await _requestsRepo.getRequests();
    if (!mounted) return;
    setState(() {
      _requests = list;
      if (_requests.isNotEmpty) {
        final matchesInitial = _requests.any((r) => r.id == _selectedRequestId);
        if (!matchesInitial) {
          _selectedRequestId = _requests.first.id;
        }
      } else {
        _selectedRequestId = null;
      }
      _loading = false;
    });
  }

  RescueRequest? get _selectedRequest {
    if (_requests.isEmpty) return null;
    try {
      return _requests.firstWhere((r) => r.id == _selectedRequestId);
    } catch (_) {
      return _requests.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _profileRepo,
      builder: (context, _) {
        final languageCode = _profileRepo.profile.preferredLanguage;
        final loc = RescueLinkLocalizations(languageCode);

        return Scaffold(
          backgroundColor: _pageBackground,
          body: SafeArea(
            top: true,
            bottom: false,
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(_primaryTeal),
                    ),
                  )
                : RefreshIndicator(
                    color: _primaryTeal,
                    onRefresh: _loadRequests,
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
                            _buildRequestSelector(_requests),
                            const SizedBox(height: 16),
                            if (_selectedRequest != null) ...[
                              _buildRequestInfoCard(_selectedRequest!, loc),
                              const SizedBox(height: 16),
                              _buildQrCodeCard(_selectedRequest!, loc),
                              const SizedBox(height: 24),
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
  }

  Widget _buildHeader(RescueLinkLocalizations loc) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 38,
              height: 38,
              errorBuilder: (_, __, ___) => Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: _primaryTeal,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.health_and_safety, color: Colors.white, size: 22),
              ),
            ),
            const SizedBox(width: 10),
            RichText(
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

  Widget _buildRequestSelector(List<RescueRequest> requests) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: requests.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final req = requests[index];
          final isSelected = req.id == _selectedRequestId;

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
                setState(() => _selectedRequestId = req.id);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildRequestInfoCard(RescueRequest request, RescueLinkLocalizations loc) {
    final statusText = _resolveStatusText(request, loc);
    final isOnlineSynced = request.syncStatus == RequestSyncStatus.synced;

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
            value: _localizeEmergencyType(request.emergencyType, loc),
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          _buildInfoRow(
            label: loc.locationLabel,
            value: request.location.isNotEmpty ? request.location : loc.notSpecifiedLabel,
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
              Text(
                loc.currentStatusLabel,
                style: const TextStyle(
                  fontSize: 13,
                  color: _mutedGrey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOnlineSynced ? _lightMint : const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOnlineSynced ? _primaryTeal : const Color(0xFFDC2626),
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
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: _mutedGrey,
            fontWeight: FontWeight.w500,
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

  Widget _buildQrCodeCard(RescueRequest request, RescueLinkLocalizations loc) {
    final qrData = request.toQrPayload() ??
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
            loc.requestQrCodeTitle,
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
      final qr = QrCode(4, QrErrorCorrectLevel.M)..addData(data);
      final qrImage = QrImage(qr);
      return CustomPaint(
        size: Size(size, size),
        painter: _RescueQrCodePainter(qrImage: qrImage, color: _darkNavy),
      );
    } catch (_) {
      try {
        final payload = QrPayload.fromString(data);
        final qr = QrCode(payload.typeNumber, QrErrorCorrectLevel.M)..addData(data);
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
            loc.noRequestsFoundTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _darkNavy,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            loc.noRequestsFoundSubtitle,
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
              icon: const Icon(Icons.sos_rounded, color: Colors.white, size: 20),
              label: Text(
                loc.requestHelpButton,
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

  String _resolveStatusText(RescueRequest req, RescueLinkLocalizations loc) {
    if (req.syncStatus != RequestSyncStatus.synced) {
      return loc.statusNotSent;
    }
    switch (req.status) {
      case RequestStatus.underReview:
        return loc.statusUnderReview;
      case RequestStatus.inProgress:
        return loc.statusInProgress;
      case RequestStatus.completed:
        return loc.statusCompleted;
      case RequestStatus.submitted:
      default:
        return loc.statusSubmitted;
    }
  }

  String _localizeEmergencyType(EmergencyType type, RescueLinkLocalizations loc) {
    switch (type) {
      case EmergencyType.disaster:
      case EmergencyType.flood:
      case EmergencyType.landslide:
      case EmergencyType.fire:
        return loc.emergencyTypeDisaster;
      case EmergencyType.foodWater:
        return loc.emergencyTypeFoodWater;
      case EmergencyType.medical:
        return loc.emergencyTypeMedical;
      case EmergencyType.other:
        return loc.emergencyTypeOther;
    }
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
