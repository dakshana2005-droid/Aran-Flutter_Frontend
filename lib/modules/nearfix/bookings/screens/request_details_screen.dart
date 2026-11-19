import 'package:flutter/material.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import 'job_details_screen.dart';
import 'new_requests_screen.dart';

/// Screen 03: Request Details (Provider Preview)
///
/// Displays full details for a selected customer request:
/// - Circular in-app back button with Tap Spotlight
/// - Service header with matching asset/icon, title, category, and urgency badge
/// - Location, scheduled time, and customer request notes
/// - Action buttons: "Accept Request" (primary orange) and "Decline"
/// - Preview notices for unbuilt Accept / Decline actions
class RequestDetailsScreen extends StatefulWidget {
  final DemoRequest request;
  final VoidCallback? onDeclineConfirmed;
  final VoidCallback? onAcceptConfirmed;

  const RequestDetailsScreen({
    super.key,
    required this.request,
    this.onDeclineConfirmed,
    this.onAcceptConfirmed,
  });

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  bool _isAccepting = false;

  void _showActionNotice(String actionName) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NearFixPalette.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          '$actionName for "${widget.request.title}": Not available in this preview',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleAcceptRequest() async {
    if (_isAccepting) return;

    final bool? confirmed = await _showAcceptDialog();
    if (confirmed != true || !mounted) return;

    setState(() {
      _isAccepting = true;
    });

    try {
      _showActionNotice('Accept Request');
      widget.onAcceptConfirmed?.call();
      NewRequestsScreen.acceptedRequestIds.add(widget.request.effectiveId);

      if (!mounted) return;
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(
          builder: (_) => JobDetailsScreen(
            request: widget.request.copyWith(isAccepted: true),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: NearFixPalette.deepOrange,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            content: Text(
              'Failed to accept request: $e',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAccepting = false;
        });
      }
    }
  }

  Future<bool?> _showAcceptDialog() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: NearFixTapSpotlight(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33161B35),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pale green circular tile with check icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8F7ED),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: Color(0xFF16A34A),
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Dark navy "Accept this request?" heading
                  const Text(
                    'Accept this request?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  // Dynamic message inserting the selected request's service name
                  Text(
                    'Are you sure you want to accept the ${widget.request.title} request?',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Responsive Action Buttons: Outlined Cancel & Solid Orange Accept
                  Row(
                    children: [
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          borderRadius: 16,
                          isNavigation: true,
                          onTap: () {
                            Navigator.of(dialogContext).pop(false);
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Cancel',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: NearFixPalette.slate,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          borderRadius: 16,
                          isNavigation: true,
                          onTap: () {
                            Navigator.of(dialogContext).pop(true);
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: NearFixPalette.vividOrange,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: NearFixPalette.vividOrange
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Accept',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showDeclineDialog() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: NearFixTapSpotlight(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33161B35),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pale orange circular tile with orange warning icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: NearFixPalette.peachCream,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: NearFixPalette.vividOrange,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Dark navy "Decline Request?" heading
                  const Text(
                    'Decline Request?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  // Dynamic message inserting the selected request's service name
                  Text(
                    'Are you sure you want to decline the ${widget.request.title} request?',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Responsive Action Buttons: Outlined Cancel & Solid Orange Decline Request
                  Row(
                    children: [
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          borderRadius: 16,
                          isNavigation: true,
                          onTap: () {
                            Navigator.of(dialogContext).pop(false);
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Cancel',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: NearFixPalette.slate,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          borderRadius: 16,
                          isNavigation: true,
                          onTap: () {
                            Navigator.of(dialogContext).pop(true);
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: NearFixPalette.vividOrange,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: NearFixPalette.vividOrange
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Decline Request',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      widget.onDeclineConfirmed?.call();
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar: Circular Back Button & Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: [
                    Semantics(
                      label: 'Back',
                      button: true,
                      child: NearFixTapSpotlightTarget(
                        isCircle: true,
                        isNavigation: true,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: NearFixPalette.vividOrange.withValues(alpha: 0.6),
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: NearFixPalette.navy,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Request Details',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: NearFixPalette.navy,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 40), // Balance back button
                  ],
                ),
              ),

              // Scrollable Request Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Main Detail Card
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: NearFixPalette.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: NearFixPalette.cardShadow,
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Service Info Row: Thumbnail + Title & Category + Urgency Badge
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: NearFixPalette.peachCream,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: widget.request.assetPath != null
                                        ? Image.asset(
                                            widget.request.assetPath!,
                                            width: 26,
                                            height: 26,
                                            fit: BoxFit.contain,
                                            errorBuilder:
                                                (context, error, stackTrace) =>
                                                    Icon(
                                              widget.request.icon ??
                                                  Icons.build_rounded,
                                              size: 24,
                                              color:
                                                  NearFixPalette.vividOrange,
                                            ),
                                          )
                                        : Icon(
                                            widget.request.icon ??
                                                Icons.build_rounded,
                                            size: 24,
                                            color:
                                                NearFixPalette.vividOrange,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.request.title,
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w900,
                                          color: NearFixPalette.navy,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        widget.request.service,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: NearFixPalette.slate,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: widget.request.badgeBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    widget.request.badge,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: widget.request.badgeColor,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),
                            Container(
                                height: 1, color: const Color(0xFFF1F5F9)),
                            const SizedBox(height: 18),

                            // Location Section
                            _buildSectionHeader(
                              icon: Icons.location_on_outlined,
                              label: 'Location',
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 32),
                              child: Text(
                                widget.request.location,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: NearFixPalette.navy,
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),
                            Container(
                                height: 1, color: const Color(0xFFF1F5F9)),
                            const SizedBox(height: 18),

                            // Scheduled Time Section
                            _buildSectionHeader(
                              icon: Icons.access_time_rounded,
                              label: 'Requested Time',
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 32),
                              child: Text(
                                widget.request.time,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: NearFixPalette.navy,
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),
                            Container(
                                height: 1, color: const Color(0xFFF1F5F9)),
                            const SizedBox(height: 18),

                            // Customer Request Notes Section
                            _buildSectionHeader(
                              icon: Icons.notes_rounded,
                              label: 'Customer Request Notes',
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: NearFixPalette.cream,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                widget.request.description,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: NearFixPalette.navy,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Action Buttons: Accept Request (Primary Orange) & Decline
                      NearFixTapSpotlightTarget(
                        borderRadius: 16,
                        isNavigation: true,
                        onTap: _isAccepting ? null : _handleAcceptRequest,
                        child: Container(
                          width: double.infinity,
                          height: 52,
                          decoration: BoxDecoration(
                            color: NearFixPalette.vividOrange,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: NearFixPalette.vividOrange
                                    .withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Text(
                              'Accept Request',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      NearFixTapSpotlightTarget(
                        borderRadius: 16,
                        isNavigation: true,
                        onTap: _showDeclineDialog,
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFCBD5E1),
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              'Decline',
                              style: TextStyle(
                                color: NearFixPalette.slate,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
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
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String label,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: NearFixPalette.vividOrange,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: NearFixPalette.slate,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
  }
}
