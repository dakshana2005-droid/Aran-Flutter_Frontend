import 'package:aran/l10n/nearfix_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../utils/booking_schedule_utils.dart';

/// Shows a NearFix dialog styled with the official design system:
/// - White rounded dialog card (radius 24)
/// - Soft shadow
/// - Responsive max-width constraint for desktop and mobile without overflow
Future<T?> showNearFixDialog<T>({
  required BuildContext context,
  required Widget child,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: child,
        ),
      );
    },
  );
}

/// Live countdown timer widget that recalculates remaining duration
/// every second using the stored requestExpiryTimestamp.
class BookingCountdownWidget extends StatefulWidget {
  const BookingCountdownWidget({
    super.key,
    required this.booking,
    this.compact = false,
  });

  final BookingModel booking;
  final bool compact;

  @override
  State<BookingCountdownWidget> createState() => _BookingCountdownWidgetState();
}

class _BookingCountdownWidgetState extends State<BookingCountdownWidget> {
  Timer? _timer;
  StreamSubscription<BookingResponseEvent>? _responseSubscription;
  BookingModel? _responseBooking;

  BookingModel get _booking => _responseBooking ?? widget.booking;

  @override
  void initState() {
    super.initState();
    _responseSubscription = BookingRepository.responseStream.listen((event) {
      if (!mounted || event.booking.id != widget.booking.id) return;
      _timer?.cancel();
      setState(() => _responseBooking = event.booking);
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_booking.isAwaitingAcceptance) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_booking.remainingResponseTime() == Duration.zero) {
        _timer?.cancel();
        BookingRepository.checkAndExpireRequests();
      }
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant BookingCountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.booking.id != widget.booking.id ||
        oldWidget.booking.requestStatus != widget.booking.requestStatus ||
        oldWidget.booking.requestExpiryTimestamp !=
            widget.booking.requestExpiryTimestamp) {
      _responseBooking = null;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _responseSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = BookingClock.now();
    final remainingStr = _booking.formatRemainingResponseTime(now);
    final fraction = _booking.responseTimeProgressFraction(now);

    if (widget.compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.timer_outlined,
            size: 14,
            color: Color(0xFFD97706),
          ),
          const SizedBox(width: 4),
          Text(
            remainingStr,
            key: ValueKey('countdown_timer_compact_${widget.booking.id}'),
            style: const TextStyle(
              color: Color(0xFF92400E),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 15,
                    color: Color(0xFFD97706),
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: NearFixCustomerText(
                      'Response Deadline:',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              remainingStr,
              key: const ValueKey('countdown_timer_text'),
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 5,
            backgroundColor: const Color(0xFFFED7AA),
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryOrange),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// POPUP 1: REQUEST SENT SUCCESSFULLY
// =============================================================================
class RequestSentDialog extends StatelessWidget {
  const RequestSentDialog({
    super.key,
    required this.booking,
  });

  final BookingModel booking;

  void _onTrackBooking(BuildContext context) {
    Navigator.of(context).pop();
    if (GoRouter.maybeOf(context) != null) {
      context.go('/nearfix/bookings?tab=pending');
    } else {
      Navigator.of(context).pushNamed('/nearfix/bookings');
    }
  }

  void _onBackHome(BuildContext context) {
    Navigator.of(context).pop();
    if (GoRouter.maybeOf(context) != null) {
      context.go('/nearfix/home');
    } else {
      Navigator.of(context).pushNamed('/nearfix/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;

    return Container(
      key: const ValueKey('request_sent_dialog'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Orange Success Icon Header
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF7ED),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.check_circle_rounded,
                color: AppTheme.primaryOrange,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Title & Description
          const NearFixCustomerText(
            'Request Sent Successfully!',
            key: ValueKey('request_sent_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          const NearFixCustomerText(
            'Your booking request has been submitted. The provider has up to 1 hour to respond.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),

          // Provider & Booking Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    NearFixProviderAvatar(
                      providerId: booking.providerId,
                      providerName: booking.providerName,
                      avatarAsset: booking.providerAvatar,
                      size: 44,
                      borderWidth: 1.5,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.providerName,
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  primaryService,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFF59E0B),
                                size: 14,
                              ),
                              const SizedBox(width: 2),
                              const Text(
                                '4.8',
                                style: TextStyle(
                                  color: Color(0xFF475569),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Booking ID & Status Row
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Booking ${booking.id}',
                      style: const TextStyle(
                        color: Color(0xFF475569),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const NearFixCustomerText(
                        'Awaiting Provider Acceptance',
                        style: TextStyle(
                          color: Color(0xFFD97706),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Live Remaining Response Time Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: BookingCountdownWidget(booking: booking),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Supporting message + Demo label
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: Color(0xFF94A3B8),
              ),
              const SizedBox(width: 5),
              const Flexible(
                child: NearFixCustomerText(
                  'You can check the booking status anytime in My Bookings.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const NearFixCustomerText(
                  'Demo',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Action Buttons: Track My Booking & Back to Home
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              key: const ValueKey('track_my_booking_button'),
              onPressed: () => _onTrackBooking(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Track My Booking',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: TextButton(
              key: const ValueKey('back_to_home_button'),
              onPressed: () => _onBackHome(context),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF475569),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Back to Home',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// POPUP 2: BOOKING ACCEPTED
// =============================================================================
class BookingAcceptedDialog extends StatelessWidget {
  const BookingAcceptedDialog({
    super.key,
    required this.booking,
  });

  final BookingModel booking;

  void _onViewSummary(BuildContext context) {
    Navigator.of(context).pop();
    BookingRepository.markResponsePopupShown(booking.id);
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/bookings/summary?id=${Uri.encodeComponent(booking.id)}',
        extra: booking,
      );
    } else {
      Navigator.of(context).pushNamed(
        '/nearfix/bookings/summary',
        arguments: booking,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;

    return Container(
      key: const ValueKey('booking_accepted_dialog'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Green Success Icon Header
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF16A34A),
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Title & Description
          const NearFixCustomerText(
            'Booking Accepted!',
            key: ValueKey('booking_accepted_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          const NearFixCustomerText(
            'Your provider has accepted your booking request.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),

          // Booking Details Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    NearFixProviderAvatar(
                      providerId: booking.providerId,
                      providerName: booking.providerName,
                      avatarAsset: booking.providerAvatar,
                      size: 44,
                      borderWidth: 1.5,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.providerName,
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            primaryService,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Color(0xFFE2E8F0), height: 1),
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const NearFixCustomerText(
                      'Booking Reference',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      booking.id,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const NearFixCustomerText(
                      'Scheduled Date & Time',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${booking.scheduledDate.day}/${booking.scheduledDate.month}/${booking.scheduledDate.year} • ${booking.timeSlot}',
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Primary Button: View Booking Summary
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              key: const ValueKey('view_booking_summary_button'),
              onPressed: () => _onViewSummary(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'View Booking Summary',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: TextButton(
              key: const ValueKey('accepted_close_button'),
              onPressed: () {
                BookingRepository.markResponsePopupShown(booking.id);
                Navigator.of(context).pop();
              },
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Close',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// POPUP 3: REQUEST DECLINED
// =============================================================================
class RequestDeclinedDialog extends StatelessWidget {
  const RequestDeclinedDialog({
    super.key,
    required this.booking,
  });

  final BookingModel booking;

  void _onChooseAnotherProvider(BuildContext context) {
    Navigator.of(context).pop();
    BookingRepository.markResponsePopupShown(booking.id);
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/providers/top?category=${Uri.encodeComponent(booking.category)}&location=${Uri.encodeComponent(booking.location)}',
      );
    }
  }

  void _onBackHome(BuildContext context) {
    Navigator.of(context).pop();
    BookingRepository.markResponsePopupShown(booking.id);
    if (GoRouter.maybeOf(context) != null) {
      context.go('/nearfix/home');
    } else {
      Navigator.of(context).pushNamed('/nearfix/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('request_declined_dialog'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Red Decline Icon Header
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFFEE2E2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.cancel_rounded,
                color: Color(0xFFDC2626),
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Title & Description
          const NearFixCustomerText(
            'Request Declined',
            key: ValueKey('request_declined_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          const NearFixCustomerText(
            'The provider is unable to accept your booking request.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),

          // Info Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    NearFixProviderAvatar(
                      providerId: booking.providerId,
                      providerName: booking.providerName,
                      avatarAsset: booking.providerAvatar,
                      size: 40,
                      borderWidth: 1.5,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.providerName,
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            booking.category,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const NearFixCustomerText(
                      'Reference',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      booking.id,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Action 1: Choose Another Provider
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              key: const ValueKey('choose_another_provider_button'),
              onPressed: () => _onChooseAnotherProvider(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Choose Another Provider',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Action 2: Back to Home
          SizedBox(
            width: double.infinity,
            height: 42,
            child: TextButton(
              key: const ValueKey('declined_back_home_button'),
              onPressed: () => _onBackHome(context),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Back to Home',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// POPUP 4: REQUEST EXPIRED
// =============================================================================
class RequestExpiredDialog extends StatelessWidget {
  const RequestExpiredDialog({
    super.key,
    required this.booking,
  });

  final BookingModel booking;

  void _onChooseAnotherProvider(BuildContext context) {
    Navigator.of(context).pop();
    BookingRepository.markResponsePopupShown(booking.id);
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/providers/top?category=${Uri.encodeComponent(booking.category)}&location=${Uri.encodeComponent(booking.location)}',
      );
    }
  }

  void _onTryAgain(BuildContext context) {
    Navigator.of(context).pop();
    BookingRepository.markResponsePopupShown(booking.id);
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/bookings/confirmation?providerId=${Uri.encodeComponent(booking.providerId)}&services=${Uri.encodeComponent(booking.serviceNames.join(','))}&location=${Uri.encodeComponent(booking.location)}&other=${Uri.encodeComponent(booking.otherServiceDescription ?? '')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('request_expired_dialog'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Orange Timer Icon Header
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFFFFBEB),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.timer_off_outlined,
                color: Color(0xFFD97706),
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Title & Description
          const NearFixCustomerText(
            'Request Expired',
            key: ValueKey('request_expired_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          const NearFixCustomerText(
            'The provider did not respond before the booking request deadline.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),

          // Details Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    NearFixProviderAvatar(
                      providerId: booking.providerId,
                      providerName: booking.providerName,
                      avatarAsset: booking.providerAvatar,
                      size: 40,
                      borderWidth: 1.5,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.providerName,
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            booking.category,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const NearFixCustomerText(
                      'Booking Reference',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      booking.id,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Primary: Choose Another Provider
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              key: const ValueKey('choose_another_provider_button'),
              onPressed: () => _onChooseAnotherProvider(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Choose Another Provider',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Secondary: Try Again
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton(
              key: const ValueKey('try_again_button'),
              onPressed: () => _onTryAgain(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const NearFixCustomerText(
                'Try Again',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkNavy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// POPUP 5: PENDING BOOKING DETAILS (READ-ONLY)
// =============================================================================
class PendingBookingDetailsDialog extends StatelessWidget {
  const PendingBookingDetailsDialog({
    super.key,
    required this.booking,
  });

  final BookingModel booking;

  @override
  Widget build(BuildContext context) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;

    return Container(
      key: ValueKey('pending_details_dialog_${booking.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const NearFixCustomerText(
                'Pending Request Details',
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                key: const ValueKey('close_pending_details_button'),
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.of(context).pop(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Provider & Service Info
          Row(
            children: [
              NearFixProviderAvatar(
                providerId: booking.providerId,
                providerName: booking.providerName,
                avatarAsset: booking.providerAvatar,
                size: 44,
                borderWidth: 1.5,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.providerName,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      primaryService,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Status & Response Countdown
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.hourglass_top_rounded,
                      color: Color(0xFFD97706),
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    NearFixCustomerText(
                      'Awaiting Provider Acceptance',
                      style: TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                BookingCountdownWidget(booking: booking),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Details List
          _buildInfoRow('Booking ID', booking.id),
          _buildInfoRow('Location', booking.location),
          _buildInfoRow(
            'Scheduled Time',
            '${booking.scheduledDate.day}/${booking.scheduledDate.month}/${booking.scheduledDate.year} • ${booking.timeSlot}',
          ),
          _buildInfoRow(
            'Estimated Total',
            'LKR ${booking.effectiveAmount.toInt()}',
          ),
          _buildInfoRow(
            'Quotation Status',
            'Awaiting Provider Acceptance',
          ),
          _buildInfoRow('Payment', 'Locked until Quote Approval'),

          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const NearFixCustomerText(
                'Close',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
