import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/location/device_location_service.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../earnings/screens/earning_screen.dart';
import '../../home/screens/availability_screen.dart';
import '../../home/screens/demo_chat_screen.dart';
import '../../home/screens/notifications_screen.dart';
import '../../home/screens/provider_dashboard_screen.dart';
import '../../home/screens/provider_schedule_jobs_screen.dart';
import '../../home/repositories/nearfix_provider_api_repository.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../../payments/screens/provider_payment_details_screen.dart';
import '../../payments/screens/provider_payment_receipt_screen.dart';
import '../../payments/services/provider_job_payment.dart';
import '../../quotations/models/demo_quote.dart';
import '../../quotations/screens/prepare_quote_screen.dart';
import '../repositories/live_booking_meta.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../repositories/live_booking_sync.dart';
import '../services/live_poller.dart';
import '../utils/booking_schedule_utils.dart';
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
/// - Action button: status-based (Start Job / Complete Job / Done)
class JobDetailsScreen extends StatefulWidget {
  final DemoRequest request;
  final BookingModel? booking;
  final bool? isAuthorizedProvider;
  final bool? isSimulatedDirections;

  /// When true, this screen was reached immediately after accepting a request.
  /// A "Done" button is shown so the provider can return to the dashboard.
  /// When false (e.g., opened via "View Details" on My Jobs), status-based
  /// action buttons (Start Job / Complete Job) are shown instead.
  final bool isPostAcceptance;

  const JobDetailsScreen({
    super.key,
    required this.request,
    this.booking,
    this.isAuthorizedProvider,
    this.isSimulatedDirections,
    this.isPostAcceptance = false,
  });

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen> {
  bool _isStartingJob = false;
  bool _isRequestingStart = false;
  bool _isCompletingJob = false;
  /// The completed job's payment is Paid (backend), so Back to Home, the
  /// receipt and View Earnings are offered.
  bool _cashConfirmed = false;
  LivePoller? _livePoller;

  @override
  void initState() {
    super.initState();
    final effectiveBooking =
        widget.booking ??
        BookingRepository.getBookingById(widget.request.effectiveId);

    if (effectiveBooking == null ||
        effectiveBooking.status == BookingStatus.pendingConfirmation) {
      try {
        BookingRepository.confirmRequestBooking(widget.request);
        NewRequestsScreen.acceptedRequestIds.add(widget.request.effectiveId);
      } on StateError catch (_) {
        // Provider already has a different active booking; do not crash on open.
      }
    }
        // Customer steps (arrival confirmation, quotation approval, completion
    // confirmation, payment) reach the provider through the backend.
    // Adaptive polling: fast while things change, backs off when idle,
    // pauses in the background (no push channel on the backend).
    _livePoller = LivePoller.activeBooking(
      isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
      onTick: () async {
        await _syncLive();
        return LiveBookingSync.signatureOf((widget.booking?.id ?? widget.request.effectiveId));
      },
    )..start();
  }

  @override
  void dispose() {
    _livePoller?.dispose();
    super.dispose();
  }

  Future<void> _syncLive() async {
    final id = widget.booking?.id ?? widget.request.effectiveId;
    if (BookingRepository.isDemoMode) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await LiveBookingSync.syncBooking(
        container.read(nearFixBookingApiRepositoryProvider),
        id,
        quotations: container.read(nearFixQuotationApiRepositoryProvider),
        providerApi: container.read(nearFixProviderApiRepositoryProvider),
      );
      if (mounted) setState(() {});
    } catch (_) {
      // Keep the last known state when the backend is unreachable.
    }
    // Checked on its own so a failed booking read does not hide a payment.
    try {
      if (!mounted) return;
      await _checkCashRecorded(
        ProviderScope.containerOf(context, listen: false),
        id,
      );
    } catch (_) {
      // No ProviderScope (tests) or backend unreachable.
    }
  }

  /// A completed job whose payment is already Paid (cash confirmed earlier,
  /// or paid by card) shows Back to Home and View Earnings straight away.
  Future<void> _checkCashRecorded(
    ProviderContainer container,
    String bookingId,
  ) async {
    if (_cashConfirmed) return;
    final booking = BookingRepository.getBookingById(bookingId);
    if (booking?.status != BookingStatus.completed) return;
    var paid = false;
    try {
      final jobId = await _resolveLiveJobId(container, bookingId);
      if (jobId != null) {
        final history = await container
            .read(nearFixProviderApiRepositoryProvider)
            .getEarningsHistory();
        paid = history.any(
          (payment) =>
              payment['jobId']?.toString() == jobId &&
              payment['status']?.toString().toLowerCase() == 'paid',
        );
      }
    } catch (_) {
      paid = false; // Unknown: the provider can still confirm.
    }
    if (!mounted || !paid) return;
    setState(() => _cashConfirmed = true);
  }

  static String _formatDateTime(DateTime dt) {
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
    final hour12 = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour12:$minute $period';
  }

  static String _formatRemainingTime(Duration remaining) {
    if (remaining <= Duration.zero) return '0 min';
    final hours = remaining.inHours;
    final mins = remaining.inMinutes % 60;
    if (hours > 0 && mins > 0) return '$hours hr $mins min';
    if (hours > 0) return '$hours hr';
    if (mins > 0) return '$mins min';
    return '< 1 min';
  }

