import 'package:flutter/material.dart';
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
/// - Dynamic quote / status card
/// - Action button: "Done" navigating directly to Provider Home Dashboard
class JobDetailsScreen extends StatefulWidget {
  final DemoRequest request;
  final BookingModel? booking;

  const JobDetailsScreen({
    super.key,
    required this.request,
    this.booking,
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
            // Top-right subtle decorative wave accent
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
                  // Top Bar: Circular Back Button & Centered Title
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

                  // Scrollable Body Content
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Status Banner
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

                          // 2. Service Summary Card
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

                          // 3. Job Details Card (Requested Time, Service Area, Customer Note)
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
                                // Requested Time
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
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                ),

                                // Service Area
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
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                ),

                                // Customer Note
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
                                    Text(
                                      l10n.customerNote,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: NearFixPalette.navy,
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

                          // 4. Quote / Job Status Card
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
                          else
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 8,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isQuoteSent
                                    ? const Color(0xFFFFF3E6)
                                    : const Color(0xFFF0F6FE),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isQuoteSent
                                      ? const Color(0xFFFED7AA)
                                      : const Color(0xFFBAE6FD),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: isQuoteSent
                                          ? NearFixPalette.peachCream
                                          : const Color(0xFFE0F2FE),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: Icon(
                                        isQuoteSent
                                            ? Icons.schedule_rounded
                                            : Icons.article_outlined,
                                        color: isQuoteSent
                                            ? NearFixPalette.vividOrange
                                            : const Color(0xFF0284C7),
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
                                          isQuoteSent
                                              ? l10n.awaitingCustomerApproval
                                              : l10n.quoteNotSent,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            color: NearFixPalette.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          isQuoteSent
                                              ? 'Quote sent • Awaiting customer approval before starting work.'
                                              : 'Start work after the customer approves your quote.',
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
                            ),

                          // 5. Action Button: Done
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
