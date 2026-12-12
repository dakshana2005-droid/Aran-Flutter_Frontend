import 'package:flutter/material.dart';
import '../../home/widgets/nearfix_phone_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../../home/widgets/provider_bottom_nav_bar.dart';
import '../../home/widgets/provider_dashboard_route.dart';
import '../../home/screens/provider_profile_screen.dart';
import '../../home/screens/provider_schedule_jobs_screen.dart';
import '../models/earnings_models.dart';
import '../services/demo_earnings_store.dart';
import 'commission_collected_screen.dart';
import 'commission_outstanding_screen.dart';
import 'completed_paid_jobs_screen.dart';
import 'payment_details_screen.dart';
import 'pending_payments_screen.dart';

/// Screen: NearFix Provider Main Earnings Screen
///
/// Screen title: "Earnings".
/// Accessible from:
/// 1. Home Dashboard Earnings Card (LKR 12,450)
/// 2. Bottom Navigation Bar Earnings Tab (Index 2)
class EarningScreen extends StatefulWidget {
  final bool showBottomNav;

  const EarningScreen({
    super.key,
    this.showBottomNav = false,
  });

  @override
  State<EarningScreen> createState() => _EarningScreenState();
}

class _EarningScreenState extends State<EarningScreen> {
  @override
  void initState() {
    super.initState();
    _syncLiveEarnings();
  }

