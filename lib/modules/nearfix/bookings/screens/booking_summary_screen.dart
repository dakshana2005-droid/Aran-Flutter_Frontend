import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../widgets/booking_response_dialogs.dart';
import '../../payments/screens/cash_on_delivery_bill_screen.dart';
import '../../payments/screens/online_payment_screen.dart';
import 'customer_booking_chat_screen.dart';

/// Screen 8: NearFix Customer Booking Summary Screen.
/// Displays submitted booking details, tracking progress, approved cost,
/// payment method selector, chat with provider, and read-only service details.
class BookingSummaryScreen extends StatefulWidget {
  const BookingSummaryScreen({super.key, this.booking, this.bookingId});

  final BookingModel? booking;
  final String? bookingId;

  @override
  State<BookingSummaryScreen> createState() => _BookingSummaryScreenState();
}

class _BookingSummaryScreenState extends State<BookingSummaryScreen> {
  String _selectedPaymentMethod = '';

  @override
  void initState() {
    super.initState();
    BookingRepository.repositoryRevision.addListener(_onRepositoryUpdated);
    final initialMethod = widget.booking?.selectedPaymentMethod ??
        _effectiveBooking.selectedPaymentMethod;
    if (initialMethod != null) {
      _selectedPaymentMethod = initialMethod;
    }
  }

  void _onRepositoryUpdated() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          if (_effectiveBooking.selectedPaymentMethod != null) {
            _selectedPaymentMethod = _effectiveBooking.selectedPaymentMethod!;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    BookingRepository.repositoryRevision.removeListener(_onRepositoryUpdated);
    super.dispose();
  }

  String get _currentPaymentMethod {
    final method = _effectiveBooking.selectedPaymentMethod;
    if (method != null && method.trim().isNotEmpty) {
      if (method == 'Cash on Delivery' || method == 'COD') {
        return 'Cash Payment';
      }
      return method;
    }
    if (_selectedPaymentMethod.isNotEmpty) {
      if (_selectedPaymentMethod == 'Cash on Delivery' ||
          _selectedPaymentMethod == 'COD') {
        return 'Cash Payment';
      }
      return _selectedPaymentMethod;
    }
    return 'Not Selected';
  }

  BookingModel get _effectiveBooking {
    if (widget.booking != null) {
      final found = BookingRepository.getBookingById(widget.booking!.id);
      if (found != null) return found;
      return widget.booking!;
    }
    if (widget.bookingId != null) {
      final found = BookingRepository.getBookingById(widget.bookingId!);
      if (found != null) return found;
    }
    final all = BookingRepository.getAllBookings();
    if (all.isNotEmpty) return all.first;

    // Resilient demo fallback if screen is accessed in isolation or direct route
    return _fallbackBooking;
  }

  late final BookingModel _fallbackBooking = BookingModel(
      id: widget.bookingId ?? 'NF-88241',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair', 'AC Gas Refill'],
      category: 'AC Repair',
      location: 'Colombo 03, Colombo',
      locationLabel: 'Home',
      scheduledDate: DateTime.now().add(const Duration(days: 2)),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.pendingConfirmation,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      isSimulated: true,
  );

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

  String _formatScheduledDateTime(DateTime date, String slot) {
    return '${_formatDate(date)} • $slot';
  }

