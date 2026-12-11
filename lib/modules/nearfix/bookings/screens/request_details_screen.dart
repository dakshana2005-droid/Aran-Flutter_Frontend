import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../home/screens/availability_screen.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../repositories/booking_repository.dart';
import '../widgets/booking_response_dialogs.dart';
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

  Future<void> _handleAcceptRequest() async {
    if (_isAccepting) return;

    final providerId = widget.request.providerId ?? 'ravi_ac_01';

    // Enforce one-active-booking restriction and manual availability before showing dialog
    if (BookingRepository.isDemoMode &&
        BookingRepository.hasActiveBookingForProvider(providerId)) {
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
          content: const Text(
            'You already have an active booking. Complete it before accepting another.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (BookingRepository.isDemoMode && DemoAvailabilityStore.isUnavailable) {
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
          content: const Text(
            'You are currently set to Unavailable. Enable availability to accept requests.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    final bool? confirmed = await _showAcceptDialog();
    if (confirmed != true || !mounted) return;

    // Revalidate provider availability and active booking restriction before accepting
    if (BookingRepository.isDemoMode && DemoAvailabilityStore.isUnavailable) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: NearFixPalette.navy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: const Text(
            'You are currently set to Unavailable. Enable availability to accept requests.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (BookingRepository.isDemoMode &&
        BookingRepository.hasActiveBookingForProvider(providerId)) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: NearFixPalette.deepOrange,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: const Text(
            'You already have an active booking. Complete or cancel it before accepting another request.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      _isAccepting = true;
    });

    try {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container != null) {
        final providerApi = container.read(
          nearFixProviderApiRepositoryProvider,
        );
        final result = await providerApi.acceptBooking(
          widget.request.effectiveId,
        );
        if (result['bookingId']?.toString() != widget.request.effectiveId &&
            result['bookingId']?.toString().isNotEmpty == true) {
          throw StateError('Backend acceptance returned a different booking.');
        }
      } else if (kReleaseMode) {
        throw StateError('Live provider session is unavailable.');
      }
      if (BookingRepository.isDemoMode) {
        BookingRepository.confirmRequestBooking(
          widget.request,
          isDirectCharge: true,
        );
      }
      NewRequestsScreen.acceptedRequestIds.add(widget.request.effectiveId);
      widget.onAcceptConfirmed?.call();

      if (!mounted) return;
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(
          builder: (_) => JobDetailsScreen(
            request: widget.request.copyWith(isAccepted: true),
            isPostAcceptance: true,
          ),
        ),
      );
    } on StateError catch (e) {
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
              NearFixLocalizations.of(context).customerText(e.message),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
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
    final l10n = NearFixLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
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
                  Text(
                    l10n.acceptConfirmTitle,
                    style: const TextStyle(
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
                    l10n.acceptConfirmMessage(widget.request.title),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  // Two-hour cancellation & one-active-booking policy notices
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFED7AA),
                        width: 1,
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 16,
                              color: NearFixPalette.vividOrange,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'You can cancel this booking directly within 2 hours of acceptance.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF9A3412),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: NearFixPalette.vividOrange,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'You cannot accept another booking until this service is completed or cancelled.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF9A3412),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l10n.cancel,
                                  style: const TextStyle(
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
                                  color: NearFixPalette.vividOrange.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l10n.accept,
                                  style: const TextStyle(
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
    final l10n = NearFixLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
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
                  Text(
                    l10n.declineConfirmTitle,
                    style: const TextStyle(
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
                    l10n.declineConfirmMessage(widget.request.title),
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
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l10n.cancel,
                                  style: const TextStyle(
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
                                  color: NearFixPalette.vividOrange.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l10n.declineRequest,
                                  style: const TextStyle(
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
      final booking = BookingRepository.getBookingById(
        widget.request.effectiveId,
      );
      if (booking != null &&
          !BookingRepository.simulateProviderDecline(booking.id)) {
        return;
      }
      widget.onDeclineConfirmed?.call();
      NewRequestsScreen.declinedRequestIds.add(widget.request.effectiveId);
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar: Circular Back Button & Title
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Semantics(
                      label: l10n.back,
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
                              color: NearFixPalette.vividOrange.withValues(
                                alpha: 0.6,
                              ),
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
                    Expanded(
                      child: Center(
                        child: Text(
                          l10n.requestDetails,
                          style: const TextStyle(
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
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.asset(
                                    widget.request.service3DAssetPath,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) => Center(
                                          child: Icon(
                                            widget.request.icon ??
                                                Icons.build_rounded,
                                            size: 24,
                                            color: NearFixPalette.vividOrange,
                                          ),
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
                                    horizontal: 14,
                                    vertical: 5,
                                  ),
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
                              height: 1,
                              color: const Color(0xFFF1F5F9),
                            ),
                            const SizedBox(height: 18),

                            // Location Section
                            _buildSectionHeader(
                              icon: Icons.location_on_outlined,
                              label: l10n.location,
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
                              height: 1,
                              color: const Color(0xFFF1F5F9),
                            ),
                            const SizedBox(height: 18),

                            // Scheduled Time Section
                            _buildSectionHeader(
                              icon: Icons.access_time_rounded,
                              label: l10n.requestedTime,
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
                              height: 1,
                              color: const Color(0xFFF1F5F9),
                            ),
                            const SizedBox(height: 18),

                            // Customer Request Notes Section
                            _buildSectionHeader(
                              icon: Icons.notes_rounded,
                              label: l10n.customerRequestNotes,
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

                      // Action Buttons: Accept Request (Primary Orange when available; greyed when busy or unavailable) & Decline
                      AnimatedBuilder(
                        animation: Listenable.merge([
                          BookingRepository.bookingsNotifier,
                          DemoAvailabilityStore.notifier,
                        ]),
                        builder: (context, _) {
                          final booking = BookingRepository.getBookingById(
                            widget.request.effectiveId,
                          );
                          if (booking != null &&
                              booking.isCancelledDeclinedOrExpired) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                l10n.customerText(booking.outcomeTitle),
                              ),
                              subtitle: Text(
                                l10n.customerText(booking.outcomeDescription),
                              ),
                            );
                          }
                          final providerId =
                              widget.request.providerId ?? 'ravi_ac_01';
                          final hasActive = BookingRepository.isDemoMode &&
                              BookingRepository.hasActiveBookingForProvider(
                                providerId,
                              );
                          final isUnavailable =
                              DemoAvailabilityStore.isUnavailable;
                          final isDisabled = hasActive || isUnavailable;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (booking != null &&
                                  booking.isAwaitingAcceptance) ...[
                                Text(
                                  l10n.customerText(
                                    'Demo Mode: Booking request simulated',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                BookingCountdownWidget(
                                  booking: booking,
                                  compact: true,
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (isDisabled)
                                // Busy / Unavailable banner shown above the disabled Accept button
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: hasActive
                                        ? const Color(0xFFFFF3E6)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: hasActive
                                          ? const Color(0xFFFED7AA)
                                          : const Color(0xFFCBD5E1),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: hasActive
                                              ? NearFixPalette.peachCream
                                              : const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            hasActive
                                                ? Icons.lock_rounded
                                                : Icons
                                                      .pause_circle_outline_rounded,
                                            color: hasActive
                                                ? NearFixPalette.vividOrange
                                                : const Color(0xFF64748B),
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          hasActive
                                              ? 'Complete your active booking first before accepting another request.'
                                              : 'You are currently Unavailable. Enable availability in your schedule settings to accept requests.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: hasActive
                                                ? const Color(0xFF9A3412)
                                                : const Color(0xFF475569),
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              NearFixTapSpotlightTarget(
                                borderRadius: 16,
                                isNavigation: !isDisabled,
                                onTap: (isDisabled || _isAccepting)
                                    ? null
                                    : _handleAcceptRequest,
                                child: Container(
                                  width: double.infinity,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: isDisabled
                                        ? const Color(0xFFCBD5E1)
                                        : NearFixPalette.vividOrange,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: isDisabled
                                        ? null
                                        : [
                                            BoxShadow(
                                              color: NearFixPalette.vividOrange
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      l10n.acceptRequest,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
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
                          child: Center(
                            child: Text(
                              l10n.decline,
                              style: const TextStyle(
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

  Widget _buildSectionHeader({required IconData icon, required String label}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: NearFixPalette.vividOrange),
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
