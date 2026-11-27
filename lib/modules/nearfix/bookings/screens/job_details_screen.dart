import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../home/screens/provider_dashboard_screen.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../../quotations/models/demo_quote.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import 'new_requests_screen.dart';

/// Screen 04: Job Details (Provider Preview)
///
/// Displayed immediately after accepting a demo request or viewing job details:
/// - Circular back button with Tap Spotlight
/// - Centered "Job Details" heading
/// - Orange corner wave accent
/// - Dynamic status banner (Accepted, In Progress, Completed, Cancelled)
/// - Selected request's service icon/image, name, and category
/// - Requested Time, Service Area, and Customer Note
/// - Before Confirmation: Locked location notice with lock icon
/// - After Confirmation: Customer Location card (Map preview, full address, landmark, Get Directions, Contact Customer)
/// - Dynamic quote / status card
/// - Action button: "Done" navigating directly to Provider Home Dashboard
class JobDetailsScreen extends StatefulWidget {
  final DemoRequest request;
  final BookingModel? booking;
  final bool? isAuthorizedProvider;
  final bool? isSimulatedDirections;

  const JobDetailsScreen({
    super.key,
    required this.request,
    this.booking,
    this.isAuthorizedProvider,
    this.isSimulatedDirections,
  });

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen> {
  @override
  void initState() {
    super.initState();
    final effectiveBooking = widget.booking ??
        BookingRepository.getBookingById(widget.request.effectiveId);

    if (effectiveBooking == null ||
        (effectiveBooking.status != BookingStatus.completed &&
            effectiveBooking.status != BookingStatus.cancelled &&
            effectiveBooking.status != BookingStatus.inProgress)) {
      NewRequestsScreen.acceptedRequestIds.add(widget.request.effectiveId);
      BookingRepository.confirmRequestBooking(widget.request);
    }
  }

  static String _formatCurrency(num amount) {
    final int intVal = amount.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleDone(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: (_) => const ProviderDashboardScreen(),
      ),
      (route) => false,
    );
  }

  bool _isBeforeConfirmation({
    required BookingStatus bookingStatus,
    required bool isQuoteSent,
    required BookingModel? effectiveBooking,
    required DemoRequest request,
  }) {
    // Completed or in-progress bookings are already past confirmation
    if (bookingStatus == BookingStatus.completed ||
        bookingStatus == BookingStatus.inProgress) {
      return false;
    }

    // Cancelled bookings are handled separately by _buildCustomerLocationSection
    if (bookingStatus == BookingStatus.cancelled) {
      return false;
    }

    final draft = DemoQuoteStore.getDraft(request.effectiveId);

    // If quotation was explicitly rejected by the customer, work cannot proceed and location remains restricted
    if (draft != null && draft.quoteStatus == DemoQuoteStatus.rejected) {
      return true;
    }

    // After the request becomes an authorized confirmed booking and appears in Active Jobs,
    // the assigned Provider can access the booking-specific customer location.
    // Quotation approval remains separate from booking confirmation.
    if (widget.booking != null &&
        widget.booking!.status == BookingStatus.confirmed &&
        widget.booking!.requestStatus == BookingRequestStatus.accepted) {
      return false;
    }

    // If booking is pending confirmation or request is not yet an authorized confirmed booking, location remains locked
    if (bookingStatus == BookingStatus.pendingConfirmation ||
        widget.booking == null ||
        !request.isAccepted) {
      return true;
    }

    return false;
  }

  bool _isAuthorized(BookingModel? booking) {
    if (widget.isAuthorizedProvider != null) {
      return widget.isAuthorizedProvider!;
    }
    if (booking == null) return true;
    if (booking.isLocationAuthorized == false &&
        booking.isContactAuthorized == false &&
        booking.status != BookingStatus.cancelled) {
      return false;
    }
    return true;
  }