  Future<void> _syncLiveEarnings() async {
    if (BookingRepository.isDemoMode) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await DemoEarningsStore.syncFromBackend(
        container.read(nearFixProviderApiRepositoryProvider),
        jobs: container.read(nearFixBookingApiRepositoryProvider),
        quotations: container.read(nearFixQuotationApiRepositoryProvider),
      );
    } catch (_) {
      // Keep screen stable if ProviderScope is absent.
    }
  }

  @override
  Widget build(BuildContext context) =>
      NearFixPhoneFrame(child: Builder(builder: _buildScreen));

  Widget _buildScreen(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return AnimatedBuilder(
      animation: DemoEarningsStore.notifier,
      builder: (context, _) {
        final filteredRecords = DemoEarningsStore.getFilteredRecords();

        return NearFixTapSpotlight(
          child: Scaffold(
            backgroundColor: NearFixPalette.offWhite,
            body: SafeArea(
              child: Column(
                children: [
                  // Symmetrical Top Bar with circular back button and title "Earning"
                  _buildTopBar(context, l10n),

                  // Scrollable Body
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Top Gradient Summary Card
                          _buildTopGradientCard(context, l10n),
                          const SizedBox(height: 20),

                          // 2. Four Clickable Summary Cards Grid
                          _buildSummaryCardsGrid(context, l10n),
                          const SizedBox(height: 24),

                          // 3. Earnings History Section Header
                          _buildEarningsHistoryHeader(context, l10n),
                          const SizedBox(height: 12),

                          // 4. Date Filter Chips
                          _buildDateFilterChips(context, l10n),
                          const SizedBox(height: 16),

                          // 5. Filtered Job Records List
                          if (filteredRecords.isEmpty)
                            _buildEmptyHistoryState(context, l10n)
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredRecords.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                return _buildJobRecordCard(
                                  context,
                                  filteredRecords[index],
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
            bottomNavigationBar: widget.showBottomNav
                ? ProviderBottomNavBar(
                    selectedIndex: 2,
                    onTabSelected: (index) {
                      if (index == 2) return; // Already on Earnings screen
                      if (index == 0) {
                        ProviderDashboardRoute.popTo(context);
                        return;
                      }
                      Widget targetScreen;
                      if (index == 1) {
                        targetScreen =
                            const ProviderScheduleJobsScreen(showBottomNav: true);
                      } else if (index == 3) {
                        targetScreen =
                            const ProviderProfileScreen(showBottomNav: true);
                      } else {
                        return;
                      }
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => targetScreen),
                      );
                    },
                  )
                : null,
          ),
        );
      },
    );
  }

  /// Symmetrical Top Bar with back button and strictly "Earning" title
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
                  l10n.earningTitle,
                  key: const Key('earning_screen_title'),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 40), // Balance back button
        ],
      ),
    );
  }

  /// Top Gradient Summary Card
  Widget _buildTopGradientCard(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            NearFixPalette.vividOrange,
            Color(0xFFFFA000),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33FE5800),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.totalPaidLaborEarnings,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            DemoEarningsStore.formattedTotalPaidLaborEarnings,
            key: const Key('total_paid_labor_earnings_text'),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.platformCommission,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DemoEarningsStore.formattedTotalPlatformCommission,
                      key: const Key('top_platform_commission_text'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.netLaborEarnings,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DemoEarningsStore.formattedTotalNetLaborEarnings,
                      key: const Key('top_net_labor_earnings_text'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.materialsDisclaimer,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Four Clickable Summary Cards Grid
  Widget _buildSummaryCardsGrid(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildClickableCard(
                context: context,
                key: const Key('completed_and_paid_jobs_card'),
                title: l10n.completedAndPaidJobs,
                value: DemoEarningsStore.completedAndPaidJobsCount.toString(),
                icon: Icons.check_circle_outline_rounded,
                iconColor: const Color(0xFF16A34A),
                iconBg: const Color(0xFFDCFCE7),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CompletedPaidJobsScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildClickableCard(
                context: context,
                key: const Key('pending_customer_payment_card'),
                title: l10n.pendingCustomerPayment,
                value: DemoEarningsStore.formattedPendingCustomerPaymentTotal,
                icon: Icons.schedule_rounded,
                iconColor: const Color(0xFFD97706),
                iconBg: const Color(0xFFFEF3C7),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PendingPaymentsScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _buildClickableCard(
                context: context,
                key: const Key('commission_outstanding_card'),
                title: l10n.commissionOutstanding,
                value: DemoEarningsStore.formattedCommissionOutstandingTotal,
                icon: Icons.account_balance_wallet_outlined,
                iconColor: NearFixPalette.orange,
                iconBg: NearFixPalette.peachCream,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CommissionOutstandingScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildClickableCard(
                context: context,
                key: const Key('commission_collected_card'),
                title: l10n.commissionCollected,
                value: DemoEarningsStore.formattedCommissionCollectedTotal,
                icon: Icons.receipt_long_rounded,
                iconColor: const Color(0xFF2563EB),
                iconBg: const Color(0xFFDBEAFE),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CommissionCollectedScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Helper for building individual clickable summary card
  Widget _buildClickableCard({
    required BuildContext context,
    required Key key,
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$title: $value',
      child: NearFixTapSpotlightTarget(
        onTap: onTap,
        child: Container(
          key: key,
          padding: const EdgeInsets.all(14),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(icon, color: iconColor, size: 19),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: NearFixPalette.slate,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: NearFixPalette.slate,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Earnings History Header
  Widget _buildEarningsHistoryHeader(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    return Row(
      children: [
        const Icon(
          Icons.history_rounded,
          color: NearFixPalette.orange,
          size: 22,
        ),
        const SizedBox(width: 8),
        Text(
          l10n.earningsHistory,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: NearFixPalette.navy,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }

  /// Date Filter Chips
  Widget _buildDateFilterChips(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    final filters = [
      (EarningsDateFilter.all, l10n.filterAll, 'earnings_filter_all'),
      (EarningsDateFilter.today, l10n.filterToday, 'earnings_filter_today'),
      (
        EarningsDateFilter.thisWeek,
        l10n.filterThisWeek,
        'earnings_filter_this_week'
      ),
      (
        EarningsDateFilter.thisMonth,
        l10n.filterThisMonth,
        'earnings_filter_this_month'
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((item) {
          final isSelected = DemoEarningsStore.selectedFilter == item.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: item.$2,
              child: GestureDetector(
                key: Key(item.$3),
                onTap: () {
                  DemoEarningsStore.setFilter(item.$1);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? NearFixPalette.orange
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? NearFixPalette.orange
                          : NearFixPalette.navy.withValues(alpha: 0.1),
                      width: 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: NearFixPalette.orange.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color:
                          isSelected ? Colors.white : NearFixPalette.slate,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Empty History State
  Widget _buildEmptyHistoryState(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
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
            Icons.receipt_long_outlined,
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

  /// Individual Job Record Card
  Widget _buildJobRecordCard(
    BuildContext context,
    DemoJobEarningsRecord record,
    NearFixLocalizations l10n,
  ) {
    final isPaid = record.paymentStatus == CustomerPaymentStatus.paid;

    return Container(
      key: Key('job_record_card_${record.id}'),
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
          // Title, Category, and Payment Status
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
                  color: isPaid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPaid ? l10n.paid : l10n.paymentPending,
                  style: TextStyle(
                    fontSize: 11.5,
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
          const SizedBox(height: 12),
          // Price breakdown row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Column(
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
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ],
              )),
              if (record.materialsCharge > 0)
                Flexible(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.materials,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: NearFixPalette.slate,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      record.formattedMaterialsCharge,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: NearFixPalette.navy,
                      ),
                    ),
                  ],
                )),
              Flexible(child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.netLaborEarnings,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.formattedNetLaborEarnings,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              )),
            ],
          ),
          const SizedBox(height: 14),
          // View Payment Details Button
          SizedBox(
            width: double.infinity,
            height: 40,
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
