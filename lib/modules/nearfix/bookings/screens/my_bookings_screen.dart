import 'customer_booking_chat_screen.dart';
import '../../providers/repositories/provider_repository.dart';
import '../models/customer_chat.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/customer_lifecycle_ui.dart';
import '../repositories/customer_booking_workflow.dart';
import 'package:intl/intl.dart';
import '../../payments/screens/cash_on_delivery_bill_screen.dart';
import 'customer_booking_workflow_screen.dart';
import '../../feedback/screens/booking_review_screens.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../home/widgets/nearfix_bottom_nav_bar.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../widgets/booking_response_dialogs.dart';
import 'cancellation_details_screen.dart';

/// Filter tabs for My Bookings screen
enum BookingFilterTab {
  pending,
  active,
  completed,
  cancelled,
}

/// Screen: NearFix Customer My Bookings Screen (Image 3).
/// Displays customer bookings segmented by status:
/// - Pending (Awaiting confirmation)
/// - Active (Accepted or In Progress)
/// - Completed (Finished / confirmed)
/// - Cancelled (Cancelled bookings)
///
/// Each booking card features:
/// - Service artwork thumbnail, service name, status badge
/// - Provider name, avatar, rating
/// - Scheduled date/time & location
/// - Payment badge & amount
/// - View Bill button (reopens existing Booking Bill from Image 1) or View Summary
/// - Cancel button for eligible bookings with confirmation dialog
///
/// Bottom navigation bar has Bookings tab highlighted in orange.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({
    super.key,
    this.initialTab = BookingFilterTab.active,
    this.highlightBookingId,
  });

  final BookingFilterTab initialTab;
  final String? highlightBookingId;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  late List<BookingModel> _bookings;
  late BookingFilterTab _selectedTab;
  String? _expandedPendingBookingId;
  StreamSubscription<BookingResponseEvent>? _responseSubscription;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _loadBookings();
    BookingRepository.repositoryRevision.addListener(_loadBookings);

    _responseSubscription = BookingRepository.responseStream.listen((event) {
      if (!mounted) return;
      _loadBookings();
      _handleResponseEvent(event.booking, event.type);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialResponsePopups();
    });
  }

  @override
  void didUpdateWidget(covariant MyBookingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedTab = widget.initialTab;
      _loadBookings();
    }
  }

  @override
  void dispose() {
    BookingRepository.repositoryRevision.removeListener(_loadBookings);
    _responseSubscription?.cancel();
    super.dispose();
  }

  void _handleResponseEvent(BookingModel booking, BookingResponseType type) {
    if (!mounted) return;
    final current = BookingRepository.getBookingById(booking.id) ?? booking;
    if (current.hasShownResponsePopup) return;
    BookingRepository.markResponsePopupShown(current.id);

    Widget dialogChild;
    switch (type) {
      case BookingResponseType.accepted:
        dialogChild = BookingAcceptedDialog(booking: current);
        break;
      case BookingResponseType.declined:
        dialogChild = RequestDeclinedDialog(booking: current);
        break;
      case BookingResponseType.expired:
        dialogChild = RequestExpiredDialog(booking: current);
        break;
    }

    showNearFixDialog<void>(
      context: context,
      child: dialogChild,
    ).then((_) {
      if (mounted) _loadBookings();
    });
  }

  void _checkInitialResponsePopups() {
    if (!mounted) return;
    for (final b in _bookings) {
      if (!b.hasShownResponsePopup) {
        if (b.requestStatus == BookingRequestStatus.accepted) {
          _handleResponseEvent(b, BookingResponseType.accepted);
          break;
        } else if (b.requestStatus == BookingRequestStatus.declined) {
          _handleResponseEvent(b, BookingResponseType.declined);
          break;
        } else if (b.requestStatus == BookingRequestStatus.expired) {
          _handleResponseEvent(b, BookingResponseType.expired);
          break;
        }
      }
    }
  }

  void _loadBookings() {
    setState(() {
      _bookings = BookingRepository.getAllBookings();
    });
  }

  int get _pendingCount => _bookings.where((b) => b.isPending).length;

  int get _activeCount => _bookings.where((b) => b.isActive).length;

  int get _completedCount =>
      _bookings.where((b) => b.status == BookingStatus.completed).length;

  int get _cancelledCount =>
      _bookings.where((b) => b.status == BookingStatus.cancelled).length;

  List<BookingModel> get _filteredBookings {
    switch (_selectedTab) {
      case BookingFilterTab.pending:
        return _bookings.where((b) => b.isPending).toList();
      case BookingFilterTab.active:
        final active = _bookings.where((b) => b.isActive).toList();
        final highlighted = active.indexWhere((booking) => booking.id == widget.highlightBookingId);
        if (highlighted > 0) active.insert(0, active.removeAt(highlighted));
        return active;
      case BookingFilterTab.completed:
        return _bookings
            .where((b) => b.status == BookingStatus.completed)
            .toList();
      case BookingFilterTab.cancelled:
        return _bookings
            .where((b) => b.status == BookingStatus.cancelled)
            .toList();
    }
  }

  void _onBackTapped() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/nearfix/home');
    }
  }

  void _openBill(BookingModel booking, {String fromTab = 'active'}) {
    context.push(
      '/nearfix/bookings/bill?id=${Uri.encodeComponent(booking.id)}&from=$fromTab',
      extra: booking,
    ).then((_) {
      if (mounted) _loadBookings();
    });
  }

  void _openSummary(BookingModel booking, {String fromTab = 'active'}) {
    context.push(
      '/nearfix/bookings/summary?id=${Uri.encodeComponent(booking.id)}&from=$fromTab',
      extra: booking,
    ).then((_) {
      if (mounted) _loadBookings();
    });
  }

  void _openCancellationDetails(BookingModel booking) {
    if (booking.customerLifecycle != null) {
      openBookingWorkflow(context, booking.id, 'cancel');
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/nearfix/bookings/cancellation-details?id=${Uri.encodeComponent(booking.id)}',
        extra: booking,
      ).then((_) {
        if (mounted) _loadBookings();
      });
    } else {
      Navigator.of(context)
          .push(
        MaterialPageRoute<void>(
          builder: (_) => CancellationDetailsScreen(
            booking: booking,
            bookingId: booking.id,
          ),
        ),
      )
          .then((_) {
        if (mounted) _loadBookings();
      });
    }
  }

  Future<void> _showCancelDialog(BookingModel booking) async {
    if (booking.customerLifecycle != null) {
      openBookingWorkflow(context, booking.id, 'cancel');
      return;
    }
    if (booking.status == BookingStatus.completed ||
        booking.status == BookingStatus.cancelled) {
      return;
    }

    final isAwaiting = booking.isAwaitingAcceptance;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: NearFixCustomerText(
          isAwaiting ? 'Cancel Booking Request?' : 'Cancel this booking?',
          style: const TextStyle(
            color: AppTheme.darkNavy,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          isAwaiting
              ? 'Are you sure you want to cancel this booking request?'
              : 'Are you sure you want to cancel this booking?',
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('keep_booking_button'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: NearFixCustomerText(
              isAwaiting ? 'Keep Request' : 'Keep Booking',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            key: const ValueKey('confirm_cancellation_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: NearFixCustomerText(
              isAwaiting ? 'Yes, Cancel Request' : 'Confirm Cancellation',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = BookingRepository.cancelBooking(
        booking.id,
        reason: isAwaiting
            ? 'Cancelled by customer before provider acceptance'
            : 'Cancelled by customer',
        cancelledBy: 'Customer',
      );
      if (success) {
        _loadBookings();
        setState(() {
          _selectedTab = BookingFilterTab.cancelled;
        });

        final isPaid = booking.hasActualPayment;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NearFixCustomerText(
              isAwaiting
                  ? 'Booking request cancelled (Simulated).'
                  : (isPaid
                      ? 'Booking cancelled. Refund under review (Simulated).'
                      : 'Booking cancelled successfully (Simulated).'),
            ),
            backgroundColor: AppTheme.darkNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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

  String _formatCurrency(num amount) {
    final whole = amount.toInt();
    final s = whole.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return s.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  String _statusDisplay(BookingStatus status) {
    switch (status) {
      case BookingStatus.pendingConfirmation:
        return 'Pending';
      case BookingStatus.confirmed:
        return 'Active';
      case BookingStatus.inProgress:
        return 'Active';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color _statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pendingConfirmation:
        return const Color(0xFFD97706);
      case BookingStatus.confirmed:
      case BookingStatus.inProgress:
        return const Color(0xFF2563EB);
      case BookingStatus.completed:
        return const Color(0xFF16A34A);
      case BookingStatus.cancelled:
        return const Color(0xFFDC2626);
    }
  }

  Color _statusBgColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pendingConfirmation:
        return const Color(0xFFFEF3C7);
      case BookingStatus.confirmed:
      case BookingStatus.inProgress:
        return const Color(0xFFEFF6FF);
      case BookingStatus.completed:
        return const Color(0xFFDCFCE7);
      case BookingStatus.cancelled:
        return const Color(0xFFFEE2E2);
    }
  }

  String _resolveServiceImage(BookingModel booking) {
    final cat = booking.category.toLowerCase();
    final sName = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first.toLowerCase()
        : '';

    if (cat.contains('ac') || sName.contains('ac')) {
      return 'assets/images/nearfix/action_ac_repair.jpg';
    } else if (cat.contains('elect') ||
        sName.contains('wir') ||
        sName.contains('elect')) {
      return 'assets/images/nearfix/action_wiring_repair.jpg';
    } else if (cat.contains('plumb') ||
        sName.contains('pipe') ||
        sName.contains('plumb')) {
      return 'assets/images/nearfix/action_plumbing.jpg';
    } else if (cat.contains('paint') || sName.contains('paint')) {
      return 'assets/images/nearfix/action_painting.jpg';
    } else if (cat.contains('clean') || sName.contains('clean')) {
      return 'assets/images/nearfix/action_cleaning.jpg';
    } else if (cat.contains('appliance') || sName.contains('appliance')) {
      return 'assets/images/nearfix/action_appliance.jpg';
    } else if (cat.contains('lock') || sName.contains('lock')) {
      return 'assets/images/nearfix/action_locksmith.jpg';
    } else if (cat.contains('vehic') ||
        sName.contains('car') ||
        sName.contains('bike')) {
      return 'assets/icons/nearfix/vehicle_service.png';
    } else if (cat.contains('pest')) {
      return 'assets/icons/nearfix/pest_control.png';
    }
    return 'assets/icons/nearfix/ac_repair.png';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate neutral background for web frame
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
              bottom: false,
              child: Column(
                children: [
                  // 1. Header with rounded back button, centered title, NO notification bell
                  _buildTopBar(),

                  // 2. Booking status filter tabs (Pending, Active, Completed, Cancelled)
                  _buildStatusFilterTabs(),

                  const SizedBox(height: 8),

                  // 3. Filtered bookings list or empty state
                  Expanded(
                    child: _filteredBookings.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            key: const ValueKey('my_bookings_list'),
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                            physics: const BouncingScrollPhysics(),
                            itemCount: _filteredBookings.length,
                            separatorBuilder: (_, index) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              return _buildBookingCard(_filteredBookings[index]);
                            },
                          ),
                  ),

                  // 4. Pinned Bottom Navigation Bar (Bookings index 2 highlighted in orange)
                  NearFixBottomNavBar(
                    currentIndex: 2,
                    onTap: (index) {
                      if (index == 0) {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/nearfix/home');
                        }
                      } else if (index == 2) {
                        // Already on Bookings tab
                      } else {
                        final labels = [
                          'Home',
                          'Services',
                          'Bookings',
                          'Chat',
                          'Profile',
                        ];
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${labels[index]} coming soon'),
                            duration: const Duration(milliseconds: 800),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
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
  // Top App Bar: Rounded Back Button, Centered Title (NO notification bell)
  // ---------------------------------------------------------------------------
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const ValueKey('my_bookings_back_button'),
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
                      color: Color(0x0A000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.darkNavy,
                  size: 20,
                ),
              ),
            ),
          ),
          const NearFixCustomerText(
            'My Bookings',
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Status Filter Tabs: Pending, Active, Completed, Cancelled
  // ---------------------------------------------------------------------------
  Widget _buildStatusFilterTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildTabItem(
            tab: BookingFilterTab.pending,
            label: 'Pending',
            count: _pendingCount,
          ),
          _buildTabItem(
            tab: BookingFilterTab.active,
            label: 'Active',
            count: _activeCount,
          ),
          _buildTabItem(
            tab: BookingFilterTab.completed,
            label: 'Completed',
            count: _completedCount,
          ),
          _buildTabItem(
            tab: BookingFilterTab.cancelled,
            label: 'Cancelled',
            count: _cancelledCount,
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required BookingFilterTab tab,
    required String label,
    required int count,
  }) {
    final isSelected = _selectedTab == tab;

    return Expanded(
      child: InkWell(
        key: ValueKey('tab_${tab.name}'),
        onTap: () {
          setState(() {
            _selectedTab = tab;
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
            color: isSelected ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFFFE5800).withAlpha(60),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  NearFixCustomerText(
                    label,
                    style: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFF475569),
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withAlpha(60)
                          : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color:
                            isSelected ? Colors.white : const Color(0xFF64748B),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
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
  // Empty State
  // ---------------------------------------------------------------------------
  Widget _buildEmptyState() {
    String title;
    String description;
    IconData icon;

    switch (_selectedTab) {
      case BookingFilterTab.pending:
        title = 'No Pending Bookings';
        description =
            'You have no booking requests currently awaiting provider confirmation.';
        icon = Icons.hourglass_empty_rounded;
        break;
      case BookingFilterTab.active:
        title = 'No Active Bookings';
        description =
            'You have no active or in-progress bookings at the moment.';
        icon = Icons.handyman_outlined;
        break;
      case BookingFilterTab.completed:
        title = 'No Completed Bookings';
        description =
            'Completed services and finalized bills will appear here.';
        icon = Icons.task_alt_rounded;
        break;
      case BookingFilterTab.cancelled:
        title = 'No Cancelled Bookings';
        description = 'You have not cancelled any service bookings.';
        icon = Icons.cancel_outlined;
        break;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: const Color(0xFF94A3B8),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            NearFixCustomerText(
              title,
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            NearFixCustomerText(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => context.go('/nearfix/home'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                elevation: 0,
              ),
              child: const NearFixCustomerText(
                'Browse Services',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Booking Card Routing: Pending vs Active vs Standard
  // ---------------------------------------------------------------------------
  Widget _buildBookingCard(BookingModel booking) {
    if (_selectedTab == BookingFilterTab.pending) {
      return _buildPendingBookingCard(booking);
    } else if (_selectedTab == BookingFilterTab.active) {
      return _buildActiveBookingCard(booking);
    } else if (_selectedTab == BookingFilterTab.cancelled) {
      return _buildCancelledBookingCard(booking);
    }
    return _buildStandardBookingCard(booking);
  }

  // ---------------------------------------------------------------------------
  // Cancelled Booking Card: Matches reference design with red Cancelled badge
  // and single full-width orange View Cancellation Details button.
  // ---------------------------------------------------------------------------
  Widget _buildCancelledBookingCard(BookingModel booking) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;
    final isExpired = booking.requestStatus == BookingRequestStatus.expired;
    final isDeclined = booking.requestStatus == BookingRequestStatus.declined;
    final showPaymentInfo =
        booking.hasActualPayment && !booking.isCancelledBeforeAcceptance;

    return Container(
      key: ValueKey('booking_card_${booking.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Service Image Thumbnail + Info + Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Service artwork thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 68,
                        height: 68,
                        color: const Color(0xFFF1F5F9),
                        child: Image.asset(
                          _resolveServiceImage(booking),
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => const Center(
                            child: Icon(
                              Icons.home_repair_service_rounded,
                              color: AppTheme.primaryOrange,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Service details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  primaryService,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.darkNavy,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Status badge: Cancelled, Declined, or Expired
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: booking.requestStatus ==
                                          BookingRequestStatus.expired
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: NearFixCustomerText(
                                  booking.outcomeTitle,
                                  style: TextStyle(
                                    color: booking.requestStatus ==
                                            BookingRequestStatus.expired
                                        ? const Color(0xFFD97706)
                                        : const Color(0xFFDC2626),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Provider name & rating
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
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFF59E0B),
                                size: 15,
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
                          const SizedBox(height: 5),

                          // Scheduled date & time
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),

                          // Location
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  booking.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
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

                // If the booking was cancelled/declined/expired before provider acceptance,
                // or if no actual payment transaction was recorded:
                // Remove Payment Pending / Not Paid / Paid badges, remove refund badges,
                // remove payment amount, remove payment row & divider.
                // Display only the request outcome information.
                if (!showPaymentInfo) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: ValueKey('cancellation_outcome_${booking.id}'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isExpired
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isExpired
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFFECACA),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isExpired
                              ? Icons.hourglass_bottom_rounded
                              : (isDeclined
                                  ? Icons.cancel_outlined
                                  : Icons.info_outline_rounded),
                          size: 16,
                          color: isExpired
                              ? const Color(0xFFD97706)
                              : const Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NearFixCustomerText(
                                booking.outcomeTitle,
                                key: ValueKey('outcome_title_${booking.id}'),
                                style: TextStyle(
                                  color: isExpired
                                      ? const Color(0xFF92400E)
                                      : const Color(0xFF991B1B),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                booking.cancellationReason?.trim().isNotEmpty == true
                                    ? booking.outcomeDescription
                                    : context.customerLabel(booking.outcomeDescription),
                                key: ValueKey('outcome_desc_${booking.id}'),
                                style: TextStyle(
                                  color: isExpired
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFFB91C1C),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // 2. If booking was cancelled after a successful payment:
                  // Preserve actual recorded payment information and display recorded refund status if available.
                  const SizedBox(height: 8),
                  Container(
                    key: ValueKey('cancellation_outcome_${booking.id}'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFFECACA),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NearFixCustomerText(
                                booking.outcomeTitle,
                                key: ValueKey('outcome_title_${booking.id}'),
                                style: const TextStyle(
                                  color: Color(0xFF991B1B),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                booking.cancellationReason?.trim().isNotEmpty == true
                                    ? booking.outcomeDescription
                                    : context.customerLabel(booking.outcomeDescription),
                                key: ValueKey('outcome_desc_${booking.id}'),
                                style: const TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(color: Color(0xFFF1F5F9), height: 1),
                  ),

                  // Preserved Payment Records Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: NearFixCustomerText(
                                booking.displayPaymentStatus,
                                style: const TextStyle(
                                  color: Color(0xFF166534),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (booking.refundStatus != null &&
                                booking.refundStatus!.trim().isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  booking.refundStatus!,
                                  style: const TextStyle(
                                    color: Color(0xFF1D4ED8),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      Text(
                        'LKR ${_formatCurrency(booking.effectiveAmount)}',
                        key: ValueKey('cancelled_card_amount_${booking.id}'),
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Action Buttons Bar at bottom of card: Single full-width orange View Cancellation Details button
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border(
                top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 38,
              child: ElevatedButton(
                key: ValueKey('view_cancellation_details_button_${booking.id}'),
                onPressed: () => _openCancellationDetails(booking),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryOrange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: EdgeInsets.zero,
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 16,
                        ),
                        SizedBox(width: 5),
                        NearFixCustomerText(
                          'View Cancellation Details',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Active Booking Card: Matches reference design with light-green info container
  // and single full-width View Summary button (Chat with Provider completely removed)
  // ---------------------------------------------------------------------------
  Widget _buildActiveBookingCard(BookingModel booking) {
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;

    final progressTitle = booking.progressTitle;
    final showWorkProgress = booking.customerLifecycle != null &&
        booking.status == BookingStatus.inProgress &&
        !booking.isWorkFinished && !booking.isCancellationPending &&
        progressTitle == 'Work in Progress';

    final progressDesc = booking.progressDescription;

    return Container(
      key: ValueKey('booking_card_${booking.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: booking.id == widget.highlightBookingId
              ? AppTheme.primaryOrange
              : const Color(0xFFE2E8F0),
          width: 1.0,
        ),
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Service Artwork Thumbnail + Info + Top-Right Status Badge: Active (Green)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Service artwork thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 68,
                        height: 68,
                        color: const Color(0xFFF1F5F9),
                        child: Image.asset(
                          _resolveServiceImage(booking),
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => const Center(
                            child: Icon(
                              Icons.home_repair_service_rounded,
                              color: AppTheme.primaryOrange,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Service & Provider details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  booking.isWorkflowDemo
                                      ? '${context.customerLabel('Demo')} · $primaryService'
                                      : primaryService,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.darkNavy,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Top-Right Status Badge: Active (Green)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const NearFixCustomerText(
                                  'Active',
                                  style: TextStyle(
                                    color: Color(0xFF16A34A),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Provider Name & Rating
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
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFF59E0B),
                                size: 15,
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

                // Soft Light-Green Information Container
                Container(
                  key: ValueKey('active_info_container_${booking.id}'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFBBF7D0),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Heading with green check icon
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: NearFixCustomerText(
                              'Provider Accepted Your Booking',
                              style: TextStyle(
                                color: Color(0xFF14532D),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Current status with wrench icon
                      Row(
                        children: [
                          const Icon(
                            Icons.build_rounded,
                            size: 14,
                            color: Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: context.customerLabel('Current status: '),
                                style: const TextStyle(
                                  color: Color(0xFF334155),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                children: [
                                  TextSpan(
                                    text: context.customerLabel(progressTitle),
                                    style: const TextStyle(
                                      color: Color(0xFF15803D),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Dynamic supporting description text
                      Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: NearFixCustomerText(
                          progressDesc,
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            height: 1.35,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Scheduled Date & Time
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Location
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        booking.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                if (showWorkProgress) ...[
                  LifecyclePanel(
                    tint: const Color(0xFFFFF7ED),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.handyman_outlined, color: AppTheme.primaryOrange),
                      const SizedBox(height: 6),
                      const NearFixCustomerText('Your service provider is currently working on your service.'),
                      const SizedBox(height: 8),
                      for (final (label, done) in [
                        ('Provider Confirmed', booking.isProviderAccepted),
                        ('Arrival Confirmed', booking.customerLifecycle!.arrivalConfirmedAt != null),
                        ('Work in Progress', false),
                        ('Work Finished', false),
                      ])
                        ListTile(
                          dense: true, contentPadding: EdgeInsets.zero,
                          leading: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: done ? Colors.green : label == 'Work in Progress' ? AppTheme.primaryOrange : Colors.grey),
                          title: NearFixCustomerText(label),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
                // Amount & Payment Status Row
                if (showWorkProgress)
                  LifecyclePanel(
                    tint: const Color(0xFFFFFBEB),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      NearFixCustomerText(booking.isWorkflowDemo && booking.isQuoteApproved && !booking.hasActualPayment
                          ? 'Final Amount' : booking.amountLabel),
                      if (booking.isQuoteApproved) const NearFixCustomerText('Approved'),
                      Text('LKR ${_formatCurrency(booking.effectiveAmount)}', style: const TextStyle(
                        color: AppTheme.primaryOrange, fontSize: 25, fontWeight: FontWeight.w800,
                      )),
                      NearFixCustomerText(booking.displayPaymentStatus),
                    ]),
                  )
                else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Left: Label (Approved Amount / Estimated Amount) + Supporting Text
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          NearFixCustomerText(
                            booking.isWorkflowDemo &&
                                    booking.isQuoteApproved &&
                                    !booking.hasActualPayment
                                ? 'Final Amount'
                                : booking.amountLabel,
                            key: ValueKey('active_card_amount_label_${booking.id}'),
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          NearFixCustomerText(
                            booking.displayPaymentStatus,
                            key: const ValueKey('active_card_payment_supporting_text'),
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Right: Actual saved amount
                    Flexible(
                      child: Text(
                        booking.effectiveAmount > 0
                            ? 'LKR ${_formatCurrency(booking.effectiveAmount)}'
                            : 'Estimate Unavailable',
                        key: ValueKey('active_card_amount_${booking.id}'),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: booking.effectiveAmount > 0
                              ? AppTheme.darkNavy
                              : const Color(0xFF64748B),
                          fontSize: booking.effectiveAmount > 0
                              ? 15.5
                              : 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),

              ],
            ),
          ),

          if (showWorkProgress) _workProgressActions(booking),
          // Bottom Action Bar: Full-width View Summary Button (Chat button removed, no gaps)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border(
                top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton(
                key: ValueKey('view_summary_button_${booking.id}'),
                onPressed: () => _openSummary(booking, fromTab: 'active'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFEA900B), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  foregroundColor: const Color(0xFF161B35),
                  elevation: 0,
                  padding: EdgeInsets.zero,
                ),
                child: const NearFixCustomerText(
                  'View Summary',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF161B35),
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Pending Booking Card: Expandable with Sub-State Detail & Action Buttons
  // ---------------------------------------------------------------------------
  Widget _workProgressActions(BookingModel booking) {
    final provider = ProviderRepository.allProviders.where((item) => item.id == booking.providerId).firstOrNull;
    final phone = provider?.phone;
    final canChat = mayOpenCustomerChat(booking);
    final canCall = booking.isContactAuthorized && phone != null && phone.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(children: [
        LifecycleAction(label: 'Track Booking',
          onPressed: () => openBookingWorkflow(context, booking.id, 'track')),
        if (canChat || canCall) ...[
          const SizedBox(height: 10),
          IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (canChat)
              Expanded(child: LifecycleAction(label: 'Chat with Provider', outlined: true,
                onPressed: () => CustomerBookingChatScreen.open(context, booking.id))),
            if (canChat && canCall)
              const SizedBox(width: 10),
            if (canCall)
              Expanded(child: LifecycleAction(label: 'Call Provider', outlined: true,
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)))),
          ])),
        ],
        if (CustomerBookingWorkflow.cancellationOption(booking) != null) ...[
          const SizedBox(height: 10),
          LifecycleAction(label: 'Cancel Booking', outlined: true, destructive: true,
            onPressed: () => openBookingWorkflow(context, booking.id, 'cancel')),
        ],
      ]),
    );
  }

  Widget _buildPendingBookingCard(BookingModel booking) {
    final isExpanded = booking.customerLifecycle != null ||
        _expandedPendingBookingId == booking.id;
    final isScheduled = booking.isScheduled;
    final hasBill = booking.hasSavedBill || booking.billReference != null;
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;
    final isPaid = booking.hasActualPayment;

    return Container(
      key: ValueKey('booking_card_${booking.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
          width: isExpanded ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              _expandedPendingBookingId = isExpanded ? null : booking.id;
            });
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Service Thumbnail + Details + Top-Right Status Badge: Pending
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Service artwork thumbnail
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 68,
                            height: 68,
                            color: const Color(0xFFF1F5F9),
                            child: Image.asset(
                              _resolveServiceImage(booking),
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => const Center(
                                child: Icon(
                                  Icons.home_repair_service_rounded,
                                  color: AppTheme.primaryOrange,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Service & Provider details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      primaryService,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.darkNavy,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  // Status badge: Pending
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const NearFixCustomerText(
                                      'Pending',
                                      style: TextStyle(
                                        color: Color(0xFFD97706),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),

                              // Provider Name & Rating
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
                                  const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFF59E0B),
                                    size: 15,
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
                              const SizedBox(height: 5),

                              // Scheduled Date & Time preview (when collapsed)
                              if (!isExpanded) ...[
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 13,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Collapsed sub-state indicator bar
                    if (!isExpanded) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isScheduled
                                  ? Icons.calendar_month_rounded
                                  : Icons.hourglass_top_rounded,
                              size: 16,
                              color: const Color(0xFFD97706),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: NearFixCustomerText(
                                isScheduled
                                    ? 'Service Scheduled • Awaiting Service Date'
                                    : 'Awaiting Provider Acceptance',
                                style: const TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (booking.isAwaitingAcceptance) ...[
                              BookingCountdownWidget(
                                booking: booking,
                                compact: true,
                              ),
                              const SizedBox(width: 8),
                            ],
                            const NearFixCustomerText(
                              'Details',
                              style: TextStyle(
                                color: AppTheme.primaryOrange,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: AppTheme.primaryOrange,
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Expanded Detail Section
                    if (isExpanded) ...[
                      const SizedBox(height: 12),
                      Container(
                        key: ValueKey('pending_detail_block_${booking.id}'),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFFDE68A),
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x06D97706),
                              blurRadius: 6,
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
                                    color: Color(0xFFFEF3C7),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isScheduled
                                        ? Icons.calendar_month_rounded
                                        : Icons.hourglass_top_rounded,
                                    color: const Color(0xFFD97706),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      NearFixCustomerText(
                                        isScheduled
                                            ? 'Service Scheduled'
                                            : 'Awaiting Provider Acceptance',
                                        style: const TextStyle(
                                          color: AppTheme.darkNavy,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        isScheduled
                                            ? 'Your provider has confirmed the booking. Service is scheduled for ${_formatDate(booking.scheduledDate)}.'
                                            : 'Your booking request has been submitted. Waiting for provider confirmation.',
                                        style: const TextStyle(
                                          color: Color(0xFF334155),
                                          fontSize: 13,
                                          height: 1.4,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        isScheduled
                                            ? 'Service has not started yet.'
                                            : 'Provider has not accepted yet.',
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(
                                color: Color(0xFFFDE68A),
                                height: 1,
                                thickness: 1,
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const NearFixCustomerText(
                                  'Current Status',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: NearFixCustomerText(
                                        isScheduled
                                            ? 'Awaiting Service Date'
                                            : 'Awaiting Provider Acceptance',
                                        style: const TextStyle(
                                          color: Color(0xFFD97706),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (booking.isAwaitingAcceptance) ...[
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  color: Color(0xFFFDE68A),
                                  height: 1,
                                  thickness: 1,
                                ),
                              ),
                              BookingCountdownWidget(booking: booking),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Scheduled Date & Time
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Location
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              booking.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // Estimated Service Amount section for bookings awaiting provider acceptance
                    if (booking.isAwaitingAcceptance) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(color: Color(0xFFF1F5F9), height: 1),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Left: Estimated Amount label + Supporting text
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                NearFixCustomerText(
                                  'Estimated Amount',
                                  key: ValueKey('estimated_amount_label'),
                                  style: TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 2),
                                NearFixCustomerText(
                                  'Subject to final quotation',
                                  key: ValueKey('estimated_amount_supporting_text'),
                                  style: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Right: Amount in bold dark navy typography or Estimate Unavailable
                          Flexible(
                            child: Text(
                              booking.hasEstimatedAmount
                                  ? 'LKR ${_formatCurrency(booking.estimatedTotal)}'
                                  : 'Estimate Unavailable',
                              key: ValueKey('estimated_amount_${booking.id}'),
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: booking.hasEstimatedAmount
                                    ? AppTheme.darkNavy
                                    : const Color(0xFF64748B),
                                fontSize: booking.hasEstimatedAmount ? 15.5 : 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Amount & Payment Status Row for scheduled bookings (accepted by provider)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(color: Color(0xFFF1F5F9), height: 1),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Payment badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: isPaid
                                  ? const Color(0xFFDCFCE7)
                                  : (booking.isPaymentPending
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFF1F5F9)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: NearFixCustomerText(
                              booking.displayPaymentStatus,
                              style: TextStyle(
                                color: isPaid
                                    ? const Color(0xFF166534)
                                    : (booking.isPaymentPending
                                        ? const Color(0xFF92400E)
                                        : const Color(0xFF64748B)),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                NearFixCustomerText(booking.amountLabel),
                                NearFixCustomerText(
                                  booking.effectiveAmount > 0
                                      ? 'LKR ${_formatCurrency(booking.effectiveAmount)}'
                                      : 'Estimate Unavailable',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Action Buttons Bar (Below the expanded detail section)
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(16)),
                  border: Border(
                    top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    // 1. Cancel button
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: OutlinedButton(
                          key: ValueKey('cancel_button_${booking.id}'),
                          onPressed: () => _showCancelDialog(booking),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: EdgeInsets.zero,
                            foregroundColor: const Color(0xFFEF4444),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                booking.isAwaitingAcceptance
                                    ? booking.customerLifecycle != null ? 'Cancel Booking' : 'Cancel Request'
                                    : 'Cancel',
                                key: ValueKey('cancel_text_${booking.id}'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // 2. Primary Action: View Bill (for Service Scheduled) or View Details (for Awaiting Acceptance) or View Summary
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: ElevatedButton(
                          key: ValueKey(
                            isScheduled && hasBill
                                ? 'view_bill_button_${booking.id}'
                                : 'view_summary_button_${booking.id}',
                          ),
                          onPressed: () {
                            if (isScheduled && hasBill) {
                              _openBill(booking, fromTab: 'pending');
                            } else {
                              _openSummary(booking, fromTab: 'pending');
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryOrange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isScheduled && hasBill
                                        ? Icons.receipt_long_rounded
                                        : Icons.description_outlined,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isScheduled && hasBill
                                        ? 'View Bill'
                                        : (booking.isAwaitingAcceptance
                                            ? booking.customerLifecycle != null ? 'View Summary' : 'View Details'
                                            : 'View Summary'),
                                    key: ValueKey('view_action_text_${booking.id}'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Standard Booking Card (for Active, Completed, Cancelled tabs)
  // ---------------------------------------------------------------------------
  Widget _buildStandardBookingCard(BookingModel booking) {
    final hasBill =
        booking.hasSavedBill || booking.billReference != null;
    final primaryService = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;
    final isPaid = booking.hasActualPayment;
    final isCod = booking.selectedPaymentMethod == 'Cash on Delivery' ||
        booking.selectedPaymentMethod == 'Cash Payment' ||
        booking.selectedPaymentMethod == 'COD';
    final isCancellable = booking.status == BookingStatus.pendingConfirmation ||
        booking.status == BookingStatus.confirmed ||
        booking.status == BookingStatus.inProgress;

    return Container(
      key: ValueKey('booking_card_${booking.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Service Image Thumbnail + Info + Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Service artwork thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 68,
                        height: 68,
                        color: const Color(0xFFF1F5F9),
                        child: Image.asset(
                          _resolveServiceImage(booking),
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => const Center(
                            child: Icon(
                              Icons.home_repair_service_rounded,
                              color: AppTheme.primaryOrange,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Service details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  booking.isWorkflowDemo
                                      ? '${context.customerLabel('Demo')} · $primaryService'
                                      : primaryService,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.darkNavy,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Status badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusBgColor(booking.status),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: NearFixCustomerText(
                                  _statusDisplay(booking.status),
                                  style: TextStyle(
                                    color: _statusColor(booking.status),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Provider name & rating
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
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFF59E0B),
                                size: 15,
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
                          const SizedBox(height: 5),

                          // Scheduled date & time
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${_formatDate(booking.scheduledDate)} • ${booking.timeSlot}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),

                          // Location
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  booking.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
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
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                // Amount & Payment Status Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Payment badge
                    Container(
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
                                  : const Color(0xFF64748B)),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    // Amount
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          NearFixCustomerText(booking.amountLabel),
                          Text(
                            'LKR ${_formatCurrency(booking.effectiveAmount)}',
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
              ],
            ),
          ),

          // Action Buttons Bar at bottom of card
          if (booking.customerLifecycle != null &&
              booking.status == BookingStatus.completed)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (booking.completionDateTime case final date?)
                    Text('${context.customerLabel('Completed')} · ${DateFormat.yMMMd().format(date)}'),
                  if (booking.customerReview != null)
                    const NearFixCustomerText('Review Saved (Demo)'),
                ],
              ),
            ),

          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border(
                top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: Row(
              children: [
                // Cancel button for eligible bookings
                if (isCancellable) ...[
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: OutlinedButton(
                        key: ValueKey('cancel_button_${booking.id}'),
                        onPressed: () => _showCancelDialog(booking),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: EdgeInsets.zero,
                          foregroundColor: const Color(0xFFEF4444),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: NearFixCustomerText(
                              'Cancel',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],

                if (booking.customerLifecycle == null && BookingRepository.canReview(booking)) ...[
                  Expanded(
                    child: OutlinedButton(
                      key: ValueKey('rate_booking_${booking.id}'),
                      onPressed: () => openCompletedBooking(context, booking.id),
                      child: const NearFixCustomerText('Rate & Review'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (booking.customerLifecycle != null &&
                    booking.status == BookingStatus.completed && hasBill) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => downloadCustomerBookingBill(context, booking),
                      child: const NearFixCustomerText('Download Bill (Demo)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // Primary Action: View Cancellation Details (if cancelled) or View Bill (if saved bill exists) or View Summary
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: ElevatedButton(
                      key: ValueKey(
                        booking.status == BookingStatus.cancelled
                            ? 'view_cancellation_details_button_${booking.id}'
                            : (hasBill && booking.customerLifecycle == null
                                ? 'view_bill_button_${booking.id}'
                                : 'view_summary_button_${booking.id}'),
                      ),
                      onPressed: () {
                        if (booking.status == BookingStatus.cancelled) {
                          _openCancellationDetails(booking);
                        } else if (hasBill && booking.customerLifecycle == null) {
                          _openBill(booking);
                        } else {
                          _openSummary(booking);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                booking.status == BookingStatus.cancelled
                                    ? Icons.description_outlined
                                    : (hasBill
                                        ? Icons.receipt_long_rounded
                                        : Icons.description_outlined),
                                size: 16,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                booking.status == BookingStatus.cancelled
                                    ? 'View Cancellation Details'
                                    : (hasBill && booking.customerLifecycle == null ? 'View Bill' : 'View Summary'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
}