  static ({double? serviceCharge, double? transportFee, double? totalCharge})
  _resolveAgreedCharges(BookingModel booking) {
    final draft = DemoQuoteStore.getDraft(booking.id);
    double? serviceCharge;
    double? transportFee;
    double? totalCustomerCharge;

    if (draft != null && draft.items.isNotEmpty && booking.isQuoteApproved) {
      double transportSum = 0.0;
      double serviceSum = 0.0;
      bool hasTransportItem = false;
      for (final item in draft.items) {
        final label = '${item.description} ${item.category}'.toLowerCase();
        if (label.contains('transport')) {
          transportSum += item.amount;
          hasTransportItem = true;
        } else {
          serviceSum += item.amount;
        }
      }
      if (serviceSum > 0) serviceCharge = serviceSum;
      if (hasTransportItem) {
        transportFee = transportSum;
      } else if (booking.transportFee != null) {
        transportFee = booking.transportFee!.toDouble();
      }
      if (draft.total > 0) totalCustomerCharge = draft.total;
    } else {
      if (booking.serviceCharge != null) {
        serviceCharge = booking.serviceCharge!.toDouble();
      }
      if (booking.transportFee != null) {
        transportFee = booking.transportFee!.toDouble();
      }
      if (serviceCharge != null && transportFee != null) {
        totalCustomerCharge = serviceCharge + transportFee;
      } else if (booking.approvedQuoteAmount != null &&
          booking.approvedQuoteAmount! > 0) {
        totalCustomerCharge = booking.approvedQuoteAmount!.toDouble();
      } else if (booking.estimatedTotal > 0) {
        totalCustomerCharge = booking.estimatedTotal.toDouble();
      }
    }
    return (
      serviceCharge: serviceCharge,
      transportFee: transportFee,
      totalCharge: totalCustomerCharge,
    );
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
      MaterialPageRoute<void>(builder: (_) => const ProviderDashboardScreen()),
      (route) => false,
    );
  }

  Future<void> _handleStartJob(
    BuildContext context,
    BookingModel booking,
  ) async {
    if (_isStartingJob) return;
    if (widget.isAuthorizedProvider == false) {
      _showFeedback(context, 'Unauthorized provider action.');
      return;
    }
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    final providerApi = container?.read(nearFixProviderApiRepositoryProvider);
    if (providerApi == null && kReleaseMode) {
      _showFeedback(context, 'Live provider session is unavailable.');
      return;
    }
    final requested = await _showStartJobConfirmationDialog(context, booking);
    if (requested != true || !mounted) return;
    setState(() => _isStartingJob = true);
    try {
      if (providerApi != null) {
        final jobId = await _resolveLiveJobId(container, booking.id);
        if (jobId == null) {
          throw StateError('Live job record not found for this booking.');
        }
        final location = await DeviceLocationService().getBestEffort();
        final bookingApi = container!.read(nearFixBookingApiRepositoryProvider);
        try {
          await bookingApi.reportArrival(
            jobId,
            latitude: location.latitude,
            longitude: location.longitude,
          );
        } on AppException catch (error) {
          // A retry after a dropped response: the arrival is already saved.
          final alreadyReported = error.statusCode == 409 &&
              error.message.toLowerCase().contains('already reported');
          if (!alreadyReported) rethrow;
        }
      }
      var success = BookingRepository.requestArrivalConfirmation(
        booking.id,
        providerId: booking.providerId,
      );
      if (providerApi != null) {
        // The backend recorded the arrival; show its state rather than the
        // local placeholder's answer.
        await _syncLive();
        success = true;
      }
      if (!mounted) return;
      if (success) {
        setState(() {});
        _showFeedback(
          this.context,
          'Arrival confirmation request sent. Waiting for customer confirmation.',
        );
        // Live order: the quotation follows Start Job.
        final fresh = BookingRepository.getBookingById(booking.id) ?? booking;
        if (providerApi != null && !fresh.isQuoteApproved) {
          setState(() => _isStartingJob = false);
          await _openPrepareQuote(this.context, fresh);
        }
      } else {
        _showFeedback(
          this.context,
          'Unable to request arrival confirmation for this booking.',
        );
      }
    } on LocationCaptureException catch (error) {
      if (!mounted) return;
      _showFeedback(this.context, switch (error.failure) {
        LocationCaptureFailure.servicesDisabled =>
          'Turn on Location on this phone to start the job.',
        LocationCaptureFailure.permissionDenied =>
          'Allow location access to start the job.',
        LocationCaptureFailure.permissionDeniedForever =>
          'Location permission was permanently denied. Enable it in device settings to start the job.',
        LocationCaptureFailure.timeout ||
        LocationCaptureFailure.unavailable =>
          'Your location could not be found. Turn on Wi-Fi or move near a window and try again.',
      });
    } on AppException catch (error) {
      if (!mounted) return;
      _showFeedback(
        this.context,
        error.message.trim().isNotEmpty
            ? error.message
            : 'Unable to request arrival confirmation for this booking.',
      );
    } catch (_) {
      if (!mounted) return;
      _showFeedback(
        this.context,
        'Unable to request arrival confirmation for this booking.',
      );
    } finally {
      if (mounted) setState(() => _isStartingJob = false);
    }
  }

  /// Opens the itemized quotation form for a live booking. The quote goes to
  /// the customer for approval; Start Job appears once it is approved.
  Future<void> _openPrepareQuote(
    BuildContext context,
    BookingModel booking,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PrepareQuoteScreen(
          requestId: booking.id,
          request: widget.request.copyWith(id: booking.id),
          providerId: booking.providerId,
        ),
      ),
    );
    if (mounted) await _syncLive();
  }

  /// Live bookings: asks the customer to authorize the work start. The job
  /// starts only when the customer authorizes it on their screen.
  Future<void> _handleRequestWorkStart(
    BuildContext context,
    BookingModel booking,
  ) async {
    if (_isRequestingStart) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return;
    }
    setState(() => _isRequestingStart = true);
    String message;
    try {
      final jobId = await _resolveLiveJobId(container, booking.id);
      if (jobId == null) {
        throw StateError('Live job record not found for this booking.');
      }
      await container
          .read(nearFixProviderApiRepositoryProvider)
          .requestJobStart(jobId);
      message =
          'Start Work request sent. Waiting for the customer to authorize.';
    } on AppException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'Unable to send the Start Work request. Please try again.';
    }
    await _syncLive();
    if (!mounted) return;
    setState(() => _isRequestingStart = false);
    _showFeedback(this.context, message);
  }

  /// Payment Details of a completed live job; it pops `true` once Paid.
  Future<void> _openPaymentDetails(BookingModel booking) async {
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProviderPaymentDetailsScreen(booking: booking),
      ),
    );
    if (!mounted) return;
    if (paid == true) {
      setState(() => _cashConfirmed = true);
    } else {
      // Paid elsewhere (card, another device) while the page was open.
      await _syncLive();
    }
  }

  void _openPaymentReceipt(BookingModel booking) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProviderPaymentReceiptScreen(booking: booking),
      ),
    );
  }

  Future<String?> _resolveLiveJobId(
    ProviderContainer? container,
    String bookingId,
  ) async {
    if (container == null) return null;
    final bookingApi = container.read(nearFixBookingApiRepositoryProvider);
    final jobs = await bookingApi.getJobs();
    final job = jobs
        .where((item) => item['bookingId']?.toString() == bookingId)
        .firstOrNull;
    final jobId = job?['jobId']?.toString();
    return (jobId != null && jobId.isNotEmpty) ? jobId : null;
  }

  Future<bool?> _showStartJobConfirmationDialog(
    BuildContext context,
    BookingModel booking,
  ) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: NearFixTapSpotlight(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33161B35),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF2563EB),
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Start this job?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Have you arrived at the customer's service location?",
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The customer must confirm your arrival before you can start the service.',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          key: const Key('start_job_cancel_button'),
                          borderRadius: 16,
                          onTap: () => Navigator.of(dialogContext).pop(false),
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: NearFixPalette.slate,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          key: const Key('request_arrival_confirmation_button'),
                          borderRadius: 16,
                          onTap: () => Navigator.of(dialogContext).pop(true),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2563EB)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Request Confirmation',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleCompleteJob(
    BuildContext context,
    BookingModel booking,
  ) async {
    if (_isCompletingJob) return;
    if (widget.isAuthorizedProvider == false) {
      _showFeedback(context, 'Unauthorized provider action.');
      return;
    }
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    final providerApi = container?.read(nearFixProviderApiRepositoryProvider);
    if (providerApi == null && kReleaseMode) {
      _showFeedback(context, 'Live provider session is unavailable.');
      return;
    }
    final requested = await _showCompleteJobDialog(context, booking);
    if (requested != true || !mounted) return;
    setState(() => _isCompletingJob = true);
    try {
      if (providerApi != null) {
        final jobId = await _resolveLiveJobId(container, booking.id);
        if (jobId == null) {
          throw StateError('Live job record not found for this booking.');
        }
        await providerApi.completeJob(jobId);
      }
      var success = BookingRepository.requestCompletionConfirmation(
        booking.id,
        providerId: booking.providerId,
      );
      if (providerApi != null) {
        await _syncLive();
        success = true;
      }
      if (!mounted) return;
      if (success) {
        setState(() {});
        _showFeedback(
          this.context,
          'Completion confirmation requested. Waiting for customer confirmation.',
        );
      } else {
        _showFeedback(
          this.context,
          'Unable to request completion. Ensure the booking is in progress.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showFeedback(
        this.context,
        'Unable to request completion. Ensure the booking is in progress.',
      );
    } finally {
      if (mounted) setState(() => _isCompletingJob = false);
    }
  }

  Future<bool?> _showCompleteJobDialog(
    BuildContext context,
    BookingModel booking,
  ) {
    final charges = _resolveAgreedCharges(booking);
    final serviceCharge = charges.serviceCharge;
    final transportFee = charges.transportFee;
    final totalCustomerCharge = charges.totalCharge;

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: NearFixTapSpotlight(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33161B35),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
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
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Complete this service?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'The customer must confirm that the requested service has been completed.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  _buildAgreedChargesCard(
                    serviceCharge: serviceCharge,
                    transportFee: transportFee,
                    totalCustomerCharge: totalCustomerCharge,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          key: const Key('complete_job_cancel_button'),
                          borderRadius: 16,
                          onTap: () => Navigator.of(dialogContext).pop(false),
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: NearFixPalette.slate,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          key: const Key(
                            'request_completion_confirmation_button',
                          ),
                          borderRadius: 16,
                          onTap: () => Navigator.of(dialogContext).pop(true),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF16A34A)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Request Completion',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAgreedChargesCard({
    required double? serviceCharge,
    required double? transportFee,
    required double? totalCustomerCharge,
    bool isFinal = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child:
          (serviceCharge == null &&
              transportFee == null &&
              totalCustomerCharge == null)
          ? const Text(
              'Charge breakdown unavailable for this booking.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: NearFixPalette.slate,
              ),
              textAlign: TextAlign.center,
            )
          : Column(
              children: [
                _buildChargeSummaryRow(
                  'Service Charge',
                  serviceCharge != null
                      ? 'LKR ${_formatCurrency(serviceCharge)}'
                      : 'Unavailable',
                ),
                const SizedBox(height: 6),
                _buildChargeSummaryRow(
                  'Transport Fee',
                  transportFee != null
                      ? 'LKR ${_formatCurrency(transportFee)}'
                      : 'Unavailable',
                ),
                if (totalCustomerCharge != null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ),
                  // The bill is final only once the customer confirms completion.
                  _buildChargeSummaryRow(
                    isFinal ? 'Total Customer Charge' : 'Estimated Total',
                    'LKR ${_formatCurrency(totalCustomerCharge)}',
                    isTotal: true,
                  ),
                  if (!isFinal) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Final amount is confirmed after the customer confirms completion.',
                      key: Key('charges_not_final_note'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }

  Future<void> _handleCancelBooking(
    BuildContext context,
    BookingModel booking,
  ) async {
    if (widget.isAuthorizedProvider == false) {
      _showFeedback(context, 'Unauthorized provider action.');
      return;
    }
    final current = BookingRepository.getBookingById(booking.id) ?? booking;
    if (current.status != BookingStatus.confirmed ||
        current.isCancellationPending ||
        current.isAwaitingArrivalConfirmation) {
      _showFeedback(context, 'This booking cannot be cancelled right now.');
      return;
    }

    if (current.canCancelDirectly(BookingClock.now())) {
      await _showDirectCancelDialog(context, current);
    } else {
      await _showLateCancelOptionsDialog(context, current);
    }
  }

  Future<void> _showDirectCancelDialog(
    BuildContext context,
    BookingModel booking,
  ) async {
    final remaining = booking.remainingDirectCancellationTime(
      BookingClock.now(),
    );
    final remainingLabel = _formatRemainingTime(remaining);

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: NearFixTapSpotlight(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33161B35),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.cancel_outlined,
                        color: Color(0xFFDC2626),
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Cancel Booking?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Are you sure you want to cancel this booking?',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: NearFixPalette.vividOrange,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Direct cancellation time remaining: $remainingLabel',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF9A3412),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          key: const Key('keep_booking_button'),
                          borderRadius: 16,
                          onTap: () => Navigator.of(dialogContext).pop(),
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Keep Booking',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: NearFixPalette.slate,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NearFixTapSpotlightTarget(
                          key: const Key('confirm_direct_cancel_button'),
                          borderRadius: 16,
                          onTap: () async {
                            // Revalidate booking status and 2-hour deadline before cancelling
                            final fresh =
                                BookingRepository.getBookingById(booking.id) ??
                                booking;
                            if (!fresh.canCancelDirectly(BookingClock.now())) {
                              Navigator.of(dialogContext).pop();
                              if (mounted) {
                                _showFeedback(
                                  context,
                                  'The 2-hour direct cancellation period has ended.',
                                );
                                _showLateCancelOptionsDialog(context, fresh);
                              }
                              return;
                            }
                            // A real booking is cancelled on the backend, which
                            // moves it to Cancelled for the customer too and
                            // sends them a "booking cancelled" notification.
                            final api = _liveProviderApi(context, fresh);
                            if (api != null) {
                              Navigator.of(dialogContext).pop();
                              try {
                                await api.cancelBooking(
                                  fresh.id,
                                  reason: _providerCancellationReason,
                                );
                              } on AppException catch (error) {
                                if (!mounted) return;
                                _showFeedback(this.context, error.message);
                                await _syncLive();
                                return;
                              } catch (_) {
                                if (!mounted) return;
                                _showFeedback(
                                  this.context,
                                  'Unable to cancel booking. Check your connection and try again.',
                                );
                                return;
                              }
                              // Shown at once; the sync confirms the server state.
                              BookingRepository.cancelBookingDirectly(
                                fresh.id,
                                providerId: fresh.providerId,
                              );
                              await _syncLive();
                              if (mounted) setState(() {});
                              return;
                            }
                            final cancelled =
                                BookingRepository.cancelBookingDirectly(
                                  fresh.id,
                                  providerId: fresh.providerId,
                                );
                            Navigator.of(dialogContext).pop();
                            if (mounted) {
                              if (cancelled) {
                                setState(() {});
                              } else {
                                _showFeedback(
                                  context,
                                  'Unable to cancel booking directly.',
                                );
                              }
                            }
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Cancel Booking',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLateCancelOptionsDialog(
    BuildContext context,
    BookingModel booking,
  ) async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: NearFixTapSpotlight(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33161B35),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF3E6),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.schedule_rounded,
                        color: NearFixPalette.vividOrange,
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Cancel Booking',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'The 2-hour cancellation period has ended. Select a cancellation option.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('late_cancel_admin_permission_button'),
                      onPressed: () => Navigator.of(dialogContext).pop('admin'),
                      icon: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 19,
                      ),
                      label: const Text(
                        'Request Admin Permission',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NearFixPalette.vividOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('late_cancel_valid_reason_button'),
                      onPressed: () =>
                          Navigator.of(dialogContext).pop('valid_reason'),
                      icon: const Icon(
                        Icons.assignment_late_outlined,
                        size: 19,
                      ),
                      label: const Text(
                        'Provide Valid Reason',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: NearFixPalette.navy,
                        side: const BorderSide(
                          color: NearFixPalette.vividOrange,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    key: const Key('late_cancel_keep_booking_button'),
                    onPressed: () => Navigator.of(dialogContext).pop(null),
                    child: const Text(
                      'Keep Booking',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.slate,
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

    if (!mounted || choice == null) return;

    if (choice == 'admin') {
      await Navigator.of(this.context).push<void>(
        MaterialPageRoute(
          builder: (_) => _RequestAdminPermissionPage(
            booking: booking,
            request: widget.request,
          ),
        ),
      );
    } else if (choice == 'valid_reason') {
      await Navigator.of(this.context).push<void>(
        MaterialPageRoute(
          builder: (_) => _ProvideValidReasonPage(
            booking: booking,
            request: widget.request,
          ),
        ),
      );
    }
    if (!mounted) return;
    setState(() {});
    // A request sent to the backend: show its state from the server.
    await _syncLive();
  }

  Widget _buildChargeSummaryRow(
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 13.5 : 12.5,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
              color: isTotal ? NearFixPalette.navy : NearFixPalette.slate,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isTotal ? 14 : 12.5,
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.w700,
              color: NearFixPalette.navy,
            ),
          ),
        ),
      ],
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
      _showFeedback(
        context,
        'Customer contact is not authorized for this booking.',
      );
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

  Future<void> _handleChatCustomer(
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
      _showFeedback(
        context,
        'Customer contact is not authorized for this booking.',
      );
      return;
    }

    // Block unauthorized chat access for cancelled or rejected bookings
    if (booking != null &&
        (booking.status == BookingStatus.cancelled ||
            booking.requestStatus == BookingRequestStatus.declined ||
            booking.requestStatus == BookingRequestStatus.cancelled)) {
      _showFeedback(
        context,
        'Customer chat is unavailable for cancelled bookings.',
      );
      return;
    }

    // Enforce booking confirmation requirement
    final isConfirmed =
        booking != null &&
        (booking.status == BookingStatus.confirmed ||
            booking.status == BookingStatus.inProgress ||
            booking.status == BookingStatus.completed);
    if (booking != null && !isConfirmed && !request.isAccepted) {
      _showFeedback(
        context,
        'Customer location and chat will be available after booking confirmation.',
      );
      return;
    }

    final bookingId = booking?.id ?? request.id;
    final customerName =
        booking?.customerName ?? request.customerName ?? 'Customer';
    final conversationId = 'conv_$bookingId';

    // Look for existing conversation in ProviderNotificationStore
    ProviderNotificationItem? notif;
    for (final item in ProviderNotificationStore.allNotifications) {
      if (item.bookingId == bookingId ||
          item.conversationId == conversationId) {
        notif = item;
        break;
      }
    }

    notif ??= ProviderNotificationItem(
      id: 'notif_$bookingId',
      conversationId: conversationId,
      sender: customerName,
      message: 'Hello, I have a question regarding booking #$bookingId.',
      time: 'Today',
      isUnread: false,
      category: ProviderNotificationCategory.messages,
      timestamp: booking?.scheduledDate ?? DateTime.now(),
      bookingId: bookingId,
      providerId:
          booking?.providerId ?? ProviderNotificationStore.currentProviderId,
    );

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DemoChatScreen(
          notification: notif!,
          // Live bookings chat through the backend, so the customer
          // receives the messages.
          liveBookingId:
              !BookingRepository.isDemoMode && booking?.isSimulated != true
              ? bookingId
              : null,
        ),
      ),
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
                icon: const Icon(
                  Icons.call_rounded,
                  color: Colors.white,
                  size: 20,
                ),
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
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                key: const Key('sms_customer_phone_button'),
                onPressed: () async {
                  Navigator.of(context).pop();
                  final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
                  try {
                    await launchUrl(Uri(scheme: 'sms', path: clean));
                  } catch (_) {}
                },
                icon: const Icon(
                  Icons.sms_outlined,
                  color: NearFixPalette.vividOrange,
                  size: 20,
                ),
                label: const Text(
                  'Send Message',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.vividOrange,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: NearFixPalette.vividOrange,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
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
    return AnimatedBuilder(
      animation: Listenable.merge([
        BookingRepository.bookingsNotifier,
        DemoAvailabilityStore.notifier,
      ]),
      builder: (context, _) {
        final draft = DemoQuoteStore.getDraft(widget.request.effectiveId);
        final bool isQuoteSent = draft != null && draft.isSent;
        final liveBooking = BookingRepository.getBookingById(
          widget.request.effectiveId,
        );
        final effectiveBooking = liveBooking ?? widget.booking;
        final bookingStatus =
            effectiveBooking?.status ??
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
        final bool isCancellationPending =
            bookingStatus == BookingStatus.confirmed &&
            (effectiveBooking?.isCancellationPending ?? false);
        final bool isAwaitingArrival =
            bookingStatus == BookingStatus.confirmed &&
            (effectiveBooking?.isAwaitingArrivalConfirmation ?? false);
        final bool isAwaitingCompletion =
            bookingStatus == BookingStatus.inProgress &&
            (effectiveBooking?.isAwaitingCompletionConfirmation ?? false);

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
        } else if (isCancellationPending) {
          bannerBg = const Color(0xFFFFF3E6);
          bannerIconBg = NearFixPalette.vividOrange;
          bannerIcon = Icons.schedule_rounded;
          bannerTextColor = const Color(0xFF9A3412);
          bannerText =
              effectiveBooking!.cancellationPendingType ==
                  CancellationPendingType.adminPermission
              ? 'Cancellation Approval Pending'
              : 'Cancellation Reason Validation Pending';
        } else if (isAwaitingArrival) {
          bannerBg = const Color(0xFFFFF3E6);
          bannerIconBg = NearFixPalette.vividOrange;
          bannerIcon = Icons.schedule_rounded;
          bannerTextColor = const Color(0xFF9A3412);
          bannerText = 'Awaiting Arrival Confirmation';
        } else if (isAwaitingCompletion) {
          bannerBg = const Color(0xFFFFF3E6);
          bannerIconBg = NearFixPalette.vividOrange;
          bannerIcon = Icons.schedule_rounded;
          bannerTextColor = const Color(0xFF9A3412);
          bannerText = 'Awaiting Completion Confirmation';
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
                  child: CustomPaint(painter: _JobCornerWavePainter()),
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
                                            (context, error, stackTrace) =>
                                                Center(
                                                  child: Icon(
                                                    widget.request.icon ??
                                                        Icons.build_rounded,
                                                    color: NearFixPalette
                                                        .vividOrange,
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
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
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
                                                widget.request.time.replaceAll(
                                                  ';',
                                                  ',',
                                                ),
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
                                      padding: EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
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
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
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
                                      padding: EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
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
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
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
                                _buildCompletedStatusCard(
                                  effectiveBooking: effectiveBooking,
                                  l10n: l10n,
                                )
                              else if (bookingStatus == BookingStatus.cancelled)
                                _buildCancelledStatusCard(
                                  effectiveBooking: effectiveBooking,
                                  l10n: l10n,
                                )
                              else if (isCancellationPending)
                                _buildCancellationPendingCard(
                                  booking: effectiveBooking!,
                                )
                              else if (isAwaitingArrival)
                                _buildAwaitingArrivalCard(
                                  booking: effectiveBooking!,
                                )
                              else if (isAwaitingCompletion)
                                _buildAwaitingCompletionCard(
                                  booking: effectiveBooking!,
                                )
                              else if (bookingStatus ==
                                  BookingStatus.inProgress)
                                _buildInProgressCard(booking: effectiveBooking)
                              else if (effectiveBooking != null &&
                                  (effectiveBooking
                                              .cancellationRejectionReason !=
                                          null ||
                                      effectiveBooking
                                              .arrivalConfirmationStatus ==
                                          ArrivalConfirmationStatus.rejected))
                                _buildConfirmedRejectionFeedbackCard(
                                  booking: effectiveBooking,
                                )
                              else if (isQuoteSent)
                                Builder(
                                  builder: (context) {
                                    final isApproved =
                                        draft.quoteStatus ==
                                            DemoQuoteStatus.approved ||
                                        (effectiveBooking?.isQuoteApproved ??
                                            false);
                                    final isRejected =
                                        draft.quoteStatus ==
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
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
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
                                                borderRadius: BorderRadius.all(
                                                  Radius.circular(12),
                                                ),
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
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          NearFixPalette.navy,
                                                    ),
                                                  ),
                                                  SizedBox(height: 3),
                                                  Text(
                                                    'The customer declined this quotation. Work cannot proceed.',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color:
                                                          NearFixPalette.slate,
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
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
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
                                                borderRadius: BorderRadius.all(
                                                  Radius.circular(12),
                                                ),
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
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          NearFixPalette.navy,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    'Simulated customer approval for LKR ${_formatCurrency(draft.total)}.',
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color:
                                                          NearFixPalette.slate,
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
                                                color:
                                                    NearFixPalette.vividOrange,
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
                                child: _buildActionArea(
                                  context: context,
                                  latestBooking: effectiveBooking,
                                  latestStatus: bookingStatus,
                                  l10n: l10n,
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
      },
    );
  }

  Widget _buildActionArea({
    required BuildContext context,
    required BookingModel? latestBooking,
    required BookingStatus latestStatus,
    required NearFixLocalizations l10n,
  }) {
    final bool isCancellationPending =
        latestStatus == BookingStatus.confirmed &&
        (latestBooking?.isCancellationPending ?? false);
    final bool isAwaitingArrival =
        latestStatus == BookingStatus.confirmed &&
        (latestBooking?.isAwaitingArrivalConfirmation ?? false);
    final bool isAwaitingCompletion =
        latestStatus == BookingStatus.inProgress &&
        (latestBooking?.isAwaitingCompletionConfirmation ?? false);

    // Screen 13: Cancellation pending (no conflicting action buttons)
    if (isCancellationPending) {
      return const SizedBox.shrink();
    }

    // Screen 16: Awaiting Arrival Confirmation -> disabled Waiting for Customer button.
    // Live bookings handle it below: the quotation is prepared after Start
    // Job, while the customer confirms the arrival.
    if (isAwaitingArrival &&
        (BookingRepository.isDemoMode || latestBooking == null)) {
      return _buildWaitingForCustomerButton(
        key: const Key('waiting_arrival_confirmation_button'),
      );
    }

    // Screen 19: Awaiting Completion Confirmation -> disabled Waiting for Customer button
    if (isAwaitingCompletion) {
      return _buildWaitingForCustomerButton(
        key: const Key('waiting_completion_confirmation_button'),
      );
    }

    // Screen 05: Post-acceptance (immediately after accepting a request)
    if (widget.isPostAcceptance && latestStatus == BookingStatus.confirmed) {
      final acceptedAt = latestBooking?.effectiveAcceptanceTimestamp;
      final deadline = latestBooking?.directCancellationDeadline;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFED7AA), width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.statusConfirmed,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: NearFixPalette.vividOrange,
                          ),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '2-hr cancellation window',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF9A3412),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (acceptedAt != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Accepted: ${_formatDateTime(acceptedAt)}',
                    key: const Key('accepted_timestamp_text'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ],
                if (deadline != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Direct cancellation deadline: ${_formatDateTime(deadline)}',
                    key: const Key('cancellation_deadline_text'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF9A3412),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                const Text(
                  'You now have an active booking. No further requests can be accepted until this service is completed or cancelled.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF9A3412),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          _buildPrimaryGradientButton(
            label: l10n.done,
            onTap: () => _handleDone(context),
          ),
        ],
      );
    }

    // Screen 08: Confirmed active booking (opened from Active Jobs / Schedule)
    if ((widget.isAuthorizedProvider ?? true) &&
        latestStatus == BookingStatus.confirmed) {
      final isQuoteApproved = latestBooking?.isQuoteApproved ?? false;
      // Live bookings: work may only start on a customer-approved quotation.
      final quoteAwaitingCustomer = latestBooking != null &&
          LiveBookingMeta.of(latestBooking.id)?.quotationStatus ==
              'AwaitingApproval';
      final isLive = !BookingRepository.isDemoMode && latestBooking != null;
      // Live order: Start Job (arrival report) -> Prepare Quote -> customer
      // approves the quote and confirms the arrival -> Request Start Work.
      final arrivalReported = isLive &&
          (latestBooking.arrivalConfirmationStatus ==
                  ArrivalConfirmationStatus.awaitingCustomer ||
              latestBooking.arrivalConfirmationStatus ==
                  ArrivalConfirmationStatus.confirmed);
      final canPrepareQuote = isLive && arrivalReported && !isQuoteApproved;
      // Live bookings: after the customer confirmed arrival, the provider
      // asks the customer to authorize the work start (backend state).
      final arrivalConfirmed = isLive &&
          latestBooking.arrivalConfirmationStatus ==
              ArrivalConfirmationStatus.confirmed &&
          latestBooking.customerLifecycle?.arrivalConfirmedAt != null;
      final showStartJob = latestBooking != null &&
          (isLive ? !arrivalReported : isQuoteApproved && !arrivalConfirmed);
      final startRequested = latestBooking != null &&
          LiveBookingMeta.of(latestBooking.id)?.startRequestId != null;
      return Column(
        children: [
          // Quote approved, arrival still waiting for the customer.
          if (isLive && isQuoteApproved && arrivalReported && !arrivalConfirmed) ...[
            _buildWaitingForCustomerButton(
              key: const Key('waiting_arrival_confirmation_button'),
            ),
            const SizedBox(height: 12),
          ],
          if (canPrepareQuote) ...[
            NearFixTapSpotlightTarget(
              borderRadius: 16,
              isNavigation: true,
              onTap: quoteAwaitingCustomer
                  ? null
                  : () => _openPrepareQuote(context, latestBooking),
              child: Container(
                key: const Key('prepare_quote_button'),
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: quoteAwaitingCustomer
                      ? null
                      : const LinearGradient(
                          colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
                        ),
                  color: quoteAwaitingCustomer
                      ? const Color(0xFFE2E8F0)
                      : null,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: quoteAwaitingCustomer
                      ? null
                      : [
                          BoxShadow(
                            color: const Color(
                              0xFFFE5800,
                            ).withValues(alpha: 0.30),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Center(
                  child: quoteAwaitingCustomer
                      ? const Text(
                          'Quote Sent – Awaiting Customer Approval',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.request_quote_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.prepareQuote,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (isQuoteApproved && latestBooking != null && arrivalConfirmed) ...[
            if (startRequested)
              _buildWaitingForCustomerButton(
                key: const Key('waiting_start_authorization_button'),
              )
            else
              _buildPrimaryGradientButton(
                key: const Key('request_start_work_button'),
                label: _isRequestingStart ? 'Requesting…' : 'Request Start Work',
                onTap: _isRequestingStart
                    ? () {}
                    : () => _handleRequestWorkStart(context, latestBooking),
              ),
            const SizedBox(height: 12),
          ],
          if (showStartJob) ...[
            NearFixTapSpotlightTarget(
              borderRadius: 16,
              isNavigation: false,
              onTap: _isStartingJob
                  ? null
                  : () => _handleStartJob(context, latestBooking),
              child: Container(
                key: const Key('start_job_button'),
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: _isStartingJob
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.where_to_vote_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "I've Arrived",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Normal cancellation is not possible once work has started. Live
          // jobs show no Cancel Booking on Job Details.
          if (latestBooking != null &&
              !latestBooking.hasWorkStarted &&
              !isLive)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                key: const Key('cancel_booking_button'),
                onPressed: () => _handleCancelBooking(context, latestBooking),
                icon: const Icon(
                  Icons.cancel_outlined,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
                label: const Text(
                  'Cancel Booking',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFDC2626),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFFCA5A5), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    // Screen 17: In Progress -> Complete Job (no direct cancel after job starts)
    if ((widget.isAuthorizedProvider ?? true) &&
        latestStatus == BookingStatus.inProgress &&
        latestBooking != null &&
        !latestBooking.isCustomerConfirmationPending) {
      return NearFixTapSpotlightTarget(
        borderRadius: 16,
        isNavigation: false,
        onTap: _isCompletingJob
            ? null
            : () => _handleCompleteJob(context, latestBooking),
        child: Container(
          key: const Key('complete_job_button'),
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFF16A34A),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF16A34A).withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: _isCompletingJob
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.task_alt_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Complete Job',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }

    // Screen 20: Completed -> Back to Home + View Earnings. Live jobs: the
    // payment is handled on Payment Details (Cash Received for Cash on
    // Delivery); Back to Home and View Earnings follow once it is Paid.
    if (latestStatus == BookingStatus.completed) {
      final isLive = !BookingRepository.isDemoMode;
      final awaitingCash = isLive && !_cashConfirmed;
      return Column(
        children: [
          if (!awaitingCash) ...[
            _buildPrimaryGradientButton(
              key: const Key('completed_back_to_home_button'),
              label: 'Back to Home',
              onTap: () => _handleDone(context),
            ),
            const SizedBox(height: 10),
          ],
          if (isLive && latestBooking != null) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                key: Key(
                  awaitingCash
                      ? 'completed_view_payment_details_button'
                      : 'completed_view_receipt_button',
                ),
                onPressed: () => awaitingCash
                    ? _openPaymentDetails(latestBooking)
                    : _openPaymentReceipt(latestBooking),
                icon: Icon(
                  awaitingCash
                      ? Icons.payments_outlined
                      : Icons.receipt_long_rounded,
                  color: NearFixPalette.vividOrange,
                  size: 20,
                ),
                label: Text(
                  providerPaymentText(
                    context,
                    awaitingCash ? 'View Payment Details' : 'View Receipt',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.navy,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: NearFixPalette.vividOrange,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            if (!awaitingCash) const SizedBox(height: 10),
          ],
          if (!awaitingCash)
            SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              key: const Key('completed_view_earnings_button'),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const EarningScreen(),
                  ),
                );
              },
              icon: const Icon(
                Icons.account_balance_wallet_outlined,
                color: NearFixPalette.vividOrange,
                size: 20,
              ),
              label: const Text(
                'View Earnings',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: NearFixPalette.navy,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(
                  color: NearFixPalette.vividOrange,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Screen 14: Cancelled -> Back to Home + View Booking History
    if (latestStatus == BookingStatus.cancelled) {
      return Column(
        children: [
          _buildPrimaryGradientButton(
            key: const Key('cancelled_back_to_home_button'),
            label: 'Back to Home',
            onTap: () => _handleDone(context),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              key: const Key('cancelled_view_history_button'),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProviderScheduleJobsScreen(
                      initialTab: ScheduleTab.history,
                      showBottomNav: true,
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.history_rounded,
                color: NearFixPalette.vividOrange,
                size: 20,
              ),
              label: const Text(
                'View Booking History',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: NearFixPalette.navy,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(
                  color: NearFixPalette.vividOrange,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Fallback: Done button
    return _buildPrimaryGradientButton(
      label: l10n.done,
      onTap: () => _handleDone(context),
    );
  }

  Widget _buildPrimaryGradientButton({
    Key? key,
    required String label,
    required VoidCallback onTap,
  }) {
    return NearFixTapSpotlightTarget(
      key: key,
      borderRadius: 16,
      isNavigation: true,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [NearFixPalette.vividOrange, NearFixPalette.gold],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: NearFixPalette.vividOrange.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWaitingForCustomerButton({required Key key}) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        key: key,
        onPressed: null,
        icon: const Icon(Icons.hourglass_empty_rounded, size: 20),
        label: const Text(
          'Waiting for Customer',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: const Color(0xFF64748B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildCancellationPendingCard({required BookingModel booking}) {
    final isAdmin =
        booking.cancellationPendingType ==
        CancellationPendingType.adminPermission;
    return Container(
      key: const Key('cancellation_pending_card'),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFED7AA), width: 1),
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
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Icon(
                    Icons.pending_actions_rounded,
                    color: NearFixPalette.vividOrange,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cancellation Approval Pending',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isAdmin
                          ? 'Your cancellation request is awaiting Admin approval.'
                          : 'Your cancellation reason (${booking.selectedValidReasonCategory ?? 'Valid Reason'}) is awaiting validation.',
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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Busy — Active Booking • Active Jobs: ${BookingRepository.activeBookingCountForProvider(booking.providerId)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF9A3412),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAwaitingArrivalCard({required BookingModel booking}) {
    return Container(
      key: const Key('awaiting_arrival_card'),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFED7AA), width: 1),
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
                  borderRadius: BorderRadius.circular(12),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Awaiting Arrival Confirmation',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Waiting for the customer to confirm your arrival.',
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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Busy — Active Booking • Active Jobs: ${BookingRepository.activeBookingCountForProvider(booking.providerId)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF9A3412),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAwaitingCompletionCard({required BookingModel booking}) {
    final charges = _resolveAgreedCharges(booking);
    return Container(
      key: const Key('awaiting_completion_card'),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFED7AA), width: 1),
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
                  borderRadius: BorderRadius.circular(12),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Awaiting Completion Confirmation',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Waiting for the customer to confirm service completion.',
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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Busy — Active Booking • Completion confirmation pending',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF9A3412),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildAgreedChargesCard(
            serviceCharge: charges.serviceCharge,
            transportFee: charges.transportFee,
            totalCustomerCharge: charges.totalCharge,
          ),
        ],
      ),
    );
  }

  Widget _buildInProgressCard({required BookingModel? booking}) {
    final rejectionMsg = booking?.completionRejectionMessage;
    return Column(
      children: [
        Container(
          key: const Key('arrival_confirmed_card'),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF2563EB),
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Arrival Confirmed',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'The customer has confirmed your arrival.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                        height: 1.35,
                      ),
                    ),
                    if (booking?.jobStartTimestamp != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Started: ${_formatDateTime(booking!.jobStartTimestamp!)}',
                        key: const Key('job_start_timestamp_text'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E40AF),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (rejectionMsg != null && rejectionMsg.trim().isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Service Completion Not Confirmed: $rejectionMsg',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildConfirmedRejectionFeedbackCard({required BookingModel booking}) {
    final String? msg =
        booking.arrivalConfirmationStatus == ArrivalConfirmationStatus.rejected
        ? booking.arrivalRejectionMessage
        : booking.cancellationRejectionReason;
    if (msg == null || msg.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final isArrivalRejection =
        booking.arrivalConfirmationStatus == ArrivalConfirmationStatus.rejected;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArrivalRejection
                      ? 'Customer Has Not Confirmed Arrival'
                      : 'Cancellation Rejected',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF991B1B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  msg,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedStatusCard({
    required BookingModel? effectiveBooking,
    required NearFixLocalizations l10n,
  }) {
    final isCustomerConfirmed =
        effectiveBooking?.completionConfirmationStatus ==
        CompletionConfirmationStatus.confirmed;
    final charges = effectiveBooking != null
        ? _resolveAgreedCharges(effectiveBooking)
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBBF7D0), width: 1),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isCustomerConfirmed
                              ? 'Job Completed!'
                              : l10n.statusCompleted,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.statusCompleted,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isCustomerConfirmed
                          ? 'The customer has confirmed service completion.'
                          : 'Service completed successfully.',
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
          if (effectiveBooking?.completionDateTime != null) ...[
            const SizedBox(height: 10),
            Text(
              'Completed: ${_formatDateTime(effectiveBooking!.completionDateTime!)}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF166534),
              ),
            ),
          ],
          if (charges != null &&
              (charges.serviceCharge != null ||
                  charges.transportFee != null ||
                  charges.totalCharge != null)) ...[
            const SizedBox(height: 12),
            _buildAgreedChargesCard(
              serviceCharge: charges.serviceCharge,
              transportFee: charges.transportFee,
              totalCustomerCharge: charges.totalCharge,
              isFinal: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCancelledStatusCard({
    required BookingModel? effectiveBooking,
    required NearFixLocalizations l10n,
  }) {
    final activeCount = BookingRepository.activeBookingCountForProvider(
      effectiveBooking?.providerId ?? 'ravi_ac_01',
    );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFECACA), width: 1),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Booking Cancelled',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.statusCancelled,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                        ),
                      ],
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
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Jobs: $activeCount',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.navy,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Commission: LKR 0',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.navy,
                  ),
                ),
              ],
            ),
          ),
        ],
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
          border: Border.all(color: const Color(0xFFFED7AA), width: 1),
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
          border: Border.all(color: const Color(0xFFFECACA), width: 1),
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
          border: Border.all(color: const Color(0xFFFECACA), width: 1),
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

    final String fullAddress =
        booking?.fullAddress ??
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
                  child: CustomPaint(painter: _CustomerMapPainter()),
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
          // Call/SMS and chat are offered only from acceptance until work starts.
          if (booking?.isInPreWorkWindow ?? true) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 360;
              if (isNarrow) {
                return Column(
                  children: [
                    _buildContactBtn(context, booking, request, l10n),
                    const SizedBox(height: 10),
                    _buildChatCustomerBtn(context, booking, request, l10n),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: _buildContactBtn(context, booking, request, l10n),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildChatCustomerBtn(
                      context,
                      booking,
                      request,
                      l10n,
                    ),
                  ),
                ],
              );
            },
          ),
          ],
        ],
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
        onTap: () => _handleContactCustomer(context, booking, request, l10n),
        child: Container(
          width: double.infinity,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: NearFixPalette.vividOrange, width: 1.5),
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

  Widget _buildChatCustomerBtn(
    BuildContext context,
    BookingModel? booking,
    DemoRequest request,
    NearFixLocalizations l10n,
  ) {
    return Semantics(
      button: true,
      label: l10n.chatWithCustomer,
      child: GestureDetector(
        key: const Key('chat_customer_button'),
        onTap: () => _handleChatCustomer(context, booking, request, l10n),
        child: Container(
          width: double.infinity,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: NearFixPalette.vividOrange, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.chat_bubble_outline_rounded,
                color: NearFixPalette.vividOrange,
                size: 18,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.chatWithCustomer,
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
        colors: [Color(0x33FEBA35), Color(0x18FE5800)],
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

/// Screen 11 — Request Admin Permission cancellation form.
/// Reason sent with a provider's direct cancellation (the backend requires
/// one from the provider; the cancel dialog has no reason field).
const _providerCancellationReason = 'Cancelled by the service provider.';

/// The provider API for a real (backend) booking; null for demo bookings
/// and where there is no ProviderScope (widget tests).
NearFixProviderApiRepository? _liveProviderApi(
  BuildContext context,
  BookingModel booking,
) {
  if (BookingRepository.isDemoMode || booking.isSimulated) return null;
  try {
    return ProviderScope.containerOf(
      context,
      listen: false,
    ).read(nearFixProviderApiRepositoryProvider);
  } catch (_) {
    return null;
  }
}

/// Sends a late cancellation request to Admin for a real booking.
/// Returns null for a demo booking (handled locally), true when sent, and
/// false when it failed (the error is already shown through [onError]).
Future<bool?> _sendLiveCancellationRequest(
  BuildContext context,
  void Function(VoidCallback) setState,
  BookingModel booking,
  String reason, {
  required void Function(String message) onError,
  required VoidCallback onDone,
}) async {
  final api = _liveProviderApi(context, booking);
  if (api == null) return null;
  final clean = reason.length > 1000 ? reason.substring(0, 1000) : reason;
  String? failure;
  try {
    await api.requestCancellation(booking.id, reason: clean);
    return true;
  } on AppException catch (error) {
    failure = error.message;
  } catch (_) {
    failure =
        'Unable to send the cancellation request. Check your connection and try again.';
  }
  if (context.mounted) {
    setState(() {
      onError(failure!);
      onDone();
    });
  }
  return false;
}

class _RequestAdminPermissionPage extends StatefulWidget {
  final BookingModel booking;
  final DemoRequest request;

  const _RequestAdminPermissionPage({
    required this.booking,
    required this.request,
  });

  @override
  State<_RequestAdminPermissionPage> createState() =>
      _RequestAdminPermissionPageState();
}

class _RequestAdminPermissionPageState
    extends State<_RequestAdminPermissionPage> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final explanation = _reasonController.text.trim();
    if (explanation.length < 5) {
      setState(() {
        _errorText = 'Please provide a meaningful cancellation explanation (at least 5 characters).';
      });
      return;
    }
    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });
    // A real booking: the request goes to Admin on the backend.
    final sent = await _sendLiveCancellationRequest(
      context,
      setState,
      widget.booking,
      explanation,
      onError: (message) => _errorText = message,
      onDone: () => _isSubmitting = false,
    );
    if (sent == false || !mounted) return;
    final ok = BookingRepository.submitAdminCancellationRequest(
      widget.booking.id,
      explanation: explanation,
      providerId: widget.booking.providerId,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok || sent == true) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _errorText =
            'Unable to submit cancellation request. Check booking status.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final serviceTitle = widget.booking.serviceNames.isNotEmpty
        ? widget.booking.serviceNames.first
        : widget.request.title;
    return Scaffold(
      backgroundColor: NearFixPalette.offWhite,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            right: 0,
            width: 180,
            height: 120,
            child: CustomPaint(painter: _JobCornerWavePainter()),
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
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: NearFixPalette.vividOrange.withValues(
                                alpha: 0.6,
                              ),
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
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Request Admin Permission',
                            style: TextStyle(
                              fontSize: 18.5,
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
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: NearFixPalette.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: NearFixPalette.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                serviceTitle,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: NearFixPalette.navy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${widget.booking.category} • #${widget.booking.id}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: NearFixPalette.slate,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Scheduled: ${widget.booking.timeSlot.replaceAll(';', ',')}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: NearFixPalette.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E6),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFED7AA)),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: NearFixPalette.vividOrange,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Your booking will remain active until Admin approves your cancellation request.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF9A3412),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Reason for cancellation',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const Key('admin_cancel_explanation_field'),
                          controller: _reasonController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Explain why you need to cancel this booking...',
                            filled: true,
                            fillColor: NearFixPalette.white,
                            errorText: _errorText,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            key: const Key('submit_admin_cancel_button'),
                            onPressed: _isSubmitting ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: NearFixPalette.vividOrange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Submit Request',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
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

/// Screen 12 — Provide Valid Reason cancellation form.
class _ProvideValidReasonPage extends StatefulWidget {
  final BookingModel booking;
  final DemoRequest request;

  const _ProvideValidReasonPage({required this.booking, required this.request});

  @override
  State<_ProvideValidReasonPage> createState() =>
      _ProvideValidReasonPageState();
}

class _ProvideValidReasonPageState extends State<_ProvideValidReasonPage> {
  String? _selectedReason;
  final TextEditingController _explanationController = TextEditingController();
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _explanationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_selectedReason == null) {
      setState(() {
        _errorText = 'Please select a valid cancellation reason.';
      });
      return;
    }
    final explanation = _explanationController.text.trim();
    if (explanation.length < 5) {
      setState(() {
        _errorText =
            'Please provide a meaningful explanation (at least 5 characters).';
      });
      return;
    }
    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });
    // A real booking: the reason goes to Admin on the backend for review.
    final sent = await _sendLiveCancellationRequest(
      context,
      setState,
      widget.booking,
      '${_selectedReason!}: $explanation',
      onError: (message) => _errorText = message,
      onDone: () => _isSubmitting = false,
    );
    if (sent == false || !mounted) return;
    final ok = BookingRepository.submitValidReasonCancellation(
      widget.booking.id,
      reasonCategory: _selectedReason!,
      explanation: explanation,
      providerId: widget.booking.providerId,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok || sent == true) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _errorText =
            'Unable to submit cancellation reason. Check booking status.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final serviceTitle = widget.booking.serviceNames.isNotEmpty
        ? widget.booking.serviceNames.first
        : widget.request.title;
    return Scaffold(
      backgroundColor: NearFixPalette.offWhite,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            right: 0,
            width: 180,
            height: 120,
            child: CustomPaint(painter: _JobCornerWavePainter()),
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
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: NearFixPalette.vividOrange.withValues(
                                alpha: 0.6,
                              ),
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
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Provide Valid Reason',
                            style: TextStyle(
                              fontSize: 18.5,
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
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: NearFixPalette.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: NearFixPalette.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                serviceTitle,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: NearFixPalette.navy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${widget.booking.category} • #${widget.booking.id} • ${widget.booking.timeSlot.replaceAll(';', ',')}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: NearFixPalette.slate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Select a valid emergency reason',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final reason
                            in BookingRepository.validCancellationReasons)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                              key: Key('valid_reason_option_$reason'),
                              onTap: () {
                                setState(() {
                                  _selectedReason = reason;
                                  _errorText = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedReason == reason
                                      ? const Color(0xFFFFF3E6)
                                      : NearFixPalette.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _selectedReason == reason
                                        ? NearFixPalette.vividOrange
                                        : const Color(0xFFE2E8F0),
                                    width: _selectedReason == reason ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _selectedReason == reason
                                          ? Icons.radio_button_checked_rounded
                                          : Icons.radio_button_off_rounded,
                                      color: _selectedReason == reason
                                          ? NearFixPalette.vividOrange
                                          : NearFixPalette.slate,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        reason,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: NearFixPalette.navy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        const Text(
                          'Additional explanation',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const Key('valid_reason_explanation_field'),
                          controller: _explanationController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'Provide details regarding this cancellation reason...',
                            filled: true,
                            fillColor: NearFixPalette.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                          ),
                        ),
                        if (_errorText != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _errorText!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E6),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFED7AA)),
                          ),
                          child: const Text(
                            'Your booking will remain active while this reason is awaiting verification.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF9A3412),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            key: const Key('submit_valid_reason_button'),
                            onPressed: _isSubmitting ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: NearFixPalette.vividOrange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Submit Cancellation Reason',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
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
