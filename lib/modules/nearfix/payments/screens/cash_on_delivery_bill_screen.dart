import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/live_booking_sync.dart';
import '../../bookings/services/live_poller.dart';
import '../../feedback/screens/booking_review_screens.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/service_completion_screen.dart';

import '../services/bill_download_native.dart'
    if (dart.library.html) '../services/bill_download_web.dart';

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
/// - Local text export of the bill and any simulated payment information.
/// - "Proceed to Service Completion" primary button opening Screen 12
class CashOnDeliveryBillScreen extends StatefulWidget {
  const CashOnDeliveryBillScreen({
    super.key,
    this.booking,
    this.bookingId,
    this.saveBill = downloadBill,
  });

  final BookingModel? booking;
  final String? bookingId;
  final Future<String> Function(String filename, String content) saveBill;

  @override
  State<CashOnDeliveryBillScreen> createState() =>
      _CashOnDeliveryBillScreenState();
}

typedef BookingBillScreen = CashOnDeliveryBillScreen;

class _CashOnDeliveryBillScreenState extends State<CashOnDeliveryBillScreen> {
  late BookingModel _booking;
  bool _bookingUnavailable = false;
  bool _isDownloading = false;
  LivePoller? _livePoller;

  @override
  void initState() {
    super.initState();
    final booking = _resolveBooking();
    if (booking == null) {
      _bookingUnavailable = true;
      return;
    }
    _booking = booking;
    BookingRepository.repositoryRevision.addListener(_refreshBooking);
    // A live cash bill turns Paid only when the provider confirms receipt on
    // the backend, so keep reading it until it is paid.
    if (!BookingRepository.isDemoMode && !_booking.isSimulated) {
            // Adaptive polling: fast while things change, backs off when idle,
      // pauses in the background (no push channel on the backend).
      _livePoller = LivePoller.activeBooking(
        isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
        onTick: () async {
          await _syncLive();
          return LiveBookingSync.signatureOf(_booking.id);
        },
      )..start();
    }
    final isPreview = _booking.customerLifecycle != null
        ? !_booking.isFinalAmountConfirmed || _booking.selectedPaymentMethod == null
        : !_booking.isWorkFinished && !_isOnlinePaid;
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

  Future<void> _syncLive() async {
    if (_booking.hasActualPayment) {
      _livePoller?.dispose();
      return;
    }
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await LiveBookingSync.syncBooking(
        container.read(nearFixBookingApiRepositoryProvider),
        _booking.id,
        quotations: container.read(nearFixQuotationApiRepositoryProvider),
      );
    } catch (_) {
      // Offline or signed out: keep showing the last known bill.
    }
  }

  @override
  void dispose() {
    _livePoller?.dispose();
    BookingRepository.repositoryRevision.removeListener(_refreshBooking);
    super.dispose();
  }

  void _refreshBooking() {
    if (!mounted) return;
    final latest = BookingRepository.getBookingById(_booking.id);
    if (latest != null && !identical(latest, _booking)) {
      setState(() => _booking = latest);
    }
  }

