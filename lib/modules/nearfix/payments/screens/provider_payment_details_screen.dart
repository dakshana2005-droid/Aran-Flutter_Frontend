import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/services/live_poller.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../services/provider_job_payment.dart';
import '../widgets/provider_payment_widgets.dart';
import 'provider_payment_receipt_screen.dart';

/// Provider view of a completed job's customer payment: the method the
/// customer chose, the amounts and the status, read from the backend.
///
/// Cash on Delivery waiting for the provider shows Cash Received. Pops with
/// `true` once the payment is Paid.
class ProviderPaymentDetailsScreen extends StatefulWidget {
  const ProviderPaymentDetailsScreen({
    super.key,
    required this.booking,
    this.loader,
    this.confirmCash,
    this.pollInterval,
  });

  final BookingModel booking;

  /// Reads the payment; defaults to the backend. Replaced in tests.
  final Future<ProviderJobPayment> Function()? loader;

  /// Confirms the cash for a job id; defaults to the backend. Replaced in tests.
  final Future<void> Function(String jobId)? confirmCash;

  /// Fastest refresh while waiting for the customer (tests shorten it).
  final Duration? pollInterval;

  @override
  State<ProviderPaymentDetailsScreen> createState() =>
      _ProviderPaymentDetailsScreenState();
}

