import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';

/// Screen 12: NearFix Customer Service Completion Screen.
/// Displayed when Cash on Delivery is selected, or when confirming service completion.
/// Keeps service completion strictly separate from payment collection:
/// - Shows current provider, booked service(s), action artwork, date/time, and location
/// - Shows Payment Method: Cash on Delivery (Pending)
/// - Total approved amount in LKR resolved from the approved quote
/// - Optional customer completion notes field
/// - Eligibility check: requires approved quote and work finished
/// - Confirm Completion button confirms service only; cash remains Pending
/// - Returns to Booking Summary (Screen 8) on back or after simulated completion
class ServiceCompletionScreen extends StatefulWidget {
  const ServiceCompletionScreen({
    super.key,
    this.booking,
    this.bookingId,
  });

  final BookingModel? booking;
  final String? bookingId;

  @override
  State<ServiceCompletionScreen> createState() =>
      _ServiceCompletionScreenState();
}

class _ServiceCompletionScreenState extends State<ServiceCompletionScreen> {
  late BookingModel _booking;
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _booking = _resolveBooking();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  BookingModel _resolveBooking() {
    if (widget.booking != null) {
      return widget.booking!;
    }
    if (widget.bookingId != null) {
      final found = BookingRepository.getBookingById(widget.bookingId!);
      if (found != null) return found;
    }
    final all = BookingRepository.getAllBookings();
    if (all.isNotEmpty) return all.first;

    // Resilient fallback for direct isolated route access
    return BookingModel(
      id: widget.bookingId ?? 'NF-88241',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair'],
      category: 'AC Repair',
      location: 'No. 42, Galle Road, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime.now(),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.completed,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      isSimulated: true,
    );
  }

  bool get _isOnlinePaid {
    final status = _booking.paymentStatus;
    final method = _booking.selectedPaymentMethod ?? '';
    return status.contains('Paid') ||
        method.contains('Card') ||
        method.contains('Wallet');
  }

  String get _displayPaymentMethod {
    final method = _booking.selectedPaymentMethod;
    if (method != null && method.isNotEmpty) {
      if (method == 'Online Payment') {
        return 'Credit / Debit Card (Demo)';
      }
      if (method == 'Cash on Delivery' ||
          method == 'Cash Payment' ||
          method == 'COD') {
        return 'Cash Payment';
      }
      if (!method.contains('(Demo)')) {
        return '$method (Demo)';
      }
      return method;
    }
    return _isOnlinePaid ? 'Credit / Debit Card (Demo)' : 'Cash Payment';
  }

  bool get _isQuoteApproved => _booking.isQuoteApproved;
  bool get _isWorkFinished => _booking.isWorkFinished;
  bool get _isCompletionEligible => _isQuoteApproved && _isWorkFinished;

  num get _approvedAmount => _booking.effectiveAmount;

