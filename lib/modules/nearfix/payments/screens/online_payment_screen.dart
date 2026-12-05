import '../../bookings/repositories/customer_booking_workflow.dart';
import '../../bookings/screens/customer_booking_workflow_screen.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/models/booking_model.dart';
import '../../earnings/services/demo_earnings_store.dart';
import '../../bookings/repositories/booking_repository.dart';
import 'cash_on_delivery_bill_screen.dart';

/// Screen 11: NearFix Customer Online Payment (Demo) Screen.
/// Provides a realistic, simulated customer payment experience:
/// - Green informational banner clearly stating Demo Payment (no real charges)
/// - Service summary card showing current booking's service(s), image, and provider
/// - Amount Due card resolved from the latest approved quote
/// - Selectable demo payment options: Credit/Debit Card and Mobile Wallet
/// - Read-only dummy card values or "Use demo card" auto-fill action
/// - Strict eligibility check: payment locked until quote is approved and work is marked finished
/// - Duplicate tap prevention on "Pay Now"
/// - Simulated payment result recording without marking live payment or commission
/// - Back arrow returning directly to Booking Summary (Screen 8)
class OnlinePaymentScreen extends StatefulWidget {
  const OnlinePaymentScreen({
    super.key,
    this.booking,
    this.bookingId,
    this.cancellationMode = false,
  });

  final BookingModel? booking;
  final String? bookingId;
  final bool cancellationMode;

  @override
  State<OnlinePaymentScreen> createState() => _OnlinePaymentScreenState();
}

class _OnlinePaymentScreenState extends State<OnlinePaymentScreen> {
  late BookingModel _booking;
  bool _bookingUnavailable = false;
  String _selectedPaymentOption = 'card'; // 'card' or 'wallet'
  bool _isProcessing = false;
  bool _demoCardFilled = true;

