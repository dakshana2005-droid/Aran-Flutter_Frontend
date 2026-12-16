import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/models/booking_model.dart';
import '../../earnings/screens/earning_screen.dart';
import '../../home/screens/provider_dashboard_screen.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../services/provider_job_payment.dart';
import '../widgets/provider_payment_widgets.dart';

/// Provider receipt of a paid job. Opens with the payment that was just
/// confirmed, or reads it from the backend (reopened completed job).
class ProviderPaymentReceiptScreen extends StatefulWidget {
  const ProviderPaymentReceiptScreen({
    super.key,
    required this.booking,
    this.payment,
    this.loader,
  });

  final BookingModel booking;
  final ProviderJobPayment? payment;

  /// Reads the payment; defaults to the backend. Replaced in tests.
  final Future<ProviderJobPayment> Function()? loader;

  @override
  State<ProviderPaymentReceiptScreen> createState() =>
      _ProviderPaymentReceiptScreenState();
}

class _ProviderPaymentReceiptScreenState
    extends State<ProviderPaymentReceiptScreen> {
  ProviderJobPayment? _payment;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _payment = widget.payment;
    // A just-confirmed cash payment has no commission rows yet in hand.
    if (_payment == null || !_payment!.isPaid || _payment!.commissionDue == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    if (_loading || !mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final payment = await (widget.loader?.call() ?? _readBackend());
      if (!mounted) return;
      setState(() => _payment = payment);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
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

  void _viewEarnings() {
    // The Earnings screen reads the latest earnings when it opens.
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const EarningScreen()),
    );
  }

  void _backToHome() {
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const ProviderDashboardScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final payment = _payment;
    return Scaffold(
      backgroundColor: NearFixPalette.offWhite,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                ProviderPaymentTopBar(
                  title: providerPaymentText(context, 'Payment Receipt'),
                ),
                Expanded(child: _body(payment)),
                if (payment != null && payment.isPaid)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      children: [
                        ProviderPaymentPrimaryButton(
                          key: const ValueKey('receipt_back_to_home_button'),
                          label: providerPaymentText(context, 'Back to Home'),
                          onTap: _backToHome,
                        ),
                        const SizedBox(height: 10),
                        ProviderPaymentOutlinedButton(
                          key: const ValueKey('receipt_view_earnings_button'),
                          label: providerPaymentText(context, 'View Earnings'),
                          icon: Icons.account_balance_wallet_outlined,
                          onPressed: _viewEarnings,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(ProviderJobPayment? payment) {
    if (payment == null) {
      return Center(
        child: _loading
            ? const CircularProgressIndicator(color: NearFixPalette.vividOrange)
            : _retry(),
      );
    }
    if (!payment.isPaid) {
      // Not paid: the receipt does not exist yet.
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '${providerPaymentText(context, 'Payment status')}: '
            '${paymentStatusLabel(context, payment)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: NearFixPalette.navy, fontSize: 15),
          ),
        ),
      );
    }
    final commissionDue = payment.commissionDue;
    final net = payment.netEarnings;
    return RefreshIndicator(
      color: NearFixPalette.vividOrange,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              key: const ValueKey('receipt_success_icon'),
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: NearFixPalette.verifiedGreen.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: NearFixPalette.verifiedGreen,
                size: 52,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            providerPaymentText(context, 'Payment Received Successfully'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: NearFixPalette.navy,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (payment.paidAt != null) ...[
            const SizedBox(height: 6),
            Text(
              formatPaymentDateTime(payment.paidAt!),
              textAlign: TextAlign.center,
              style: const TextStyle(color: NearFixPalette.slate, fontSize: 13),
            ),
          ],
          const SizedBox(height: 18),
          if (payment.isSimulated) ...[
            const SimulatedPaymentNote(),
            const SizedBox(height: 12),
          ],
          ProviderPaymentCard(
            children: [
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Booking ID'),
                value: payment.bookingId,
              ),
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Customer name'),
                value: payment.customerName,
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
                label: providerPaymentText(context, 'Payment date & time'),
                value: payment.paidAt == null
                    ? '—'
                    : formatPaymentDateTime(payment.paidAt!),
              ),
              ProviderPaymentRow(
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
              totalLabel: 'Total amount received',
            ),
          ),
          const SizedBox(height: 14),
          ProviderPaymentCard(
            title: providerPaymentText(context, 'Commission & earnings'),
            children: [
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Platform commission due'),
                value: commissionDue == null
                    ? '—'
                    : formatPaymentLkr(commissionDue),
              ),
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Commission collected'),
                value: formatPaymentLkr(payment.commissionCollected),
              ),
              if (payment.commissionOutstanding != null)
                ProviderPaymentRow(
                  label: providerPaymentText(context, 'Commission outstanding'),
                  value: formatPaymentLkr(payment.commissionOutstanding!),
                  valueColor: payment.commissionOutstanding! > 0
                      ? const Color(0xFFB45309)
                      : NearFixPalette.verifiedGreen,
                ),
              const Divider(height: 18, color: Color(0xFFE2E8F0)),
              ProviderPaymentRow(
                label: providerPaymentText(context, 'Your net earnings'),
                value: net == null ? '—' : formatPaymentLkr(net),
                emphasize: true,
                valueColor: NearFixPalette.verifiedGreen,
              ),
              const SizedBox(height: 8),
              Text(
                providerPaymentText(
                  context,
                  'Commission applies to labour only (10% / 15% / 20%). Materials, parts and transport are excluded.',
                ),
                style: const TextStyle(
                  color: NearFixPalette.slate,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (_loading) ...[
            const SizedBox(height: 12),
            const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: NearFixPalette.vividOrange,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _retry() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        providerPaymentText(context, 'Payment details could not be loaded.'),
        style: const TextStyle(color: NearFixPalette.navy),
      ),
      if (_failed) ...[
        const SizedBox(height: 12),
        TextButton(
          onPressed: _load,
          child: Text(providerPaymentText(context, 'Try Again')),
        ),
      ],
    ],
  );
}
