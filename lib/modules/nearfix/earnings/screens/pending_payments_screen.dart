import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../models/earnings_models.dart';
import '../services/demo_earnings_store.dart';
import 'payment_details_screen.dart';

/// Screen: Pending Payments
/// Displays all jobs awaiting customer payment with action to record payment.
class PendingPaymentsScreen extends StatelessWidget {
  const PendingPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return AnimatedBuilder(
      animation: DemoEarningsStore.notifier,
      builder: (context, _) {
        final pendingJobs = DemoEarningsStore.pendingJobs;

        return NearFixTapSpotlight(
          child: Scaffold(
            backgroundColor: NearFixPalette.offWhite,
            body: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context, l10n),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSummaryCard(context, l10n, pendingJobs),
                          const SizedBox(height: 20),
                          if (pendingJobs.isEmpty)
                            _buildEmptyState(context, l10n)
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: pendingJobs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                return _buildPendingJobCard(
                                  context,
                                  pendingJobs[index],
                                  l10n,
                                );
                              },
                            ),
                        ],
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
  }

  Widget _buildTopBar(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: NearFixPalette.vividOrange.withValues(alpha: 0.6),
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
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.pendingPaymentsTitle,
                  key: const Key('pending_payments_screen_title'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    NearFixLocalizations l10n,
    List<DemoJobEarningsRecord> jobs,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: NearFixPalette.cardShadow,
        border: Border.all(
          color: const Color(0xFFD97706).withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${jobs.length} ${l10n.pendingPaymentsTitle}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    Text(
                      l10n.pendingCustomerPayment,
                      style: const TextStyle(
                        fontSize: 12,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            DemoEarningsStore.formattedPendingCustomerPaymentTotal,
            key: const Key('pending_payments_total_amount'),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFFD97706),
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 48,
            color: Color(0xFF16A34A),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.noPendingPayments,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: NearFixPalette.navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingJobCard(
    BuildContext context,
    DemoJobEarningsRecord record,
    NearFixLocalizations l10n,
  ) {
    return Container(
      key: Key('pending_job_card_${record.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: NearFixPalette.cardShadow,
        border: Border.all(
          color: NearFixPalette.navy.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.serviceTitle,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${record.category} • ${record.customerName}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.paymentPending,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: NearFixPalette.slate,
              ),
              const SizedBox(width: 5),
              Text(
                '${record.formattedDate} • ${record.formattedTime}',
                style: const TextStyle(
                  fontSize: 12,
                  color: NearFixPalette.slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 1,
            color: NearFixPalette.navy.withValues(alpha: 0.06),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.isTransportFeeBreakdown
                        ? 'Service Charge'
                        : l10n.laborCharge,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.formattedLaborCharge,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ],
              ),
              if (record.isTransportFeeBreakdown || record.materialsCharge > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.isTransportFeeBreakdown
                          ? 'Transport Fee'
                          : l10n.materials,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: NearFixPalette.slate,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      record.formattedMaterialsCharge,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.navy,
                      ),
                    ),
                  ],
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Total Due',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.formattedTotalCustomerCharge,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Action Buttons: Record Payment & View Details
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    key: Key('record_payment_button_${record.id}'),
                    onPressed: () => _showRecordPaymentDialog(
                      context,
                      record,
                      l10n,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      l10n.recordCustomerPayment,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    key: Key('view_payment_details_${record.id}'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PaymentDetailsScreen(record: record),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: NearFixPalette.orange,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      l10n.viewDetails,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.orange,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRecordPaymentDialog(
    BuildContext context,
    DemoJobEarningsRecord record,
    NearFixLocalizations l10n,
  ) {
    PaymentMethod selectedMethod = PaymentMethod.cash;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                l10n.recordCustomerPayment,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${record.serviceTitle} • ${record.customerName}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Amount: ${record.formattedTotalCustomerCharge}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.paymentMethod,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<PaymentMethod>(
                    initialValue: selectedMethod,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: PaymentMethod.cash,
                        child: Text(l10n.cash),
                      ),
                      DropdownMenuItem(
                        value: PaymentMethod.card,
                        child: Text(l10n.card),
                      ),
                      DropdownMenuItem(
                        value: PaymentMethod.online,
                        child: Text(l10n.online),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedMethod = val;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(
                    l10n.cancel,
                    style: const TextStyle(color: NearFixPalette.slate),
                  ),
                ),
                ElevatedButton(
                  key: const Key('confirm_record_payment_btn'),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final api = providerApiOf(context);
                    Navigator.of(dialogCtx).pop();
                    final error =
                        await DemoEarningsStore.confirmCustomerPayment(
                      api,
                      record.id,
                      method: selectedMethod,
                    );
                    messenger.showSnackBar(
                      SnackBar(
                        content:
                            Text(error ?? l10n.paymentRecordedSuccessfully),
                        backgroundColor: error == null
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFDC2626),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(l10n.markAsPaid),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