  int _getProgressStepIndex(BookingModel booking) {
    if (booking.status == BookingStatus.completed || booking.isWorkFinished) {
      return 3; // Work Finished active
    }
    if (booking.status == BookingStatus.inProgress) {
      return 2; // On the Way active
    }
    if (booking.status == BookingStatus.confirmed ||
        booking.requestStatus == BookingRequestStatus.accepted) {
      return 1; // Provider Confirmed active
    }
    return 0; // Request Sent active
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

      if (fromParam == 'active' || _effectiveBooking.isActive) {
        context.go('/nearfix/bookings?tab=active');
      } else if (fromParam == 'pending' || _effectiveBooking.isPending) {
        context.go('/nearfix/bookings?tab=pending');
      } else if (_effectiveBooking.status == BookingStatus.completed) {
        context.go('/nearfix/bookings?tab=completed');
      } else {
        context.go('/nearfix/bookings/confirmation');
      }
    }
  }

  void _onServiceDetailsTapped() {
    final booking = _effectiveBooking;
    context.push(
      '/nearfix/services/details?providerId=${Uri.encodeComponent(booking.providerId)}&services=${Uri.encodeComponent(booking.serviceNames.join(','))}&location=${Uri.encodeComponent(booking.location)}&isReadOnly=true&openedFromBookingSummary=true&bookingId=${Uri.encodeComponent(booking.id)}',
      extra: {
        'providerId': booking.providerId,
        'services': List<String>.from(booking.serviceNames),
        'location': booking.location,
        'isReadOnly': true,
        'openedFromBookingSummary': true,
        'bookingId': booking.id,
        'approvedTotal': booking.estimatedTotal,
      },
    );
  }

  void _onChatWithProviderTapped() {
    final booking = _effectiveBooking;
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/bookings/chat?id=${Uri.encodeComponent(booking.id)}',
        extra: booking,
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CustomerBookingChatScreen(booking: booking),
        ),
      );
    }
  }

  Future<void> _onChoosePaymentMethodTapped() async {
    final booking = _effectiveBooking;
    if (booking.hasActualPayment) {
      context.push(
        '/nearfix/bookings/bill?id=${Uri.encodeComponent(booking.id)}',
        extra: booking,
      );
      return;
    }

    if (!_effectiveBooking.isQuoteApproved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Payment is unavailable until the quotation is approved.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final paymentMethods = [
      {
        'title': 'Cash Payment',
        'subtitle': 'Pay in cash after service completion',
        'icon': Icons.payments_rounded,
      },
      {
        'title': 'Online Payment',
        'subtitle': 'Pay online (Demo only)',
        'icon': Icons.credit_card_rounded,
      },
    ];

    String tempSelected = _currentPaymentMethod;

    final chosenMethod = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final canApply = paymentMethods.any(
              (method) => method['title'] == tempSelected,
            );
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Container(
                  key: const ValueKey('payment_method_sheet'),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(26)),
                  ),
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NearFixCustomerText(
                              'Choose Payment Method',
                              style: TextStyle(
                                color: AppTheme.darkNavy,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            NearFixCustomerText(
                              'Choose how you would like to pay for this service.',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('close_payment_sheet_button'),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFF94A3B8),
                        ),
                        splashRadius: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...paymentMethods.map((method) {
                    final title = method['title'] as String;
                    final subtitle = method['subtitle'] as String;
                    final icon = method['icon'] as IconData;
                    final isSelected = tempSelected == title;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        key: ValueKey('payment_tile_$title'),
                        onTap: () {
                          setSheetState(() {
                            tempSelected = title;
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFFF7ED)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryOrange
                                  : const Color(0xFFE2E8F0),
                              width: isSelected ? 1.6 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.primaryOrange.withAlpha(25)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  icon,
                                  color: isSelected
                                      ? AppTheme.primaryOrange
                                      : AppTheme.darkNavy,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    NearFixCustomerText(
                                      title,
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppTheme.primaryOrange
                                            : AppTheme.darkNavy,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    NearFixCustomerText(
                                      subtitle,
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 12,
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
                    );
                  }),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      key: const ValueKey('confirm_payment_method_button'),
                      onPressed: canApply
                          ? () => Navigator.of(sheetContext).pop(tempSelected)
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                      ),
                      child: SizedBox(
                        height: 38,
                        width: double.infinity,
                        child: Ink(
                          decoration: BoxDecoration(
                            color: canApply ? null : const Color(0xFF64748B),
                            gradient: canApply
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFFE5800),
                                      Color(0xFFF59E0B),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              if (canApply)
                                BoxShadow(
                                  color: const Color(0xFFFE5800).withAlpha(80),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                            ],
                          ),
                          child: const Center(
                            child: NearFixCustomerText(
                              'Apply Payment Method',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
          },
        );
      },
    );

    if (chosenMethod == null || !mounted || _effectiveBooking.hasActualPayment) {
      return;
    }

    setState(() {
      _selectedPaymentMethod = chosenMethod;
    });

    final isCash = chosenMethod == 'Cash Payment' ||
        chosenMethod == 'Cash on Delivery';

    final updatedBooking = _effectiveBooking.copyWith(
      selectedPaymentMethod:
          isCash ? 'Cash Payment' : chosenMethod,
      paymentStatus: isCash && _effectiveBooking.isPaymentPending
          ? 'Unpaid'
          : null,
    );
    BookingRepository.updateBooking(updatedBooking);

    if (chosenMethod == 'Online Payment') {
      // Open Screen 11 (Online Payment)
      if (GoRouter.maybeOf(context) != null) {
        await context.push(
          '/nearfix/payments/online?id=${Uri.encodeComponent(updatedBooking.id)}',
          extra: updatedBooking,
        );
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OnlinePaymentScreen(
              booking: updatedBooking,
              bookingId: updatedBooking.id,
            ),
          ),
        );
      }
      if (mounted) {
        setState(() {
          final refreshed = BookingRepository.getBookingById(updatedBooking.id);
          if (refreshed?.selectedPaymentMethod != null) {
            _selectedPaymentMethod = refreshed!.selectedPaymentMethod!;
          }
        });
      }
    } else {
      // Cash on Delivery opens Cash on Delivery Bill / Invoice screen
      if (GoRouter.maybeOf(context) != null) {
        await context.push(
          '/nearfix/bookings/bill?id=${Uri.encodeComponent(updatedBooking.id)}',
          extra: updatedBooking,
        );
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CashOnDeliveryBillScreen(
              booking: updatedBooking,
              bookingId: updatedBooking.id,
            ),
          ),
        );
      }
      if (mounted) {
        setState(() {
          final refreshed = BookingRepository.getBookingById(updatedBooking.id);
          if (refreshed?.selectedPaymentMethod != null) {
            _selectedPaymentMethod = refreshed!.selectedPaymentMethod!;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _effectiveBooking;
    final activeStep = _getProgressStepIndex(booking);
    final idBadgeText = booking.id.startsWith('#')
        ? booking.id
        : '#${booking.id.replaceAll('REQ-', '')}';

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
                  // Top Navigation Bar
                  _buildTopBar(),

                  // Scrollable Content
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Top Progress Tracker
                          if (booking.isRequestExpired)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: NearFixCustomerText(booking.outcomeTitle),
                              subtitle:
                                  NearFixCustomerText(booking.outcomeDescription),
                              trailing: IconButton(
                                tooltip: context.customerLabel(
                                  'Choose Another Provider',
                                ),
                                icon: const Icon(Icons.arrow_forward),
                                onPressed: () => context.push(
                                  '/nearfix/providers/top?category=${Uri.encodeComponent(booking.category)}&location=${Uri.encodeComponent(booking.location)}',
                                ),
                              ),
                            )
                          else
                            _buildProgressTracker(activeStep),
                          if (booking.isAwaitingAcceptance ||
                              booking.isRequestExpired)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: BookingCountdownWidget(
                                booking: booking,
                                compact: true,
                              ),
                            ),

                          const SizedBox(height: 14),

                          // 2. Booking Information Card
                          _buildBookingInfoCard(booking, idBadgeText),

                          const SizedBox(height: 10),

                          // Demo Simulation Tag
                          if (booking.isSimulated)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFFED7AA),
                                  ),
                                ),
                                child: const NearFixCustomerText(
                                  'Demo Mode: Booking request simulated',
                                  style: TextStyle(
                                    color: Color(0xFFC2410C),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                          const SizedBox(height: 14),

                          // 3. Orange Choose Payment Method Button
                          _buildPaymentMethodButton(),

                          const SizedBox(height: 14),

                          // 4. Two Bottom Buttons: Chat with Provider & Service Details
                          _buildBottomActionButtons(),

                          const SizedBox(height: 12),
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
  // Top Navigation Bar
  // ---------------------------------------------------------------------------
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Left Back Button
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const ValueKey('booking_summary_back_button'),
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

          // Centered Title
          const NearFixCustomerText(
            'Booking Summary',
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
  // 1. Top Progress Tracker
  // ---------------------------------------------------------------------------
  Widget _buildProgressTracker(int activeStep) {
    const steps = [
      'Request Sent',
      'Provider Confirmed',
      'On the Way',
      'Work Finished',
    ];

    return Container(
      key: const ValueKey('booking_progress_tracker'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Row of Nodes and Connecting Lines
          Row(
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                // Step Node Circle
                _buildStepNode(i, activeStep),

                // Connecting Line between nodes
                if (i < steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2.5,
                      color: (i < activeStep ||
                              (_effectiveBooking.status ==
                                      BookingStatus.confirmed &&
                                  i == 0))
                          ? AppTheme.primaryOrange
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
              ],
            ],
          ),

          const SizedBox(height: 8),

          // Row of Step Labels
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < steps.length; i++)
                Expanded(
                  child: NearFixCustomerText(
                    steps[i],
                    key: ValueKey('tracker_step_$i'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: i <= activeStep
                          ? AppTheme.darkNavy
                          : const Color(0xFF94A3B8),
                      fontSize: 10.5,
                      fontWeight: i <= activeStep
                          ? FontWeight.w700
                          : FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepNode(int index, int activeStep) {
    final isConfirmed = _effectiveBooking.status == BookingStatus.confirmed;
    final isPassed = index < activeStep || (isConfirmed && index <= 1);
    final isCurrent = index == activeStep && !isConfirmed;

    if (isPassed || isCurrent) {
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryOrange.withAlpha(70),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: isPassed
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
              : Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
        ),
      );
    }

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: Color(0xFFCBD5E1),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Booking Information Card
  // ---------------------------------------------------------------------------
  Widget _buildBookingInfoCard(BookingModel booking, String idBadgeText) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;

    return Container(
      key: const ValueKey('booking_information_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header: Title + ID Badge
          LayoutBuilder(
            builder: (context, constraints) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: NearFixCustomerText(
                    'Booking Information',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  key: const ValueKey('booking_id_badge'),
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.65,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: Text(
                    idBadgeText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFC2410C),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),

          // Provider Row
          Row(
            children: [
              NearFixProviderAvatar(
                providerId: booking.providerId,
                providerName: booking.providerName,
                avatarAsset: booking.providerAvatar,
                size: 46,
                borderWidth: 1.6,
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
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        NearFixCustomerText(
                          booking.category,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: Color(0xFF94A3B8),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF0284C7),
                          size: 13,
                        ),
                        const SizedBox(width: 3),
                        const NearFixCustomerText(
                          'Verified',
                          style: TextStyle(
                            color: Color(0xFF0284C7),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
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
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),

          // Service and Sub-services Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.build_circle_rounded,
                  color: AppTheme.primaryOrange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Service & Items',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      primaryService,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: booking.serviceNames.map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            s,
                            style: const TextStyle(
                              color: Color(0xFF334155),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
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

          // Scheduled Date & Time Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: AppTheme.primaryOrange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Scheduled Date & Time',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatScheduledDateTime(
                        booking.scheduledDate,
                        booking.timeSlot,
                      ),
                      key: const ValueKey('booking_summary_datetime'),
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14,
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

          // Service Location Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppTheme.primaryOrange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Service Location',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${booking.locationLabel} • ${booking.location}',
                      key: const ValueKey('booking_summary_location'),
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (!booking.isActive || booking.hasActualPayment) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(color: Color(0xFFF1F5F9), height: 1),
            ),

            // Payment Method Section
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.payments_rounded,
                    color: AppTheme.primaryOrange,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NearFixCustomerText(
                        'Payment Method',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Flexible(
                            child: NearFixCustomerText(
                              _currentPaymentMethod,
                              key: const ValueKey(
                                'booking_summary_payment_method',
                              ),
                              style: const TextStyle(
                                color: AppTheme.darkNavy,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_currentPaymentMethod != 'Not Selected')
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
                              child: const NearFixCustomerText(
                                'Demo',
                                style: TextStyle(
                                  color: Color(0xFFC2410C),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const NearFixCustomerText(
                            'Payment Status: ',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          NearFixCustomerText(
                            booking.displayPaymentStatus,
                            key: const ValueKey(
                              'booking_summary_payment_status',
                            ),
                            style: TextStyle(
                              color: booking.hasActualPayment
                                  ? const Color(0xFF16A34A)
                                  : (booking.isPaymentPending
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF64748B)),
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
          ],

          const SizedBox(height: 16),

          // Total Amount (Approved / Awaiting Quote) Box
          Container(
            key: const ValueKey('booking_total_approved_section'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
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
                        runSpacing: 4,
                        children: [
                          NearFixCustomerText(
                            booking.isActive &&
                                    !booking.hasActualPayment &&
                                    booking.isQuoteApproved
                                ? 'Quoted Amount'
                                : booking.amountLabel,
                            style: const TextStyle(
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
                              color: booking.isQuoteApproved
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: NearFixCustomerText(
                              booking.isQuoteApproved
                                  ? 'Approved'
                                  : 'Awaiting Quote Approval',
                              style: TextStyle(
                                color: booking.isQuoteApproved
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFD97706),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        booking.isQuoteApproved
                            ? 'LKR ${_formatCurrency(booking.approvedQuoteAmount ?? booking.effectiveAmount)}'
                            : (booking.hasEstimatedAmount
                                ? 'LKR ${_formatCurrency(booking.estimatedTotal)}'
                                : 'Estimate Unavailable'),
                        key: const ValueKey('booking_total_approved_text'),
                        style: TextStyle(
                          color: booking.isQuoteApproved
                              ? AppTheme.primaryOrange
                              : const Color(0xFF92400E),
                          fontSize: booking.isQuoteApproved ? 20 : 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (!booking.isQuoteApproved) ...[
                        const SizedBox(height: 2),
                        const NearFixCustomerText(
                          'Subject to final quotation',
                          style: TextStyle(
                            color: Color(0xFF78716C),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: booking.isQuoteApproved
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      booking.isQuoteApproved
                          ? Icons.check_circle_rounded
                          : Icons.hourglass_top_rounded,
                      color: booking.isQuoteApproved
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFD97706),
                      size: 22,
                    ),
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
  // 3. Orange Choose Payment Method Button
  // ---------------------------------------------------------------------------
  Widget _buildPaymentMethodButton() {
    final isCancelled = _effectiveBooking.status == BookingStatus.cancelled ||
        _effectiveBooking.isCancelledBeforeAcceptance;

    if (isCancelled) {
      return InkWell(
        key: const ValueKey('choose_payment_method_button'),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: NearFixCustomerText(
                'Payment is unavailable for cancelled requests.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: const Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFF64748B),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: NearFixCustomerText(
                      'Payment Locked (Request Cancelled)',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3),
              NearFixCustomerText(
                'This booking request has been cancelled.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      key: const ValueKey('choose_payment_method_button'),
      onTap: _onChoosePaymentMethodTapped,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 52,
        width: double.infinity,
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.payment_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Flexible(
              child: NearFixCustomerText(
                'Choose Payment Method',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Two Bottom Buttons: Chat with Provider & Service Details
  // ---------------------------------------------------------------------------
  Widget _buildBottomActionButtons() {
    return Row(
      children: [
        // Chat with Provider Button
        Expanded(
          child: OutlinedButton(
            key: const ValueKey('chat_with_provider_button'),
            onPressed: _onChatWithProviderTapped,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 13),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppTheme.darkNavy,
                  size: 17,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: NearFixCustomerText(
                    'Chat with Provider',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Service Details Button
        Expanded(
          child: OutlinedButton(
            key: const ValueKey('service_details_button'),
            onPressed: _onServiceDetailsTapped,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppTheme.primaryOrange, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 13),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.description_outlined,
                  color: AppTheme.primaryOrange,
                  size: 17,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: NearFixCustomerText(
                    'Service Details',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.primaryOrange,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
