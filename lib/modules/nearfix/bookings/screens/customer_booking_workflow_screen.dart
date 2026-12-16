import '../widgets/customer_lifecycle_ui.dart';
import '../../payments/screens/online_payment_screen.dart';

import 'package:image_picker/image_picker.dart';

import '../../feedback/models/service_concern.dart';

import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../quotations/models/demo_quote.dart';
import '../models/booking_model.dart';
import '../models/customer_booking_lifecycle.dart';
import '../repositories/booking_repository.dart';
import '../repositories/customer_booking_workflow.dart';
import '../repositories/live_booking_meta.dart';
import '../repositories/live_booking_poller.dart';
import '../repositories/live_booking_sync.dart';
import '../utils/booking_schedule_utils.dart';

String bookingWorkflowRoute(String id, String stage) => Uri(
  path: '/nearfix/bookings/workflow',
  queryParameters: {'id': id, 'stage': stage},
).toString();

void openBookingWorkflow(BuildContext context, String id, String stage) {
  if (GoRouter.maybeOf(context) != null) {
    context.push(bookingWorkflowRoute(id, stage));
  } else {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CustomerBookingWorkflowScreen(bookingId: id, stage: stage),
      ),
    );
  }
}

class CustomerBookingWorkflowScreen extends StatefulWidget {
  const CustomerBookingWorkflowScreen({
    super.key,
    required this.bookingId,
    required this.stage,
  });

  final String bookingId;
  final String stage;

  @override
  State<CustomerBookingWorkflowScreen> createState() =>
      _CustomerBookingWorkflowScreenState();
}

