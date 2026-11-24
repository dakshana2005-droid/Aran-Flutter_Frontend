import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../models/earnings_models.dart';
import '../services/demo_earnings_store.dart';
import 'payment_details_screen.dart';

/// Screen: Completed & Paid Jobs
/// Displays all jobs where the customer has paid, showing labor, commission, and net earnings.
class CompletedPaidJobsScreen extends StatelessWidget {
  const CompletedPaidJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return AnimatedBuilder(
      animation: DemoEarningsStore.notifier,
      builder: (context, _) {
        final completedJobs = DemoEarningsStore.completedAndPaidJobs;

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
                          _buildSummaryCard(context, l10n, completedJobs),
                          const SizedBox(height: 20),
                          if (completedJobs.isEmpty)
                            _buildEmptyState(context, l10n)
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: completedJobs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                return _buildJobCard(
                                  context,
                                  completedJobs[index],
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
                  l10n.completedAndPaidJobs,
                  key: const Key('completed_jobs_screen_title'),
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
          color: const Color(0xFF16A34A).withValues(alpha: 0.2),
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
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF16A34A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${jobs.length} ${l10n.completedAndPaidJobs}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                      ),
                    ),
                    Text(
                      l10n.totalPaidLaborEarnings,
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
            DemoEarningsStore.formattedTotalPaidLaborEarnings,
            key: const Key('completed_jobs_total_amount'),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFF16A34A),
              letterSpacing: -0.5,
            ),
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
                    l10n.platformCommission,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DemoEarningsStore.formattedTotalPlatformCommission,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.netLaborEarnings,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DemoEarningsStore.formattedTotalNetLaborEarnings,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
            ],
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
          Icon(
            Icons.task_alt_rounded,
            size: 48,
            color: NearFixPalette.slate.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.noEarningsRecords,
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

  Widget _buildJobCard(
    BuildContext context,
    DemoJobEarningsRecord record,
    NearFixLocalizations l10n,
  ) {
    return Container(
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
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.paid,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF16A34A),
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
                  Text(
                    l10n.platformCommission,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.formattedCommissionAmount,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.orange,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.netLaborEarnings,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.formattedNetLaborEarnings,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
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
}