  BookingModel? _resolveBooking() {
    final requestedId = widget.bookingId ?? widget.booking?.id;
    if (requestedId != null) {
      return BookingRepository.getBookingById(requestedId) ??
          (widget.booking?.id == requestedId ? widget.booking : null);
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
      _booking.customerLifecycle == null
          ? _booking.canConfirmCustomerCompletion
          : _isCompleted && _booking.hasActualPayment;

  bool get _isOnlinePaid =>
      _booking.isSimulated && _booking.hasActualPayment && _booking.usesOnlinePayment;

  String get _displayPaymentMethod => _bookingPaymentMethod(_booking);

  String get _displayPaymentStatus => _booking.displayPaymentStatus;

  num get _approvedAmount => _booking.effectiveAmount;

  String get _billReference => _booking.billReference ??
      '#INV-${_booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}';

  String _formatCurrency(num amount) => NumberFormat.decimalPatternDigits(
    locale: 'en',
    decimalDigits: amount % 1 == 0 ? 0 : 2,
  ).format(amount);

  String _formatDate(DateTime date) => _formatBookingBillDate(date);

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

  Map<String, num> get _billItems => _bookingBillItems(_booking);

  Future<void> _onDownloadBillTapped() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    await downloadCustomerBookingBill(context, _booking, saveBill: widget.saveBill);
    if (mounted) setState(() => _isDownloading = false);
  }

  void _onProceedToCompletionTapped() {
    final booking = BookingRepository.getBookingById(_booking.id);
    if (booking == null) return;
    if (booking.customerLifecycle != null) {
      if (booking.status == BookingStatus.completed && booking.hasActualPayment) {
        openCompletedBooking(context, booking.id);
      }
      return;
    }
    if (!booking.canConfirmCustomerCompletion) return;
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/bookings/completion?id=${Uri.encodeComponent(booking.id)}',
        extra: booking,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceCompletionScreen(
            booking: booking,
            bookingId: booking.id,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bookingUnavailable) {
      return Scaffold(
        appBar: AppBar(title: const NearFixCustomerText('Booking Bill')),
        body: const Center(child: NearFixCustomerText('Booking unavailable.')),
      );
    }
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
                            totalAmount: _approvedAmount,
                          ),

                          const SizedBox(height: 18),

                          // Action Buttons: Download Bill and Proceed
                          _buildActionButtons(),

                          // Rating is reached through the Rate & Review button.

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
                    'Payment Successful (Demo)',
                    style: TextStyle(
                      color: Color(0xFF166534),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  NearFixCustomerText(
                    'Your simulated payment is complete. No real money was charged.',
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
                NearFixCustomerText(
                  _booking.usesOnlinePayment
                      ? 'Online payment has not been confirmed.'
                      : isWorkPending
                          ? 'Payment Preview — Work in progress'
                          : 'Pay in cash after service completion',
                  style: const TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                NearFixCustomerText(
                  'This bill is for reference only.',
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
                        _billReference,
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

                for (final item in _billItems.entries) ...[
                  _buildBillItemRow(
                    item.key,
                    'LKR ${_formatCurrency(item.value)}',
                  ),
                  const SizedBox(height: 8),
                ],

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
                            NearFixCustomerText(
                              _isOnlinePaid
                                  ? 'Simulated payment amount'
                                  : _booking.usesOnlinePayment
                                      ? 'Online Payment'
                                      : _displayPaymentStatus,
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
                                '${context.customerLabel('Payment Method')}: ${context.customerLabel(_displayPaymentMethod)}',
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
          value: [_booking.customerName, _booking.customerPhone]
                  .whereType<String>().join(' / ').trim().isNotEmpty
              ? [_booking.customerName, _booking.customerPhone].whereType<String>().join(' / ')
              : context.customerLabel('Customer'),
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
        if (_isOnlinePaid && _booking.demoPaymentConfirmedAt != null) ...[
          const SizedBox(height: 8),
          _buildMetaRow(
            icon: Icons.receipt_long_rounded,
            label: 'Payment Recorded',
            value: _formatDate(_booking.demoPaymentConfirmedAt!),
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
  // Bill actions
  // ---------------------------------------------------------------------------
  /// Back to the NearFix home screen (the bill's main button for workflow
  /// bookings, in place of the former Continue).
  void _goHome() {
    if (GoRouter.maybeOf(context) != null) {
      context.go('/nearfix/home');
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  /// Opens Rate & Review; submitting it leads to Service Completed and home.
  void _openRateAndReview() {
    final id = _booking.id;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push<void>(
        '/nearfix/bookings/review?id=${Uri.encodeComponent(id)}',
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => RateBookingScreen(bookingId: id)),
      );
    }
  }

  Widget _buildActionButtons() {
    final isHomeButton = _booking.customerLifecycle != null;
    // A completed booking not yet reviewed: the main button rates it.
    final isRateButton =
        isHomeButton && BookingRepository.canReview(_booking);
    final enabled = isHomeButton || _isCompletionEligible;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_isCompleted && !enabled)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: NearFixCustomerText(
              _booking.customerLifecycle != null
                  ? 'Awaiting cash receipt confirmation (Demo)'
                  : _booking.isCustomerConfirmationPending && _booking.usesOnlinePayment
                  ? 'Confirm your demo payment before confirming completion.'
                  : 'Service completion is locked until the quote is approved and work is marked finished.',
              key: const ValueKey('completion_disabled_explanation'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          ),
        if (!_isCompleted && !enabled) const SizedBox(height: 6),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            key: ValueKey(_isCompleted
                ? 'service_completed_button'
                : 'proceed_to_completion_button'),
            onPressed: isRateButton
                ? _openRateAndReview
                : isHomeButton
                ? _goHome
                : enabled
                ? _onProceedToCompletionTapped
                : null,
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero,
              elevation: 0,
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shape: shape,
            ),
            child: SizedBox(
              height: 40,
              width: double.infinity,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: enabled
                      ? const LinearGradient(
                          colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
                        )
                      : null,
                  color: enabled ? null : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: NearFixCustomerText(
                    isRateButton
                        ? 'Rate & Review'
                        : isHomeButton
                        ? 'Home'
                        : _isCompleted ? 'Service Completed' : 'Service Completion',
                    style: TextStyle(
                      color: enabled ? Colors.white : const Color(0xFF64748B),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            key: const ValueKey('download_bill_button'),
            onPressed: _isDownloading ? null : _onDownloadBillTapped,
            icon: const Icon(Icons.download_outlined),
            label: const NearFixCustomerText('Download Bill (Demo)'),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.darkNavy,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: shape,
            ),
          ),
        ),
      ],
    );
  }
}

Map<String, num> _bookingBillItems(BookingModel booking) {
    final approved = booking.approvedBillItems;
    if (booking.isQuoteApproved && approved != null && approved.isNotEmpty) {
      return approved;
    }
    final labor = booking.serviceCharge;
    final transport = booking.transportFee;
    final other = booking.effectiveAmount - (labor ?? 0) - (transport ?? 0);
    return {
      if (labor != null && labor > 0) 'Service / Labour Charge': labor,
      if (transport != null && transport > 0) 'Transport Fee': transport,
      if (other > 0) 'Service Charge': other,
    };
  }

String _bookingPaymentMethod(BookingModel booking) =>
      booking.customerLifecycle != null && booking.selectedPaymentMethod == null
          ? 'Not Selected'
          : booking.usesOnlinePayment ? 'Online Payment' : 'Cash Payment';

String _formatBookingBillDate(DateTime date) {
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

Future<void> downloadCustomerBookingBill(
  BuildContext context,
  BookingModel booking, {
  Future<String> Function(String filename, String content) saveBill = downloadBill,
}) async {
  String format(num amount) => NumberFormat.decimalPatternDigits(
    locale: 'en',
    decimalDigits: amount % 1 == 0 ? 0 : 2,
  ).format(amount);
    final label = context.customerLabel;
    final invoice = booking.billReference ??
        '#INV-${booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}';
    final lines = [
      'NearFix - ${label('Booking Bill')}',
      invoice,
      '${label('Booking ID')}: ${booking.id}',
      if (booking.customerName case final name?) '${label('Customer')}: $name',
      ?booking.customerPhone,
      booking.providerName,
      booking.serviceNames.join(', '),
      _formatBookingBillDate(booking.scheduledDate),
      booking.timeSlot,
      booking.location,
      for (final entry in _bookingBillItems(booking).entries)
        '${label(entry.key)}: LKR ${format(entry.value)}',
      '${label('Total Amount')}: LKR ${format(booking.effectiveAmount)}',
      '${label('Payment Method')}: ${label(_bookingPaymentMethod(booking))}',
      '${label('Payment Status')}: ${label(booking.displayPaymentStatus)}',
      if (booking.isSimulated && booking.hasActualPayment && booking.usesOnlinePayment)
        label('Your simulated payment is complete. No real money was charged.'),
    ];
    final filename = 'NearFix-${booking.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '-')}-demo.txt';
    String? location;
    try {
      location = await saveBill(filename, lines.join('\n'));
    } catch (_) {
      // Report the platform error without claiming an export was created.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: location == null
          ? const NearFixCustomerText('Could not download the bill.')
          : Text('${context.customerLabel('Bill saved')}: $location'),
    ));
  }
