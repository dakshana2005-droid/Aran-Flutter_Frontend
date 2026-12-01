import '../../payments/screens/online_payment_screen.dart';

import 'package:image_picker/image_picker.dart';

import '../../feedback/models/service_concern.dart';

import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../quotations/models/demo_quote.dart';
import '../models/booking_model.dart';
import '../models/customer_booking_lifecycle.dart';
import '../repositories/booking_repository.dart';
import '../repositories/customer_booking_workflow.dart';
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
  }

  @override
  void dispose() {
    _timer?.cancel();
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

  Widget _action(
    String label,
    VoidCallback? action, {
    bool secondary = false,
    bool danger = false,
  }) {
    final text = NearFixCustomerText(label);
    final color = danger ? Colors.red.shade700 : AppTheme.primaryOrange;
    if (secondary) {
      return OutlinedButton(
        onPressed: action,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color),
        ),
        child: text,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: action == null
            ? null
            : const LinearGradient(
                colors: [AppTheme.primaryOrange, Color(0xFFF59E0B)],
              ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
        ),
        onPressed: action,
        child: text,
      ),
    );
  }

  Widget _input({List<String>? reasons, bool rejection = false}) => Column(
    children: [
      if (reasons != null)
        DropdownButtonFormField<String>(
          initialValue: _reason,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: context.customerLabel(
              rejection ? 'Rejection Reason' : 'Cancellation Reason',
            ),
          ),
          items: [
            for (final reason in reasons)
              DropdownMenuItem(
                value: reason,
                child: NearFixCustomerText(reason),
              ),
          ],
          onChanged: (value) => setState(() => _reason = value),
        ),
      TextField(
        controller: _detail,
        maxLength: 500,
        minLines: 3,
        maxLines: 6,
        decoration: InputDecoration(
          labelText: context.customerLabel('Detailed Explanation'),
        ),
        onChanged: (_) => setState(() {}),
      ),
      if (reasons != null) ...[
        OutlinedButton.icon(
          onPressed: _picking ? null : _attachPhoto,
          icon: const Icon(Icons.photo_library_outlined),
          label: const NearFixCustomerText('Attach Photo (Optional)'),
        ),
        if (_attachmentError != null) NearFixCustomerText(_attachmentError!),
        if (_evidence != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.memory(_evidence!.bytes, width: 56, height: 56),
              IconButton(
                tooltip: context.customerLabel('Remove Photo'),
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _evidence = null),
              ),
            ],
          ),
      ],
    ],
  );

  String _price(num value) => 'LKR ${NumberFormat('#,##0.00').format(value)}';

  Widget _amount(String label, num value) => ListTile(
    dense: true,
    title: NearFixCustomerText(label),
    trailing: Text(_price(value)),
  );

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
      final stageForState = stage == 'cancel' || stage == 'review'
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
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(centerTitle: true, title: NearFixCustomerText(title)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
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
                              Text(booking.id),
                              Text(booking.serviceNames.join(', ')),
                              if (stageForState == 'arrival')
                                Text(
                                  '★ ${ProviderRepository.getProviderById(booking.providerId).rating.toStringAsFixed(1)}',
                                ),
                              Text(
                                '${DateFormat.yMMMd().format(booking.scheduledDate)} · ${booking.timeSlot}',
                              ),
                              Text(booking.location),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...content,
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
      secondary: true,
    );
    switch (stage) {
      case 'free':
        final deadline = CustomerBookingWorkflow.freeCancellationDeadline(
          booking,
        );
        final remaining = deadline?.difference(BookingClock.now());
        return (
          'Free Cancellation',
          [
            const NearFixCustomerText(
              'You can cancel this booking without charges.',
            ),
            if (remaining != null && !remaining.isNegative)
              Text(
                '${context.customerLabel('Remaining Cancellation Time')} ${remaining.inMinutes}m ${remaining.inSeconds % 60}s',
              ),
            _amount('Cancellation Fee', 0),
            _action(
              'Confirm Cancellation',
              () => _try(CustomerBookingWorkflow.cancelFree(id), 'cancelled'),
            ),
            keep,
          ],
        );
      case 'options':
        return (
          'Free Cancellation Period Ended',
          [
            const NearFixCustomerText(
              'The two-hour free cancellation period has expired.',
            ),
            _action('Request Admin Permission', () => _show('admin')),
            _action(
              'Provide a Valid Reason',
              () => _show('reason'),
              secondary: true,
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
              ? 'Request Admin Permission'
              : arrival
              ? 'Cancel After Provider Arrival'
              : 'Provide a Valid Reason',
          [
            if (arrival) ...[
              NearFixCustomerText(
                state.arrivalConfirmedAt == null
                    ? 'Provider Arrival Requires Review'
                    : 'Provider Has Arrived',
              ),
              const NearFixCustomerText('Possible Transport Fee'),
              const NearFixCustomerText('Possible Cancellation Fine'),
            ],
            const NearFixCustomerText(
              'Final approval and any charges depend on admin review.',
            ),
            _input(reasons: admin ? null : _reasons),
            _action(
              admin
                  ? 'Submit Request'
                  : arrival
                  ? 'Request Cancellation'
                  : 'Submit Cancellation Reason',
              valid
                  ? () => _try(
                      CustomerBookingWorkflow.requestCancellation(
                        id,
                        detail,
                        category: _reason,
                        evidence: _encodedEvidence,
                      ),
                      'review',
                    )
                  : null,
            ),
            if (arrival)
              keep
            else
              _action('Go Back', () => _show('cancel'), secondary: true),
          ],
        );
      case 'review':
        return (
          'Cancellation Under Review',
          [
            const NearFixCustomerText('Request Under Review'),
            const NearFixCustomerText('Awaiting Approval'),
            const NearFixCustomerText(
              'You will receive a notification when a decision is made.',
            ),
            back,
          ],
        );
      case 'charges':
      case 'receipt':
        final paid = state.cancellationPaidAt != null;
        return (
          paid ? 'Cancellation Receipt' : 'Cancellation Charges',
          [
            const NearFixCustomerText('Cancellation Approved'),
            _amount('Transport Fee', state.cancellationTransport),
            _amount('Cancellation Fine', state.cancellationFine),
            _amount('Total Cancellation Charges', state.cancellationTotal),
            NearFixCustomerText(paid ? 'Paid (Demo)' : 'Unpaid'),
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
          'Booking Cancelled Successfully',
          [
            const NearFixCustomerText('Your booking has been cancelled.'),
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
            !state.cancellationPending &&
            state.startRequestedAt == _requestAt &&
            booking.isActive;
        return (
          'Has Your Provider Arrived?',
          [
            _action(
              'Confirm & Start Job',
              canRespond
                  ? () => _try(
                      CustomerBookingWorkflow.respondToStart(
                        id,
                        _requestAt!,
                        arrived: true,
                      ),
                      booking.isQuoteApproved ? 'track' : 'quote',
                    )
                  : null,
            ),
            _action(
              'Provider Has Not Arrived',
              canRespond
                  ? () => _try(
                      CustomerBookingWorkflow.respondToStart(
                        id,
                        _requestAt!,
                        arrived: false,
                      ),
                      'track',
                    )
                  : null,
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
            !state.cancellationPending &&
            !booking.isQuoteApproved;
        return (
          'Review Quotation',
          [
            if (quote == null)
              const NearFixCustomerText('Awaiting Quotation Approval')
            else ...[
              for (final item in quote.items)
                _amount(item.description, item.amount),
              _amount('Total Amount', quote.total),
            ],
            _action(
              'Approve Quotation',
              awaiting
                  ? () => _try(
                      BookingRepository.simulateQuoteApproval(id),
                      'track',
                    )
                  : null,
            ),
            _action(
              'Reject Quotation',
              awaiting
                  ? () => _try(
                      BookingRepository.simulateQuoteRejection(id),
                      'track',
                    )
                  : null,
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
            const NearFixCustomerText('Why Are You Rejecting?'),
            _input(reasons: _rejectionReasons, rejection: true),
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
              'Go Back',
              () => Navigator.of(context).maybePop(),
              secondary: true,
            ),
          ],
        );
      case 'rejected':
        return (
          'Rejection Submitted',
          [
            const NearFixCustomerText('Awaiting Resolution'),
            const NearFixCustomerText(
              'Your provider has been notified in this demo.',
            ),
            back,
          ],
        );
      default:
        final reached = [
          ('Booking Requested', true),
          ('Provider Accepted', booking.isProviderAccepted),
          if (state.enRouteAt != null) ('Provider On the Way', true),
          (
            'Awaiting Provider Arrival Confirmation',
            state.arrivalConfirmedAt != null,
          ),
          (
            'Work in Progress',
            booking.status == BookingStatus.inProgress ||
                booking.status == BookingStatus.completed,
          ),
          (
            'Awaiting Completion Confirmation',
            state.completionConfirmedAt != null,
          ),
          ('Service Completed', booking.status == BookingStatus.completed),
        ];
        final current = reached.indexWhere((stage) => !stage.$2);
        return (
          'Track Booking',
          [
            for (final (index, entry) in reached.indexed)
              ListTile(
                leading: Icon(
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
                title: NearFixCustomerText(entry.$1),
              ),
            if (state.awaitingStart &&
                !state.cancellationPending &&
                booking.isActive)
              _action(
                'Confirm Provider Arrival',
                () => openBookingWorkflow(context, id, 'arrival'),
              ),
            if (booking.isActive &&
                !booking.isQuoteApproved &&
                !state.cancellationPending)
              _action('Review Quotation', () => _show('quote')),
            if (booking.canConfirmCustomerCompletion &&
                GoRouter.maybeOf(context) != null)
              _action(
                'Confirm Completion',
                () => context.push(
                  '/nearfix/bookings/completion?id=${Uri.encodeComponent(id)}',
                ),
              ),
            if (booking.isProviderAccepted && GoRouter.maybeOf(context) != null)
              _action(
                'Chat with Provider',
                () => context.push(
                  '/nearfix/bookings/chat?id=${Uri.encodeComponent(id)}',
                ),
                secondary: true,
              ),
            if (option != null)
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