class _ProviderPaymentDetailsScreenState
    extends State<ProviderPaymentDetailsScreen> {
  ProviderJobPayment? _payment;
  Future<void>? _reading;
  bool _loadFailed = false;
  bool _confirming = false;
  LivePoller? _poller;

  @override
  void initState() {
    super.initState();
    final fast = widget.pollInterval ?? const Duration(seconds: 5);
    // Adaptive refresh while the payment is open: the customer may choose
    // Cash or pay online at any moment. Stops once the payment is Paid.
    _poller = LivePoller(
      fast: fast,
      medium: fast * 2,
      slow: fast * 4,
      ticksPerStep: 6,
      isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
      onTick: () async {
        await _refresh();
        return _payment?.signature;
      },
    )..start();
  }

  @override
  void dispose() {
    _poller?.dispose();
    super.dispose();
  }

  /// One read at a time; callers during a read wait for that read.
  Future<void> _refresh() => _reading ??= _read().whenComplete(() {
    _reading = null;
  });

  Future<void> _read() async {
    try {
      final payment = await (widget.loader?.call() ?? _readBackend());
      if (!mounted) return;
      setState(() {
        _payment = payment;
        _loadFailed = false;
      });
      if (payment.isPaid) {
        _poller?.dispose();
        _poller = null;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  Future<ProviderJobPayment> _readBackend() {
    final container = ProviderScope.containerOf(context, listen: false);
    return ProviderJobPayment.load(
      booking: widget.booking,
      jobs: container.read(nearFixBookingApiRepositoryProvider),
      provider: container.read(nearFixProviderApiRepositoryProvider),
      quotations: container.read(nearFixQuotationApiRepositoryProvider),
      knownJobId: _payment?.jobId,
    );
  }

  Future<void> _confirmCashBackend(String jobId) {
    final container = ProviderScope.containerOf(context, listen: false);
    return container
        .read(nearFixProviderApiRepositoryProvider)
        .confirmCashPayment(jobId);
  }

  Future<void> _onCashReceived() async {
    final payment = _payment;
    if (_confirming ||
        payment == null ||
        payment.state != ProviderPaymentState.awaitingCash) {
      return;
    }
    final confirmed = await _askCashConfirmation(payment);
    if (confirmed != true || !mounted || _confirming) return;
    setState(() => _confirming = true);
    String? error;
    try {
      await (widget.confirmCash?.call(payment.jobId) ??
          _confirmCashBackend(payment.jobId));
    } on AppException catch (e) {
      // 409: already confirmed (another tap, another device) or no longer
      // confirmable; the backend state read below decides.
      error = e.statusCode == 409
          ? null
          : e.statusCode == 404
          ? 'The customer has not chosen cash payment yet.'
          : 'Unable to confirm the cash payment. Please try again.';
    } catch (_) {
      error = 'Unable to confirm the cash payment. Please try again.';
    }
    // Paid only when the backend says so.
    if (error == null) await _refresh();
    if (!mounted) return;
    setState(() => _confirming = false);
    final latest = _payment;
    if (error == null && latest != null && latest.isPaid) {
      _openReceipt(latest);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            providerPaymentText(
              context,
              error ?? 'This cash payment cannot be confirmed right now.',
            ),
          ),
        ),
      );
  }

  Future<bool?> _askCashConfirmation(ProviderJobPayment payment) {
    final amount = payment.total == null
        ? providerPaymentText(context, 'Total customer charge')
        : formatPaymentLkr(payment.total!);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          providerPaymentText(context, 'Confirm cash received?'),
          style: const TextStyle(
            color: NearFixPalette.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          cashConfirmationMessage(context, amount, payment.customerName),
          style: const TextStyle(color: NearFixPalette.navy, height: 1.4),
        ),
        actions: [
          TextButton(
            key: const ValueKey('cash_received_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              providerPaymentText(context, 'Cancel'),
              style: const TextStyle(color: NearFixPalette.slate),
            ),
          ),
          FilledButton(
            key: const ValueKey('cash_received_confirm_button'),
            style: FilledButton.styleFrom(
              backgroundColor: NearFixPalette.verifiedGreen,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(providerPaymentText(context, 'Yes, received')),
          ),
        ],
      ),
    );
  }

  void _openReceipt(ProviderJobPayment payment) {
    // The receipt replaces this page; Job Details learns the job is paid.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ProviderPaymentReceiptScreen(
          booking: widget.booking,
          payment: payment,
          loader: widget.loader,
        ),
      ),
      result: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final payment = _payment;
    return PopScope(
      canPop: !_confirming,
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  ProviderPaymentTopBar(
                    title: providerPaymentText(context, 'Payment Details'),
                  ),
                  Expanded(child: _body(payment)),
                  if (payment != null) _bottomAction(payment),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(ProviderJobPayment? payment) {
    if (payment == null) {
      return Center(
        child: _loadFailed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    providerPaymentText(
                      context,
                      'Payment details could not be loaded.',
                    ),
                    style: const TextStyle(color: NearFixPalette.navy),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    key: const ValueKey('provider_payment_retry_button'),
                    onPressed: _refresh,
                    child: Text(providerPaymentText(context, 'Try Again')),
                  ),
                ],
              )
            : const CircularProgressIndicator(
                color: NearFixPalette.vividOrange,
              ),
      );
    }
    return RefreshIndicator(
      color: NearFixPalette.vividOrange,
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
        children: [
          _statusBanner(payment),
          const SizedBox(height: 14),
          if (payment.isSimulated) ...[
            const SimulatedPaymentNote(),
            const SizedBox(height: 12),
          ],
          ProviderPaymentCard(
            children: [
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Customer name'),
                value: payment.customerName,
              ),
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Booking ID'),
                value: payment.bookingId,
              ),
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Service'),
                value: payment.serviceName,
              ),
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Payment method'),
                value: paymentMethodLabel(context, payment),
              ),
              ProviderPaymentRow(
                key: const ValueKey('provider_payment_status_value'),
                label: providerPaymentText(context, 'Payment status'),
                value: paymentStatusLabel(context, payment),
                valueColor: paymentStatusColor(payment),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProviderPaymentCard(
            title: providerPaymentText(context, 'Amounts'),
            children: paymentAmountRows(
              context,
              payment,
              totalLabel: 'Total customer charge',
            ),
          ),
          if (_loadFailed) ...[
            const SizedBox(height: 12),
            Text(
              providerPaymentText(
                context,
                'Payment details could not be loaded.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusBanner(ProviderJobPayment payment) {
    final color = paymentStatusColor(payment);
    final message = switch (payment.state) {
      ProviderPaymentState.awaitingCustomer =>
        'The customer has not chosen how to pay yet. This page updates automatically.',
      ProviderPaymentState.awaitingCash =>
        'Collect the cash from the customer, then tap Cash Received.',
      ProviderPaymentState.onlinePending =>
        'The customer is paying online. This page updates automatically.',
      ProviderPaymentState.failed =>
        'The last payment attempt failed. The customer can pay again.',
      ProviderPaymentState.paid => null,
    };
    return Container(
      key: const ValueKey('provider_payment_status_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            payment.isPaid
                ? Icons.check_circle_rounded
                : payment.state == ProviderPaymentState.failed
                ? Icons.error_outline_rounded
                : Icons.hourglass_top_rounded,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paymentStatusLabel(context, payment),
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    providerPaymentText(context, message),
                    style: const TextStyle(
                      color: NearFixPalette.navy,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomAction(ProviderJobPayment payment) {
    final Widget? action = switch (payment.state) {
      ProviderPaymentState.awaitingCash => ProviderPaymentPrimaryButton(
        key: const ValueKey('provider_cash_received_button'),
        label: providerPaymentText(context, 'Cash Received'),
        icon: Icons.payments_outlined,
        busy: _confirming,
        onTap: _onCashReceived,
      ),
      ProviderPaymentState.paid => ProviderPaymentPrimaryButton(
        key: const ValueKey('provider_view_receipt_button'),
        label: providerPaymentText(context, 'View Receipt'),
        icon: Icons.receipt_long_rounded,
        onTap: () => _openReceipt(payment),
      ),
      _ => null,
    };
    if (action == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: action,
    );
  }
}