  Future<void> _handleGetDirections(
    BuildContext context,
    BookingModel? booking,
    DemoRequest request,
    NearFixLocalizations l10n,
  ) async {
    final String? address = booking?.fullAddress ?? request.fullAddress;
    final double? lat = booking?.latitude ?? request.latitude;
    final double? lng = booking?.longitude ?? request.longitude;
    final String area = booking?.location ?? request.location;

    // To ensure the navigation destination matches the displayed service address exactly
    // and prevent inconsistent or approximate demo coordinates from resolving to a different street,
    // prefer the verified authorized booking-specific address when available.
    String destination;
    if (address != null && address.trim().isNotEmpty) {
      destination = Uri.encodeComponent(address.trim());
    } else if (lat != null && lng != null) {
      destination = '$lat,$lng';
    } else if (area.trim().isNotEmpty) {
      final cleanArea = area.split(' - ').first.trim();
      destination = Uri.encodeComponent(cleanArea);
    } else {
      _showFeedback(context, l10n.errLocationUnavailable);
      return;
    }

    final Uri mapsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destination',
    );

    try {
      final bool launched = await launchUrl(
        mapsUrl,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(mapsUrl);
      }
    } catch (_) {
      if (context.mounted) {
        _showFeedback(context, 'Unable to open Google Maps directions.');
      }
    }
  }

  Future<void> _handleContactCustomer(
    BuildContext context,
    BookingModel? booking,
    DemoRequest request,
    NearFixLocalizations l10n,
  ) async {
    final bool authorized = _isAuthorized(booking);
    if (!authorized) {
      _showFeedback(context, l10n.unauthorizedAccess);
      return;
    }

    final bool isContactAuth =
        booking?.isContactAuthorized ?? request.isContactAuthorized;
    if (!isContactAuth) {
      _showFeedback(context, 'Customer contact is not authorized for this booking.');
      return;
    }

    final phone = booking?.customerPhone ?? request.customerPhone;
    final name = booking?.customerName ?? request.customerName ?? 'Customer';

    if (phone == null || phone.trim().isEmpty) {
      _showFeedback(context, l10n.errContactUnavailable);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _buildContactBottomSheet(ctx, name, phone, l10n),
    );
  }

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: NearFixPalette.navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildContactBottomSheet(
    BuildContext context,
    String name,
    String phone,
    NearFixLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: const BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: NearFixPalette.peachCream,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.phone_rounded,
                    color: NearFixPalette.vividOrange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.contactCustomer,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: NearFixPalette.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: NearFixPalette.slate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.phone_android_rounded,
                    size: 20,
                    color: NearFixPalette.slate,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      phone,
                      key: const Key('customer_phone_display'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.navy,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                key: const Key('call_customer_phone_button'),
                onPressed: () async {
                  Navigator.of(context).pop();
                  final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
                  final Uri telUri = Uri(scheme: 'tel', path: clean);
                  try {
                    await launchUrl(telUri);
                  } catch (_) {}
                },
                icon: const Icon(Icons.call_rounded, color: Colors.white, size: 20),
                label: Text(
                  'Call $phone',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: NearFixPalette.vividOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    final draft = DemoQuoteStore.getDraft(widget.request.effectiveId);
    final bool isQuoteSent = draft != null && draft.isSent;
    final effectiveBooking = widget.booking ??
        BookingRepository.getBookingById(widget.request.effectiveId);
    final bookingStatus = effectiveBooking?.status ??
        (widget.request.isAccepted
            ? BookingStatus.confirmed
            : BookingStatus.pendingConfirmation);

    final bool isBeforeConfirmation = _isBeforeConfirmation(
      bookingStatus: bookingStatus,
      isQuoteSent: isQuoteSent,
      effectiveBooking: effectiveBooking,
      request: widget.request,
    );

    final bool isAuthorized = _isAuthorized(effectiveBooking);

    Color bannerBg;
    Color bannerIconBg;
    IconData bannerIcon;
    Color bannerTextColor;
    String bannerText;

    if (bookingStatus == BookingStatus.completed) {
      bannerBg = const Color(0xFFE8F7ED);
      bannerIconBg = const Color(0xFF16A34A);
      bannerIcon = Icons.task_alt_rounded;
      bannerTextColor = const Color(0xFF166534);
      bannerText = l10n.statusCompleted;
    } else if (bookingStatus == BookingStatus.cancelled) {
      bannerBg = const Color(0xFFFEF2F2);
      bannerIconBg = const Color(0xFFDC2626);
      bannerIcon = Icons.cancel_outlined;
      bannerTextColor = const Color(0xFF991B1B);
      bannerText = l10n.statusCancelled;
    } else if (bookingStatus == BookingStatus.inProgress) {
      bannerBg = const Color(0xFFEFF6FF);
      bannerIconBg = const Color(0xFF2563EB);
      bannerIcon = Icons.hourglass_top_rounded;
      bannerTextColor = const Color(0xFF1E40AF);
      bannerText = l10n.statusInProgress;
    } else {
      bannerBg = const Color(0xFFE8F7ED);
      bannerIconBg = const Color(0xFF16A34A);
      bannerIcon = Icons.check_rounded;
      bannerTextColor = const Color(0xFF166534);
      bannerText = l10n.jobAccepted;
    }

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Stack(
          children: [
            const Positioned(
              top: 0,
              right: 0,
              width: 180,
              height: 120,
              child: CustomPaint(
                painter: _JobCornerWavePainter(),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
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
                            onTap: () => _handleBack(context),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: NearFixPalette.vividOrange
                                      .withValues(alpha: 0.6),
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
                              l10n.jobDetails,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: NearFixPalette.navy,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: bannerBg,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: bannerIconBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        bannerIcon,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    bannerText,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: bannerTextColor,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: NearFixPalette.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: NearFixPalette.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: NearFixPalette.peachCream,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.asset(
                                    widget.request.service3DAssetPath,
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) => Center(
                                      child: Icon(
                                        widget.request.icon ??
                                            Icons.build_rounded,
                                        color: NearFixPalette.vividOrange,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Container(
                                  width: 1.5,
                                  height: 42,
                                  color: const Color(0xFFE2E8F0),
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
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: NearFixPalette.navy,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        widget.request.service,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: NearFixPalette.slate,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: NearFixPalette.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: NearFixPalette.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.peachCream,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.calendar_today_rounded,
                                          color: NearFixPalette.vividOrange,
                                          size: 22,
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
                                            l10n.requestedTime,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                              color: NearFixPalette.navy,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            widget.request.time
                                                .replaceAll(';', ','),
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: NearFixPalette.slate,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.peachCream,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.location_on_rounded,
                                          color: NearFixPalette.vividOrange,
                                          size: 22,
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
                                            l10n.serviceArea,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                              color: NearFixPalette.navy,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            widget.request.location,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: NearFixPalette.slate,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.peachCream,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          color: NearFixPalette.vividOrange,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        l10n.customerNote,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: NearFixPalette.navy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF6EE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    widget.request.description,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: NearFixPalette.navy,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildCustomerLocationSection(
                            context: context,
                            isBeforeConfirmation: isBeforeConfirmation,
                            isAuthorized: isAuthorized,
                            bookingStatus: bookingStatus,
                            booking: effectiveBooking,
                            request: widget.request,
                            l10n: l10n,
                          ),
                          if (bookingStatus == BookingStatus.completed)
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 8,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFBBF7D0),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.task_alt_rounded,
                                        color: Color(0xFF16A34A),
                                        size: 24,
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
                                          l10n.statusCompleted,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            color: NearFixPalette.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        const Text(
                                          'Service completed successfully.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: NearFixPalette.slate,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (bookingStatus == BookingStatus.cancelled)
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 8,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFFECACA),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.cancel_outlined,
                                        color: Color(0xFFDC2626),
                                        size: 24,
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
                                          l10n.statusCancelled,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            color: NearFixPalette.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          effectiveBooking?.cancellationReason ??
                                              'Service request was cancelled.',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: NearFixPalette.slate,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (isQuoteSent)
                            Builder(
                              builder: (context) {
                                final isApproved = draft.quoteStatus ==
                                        DemoQuoteStatus.approved ||
                                    (effectiveBooking?.isQuoteApproved ?? false);
                                final isRejected = draft.quoteStatus ==
                                    DemoQuoteStatus.rejected;

                                if (isRejected) {
                                  return Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 8,
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFFECACA),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: Color(0xFFFEE2E2),
                                            borderRadius:
                                                BorderRadius.all(Radius.circular(12)),
                                          ),
                                          child: Center(
                                            child: Icon(
                                              Icons.cancel_outlined,
                                              color: Color(0xFFDC2626),
                                              size: 24,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Quotation Declined',
                                                style: TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: NearFixPalette.navy,
                                                ),
                                              ),
                                              SizedBox(height: 3),
                                              Text(
                                                'The customer declined this quotation. Work cannot proceed.',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: NearFixPalette.slate,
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

                                if (isApproved) {
                                  return Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 8,
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0FDF4),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFBBF7D0),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFDCFCE7),
                                            borderRadius:
                                                BorderRadius.all(Radius.circular(12)),
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.task_alt_rounded,
                                              color: Color(0xFF16A34A),
                                              size: 24,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Quote Approved',
                                                style: TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: NearFixPalette.navy,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                'Simulated customer approval for LKR ${_formatCurrency(draft.total)}.',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: NearFixPalette.slate,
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

                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 8,
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF3E6),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFFED7AA),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: NearFixPalette.peachCream,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.schedule_rounded,
                                            color: NearFixPalette.vividOrange,
                                            size: 24,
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
                                              l10n.awaitingCustomerApproval,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                color: NearFixPalette.navy,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            const Text(
                                              'Quote sent • Awaiting customer approval before starting work.',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: NearFixPalette.slate,
                                                height: 1.35,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            child: NearFixTapSpotlightTarget(
                              borderRadius: 16,
                              isNavigation: true,
                              onTap: () => _handleDone(context),
                              child: Container(
                                width: double.infinity,
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      NearFixPalette.vividOrange,
                                      NearFixPalette.gold,
                                    ],
                                  ),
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
                                child: Center(
                                  child: Text(
                                    l10n.done,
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
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerLocationSection({
    required BuildContext context,
    required bool isBeforeConfirmation,
    required bool isAuthorized,
    required BookingStatus bookingStatus,
    required BookingModel? booking,
    required DemoRequest request,
    required NearFixLocalizations l10n,
  }) {
    if (isBeforeConfirmation) {
      return Container(
        key: const Key('customer_location_locked_card'),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFFED7AA),
            width: 1,
          ),
          boxShadow: NearFixPalette.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFFFEDD5),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.lock_rounded,
                  color: Color(0xFFEA580C),
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                l10n.locationLockedBeforeConfirmation,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF9A3412),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (bookingStatus == BookingStatus.cancelled) {
      return Container(
        key: const Key('customer_location_cancelled_card'),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFFECACA),
            width: 1,
          ),
          boxShadow: NearFixPalette.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.lock_rounded,
                  color: Color(0xFFDC2626),
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                l10n.cancelledAccessRestricted,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF991B1B),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!isAuthorized) {
      return Container(
        key: const Key('customer_location_unauthorized_card'),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFFECACA),
            width: 1,
          ),
          boxShadow: NearFixPalette.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.gpp_bad_rounded,
                  color: Color(0xFFDC2626),
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                l10n.unauthorizedAccess,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF991B1B),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final String fullAddress = booking?.fullAddress ??
        request.fullAddress ??
        '${request.location.split('-').first.trim()}, Sri Lanka';
    final String? landmark = booking?.landmark ?? request.landmark;
    final String customerName =
        booking?.customerName ?? request.customerName ?? 'Customer';

    return Container(
      key: const Key('customer_location_card'),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: NearFixPalette.peachCream,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.location_on_rounded,
                    color: NearFixPalette.vividOrange,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.customerLocation,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            key: const Key('customer_location_map_preview'),
            height: 155,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CustomerMapPainter(),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: NearFixPalette.navy,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2A000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          customerName,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: NearFixPalette.vividOrange,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x40E85A1C),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.home_work_outlined,
                  size: 18,
                  color: NearFixPalette.vividOrange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.fullAddressLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: NearFixPalette.slate,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fullAddress,
                      key: const Key('customer_full_address'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.navy,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (landmark != null && landmark.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.near_me_outlined,
                  size: 16,
                  color: NearFixPalette.slate,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.landmarkLabel}: $landmark',
                    key: const Key('customer_landmark'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: NearFixPalette.slate,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 360;
              if (isNarrow) {
                return Column(
                  children: [
                    _buildDirectionsBtn(context, booking, request, l10n),
                    const SizedBox(height: 10),
                    _buildContactBtn(context, booking, request, l10n),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: _buildDirectionsBtn(context, booking, request, l10n),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildContactBtn(context, booking, request, l10n),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDirectionsBtn(
    BuildContext context,
    BookingModel? booking,
    DemoRequest request,
    NearFixLocalizations l10n,
  ) {
    return Semantics(
      button: true,
      label: l10n.getDirections,
      child: GestureDetector(
        key: const Key('get_directions_button'),
        onTap: () => _handleGetDirections(
          context,
          booking,
          request,
          l10n,
        ),
        child: Container(
          width: double.infinity,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                NearFixPalette.vividOrange,
                NearFixPalette.gold,
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: NearFixPalette.vividOrange.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.directions_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.getDirections,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactBtn(
    BuildContext context,
    BookingModel? booking,
    DemoRequest request,
    NearFixLocalizations l10n,
  ) {
    return Semantics(
      button: true,
      label: l10n.contactCustomer,
      child: GestureDetector(
        key: const Key('contact_customer_button'),
        onTap: () => _handleContactCustomer(
          context,
          booking,
          request,
          l10n,
        ),
        child: Container(
          width: double.infinity,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: NearFixPalette.vividOrange,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.phone_rounded,
                color: NearFixPalette.vividOrange,
                size: 18,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.contactCustomer,
                    style: const TextStyle(
                      color: NearFixPalette.vividOrange,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final parkPaint = Paint()..color = const Color(0xFFDCFCE7);
    final parkPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.35, 0)
      ..lineTo(size.width * 0.20, size.height * 0.45)
      ..lineTo(0, size.height * 0.35)
      ..close();
    canvas.drawPath(parkPath, parkPaint);

    final lakePaint = Paint()..color = const Color(0xFFE0F2FE);
    final lakePath = Path()
      ..moveTo(size.width * 0.75, size.height)
      ..lineTo(size.width, size.height * 0.65)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(lakePath, lakePaint);

    final roadBorderPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final roadSurfacePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;

    final mainRoad = Path()
      ..moveTo(-10, size.height * 0.30)
      ..lineTo(size.width * 0.50, size.height * 0.50)
      ..lineTo(size.width + 10, size.height * 0.70);
    canvas.drawPath(mainRoad, roadBorderPaint);
    canvas.drawPath(mainRoad, roadSurfacePaint);

    final crossRoad = Path()
      ..moveTo(size.width * 0.50, -10)
      ..lineTo(size.width * 0.50, size.height + 10);
    canvas.drawPath(crossRoad, roadBorderPaint);
    canvas.drawPath(crossRoad, roadSurfacePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _JobCornerWavePainter extends CustomPainter {
  const _JobCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x33FEBA35),
          Color(0x18FE5800),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.3, 0)
      ..cubicTo(
        size.width * 0.5,
        size.height * 0.4,
        size.width * 0.6,
        size.height * 0.8,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
