import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/service_completion_screen.dart';

/// Screen: NearFix Customer Booking Bill / Invoice Screen.
/// Displayed when Cash on Delivery or Online Payment (Card / Mobile Wallet)
/// is selected on Booking Summary (Screen 8) or paid on Online Payment (Screen 11)
/// before proceeding to Service Completion (Screen 12).
///
/// Dynamically supports:
/// - Cash on Delivery (shows amber Pending badge, reference notice, "To be settled in cash")
/// - Online Payment Demo (shows green Paid (Demo) badge, demo success notice, "Simulated payment amount")
///
/// Contains:
/// - Top-left Back arrow returning to Booking Summary (Screen 8) without replaying payment
/// - Centered title: "Booking Bill"
/// - Informational reference banner
/// - Booking/Request ID, issue date, provider name, service name(s), date & time, location
/// - Itemized cost breakdown: Labour charge, Transport fee, Total Amount in LKR
/// - Payment Method: Cash on Delivery or Credit/Debit Card (Demo) or Mobile Wallet (Demo)
/// - Payment Status: Pending (for COD) or Paid (Demo) (for Online)
/// - "Download Bill (Demo)" action (shows "Download is simulated; no file was created")
/// - "Proceed to Service Completion" primary button opening Screen 12
class CashOnDeliveryBillScreen extends StatefulWidget {
  const CashOnDeliveryBillScreen({super.key, this.booking, this.bookingId});

  final BookingModel? booking;
  final String? bookingId;

  @override
  State<CashOnDeliveryBillScreen> createState() =>
      _CashOnDeliveryBillScreenState();
}

typedef BookingBillScreen = CashOnDeliveryBillScreen;

class _CashOnDeliveryBillScreenState extends State<CashOnDeliveryBillScreen> {
  late BookingModel _booking;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _booking = _resolveBooking();
    final isPreview = !_booking.isWorkFinished && !_isOnlinePaid;
    if (!_booking.hasSavedBill && !isPreview) {
      final updated = _booking.copyWith(
        hasSavedBill: true,
        billReference: _booking.billReference ??
            '#INV-${_booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
      );
      _booking = updated;
      BookingRepository.updateBooking(updated);
    }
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