  @override
  void initState() {
    super.initState();
    final booking = _resolveBooking();
    if (booking == null) {
      _bookingUnavailable = true;
      return;
    }
    _booking = booking;
    BookingRepository.repositoryRevision.addListener(_onRepositoryUpdated);
    _syncSelectedOptionWithBooking();

    // Reopen existing bill if already successfully paid
    if (_paymentRecorded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openBillScreen();
        }
      });
    }
  }

  @override
  void dispose() {
    BookingRepository.repositoryRevision.removeListener(_onRepositoryUpdated);
    super.dispose();
  }

  void _syncSelectedOptionWithBooking() {
    final method = _booking.selectedPaymentMethod ?? '';
    if (method.toLowerCase().contains('wallet')) {
      _selectedPaymentOption = 'wallet';
    } else if (method.toLowerCase().contains('card')) {
      _selectedPaymentOption = 'card';
    }
  }

  void _onRepositoryUpdated() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _booking = BookingRepository.getBookingById(_booking.id) ?? _booking;
          _syncSelectedOptionWithBooking();
        });
      }
    });
  }

  void _openBillScreen([BookingModel? target, bool fromOnlinePayment = false]) {
    final toOpen = target ?? _booking;
    if (widget.cancellationMode) {
      if (GoRouter.maybeOf(context) != null) {
        context.pushReplacement(bookingWorkflowRoute(toOpen.id, 'receipt'));
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => CustomerBookingWorkflowScreen(
              bookingId: toOpen.id,
              stage: 'receipt',
            ),
          ),
        );
      }
      return;
    }

    final fromParam = fromOnlinePayment ? '&from=online' : '';
    if (GoRouter.maybeOf(context) != null) {
      if (fromOnlinePayment) {
        context.push(
          '/nearfix/bookings/bill?id=${Uri.encodeComponent(toOpen.id)}$fromParam',
          extra: toOpen,
        );
      } else {
        context.pushReplacement(
          '/nearfix/bookings/bill?id=${Uri.encodeComponent(toOpen.id)}$fromParam',
          extra: toOpen,
        );
      }
    } else {
      if (fromOnlinePayment) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                CashOnDeliveryBillScreen(booking: toOpen, bookingId: toOpen.id),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) =>
                CashOnDeliveryBillScreen(booking: toOpen, bookingId: toOpen.id),
          ),
        );
      }
    }
  }

  BookingModel? _resolveBooking() {
    final id = widget.bookingId ?? widget.booking?.id;
    if (id == null) return null;
    return BookingRepository.getBookingById(id) ??
        (widget.booking?.id == id ? widget.booking : null);
  }

  bool get _isQuoteApproved => _booking.isQuoteApproved;

  bool get _isValidPaymentOption =>
      _selectedPaymentOption == 'card' || _selectedPaymentOption == 'wallet';

  String? _getPaymentIneligibilityReason() {
    if (widget.cancellationMode) {
      final state = _booking.customerLifecycle;
      return _booking.isSimulated &&
              _booking.status == BookingStatus.cancelled &&
              state != null &&
              state.cancellationTotal > 0 &&
              state.cancellationPaidAt == null &&
              _isValidPaymentOption
          ? null
          : 'Payment is unavailable for this booking.';
    }
    if (_booking.hasActualPayment) {
      return 'Payment has already been completed for this booking.';
    }
    if (_booking.isCancelledDeclinedOrExpired) {
      return 'Payment is unavailable for cancelled, declined, or expired bookings.';
    }
    if (!_booking.isProviderAccepted) {
      return 'Payment is unavailable until the provider accepts the booking.';
    }
    if (!_isQuoteApproved) {
      return 'Payment is locked until the itemized quote is approved.';
    }
    if (!_booking.isWorkFinished) {
      return 'Payment is unavailable until the provider marks the work finished.';
    }
    if (_booking.customerLifecycle != null && !_booking.usesOnlinePayment) {
      return 'Choose Online Payment from Booking Summary to continue.';
    }
    if (!_booking.isOnlinePaymentEligible) {
      return 'Payment is unavailable for this booking.';
    }
    if (!_isValidPaymentOption) {
      return 'Please select a valid demo payment method.';
    }
    return null;
  }

  bool get _isPaymentEligible => _getPaymentIneligibilityReason() == null;

  bool get _paymentRecorded => widget.cancellationMode
      ? _booking.customerLifecycle?.cancellationPaidAt != null
      : _booking.hasActualPayment;

  num get _approvedAmount => widget.cancellationMode
      ? _booking.customerLifecycle?.cancellationTotal ?? 0
      : _booking.effectiveAmount;

  String _formatCurrency(num amount) => NumberFormat.decimalPatternDigits(
    locale: 'en',
    decimalDigits: amount % 1 == 0 ? 0 : 2,
  ).format(amount);

  void _onBackTapped() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        '/nearfix/bookings/summary?id=${Uri.encodeComponent(_booking.id)}',
        extra: _booking,
      );
    }
  }

  Future<void> _onPayNowTapped() async {
    if (_isProcessing) return;
    _booking = BookingRepository.getBookingById(_booking.id) ?? _booking;
    // If already paid, reopen existing bill rather than generating another payment record
    if (_paymentRecorded) {
      _openBillScreen();
      return;
    }

    if (!_isPaymentEligible) {
      final blockedReason = _getPaymentIneligibilityReason();
      if (blockedReason != null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NearFixCustomerText(blockedReason),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // Simulate payment transaction processing
      await Future<void>.delayed(const Duration(milliseconds: 650));

      if (!mounted) return;

      if (widget.cancellationMode) {
        if (!CustomerBookingWorkflow.payDemoCancellation(_booking.id)) {
          throw StateError(
            'This cancellation is no longer eligible for payment.',
          );
        }
        _openBillScreen();
        return;
      }

      final chosenMethod = _selectedPaymentOption == 'wallet'
          ? 'Mobile Wallet (Demo)'
          : 'Credit / Debit Card (Demo)';

      final container = ProviderScope.containerOf(context, listen: false);
      final bookingApi = container.read(nearFixBookingApiRepositoryProvider);
      final jobs = await bookingApi.getJobs();
      final job = jobs
          .where((item) => item['bookingId']?.toString() == _booking.id)
          .firstOrNull;
      final jobId = job?['jobId']?.toString();
      if (jobId == null || jobId.isEmpty) {
        throw StateError('Live completed job not found.');
      }
      await bookingApi.payCard(
        jobId,
        payload: const {
          'testCardToken': 'NEARFIX_TEST_CARD_V1',
          'outcome': 'Paid',
        },
      );

      final updated = BookingRepository.isDemoMode
          ? BookingRepository.confirmDemoPayment(
              _booking.id,
              method: chosenMethod,
              allowBeforeCustomerConfirmation: true,
            )
          : () {
              final next = _booking.copyWith(
                status: _booking.customerLifecycle == null
                    ? null
                    : BookingStatus.completed,
                completionDateTime: _booking.customerLifecycle == null
                    ? null
                    : DateTime.now(),
                serviceProgress:
                    _booking.customerLifecycle == null ? null : 'Completed',
                paymentStatus: 'Paid (Simulated)',
                demoPaymentConfirmedAt: DateTime.now(),
                selectedPaymentMethod: chosenMethod,
                hasSavedBill: true,
                billReference: _booking.billReference ??
                    '#INV-${_booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
              );
              BookingRepository.updateBooking(next);
              return next;
            }();
      if (updated == null) {
        throw StateError('This booking is no longer eligible for payment.');
      }

      if (BookingRepository.isDemoMode && updated.isFinalAmountConfirmed) {
        DemoEarningsStore.recordCompletedService(updated);
        DemoEarningsStore.recordCustomerPayment(
          updated.id,
          method: chosenMethod,
        );
      }

      setState(() {
        _booking = updated;
        _isProcessing = false;
      });

      // Open Booking Bill for that same booking
      _openBillScreen(updated);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const NearFixCustomerText(
            'Payment simulation failed. No payment was recorded.',
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bookingUnavailable) {
      return Scaffold(
        appBar: AppBar(title: const NearFixCustomerText('Online Payment')),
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
                          // Green Demo Information Banner
                          _buildDemoNoticeBanner(),

                          const SizedBox(height: 12),

                          // Service Summary Card
                          _buildServiceSummaryCard(primaryService),

                          const SizedBox(height: 14),

                          // Amount Due Card (Resolved from approved quote)
                          _buildAmountDueCard(),

                          const SizedBox(height: 18),

                          // Payment Options Section
                          _buildPaymentOptionsHeader(),

                          const SizedBox(height: 10),

                          // Option 1: Credit / Debit Card
                          _buildCardOptionTile(),

                          const SizedBox(height: 10),

                          // Option 2: Mobile Wallet
                          _buildWalletOptionTile(),

                          const SizedBox(height: 80), // Clearance for button
                        ],
                      ),
                    ),
                  ),

                  // 3. Bottom Pinned Pay Now Button
                  _buildBottomPayBar(),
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
              key: const ValueKey('online_payment_back_button'),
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
            'Online Payment',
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
  // Green Demo Notice Banner (Matching Image 2 reference placement)
  // ---------------------------------------------------------------------------
  Widget _buildDemoNoticeBanner() {
    return Container(
      key: const ValueKey('demo_payment_banner'),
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
              Icons.verified_user_outlined,
              color: Color(0xFF16A34A),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo payment — No real money will be charged',
                  style: TextStyle(
                    color: Color(0xFF15803D),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                NearFixCustomerText(
                  'This is a simulated payment screen for testing and demo purposes only. Live card or wallet credentials are not processed.',
                  style: TextStyle(
                    color: Color(0xFF166534),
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
  // Service Summary Card
  // ---------------------------------------------------------------------------
  Widget _buildServiceSummaryCard(String primaryService) {
    return Container(
      key: const ValueKey('online_payment_service_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Service Artwork
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 72,
              height: 72,
              child: _buildServiceArtwork(primaryService, _booking.category),
            ),
          ),
          const SizedBox(width: 12),

          // Service details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '#${_booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: NearFixCustomerText(
                        _booking.category,
                        style: const TextStyle(
                          color: Color(0xFFC2410C),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _booking.serviceNames.join(' • '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.person_pin_rounded,
                      size: 14,
                      color: AppTheme.primaryOrange,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _booking.providerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${_booking.locationLabel} • ${_booking.location}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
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
    );
  }

  // ---------------------------------------------------------------------------
  // Amount Due Card (Resolved from approved quote)
  // ---------------------------------------------------------------------------
  Widget _buildAmountDueCard() {
    return Container(
      key: const ValueKey('online_payment_amount_card'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    const NearFixCustomerText(
                      'Amount Due',
                      style: TextStyle(
                        color: Color(0xFF475569),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const NearFixCustomerText(
                        'Approved Quote',
                        style: TextStyle(
                          color: Color(0xFF16A34A),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'LKR ${_formatCurrency(_approvedAmount)}',
                  key: const ValueKey('online_payment_amount_text'),
                  style: const TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                const NearFixCustomerText(
                  'Includes verified labour & travel charges',
                  style: TextStyle(color: Color(0xFF78716C), fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.account_balance_wallet_rounded,
                color: Color(0xFFD97706),
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Payment Options Header
  // ---------------------------------------------------------------------------
  Widget _buildPaymentOptionsHeader() {
    return const Row(
      children: [
        Expanded(
          child: NearFixCustomerText(
            'Select Demo Payment Method',
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Option 1: Credit / Debit Card Tile
  // ---------------------------------------------------------------------------
  Widget _buildCardOptionTile() {
    final isSelected = _selectedPaymentOption == 'card';

    return Container(
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? AppTheme.primaryOrange : const Color(0xFFE2E8F0),
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            key: const ValueKey('payment_option_card'),
            onTap: () {
              setState(() {
                _selectedPaymentOption = 'card';
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryOrange.withAlpha(25)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.credit_card_rounded,
                      color: isSelected
                          ? AppTheme.primaryOrange
                          : AppTheme.darkNavy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NearFixCustomerText(
                          'Credit / Debit Card',
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        NearFixCustomerText(
                          'Visa, Mastercard, Amex (Demo)',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: isSelected
                        ? AppTheme.primaryOrange
                        : const Color(0xFF94A3B8),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Card input simulation layout (shown when card is selected)
          if (isSelected) ...[
            const Divider(color: Color(0xFFFED7AA), height: 1),
            Container(
              key: const ValueKey('demo_card_details'),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: NearFixCustomerText(
                          'Demo Card Details (Simulation Only)',
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        key: const ValueKey('use_demo_card_button'),
                        onTap: () {
                          setState(() {
                            _demoCardFilled = true;
                          });
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: NearFixCustomerText(
                                'Demo test card filled (DEMO CARDHOLDER)',
                              ),
                              behavior: SnackBarBehavior.floating,
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFED7AA)),
                          ),
                          child: const NearFixCustomerText(
                            'Use Demo Card',
                            style: TextStyle(
                              color: Color(0xFFC2410C),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Card Number Field (Read-only / Simulated)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _demoCardFilled
                              ? '•••• •••• •••• 4242'
                              : 'Enter card number',
                          style: TextStyle(
                            color: _demoCardFilled
                                ? AppTheme.darkNavy
                                : const Color(0xFF94A3B8),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: _demoCardFilled ? 1.5 : 0,
                          ),
                        ),
                        const Icon(
                          Icons.credit_card_rounded,
                          color: Color(0xFF94A3B8),
                          size: 16,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Expiry and CVV Row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            _demoCardFilled ? '12 / 28' : 'MM / YY',
                            style: TextStyle(
                              color: _demoCardFilled
                                  ? AppTheme.darkNavy
                                  : const Color(0xFF94A3B8),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            _demoCardFilled ? 'CVV: •••' : 'CVV',
                            style: TextStyle(
                              color: _demoCardFilled
                                  ? AppTheme.darkNavy
                                  : const Color(0xFF94A3B8),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Cardholder Name Field (Read-only / Simulated)
                  Container(
                    key: const ValueKey('demo_cardholder_name_field'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _demoCardFilled
                              ? 'DEMO CARDHOLDER'
                              : 'Cardholder name',
                          style: TextStyle(
                            color: _demoCardFilled
                                ? AppTheme.darkNavy
                                : const Color(0xFF94A3B8),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: _demoCardFilled ? 0.5 : 0,
                          ),
                        ),
                        const Icon(
                          Icons.person_outline_rounded,
                          color: Color(0xFF94A3B8),
                          size: 16,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),
                  const NearFixCustomerText(
                    'Test card simulation. No live card details are stored or transmitted.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Option 2: Mobile Wallet Tile
  // ---------------------------------------------------------------------------
  Widget _buildWalletOptionTile() {
    final isSelected = _selectedPaymentOption == 'wallet';

    return Container(
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? AppTheme.primaryOrange : const Color(0xFFE2E8F0),
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            key: const ValueKey('payment_option_wallet'),
            onTap: () {
              setState(() {
                _selectedPaymentOption = 'wallet';
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryOrange.withAlpha(25)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: isSelected
                          ? AppTheme.primaryOrange
                          : AppTheme.darkNavy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NearFixCustomerText(
                          'Mobile Wallet',
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        NearFixCustomerText(
                          'e-Wallet / QR Payment (Demo)',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: isSelected
                        ? AppTheme.primaryOrange
                        : const Color(0xFF94A3B8),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          if (isSelected) ...[
            const Divider(color: Color(0xFFFED7AA), height: 1),
            Container(
              key: const ValueKey('demo_wallet_details'),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: const Row(
                children: [
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppTheme.primaryOrange,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: NearFixCustomerText(
                      'Simulated demo wallet. One-tap payment without external app credentials.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Bottom Pinned Pay Now Button
  // ---------------------------------------------------------------------------
  Widget _buildBottomPayBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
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
        child: ElevatedButton(
          key: const ValueKey('pay_now_button'),
          onPressed: _isProcessing ? null : _onPayNowTapped,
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
              child: _isProcessing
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
                            'Processing Demo Payment...',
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
                  : const NearFixCustomerText(
                      'Pay Now',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
            ),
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
              size: 32,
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
            child: Icon(Icons.bolt_rounded, color: Color(0xFFD97706), size: 32),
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
              size: 32,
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
            child: Icon(Icons.bolt_rounded, color: Color(0xFFD97706), size: 32),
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
              size: 32,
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
              size: 32,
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
              size: 32,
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
            child: Icon(Icons.lock_rounded, color: Color(0xFF475569), size: 32),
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
              size: 32,
            ),
          ),
        ),
      );
    }

    // Default Fallback
    return Container(
      color: const Color(0xFFF1F5F9),
      child: const Center(
        child: Icon(
          Icons.handyman_rounded,
          color: AppTheme.primaryOrange,
          size: 32,
        ),
      ),
    );
  }
}
