import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../models/earnings_models.dart';
import '../services/demo_earnings_store.dart';
import 'payment_details_screen.dart';

/// Screen: Outstanding Commission
/// Displays platform commission owed by the provider with partial/full settlement options.
class CommissionOutstandingScreen extends StatelessWidget {
  const CommissionOutstandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return AnimatedBuilder(
      animation: DemoEarningsStore.notifier,
      builder: (context, _) {
        final unsettledJobs = DemoEarningsStore.unsettledJobs;
        final outstandingTotal = DemoEarningsStore.commissionOutstandingTotal;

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
                          _buildSummaryCard(
                            context,
                            l10n,
                            outstandingTotal,
                            unsettledJobs.length,
                          ),
                          const SizedBox(height: 20),
                          if (unsettledJobs.isEmpty || outstandingTotal <= 0)
                            _buildEmptyState(context, l10n)
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: unsettledJobs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                return _buildCommissionRecordCard(
                                  context,
                                  unsettledJobs[index],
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
                  l10n.outstandingCommissionTitle,
                  key: const Key('outstanding_commission_screen_title'),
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
    double outstandingTotal,
    int unsettledCount,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: NearFixPalette.cardShadow,
        border: Border.all(
          color: NearFixPalette.orange.withValues(alpha: 0.25),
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
                  color: NearFixPalette.peachCream,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: NearFixPalette.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.commissionOutstanding,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    Text(
                      '$unsettledCount jobs pending settlement',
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
            DemoEarningsStore.formattedCommissionOutstandingTotal,
            key: const Key('outstanding_commission_total_amount'),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: NearFixPalette.orange,
              letterSpacing: -0.5,
            ),
          ),
          if (outstandingTotal > 0) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                key: const Key('settle_commission_button'),
                onPressed: () => _showSettleCommissionDialog(
                  context,
                  outstandingTotal,
                  l10n,
                ),
                icon: const Icon(Icons.payment_rounded, size: 18),
                label: Text(
                  l10n.settleCommission,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: NearFixPalette.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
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
            Icons.verified_rounded,
            size: 48,
            color: Color(0xFF16A34A),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.noOutstandingCommission,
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

  Widget _buildCommissionRecordCard(
    BuildContext context,
    DemoJobEarningsRecord record,
    NearFixLocalizations l10n,
  ) {
    final isPartiallySettled =
        record.commissionStatus == CommissionSettlementStatus.partiallySettled;

    return Container(
      key: Key('commission_record_card_${record.id}'),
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
                  color: isPartiallySettled
                      ? const Color(0xFFFEF3C7)
                      : NearFixPalette.peachCream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPartiallySettled
                      ? l10n.partiallySettled
                      : l10n.unsettled,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isPartiallySettled
                        ? const Color(0xFFD97706)
                        : NearFixPalette.deepOrange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                    l10n.laborCharge,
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'Tier Rate',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${record.commissionResult.effectiveRatePercentage.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.slate,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.commissionOutstanding,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.formattedCommissionAmount,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: NearFixPalette.orange,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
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
                l10n.viewPaymentDetails,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: NearFixPalette.orange,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSettleCommissionDialog(
    BuildContext context,
    double maxAmount,
    NearFixLocalizations l10n,
  ) {
    bool isFullSettlement = true;
    final amountController =
        TextEditingController(text: maxAmount.toStringAsFixed(2));
    String method = 'Bank Transfer';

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
                l10n.settleCommission,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Outstanding: ${DemoEarningsStore.formattedCommissionOutstandingTotal}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.orange,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Settlement Type Toggle
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text(l10n.fullSettlement),
                            selected: isFullSettlement,
                            onSelected: (val) {
                              setDialogState(() {
                                isFullSettlement = true;
                                amountController.text =
                                    maxAmount.toStringAsFixed(2);
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Text(l10n.partialSettlement),
                            selected: !isFullSettlement,
                            onSelected: (val) {
                              setDialogState(() {
                                isFullSettlement = false;
                                amountController.text =
                                    (maxAmount / 2).toStringAsFixed(2);
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.settlementAmount,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: NearFixPalette.slate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !isFullSettlement,
                      decoration: InputDecoration(
                        prefixText: 'LKR ',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.paymentMethod,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: NearFixPalette.slate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: method,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Bank Transfer',
                          child: Text('Bank Transfer'),
                        ),
                        DropdownMenuItem(
                          value: 'Card',
                          child: Text('Credit / Debit Card'),
                        ),
                        DropdownMenuItem(
                          value: 'Cash',
                          child: Text('Cash at Branch'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            method = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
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
                  key: const Key('confirm_settle_commission_btn'),
                  onPressed: () {
                    final entered =
                        double.tryParse(amountController.text) ?? 0.0;
                    if (entered <= 0 || entered > maxAmount + 0.01) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.invalidAmount),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    DemoEarningsStore.recordSettlement(
                      amount: entered,
                      method: method,
                    );
                    Navigator.of(dialogCtx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.commissionSettledSuccessfully),
                        backgroundColor: const Color(0xFF16A34A),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NearFixPalette.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(l10n.settleNow),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
