import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../models/earnings_models.dart';
import '../services/demo_earnings_store.dart';
import '../services/olympus_commission_calculator.dart';

/// Screen: Payment Details
/// Displays comprehensive financial and job breakdown in 4 distinct sections:
/// 1. Job Information
/// 2. Customer Payment Information
/// 3. Platform Commission Calculation (Olympus progressive breakdown)
/// 4. Provider Earnings Summary
class PaymentDetailsScreen extends StatelessWidget {
  final DemoJobEarningsRecord record;

  const PaymentDetailsScreen({
    super.key,
    required this.record,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return AnimatedBuilder(
      animation: DemoEarningsStore.notifier,
      builder: (context, _) {
        // Query latest state for this record from store if available
        final currentRecord =
            DemoEarningsStore.findRecord(record.id) ?? record;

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
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Section 1: Job Information
                          _buildSectionTitle(
                            icon: Icons.assignment_rounded,
                            title: l10n.jobInformation,
                          ),
                          const SizedBox(height: 10),
                          _buildJobInfoCard(context, currentRecord, l10n),
                          const SizedBox(height: 22),

                          // Section 2: Customer Payment Information
                          _buildSectionTitle(
                            icon: Icons.payments_rounded,
                            title: l10n.customerPaymentInformation,
                          ),
                          const SizedBox(height: 10),
                          _buildCustomerPaymentCard(
                            context,
                            currentRecord,
                            l10n,
                          ),
                          const SizedBox(height: 22),

                          // Section 3: Platform Commission Calculation
                          _buildSectionTitle(
                            icon: Icons.calculate_rounded,
                            title: l10n.platformCommissionCalculation,
                          ),
                          const SizedBox(height: 10),
                          _buildPlatformCommissionCard(
                            context,
                            currentRecord,
                            l10n,
                          ),
                          const SizedBox(height: 22),

                          // Section 4: Provider Earnings
                          _buildSectionTitle(
                            icon: Icons.account_balance_wallet_rounded,
                            title: l10n.providerEarnings,
                          ),
                          const SizedBox(height: 10),
                          _buildProviderEarningsCard(
                            context,
                            currentRecord,
                            l10n,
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
                  l10n.paymentDetailsTitle,
                  key: const Key('payment_details_screen_title'),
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

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Icon(icon, color: NearFixPalette.orange, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: NearFixPalette.navy,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }

  /// Section 1: Job Information Card
  Widget _buildJobInfoCard(
    BuildContext context,
    DemoJobEarningsRecord rec,
    NearFixLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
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
        children: [
          _buildInfoRow('Service', rec.serviceTitle, isBold: true),
          const SizedBox(height: 8),
          _buildInfoRow('Category', rec.category),
          const SizedBox(height: 8),
          _buildInfoRow('Request ID', rec.id),
          const SizedBox(height: 8),
          _buildInfoRow(
            'Customer',
            '${rec.customerName} • ${rec.customerPhone}',
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            'Completion Date',
            '${rec.formattedDate} at ${rec.formattedTime}',
          ),
        ],
      ),
    );
  }

  /// Section 2: Customer Payment Information Card
  Widget _buildCustomerPaymentCard(
    BuildContext context,
    DemoJobEarningsRecord rec,
    NearFixLocalizations l10n,
  ) {
    final isPaid = rec.paymentStatus == CustomerPaymentStatus.paid;

    return Container(
      width: double.infinity,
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.paymentStatus,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: NearFixPalette.slate,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPaid ? l10n.paid : l10n.paymentPending,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isPaid
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            l10n.paymentMethod,
            _formatPaymentMethod(rec.customerPaymentMethod, l10n),
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            rec.isTransportFeeBreakdown ? 'Service Charge' : l10n.laborCharge,
            rec.formattedLaborCharge,
          ),
          if (rec.isTransportFeeBreakdown || rec.materialsCharge > 0) ...[
            const SizedBox(height: 8),
            _buildInfoRow(
              rec.isTransportFeeBreakdown ? 'Transport Fee' : l10n.materials,
              rec.formattedMaterialsCharge,
            ),
          ],
          const SizedBox(height: 12),
          Container(
            height: 1,
            color: NearFixPalette.navy.withValues(alpha: 0.06),
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Total Customer Charge',
            rec.formattedTotalCustomerCharge,
            isBold: true,
            valueColor: NearFixPalette.navy,
          ),
          if (!isPaid) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton(
                key: Key('record_payment_details_btn_${rec.id}'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final error = await DemoEarningsStore.confirmCustomerPayment(
                    providerApiOf(context),
                    rec.id,
                  );
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(error ?? l10n.paymentRecordedSuccessfully),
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
                  elevation: 0,
                ),
                child: Text(
                  l10n.recordCustomerPayment,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Section 3: Platform Commission Calculation Card
  Widget _buildPlatformCommissionCard(
    BuildContext context,
    DemoJobEarningsRecord rec,
    NearFixLocalizations l10n,
  ) {
    final result = rec.commissionResult;

    return Container(
      width: double.infinity,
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
          _buildInfoRow(
            'Subject Labor Charge',
            rec.formattedLaborCharge,
            isBold: true,
          ),
          const SizedBox(height: 12),
          Text(
            'Progressive Tier Breakdown:',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: NearFixPalette.slate,
            ),
          ),
          const SizedBox(height: 8),
          _buildTierRow(
            l10n.tier1Breakdown,
            OlympusCommissionCalculator.formatCurrency(result.tier1Commission),
            isActive: result.tier1Commission > 0,
          ),
          const SizedBox(height: 6),
          _buildTierRow(
            l10n.tier2Breakdown,
            OlympusCommissionCalculator.formatCurrency(result.tier2Commission),
            isActive: result.tier2Commission > 0,
          ),
          const SizedBox(height: 6),
          _buildTierRow(
            l10n.tier3Breakdown,
            OlympusCommissionCalculator.formatCurrency(result.tier3Commission),
            isActive: result.tier3Commission > 0,
          ),
          const SizedBox(height: 12),
          Container(
            height: 1,
            color: NearFixPalette.navy.withValues(alpha: 0.06),
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            l10n.platformCommission,
            '${rec.formattedCommissionAmount} (${result.effectiveRatePercentage.toStringAsFixed(1)}%)',
            isBold: true,
            valueColor: NearFixPalette.orange,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            l10n.settlementStatus,
            _formatSettlementStatus(rec.commissionStatus, l10n),
            valueColor: _settlementStatusColor(rec.commissionStatus),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: NearFixPalette.slate.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.materialsDisclaimer,
                  style: TextStyle(
                    fontSize: 11,
                    color: NearFixPalette.slate.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Section 4: Provider Earnings Summary Card
  Widget _buildProviderEarningsCard(
    BuildContext context,
    DemoJobEarningsRecord rec,
    NearFixLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: NearFixPalette.cardShadow,
        border: Border.all(
          color: const Color(0xFF16A34A).withValues(alpha: 0.2),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            'Gross Labor Charge',
            '+ ${rec.formattedLaborCharge}',
            valueColor: NearFixPalette.navy,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            'Platform Commission',
            '- ${rec.formattedCommissionAmount}',
            valueColor: NearFixPalette.orange,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            l10n.netLaborEarnings,
            rec.formattedNetLaborEarnings,
            isBold: true,
            valueColor: const Color(0xFF16A34A),
          ),
          if (rec.materialsCharge > 0) ...[
            const SizedBox(height: 8),
            _buildInfoRow(
              'Materials Reimbursement',
              '+ ${rec.formattedMaterialsCharge}',
              valueColor: NearFixPalette.navy,
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Net Provider Payout',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF16A34A),
                  ),
                ),
                Text(
                  rec.formattedNetProviderPayout,
                  key: const Key('total_net_provider_payout_text'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isBold ? NearFixPalette.navy : NearFixPalette.slate,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? NearFixPalette.navy,
          ),
        ),
      ],
    );
  }

  Widget _buildTierRow(String label, String amount, {required bool isActive}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive
            ? NearFixPalette.peachCream.withValues(alpha: 0.5)
            : NearFixPalette.navy.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color: isActive ? NearFixPalette.navy : NearFixPalette.slate,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive ? NearFixPalette.orange : NearFixPalette.slate,
            ),
          ),
        ],
      ),
    );
  }

  String _formatPaymentMethod(
    PaymentMethod method,
    NearFixLocalizations l10n,
  ) {
    switch (method) {
      case PaymentMethod.cash:
        return l10n.cash;
      case PaymentMethod.card:
        return l10n.card;
      case PaymentMethod.online:
        return l10n.online;
    }
  }

  String _formatSettlementStatus(
    CommissionSettlementStatus status,
    NearFixLocalizations l10n,
  ) {
    switch (status) {
      case CommissionSettlementStatus.settled:
        return l10n.settled;
      case CommissionSettlementStatus.unsettled:
      case CommissionSettlementStatus.pending:
        return l10n.unsettled;
      case CommissionSettlementStatus.partiallySettled:
      case CommissionSettlementStatus.partial:
        return l10n.partiallySettled;
    }
  }

  Color _settlementStatusColor(CommissionSettlementStatus status) {
    switch (status) {
      case CommissionSettlementStatus.settled:
        return const Color(0xFF16A34A);
      case CommissionSettlementStatus.unsettled:
      case CommissionSettlementStatus.pending:
        return NearFixPalette.orange;
      case CommissionSettlementStatus.partiallySettled:
      case CommissionSettlementStatus.partial:
        return const Color(0xFFD97706);
    }
  }
}