class _CustomerBookingWorkflowScreenState
    extends State<CustomerBookingWorkflowScreen> {
  final _detail = TextEditingController();
  String? _reason;
  ConcernPhoto? _evidence;
  String? _attachmentError;
  bool _picking = false;
  String? _stage;
  DateTime? _requestAt;
  late final LiveBookingPoller _livePoller = LiveBookingPoller(_syncLive);
  Timer? _timer;

  static const _reasons = [
    'Personal emergency',
    'Medical emergency',
    'Provider did not arrive',
    'Incorrect booking details',
    'Safety concern',
    'Other reason',
  ];

  static const _rejectionReasons = [
    'Incomplete work',
    'Poor service quality',
    'Problem not resolved',
    'Agreed service not provided',
    'Damage caused during service',
    'Safety concern',
    'Other reason',
  ];

  Future<void> _attachPhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      final photo = await ConcernPhoto.fromFile(file);
      if (!mounted) return;
      setState(() {
        _evidence = photo;
        _attachmentError = null;
      });
    } on ConcernPhotoError catch (error) {
      if (!mounted) return;
      setState(
        () => _attachmentError = error == ConcernPhotoError.tooLarge
            ? 'Each photo must be 5 MB or smaller.'
            : 'Choose a valid JPG, JPEG or PNG photo.',
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _attachmentError = 'Could not open photos. Check camera or gallery permissions and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String? get _encodedEvidence =>
      _evidence == null ? null : base64Encode(_evidence!.bytes);

  @override
  void initState() {
    super.initState();
    final lifecycle = BookingRepository.getBookingById(widget.bookingId)
        ?.customerLifecycle;
    _requestAt = widget.stage == 'arrival'
        ? lifecycle?.startRequestedAt
        : lifecycle?.completionRequestedAt;
    if (widget.stage == 'cancel') {
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    }
    _loadLiveQuotation();
    // Provider steps (arrival, quotation, completion) arrive from the backend.
    _livePoller.start();
  }

  Future<void> _syncLive() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return;
    }
    try {
      await LiveBookingSync.syncBooking(
        container.read(nearFixBookingApiRepositoryProvider),
        widget.bookingId,
        quotations: container.read(nearFixQuotationApiRepositoryProvider),
      );
    } catch (_) {
      return;
    }
    if (!mounted) return;
    // Keep the quotation in step with the server (sent/approve/reject/revise),
    // also on Track Booking, so a newly sent quote shows at once.
    await _loadLiveQuotation();
    if (!mounted) return;
    final lifecycle = BookingRepository.getBookingById(
      widget.bookingId,
    )?.customerLifecycle;
    setState(() {
      _requestAt = widget.stage == 'arrival'
          ? lifecycle?.startRequestedAt
          : lifecycle?.completionRequestedAt;
    });
  }

  Future<void> _loadLiveQuotation() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) return;
    try {
      final repository = container.read(nearFixQuotationApiRepositoryProvider);
      final response = await repository.getQuotation(
        bookingId: widget.bookingId,
      );
      if (response.isEmpty || !mounted) return;
      final items = (response['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => DemoQuoteItem(
              id: item['itemId']?.toString() ?? '',
              category: item['itemType']?.toString() ?? 'Materials',
              description: item['description']?.toString() ?? '',
              amount: (item['amountLkr'] as num).toDouble(),
            ),
          )
          .toList();
      final draft = DemoQuoteDraft(
        requestId: widget.bookingId,
        providerId: response['providerId']?.toString(),
        serviceTitle: 'NearFix service',
        items: items,
        total: (response['customerTotalLkr'] as num).toDouble(),
        savedAt:
            DateTime.tryParse(response['submittedAtUtc']?.toString() ?? '') ??
            DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.fromString(
          response['status']?.toString() ?? 'AwaitingApproval',
        ),
      );
      // The server copy wins over an older local one (e.g. a revised quote).
      DemoQuoteStore.applyServerQuote(draft);
      if (mounted) setState(() {});
    } catch (_) {
      // A missing live quotation remains an honest waiting state.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _livePoller.stop();
    _detail.dispose();
    super.dispose();
  }

  void _show(String stage) {
    setState(() {
      _stage = stage;
      _reason = null;
      _evidence = null;
      _attachmentError = null;
      _detail.clear();
    });
  }

  void _navigate(String path) {
    if (GoRouter.maybeOf(context) != null) {
      context.go(path);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  /// Opens the phone dialer ('tel') or SMS app ('sms') for [phone].
  Future<void> _launchContact(String scheme, String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    try {
      await launchUrl(Uri(scheme: scheme, path: clean));
    } catch (_) {}
  }

  Widget _action(
    String label,
    VoidCallback? action, {
    bool secondary = false,
    bool danger = false,
  }) => LifecycleAction(
    label: label,
    onPressed: action,
    outlined: secondary,
    destructive: danger,
  );

  Widget _panel(List<Widget> children, {bool highlighted = false}) =>
      LifecyclePanel(
        tint: highlighted ? const Color(0xFFFFF7ED) : Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  Widget _heading(String label) => NearFixCustomerText(
    label,
    style: const TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: 16,
      color: AppTheme.darkNavy,
    ),
  );

  Widget _info(String label, {IconData icon = Icons.info_outline}) => _panel([
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.primaryOrange),
        const SizedBox(width: 10),
        Expanded(child: NearFixCustomerText(label)),
      ],
    ),
  ], highlighted: true);

  Widget _option(
    IconData icon,
    String title,
    String description,
    VoidCallback action,
  ) => _panel([
    ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: action,
      leading: Icon(icon, color: AppTheme.primaryOrange),
      trailing: const Icon(Icons.chevron_right),
      title: _heading(title),
      subtitle: NearFixCustomerText(description),
    ),
  ]);

  String _countdown(Duration remaining) => [
    remaining.inHours,
    remaining.inMinutes.remainder(60),
    remaining.inSeconds.remainder(60),
  ].map((part) => part.toString().padLeft(2, '0')).join(':');

  Widget _total(String label, num value, {bool free = false}) => _panel([
    _heading(label),
    const SizedBox(height: 6),
    Text(
      _price(value),
      style: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        color: free ? const Color(0xFF15803D) : AppTheme.primaryOrange,
      ),
    ),
  ], highlighted: !free);

  Widget? _hero(String stage, CustomerBookingLifecycle state) {
    final data = switch (stage) {
      'free' => (
        Icons.event_busy_outlined,
        'Cancel Your Booking?',
        'Are you sure you want to cancel this service booking?',
      ),
      'options' => (
        Icons.schedule,
        'Free Cancellation Period Ended',
        'The two-hour free cancellation period has expired.',
      ),
      'admin' => (
        Icons.verified_user_outlined,
        'Request Admin Permission',
        'Explain why you need to cancel this booking.',
      ),
      'review' => (
        Icons.schedule,
        'Cancellation Under Review',
        'Your cancellation request has been submitted and is awaiting review.',
      ),
      'arrival-cancel' => (
        Icons.warning_amber,
        state.arrivalConfirmedAt == null
            ? 'Provider Arrival Requires Review'
            : 'Provider Has Already Arrived',
        'Final approval and any charges depend on admin review.',
      ),
      'charges' => (
        Icons.receipt_long_outlined,
        'Cancellation Charges',
        'Review the approved charges for your cancelled booking.',
      ),
      'cancelled' => (
        Icons.event_available_outlined,
        'Booking Cancelled Successfully!',
        'Your booking has been cancelled.',
      ),
      'arrival' => (
        Icons.location_on_outlined,
        'Has Your Provider Arrived?',
        'Please confirm that the service provider has arrived at your service location.',
      ),
      'start' => (
        Icons.play_circle_outline,
        'Authorize Work Start?',
        'Your provider has requested to start the work.',
      ),
      'quote' => (
        Icons.receipt_long_outlined,
        'Review Your Quotation',
        'Review the service charges before approving the work.',
      ),
      'reject' => (
        Icons.warning_amber,
        'Tell Us What Went Wrong',
        'Please explain why you are not satisfied with the completed service.',
      ),
      'rejected' => (
        Icons.assignment_turned_in_outlined,
        'Rejection Submitted Successfully!',
        'Your feedback has been submitted. The service provider will be notified.',
      ),
      _ => null,
    };
    if (data == null) return null;
    return LifecycleHero(
      icon: data.$1,
      title: data.$2,
      description: data.$3,
      success: stage == 'cancelled' || stage == 'rejected',
    );
  }

  Widget _input({List<String>? reasons, bool rejection = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (reasons != null) ...[
        _panel([
          _heading(rejection ? 'Rejection Reason' : 'Cancellation Reason'),
          const SizedBox(height: 8),
          for (final reason in reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: _reason == reason
                    ? const Color(0xFFFFEDD5)
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: _reason == reason
                        ? AppTheme.primaryOrange
                        : const Color(0xFFEDE8E2),
                  ),
                ),
                child: ListTile(
                  selected: _reason == reason,
                  leading: Icon(
                    _reason == reason
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _reason == reason
                        ? AppTheme.primaryOrange
                        : Colors.grey,
                  ),
                  title: NearFixCustomerText(reason),
                  onTap: () => setState(() => _reason = reason),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 12),
      ],
      _panel([
        _heading(
          rejection
              ? 'Describe the Issue'
              : reasons == null
              ? 'Reason for Cancellation'
              : 'Describe Your Reason',
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _detail,
          maxLength: 500,
          minLines: 4,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: context.customerLabel('Detailed Explanation'),
            hintText: context.customerLabel(
              rejection
                  ? 'Explain what was not completed properly...'
                  : 'Please provide more details...',
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ]),
      if (reasons != null) ...[
        const SizedBox(height: 12),
        _panel([
          OutlinedButton.icon(
            onPressed: _picking ? null : _attachPhoto,
            icon: const Icon(
              Icons.file_upload_outlined,
              color: AppTheme.primaryOrange,
            ),
            label: NearFixCustomerText(
              rejection
                  ? 'Upload Supporting Photos'
                  : 'Upload Supporting Evidence',
            ),
          ),
          if (_attachmentError != null) NearFixCustomerText(_attachmentError!),
          if (_evidence != null)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    _evidence!.bytes,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
                IconButton(
                  tooltip: context.customerLabel('Remove Photo'),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _evidence = null),
                ),
              ],
            ),
        ]),
      ],
    ],
  );

  String _price(num value) => 'LKR ${NumberFormat('#,##0.00').format(value)}';

  Widget _amount(String label, num value) => ListTile(
    dense: true,
    title: NearFixCustomerText(label),
    trailing: Text(_price(value)),
  );

  bool _isLive(String id) {
    final booking = BookingRepository.getBookingById(id);
    return booking != null &&
        !booking.isSimulated &&
        !BookingRepository.isDemoMode;
  }

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: NearFixCustomerText(text)),
    );
  }

  /// Free cancellation: the backend decides whether the period is still open.
  Future<void> _cancelFree(String id) async {
    if (!_isLive(id)) {
      _try(CustomerBookingWorkflow.cancelFree(id), 'cancelled');
      return;
    }
    try {
      final api = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(nearFixBookingApiRepositoryProvider);
      await api.cancelBooking(id);
      await _syncLive();
      if (!mounted) return;
      _show('cancelled');
    } on AppException catch (error) {
      if (error.statusCode == 409) {
        // The cancellation period ended on the server: ask for Admin review.
        await _syncLive();
        if (!mounted) return;
        _notice(
          'The free cancellation period has ended. Send a request for Admin review.',
        );
        _show('admin');
      } else {
        _notice(error.message);
      }
    } catch (_) {
      _notice('The booking could not be cancelled. Please try again.');
    }
  }

  /// After the cancellation period an Admin must approve cancelling.
  Future<void> _requestCancellation(
    String id,
    String detail, {
    String? category,
  }) async {
    if (!_isLive(id)) {
      _try(
        CustomerBookingWorkflow.requestCancellation(
          id,
          detail,
          category: category,
          evidence: _encodedEvidence,
        ),
        'review',
      );
      return;
    }
    try {
      final api = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(nearFixBookingApiRepositoryProvider);
      final reason = category == null ? detail : '$category: $detail';
      await api.requestCancellation(id, reason: reason);
      await _syncLive();
      if (!mounted) return;
      _show('review');
    } on AppException catch (error) {
      _notice(error.message);
    } catch (_) {
      _notice('The cancellation request could not be sent. Please try again.');
    }
  }

  void _try(bool success, String stage) {
    if (success) {
      _show(stage);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'This booking action is no longer available.',
          ),
        ),
      );
    }
  }

  Future<void> _approveQuotation(String bookingId) async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final repository = container.read(nearFixQuotationApiRepositoryProvider);
      await repository.approveQuotation(bookingId: bookingId);
      if (!mounted) return;
      BookingRepository.simulateQuoteApproval(bookingId);
      _show('track');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Quotation approval could not be confirmed. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _rejectQuotation(String bookingId) async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final repository = container.read(nearFixQuotationApiRepositoryProvider);
      final reason = _detail.text.trim().isNotEmpty
          ? _detail.text.trim()
          : 'Customer declined quotation';
      await repository.rejectQuotation(bookingId: bookingId, reason: reason);
      if (!mounted) return;
      BookingRepository.simulateQuoteRejection(bookingId);
      _show('track');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Quotation rejection could not be confirmed. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _acceptJobStart(String bookingId) async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final api = container.read(nearFixBookingApiRepositoryProvider);
      final jobs = await api.getJobs();
      final job = jobs
          .where((item) => item['bookingId']?.toString() == bookingId)
          .firstOrNull;
      final jobId = job?['jobId']?.toString();
      if ((_stage ?? widget.stage) == 'arrival') {
        if (jobId == null || jobId.isEmpty) {
          throw StateError('Live job record not found.');
        }
        final arrival = await api.getArrival(jobId);
        final reportId = arrival['reportId']?.toString();
        if (reportId == null || reportId.isEmpty) {
          throw StateError('Provider arrival report not found.');
        }
        await api.confirmArrival(jobId, reportId: reportId);
        if (!mounted) return;
        // Arrival confirmation does not start work; show the backend state.
        await _syncLive();
        if (mounted) _show('track');
        return;
      }
      final requestId = job?['activeStartRequestId']?.toString();
      if (jobId == null || requestId == null || requestId.isEmpty) {
        throw StateError('Live start request not found.');
      }
      await api.acceptJobStart(jobId, requestId: requestId);
      if (!mounted) return;
      // The backend started the job; show its state.
      await _syncLive();
      if (mounted) _show('track');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Job start approval could not be confirmed by the backend.',
          ),
        ),
      );
    }
  }

  Future<void> _rejectJobStart(String bookingId) async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final api = container.read(nearFixBookingApiRepositoryProvider);
      final jobs = await api.getJobs();
      final job = jobs
          .where((item) => item['bookingId']?.toString() == bookingId)
          .firstOrNull;
      final jobId = job?['jobId']?.toString();
      if ((_stage ?? widget.stage) == 'arrival') {
        if (jobId == null || jobId.isEmpty) {
          throw StateError('Live job record not found.');
        }
        final arrival = await api.getArrival(jobId);
        final reportId = arrival['reportId']?.toString();
        if (reportId == null || reportId.isEmpty) {
          throw StateError('Provider arrival report not found.');
        }
        await api.disputeArrival(
          jobId,
          reportId: reportId,
          reason: _detail.text.trim().isEmpty
              ? 'Provider has not arrived at the service location'
              : _detail.text.trim(),
        );
        if (!mounted) return;
        await _syncLive();
        if (mounted) _show('track');
        return;
      }
      final requestId = job?['activeStartRequestId']?.toString();
      if (jobId == null || requestId == null || requestId.isEmpty) {
        throw StateError('Live start request not found.');
      }
      await api.rejectJobStart(
        jobId,
        requestId: requestId,
        reason: _detail.text.trim().isEmpty
            ? 'Customer did not authorize the work start'
            : _detail.text.trim(),
      );
      if (!mounted) return;
      await _syncLive();
      if (mounted) _show('track');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Job start rejection could not be confirmed by the backend.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: BookingRepository.repositoryRevision,
    builder: (context, _) {
      final booking = BookingRepository.getBookingById(widget.bookingId);
      final lifecycle = booking?.customerLifecycle;
      if (booking == null || lifecycle == null) {
        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: const NearFixCustomerText('Booking Summary'),
          ),
          body: const Center(child: NearFixCustomerText('Booking unavailable')),
        );
      }
      final stage = _stage ?? widget.stage;
      final option = CustomerBookingWorkflow.cancellationOption(booking);
      final hasApprovedCharges =
          booking.status == BookingStatus.cancelled &&
          lifecycle.cancellationState == CustomerCancellationState.approved &&
          lifecycle.cancellationTotal > 0;
      final stageForState =
          (stage == 'cancelled' && booking.status != BookingStatus.cancelled) ||
              (stage == 'rejected' && lifecycle.completionRejectedAt == null) ||
              ((stage == 'charges' || stage == 'receipt') &&
                  !hasApprovedCharges)
          ? 'track'
          : stage == 'cancel' || stage == 'review'
          ? switch (option) {
              CustomerCancellationOption.free => 'free',
              CustomerCancellationOption.options =>
                stage == 'review' ? 'track' : 'options',
              CustomerCancellationOption.arrivalReview =>
                stage == 'review' ? 'track' : 'arrival-cancel',
              CustomerCancellationOption.underReview => 'review',
              null =>
                booking.status == BookingStatus.cancelled
                    ? lifecycle.cancellationTotal > 0 &&
                              lifecycle.cancellationPaidAt == null
                          ? 'charges'
                          : 'cancelled'
                    : 'track',
            }
          : stage;
      final (title, content) = _content(
        booking,
        lifecycle,
        stageForState,
        option,
      );
      final hero = _hero(stageForState, lifecycle);
      final showSeparateDetails =
          stageForState == 'track' || stageForState == 'arrival';
      final provider = ProviderRepository.allProviders
          .where((item) => item.id == booking.providerId)
          .firstOrNull;
      return Scaffold(
        backgroundColor: AppTheme.scaffoldBg,
        appBar: AppBar(
          centerTitle: true,
          leading: stageForState == 'admin' || stageForState == 'reason'
              ? BackButton(onPressed: () => _show('cancel'))
              : null,
          title: NearFixCustomerText(title, textAlign: TextAlign.center),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (hero != null) ...[hero, const SizedBox(height: 16)],
                LifecyclePanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heading(
                        stageForState == 'track' || stageForState == 'arrival'
                            ? 'Provider Information'
                            : 'Booking Details',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          NearFixProviderAvatar(
                            providerId: booking.providerId,
                            providerName: booking.providerName,
                            avatarAsset: booking.providerAvatar,
                            size: 44,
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
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(booking.category),
                                if (showSeparateDetails &&
                                    provider?.isVerified == true)
                                  const NearFixCustomerText(
                                    'Verified',
                                    style: TextStyle(
                                      color: Color(0xFF15803D),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                NearFixCustomerText(
                                  booking.status == BookingStatus.cancelled
                                      ? 'Cancelled'
                                      : booking.progressTitle,
                                ),
                                if (!showSeparateDetails) ...[
                                  Text(booking.id),
                                  Text(booking.serviceNames.join(', ')),
                                  Text(
                                    '${DateFormat.yMMMd().format(booking.scheduledDate)} · ${booking.timeSlot}',
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (showSeparateDetails) ...[
                  const SizedBox(height: 12),
                  _panel([
                    _heading('Booking Details'),
                    const SizedBox(height: 8),
                    Text(booking.serviceNames.join(', ')),
                    Text(
                      '${DateFormat.yMMMd().format(booking.scheduledDate)} · ${booking.timeSlot}',
                    ),
                    Text(booking.location),
                    Text(booking.id),
                  ]),
                ],
                for (final child in content) ...[
                  const SizedBox(height: 12),
                  child,
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  (String, List<Widget>) _content(
    BookingModel booking,
    CustomerBookingLifecycle state,
    String stage,
    CustomerCancellationOption? option,
  ) {
    final id = booking.id;
    final detail = _detail.text.trim();
    final keep = _action(
      'Keep Booking',
      () => Navigator.of(context).maybePop(),
      secondary: true,
    );
    final back = _action(
      'Back to My Bookings',
      () => _navigate('/nearfix/bookings'),
    );
    switch (stage) {
      case 'free':
        final deadline = CustomerBookingWorkflow.freeCancellationDeadline(
          booking,
        );
        final remaining = deadline?.difference(BookingClock.now());
        return (
          'Cancel Booking',
          [
            _panel([
              Row(
                children: [
                  const Icon(Icons.schedule, color: AppTheme.primaryOrange),
                  const SizedBox(width: 8),
                  Expanded(child: _heading('Free Cancellation Period')),
                ],
              ),
              if (remaining != null && !remaining.isNegative) ...[
                const SizedBox(height: 6),
                Text(
                  _countdown(remaining),
                  style: const TextStyle(
                    color: AppTheme.primaryOrange,
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                  ),
                ),
                const NearFixCustomerText(
                  'Time remaining to cancel without charges.',
                ),
              ] else
                const NearFixCustomerText(
                  'You can cancel this booking without charges.',
                ),
            ], highlighted: true),
            _total('Cancellation Charge', 0, free: true),
            _info(
              'Your service provider will be notified once the booking is cancelled.',
            ),
            _action(
              'Confirm Cancellation',
              () => _cancelFree(id),
              danger: true,
            ),
            keep,
          ],
        );
      case 'options':
        return (
          'Cancel Booking',
          [
            _info(
              'You can request cancellation approval or provide a valid reason for cancellation.',
            ),
            _option(
              Icons.verified_user_outlined,
              'Request Admin Permission',
              'Submit a cancellation request for admin review.',
              () => _show('admin'),
            ),
            _option(
              Icons.description_outlined,
              'Provide a Valid Reason',
              'Explain why you need to cancel your booking.',
              () => _show('reason'),
            ),
            keep,
          ],
        );
      case 'admin':
      case 'reason':
      case 'arrival-cancel':
        final admin = stage == 'admin';
        final arrival = stage == 'arrival-cancel';
        final reason = admin ? detail : '$_reason — $detail';
        final valid =
            detail.isNotEmpty &&
            reason.length <= 500 &&
            (admin || _reason != null);
        return (
          admin
              ? 'Request Cancellation Approval'
              : arrival
              ? 'Cancel Booking'
              : 'Cancellation Reason',
          [
            if (!admin)
              const NearFixCustomerText(
                'Please select a valid reason for cancelling your booking.',
              ),
            _input(reasons: admin ? null : _reasons),
            if (arrival)
              _panel([
                _heading('Possible Cancellation Charges'),
                const SizedBox(height: 8),
                const NearFixCustomerText('Possible Transport Fee'),
                const NearFixCustomerText('Possible Cancellation Fine'),
                if (state.arrivalConfirmedAt case final timestamp?)
                  Text(DateFormat.yMMMd().add_jm().format(timestamp.toLocal())),
              ], highlighted: true),
            _info('Final approval and any charges depend on admin review.'),
            _action(
              admin
                  ? 'Submit Request'
                  : arrival
                  ? 'Request Cancellation'
                  : 'Submit Cancellation Reason',
              valid
                  ? () => _requestCancellation(id, detail, category: _reason)
                  : null,
            ),
            keep,
          ],
        );
      case 'review':
        return (
          'Cancellation Status',
          [
            _panel([
              _heading('Request Details'),
              if (state.cancellationReason case final reason?) Text(reason),
              if (state.cancellationRequestedAt case final timestamp?)
                Text(DateFormat.yMMMd().add_jm().format(timestamp.toLocal())),
              const NearFixCustomerText('Awaiting Approval'),
            ]),
            _panel([
              _heading('Request Status'),
              const ListTile(
                leading: Icon(Icons.check_circle, color: Colors.green),
                title: NearFixCustomerText('Request Submitted'),
              ),
              const ListTile(
                leading: Icon(
                  Icons.radio_button_checked,
                  color: AppTheme.primaryOrange,
                ),
                title: NearFixCustomerText('Admin Review'),
              ),
              const ListTile(
                leading: Icon(Icons.circle_outlined, color: Colors.grey),
                title: NearFixCustomerText('Final Decision'),
              ),
            ]),
            _info('You will receive a notification when a decision is made.'),
            back,
          ],
        );
      case 'charges':
      case 'receipt':
        final paid = state.cancellationPaidAt != null;
        return (
          paid ? 'Cancellation Receipt' : 'Cancellation Charges',
          [
            _panel([
              _heading('Cancellation Approved'),
              _amount('Transport Charge', state.cancellationTransport),
              const Divider(),
              _amount('Cancellation Fine', state.cancellationFine),
            ]),
            _total('Total Cancellation Charges', state.cancellationTotal),
            _panel([
              _heading('Payment Status'),
              NearFixCustomerText(paid ? 'Paid (Demo)' : 'Unpaid'),
            ]),
            _info(
              'These charges relate to the approved cancellation of your booking.',
            ),
            if (paid)
              _action('Continue', () => _show('cancelled'))
            else if (booking.isSimulated &&
                BookingRepository.isDemoMode &&
                state.cancellationState == CustomerCancellationState.approved)
              _action('Pay Cancellation Charges', () {
                if (GoRouter.maybeOf(context) != null) {
                  context.push(
                    '/nearfix/payments/online?id=${Uri.encodeComponent(id)}&mode=cancellation',
                  );
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OnlinePaymentScreen(
                        bookingId: id,
                        cancellationMode: true,
                      ),
                    ),
                  );
                }
              }),
            _action(
              'Back to My Bookings',
              () => _navigate('/nearfix/bookings?tab=cancelled'),
              secondary: true,
            ),
          ],
        );
      case 'cancelled':
        return (
          'Booking Cancelled',
          [
            _panel([_heading('Cancelled')]),
            _info(
              'Your service provider will be notified once the booking is cancelled.',
            ),
            if (state.cancellationTotal > 0)
              _total('Cancellation Charge', state.cancellationTotal),
            if (state.cancellationTotal > 0)
              NearFixCustomerText(
                state.cancellationPaidAt == null ? 'Unpaid' : 'Paid (Demo)',
              ),
            if (state.cancellationPaidAt != null)
              _action(
                'View Cancellation Receipt',
                () => _show('receipt'),
                secondary: true,
              ),
            _action(
              'View Cancelled Bookings',
              () => _navigate('/nearfix/bookings?tab=cancelled'),
            ),
            _action('Home', () => _navigate('/nearfix/home'), secondary: true),
          ],
        );
      case 'arrival':
        final canRespond =
            state.awaitingStart &&
            !booking.isCancellationPending &&
            state.startRequestedAt == _requestAt &&
            booking.isActive;
        return (
          'Job Start Confirmation',
          [
            _info(
              'Confirm only if the service provider is present at the correct service location.',
            ),
            _action(
              BookingRepository.isDemoMode
                  ? 'Confirm & Start Job'
                  : 'Confirm Arrival',
              canRespond ? () => _acceptJobStart(id) : null,
            ),
            _action(
              'Provider Has Not Arrived',
              canRespond ? () => _rejectJobStart(id) : null,
              secondary: true,
              danger: true,
            ),
          ],
        );
      case 'start':
        final canAuthorize =
            !BookingRepository.isDemoMode &&
            LiveBookingMeta.of(id)?.startRequestId != null &&
            !booking.isCancellationPending &&
            booking.isActive;
        return (
          'Work Start Authorization',
          [
            _info(
              canAuthorize
                  ? 'Your provider is ready to start the work. Authorize only if you agree to start now.'
                  : 'There is no Start Work request awaiting your authorization.',
            ),
            _action(
              'Authorize Work Start',
              canAuthorize ? () => _acceptJobStart(id) : null,
            ),
            _action(
              'Do Not Start Yet',
              canAuthorize ? () => _rejectJobStart(id) : null,
              secondary: true,
              danger: true,
            ),
          ],
        );
      case 'quote':
        final quote = DemoQuoteStore.getDraft(id);
        final awaiting =
            quote?.quoteStatus == DemoQuoteStatus.awaitingApproval &&
            booking.isActive &&
            !booking.isCancellationPending &&
            !booking.isQuoteApproved;
        return (
          'Quotation Details',
          [
            if (quote == null)
              const NearFixCustomerText('Awaiting Quotation Approval')
            else ...[
              _panel([
                _heading('Itemized Quotation'),
                for (final item in quote.items)
                  _amount(item.description, item.amount),
              ]),
              _total('Total Quoted Amount', quote.total),
              _info(
                'Please review all charges carefully. Any additional or revised charges require your approval.',
              ),
              // Say why the buttons are off once the quote is decided.
              if (quote.quoteStatus == DemoQuoteStatus.approved)
                _info(
                  'You have approved this quotation. The next step is with your provider: arrival, then a Start Work request for you to authorize.',
                  icon: Icons.check_circle_outline,
                )
              else if (quote.quoteStatus == DemoQuoteStatus.rejected)
                _info(
                  'You rejected this quotation. Waiting for your provider to send a revised quotation.',
                ),
            ],
            _action(
              'Approve Quotation',
              awaiting ? () => _approveQuotation(id) : null,
            ),
            _action(
              'Reject Quotation',
              awaiting ? () => _rejectQuotation(id) : null,
              secondary: true,
              danger: true,
            ),
          ],
        );
      case 'reject':
        final awaiting =
            booking.canConfirmCustomerCompletion &&
            state.completionRequestedAt == _requestAt;
        return (
          'Reject Job Completion',
          [
            _input(reasons: _rejectionReasons, rejection: true),
            _info(
              'Payment will remain unavailable until you confirm service completion.',
            ),
            _action(
              'Submit Rejection',
              awaiting &&
                      _reason != null &&
                      detail.isNotEmpty &&
                      detail.characters.length <= 500
                  ? () => _try(
                      CustomerBookingWorkflow.rejectCompletion(
                        id,
                        _requestAt!,
                        detail,
                        category: _reason,
                        evidence: _encodedEvidence,
                      ),
                      'rejected',
                    )
                  : null,
            ),
            _action(
              'Cancel',
              () => Navigator.of(context).maybePop(),
              secondary: true,
            ),
          ],
        );
      case 'rejected':
        return (
          'Rejection Submitted',
          [
            _panel([
              _heading('Rejection Reason'),
              if (booking.isSimulated) const NearFixCustomerText('Demo'),
              if (state.completionRejectionReason case final reason?)
                Text(reason),
              const SizedBox(height: 8),
              NearFixCustomerText(
                state.awaitingCompletion || !booking.isActive
                    ? booking.progressTitle
                    : 'Awaiting Resolution',
              ),
              NearFixCustomerText(booking.displayPaymentStatus),
            ]),
            _panel([
              _heading('What happens next?'),
              for (final (index, label) in [
                'The service provider will review your feedback.',
                'The provider can correct the work and request completion again.',
                'You will receive a new notification when the work is ready for confirmation.',
              ].indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 13,
                    backgroundColor: const Color(0xFFFFEDD5),
                    child: Text('${index + 1}'),
                  ),
                  title: NearFixCustomerText(label),
                ),
            ], highlighted: true),
            _info(
              'Payment will remain unavailable until you confirm service completion.',
              icon: Icons.verified_user_outlined,
            ),
            back,
          ],
        );
      default:
        final sentQuote = DemoQuoteStore.getDraft(id);
        final reached = <(String, bool, DateTime?)>[
          ('Booking Requested', true, booking.createdAt),
          (
            'Provider Accepted',
            booking.isProviderAccepted,
            booking.effectiveAcceptanceTimestamp,
          ),
          if (state.enRouteAt != null)
            ('Provider On the Way', true, state.enRouteAt),
          // The provider's quotation shows here as soon as it is sent.
          (
            sentQuote?.quoteStatus == DemoQuoteStatus.awaitingApproval &&
                    !booking.isQuoteApproved
                ? 'Quotation Received'
                : 'Quotation Approved',
            booking.isQuoteApproved,
            state.quotationApprovedAt,
          ),
          (
            'Awaiting Provider Arrival Confirmation',
            state.arrivalConfirmedAt != null,
            state.arrivalConfirmedAt,
          ),
          (
            'Work in Progress',
            booking.status == BookingStatus.inProgress ||
                booking.status == BookingStatus.completed,
            booking.jobStartTimestamp,
          ),
          (
            'Work Finished',
            booking.isWorkFinished,
            state.completionRequestedAt,
          ),
          (
            'Awaiting Completion Confirmation',
            state.completionConfirmedAt != null,
            state.completionConfirmedAt,
          ),
          (
            'Service Completed',
            booking.status == BookingStatus.completed,
            booking.completionDateTime,
          ),
        ];
        final current = reached.indexWhere((stage) => !stage.$2);
        return (
          'Track Booking',
          [
            _panel([
              _heading('Booking Progress'),
              for (final (index, entry) in reached.indexed)
                ListTile(
                  leading: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        entry.$2
                            ? Icons.check_circle
                            : index == current
                            ? Icons.radio_button_checked
                            : Icons.circle_outlined,
                        color: entry.$2
                            ? Colors.green
                            : index == current
                            ? AppTheme.primaryOrange
                            : Colors.grey,
                      ),
                      if (index < reached.length - 1)
                        Container(
                          width: 2,
                          height: 14,
                          color: const Color(0xFFFED7AA),
                        ),
                    ],
                  ),
                  title: NearFixCustomerText(entry.$1),
                  subtitle: entry.$3 == null
                      ? null
                      : Text(
                          DateFormat.yMMMd().add_jm().format(
                            entry.$3!.toLocal(),
                          ),
                        ),
                ),
            ]),
            if (state.awaitingStart &&
                !booking.isCancellationPending &&
                booking.isActive)
              _action(
                'Confirm Provider Arrival',
                () => openBookingWorkflow(context, id, 'arrival'),
              ),
            if (booking.isActive &&
                !booking.isQuoteApproved &&
                !booking.isCancellationPending)
              _action('Review Quotation', () => _show('quote')),
            if (!BookingRepository.isDemoMode &&
                LiveBookingMeta.of(id)?.startRequestId != null &&
                booking.isActive &&
                !booking.isCancellationPending)
              _action('Authorize Work Start', () => _show('start')),
            if (booking.canConfirmCustomerCompletion &&
                GoRouter.maybeOf(context) != null)
              _action(
                'Confirm Completion',
                () => context.push(
                  '/nearfix/bookings/completion?id=${Uri.encodeComponent(id)}',
                ),
              ),
            // Chat, call and SMS only from acceptance until work starts.
            if (booking.isInPreWorkWindow && GoRouter.maybeOf(context) != null)
              _action(
                'Chat with Provider',
                () => context.push(
                  '/nearfix/bookings/chat?id=${Uri.encodeComponent(id)}',
                ),
                secondary: true,
              ),
            if (booking.isInPreWorkWindow &&
                (booking.providerPhone?.trim().isNotEmpty ?? false)) ...[
              _action(
                'Call Provider',
                () => _launchContact('tel', booking.providerPhone!),
                secondary: true,
              ),
              _action(
                'Message Provider',
                () => _launchContact('sms', booking.providerPhone!),
                secondary: true,
              ),
            ],
            // Normal cancellation ends once work starts; a pending review stays visible.
            if (option != null &&
                (!booking.hasWorkStarted || booking.isCancellationPending))
              _action(
                option == CustomerCancellationOption.underReview
                    ? 'Cancellation Under Review'
                    : 'Cancel Booking',
                () => openBookingWorkflow(context, id, 'cancel'),
                secondary: true,
                danger: true,
              ),
          ],
        );
    }
  }
}
