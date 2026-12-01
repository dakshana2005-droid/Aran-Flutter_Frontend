import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';

/// Screen: Cancellation Details
/// Read-only screen displaying cancelled booking information, cancellation
/// status & reason, original payment records, and a full-width Back to My Bookings button.
class CancellationDetailsScreen extends StatefulWidget {
  const CancellationDetailsScreen({
    super.key,
    this.booking,
    this.bookingId,
  });

  final BookingModel? booking;
  final String? bookingId;

  @override
  State<CancellationDetailsScreen> createState() =>
      _CancellationDetailsScreenState();
}

class _CancellationDetailsScreenState extends State<CancellationDetailsScreen> {
  late BookingModel? _booking;

  @override
  void initState() {
    super.initState();
    _booking = _resolveBooking();
  }

  BookingModel? _resolveBooking() {
    if (widget.booking != null) {
      final found = BookingRepository.getBookingById(widget.booking!.id);
      return found ?? widget.booking;
    }
    if (widget.bookingId != null) {
      return BookingRepository.getBookingById(widget.bookingId!);
    }
    return null;
  }

  void _onBackTapped() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/nearfix/bookings?tab=cancelled');
    }
  }

  String _formatDate(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final weekday = weekdays[date.weekday - 1];
    final month = months[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} $month ${dt.year}, $hour:$minute $ampm';
  }

  String _formatCurrency(num amount) {
    final whole = amount.toInt();
    final s = whole.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return s.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  String _resolveServiceImage(BookingModel booking) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first.toLowerCase()
        : booking.category.toLowerCase();

    if (primaryService.contains('ac') || primaryService.contains('air')) {
      return 'assets/images/nearfix/service_ac_service_3d.png';
    } else if (primaryService.contains('light') ||
        primaryService.contains('wiring') ||
        primaryService.contains('electr')) {
      return 'assets/images/nearfix/service_light_installation_3d.png';
    } else if (primaryService.contains('tap') ||
        primaryService.contains('pipe') ||
        primaryService.contains('plumb')) {
      return 'assets/images/nearfix/service_tap_repair_3d.png';
    }
    return 'assets/images/nearfix/service_ac_service_3d.png';
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Desktop preview frame
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: const BoxDecoration(
              color: AppTheme.scaffoldBg,
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // 1. Top App Bar
                  _buildTopBar(),

                  // 2. Scrollable Body
                  Expanded(
                    child: booking == null
                        ? _buildNotFoundState()
                        : SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Cancellation Status Card (Light Red)
                                _buildCancellationStatusCard(booking),

                                const SizedBox(height: 16),

                                // Booking Information Card
                                _buildBookingInfoCard(booking),

                                // Payment Information Card (ONLY for bookings cancelled after a genuine payment)
                                if (booking.hasActualPayment &&
                                    !booking.isCancelledBeforeAcceptance) ...[
                                  const SizedBox(height: 16),
                                  _buildPaymentInfoCard(booking),
                                ],

                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                  ),

                  // 3. Pinned Bottom Action: Back to My Bookings
                  if (booking != null)
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                        ),
                      ),
                      child: _buildBottomAction(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top App Bar
  // ---------------------------------------------------------------------------
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          InkWell(
            key: const ValueKey('cancellation_details_back_button'),
            onTap: _onBackTapped,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.darkNavy,
                  size: 20,
                ),
              ),
            ),
          ),
          const Expanded(
            child: NearFixCustomerText(
              'Cancellation Details',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 18.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: 38), // Balance back button to keep title centered
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Not Found / Unauthorized State
  // ---------------------------------------------------------------------------
  Widget _buildNotFoundState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: Color(0xFFDC2626),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            const NearFixCustomerText(
              'Booking Not Found',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const NearFixCustomerText(
              'This booking record is unavailable or you do not have permission to view it.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              key: const ValueKey('cancellation_back_to_bookings_button'),
              onPressed: _onBackTapped,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                elevation: 0,
              ),
              child: const NearFixCustomerText(
                'Back to My Bookings',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Cancellation Status Card (Light Red)
  // ---------------------------------------------------------------------------
  Widget _buildCancellationStatusCard(BookingModel booking) {
    final cancellationDateStr = booking.cancellationDateTime != null
        ? _formatDateTime(booking.cancellationDateTime!)
        : 'Not available';

    final cancelledByStr =
        booking.cancelledBy != null && booking.cancelledBy!.trim().isNotEmpty
            ? booking.cancelledBy!
            : 'Not available';

    final cancellationReasonStr = booking.cancellationReason != null &&
            booking.cancellationReason!.trim().isNotEmpty
        ? booking.cancellationReason!
        : 'Not available';

    return Container(
      key: const ValueKey('cancellation_status_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFECACA),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0ADC2626),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cancel_rounded,
                  color: Color(0xFFDC2626),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.requestStatus == BookingRequestStatus.declined
                          ? 'Request Declined'
                          : (booking.requestStatus ==
                                  BookingRequestStatus.expired
                              ? 'Request Expired'
                              : 'Booking Cancelled'),
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.requestStatus == BookingRequestStatus.declined
                          ? 'The provider was unable to accept your booking request.'
                          : (booking.requestStatus ==
                                  BookingRequestStatus.expired
                              ? 'The provider did not respond before the booking request deadline.'
                              : 'This booking has been cancelled. The service will not proceed.'),
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0xFFFED7AA), height: 1),
          ),
          _buildInfoRow(
            label: 'Cancellation Date & Time',
            value: cancellationDateStr,
            valueColor: const Color(0xFF7F1D1D),
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            label: 'Cancelled By',
            value: cancelledByStr,
            valueColor: const Color(0xFF7F1D1D),
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            label: 'Cancellation Reason',
            value: cancellationReasonStr,
            valueColor: const Color(0xFF7F1D1D),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Booking Information Card (White Rounded)
  // ---------------------------------------------------------------------------
  Widget _buildBookingInfoCard(BookingModel booking) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.join(' • ')
        : booking.category;
    final scheduledDateStr =
        '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}';

    final idBadgeText = booking.id.startsWith('#')
        ? booking.id
        : '#${booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}';

    return Container(
      key: const ValueKey('cancellation_booking_info_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: AppTheme.primaryOrange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const NearFixCustomerText(
                'Booking Information',
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Service thumbnail + Service & Provider row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 54,
                  height: 54,
                  color: const Color(0xFFF1F5F9),
                  child: Image.asset(
                    _resolveServiceImage(booking),
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) => const Center(
                      child: Icon(
                        Icons.home_repair_service_rounded,
                        color: AppTheme.primaryOrange,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primaryService,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        NearFixProviderAvatar(
                          providerId: booking.providerId,
                          providerName: booking.providerName,
                          avatarAsset: booking.providerAvatar,
                          size: 18,
                          borderWidth: 1,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            booking.providerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),

          _buildInfoRow(
            label: 'Booking ID',
            value: idBadgeText,
            valueColor: AppTheme.darkNavy,
            isBold: true,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            label: 'Service Name',
            value: primaryService,
            valueColor: AppTheme.darkNavy,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            label: 'Provider Name',
            value: booking.providerName,
            valueColor: AppTheme.darkNavy,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            label: 'Originally Scheduled',
            value: scheduledDateStr,
            valueColor: const Color(0xFF475569),
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            label: 'Service Location',
            value: booking.location,
            valueColor: const Color(0xFF475569),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Payment Information Card (White Rounded)
  // ---------------------------------------------------------------------------
  Widget _buildPaymentInfoCard(BookingModel booking) {
    final rawMethod = booking.selectedPaymentMethod;
    final paymentMethodStr = rawMethod != null && rawMethod.trim().isNotEmpty
        ? (rawMethod == 'Cash on Delivery' || rawMethod == 'COD'
            ? 'Cash Payment'
            : rawMethod)
        : 'Not recorded';

    final isPaid = booking.hasActualPayment;
    final isCod = rawMethod == 'Cash on Delivery' ||
        rawMethod == 'Cash Payment' ||
        rawMethod == 'COD';

    final refundStatusStr =
        booking.refundStatus != null && booking.refundStatus!.trim().isNotEmpty
            ? booking.refundStatus!
            : 'Not recorded';

    return Container(
      key: const ValueKey('cancellation_payment_info_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.payments_outlined,
                  color: Color(0xFF16A34A),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const NearFixCustomerText(
                'Payment Information',
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _buildInfoRow(
            label: 'Payment Method',
            value: paymentMethodStr,
            valueColor: AppTheme.darkNavy,
          ),
          const SizedBox(height: 10),

          // Payment Status Row with badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                width: 130,
                child: NearFixCustomerText(
                  'Payment Status',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: isPaid
                          ? const Color(0xFFDCFCE7)
                          : (isCod
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: NearFixCustomerText(
                      booking.displayPaymentStatus,
                      style: TextStyle(
                        color: isPaid
                            ? const Color(0xFF166534)
                            : (isCod
                                ? const Color(0xFF92400E)
                                : const Color(0xFF475569)),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          _buildInfoRow(
            label: 'Recorded Amount',
            value: 'LKR ${_formatCurrency(booking.effectiveAmount)}',
            valueColor: AppTheme.darkNavy,
            isBold: true,
          ),
          const SizedBox(height: 10),

          _buildInfoRow(
            label: 'Refund Status',
            value: refundStatusStr,
            valueColor: const Color(0xFF475569),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Reusable Key-Value Row
  // ---------------------------------------------------------------------------
  Widget _buildInfoRow({
    required String label,
    required String value,
    required Color valueColor,
    bool isBold = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Bottom Action: Back to My Bookings
  // ---------------------------------------------------------------------------
  Widget _buildBottomAction() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        key: const ValueKey('cancellation_back_to_bookings_button'),
        onPressed: _onBackTapped,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const NearFixCustomerText(
          'Back to My Bookings',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