  String _formatCurrency(num amount) {
    final whole = amount.toInt();
    final s = whole.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return s.replaceAllMapped(reg, (Match m) => '${m[1]},');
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
      'Dec'
    ];
    final weekday = weekdays[date.weekday - 1];
    final month = months[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  void _onBackTapped() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/nearfix/bookings/summary', extra: _booking);
    }
  }

  Future<void> _onConfirmCompletionTapped() async {
    if (!_isCompletionEligible) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Service completion is locked until the quote is approved and work is marked finished.',
          ),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_isSubmitting) return; // Prevent duplicate taps

    setState(() {
      _isSubmitting = true;
    });

    // Simulate network confirmation delay
    await Future<void>.delayed(const Duration(milliseconds: 650));

    if (!mounted) return;

    // Service is marked completed; preserve payment status and method
    final updated = _booking.copyWith(
      status: BookingStatus.completed,
      selectedPaymentMethod: _displayPaymentMethod,
      paymentStatus: _isOnlinePaid ? 'Paid (Simulated)' : 'Pending',
    );
    BookingRepository.updateBooking(updated);

    setState(() {
      _booking = updated;
      _isSubmitting = false;
    });

    // Show simulated completion result dialog (Screen 13 is pending)
    _showCompletionSuccessDialog();
  }

  void _showCompletionSuccessDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          key: const ValueKey('service_completion_success_dialog'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.task_alt_rounded,
                      color: Color(0xFF16A34A),
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const NearFixCustomerText(
                  'Service Completion Confirmed',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Text(
                    'SIMULATED COMPLETION • LOCAL DEMO',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _buildReceiptRow('Service Status', 'Completed (Confirmed)'),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        'Payment Method',
                        _displayPaymentMethod,
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        'Payment Status',
                        _isOnlinePaid
                            ? 'Paid (Demo)'
                            : 'Pending (Cash to be collected)',
                        isHighlight: !_isOnlinePaid,
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow(
                        'Amount ${_isOnlinePaid ? 'Paid' : 'Due'}',
                        'LKR ${_formatCurrency(_approvedAmount)}',
                      ),
                      const SizedBox(height: 6),
                      _buildReceiptRow('Booking ID', '#${_booking.id}'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const NearFixCustomerText(
                  'Screen 13 (Rating & Feedback) is pending implementation. Returning to Booking Summary.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const ValueKey('return_to_summary_from_completion'),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _onBackTapped();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const NearFixCustomerText(
                      'Return to Booking Summary',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value,
      {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: isHighlight ? const Color(0xFFD97706) : AppTheme.darkNavy,
              fontSize: 12,
              fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryService = _booking.serviceNames.isNotEmpty
        ? _booking.serviceNames.first
        : _booking.category;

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
                  // 1. Top Navigation Bar
                  _buildTopBar(),

                  // 2. Scrollable Content
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        // Locked Banner (if ineligible)
                        if (!_isCompletionEligible) ...[
                          _buildBlockedBanner(),
                          const SizedBox(height: 12),
                        ],

                        // Main Booking Card
                        _buildBookingCard(primaryService),

                        const SizedBox(height: 14),

                        // Optional Notes Field Card
                        _buildNotesCard(),

                        const SizedBox(height: 80), // Clearance for button
                      ],
                    ),
                  ),

                  // 3. Bottom Pinned Confirm Completion Bar
                  _buildBottomConfirmBar(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top Navigation Bar
  // ---------------------------------------------------------------------------
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const ValueKey('service_completion_back_button'),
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
          ),
          const NearFixCustomerText(
            'Service Completion',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Blocked Banner (if quote not approved or work not finished)
  // ---------------------------------------------------------------------------
  Widget _buildBlockedBanner() {
    return Container(
      key: const ValueKey('completion_locked_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Color(0xFFFEE2E2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_rounded,
              color: Color(0xFFDC2626),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NearFixCustomerText(
                  'Completion Locked',
                  style: TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  !_isQuoteApproved
                      ? 'Completion can only be confirmed after the itemized quote is approved.'
                      : 'Completion is available once the service work has been marked finished by the provider.',
                  style: const TextStyle(
                    color: Color(0xFFB91C1C),
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Main Booking Card
  // ---------------------------------------------------------------------------
  Widget _buildBookingCard(String primaryService) {
    return Container(
      key: const ValueKey('completion_booking_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Booking ID and Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '#${_booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const NearFixCustomerText(
                  'Ready to Complete',
                  style: TextStyle(
                    color: Color(0xFF1D4ED8),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),

          // Provider Section
          Row(
            children: [
              NearFixProviderAvatar(
                providerId: _booking.providerId,
                providerName: _booking.providerName,
                avatarAsset: _booking.providerAvatar,
                size: 44,
                borderWidth: 1.5,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _booking.providerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 13,
                          color: Color(0xFF16A34A),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Verified Provider • ${_booking.category}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11.5,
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

          // Booked Service Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: _buildServiceArtwork(
                    primaryService,
                    _booking.category,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Booked Service(s)',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _booking.serviceNames.join(' • '),
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_booking.locationLabel} • ${_booking.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                      ),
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

          // Scheduled Date & Time
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: AppTheme.primaryOrange,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Scheduled Date & Time',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${_formatDate(_booking.scheduledDate)} • ${_booking.timeSlot}',
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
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

          // Payment Method: Cash on Delivery or Online Payment (Demo)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _isOnlinePaid
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isOnlinePaid
                    ? const Color(0xFFBBF7D0)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            _isOnlinePaid
                                ? (_displayPaymentMethod.contains('Wallet')
                                    ? Icons.account_balance_wallet_rounded
                                    : Icons.credit_card_rounded)
                                : Icons.payments_rounded,
                            color: _isOnlinePaid
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFD97706),
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: NearFixCustomerText(
                              'Payment Method',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _isOnlinePaid
                                    ? const Color(0xFF166534)
                                    : const Color(0xFF78350F),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _isOnlinePaid
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: _isOnlinePaid
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Text(
                        _isOnlinePaid ? 'Paid (Demo)' : 'Pending',
                        style: TextStyle(
                          color: _isOnlinePaid
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFB45309),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _displayPaymentMethod,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isOnlinePaid
                      ? 'Demo payment completed. No cash collection required.'
                      : 'Cash remains Pending until handed over directly to the provider upon completion.',
                  style: TextStyle(
                    color: _isOnlinePaid
                        ? const Color(0xFF15803D)
                        : const Color(0xFF92400E),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Total Approved Amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: NearFixCustomerText(
                  'Total Approved Amount',
                  style: TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'LKR ${_formatCurrency(_approvedAmount)}',
                key: const ValueKey('completion_approved_amount_text'),
                style: const TextStyle(
                  color: AppTheme.primaryOrange,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Optional Notes Card
  // ---------------------------------------------------------------------------
  Widget _buildNotesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NearFixCustomerText(
            'Completion Notes (Optional)',
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          const NearFixCustomerText(
            'Add any notes, inspection remarks, or comments regarding the service completed.',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: TextField(
              key: const ValueKey('completion_notes_field'),
              controller: _notesController,
              maxLines: 3,
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: context.customerLabel(
                  'e.g. Work inspected and tested, all items verified in good order...',
                ),
                hintStyle: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 12.5,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }


  // ---------------------------------------------------------------------------
  // Bottom Pinned Confirm Completion Bar
  // ---------------------------------------------------------------------------
  Widget _buildBottomConfirmBar() {
    final eligible = _isCompletionEligible;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFF1F5F9)),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: eligible
            ? ElevatedButton(
                key: const ValueKey('confirm_completion_button'),
                onPressed: _isSubmitting ? null : _onConfirmCompletionTapped,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFE5800).withAlpha(80),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isSubmitting
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2,
                                ),
                              ),
                              SizedBox(width: 10),
                              Flexible(
                                child: NearFixCustomerText(
                                  'Confirming Completion...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: NearFixCustomerText(
                                  'Confirm Completion',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              )
            : ElevatedButton(
                key: const ValueKey('confirm_completion_disabled_button'),
                onPressed: _onConfirmCompletionTapped,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE2E8F0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      color: Color(0xFF94A3B8),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: NearFixCustomerText(
                        'Completion Locked (Work / Quote Pending)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dedicated Realistic Service Artwork Generator
  // ---------------------------------------------------------------------------
  Widget _buildServiceArtwork(String serviceName, String category) {
    final s = serviceName.toLowerCase();
    final cat = category.toLowerCase();

    // 1. AC Repair
    if (cat.contains('ac') ||
        cat.contains('air') ||
        s.contains('ac') ||
        s.contains('air condition')) {
      return Image.asset(
        'assets/images/nearfix/action_ac_repair.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFEFF6FF),
          child: const Center(
            child: Icon(
              Icons.ac_unit_rounded,
              color: AppTheme.primaryOrange,
              size: 28,
            ),
          ),
        ),
      );
    }

    // 2. Wiring Repair
    if (s.contains('wiring') ||
        s.contains('rewiring') ||
        s.contains('short circuit')) {
      return Image.asset(
        'assets/images/nearfix/action_wiring_repair.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFEF3C7),
          child: const Center(
            child: Icon(
              Icons.bolt_rounded,
              color: Color(0xFFD97706),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 3. Lighting Setup
    if (s.contains('light') || s.contains('lamp') || s.contains('bulb')) {
      return Image.asset(
        'assets/images/nearfix/action_lighting_setup.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFFFBEB),
          child: const Center(
            child: Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFFD97706),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 4. Electrical General
    if (cat.contains('electr') ||
        s.contains('circuit') ||
        s.contains('breaker') ||
        s.contains('socket') ||
        s.contains('fuse')) {
      return Image.asset(
        'assets/images/nearfix/action_wiring_repair.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFEF3C7),
          child: const Center(
            child: Icon(
              Icons.bolt_rounded,
              color: Color(0xFFD97706),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 5. Plumbing
    if (cat.contains('plumb') ||
        s.contains('pipe') ||
        s.contains('drain') ||
        s.contains('tap') ||
        s.contains('leak') ||
        s.contains('water')) {
      return Image.asset(
        'assets/images/nearfix/action_plumbing.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFE0F2FE),
          child: const Center(
            child: Icon(
              Icons.water_drop_rounded,
              color: Color(0xFF0284C7),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 6. Painting
    if (cat.contains('paint') ||
        s.contains('paint') ||
        s.contains('wall') ||
        s.contains('waterproof')) {
      return Image.asset(
        'assets/images/nearfix/action_painting.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFDF2F8),
          child: const Center(
            child: Icon(
              Icons.format_paint_rounded,
              color: Color(0xFFDB2777),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 7. Cleaning
    if (cat.contains('clean') ||
        s.contains('clean') ||
        s.contains('sofa') ||
        s.contains('carpet')) {
      return Image.asset(
        'assets/images/nearfix/action_cleaning.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF0FDF4),
          child: const Center(
            child: Icon(
              Icons.cleaning_services_rounded,
              color: Color(0xFF16A34A),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 8. Locksmith
    if (cat.contains('lock') || s.contains('lock') || s.contains('key')) {
      return Image.asset(
        'assets/images/nearfix/action_locksmith.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF8FAFC),
          child: const Center(
            child: Icon(
              Icons.lock_rounded,
              color: Color(0xFF475569),
              size: 28,
            ),
          ),
        ),
      );
    }

    // 9. Appliance
    if (cat.contains('appliance') ||
        s.contains('refrigerator') ||
        s.contains('fridge') ||
        s.contains('microwave') ||
        s.contains('washing')) {
      return Image.asset(
        'assets/images/nearfix/action_appliance.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFEF3C7),
          child: const Center(
            child: Icon(
              Icons.kitchen_rounded,
              color: Color(0xFFD97706),
              size: 28,
            ),
          ),
        ),
      );
    }

    // Fallback
    return Container(
      color: const Color(0xFFF1F5F9),
      child: const Center(
        child: Icon(
          Icons.handyman_rounded,
          color: AppTheme.primaryOrange,
          size: 28,
        ),
      ),
    );
  }
}