    // Resilient demo fallback
    return BookingModel(
      id: widget.bookingId ?? 'NF-88241',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair', 'AC Gas Refill'],
      category: 'AC Repair',
      location: 'No. 42, Galle Road, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime.now(),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.inProgress,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      isSimulated: true,
      hasSavedBill: true,
      billReference: '#INV-${(widget.bookingId ?? 'NF-88241').replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
    );
  }

  bool get _isCompleted => _booking.status == BookingStatus.completed;

  bool get _isCompletionEligible =>
      !_isCompleted && _booking.isWorkFinished && _booking.isQuoteApproved;

  bool get _isOnlinePaid {
    if (_booking.hasActualPayment) return true;
    final status = _booking.paymentStatus.trim().toLowerCase();
    if (status == 'not paid' ||
        status == 'payment pending' ||
        status == 'pending' ||
        status.isEmpty) {
      return false;
    }
    return status.contains('paid');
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

  String get _displayPaymentStatus {
    if (_isOnlinePaid) return 'Paid (Demo)';
    if (!_booking.isWorkFinished) return 'Not Paid';
    return 'Pending';
  }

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
      'Dec',
    ];
    final weekday = weekdays[date.weekday - 1];
    final month = months[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  void _onBackTapped() {
    if (context.canPop()) {
      context.pop();
    } else {
      String? fromParam;
      try {
        final state = GoRouterState.of(context);
        fromParam = state.uri.queryParameters['from'];
      } catch (_) {}

      if (fromParam == 'online') {
        context.go(
          '/nearfix/payments/online?id=${Uri.encodeComponent(_booking.id)}',
          extra: _booking,
        );
      } else if (fromParam == 'active') {
        context.go('/nearfix/bookings?tab=active');
      } else if (fromParam == 'pending') {
        context.go('/nearfix/bookings?tab=pending');
      } else {
        context.go(
          '/nearfix/bookings/summary?id=${Uri.encodeComponent(_booking.id)}',
          extra: _booking,
        );
      }
    }
  }

  void _onHomeTapped() {
    if (GoRouter.maybeOf(context) != null) {
      context.go('/nearfix/home');
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _onDownloadBillTapped() async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    // Simulate local download action delay
    await Future<void>.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;

    setState(() {
      _isDownloading = false;
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF38BDF8),
              size: 18,
            ),
            SizedBox(width: 8),
            Expanded(
              child: NearFixCustomerText(
                'Download is simulated; no file was created',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.darkNavy,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _onProceedToCompletionTapped() {
    // Open Screen 12 carrying the exact same booking data
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/bookings/completion?id=${Uri.encodeComponent(_booking.id)}',
        extra: _booking,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceCompletionScreen(
            booking: _booking,
            bookingId: _booking.id,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryService = _booking.serviceNames.isNotEmpty
        ? _booking.serviceNames.first
        : _booking.category;

    // Itemized breakdown: Transport is standard 800, Labour is remainder
    const transportFee = 800;
    final total = _approvedAmount;
    final labourCharge = total > transportFee ? total - transportFee : total;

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
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Information Reference Banner
                          _buildReferenceBanner(),

                          const SizedBox(height: 14),

                          // Main White Bill / Invoice Card
                          _buildBillCard(
                            primaryService: primaryService,
                            labourCharge: labourCharge,
                            transportFee: transportFee,
                            totalAmount: total,
                          ),

                          const SizedBox(height: 18),

                          // Action Buttons: Download Bill and Proceed
                          _buildActionButtons(),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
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
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const ValueKey('bill_back_button'),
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
            'Booking Bill',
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
  // Reference Notice Banner
  // ---------------------------------------------------------------------------
  Widget _buildReferenceBanner() {
    if (_isOnlinePaid) {
      return Container(
        key: const ValueKey('bill_reference_banner'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF16A34A),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NearFixCustomerText(
                    'Demo payment successful',
                    style: TextStyle(
                      color: Color(0xFF166534),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  NearFixCustomerText(
                    'No real money was charged. This simulated bill confirms your demo transaction.',
                    style: TextStyle(
                      color: Color(0xFF15803D),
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

    final isWorkPending = !_booking.isWorkFinished;

    return Container(
      key: const ValueKey('bill_reference_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: Color(0xFFD97706),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isWorkPending
                      ? 'Payment Preview — Work in progress'
                      : 'Pay in cash after service completion',
                  style: const TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isWorkPending
                      ? 'This bill is for reference only. Cash remains $_displayPaymentStatus until collected by the provider.'
                      : 'This bill is for reference only. Cash remains Pending until collected by the provider.',
                  style: const TextStyle(
                    color: Color(0xFFB45309),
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
  // Main White Bill / Invoice Card
  // ---------------------------------------------------------------------------
  Widget _buildBillCard({
    required String primaryService,
    required num labourCharge,
    required num transportFee,
    required num totalAmount,
  }) {
    return Container(
      key: const ValueKey('bill_card'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Invoice Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        !_booking.isWorkFinished && !_isOnlinePaid
                            ? 'NEARFIX BILL PREVIEW'
                            : 'NEARFIX INVOICE',
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#INV-${_booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: _isOnlinePaid
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _isOnlinePaid
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isOnlinePaid
                            ? Icons.check_circle_rounded
                            : Icons.access_time_rounded,
                        color: _isOnlinePaid
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFB45309),
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      NearFixCustomerText(
                        _displayPaymentStatus,
                        style: TextStyle(
                          color: _isOnlinePaid
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFB45309),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Provider & Schedule Details
                _buildInvoiceMetaSection(),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                // Selected Service(s) Banner
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: AppTheme.primaryOrange,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const NearFixCustomerText(
                            'Selected Service(s)',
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
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                // Itemized Breakdown Title
                const NearFixCustomerText(
                  'Amount Breakdown',
                  style: TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),

                // Line Item 1: Labour / Service Charge
                _buildBillItemRow(
                  'Service / Labour Charge',
                  'LKR ${_formatCurrency(labourCharge)}',
                  subtitle: 'Includes professional on-site diagnostics & work',
                ),
                const SizedBox(height: 8),

                // Line Item 2: Transport Fee
                _buildBillItemRow(
                  'Transport Fee',
                  'LKR ${_formatCurrency(transportFee)}',
                  subtitle: 'Travel to ${_booking.locationLabel} location',
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                // Total Amount Box
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const NearFixCustomerText(
                              'Total Amount',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isOnlinePaid
                                  ? 'Simulated payment amount'
                                  : 'To be settled in cash',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF78716C),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'LKR ${_formatCurrency(totalAmount)}',
                        key: const ValueKey('bill_total_amount_text'),
                        style: const TextStyle(
                          color: AppTheme.primaryOrange,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Payment Method & Status Strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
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
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Payment Method: $_displayPaymentMethod',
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
                      ),
                      const SizedBox(width: 8),
                      NearFixCustomerText(
                        _displayPaymentStatus,
                        style: TextStyle(
                          color: _isOnlinePaid
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFB45309),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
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
  // Invoice Meta Section: Provider, Date/Time, Location
  // ---------------------------------------------------------------------------
  Widget _buildInvoiceMetaSection() {
    return Column(
      children: [
        _buildMetaRow(
          icon: Icons.person_outline_rounded,
          label: 'Customer',
          value: 'Customer (${_booking.locationLabel})',
        ),
        const SizedBox(height: 8),
        _buildMetaRow(
          icon: Icons.person_pin_rounded,
          label: 'Provider',
          value: '${_booking.providerName} (Verified)',
        ),
        const SizedBox(height: 8),
        _buildMetaRow(
          icon: Icons.calendar_month_rounded,
          label: 'Scheduled',
          value:
              '${_formatDate(_booking.scheduledDate)} • ${_booking.timeSlot}',
        ),
        const SizedBox(height: 8),
        _buildMetaRow(
          icon: Icons.location_on_outlined,
          label: 'Service Location',
          value: '${_booking.locationLabel} • ${_booking.location}',
        ),
        if (_isOnlinePaid) ...[
          const SizedBox(height: 8),
          _buildMetaRow(
            icon: Icons.receipt_long_rounded,
            label: 'Payment Recorded',
            value:
                '${_formatDate(_booking.createdAt)} • Demo Transaction',
          ),
        ],
      ],
    );
  }

  Widget _buildMetaRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBillItemRow(String title, String amount, {String? subtitle}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NearFixCustomerText(
                title,
                style: const TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1.5),
                NearFixCustomerText(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          amount,
          style: const TextStyle(
            color: AppTheme.darkNavy,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Action Buttons: Proceed (Top) and Download / Home (Side-by-Side Below)
  // ---------------------------------------------------------------------------
  Widget _buildActionButtons() {
    return Column(
      children: [
        // 1. Proceed to Service Completion (Top Action)
        SizedBox(
          width: double.infinity,
          height: 52,
          child: _isCompleted
              ? ElevatedButton(
                  key: const ValueKey('service_completed_button'),
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    disabledBackgroundColor: const Color(0xFFF1F5F9),
                    disabledForegroundColor: const Color(0xFF64748B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                        color: Color(0xFFCBD5E1),
                        width: 1.2,
                      ),
                    ),
                    elevation: 0,
                  ),
                  child: const Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF16A34A),
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        NearFixCustomerText(
                          'Service completed',
                          key: ValueKey('service_completed_text'),
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ElevatedButton(
                  key: const ValueKey('proceed_to_completion_button'),
                  onPressed: _isCompletionEligible
                      ? _onProceedToCompletionTapped
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                    backgroundColor: _isCompletionEligible
                        ? Colors.transparent
                        : const Color(0xFFE2E8F0),
                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                    shadowColor: Colors.transparent,
                  ),
                  child: _isCompletionEligible
                      ? Ink(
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
                          child: const Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: NearFixCustomerText(
                                    'Proceed to Service Completion',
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
                                SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        )
                      : const Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: NearFixCustomerText(
                                  'Proceed to Service Completion',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.lock_outline_rounded,
                                color: Color(0xFF94A3B8),
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                ),
        ),

        // Explanation text when completion is disabled
        if (!_isCompleted && !_isCompletionEligible) ...[
          const SizedBox(height: 8),
          const NearFixCustomerText(
            'Waiting for provider to mark work finished before completion can be confirmed.',
            key: ValueKey('completion_disabled_explanation'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],

        const SizedBox(height: 12),

        // 2. Side-by-Side Action Buttons: [Download Bill (Demo)] and [Home]
        Row(
          children: [
            // Download Bill (Demo) - Left
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  key: const ValueKey('download_bill_button'),
                  onPressed: _isDownloading ? null : _onDownloadBillTapped,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    side: const BorderSide(
                      color: Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isDownloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.primaryOrange,
                          ),
                        )
                      : const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.download_rounded,
                                color: AppTheme.darkNavy,
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              NearFixCustomerText(
                                'Download Bill (Demo)',
                                maxLines: 1,
                                style: TextStyle(
                                  color: AppTheme.darkNavy,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Home - Right
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  key: const ValueKey('bill_home_button'),
                  onPressed: _onHomeTapped,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    side: const BorderSide(
                      color: Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.home_outlined,
                          color: AppTheme.darkNavy,
                          size: 19,
                        ),
                        SizedBox(width: 6),
                        NearFixCustomerText(
                          'Home',
                          maxLines: 1,
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
